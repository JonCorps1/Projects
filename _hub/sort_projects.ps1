<#
    sort_projects.ps1  --  Safe, logged file sorter for the Projects master root.
    ---------------------------------------------------------------------------
    Resolution order per loose file (matches file_routing.json 'notes'):
        1) global tool keyword (prefix) / global extension (suffix)
                                          -> Shared_Libraries_&_Tools\<Tool>  (overrides project)
        2) installer extension            -> <root>\99_Installers             (global, gitignored)
        3) filename keyword (substring)   -> project track  (or _Library)
        4) file extension                 -> project track  (or _Library)
      Routing rules live ONLY in file_routing.json.
    * DRY-RUN by default. Use -Apply to actually move files.
    * NEVER overwrites: on a name collision it appends " (n)".
    * NEVER deletes. Moves stay inside the Projects tree (same volume) and use
      [System.IO.File]::Move for exact literal semantics (no wildcard/backtick
      mangling of names containing [ ] etc). Every action is logged to logs\sort.log.
    * -Quiet  : silent telemetry. Suppresses console output (background / compile
      loops). Actions still go to sort.log; errors also to the HIDDEN error log
      logs\.sorter_errors.log. The hourly scheduled task runs -Apply -Quiet.

    ASCII-only by design (PowerShell 5.1 misreads non-ASCII bytes -> parse errors).

    Examples:
      Preview routing of loose root files (into _Library + Shared_Libraries_&_Tools):
        powershell -ExecutionPolicy Bypass -File _hub\sort_projects.ps1
      Apply, routing project deliverables into a specific project:
        powershell -ExecutionPolicy Bypass -File _hub\sort_projects.ps1 -Project Smart_Pump_Anti_Cavitation -Apply
      Silent background apply (no console noise):
        powershell -ExecutionPolicy Bypass -File _hub\sort_projects.ps1 -Apply -Quiet
#>
param(
    [string]$Project = '',
    [string]$Source  = '',
    [switch]$Apply,
    [switch]$Recurse,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
$HubDir    = $PSScriptRoot
$Root      = Split-Path -Parent $HubDir
$LogDir    = Join-Path $HubDir 'logs'
$LogFile   = Join-Path $LogDir 'sort.log'
$ErrFile   = Join-Path $LogDir '.sorter_errors.log'
$RouteFile = Join-Path $HubDir 'file_routing.json'
$SharedDir = 'Shared_Libraries_&_Tools'

if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }

function Say { param([string]$m) if (-not $Quiet) { Write-Host $m } }
function Write-Log { param([string]$m)
    $stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    "$stamp  $m" | Out-File -FilePath $LogFile -Append -Encoding ascii
}
function Write-Err { param([string]$m)
    $stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    "$stamp  $m" | Out-File -FilePath $ErrFile -Append -Encoding ascii
    try { (Get-Item -LiteralPath $ErrFile -Force).Attributes = 'Hidden' } catch { }
}

if (-not (Test-Path -LiteralPath $RouteFile)) { Say "[ERROR] routing file missing: $RouteFile"; Write-Err "routing file missing: $RouteFile"; exit 1 }
try { $cfg = Get-Content -LiteralPath $RouteFile -Raw | ConvertFrom-Json }
catch { Say "[ERROR] routing file is invalid JSON: $RouteFile"; Write-Err "invalid routing JSON: $($_.Exception.Message)"; exit 1 }

if ($Project -ne '') {
    $destBase = Join-Path $Root $Project
    if (-not (Test-Path -LiteralPath $destBase)) { Say "[ERROR] project not found: $destBase"; Write-Err "project not found: $destBase"; exit 1 }
} else {
    $destBase = Join-Path $Root '_Library'
}
if ($Source -eq '') { $Source = $Root }
if (-not (Test-Path -LiteralPath $Source)) { Say "[ERROR] source not found: $Source"; Write-Err "source not found: $Source"; exit 1 }

$protected = @('CLAUDE.md','STATE.md','WORKSPACE_BRIDGE.md','README.md','PROMPTS.md','.gitignore','.gitattributes','Master_Brain.code-workspace','Projects.code-workspace')

# When -Recurse is used, never re-process infrastructure, build output, or files
# already filed anywhere inside a track (checked against EVERY ancestor segment).
$excludeSegments = @('\_hub\','\_templates\','\_library\','\shared_libraries_&_tools\','\99_installers\','\chats\','\.git\','\.vscode\','\.claude\','\build\','\.pio\','\.pioenvs\','\obj\','\codegen\','\slprj\','\sccprj\')
$trackLeaves = @('01_Firmware','02_Simulation','03_Hardware','Schematics_PCB','Mechanical_CAD','04_Data','05_Results','06_Docs','99_Installers','LTspice','SOLIDWORKS','Arduino','PlatformIO')

# --- Build extension lookup maps (order-independent: one ext -> one track) ----
$extMap = @{}
foreach ($t in $cfg.tracks.PSObject.Properties) {
    foreach ($ext in $t.Value) { $extMap[$ext.ToLower()] = $t.Name }
}
$gExtMap = @{}
if ($cfg.globalTracks) {
    foreach ($g in $cfg.globalTracks.PSObject.Properties) {
        foreach ($ext in $g.Value) { $gExtMap[$ext.ToLower()] = $g.Name }
    }
}
# Keyword routing is matched by iterating the JSON-DECLARED order (PSObject.Properties),
# so a file matching >1 keyword resolves deterministically (first declared wins).

$gci = @{ LiteralPath = $Source; File = $true }
if ($Recurse) { $gci['Recurse'] = $true }
$files = Get-ChildItem @gci

$mode = if ($Apply) { 'APPLY' } else { 'DRY-RUN' }
Say ""
Say "  Projects sorter  [$mode]$(if($Quiet){' (quiet)'})"
Say "  Source : $Source"
Say "  Dest   : $destBase  (+ global -> $SharedDir, installers -> 99_Installers)"
Say "  ------------------------------------------------------------"
Write-Log  "=== Sort [$mode] source=$Source dest=$destBase quiet=$Quiet ==="

$planned = 0; $unmatched = 0; $errors = 0
foreach ($f in $files) {
    try {
        $name = $f.Name
        if ($protected -contains $name) { continue }
        if ($name.StartsWith('.') -or $name.StartsWith('_')) { continue }

        # -Recurse guard: skip infra/build dirs and anything already filed inside a track.
        if ($Recurse) {
            $full = $f.FullName.ToLower()
            $skip = $false
            foreach ($seg in $excludeSegments) { if ($full.Contains($seg)) { $skip = $true; break } }
            if (-not $skip) {
                foreach ($leaf in $trackLeaves) { if ($full.Contains('\' + $leaf.ToLower() + '\')) { $skip = $true; break } }
            }
            if ($skip) { continue }
        }

        $lname = $name.ToLower()
        $ext   = $f.Extension.ToLower()
        $track = $null
        $thisBase = $destBase

        # 1) GLOBAL tool routing (overrides project) -> Shared_Libraries_&_Tools\<Tool>
        #    keyword: prefix match (anchored, so my_platformio.cpp is NOT grabbed);
        #    extension: suffix match (so multi-dot .op.raw works, not just $f.Extension).
        if ($cfg.globalKeywords) {
            foreach ($k in $cfg.globalKeywords.PSObject.Properties) {
                if ($lname -like ($k.Name.ToLower() + '*')) { $track = $k.Value; break }
            }
        }
        if (-not $track) {
            foreach ($gext in $gExtMap.Keys) { if ($lname.EndsWith($gext)) { $track = $gExtMap[$gext]; break } }
        }
        if ($track) {
            $thisBase = Join-Path $Root $SharedDir
        } else {
            # 2) installers FIRST (global gitignored bucket) - before filename keywords,
            #    so report.zip -> 99_Installers, never into a git-tracked Docs folder.
            if ($ext -and $extMap[$ext] -eq '99_Installers') { $track = '99_Installers'; $thisBase = $Root }
            # 3) project filename keyword (substring, JSON-declared order)
            if (-not $track -and $cfg.filenameKeywords) {
                foreach ($k in $cfg.filenameKeywords.PSObject.Properties) {
                    if ($lname -like ('*' + $k.Name.ToLower() + '*')) { $track = $k.Value; break }
                }
            }
            # 4) project extension
            if (-not $track -and $ext -and $extMap.ContainsKey($ext)) {
                $track = $extMap[$ext]
                if ($track -eq '99_Installers') { $thisBase = $Root }
            }
        }

        if (-not $track) {
            Say ("  [skip] {0}  (no rule)" -f $name)
            Write-Log "UNMATCHED: $name"
            $unmatched++
            continue
        }

        $targetDir = Join-Path $thisBase ($track -replace '/', '\')
        $target    = Join-Path $targetDir $name
        # No-op guard: if the natural target IS the file's own path, it is already filed.
        if ([System.IO.Path]::GetFullPath($target) -ieq [System.IO.Path]::GetFullPath($f.FullName)) { continue }
        if (Test-Path -LiteralPath $target) {
            $b = [System.IO.Path]::GetFileNameWithoutExtension($name)
            $e = [System.IO.Path]::GetExtension($name)
            $n = 1
            do { $target = Join-Path $targetDir ("{0} ({1}){2}" -f $b, $n, $e); $n++ } while (Test-Path -LiteralPath $target)
        }

        $shortTarget = $target.Replace($Root, '.')
        if ($Apply) {
            if (-not (Test-Path -LiteralPath $targetDir)) { New-Item -ItemType Directory -Path $targetDir -Force | Out-Null }
            # Literal, same-volume move: exact name preservation, no wildcard/backtick mangling.
            [System.IO.File]::Move($f.FullName, $target)
            Say ("  [move] {0}  ->  {1}" -f $name, $shortTarget)
            Write-Log ("MOVE: {0}  ->  {1}" -f $f.FullName, $target)
        } else {
            Say ("  [plan] {0}  ->  {1}" -f $name, $shortTarget)
            Write-Log ("DRY : {0}  ->  {1}" -f $f.FullName, $target)
        }
        $planned++
    }
    catch {
        $errors++
        Write-Err ("FAILED on '{0}': {1}" -f $f.FullName, $_.Exception.Message)
        Write-Log ("ERROR: {0}: {1}" -f $f.FullName, $_.Exception.Message)
        # Silent telemetry: do not disrupt the terminal / compile loop; keep going.
    }
}

Say "  ------------------------------------------------------------"
$verb = if ($Apply) { 'moved' } else { 'planned' }
Say ("  {0}: {1} file(s) {2}, {3} unmatched (left in place), {4} error(s)." -f $mode, $planned, $verb, $unmatched, $errors)
if (-not $Apply) { Say "  Re-run with -Apply to perform the moves. Log: $LogFile" }
if ($errors -gt 0) { Say "  See hidden error log: $ErrFile" }
Write-Log  "=== done: $planned $verb, $unmatched unmatched, $errors errors ==="

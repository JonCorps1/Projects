<#
    sort_projects.ps1  --  Safe, logged file sorter for the Projects master root.
    ---------------------------------------------------------------------------
    * Classifies LOOSE files (top-level of -Source only, unless -Recurse) by:
        1) global tool keyword/extension  -> Shared_Libraries_&_Tools\<Tool>  (overrides project)
        2) installer extension            -> <root>\99_Installers             (global, gitignored)
        3) filename keyword               -> project track  (or _Library)
        4) file extension                 -> project track  (or _Library)
      Routing rules live ONLY in file_routing.json.
    * DRY-RUN by default. Use -Apply to actually move files.
    * NEVER overwrites: on a name collision it appends " (n)".
    * NEVER deletes. Moves stay inside the Projects tree; every action is logged
      to logs\sort.log, so any move is auditable and reversible.
    * -Quiet  : silent telemetry. Suppresses console output (for background /
      compile-loop use). All actions still go to sort.log; errors also go to the
      HIDDEN error log logs\.sorter_errors.log. The hourly scheduled task runs
      this with -Apply -Quiet.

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
    # Keep the error log hidden so it does not clutter the workspace explorer.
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

# When -Recurse is used, never re-process infrastructure or already-filed files.
$excludeSegments = @('\_hub\','\_templates\','\_library\','\shared_libraries_&_tools\','\99_installers\','\chats\','\.git\','\.vscode\','\.claude\')
$trackLeaves = @('01_Firmware','02_Simulation','Schematics_PCB','Mechanical_CAD','04_Data','05_Results','06_Docs','99_Installers','LTspice','SOLIDWORKS','Arduino','PlatformIO')

# --- Build lookup maps from file_routing.json -------------------------------
$extMap = @{}
foreach ($t in $cfg.tracks.PSObject.Properties) {
    foreach ($ext in $t.Value) { $extMap[$ext.ToLower()] = $t.Name }
}
$kwMap = @{}
if ($cfg.filenameKeywords) {
    foreach ($k in $cfg.filenameKeywords.PSObject.Properties) { $kwMap[$k.Name.ToLower()] = $k.Value }
}
# Global tool routing -> Shared_Libraries_&_Tools\<Tool>
$gExtMap = @{}
if ($cfg.globalTracks) {
    foreach ($g in $cfg.globalTracks.PSObject.Properties) {
        foreach ($ext in $g.Value) { $gExtMap[$ext.ToLower()] = $g.Name }
    }
}
$gKwMap = @{}
if ($cfg.globalKeywords) {
    foreach ($k in $cfg.globalKeywords.PSObject.Properties) { $gKwMap[$k.Name.ToLower()] = $k.Value }
}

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

        # -Recurse guard: skip infra dirs and files already filed inside a track.
        if ($Recurse) {
            $full = $f.FullName.ToLower()
            $skip = $false
            foreach ($seg in $excludeSegments) { if ($full.Contains($seg)) { $skip = $true; break } }
            if ($skip) { continue }
            if ($trackLeaves -contains (Split-Path -Leaf (Split-Path -Parent $f.FullName))) { continue }
        }

        $lname = $name.ToLower()
        $ext   = $f.Extension.ToLower()
        $track = $null
        $thisBase = $destBase

        # 1) GLOBAL tool routing (overrides project) -> Shared_Libraries_&_Tools\<Tool>
        foreach ($kw in $gKwMap.Keys) { if ($lname -like "*$kw*") { $track = $gKwMap[$kw]; break } }
        if (-not $track -and $ext -and $gExtMap.ContainsKey($ext)) { $track = $gExtMap[$ext] }
        if ($track) {
            $thisBase = Join-Path $Root $SharedDir
        } else {
            # 2) project filename keyword
            foreach ($kw in $kwMap.Keys) { if ($lname -like "*$kw*") { $track = $kwMap[$kw]; break } }
            # 3) project extension
            if (-not $track -and $ext -and $extMap.ContainsKey($ext)) { $track = $extMap[$ext] }
            # installers are global, never inside a project
            if ($track -eq '99_Installers') { $thisBase = $Root }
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
            # Escape wildcard metachars ([ ]) in the destination so Move-Item matches the literal collision check.
            Move-Item -LiteralPath $f.FullName -Destination ([System.Management.Automation.WildcardPattern]::Escape($target))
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

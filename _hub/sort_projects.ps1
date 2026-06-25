<#
    sort_projects.ps1  --  Safe, logged file sorter for the Projects master root.
    ---------------------------------------------------------------------------
    * Classifies LOOSE files (top-level of -Source only, unless -Recurse) by
      filename keyword first, then extension, using file_routing.json.
    * DRY-RUN by default. Use -Apply to actually move files.
    * NEVER overwrites: on a name collision it appends " (n)".
    * NEVER deletes. Moves stay inside the Projects tree and every action is
      appended to logs\sort.log, so any move is auditable and reversible.

    ASCII-only by design (PowerShell 5.1 misreads non-ASCII bytes -> parse errors).

    Examples:
      Preview routing of loose root files into the shared _Library:
        powershell -ExecutionPolicy Bypass -File _hub\sort_projects.ps1
      Apply, routing into a specific project:
        powershell -ExecutionPolicy Bypass -File _hub\sort_projects.ps1 -Project Smart_Pump_Anti_Cavitation -Apply
#>
param(
    [string]$Project = '',
    [string]$Source  = '',
    [switch]$Apply,
    [switch]$Recurse
)

$ErrorActionPreference = 'Stop'
$HubDir    = $PSScriptRoot
$Root      = Split-Path -Parent $HubDir
$LogFile   = Join-Path $HubDir 'logs\sort.log'
$RouteFile = Join-Path $HubDir 'file_routing.json'

function Write-Log { param([string]$m)
    $stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    "$stamp  $m" | Out-File -FilePath $LogFile -Append -Encoding utf8
}

if (-not (Test-Path -LiteralPath $RouteFile)) { Write-Host "[ERROR] routing file missing: $RouteFile"; exit 1 }
$cfg = Get-Content -LiteralPath $RouteFile -Raw | ConvertFrom-Json

if ($Project -ne '') {
    $destBase = Join-Path $Root $Project
    if (-not (Test-Path -LiteralPath $destBase)) { Write-Host "[ERROR] project not found: $destBase"; exit 1 }
} else {
    $destBase = Join-Path $Root '_Library'
}
if ($Source -eq '') { $Source = $Root }
if (-not (Test-Path -LiteralPath $Source)) { Write-Host "[ERROR] source not found: $Source"; exit 1 }

$protected = @('CLAUDE.md','STATE.md','WORKSPACE_BRIDGE.md','README.md','PROMPTS.md','.gitignore','.gitattributes','Projects.code-workspace')

# When -Recurse is used, never re-process infrastructure or already-filed files.
$excludeSegments = @('\_hub\','\_templates\','\_library\','\99_installers\','\.git\','\.vscode\','\.claude\')
$trackLeaves = @('01_Firmware','02_Simulation','Schematics_PCB','Mechanical_CAD','04_Data','05_Results','06_Docs','99_Installers')

$extMap = @{}
foreach ($t in $cfg.tracks.PSObject.Properties) {
    foreach ($ext in $t.Value) { $extMap[$ext.ToLower()] = $t.Name }
}
$kwMap = @{}
if ($cfg.filenameKeywords) {
    foreach ($k in $cfg.filenameKeywords.PSObject.Properties) { $kwMap[$k.Name.ToLower()] = $k.Value }
}

$gci = @{ LiteralPath = $Source; File = $true }
if ($Recurse) { $gci['Recurse'] = $true }
$files = Get-ChildItem @gci

$mode = if ($Apply) { 'APPLY' } else { 'DRY-RUN' }
Write-Host ""
Write-Host "  Projects sorter  [$mode]"
Write-Host "  Source : $Source"
Write-Host "  Dest   : $destBase"
Write-Host "  ------------------------------------------------------------"
Write-Log  "=== Sort [$mode] source=$Source dest=$destBase ==="

$planned = 0; $unmatched = 0
foreach ($f in $files) {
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

    $track = $null
    $lname = $name.ToLower()
    foreach ($kw in $kwMap.Keys) { if ($lname -like "*$kw*") { $track = $kwMap[$kw]; break } }
    if (-not $track) {
        $ext = $f.Extension.ToLower()
        if ($ext -and $extMap.ContainsKey($ext)) { $track = $extMap[$ext] }
    }
    if (-not $track) {
        Write-Host ("  [skip] {0}  (no rule)" -f $name)
        Write-Log  "UNMATCHED: $name"
        $unmatched++
        continue
    }

    # Installers always go to the global, gitignored bucket, never into a project.
    if ($track -eq '99_Installers') { $thisBase = $Root } else { $thisBase = $destBase }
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
        if (-not (Test-Path -LiteralPath $targetDir)) { New-Item -ItemType Directory -LiteralPath $targetDir -Force | Out-Null }
        # Escape wildcard metachars ([ ]) in the destination so Move-Item matches the literal collision check.
        Move-Item -LiteralPath $f.FullName -Destination ([System.Management.Automation.WildcardPattern]::Escape($target))
        Write-Host ("  [move] {0}  ->  {1}" -f $name, $shortTarget)
        Write-Log  ("MOVE: {0}  ->  {1}" -f $f.FullName, $target)
    } else {
        Write-Host ("  [plan] {0}  ->  {1}" -f $name, $shortTarget)
        Write-Log  ("DRY : {0}  ->  {1}" -f $f.FullName, $target)
    }
    $planned++
}

Write-Host "  ------------------------------------------------------------"
$verb = if ($Apply) { 'moved' } else { 'planned' }
Write-Host ("  {0}: {1} file(s) {2}, {3} unmatched (left in place)." -f $mode, $planned, $verb, $unmatched)
if (-not $Apply) { Write-Host "  Re-run with -Apply to perform the moves. Log: $LogFile" }
Write-Log  "=== done: $planned $verb, $unmatched unmatched ==="

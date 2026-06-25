<#
    new_project.ps1  --  Generalized project scaffolder for the Projects root.
    ---------------------------------------------------------------------------
    Creates the standard multi-software track skeleton and renders the template
    pack (CLAUDE / STATE / WORKSPACE_BRIDGE / README + CAD/PCB context + IDE
    settings), substituting {{PROJECT_NAME}} and {{DATE}}. Never overwrites an
    existing file. Works for ANY project, from anywhere (paths are derived from
    this script's own location).

    Examples:
      powershell -ExecutionPolicy Bypass -File _hub\new_project.ps1 -Name Drone_NMPC
      ... add -OpenInVSCode to open it, or -DryRun to preview without writing.
#>
param(
    [Parameter(Mandatory=$true)][string]$Name,
    [switch]$OpenInVSCode,
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$HubDir = $PSScriptRoot
$Root   = Split-Path -Parent $HubDir
$Tpl    = Join-Path $Root '_templates'
$today  = (Get-Date).ToString('yyyy-MM-dd')

if ($Name -match '[\\/:\*\?"<>\|\[\]]') { Write-Host "[ERROR] illegal characters in name: $Name"; exit 1 }
$proj = Join-Path $Root $Name

$tracks = @(
  '01_Firmware','02_Simulation',
  '03_Hardware\Schematics_PCB','03_Hardware\Mechanical_CAD',
  '04_Data','05_Results','06_Docs','.vscode','.claude'
)
$renders = @(
  @{ tpl='CLAUDE_template.md';           dst='CLAUDE.md' },
  @{ tpl='STATE_template.md';            dst='STATE.md' },
  @{ tpl='WORKSPACE_BRIDGE_template.md'; dst='WORKSPACE_BRIDGE.md' },
  @{ tpl='README_template.md';           dst='README.md' },
  @{ tpl='PCB_CONTEXT_template.md';      dst='03_Hardware\Schematics_PCB\PCB_CONTEXT.md' },
  @{ tpl='CAD_CONTEXT_template.md';      dst='03_Hardware\Mechanical_CAD\CAD_CONTEXT.md' },
  @{ tpl='vscode_settings_template.json';dst='.vscode\settings.json' },
  @{ tpl='vscode_tasks_template.json';   dst='.vscode\tasks.json' },
  @{ tpl='claude_settings_template.json';dst='.claude\settings.json' }
)

Write-Host ""
Write-Host "  Scaffolding project : $Name"
Write-Host "  Location            : $proj"
if ($DryRun) { Write-Host "  (DRY-RUN: nothing will be written)" }
Write-Host "  ------------------------------------------------------------"

foreach ($t in $tracks) {
  $d = Join-Path $proj $t
  if (Test-Path -LiteralPath $d) { Write-Host "  exists  $t" }
  elseif ($DryRun)              { Write-Host "  create  $t" }
  else { New-Item -ItemType Directory -LiteralPath $d -Force | Out-Null; Write-Host "  create  $t" }
}

foreach ($r in $renders) {
  $src = Join-Path $Tpl $r.tpl
  $dst = Join-Path $proj $r.dst
  if (-not (Test-Path -LiteralPath $src)) { Write-Host "  [warn] template missing: $($r.tpl)"; continue }
  if (Test-Path -LiteralPath $dst)        { Write-Host "  exists  $($r.dst)"; continue }
  if ($DryRun)                            { Write-Host "  write   $($r.dst)"; continue }
  $txt  = (Get-Content -LiteralPath $src -Raw).Replace('{{PROJECT_NAME}}', $Name).Replace('{{DATE}}', $today)
  $ddir = Split-Path -Parent $dst
  if (-not (Test-Path -LiteralPath $ddir)) { New-Item -ItemType Directory -LiteralPath $ddir -Force | Out-Null }
  Set-Content -LiteralPath $dst -Value $txt -Encoding UTF8
  Write-Host "  write   $($r.dst)"
}

Write-Host "  ------------------------------------------------------------"
Write-Host "  Done. Open it from the hub, or run:  code `"$proj`""
if ($OpenInVSCode -and -not $DryRun) {
  if (Get-Command code -ErrorAction SilentlyContinue) { Start-Process code -ArgumentList "`"$proj`"" }
  else { Write-Host "  ('code' not on PATH - open VS Code manually)" }
}

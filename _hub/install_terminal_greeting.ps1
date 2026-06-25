<#
    install_terminal_greeting.ps1
    Opt-in: adds the Projects Hub greeting to your PowerShell profile so every new
    interactive PowerShell window greets you with your AI agents + the  openhub
    command. Idempotent. Remove by deleting the marked block from the profile.

    Run:  powershell -ExecutionPolicy Bypass -File _hub\install_terminal_greeting.ps1
#>
$ErrorActionPreference = 'Stop'
$HubDir   = $PSScriptRoot
$Greet    = Join-Path $HubDir 'hub_greeting.ps1'
$Profile1 = $PROFILE.CurrentUserAllHosts
$Marker   = '# >>> Projects Hub greeting >>>'

if (-not (Test-Path -LiteralPath $Greet)) { throw "Missing $Greet" }
$dir = Split-Path -Parent $Profile1
if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
if (-not (Test-Path -LiteralPath $Profile1)) { New-Item -ItemType File -Path $Profile1 -Force | Out-Null }

$existing = Get-Content -LiteralPath $Profile1 -Raw -ErrorAction SilentlyContinue
if ($existing -and $existing.Contains($Marker)) {
    Write-Host "[i] Hub greeting already installed in: $Profile1"
    return
}

$block = @"

$Marker
if (Test-Path "$Greet") { . "$Greet" }
# <<< Projects Hub greeting <<<
"@
Add-Content -LiteralPath $Profile1 -Value $block -Encoding utf8
Write-Host "[OK] Hub greeting added to: $Profile1"
Write-Host "     Open a NEW PowerShell window to see it, or run:  . `"$Greet`""

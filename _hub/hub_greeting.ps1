# hub_greeting.ps1 -- dot-source from your PowerShell profile / a terminal to be
# greeted by the Projects Hub on open. Defines  openhub  to launch the cockpit.
# ASCII-only. Safe to dot-source anywhere; only prints in an interactive console.

$global:ProjectsRoot = Split-Path -Parent $PSScriptRoot

function openhub { & (Join-Path $global:ProjectsRoot '_hub\project_hub.ps1') }

function Show-HubGreeting {
    Write-Host ""
    Write-Host "  ============================================================" -ForegroundColor Cyan
    Write-Host "     PROJECTS ENGINEERING HUB - your AI agents are ready"        -ForegroundColor Cyan
    Write-Host "  ============================================================" -ForegroundColor Cyan
    Write-Host "     Root : $global:ProjectsRoot"
    Write-Host "     Type  openhub   to launch the multi-agent cockpit."
    Write-Host "     (set env HUB_GREETING_OFF=1 to silence this greeting)"
    Write-Host ""
}

if ($Host.Name -eq 'ConsoleHost' -and -not $env:HUB_GREETING_OFF) { Show-HubGreeting }

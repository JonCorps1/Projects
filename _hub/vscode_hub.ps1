# ===========================================================================
#  vscode_hub.ps1  --  VS Code project chooser ("eng_hub for VS Code").
#
#  Why this exists:
#    Opening Master_Brain.code-workspace force-loads EVERY folder in its
#    'folders' array (Smart_Pump_Anti_Cavitation is listed first, so it looks
#    like the root and always auto-opens). A .code-workspace has no "pick one"
#    mode. This hub gives you that choice: pick a single project and open it
#    alone, mirroring how MATLAB's eng_hub lets you choose what to load.
#
#  Conventions (per CLAUDE.md):
#    - ASCII-only.
#    - All paths derived from $PSScriptRoot; never hard-code the OneDrive path.
#    - Non-destructive: only opens editors; never moves/writes user files.
# ===========================================================================

$ErrorActionPreference = 'Stop'

# Root is the parent of _hub.
$Root = Split-Path -LiteralPath $PSScriptRoot -Parent

# Folders that are never offered as "projects" (system / shared / non-project).
$SystemDirs = @(
    '_hub', '_templates', '_agent_bridge', '_Library',
    '99_Installers', 'Chats', 'Shared_Libraries_&_Tools', '.vscode', '.git'
)

function Test-CodeCli {
    $cmd = Get-Command code -ErrorAction SilentlyContinue
    return [bool]$cmd
}

function Open-InCode {
    param([string]$Path, [switch]$Reuse)
    if (-not (Test-CodeCli)) {
        Write-Host ""
        Write-Host "[vscode_hub] The 'code' command was not found on PATH." -ForegroundColor Yellow
        Write-Host "             In VS Code run: Ctrl+Shift+P -> 'Shell Command: Install code command in PATH'." -ForegroundColor Yellow
        Write-Host "             Target was:" -ForegroundColor Yellow
        Write-Host "             $Path"
        return
    }
    if ($Reuse) {
        & code "$Path"          # reuse current window
    } else {
        & code -n "$Path"       # new window, isolated to this project
    }
    Write-Host ""
    Write-Host "[vscode_hub] Opening: $Path" -ForegroundColor Green
}

function Get-Projects {
    # A project = top-level dir carrying the taxonomy marker 01_Firmware,
    # excluding the system/shared folders. Future scaffolded projects qualify
    # automatically. Sorted alphabetically.
    Get-ChildItem -LiteralPath $Root -Directory |
        Where-Object { $SystemDirs -notcontains $_.Name } |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName '01_Firmware') } |
        Sort-Object Name
}

function Show-Menu {
    $projects = @(Get-Projects)

    Clear-Host
    Write-Host "===========================================================" -ForegroundColor Cyan
    Write-Host "  VS Code Engineering Hub  --  choose what to open" -ForegroundColor Cyan
    Write-Host "  Root: $Root" -ForegroundColor DarkGray
    Write-Host "===========================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  Projects (open one in its own window):" -ForegroundColor White

    if ($projects.Count -eq 0) {
        Write-Host "    (none detected -- scaffold one with _hub\new_project.ps1)" -ForegroundColor DarkGray
    } else {
        for ($i = 0; $i -lt $projects.Count; $i++) {
            Write-Host ("    [{0}]  {1}" -f ($i + 1), $projects[$i].Name)
        }
    }

    Write-Host ""
    Write-Host "  Workspaces / areas:" -ForegroundColor White
    Write-Host "    [W]  Master_Brain.code-workspace  (full multi-root cockpit)"
    Write-Host "    [R]  Projects root  (bare folder, inherits .vscode\settings.json)"
    Write-Host "    [S]  Shared_Libraries_&_Tools"
    Write-Host "    [H]  _hub  (automation scripts)"
    Write-Host ""
    Write-Host "    [Q]  Quit"
    Write-Host ""

    $choice = Read-Host "Select"
    $choice = ($choice + '').Trim()

    switch -Regex ($choice) {
        '^[Qq]$' { return $false }
        '^[Ww]$' {
            $ws = Join-Path $Root 'Master_Brain.code-workspace'
            if (Test-Path -LiteralPath $ws) { Open-InCode -Path $ws -Reuse }
            else { Write-Host "[vscode_hub] Master_Brain.code-workspace not found." -ForegroundColor Yellow }
            return $false
        }
        '^[Rr]$' { Open-InCode -Path $Root -Reuse; return $false }
        '^[Ss]$' {
            $p = Join-Path $Root 'Shared_Libraries_&_Tools'
            if (Test-Path -LiteralPath $p) { Open-InCode -Path $p } else { Write-Host "[vscode_hub] Not found: $p" -ForegroundColor Yellow }
            return $false
        }
        '^[Hh]$' { Open-InCode -Path $PSScriptRoot; return $false }
        '^\d+$' {
            $idx = [int]$choice - 1
            if ($idx -ge 0 -and $idx -lt $projects.Count) {
                Open-InCode -Path $projects[$idx].FullName
            } else {
                Write-Host "[vscode_hub] No option [$choice]." -ForegroundColor Yellow
            }
            return $false
        }
        default {
            Write-Host "[vscode_hub] Unrecognized choice: '$choice'" -ForegroundColor Yellow
            return $false
        }
    }
}

# Single pass: show menu, act, exit. (The .bat keeps the window open so you can
# read the confirmation; re-run it to open another project.)
$null = Show-Menu
Write-Host ""

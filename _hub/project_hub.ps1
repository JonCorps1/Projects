<#
    project_hub.ps1  --  The Projects Engineering Hub (cross-software cockpit).
    ---------------------------------------------------------------------------
    The "first thing you see": a menu that greets you with your AI agents and
    routes you to scaffold / open / sort / sync, and to compose ONE shared prompt
    that every agent (Claude Code, Copilot, Gemini) reads from the project files.

    NOTE on "agents talking to each other": there is no vendor API that lets
    Gemini, Copilot, and Claude chat autonomously. The real, working pattern --
    and what option [5] implements -- is a SHARED CONTEXT BUFFER: one prompt is
    written into the project's PROMPTS.md / CLAUDE.md, and each agent reads it.

    Defensive: any bad input or error reprints the menu, never crashes.
    ASCII-only by design.
#>
$ErrorActionPreference = 'Continue'
$HubDir = $PSScriptRoot
$Root   = Split-Path -Parent $HubDir

function Get-Projects {
    Get-ChildItem -LiteralPath $Root -Directory -Force |
        Where-Object { $_.Name -notmatch '^[._]' -and $_.Name -ne '99_Installers' } |
        Select-Object -ExpandProperty Name
}

function Show-Header {
    Clear-Host
    Write-Host ""
    Write-Host "  ============================================================"
    Write-Host "       P R O J E C T S   E N G I N E E R I N G   H U B"
    Write-Host "         multi-agent cockpit : Claude . Copilot . Gemini"
    Write-Host "  ============================================================"
    Write-Host "    Root : $Root"
    Write-Host "  ------------------------------------------------------------"
    Write-Host "    Your AI agents are standing by. What do you want to build?"
    Write-Host "  ------------------------------------------------------------"
    Write-Host "    [1]  New project   (scaffold full multi-software structure)"
    Write-Host "    [2]  Open project  (in VS Code)"
    Write-Host "    [3]  Sort loose files  (DRY-RUN preview)"
    Write-Host "    [4]  Sort loose files  (APPLY - moves files, every move logged)"
    Write-Host "    [5]  Compose a shared AI prompt  (all agents read it)"
    Write-Host "    [6]  Sync workspace to GitHub  (two-way: pull + commit + push)"
    Write-Host "    [7]  List projects"
    Write-Host "    [0]  Exit"
    Write-Host "  ============================================================"
}

function Compose-Prompt {
    $ps = @(Get-Projects)
    if ($ps.Count -eq 0) { Write-Host "  No projects yet. Use [1] first."; Read-Host "  [Enter]"; return }
    for ($i=0; $i -lt $ps.Count; $i++) { Write-Host ("    [{0}] {1}" -f ($i+1), $ps[$i]) }
    $sel = (Read-Host "  Project #").Trim(); $n = 0
    if (-not ([int]::TryParse($sel,[ref]$n) -and $n -ge 1 -and $n -le $ps.Count)) { Write-Host "  cancelled"; return }
    $projName = $ps[$n-1]
    $proj = Join-Path $Root $projName
    $task = (Read-Host "  Describe the task for your agents").Trim()
    if (-not $task) { Write-Host "  cancelled"; return }
    $stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    $entry = @"

## $stamp
**Task:** $task

**Routing for this task:**
- Claude Code (executor): implement / refactor / run MATLAB MCP validations.
- GitHub Copilot (inline): autocomplete within the files Claude opens.
- Gemini (architect): hold the system-level physics / control matrices.

Shared context: read CLAUDE.md + WORKSPACE_BRIDGE.md in this project root.
"@
    $promptsFile = Join-Path $proj 'PROMPTS.md'
    if (-not (Test-Path -LiteralPath $promptsFile)) {
        "# Shared Agent Prompt Log - $projName`r`n`r`nEvery agent reads this file for the live task context.`r`n" |
            Out-File -LiteralPath $promptsFile -Encoding utf8
    }
    $entry | Out-File -LiteralPath $promptsFile -Append -Encoding utf8
    Write-Host ""
    Write-Host "  [OK] Logged to $($promptsFile.Replace($Root,'.'))"
    Write-Host "  Paste this into Gemini / Copilot Chat to sync them to the same task:"
    Write-Host "  ------------------------------------------------------------"
    Write-Host "  Project: $projName"
    Write-Host "  Task: $task"
    Write-Host "  Read CLAUDE.md, WORKSPACE_BRIDGE.md and PROMPTS.md in the project"
    Write-Host "  root for the shared context before responding."
    Write-Host "  ------------------------------------------------------------"
    Read-Host "  [Enter] to continue"
}

$go = $true
while ($go) {
    try {
        Show-Header
        $choice = (Read-Host "  Select").Trim()
        switch ($choice) {
            '1' {
                $nm = (Read-Host "  New project name (blank cancels)").Trim()
                if ($nm) { & (Join-Path $HubDir 'new_project.ps1') -Name $nm; Read-Host "  [Enter] to continue" }
            }
            '2' {
                $ps = @(Get-Projects)
                for ($i=0; $i -lt $ps.Count; $i++) { Write-Host ("    [{0}] {1}" -f ($i+1), $ps[$i]) }
                $sel = (Read-Host "  Open which #").Trim(); $n = 0
                if ([int]::TryParse($sel,[ref]$n) -and $n -ge 1 -and $n -le $ps.Count) {
                    $target = Join-Path $Root $ps[$n-1]
                    if (Get-Command code -ErrorAction SilentlyContinue) { Start-Process code -ArgumentList "`"$target`"" }
                    else { Start-Process explorer.exe $target }
                }
            }
            '3' { & (Join-Path $HubDir 'sort_projects.ps1'); Read-Host "  [Enter] to continue" }
            '4' {
                Write-Host "  This MOVES loose files into tracks (every move is logged, recoverable)."
                if ((Read-Host "  Type YES to proceed") -eq 'YES') { & (Join-Path $HubDir 'sort_projects.ps1') -Apply }
                Read-Host "  [Enter] to continue"
            }
            '5' { Compose-Prompt }
            '6' { & (Join-Path $HubDir 'sync_workstation.ps1'); Read-Host "  [Enter] to continue" }
            '7' { Get-Projects | ForEach-Object { Write-Host "    - $_" }; Read-Host "  [Enter] to continue" }
            '0' { $go = $false; Clear-Host; Write-Host "`n  Hub closed. Type  open_hub  or run open_hub.bat to reopen.`n" }
            default { Write-Host "  [!] '$choice' is not a valid choice."; Start-Sleep -Milliseconds 800 }
        }
    } catch {
        Write-Host "  [!] recovered from error: $($_.Exception.Message)"
        Read-Host "  [Enter] to continue"
    }
}

<#
    git_projects_mirror.ps1  --  Mirror the Projects master root to GitHub.
    ---------------------------------------------------------------------------
    Each run:  git add -A  ->  commit ONLY if something changed (timestamped)
               ->  push to 'origin' if a remote exists (skips cleanly if not).
    Safe by design: never force-pushes, never rewrites history, never blocks.
    All output is appended to logs\mirror.log.  ASCII-only.

    Run manually:  powershell -ExecutionPolicy Bypass -File _hub\git_projects_mirror.ps1
#>
$ErrorActionPreference = 'Continue'
$HubDir   = $PSScriptRoot
$RepoRoot = Split-Path -Parent $HubDir
$LogFile  = Join-Path $HubDir 'logs\mirror.log'

function Write-Log { param([string]$m)
    $stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    "$stamp  $m" | Out-File -FilePath $LogFile -Append -Encoding utf8
}

Set-Location $RepoRoot
if (-not (Test-Path (Join-Path $RepoRoot '.git'))) {
    Write-Log "ERROR: $RepoRoot is not a git repo. Run 'git init' here first."
    Write-Host "[ERROR] Not a git repo yet. Run: git init  (in the Projects root)"
    exit 1
}

git add -A 2>&1 | Out-Null
git diff --cached --quiet
if ($LASTEXITCODE -eq 0) {
    Write-Log "No changes - nothing to commit."
    Write-Host "[OK] No changes to commit."
} else {
    $msg = "Auto-mirror: " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    git commit -m $msg 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) { Write-Log "Committed: $msg"; Write-Host "[OK] Committed: $msg" }
    else { Write-Log "WARNING: commit failed."; Write-Host "[!] commit failed." }
}

$hasOrigin = (git remote) -split "`n" | Where-Object { $_.Trim() -eq 'origin' }
if (-not $hasOrigin) {
    Write-Log "No 'origin' remote - local commit kept, push skipped."
    Write-Host "[i] No GitHub remote yet. Link one: git remote add origin <url>; git push -u origin main"
    exit 0
}
$branch = (git rev-parse --abbrev-ref HEAD 2>$null); if (-not $branch) { $branch = 'main' }
git push origin $branch 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) { Write-Log "Pushed to origin/$branch."; Write-Host "[OK] Pushed to origin/$branch." }
else { Write-Log "WARNING: push failed (auth/network/first -u). Local commits are safe."; Write-Host "[!] push failed - local commits safe." }

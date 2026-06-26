<#
    sync_workstation.ps1  --  Cross-device GitHub sync for the Projects root.
    ---------------------------------------------------------------------------
    Two-way sync so the PC and the Laptop always converge on the same state:

      1. git add -A  ->  commit ONLY if something changed
                         (msg: "Automated Workstation Sync: <timestamp> (<host>)").
                         If the commit FAILS (e.g. user.name/email unset, hook
                         rejects) the run STOPS - nothing is half-synced.
      2. fetch origin  ->  pull --rebase --autostash  (replay local work on top of
                           whatever the OTHER device pushed). On a real rebase
                           CONFLICT it aborts the rebase and skips the push; on a
                           network/auth failure it reports that accurately and
                           leaves the tree untouched. Never a broken repo.
      3. push  (uses -u on the very first push).

    Detached HEAD -> the run is SKIPPED (never commits onto a dangling HEAD that
    could strand work). Safe by design: never force-pushes, never rewrites pushed
    history, never blocks.  No origin yet? Local commit is kept, push skipped.
    -Quiet : silent telemetry (no console output; still logs). Scheduled task uses it.
    Logs -> logs\sync.log ; failures also -> logs\.sync_errors.log.

    Run manually:  powershell -ExecutionPolicy Bypass -File _hub\sync_workstation.ps1
    First-time remote link:  git remote add origin <url>   (see README / final report)
    ASCII-only (PowerShell 5.1 misreads non-ASCII bytes).
#>
param([switch]$Quiet)

$ErrorActionPreference = 'Continue'
$HubDir   = $PSScriptRoot
$RepoRoot = Split-Path -Parent $HubDir
$LogDir   = Join-Path $HubDir 'logs'
$LogFile  = Join-Path $LogDir 'sync.log'
$ErrFile  = Join-Path $LogDir '.sync_errors.log'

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

Set-Location -LiteralPath $RepoRoot
if (-not (Test-Path -LiteralPath (Join-Path $RepoRoot '.git'))) {
    Say "[ERROR] Not a git repo. Run: git init  (in the Projects root)"
    Write-Err "Not a git repo at $RepoRoot"; exit 1
}

$host_ = $env:COMPUTERNAME

# Resolve the current branch. symbolic-ref returns the branch on a normal branch
# AND on an unborn branch (fresh repo, no commits yet); it returns empty + nonzero
# ONLY on a detached HEAD -> which we refuse to sync, to avoid stranding commits.
$branch = (git symbolic-ref --short -q HEAD)
if (-not $branch) {
    Say "[ERROR] Detached HEAD - not on a branch. Skipping sync to avoid stranding commits."
    Say "        Check out a branch first:  git checkout main"
    Write-Err "Detached HEAD on $host_ - sync skipped (no commit/push)."
    exit 1
}

Write-Log "=== Sync start  branch=$branch host=$host_ ==="

# --- 1. capture local work ---------------------------------------------------
git add -A 2>&1 | Out-Null
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
    $msg = "Automated Workstation Sync: " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + " ($host_)"
    git commit -m $msg 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Say "[OK] Committed: $msg"; Write-Log "Committed: $msg"
    } else {
        Say "[!] commit failed (check git user.name/email or a rejecting hook). Skipping remote sync."
        Write-Err "commit failed on $host_ - sync aborted, tree left as-is."
        exit 1
    }
} else {
    Say "[OK] No local changes to commit."; Write-Log "No local changes."
}

# --- 2/3. remote sync --------------------------------------------------------
$hasOrigin = (git remote) -split "`n" | Where-Object { $_.Trim() -eq 'origin' }
if (-not $hasOrigin) {
    Say "[i] No GitHub remote yet. Link one:"
    Say "    git remote add origin <url>; git push -u origin $branch"
    Write-Log "No origin remote - local commit kept, push skipped."
    exit 0
}

# Pull the alternate device's work first (only if the remote branch exists).
git fetch origin 2>&1 | Out-Null
$remoteHasBranch = (git ls-remote --heads origin $branch 2>$null)
if ($remoteHasBranch) {
    Say "[..] Rebasing local work onto origin/$branch ..."
    git pull --rebase --autostash origin $branch 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        # Only a real rebase-in-progress is a conflict; otherwise it was network/auth.
        $rm = (git rev-parse --git-path rebase-merge 2>$null)
        $ra = (git rev-parse --git-path rebase-apply 2>$null)
        $inRebase = ($rm -and (Test-Path -LiteralPath $rm)) -or ($ra -and (Test-Path -LiteralPath $ra))
        if ($inRebase) {
            git rebase --abort 2>&1 | Out-Null
            Say "[!] Rebase conflict - aborted. Local commits are safe; push skipped."
            Say "    Resolve manually:  git pull --rebase origin $branch"
            Write-Err "Rebase conflict on $host_ for $branch - aborted, push skipped."
            Write-Log "Rebase conflict - aborted, push skipped."
        } else {
            Say "[!] Pull failed (network/auth). Working tree unchanged; push skipped."
            Write-Err "Pull failed (non-conflict) on $host_ for $branch - tree unchanged."
            Write-Log "Pull failed (network/auth) - push skipped."
        }
        exit 2
    }
    Write-Log "Rebase OK (incorporated remote changes)."
}

# --- push --------------------------------------------------------------------
$hasUpstream = (git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null)
if ($hasUpstream) { git push origin $branch 2>&1 | Out-Null }
else { git push -u origin $branch 2>&1 | Out-Null }

if ($LASTEXITCODE -eq 0) { Say "[OK] Pushed to origin/$branch."; Write-Log "Pushed to origin/$branch." }
else { Say "[!] push failed (auth/network). Local commits are safe."; Write-Err "push failed on $host_ for $branch" }

Write-Log "=== Sync done ==="

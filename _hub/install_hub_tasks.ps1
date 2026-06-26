<#
    install_hub_tasks.ps1  --  Register Projects-workspace automation tasks.
    ---------------------------------------------------------------------------
    Registers (as the CURRENT user, no admin):
      * Projects_Workstation_Sync : sync_workstation.ps1 -Quiet, every 10 min + at
                                    logon (two-way GitHub sync across PC + Laptop).
      * Projects_File_Sorter      : sort_projects.ps1 -Apply -Quiet, hourly  (ONLY if you
                                  pass -WithSorter; off by default so nothing
                                  moves on its own until you have reviewed a
                                  dry-run and explicitly opted in).

    Run once:  powershell -ExecutionPolicy Bypass -File _hub\install_hub_tasks.ps1
    With auto-sorter:  ... _hub\install_hub_tasks.ps1 -WithSorter
    Remove:    powershell -ExecutionPolicy Bypass -File _hub\uninstall_hub_tasks.ps1

    NOTE: Task registration must run from YOUR interactive session. An automation
    sandbox is denied (HRESULT 0x80070005). If you see "Access is denied", just
    run this file yourself from a normal PowerShell window.
#>
param([switch]$WithSorter)
$ErrorActionPreference = 'Stop'

$HubDir = $PSScriptRoot
$SyncPs = Join-Path $HubDir 'sync_workstation.ps1'
$SortPs = Join-Path $HubDir 'sort_projects.ps1'

# Migration: remove the superseded mirror task if it lingers from a prior install.
if (Get-ScheduledTask -TaskName 'Projects_GitHub_Mirror' -ErrorAction SilentlyContinue) {
    Unregister-ScheduledTask -TaskName 'Projects_GitHub_Mirror' -Confirm:$false
    Write-Host "[i] Removed legacy task: Projects_GitHub_Mirror (replaced by Projects_Workstation_Sync)"
}

function Register-Hub {
    param([string]$TaskName, [string]$ScriptPath, [string]$ExtraArgs, [string]$Desc)
    if (-not (Test-Path -LiteralPath $ScriptPath)) { throw "Missing script: $ScriptPath" }
    $arg = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$ScriptPath`" $ExtraArgs"
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg
    $trigLogon = New-ScheduledTaskTrigger -AtLogOn
    $trigEvery = New-ScheduledTaskTrigger -Once -At (Get-Date) `
        -RepetitionInterval (New-TimeSpan -Minutes 10) -RepetitionDuration (New-TimeSpan -Days 3650)
    $principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive
    $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
        -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 30)
    if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
    }
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger @($trigLogon, $trigEvery) `
        -Principal $principal -Settings $settings -Description $Desc | Out-Null
    Write-Host "[OK] Registered task: $TaskName"
}

Register-Hub -TaskName 'Projects_Workstation_Sync' -ScriptPath $SyncPs -ExtraArgs '-Quiet' `
    -Desc 'Two-way GitHub sync of the Projects workspace across PC + Laptop (every 10 min + at logon).'

if ($WithSorter) {
    # Hourly auto-apply sorter. Every move is logged (logs\sort.log) and recoverable.
    $sortAction = New-ScheduledTaskAction -Execute 'powershell.exe' `
        -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$SortPs`" -Apply -Quiet"
    $sortTrig = New-ScheduledTaskTrigger -Once -At (Get-Date) `
        -RepetitionInterval (New-TimeSpan -Hours 1) -RepetitionDuration (New-TimeSpan -Days 3650)
    $principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive
    $settings  = New-ScheduledTaskSettingsSet -StartWhenAvailable -MultipleInstances IgnoreNew `
        -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
    if (Get-ScheduledTask -TaskName 'Projects_File_Sorter' -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName 'Projects_File_Sorter' -Confirm:$false
    }
    Register-ScheduledTask -TaskName 'Projects_File_Sorter' -Action $sortAction -Trigger $sortTrig `
        -Principal $principal -Settings $settings `
        -Description 'Auto-sort loose Projects files into tracks hourly (logged, recoverable).' | Out-Null
    Write-Host "[OK] Registered task: Projects_File_Sorter (hourly -Apply)"
} else {
    Write-Host "[i] Auto-sorter NOT installed. Review a dry-run first (run sort_projects.ps1),"
    Write-Host "    then re-run this with -WithSorter when you are happy with the plan."
}
Write-Host "[done] Logs: $(Join-Path $HubDir 'logs')"

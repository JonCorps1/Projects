<#
    uninstall_hub_tasks.ps1  --  Remove the Projects-workspace scheduled tasks.
    Run:  powershell -ExecutionPolicy Bypass -File _hub\uninstall_hub_tasks.ps1
#>
$ErrorActionPreference = 'Continue'
foreach ($t in @('Projects_Workstation_Sync','Projects_GitHub_Mirror','Projects_File_Sorter')) {
    if (Get-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $t -Confirm:$false
        Write-Host "[OK] Removed task: $t"
    } else {
        Write-Host "[i] Not present: $t"
    }
}

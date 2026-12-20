# One-time setup on Windows: link the skills now and sync at logon and every 15 minutes.
# No admin rights needed.
#
#   git clone <this repo> $HOME\Documents\Dev\skills
#   powershell -ExecutionPolicy Bypass -File $HOME\Documents\Dev\skills\scripts\install.ps1
#   ... install.ps1 -Uninstall    # stop syncing and remove the links
param([switch]$Uninstall)
$ErrorActionPreference = 'Stop'

$Repo     = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$Sync     = Join-Path $PSScriptRoot 'sync.ps1'
$TaskName = 'agent-skills-sync'

if ($Uninstall) {
  Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
  foreach ($target in @((Join-Path $HOME '.claude\skills'), (Join-Path $HOME '.agents\skills'))) {
    foreach ($item in Get-ChildItem -LiteralPath $target -Force -Directory -ErrorAction SilentlyContinue) {
      if ($item.LinkType -in 'Junction', 'SymbolicLink' -and
          ([string]@($item.Target)[0]).StartsWith("$Repo\skills\", [StringComparison]::OrdinalIgnoreCase)) {
        [IO.Directory]::Delete($item.FullName)
        Write-Host "removed $($item.FullName)"
      }
    }
  }
  Write-Host "Uninstalled. The repo at $Repo is untouched."
  exit 0
}

& $Sync

# conhost --headless keeps the scheduled run from flashing a console window.
$ps     = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$action = New-ScheduledTaskAction -Execute (Join-Path $env:SystemRoot 'System32\conhost.exe') `
  -Argument "--headless `"$ps`" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$Sync`" -Quiet"
$user   = "$env:USERDOMAIN\$env:USERNAME"
$every  = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 15)
$logon  = New-ScheduledTaskTrigger -AtLogOn -User $user
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
  -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances IgnoreNew
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited

Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $every, $logon -Settings $settings `
  -Principal $principal -Description "Sync agent skills from $Repo" -Force | Out-Null

Write-Host "Scheduled task '$TaskName': at logon and every 15 minutes."
Write-Host "Log: $HOME\.local\state\agent-skills\sync.log"

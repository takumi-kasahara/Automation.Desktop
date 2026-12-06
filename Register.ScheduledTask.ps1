<#
.SYNOPSIS
  Registers the scheduled tasks that run the scripts at logon.

.DESCRIPTION
  This script enables the Task Scheduler operational log and registers a scheduled task for every Run.cmd script whose folder name starts with a supported verb.
  Each task runs the matching Run.wsf with wscript.exe at logon and is stored in the Automation.Desktop task folder.

.NOTES
  Requires PowerShell 7 or later (the Core edition).
  Enabling the Task Scheduler operational log may require administrator privileges.
  Existing tasks are replaced.
#>
[CmdletBinding()]
param ()
if ($PSEdition -ne 'Core') {
  return
}
Set-StrictMode -Version Latest
Set-Location -LiteralPath $PSScriptRoot

$winEvent = Get-WinEvent -ListLog 'Microsoft-Windows-TaskScheduler/Operational'
if (-not $winEvent.IsEnabled) {
  $winEvent.IsEnabled = $true
  $winEvent.SaveChanges()
}
Get-ChildItem -LiteralPath '.\Scripts' -File -Recurse -Include @(
  'Run.cmd'
) |
ForEach-Object {
  $name = $($_.Directory.Name)
  if ($name -cmatch '^[A-Z][a-z]*') {
    $verb = $matches[0]
  }
  if ($verb -notin 'Optimize') {
    return
  }
  Copy-Item -LiteralPath '.templates\Run.js' -Destination $_.DirectoryName -Force -PassThru | Set-ItemProperty -Name IsReadOnly -Value $true
  Copy-Item -LiteralPath '.templates\Run.wsf' -Destination $_.DirectoryName -Force -PassThru | Set-ItemProperty -Name IsReadOnly -Value $true
  $script = $_.DirectoryName | Join-Path -ChildPath 'Run.wsf'
  $arguments = @{
    TaskName = $name
    TaskPath = '\Automation.Desktop\'
    Action   = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument (
      @(
        '//B'
        '//Nologo'
        '//Job:Run'
        "`"$script`""
      ) -join ' ')
    Settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -RunOnlyIfIdle -StartWhenAvailable -DontStopIfGoingOnBatteries -RestartOnIdle
    Trigger  = New-ScheduledTaskTrigger -AtLogOn
  }
  Register-ScheduledTask @arguments -Force
}

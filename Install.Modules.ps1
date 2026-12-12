<#
.SYNOPSIS
  Installs the modules into the current user's module folder.

.DESCRIPTION
  This script copies every module in Modules into the Modules folder next to the current user's all hosts profile, excluding test files.
  Existing files are overwritten.

.NOTES
  Requires PowerShell 7 or later (the Core edition).
#>
[CmdletBinding()]
param ()
if ($PSEdition -ne 'Core') {
  return
}
Set-StrictMode -Version Latest
Set-Location -LiteralPath $PSScriptRoot

Get-ChildItem -LiteralPath '.\Modules' -File -Filter '*.psd1' |
ForEach-Object {
  $destination = [WildcardPattern]::Escape($PROFILE.CurrentUserAllHosts) |
  Split-Path -Parent |
  Join-Path -ChildPath 'Modules' |
  Join-Path -ChildPath $_.BaseName |
  Join-Path -ChildPath (Import-PowerShellDataFile -LiteralPath $_.FullName).ModuleVersion

  "Create: $destination" | Out-Host
  if (-not (Test-Path -LiteralPath $destination)) {
    New-Item -Path $destination -ItemType Directory | Out-Null
  }
  Copy-Item -Path 'Modules\*' -Destination $destination -Exclude '*.Tests.ps1' -Recurse -Force -PassThru
}

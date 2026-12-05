<#
.SYNOPSIS
  Builds the modules and creates NuGet packages.

.DESCRIPTION
  This script publishes the module project to Modules with dotnet publish, validates every module manifest in Modules, and packages the modules into the Bin folder.
  The script changes its working directory to the script root before processing and exits when the build or a validation fails.

.NOTES
  Requires PowerShell 7 or later (the Core edition).
  Requires the .NET SDK and the Microsoft.PowerShell.PSResourceGet module.
#>
[CmdletBinding()]
param ()
Set-StrictMode -Version Latest
Set-Location -LiteralPath $PSScriptRoot
if ($PSEdition -ne 'Core') {
  return
}

$bin = '.\Bin'
if (-not (Test-Path -LiteralPath $bin)) {
  New-Item -Path $bin -ItemType Directory | Out-Null
}

$csproj = '.\Lib\Automation.Desktop\Automation.Desktop.csproj'
dotnet.exe publish $csproj --output '.\Modules'
if ($LASTEXITCODE -ne 0) {
  exit $LASTEXITCODE
}

Get-ChildItem -Path '.\Modules\*.psd1' -File |
ForEach-Object {
  try {
    Test-ModuleManifest -Path $_ -ErrorAction Stop
  } catch {
    Write-Warning -Message $_.Exception.Message
    exit 1
  }
  Compress-PSResource -Path '.\Modules' -DestinationPath '.\Bin' -PassThru
}

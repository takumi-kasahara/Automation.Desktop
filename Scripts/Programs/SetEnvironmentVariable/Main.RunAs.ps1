#Requires -RunAsAdministrator
using namespace System.IO
using namespace System.Management.Automation
<#
.SYNOPSIS
  Cleans and optimizes environment variables.

.DESCRIPTION
  This script cleans and optimizes environment variables by removing invalid paths, expanding environment variable references, and adding missing application paths.
  It exports current environment variables to temporary registry files for backup.

.NOTES
  Requires admin privileges to modify machine-level environment variables.
  The script exports user and machine environment variables to temporary `.reg` files.
#>
[CmdletBinding()]
param ()
Set-StrictMode -Version Latest
Set-Location -LiteralPath $PSScriptRoot

function Test-TrustedDirectory {
  <#
  .SYNOPSIS
    Tests whether a directory is located under an administrator-controlled root.

  .PARAMETER Path
    The directory path to test.
  #>
  [CmdletBinding()]
  [OutputType([bool])]
  param (
    [Parameter(Mandatory)]
    [string]
    $Path
  )
  $separator = [Path]::DirectorySeparatorChar
  $roots = @(
    $env:ProgramFiles
    ${env:ProgramFiles(x86)}
    $env:SystemRoot
  ) |
  Where-Object { -not [string]::IsNullOrEmpty($_) } |
  ForEach-Object { $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($_).TrimEnd('\') + $separator }
  $target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path).TrimEnd('\') + $separator
  return @($roots | Where-Object { $target.StartsWith($_, [StringComparison]::OrdinalIgnoreCase) }).Count -gt 0
}
function Get-ApplicationDirectory {
  <#
  .SYNOPSIS
    Gets directories of applications that are missing from the current PATH.

  .DESCRIPTION
    Discovers each application in the specified scope and returns its parent directory when it is not already resolvable.
    Machine scope only returns administrator-controlled directories so that user-writable locations cannot leak into the machine PATH.

  .PARAMETER Name
    The application file names to look for.

  .PARAMETER Scope
    Specifies which applications to discover: 'Machine' searches machine-wide locations and only returns administrator-controlled directories, or 'User' searches the App Paths of the current user.
  #>
  [CmdletBinding()]
  [OutputType([string[]])]
  param (
    [Parameter(Mandatory)]
    [string[]]
    $Name,
    [Parameter(Mandatory)]
    [ValidateSet('Machine', 'User')]
    [string]
    $Scope
  )
  $Name |
  Where-Object { -not (Get-Command -Name $_ -ErrorAction SilentlyContinue) } |
  ForEach-Object {
    $appName = $_
    $appPath = if ($Scope -eq 'Machine') {
      Find-Application -Name $appName 2>$null | Select-Object -First 1
    } else {
      $null
    }
    if ([string]::IsNullOrEmpty($appPath)) {
      $appPath = Get-Application -Scope $Scope 2>$null |
      Where-Object -Property Name -Like $appName |
      Select-Object -ExpandProperty Path -First 1
    }
    if ([string]::IsNullOrEmpty($appPath)) {
      Write-Warning -Message "$appName not found."
      return
    }
    $parent = Split-Path -Path $appPath -Parent
    if (-not $parent -or -not (Test-Path -LiteralPath $parent -PathType Container)) {
      return
    }
    if ($Scope -eq 'Machine') {
      if (-not (Test-TrustedDirectory -Path $parent)) {
        Write-Warning -Message "$parent is not a trusted directory."
        return
      }
      if (Test-IsWritableByNonAdmin -LiteralPath $parent) {
        Write-Warning -Message "$parent is writable by non-administrators."
        return
      }
    }
    return $parent
  } |
  Sort-Object -Stable -Unique -CaseSensitive
}

$applications = @(
  '7z.exe'
  'AutoHotkey.exe'
  'bleachbit_console.exe'
  'qpdf.exe'
)

& {
  $backupPath = $env:TEMP | Join-Path -ChildPath "User.$(Get-Date -Format 'yyyyMMddHHmmss').reg"
  reg.exe export 'HKCU\Environment' $backupPath /y >$null
  if ($LASTEXITCODE -ne 0) {
    Write-Error -Message 'Failed to export user environment.'
    return
  }
  $user = @(
    [Environment]::GetEnvironmentVariable('Path', [EnvironmentVariableTarget]::User) -split ';' |
    ForEach-Object { $_.Trim() -replace '\\$' } |
    Where-Object { ![string]::IsNullOrEmpty($_) } |
    Where-Object {
      if ((Test-Path -LiteralPath $_) -or (Test-Path -LiteralPath ([Environment]::ExpandEnvironmentVariables($_)))) {
        return $true
      }
      Write-Warning -Message "$_ not found."
      return $false
    } |
    ForEach-Object { [Environment]::ExpandEnvironmentVariables($_) }
  ) | Sort-Object -Stable -Unique -CaseSensitive
  $added = @(
    Get-ApplicationDirectory -Name $applications -Scope User |
    Where-Object { [Environment]::ExpandEnvironmentVariables($_) -notin $user }
  )
  if ($added.Count -gt 0) {
    $user += $added
    $added | ForEach-Object { "Added: $_" | Out-Host }
  }
  $user | Out-Host
  [Environment]::SetEnvironmentVariable('Path', ($user -join ';'), [EnvironmentVariableTarget]::User)
}
& {
  $backupPath = $env:TEMP | Join-Path -ChildPath "Machine.$(Get-Date -Format 'yyyyMMddHHmmss').reg"
  reg.exe export 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' $backupPath /y >$null
  if ($LASTEXITCODE -ne 0) {
    Write-Error -Message 'Failed to export machine environment.'
    return
  }
  $machine = @(
    [Environment]::GetEnvironmentVariable('Path', [EnvironmentVariableTarget]::Machine) -split ';' |
    ForEach-Object { $_.Trim() -replace '\\$' } |
    Where-Object { ![string]::IsNullOrEmpty($_) } |
    Where-Object {
      if ((Test-Path -LiteralPath $_) -or (Test-Path -LiteralPath ([Environment]::ExpandEnvironmentVariables($_)))) {
        return $true
      }
      Write-Warning -Message "$_ not found."
      return $false
    } |
    ForEach-Object { [Environment]::ExpandEnvironmentVariables($_) }
  ) | Sort-Object -Stable -Unique -CaseSensitive
  $added = @(
    Get-ApplicationDirectory -Name $applications -Scope Machine |
    Where-Object { [Environment]::ExpandEnvironmentVariables($_) -notin $machine }
  )
  if ($added.Count -gt 0) {
    $machine += $added
    $added | ForEach-Object { "Added: $_" | Out-Host }
  }
  $machine = $machine | Sort-Object -Stable -Unique -CaseSensitive
  $machine | Out-Host
  [Environment]::SetEnvironmentVariable('Path', ($machine -join ';'), [EnvironmentVariableTarget]::Machine)
}

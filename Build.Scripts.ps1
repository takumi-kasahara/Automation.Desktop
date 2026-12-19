#Requires -PSEdition Core
<#
.SYNOPSIS
  Generates the launcher scripts for the entry points.

.DESCRIPTION
  This script copies the Run.cmd launcher into every script folder that contains a Main.cmd, Main.RunAs.cmd, Main.ps1, or Main.RunAs.ps1 entry point, and the Run.wsf launcher into every folder that contains a Main.js entry point.
  Generated launchers are overwritten and marked read-only on every run.

.NOTES
  Run this script before installing the scripts, or run Install.Scripts.ps1 which invokes it.
#>
[CmdletBinding()]
param ()
Set-StrictMode -Version Latest
Set-Location -LiteralPath $PSScriptRoot

Get-ChildItem -LiteralPath '.\Scripts' -File -Recurse -Include @(
  '*.cmd'
  '*.ps1'
  '*.js'
) |
ForEach-Object {
  if ($_.Name -eq 'Run.cmd') {
    return
  }
  if ($_.Name -eq 'Run.wsf') {
    return
  }
  $directoryName = $_.DirectoryName
  $items = switch -Exact -CaseSensitive ($_.Name) {
    { $_ -cin 'Main.cmd', 'Main.RunAs.cmd', 'Main.ps1', 'Main.RunAs.ps1' } {
      Copy-Item -LiteralPath '.\.templates\Run.cmd' -Destination $directoryName -Force -PassThru
    }
    { $_ -cin 'Main.js' } {
      Copy-Item -LiteralPath '.\.templates\Run.wsf' -Destination $directoryName -Force -PassThru
    }
    default {
      return
    }
  }
  $items |
  ForEach-Object {
    $_ | Set-ItemProperty -Name IsReadOnly -Value $true
    return $_
  }
} | Out-Host

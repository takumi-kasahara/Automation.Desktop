[CmdletBinding()]
param ()
Set-StrictMode -Version Latest

Describe 'StringMetric.cs' {
  It 'compiles' {
    Add-Type -LiteralPath ($PSScriptRoot | Join-Path -ChildPath 'StringMetric.cs')

    'StringMetric.Edit' -as [type] | Should-NotBeNull
    'StringMetric.LCS' -as [type] | Should-NotBeNull
  }
}

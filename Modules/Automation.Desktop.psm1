using namespace System.Collections
using namespace System.Management.Automation
using namespace System.Management.Automation.Language

Get-ChildItem -LiteralPath $PSScriptRoot -File -Filter '*.dll' |
ForEach-Object { Add-Type -LiteralPath $_.FullName }
Get-ChildItem -LiteralPath ($PSScriptRoot | Join-Path -ChildPath 'Functions') -File -Filter '*.cs' |
ForEach-Object { Add-Type -LiteralPath $_.FullName }
Get-ChildItem -LiteralPath ($PSScriptRoot | Join-Path -ChildPath 'Functions') -File -Filter '*.ps1' |
Where-Object { $_.BaseName -notlike '*.Tests' } |
ForEach-Object { . $_.FullName }

# https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/register-argumentcompleter?view=powershell-7.6
Register-ArgumentCompleter -CommandName @(
  'Set-OpenXmlPackageProperty'
) -ParameterName 'Name' -ScriptBlock {
  param (
    [string]
    $CommandName,
    [string]
    $ParameterName,
    [string]
    $WordToComplete,
    [CommandAst]
    $CommandAst,
    [ICollection]
    $FakeBoundParameters
  )
  $null = @($CommandName, $ParameterName, $CommandAst)
  if ($FakeBoundParameters.ContainsKey('Custom') -and $FakeBoundParameters['Custom']) {
    return
  }
  $propertyNames = @(
    'Title'
    'Subject'
    'Creator'
    'Keywords'
    'Description'
    'LastModifiedBy'
    'Revision'
    'LastPrinted'
    'Created'
    'Modified'
    'Category'
    'Identifier'
    'ContentType'
    'Language'
    'Version'
    'ContentStatus'
  )
  $prefix = ([string]$WordToComplete).TrimStart([char[]]@('"', "'"))
  $propertyNames |
  Where-Object { $_.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) } |
  ForEach-Object {
    $completionText = if ($_ -match '\s') {
      "'$_'"
    } else {
      $_
    }
    [CompletionResult]::new($completionText, $_, [CompletionResultType]::ParameterValue, $_)
  }
}

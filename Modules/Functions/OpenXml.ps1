using namespace DocumentFormat.OpenXml.Packaging
using namespace System.Collections
using namespace System.Diagnostics.CodeAnalysis
using namespace System.IO
using namespace System.Management.Automation
using namespace System.Reflection

Set-StrictMode -Version Latest

#region Classes
enum OpenXmlDocumentType {
  Spreadsheet
  Presentation
  Wordprocessing
}
class OpenXmlPackageProperty {
  [string]$Path
  [OpenXmlDocumentType]$DocumentType
  [string]$Title
  [string]$Subject
  [string]$Creator
  [string]$Keywords
  [string]$Description
  [string]$LastModifiedBy
  [string]$Revision
  [Nullable[datetime]]$LastPrinted
  [Nullable[datetime]]$Created
  [Nullable[datetime]]$Modified
  [string]$Category
  [string]$Identifier
  [string]$ContentType
  [string]$Language
  [string]$Version
  [string]$ContentStatus
}
#endregion
#region Private
function Get-OpenXmlDocumentType {
  <#
  .SYNOPSIS
    Resolves the Open XML document type from a file extension.

  .DESCRIPTION
    Returns the `OpenXmlDocumentType` that matches the specified file extension, or `$null` when the extension is not supported.
    The extension is evaluated with `Test-SpreadsheetExtension`, `Test-PresentationExtension`, and `Test-WordprocessingExtension`.

  .PARAMETER LiteralPath
    Specifies the literal path of the file to evaluate.

  .OUTPUTS
    System.Nullable`1[OpenXmlDocumentType]
    The matching document type, or `$null` when the extension is not supported.
  #>
  [CmdletBinding()]
  [OutputType([Nullable[OpenXmlDocumentType]])]
  param (
    [Parameter(Mandatory)]
    [string]
    $LiteralPath
  )
  if (Test-SpreadsheetExtension -LiteralPath $LiteralPath) {
    return [OpenXmlDocumentType]::Spreadsheet
  }
  if (Test-PresentationExtension -LiteralPath $LiteralPath) {
    return [OpenXmlDocumentType]::Presentation
  }
  if (Test-WordprocessingExtension -LiteralPath $LiteralPath) {
    return [OpenXmlDocumentType]::Wordprocessing
  }
  return $null
}
function ConvertTo-OpenXmlPackagePropertyValue {
  <#
  .SYNOPSIS
    Converts a value to the type of an Open XML package property.

  .DESCRIPTION
    Converts the specified value to the target property type using PowerShell language primitives.
    Date values are converted to UTC because Open XML core properties store dates in UTC.
    A `$null` value is returned unchanged so the caller can clear the property.

  .PARAMETER Name
    Specifies the package property name used in error messages.

  .PARAMETER Value
    Specifies the value to convert.

  .PARAMETER Type
    Specifies the target property type.

  .OUTPUTS
    System.Object
    The converted value, or `$null` when the input value is `$null`.
  #>
  [CmdletBinding()]
  [OutputType([object])]
  param (
    [Parameter(Mandatory)]
    [string]
    $Name,
    [Parameter(Mandatory)]
    [AllowEmptyString()]
    [AllowNull()]
    [object]
    $Value,
    [Parameter(Mandatory)]
    [type]
    $Type
  )
  if ($null -eq $Value) {
    return $null
  }
  $typeName = [Nullable]::GetUnderlyingType($Type)?.Name ?? $Type.Name
  try {
    $converted = [LanguagePrimitives]::ConvertTo($Value, $Type)
  } catch {
    throw [ArgumentException]::new("Cannot convert the value '$Value' to $typeName for the '$Name' package property.", $_.Exception)
  }
  if ($converted -is [datetime]) {
    return $converted.ToUniversalTime()
  }
  return $converted
}
#endregion
#region Public
function Get-OpenXmlPackageProperty {
  <#
  .SYNOPSIS
    Reads package properties from Open XML documents.

  .DESCRIPTION
    Opens the specified Open XML documents for read-only access and returns their package properties.

  .PARAMETER Path
    Specifies paths of the Open XML documents to read. Supports wildcards.

  .PARAMETER LiteralPath
    Specifies literal paths of the Open XML documents to read.

  .EXAMPLE
    ```powershell
    Get-OpenXmlPackageProperty -Path "$env:TEMP\Book.xlsx"
    ```

    Returns the package properties of the specified spreadsheet document.

  .EXAMPLE
    ```powershell
    Get-OpenXmlPackageProperty -Path "$env:TEMP\*.xlsx"
    ```

    Returns the package properties of every spreadsheet document in the folder.

  .EXAMPLE
    ```powershell
    Get-OpenXmlPackageProperty -LiteralPath "$env:TEMP\Document.docx"
    ```

    Returns the package properties of the specified document without treating brackets as wildcards.

  .EXAMPLE
    ```powershell
    Get-ChildItem -Path "$env:TEMP" -Include '*.xlsx', '*.pptx', '*.docx' -Recurse | Get-OpenXmlPackageProperty
    ```

    Returns the package properties of every supported Open XML document in the folder.

  .NOTES
    Requires the `DocumentFormat.OpenXml` assemblies that ship with this module.
    Supports spreadsheet, presentation, and word processing documents.

  .LINK
    https://learn.microsoft.com/en-us/dotnet/api/documentformat.openxml.packaging.openxmlpackage.packageproperties
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([OpenXmlPackageProperty])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [ValidateScript({ Test-Path -Path $_ })]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ })]
    [string[]]
    $LiteralPath
  )
  begin {
    $interfaceType = 'DocumentFormat.OpenXml.Packaging.IPackageProperties' -as [type]
    if ($null -eq $interfaceType) {
      $target = $PSCmdlet.ParameterSetName -eq 'LiteralPathSet' ? $LiteralPath : $Path
      $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
          [InvalidOperationException]::new('The Open XML assemblies are not loaded. Import the Automation.Desktop module before calling this function.')
          , 'OpenXmlAssemblyNotFound'
          , [ErrorCategory]::ObjectNotFound
          , $target
        ))
    }
  }
  process {
    $items = @(
      switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
        'PathSet' {
          Get-Item -Path $Path -Force
        }
        'LiteralPathSet' {
          Get-Item -LiteralPath $LiteralPath -Force
        }
      }
    )
    $items |
    ForEach-Object {
      $item = $_
      [Nullable[OpenXmlDocumentType]]$documentType = Get-OpenXmlDocumentType -LiteralPath $item.FullName
      if ($null -eq $documentType) {
        $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
            [NotSupportedException]::new("'$($item.FullName)' is not a supported Open XML document.")
            , 'UnsupportedOpenXmlDocument'
            , [ErrorCategory]::InvalidArgument
            , $item.FullName
          ))
      }
      try {
        $document = switch -Exact -CaseSensitive ($documentType) {
          ([OpenXmlDocumentType]::Spreadsheet) {
            [SpreadsheetDocument]::Open($item.FullName, $false)
          }
          ([OpenXmlDocumentType]::Presentation) {
            [PresentationDocument]::Open($item.FullName, $false)
          }
          ([OpenXmlDocumentType]::Wordprocessing) {
            [WordprocessingDocument]::Open($item.FullName, $false)
          }
        }
      } catch {
        $reason = $_.Exception.InnerException ?? $_.Exception
        $category = $reason -is [FileFormatException] ? [ErrorCategory]::InvalidData : [ErrorCategory]::ReadError
        $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
            [InvalidDataException]::new("Failed to open '$($item.FullName)' as an Open XML $($documentType.ToString().ToLowerInvariant()) document: $($reason.Message)", $reason)
            , 'InvalidOpenXmlPackage'
            , $category
            , $item.FullName
          ))
      }
      try {
        $properties = $document.PackageProperties
        [OpenXmlPackageProperty]@{
          Path           = $item.FullName
          DocumentType   = $documentType
          Title          = $properties.Title
          Subject        = $properties.Subject
          Creator        = $properties.Creator
          Keywords       = $properties.Keywords
          Description    = $properties.Description
          LastModifiedBy = $properties.LastModifiedBy
          Revision       = $properties.Revision
          LastPrinted    = $properties.LastPrinted
          Created        = $properties.Created
          Modified       = $properties.Modified
          Category       = $properties.Category
          Identifier     = $properties.Identifier
          ContentType    = $properties.ContentType
          Language       = $properties.Language
          Version        = $properties.Version
          ContentStatus  = $properties.ContentStatus
        }
      } finally {
        $document.Dispose()
      }
    }
  }
}
function Set-OpenXmlPackageProperty {
  <#
  .SYNOPSIS
    Writes package properties to Open XML documents.

  .DESCRIPTION
    Opens the specified Open XML documents for editing and writes their package properties.
    By default the command does not emit output; use `-PassThru` to return the updated package properties.

  .PARAMETER Path
    Specifies paths of the Open XML documents to write. Supports wildcards.

  .PARAMETER LiteralPath
    Specifies literal paths of the Open XML documents to write.

  .PARAMETER Name
    Specifies the package property to write. The name is matched case-insensitively.

  .PARAMETER Value
    Specifies the value to write to the property named by `-Name`. A `$null` value clears the property.

  .PARAMETER InputObject
    Specifies an object whose properties are written to the document. Use this parameter to write several properties at once.
    Properties that are not writable package properties, such as `Path` and `DocumentType`, are ignored, so the output of `Get-OpenXmlPackageProperty` can be piped directly.

  .PARAMETER PassThru
    Returns the updated package properties for each document.

  .EXAMPLE
    ```powershell
    Set-OpenXmlPackageProperty -Path "$env:TEMP\Book.xlsx" -Name Title -Value 'Quarterly Report'
    ```

    Sets the Title property of the specified spreadsheet document.

  .EXAMPLE
    ```powershell
    Set-OpenXmlPackageProperty -LiteralPath "$env:TEMP\Document.docx" -Name Modified -Value (Get-Date)
    ```

    Sets the Modified property of the specified document to the current date and time.

  .EXAMPLE
    ```powershell
    Set-OpenXmlPackageProperty -Path "$env:TEMP\*.xlsx" -Name Category -Value 'Archive' -PassThru
    ```

    Sets the Category property of every spreadsheet document in the folder and returns the updated properties.

  .EXAMPLE
    ```powershell
    Get-OpenXmlPackageProperty -Path "$env:TEMP\Book.xlsx" |
      Set-OpenXmlPackageProperty -InputObject @{ Title = 'Quarterly Report'; Keywords = 'report;quarterly' }
    ```

    Writes several properties at once by passing a hashtable to `-InputObject`.

  .EXAMPLE
    ```powershell
    Get-OpenXmlPackageProperty -Path "$env:TEMP\Book.xlsx" |
      Set-OpenXmlPackageProperty -InputObject ([PSCustomObject]@{ Title = 'Quarterly Report'; Creator = 'Automation' })
    ```

    Writes several properties at once by passing an object to `-InputObject`.

  .NOTES
    Requires the `DocumentFormat.OpenXml` assemblies that ship with this module.
    Supports spreadsheet, presentation, and word processing documents.
    This function supports ShouldProcess and can be used with -WhatIf and -Confirm.

  .LINK
    https://learn.microsoft.com/en-us/dotnet/api/documentformat.openxml.packaging.openxmlpackage.packageproperties
  #>
  [CmdletBinding(DefaultParameterSetName = 'ValuePathSet', SupportsShouldProcess)]
  [OutputType([OpenXmlPackageProperty], [void])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'ValuePathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [Parameter(Mandatory, ParameterSetName = 'PSObjectPathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [ValidateScript({ Test-Path -Path $_ -PathType Leaf })]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'ValueLiteralPathSet', ValueFromPipelineByPropertyName)]
    [Parameter(Mandatory, ParameterSetName = 'PSObjectLiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string[]]
    $LiteralPath,
    [Parameter(Mandatory, ParameterSetName = 'ValuePathSet', Position = 1, ValueFromPipeline)]
    [Parameter(Mandatory, ParameterSetName = 'ValueLiteralPathSet', Position = 1, ValueFromPipeline)]
    [ValidateNotNullOrEmpty()]
    [string]
    $Name,
    [Parameter(Mandatory, ParameterSetName = 'ValuePathSet', Position = 2)]
    [Parameter(Mandatory, ParameterSetName = 'ValueLiteralPathSet', Position = 2)]
    [AllowNull()]
    [AllowEmptyString()]
    [object]
    $Value,
    [Parameter(Mandatory, ParameterSetName = 'PSObjectPathSet', Position = 1, ValueFromPipeline)]
    [Parameter(Mandatory, ParameterSetName = 'PSObjectLiteralPathSet', Position = 1, ValueFromPipeline)]
    [PSObject]
    $InputObject,
    [switch]
    $PassThru
  )
  begin {
    $interfaceType = 'DocumentFormat.OpenXml.Packaging.IPackageProperties' -as [type]
    if ($null -eq $interfaceType) {
      $target = $PSCmdlet.ParameterSetName -in 'ValueLiteralPathSet', 'PSObjectLiteralPathSet' ? $LiteralPath : $Path
      $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
          [InvalidOperationException]::new('The Open XML assemblies are not loaded. Import the Automation.Desktop module before calling this function.')
          , 'OpenXmlAssemblyNotFound'
          , [ErrorCategory]::ObjectNotFound
          , $target
        ))
    }
    $bindingFlags = [BindingFlags]::IgnoreCase -bor [BindingFlags]::Public -bor [BindingFlags]::Instance
    $propertyTypes = [ordered]@{}
    foreach ($property in $interfaceType.GetProperties()) {
      if ($property.CanWrite) {
        $propertyTypes[$property.Name] = $property.PropertyType
      }
    }
  }
  process {
    $values = [ordered]@{}
    if ($PSCmdlet.ParameterSetName -in 'ValuePathSet', 'ValueLiteralPathSet') {
      $property = $interfaceType.GetProperty($Name, $bindingFlags)
      if ($null -eq $property -or -not $propertyTypes.Contains($property.Name)) {
        $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
            [ArgumentException]::new("'$Name' is not a writable Open XML package property. Valid properties: $($propertyTypes.Keys -join ', ').")
            , 'UnknownOpenXmlPackageProperty'
            , [ErrorCategory]::InvalidArgument
            , $Name
          ))
      }
      $values[$property.Name] = $Value
    } else {
      $entries = if ($InputObject -is [IDictionary]) {
        $InputObject.Keys | ForEach-Object { [PSCustomObject]@{ Name = $_; Value = $InputObject[$_] } }
      } else {
        $InputObject.PSObject.Properties | ForEach-Object { [PSCustomObject]@{ Name = $_.Name; Value = $_.Value } }
      }
      foreach ($entry in $entries) {
        $property = $interfaceType.GetProperty($entry.Name, $bindingFlags)
        if ($null -eq $property -or -not $propertyTypes.Contains($property.Name)) {
          continue
        }
        $values[$property.Name] = $entry.Value
      }
      if ($values.Count -eq 0) {
        $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
            [ArgumentException]::new("The input object does not contain any writable Open XML package property. Valid properties: $($propertyTypes.Keys -join ', ').")
            , 'UnknownOpenXmlPackageProperty'
            , [ErrorCategory]::InvalidArgument
            , $InputObject
          ))
      }
    }
    $converted = [ordered]@{}
    foreach ($propertyName in $values.Keys) {
      try {
        $converted[$propertyName] = ConvertTo-OpenXmlPackagePropertyValue -Name $propertyName -Value $values[$propertyName] -Type $propertyTypes[$propertyName]
      } catch {
        $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
            [ArgumentException]::new($_.Exception.Message, $_.Exception)
            , 'InvalidOpenXmlPackagePropertyValue'
            , [ErrorCategory]::InvalidArgument
            , $values[$propertyName]
          ))
      }
    }
    $items = @(
      switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
        { $_ -in 'ValuePathSet', 'PSObjectPathSet' } {
          Get-Item -Path $Path -Force
        }
        { $_ -in 'ValueLiteralPathSet', 'PSObjectLiteralPathSet' } {
          Get-Item -LiteralPath $LiteralPath -Force
        }
      }
    )
    $items |
    ForEach-Object {
      $item = $_
      [Nullable[OpenXmlDocumentType]]$documentType = Get-OpenXmlDocumentType -LiteralPath $item.FullName
      if ($null -eq $documentType) {
        $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
            [NotSupportedException]::new("'$($item.FullName)' is not a supported Open XML document.")
            , 'UnsupportedOpenXmlDocument'
            , [ErrorCategory]::InvalidArgument
            , $item.FullName
          ))
      }
      $target = "Item: $($item.FullName), Property: $($converted.Keys -join ',')"
      $action = 'Set Open XML package properties'
      if (-not $PSCmdlet.ShouldProcess($target, $action)) {
        return
      }
      try {
        $document = switch -Exact -CaseSensitive ($documentType) {
          ([OpenXmlDocumentType]::Spreadsheet) {
            [SpreadsheetDocument]::Open($item.FullName, $true)
          }
          ([OpenXmlDocumentType]::Presentation) {
            [PresentationDocument]::Open($item.FullName, $true)
          }
          ([OpenXmlDocumentType]::Wordprocessing) {
            [WordprocessingDocument]::Open($item.FullName, $true)
          }
        }
      } catch {
        $reason = $_.Exception.InnerException ?? $_.Exception
        $category = $reason -is [FileFormatException] ? [ErrorCategory]::InvalidData : [ErrorCategory]::WriteError
        $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
            [InvalidDataException]::new("Failed to open '$($item.FullName)' as an Open XML $($documentType.ToString().ToLowerInvariant()) document: $($reason.Message)", $reason)
            , 'InvalidOpenXmlPackage'
            , $category
            , $item.FullName
          ))
      }
      try {
        $properties = $document.PackageProperties
        foreach ($propertyName in $converted.Keys) {
          $properties.($propertyName) = $converted[$propertyName]
        }
        $document.Save()
      } finally {
        $document.Dispose()
      }
      if ($PassThru) {
        Get-OpenXmlPackageProperty -LiteralPath $item.FullName
      }
    }
  }
}
function Test-SpreadsheetExtension {
  <#
  .SYNOPSIS
    Checks whether the specified file paths are spreadsheet documents.

  .DESCRIPTION
    Returns `$true` when any supplied path points to an existing file with a supported spreadsheet extension.
    Supports wildcard input through `-Path` and exact paths through `-LiteralPath`.

  .PARAMETER Path
    Specifies one or more file paths to evaluate. Wildcards are supported.

  .PARAMETER LiteralPath
    Specifies one or more exact file paths to evaluate.

  .EXAMPLE
    ```powershell
    Test-SpreadsheetExtension -Path "$env:TEMP\Book.xlsx"
    ```

    Returns true when the specified file exists and has a supported Excel extension.

  .EXAMPLE
    ```powershell
    Test-SpreadsheetExtension -LiteralPath "$env:TEMP\Book.xlsx"
    ```

    Returns true when the exact file path exists and is recognized as a spreadsheet.
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([bool])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -IsValid })]
    [string[]]
    $LiteralPath
  )
  process {
    try {
      $items = @(
        switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
          'PathSet' {
            Get-Item -Path $Path -Force
          }
          'LiteralPathSet' {
            Get-Item -LiteralPath $LiteralPath -Force
          }
        }
      )
    } catch [ItemNotFoundException] {
      return $false
    }
    return @(
      $items |
      Where-Object {
        if (-not (Test-Path -LiteralPath $_ -PathType Leaf)) {
          return $false
        }
        return ([WildcardPattern]::Escape($_.FullName) | Split-Path -Extension) -imatch '^\.(xlam|xlsm|xlsx|xltm|xltx)$'
      }
    ).Count -gt 0
  }
}
function Test-PresentationExtension {
  <#
  .SYNOPSIS
    Determines whether one or more files use a presentation extension.

  .DESCRIPTION
    Returns `$true` when any supplied path points to an existing file with a supported presentation extension.
    Supports wildcard input through `-Path` and exact paths through `-LiteralPath`.

  .PARAMETER Path
    Specifies one or more file paths to evaluate. Wildcards are supported.

  .PARAMETER LiteralPath
    Specifies one or more exact file paths to evaluate.

  .EXAMPLE
    ```powershell
    Test-PresentationExtension -Path "$env:TEMP\Presentation.pptx"
    ```

    Returns true when the specified file exists and has a supported presentation extension.

  .EXAMPLE
    ```powershell
    Test-PresentationExtension -LiteralPath "$env:TEMP\Presentation.ppsx"
    ```

    Returns true when the exact file path exists and is recognized as a presentation.
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([bool])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -IsValid })]
    [string[]]
    $LiteralPath
  )
  process {
    try {
      $items = @(
        switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
          'PathSet' {
            Get-Item -Path $Path -Force
          }
          'LiteralPathSet' {
            Get-Item -LiteralPath $LiteralPath -Force
          }
        }
      )
    } catch [ItemNotFoundException] {
      return $false
    }
    return @(
      $items |
      Where-Object {
        if (-not (Test-Path -LiteralPath $_ -PathType Leaf)) {
          return $false
        }
        return ([WildcardPattern]::Escape($_.FullName) | Split-Path -Extension) -imatch '^\.(potm|potx|ppam|ppsm|ppsx|pptm|pptx)$'
      }
    ).Count -gt 0
  }
}
function Test-WordprocessingExtension {
  <#
  .SYNOPSIS
    Determines whether one or more files use a word processing document extension.

  .DESCRIPTION
    Returns `$true` when any supplied path points to an existing file with a supported document extension.
    Supports wildcard input through `-Path` and exact paths through `-LiteralPath`.

  .PARAMETER Path
    Specifies one or more word processing document file paths to evaluate. Wildcards are supported.

  .PARAMETER LiteralPath
    Specifies one or more exact word processing document   file paths to evaluate.

  .EXAMPLE
    ```powershell
    Test-WordprocessingExtension -Path "$env:TEMP\Document.docx"
    ```

    Returns true when the specified document exists and has a supported word processing document extension.

  .EXAMPLE
    ```powershell
    Test-WordprocessingExtension -LiteralPath "$env:TEMP\Document.docm"
    ```

    Returns true when the exact file path exists and is recognized as a word processing document.
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([bool])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -IsValid })]
    [string[]]
    $LiteralPath
  )
  process {
    try {
      $items = @(
        switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
          'PathSet' {
            Get-Item -Path $Path -Force
          }
          'LiteralPathSet' {
            Get-Item -LiteralPath $LiteralPath -Force
          }
        }
      )
    } catch [ItemNotFoundException] {
      return $false
    }
    return @(
      $items |
      Where-Object {
        if (-not (Test-Path -LiteralPath $_ -PathType Leaf)) {
          return $false
        }
        return ([WildcardPattern]::Escape($_.FullName) | Split-Path -Extension) -imatch '^\.(docm|docx|dotm|dotx)$'
      }
    ).Count -gt 0
  }
}
#endregion

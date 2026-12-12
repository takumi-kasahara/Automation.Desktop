---
document type: cmdlet
external help file: Automation.Desktop-Help.xml
HelpUri: https://learn.microsoft.com/en-us/dotnet/api/documentformat.openxml.packaging.openxmlpackage.packageproperties
Locale: ja-JP
Module Name: Automation.Desktop
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Set-OpenXmlPackageProperty
---

# Set-OpenXmlPackageProperty

## SYNOPSIS

Writes package properties to Open XML documents.

## SYNTAX

### ValuePathSet (Default)

```
Set-OpenXmlPackageProperty [-Path] <string[]> [-Name] <string> [-Value] <Object> [-PassThru]
 [-WhatIf] [-Confirm] [<CommonParameters>]
```

### PSObjectPathSet

```
Set-OpenXmlPackageProperty [-Path] <string[]> [-InputObject] <psobject> [-PassThru] [-WhatIf]
 [-Confirm] [<CommonParameters>]
```

### PSObjectLiteralPathSet

```
Set-OpenXmlPackageProperty [-InputObject] <psobject> -LiteralPath <string[]> [-PassThru] [-WhatIf]
 [-Confirm] [<CommonParameters>]
```

### ValueLiteralPathSet

```
Set-OpenXmlPackageProperty [-Name] <string> [-Value] <Object> -LiteralPath <string[]> [-PassThru]
 [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

Opens the specified Open XML documents for editing and writes their package properties.
By default the command does not emit output; use `-PassThru` to return the updated package properties.

## EXAMPLES

### EXAMPLE 1

```powershell
Set-OpenXmlPackageProperty -Path "$env:TEMP\Book.xlsx" -Name Title -Value 'Quarterly Report'
```

Sets the Title property of the specified spreadsheet document.

### EXAMPLE 2

```powershell
Set-OpenXmlPackageProperty -LiteralPath "$env:TEMP\Document.docx" -Name Modified -Value (Get-Date)
```

Sets the Modified property of the specified document to the current date and time.

### EXAMPLE 3

```powershell
Set-OpenXmlPackageProperty -Path "$env:TEMP\*.xlsx" -Name Category -Value 'Archive' -PassThru
```

Sets the Category property of every spreadsheet document in the folder and returns the updated properties.

### EXAMPLE 4

```powershell
Get-OpenXmlPackageProperty -Path "$env:TEMP\Book.xlsx" |
  Set-OpenXmlPackageProperty -InputObject @{ Title = 'Quarterly Report'; Keywords = 'report;quarterly' }
```

Writes several properties at once by passing a hashtable to `-InputObject`.

### EXAMPLE 5

```powershell
Get-OpenXmlPackageProperty -Path "$env:TEMP\Book.xlsx" |
  Set-OpenXmlPackageProperty -InputObject ([PSCustomObject]@{ Title = 'Quarterly Report'; Creator = 'Automation' })
```

Writes several properties at once by passing an object to `-InputObject`.

## PARAMETERS

### -Confirm

Prompts you for confirmation before running the cmdlet.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
  - cf
ParameterSets:
  - Name: (All)
    Position: Named
    IsRequired: false
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -InputObject

Specifies an object whose properties are written to the document.
Use this parameter to write several properties at once.
Properties that are not writable package properties, such as `Path` and `DocumentType`, are ignored, so the output of `Get-OpenXmlPackageProperty` can be piped directly.

```yaml
Type: System.Management.Automation.PSObject
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
  - Name: PSObjectLiteralPathSet
    Position: 1
    IsRequired: true
    ValueFromPipeline: true
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
  - Name: PSObjectPathSet
    Position: 1
    IsRequired: true
    ValueFromPipeline: true
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -LiteralPath

Specifies literal paths of the Open XML documents to write.

```yaml
Type: System.String[]
DefaultValue: ''
SupportsWildcards: false
Aliases:
  - PSPath
  - LP
ParameterSets:
  - Name: PSObjectLiteralPathSet
    Position: Named
    IsRequired: true
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: true
    ValueFromRemainingArguments: false
  - Name: ValueLiteralPathSet
    Position: Named
    IsRequired: true
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: true
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Name

Specifies the package property to write.
The name is matched case-insensitively.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
  - Name: ValueLiteralPathSet
    Position: 1
    IsRequired: true
    ValueFromPipeline: true
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
  - Name: ValuePathSet
    Position: 1
    IsRequired: true
    ValueFromPipeline: true
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -PassThru

Returns the updated package properties for each document.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
  - Name: (All)
    Position: Named
    IsRequired: false
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Path

Specifies paths of the Open XML documents to write.
Supports wildcards.

```yaml
Type: System.String[]
DefaultValue: ''
SupportsWildcards: true
Aliases: []
ParameterSets:
  - Name: PSObjectPathSet
    Position: 0
    IsRequired: true
    ValueFromPipeline: true
    ValueFromPipelineByPropertyName: true
    ValueFromRemainingArguments: false
  - Name: ValuePathSet
    Position: 0
    IsRequired: true
    ValueFromPipeline: true
    ValueFromPipelineByPropertyName: true
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Value

Specifies the value to write to the property named by `-Name`.
A `$null` value clears the property.

```yaml
Type: System.Object
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
  - Name: ValueLiteralPathSet
    Position: 2
    IsRequired: true
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
  - Name: ValuePathSet
    Position: 2
    IsRequired: true
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -WhatIf

Runs the command in a mode that only reports what would happen without performing the actions.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
  - wi
ParameterSets:
  - Name: (All)
    Position: Named
    IsRequired: false
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.String[]

{{ Fill in the Description }}

### System.String

{{ Fill in the Description }}

### System.Management.Automation.PSObject

{{ Fill in the Description }}

## OUTPUTS

### OpenXmlPackageProperty

{{ Fill in the Description }}

### System.Void

{{ Fill in the Description }}

## NOTES

Requires the `DocumentFormat.OpenXml` assemblies that ship with this module.
Supports spreadsheet, presentation, and word processing documents.
This function supports ShouldProcess and can be used with -WhatIf and -Confirm.

## RELATED LINKS

- [OpenXmlPackage.PackageProperties Property](https://learn.microsoft.com/en-us/dotnet/api/documentformat.openxml.packaging.openxmlpackage.packageproperties)

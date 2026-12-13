---
document type: cmdlet
external help file: Automation.Desktop-Help.xml
HelpUri: https://learn.microsoft.com/en-us/dotnet/api/documentformat.openxml.packaging.openxmlpackage.packageproperties
Locale: ja-JP
Module Name: Automation.Desktop
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Get-OpenXmlPackageProperty
---

# Get-OpenXmlPackageProperty

## SYNOPSIS

Reads package properties from Open XML documents.

## SYNTAX

### PathSet (Default)

```
Get-OpenXmlPackageProperty [-Path] <string[]> [<CommonParameters>]
```

### LiteralPathSet

```
Get-OpenXmlPackageProperty -LiteralPath <string[]> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

Opens the specified Open XML documents for read-only access and returns their package properties.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-OpenXmlPackageProperty -Path "$env:TEMP\Book.xlsx"
```

Returns the package properties of the specified spreadsheet document.

### EXAMPLE 2

```powershell
Get-OpenXmlPackageProperty -Path "$env:TEMP\*.xlsx"
```

Returns the package properties of every spreadsheet document in the folder.

### EXAMPLE 3

```powershell
Get-OpenXmlPackageProperty -LiteralPath "$env:TEMP\Document.docx"
```

Returns the package properties of the specified document without treating brackets as wildcards.

### EXAMPLE 4

```powershell
Get-ChildItem -Path "$env:TEMP" -Include '*.xlsx', '*.pptx', '*.docx' -Recurse | Get-OpenXmlPackageProperty
```

Returns the package properties of every supported Open XML document in the folder.

## PARAMETERS

### -LiteralPath

Specifies literal paths of the Open XML documents to read.

```yaml
Type: System.String[]
DefaultValue: ''
SupportsWildcards: false
Aliases:
  - PSPath
  - LP
ParameterSets:
  - Name: LiteralPathSet
    Position: Named
    IsRequired: true
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: true
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Path

Specifies paths of the Open XML documents to read.
Supports wildcards.

```yaml
Type: System.String[]
DefaultValue: ''
SupportsWildcards: true
Aliases: []
ParameterSets:
  - Name: PathSet
    Position: 0
    IsRequired: true
    ValueFromPipeline: true
    ValueFromPipelineByPropertyName: true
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

## OUTPUTS

### OpenXmlPackageProperty

{{ Fill in the Description }}

## NOTES

Requires the `DocumentFormat.OpenXml` assemblies that ship with this module.
Supports spreadsheet, presentation, and word processing documents.

## RELATED LINKS

- [OpenXmlPackage.PackageProperties Property](https://learn.microsoft.com/en-us/dotnet/api/documentformat.openxml.packaging.openxmlpackage.packageproperties)

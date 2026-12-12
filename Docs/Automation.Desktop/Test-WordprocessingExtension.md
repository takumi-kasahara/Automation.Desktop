---
document type: cmdlet
external help file: Automation.Desktop-Help.xml
HelpUri: ''
Locale: ja-JP
Module Name: Automation.Desktop
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Test-WordprocessingExtension
---

# Test-WordprocessingExtension

## SYNOPSIS

Determines whether one or more files use a word processing document extension.

## SYNTAX

### PathSet (Default)

```
Test-WordprocessingExtension [-Path] <string[]> [<CommonParameters>]
```

### LiteralPathSet

```
Test-WordprocessingExtension -LiteralPath <string[]> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

Returns `$true` when any supplied path points to an existing file with a supported document extension.
Supports wildcard input through `-Path` and exact paths through `-LiteralPath`.

## EXAMPLES

### EXAMPLE 1

```powershell
Test-WordprocessingExtension -Path "$env:TEMP\Document.docx"
```

Returns true when the specified document exists and has a supported word processing document extension.

### EXAMPLE 2

```powershell
Test-WordprocessingExtension -LiteralPath "$env:TEMP\Document.docm"
```

Returns true when the exact file path exists and is recognized as a word processing document.

## PARAMETERS

### -LiteralPath

Specifies one or more exact word processing document file paths to evaluate.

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

Specifies one or more word processing document file paths to evaluate.
Wildcards are supported.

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

### System.Boolean

{{ Fill in the Description }}

## NOTES

## RELATED LINKS

{{ Fill in the related links here }}

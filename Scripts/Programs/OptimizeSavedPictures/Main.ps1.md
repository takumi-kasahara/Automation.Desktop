---
document type: cmdlet
external help file: Main.ps1-Help.xml
HelpUri: ''
Locale: ja-JP
Module Name: ''
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Main.ps1
---

# Main.ps1

## SYNOPSIS

Optimizes the Saved Pictures folder by removing duplicates, normalizing paths, and cleaning up empty directories.

## SYNTAX

### __AllParameterSets

```
Main.ps1 [-Display] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

This script optimizes the Saved Pictures folder by removing duplicate files, moving normalized paths, and removing empty directories.
It also identifies and logs similar file names for review.

## EXAMPLES

## PARAMETERS

### -Display

Opens the generated similar name log after the script completes.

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

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

The script uses duplicate file detection, path normalization, and empty directory removal.
It logs similar file names to a CSV file for review.

## RELATED LINKS

{{ Fill in the related links here }}

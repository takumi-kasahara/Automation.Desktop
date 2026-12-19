---
document type: cmdlet
external help file: Main.RunAs.ps1-Help.xml
HelpUri: ''
Locale: ja-JP
Module Name: ''
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Main.RunAs.ps1
---

# Main.RunAs.ps1

## SYNOPSIS

Cleans and optimizes environment variables.

## SYNTAX

### __AllParameterSets

```
Main.RunAs.ps1 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

This script cleans and optimizes environment variables by removing invalid paths, expanding environment variable references, and adding missing application paths.
It exports current environment variables to temporary registry files for backup.

## EXAMPLES

### Example 1

{{ Add example description here }}

## PARAMETERS

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

Requires admin privileges to modify machine-level environment variables.
The script exports user and machine environment variables to temporary `.reg` files.

## RELATED LINKS

{{ Fill in the related links here }}

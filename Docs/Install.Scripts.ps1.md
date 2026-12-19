---
document type: cmdlet
external help file: Install.Scripts.ps1-Help.xml
HelpUri: ''
Locale: ja-JP
Module Name: ''
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Install.Scripts.ps1
---

# Install.Scripts.ps1

## SYNOPSIS

Builds the scripts and installs the shortcuts.

## SYNTAX

### __AllParameterSets

```
Install.Scripts.ps1 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

This script runs Build.Scripts.ps1, replaces the shortcuts in the Start menu, and creates shortcuts in the Send to menu.
Run.cmd is linked through Windows Terminal and Run.wsf through wscript.exe, and a Shortcuts.psd1 next to Run defines additional shortcuts.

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

Requires PowerShell 7 or later (the Core edition).
Requires Windows Terminal.

## RELATED LINKS

{{ Fill in the related links here }}

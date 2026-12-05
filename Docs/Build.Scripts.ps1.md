---
document type: cmdlet
external help file: Build.Scripts.ps1-Help.xml
HelpUri: ''
Locale: ja-JP
Module Name: ''
ms.date: 11/09/2026
PlatyPS schema version: 2024-05-01
title: Build.Scripts.ps1
---

# Build.Scripts.ps1

## SYNOPSIS

Generates the launcher scripts for the entry points.

## SYNTAX

### __AllParameterSets

```
Build.Scripts.ps1
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

This script copies the Run.cmd launcher into every script folder that contains a Main.cmd, Main.RunAs.cmd, Main.ps1, or Main.RunAs.ps1 entry point, and the Run.wsf launcher into every folder that contains a Main.js entry point.
It also creates a .cmd launcher in Tools/src for each Python tool.
Generated launchers are overwritten and marked read-only on every run.

## EXAMPLES

## PARAMETERS

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

Run this script before installing the scripts, or run Install.Scripts.ps1 which invokes it.

## RELATED LINKS

{{ Fill in the related links here }}

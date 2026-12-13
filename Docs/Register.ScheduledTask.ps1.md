---
document type: cmdlet
external help file: Register.ScheduledTask.ps1-Help.xml
HelpUri: ''
Locale: ja-JP
Module Name: ''
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Register.ScheduledTask.ps1
---

# Register.ScheduledTask.ps1

## SYNOPSIS

Registers the scheduled tasks that run the scripts at logon.

## SYNTAX

### __AllParameterSets

```
Register.ScheduledTask.ps1 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

This script enables the Task Scheduler operational log and registers a scheduled task for every Run.cmd script whose folder name starts with a supported verb.
Each task runs the matching Run.wsf with wscript.exe at logon and is stored in the Automation.Desktop task folder.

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
Enabling the Task Scheduler operational log may require administrator privileges.
Existing tasks are replaced.

## RELATED LINKS

{{ Fill in the related links here }}

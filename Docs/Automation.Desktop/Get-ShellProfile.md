---
document type: cmdlet
external help file: Automation.Desktop-Help.xml
HelpUri: ''
Locale: ja-JP
Module Name: Automation.Desktop
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Get-ShellProfile
---

# Get-ShellProfile

## SYNOPSIS

Gets the shell profiles available for running shell scripts.

## SYNTAX

### __AllParameterSets

```
Get-ShellProfile [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

Builds the list of runnable shell profiles.
Git Bash is listed first when available, followed by each installed WSL distribution.
The `Name` property of each profile is the value accepted by the `-Profile` parameter of `Invoke-ShellScript`.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ShellProfile
```

Lists the available shell profiles.

## PARAMETERS

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

### ShellProfile

Objects describing the profile name, kind, WSL distribution, and executable.

## NOTES

This function is used internally by `Invoke-ShellScript` to populate the `-Profile` parameter.

## RELATED LINKS

{{ Fill in the related links here }}

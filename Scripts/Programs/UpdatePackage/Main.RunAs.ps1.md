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

Trusts all package sources and PowerShell repositories, then updates modules and help.

## SYNTAX

### __AllParameterSets

```
Main.RunAs.ps1 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

This script marks every registered package source as trusted and sets the installation policy of every PowerShell repository to Trusted.
It then updates all installed modules and downloads the latest help files.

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

Requires administrator privileges to update modules installed in system-wide locations.
Changing package source trust settings affects all subsequent package operations in the session.

## RELATED LINKS

{{ Fill in the related links here }}

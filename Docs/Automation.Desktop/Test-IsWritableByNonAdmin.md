---
document type: cmdlet
external help file: Automation.Desktop-Help.xml
HelpUri: https://learn.microsoft.com/en-us/windows/win32/secauthz/well-known-sids
Locale: ja-JP
Module Name: Automation.Desktop
ms.date: 12/01/2026
PlatyPS schema version: 2024-05-01
title: Test-IsWritableByNonAdmin
---

# Test-IsWritableByNonAdmin

## SYNOPSIS

Tests whether a directory can be written by non-administrator principals.

## SYNTAX

### PathSet (Default)

```
Test-IsWritableByNonAdmin [-Path] <string[]>
```

### LiteralPathSet

```
Test-IsWritableByNonAdmin -LiteralPath <string[]>
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

Inspects the discretionary access control list of each specified directory and returns `$true` when an allow rule grants write access to a broad, non-administrator identity such as Everyone, Authenticated Users, or BUILTIN\Users.
Use this test before adding a directory to a machine-wide search path so that a user-writable location cannot be used to hijack executable or library loading.
Allow rules that apply only to child objects are ignored.
A directory that cannot be resolved, that is not a directory, or whose access control list cannot be read is treated as writable.

## EXAMPLES

### EXAMPLE 1

```powershell
Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\7-Zip'
```

Returns `$false` when only administrators can write to the directory.

### EXAMPLE 2

```powershell
Test-IsWritableByNonAdmin -LiteralPath 'C:\Users\User\AppData\Local\Tools'
```

Returns `$true` because BUILTIN\Users can write to the directory.

## PARAMETERS

### -LiteralPath

Specifies literal directory paths to test.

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

Specifies wildcard-compatible directory paths to test.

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

`$true` when a non-administrator principal can write to the directory.

## NOTES

{{ Fill in the Notes }}

## RELATED LINKS

- [Well-known SIDs](https://learn.microsoft.com/en-us/windows/win32/secauthz/well-known-sids)

---
document type: cmdlet
external help file: Automation.Desktop-Help.xml
HelpUri: https://learn.microsoft.com/en-us/windows/win32/secauthz/well-known-sids
Locale: ja-JP
Module Name: Automation.Desktop
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Test-IsWritableByNonAdmin
---

# Test-IsWritableByNonAdmin

## SYNOPSIS

Tests whether a directory can be written by non-administrator principals.

## SYNTAX

### PathSet (Default)

```
Test-IsWritableByNonAdmin [-Path] <string[]> [<CommonParameters>]
```

### LiteralPathSet

```
Test-IsWritableByNonAdmin -LiteralPath <string[]> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

Inspects the owner and discretionary access control list of each specified path and returns `$true` when a principal other than SYSTEM, BUILTIN\Administrators, or TrustedInstaller can control the item.
A path is treated as writable when it is owned by an untrusted principal, because the owner can always rewrite the access control list, or when an allow rule grants write, change-permission, or take-ownership rights to any principal that is not one of those trusted identities, including a specific user account or a custom local or domain group.
An identity that cannot be resolved to a security identifier is treated as untrusted.
Use this test before adding an item to a machine-wide search path so that a user-writable folder cannot be used to hijack executable or library loading.
Allow rules that apply only to child objects are ignored, so a CREATOR OWNER rule that only applies to new children does not make the item writable.
A path that cannot be resolved, that is not a directory, or whose access control list cannot be read is treated as writable.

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

`$true` when an untrusted principal can control the directory.

## NOTES

## RELATED LINKS

- [Well-known SIDs](https://learn.microsoft.com/en-us/windows/win32/secauthz/well-known-sids)

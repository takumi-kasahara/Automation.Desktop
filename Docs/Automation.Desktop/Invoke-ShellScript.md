---
document type: cmdlet
external help file: Automation.Desktop-Help.xml
HelpUri: ''
Locale: ja-JP
Module Name: Automation.Desktop
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Invoke-ShellScript
---

# Invoke-ShellScript

## SYNOPSIS

Runs a shell script with the specified shell.

## SYNTAX

### __AllParameterSets

```
Invoke-ShellScript [-Path] <string> -Profile <string> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

Runs a shell script using Git Bash or a WSL distribution.
The `-Profile` parameter is populated dynamically from the shells available on the system:
Git Bash is derived from `git.exe`, and each installed WSL distribution is listed by name.
A terminating error is raised when no runnable shell exists.

## EXAMPLES

### EXAMPLE 1

```powershell
Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Git Bash'
```

Runs the script with Git Bash.

### EXAMPLE 2

```powershell
Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Ubuntu'
```

Runs the script inside the Ubuntu WSL distribution.

## PARAMETERS

### -Confirm

Prompts you for confirmation before running the cmdlet.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
  - cf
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

### -Path

Specifies the path of the shell script to run.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases:
  - FullName
ParameterSets:
  - Name: (All)
    Position: 0
    IsRequired: true
    ValueFromPipeline: true
    ValueFromPipelineByPropertyName: true
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Profile

Specifies the shell profile to use.
Valid values are the names returned by the available shells, such as `Git Bash` or a WSL distribution name.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
  - Name: (All)
    Position: Named
    IsRequired: true
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -WhatIf

Runs the command in a mode that only reports what would happen without performing the actions.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
  - wi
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

### System.String[]

{{ Fill in the Description }}

## OUTPUTS

### System.String[]

The output produced by the shell script.

## NOTES

A terminating error is raised when the shell script exits with a non-zero code.

## RELATED LINKS

{{ Fill in the related links here }}

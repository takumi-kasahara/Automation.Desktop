---
document type: cmdlet
external help file: Automation.Desktop-Help.xml
HelpUri: https://voicevox.hiroshiba.jp/
Locale: ja-JP
Module Name: Automation.Desktop
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Get-VoicevoxSpeaker
---

# Get-VoicevoxSpeaker

## SYNOPSIS

Gets the speaker styles that the VOICEVOX engine provides.

## SYNTAX

### __AllParameterSets

```
Get-VoicevoxSpeaker [[-Url] <string>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

Calls the `/speakers` endpoint of the VOICEVOX engine and returns one object for each speaker style.
The `Id` value can be passed to the `Speaker` parameter of `ConvertTo-VoicevoxAudio`.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-VoicevoxSpeaker
```

Gets the speaker styles from the VOICEVOX engine at <http://localhost:50021>.

### EXAMPLE 2

```powershell
Get-VoicevoxSpeaker -Url 'http://localhost:50022' | Where-Object Speaker -EQ '四国めたん'
```

Gets the speaker styles of the specified speaker from another VOICEVOX engine.

## PARAMETERS

### -Url

Specifies the base URL of the VOICEVOX engine.

```yaml
Type: System.String
DefaultValue: http://localhost:50021
SupportsWildcards: false
Aliases: []
ParameterSets:
  - Name: (All)
    Position: 0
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

### VoicevoxSpeaker

{{ Fill in the Description }}

## NOTES

Requires a running VOICEVOX engine.

## RELATED LINKS

- [VOICEVOX](https://voicevox.hiroshiba.jp/)

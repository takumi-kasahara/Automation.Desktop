---
document type: cmdlet
external help file: Automation.Desktop-Help.xml
HelpUri: https://voicevox.hiroshiba.jp/
Locale: ja-JP
Module Name: Automation.Desktop
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: ConvertTo-VoicevoxAudio
---

# ConvertTo-VoicevoxAudio

## SYNOPSIS

Converts text or PowerPoint speaker notes to WAV audio with VOICEVOX.

## SYNTAX

### PathSet

```
ConvertTo-VoicevoxAudio [-Path] <string[]> -Destination <string> [-Speaker <int>] [-Url <string>]
 [-Split] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]
```

### LiteralPathSet

```
ConvertTo-VoicevoxAudio -LiteralPath <string[]> -Destination <string> [-Speaker <int>]
 [-Url <string>] [-Split] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

Reads text files or PowerPoint speaker notes, sends each sentence to a VOICEVOX engine, and writes the synthesized audio to WAV files.
Sentences are split at the Japanese full stop (`。`).
Wildcards are supported for the input paths.
When the input contains wildcards, the destination must be an existing directory.

## EXAMPLES

### EXAMPLE 1

```powershell
ConvertTo-VoicevoxAudio -Path '.\script.txt' -Destination '.\script.wav' -Speaker 3
```

Converts the text file to a single WAV file with speaker style 3.

### EXAMPLE 2

```powershell
ConvertTo-VoicevoxAudio -Path '.\deck.pptx' -Destination '.\out' -Speaker 3 -Split
```

Writes one WAV file per speaker note sentence to a subdirectory named after the presentation.

### EXAMPLE 3

```powershell
ConvertTo-VoicevoxAudio -Path '.\notes\*.txt' -Destination '.\out' -Speaker 3
```

Converts every text file in the folder to a WAV file in the output directory.

### EXAMPLE 4

```powershell
ConvertTo-VoicevoxAudio -Path '.\script.txt' -Destination '.\out\line_%03d.wav' -Speaker 3 -Split
```

Writes the sentences as `line_001.wav`, `line_002.wav`, and so on.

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

### -Destination

Specifies the destination WAV file or directory.
When the input contains wildcards, this parameter must be an existing directory.
When the destination is an existing directory, the file name is derived from the source file name.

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

### -Force

Overwrites existing output files.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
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

### -LiteralPath

Specifies the source file paths literally.
Wildcards are not interpreted.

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

Specifies the source text or presentation file paths.
Wildcards are supported.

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

### -Speaker

Specifies the VOICEVOX speaker style ID.
When omitted, the available speakers are shown and the ID is read from the host.

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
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

### -Split

Writes one WAV file per sentence.
The destination must be an existing directory or a sequence template such as `output_%03d.wav`.
When the destination is a directory, a subdirectory named after the source file is used.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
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

### -Url

Specifies the base URL of the VOICEVOX engine.

```yaml
Type: System.String
DefaultValue: http://localhost:50021
SupportsWildcards: false
Aliases: []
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

### System.IO.FileInfo

{{ Fill in the Description }}

## NOTES

Requires a running VOICEVOX engine.
Use `Get-VoicevoxSpeaker` to list the speaker style IDs.

## RELATED LINKS

- [VOICEVOX](https://voicevox.hiroshiba.jp/)

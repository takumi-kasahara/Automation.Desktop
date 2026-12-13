---
document type: cmdlet
external help file: Automation.Desktop-Help.xml
HelpUri: https://learn.microsoft.com/en-us/dotnet/api/documentformat.openxml.presentation.notesslide
Locale: ja-JP
Module Name: Automation.Desktop
ms.date: 01/01/2027
PlatyPS schema version: 2024-05-01
title: Get-PresentationSpeakerNote
---

# Get-PresentationSpeakerNote

## SYNOPSIS

Gets speaker notes from one or more PowerPoint presentation files.

## SYNTAX

### PathSet (Default)

```
Get-PresentationSpeakerNote [-Path] <string[]> [-Range <string>] [-Force] [<CommonParameters>]
```

### LiteralPathSet

```
Get-PresentationSpeakerNote -LiteralPath <string[]> [-Range <string>] [-Force] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
{{Insert list of aliases}}

## DESCRIPTION

Opens one or more PowerPoint presentations in read-only mode and extracts speaker notes from each slide.
The presentations are read with the Open XML SDK, so PowerPoint does not have to be installed.
The cmdlet supports both `-Path` and `-LiteralPath` parameter sets.
Each output object contains the source file path and a collection of speaker notes, where each note includes the slide number and the corresponding text.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-PresentationSpeakerNote -Path "$env:TEMP\Presentation.pptx"
```

Gets speaker notes from the specified presentation.

### EXAMPLE 2

```powershell
Get-PresentationSpeakerNote -LiteralPath "$env:TEMP\Presentation.pptx"
```

Gets speaker notes from the specified presentation by using a literal path.

### EXAMPLE 3

```powershell
Get-PresentationSpeakerNote -Path "$env:TEMP\Presentation.pptx" -Force
```

Gets speaker notes including notes on hidden slides.

### EXAMPLE 4

```powershell
Get-PresentationSpeakerNote -Path "$env:TEMP\Presentation.pptx" -Range '2, 4-6'
```

Gets speaker notes only for slides 2, 4, 5, and 6.

### EXAMPLE 5

```powershell
Get-ChildItem -Path "$env:TEMP" -Filter '*.pptx' | Get-PresentationSpeakerNote
```

Gets speaker notes from every presentation in the folder.

## PARAMETERS

### -Force

Includes speaker notes from hidden slides.
If omitted, speaker notes from hidden slides are not included in the output.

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

Specifies presentation paths literally.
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

Specifies presentation paths.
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

### -Range

Specifies slide indexes to include.

Supports discrete indexes and inclusive ranges separated by commas.
Spaces are allowed.
For example, `1-3, 5, 7-10` includes slides 1, 2, 3, 5, 7, 8, 9, and 10.

```yaml
Type: System.String
DefaultValue: ''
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

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.String[]

{{ Fill in the Description }}

## OUTPUTS

### SpeakerNotes

{{ Fill in the Description }}

## NOTES

Slides that have no speaker note are not included in `Items`.
Password-protected presentations cannot be read by this cmdlet.

## RELATED LINKS

- [NotesSlide Class](https://learn.microsoft.com/en-us/dotnet/api/documentformat.openxml.presentation.notesslide)

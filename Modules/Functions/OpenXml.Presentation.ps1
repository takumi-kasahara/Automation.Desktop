using namespace DocumentFormat.OpenXml.Packaging
using namespace DocumentFormat.OpenXml.Presentation
using namespace System.Collections.Generic
using namespace System.IO
using namespace System.Management.Automation
using namespace System.Text

Set-StrictMode -Version Latest

#region Classes
class SpeakerNote {
  [int]$Page
  [string]$Text
}
class SpeakerNotes {
  [string]$Path
  [SpeakerNote[]]$Items
}
#endregion
#region Private
function ConvertTo-SlideIndex {
  <#
  .SYNOPSIS
    Converts a slide range expression into the slide indexes.

  .DESCRIPTION
    Parses a range expression such as `1-3, 5, 7-10` and returns the slide indexes it represents.

  .PARAMETER Range
    Specifies the range expression to convert.

  .OUTPUTS
    System.Int32[]
    The slide indexes, or `$null` when the range expression is empty.
  #>
  [CmdletBinding()]
  [OutputType([int[]])]
  param (
    [AllowEmptyString()]
    [AllowNull()]
    [string]
    $Range
  )
  if ([string]::IsNullOrWhiteSpace($Range)) {
    return $null
  }
  $indexes = [List[int]]::new()
  foreach ($block in ($Range -replace '\s+', [string]::Empty).Split(',')) {
    if ([string]::IsNullOrEmpty($block)) {
      continue
    }
    $bounds = $block.Split('-')
    if ($bounds.Count -gt 2 -or $bounds[0] -notmatch '^\d+$' -or ($bounds.Count -eq 2 -and $bounds[1] -notmatch '^\d+$')) {
      throw [FormatException]::new("Cannot parse the range expression '$Range'.")
    }
    $first = [int] $bounds[0]
    $last = if ($bounds.Count -eq 2) {
      [int] $bounds[1]
    } else {
      $first
    }
    $step = if ($first -le $last) {
      1
    } else {
      -1
    }
    for ($index = $first; $index -ne $last + $step; $index += $step) {
      $indexes.Add($index)
    }
  }
  return $indexes.ToArray()
}
function Get-NotesSlideText {
  <#
  .SYNOPSIS
    Gets the speaker note text from a notes slide.

  .DESCRIPTION
    Reads the body placeholder of the notes slide and returns its text.

  .PARAMETER NotesSlide
    Specifies the notes slide to read.

  .OUTPUTS
    System.String
    The speaker note text, or an empty string when the notes slide has no body text.
  #>
  [CmdletBinding()]
  [OutputType([string])]
  param (
    [AllowNull()]
    [NotesSlide]
    $NotesSlide
  )
  if ($null -eq $NotesSlide) {
    return [string]::Empty
  }
  $shapeTree = $NotesSlide.CommonSlideData?.ShapeTree
  if ($null -eq $shapeTree) {
    return [string]::Empty
  }
  $body = $shapeTree.Descendants() |
  Where-Object {
    $_.LocalName -eq 'sp' -and
    $_.NonVisualShapeProperties?.ApplicationNonVisualDrawingProperties?.PlaceholderShape?.Type?.Value -eq [PlaceholderValues]::Body
  } |
  Select-Object -First 1
  if ($null -eq $body) {
    return [string]::Empty
  }
  $builder = [StringBuilder]::new()
  foreach ($paragraph in $body.Descendants() | Where-Object { $_ -is [DocumentFormat.OpenXml.Drawing.Paragraph] }) {
    if ($builder.Length -gt 0) {
      $builder.Append("`r") | Out-Null
    }
    foreach ($run in $paragraph.Descendants()) {
      switch ($run.LocalName) {
        't' {
          $builder.Append($run.InnerText) | Out-Null
        }
        'br' {
          $builder.Append("`v") | Out-Null
        }
      }
    }
  }
  return $builder.ToString().TrimEnd("`r", "`n")
}
#endregion
#region Public
function Get-PresentationSpeakerNote {
  <#
  .SYNOPSIS
    Gets speaker notes from one or more PowerPoint presentation files.

  .DESCRIPTION
    Opens one or more PowerPoint presentations in read-only mode and extracts speaker notes from each slide.
    The presentations are read with the Open XML SDK, so PowerPoint does not have to be installed.
    The cmdlet supports both `-Path` and `-LiteralPath` parameter sets.
    Each output object contains the source file path and a collection of speaker notes, where each note includes the slide number and the corresponding text.

  .PARAMETER Path
    Specifies presentation paths. Wildcards are supported.

  .PARAMETER LiteralPath
    Specifies presentation paths literally. Wildcards are not interpreted.

  .PARAMETER Force
    Includes speaker notes from hidden slides.
    If omitted, speaker notes from hidden slides are not included in the output.

  .PARAMETER Range
    Specifies slide indexes to include.

    Supports discrete indexes and inclusive ranges separated by commas. Spaces are allowed.
    For example, `1-3, 5, 7-10` includes slides 1, 2, 3, 5, 7, 8, 9, and 10.

  .EXAMPLE
    ```powershell
    Get-PresentationSpeakerNote -Path "$env:TEMP\Presentation.pptx"
    ```

    Gets speaker notes from the specified presentation.

  .EXAMPLE
    ```powershell
    Get-PresentationSpeakerNote -LiteralPath "$env:TEMP\Presentation.pptx"
    ```

    Gets speaker notes from the specified presentation by using a literal path.

  .EXAMPLE
    ```powershell
    Get-PresentationSpeakerNote -Path "$env:TEMP\Presentation.pptx" -Force
    ```

    Gets speaker notes including notes on hidden slides.

  .EXAMPLE
    ```powershell
    Get-PresentationSpeakerNote -Path "$env:TEMP\Presentation.pptx" -Range '2, 4-6'
    ```

    Gets speaker notes only for slides 2, 4, 5, and 6.

  .EXAMPLE
    ```powershell
    Get-ChildItem -Path "$env:TEMP" -Filter '*.pptx' | Get-PresentationSpeakerNote
    ```

    Gets speaker notes from every presentation in the folder.

  .NOTES
    Slides that have no speaker note are not included in `Items`.
    Password-protected presentations cannot be read by this cmdlet.

  .LINK
    https://learn.microsoft.com/en-us/dotnet/api/documentformat.openxml.presentation.notesslide
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([SpeakerNotes])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [ValidateScript({ Test-Path -Path $_ -PathType Leaf })]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string[]]
    $LiteralPath,
    [ValidatePattern('^\s*\d+(\s*-\s*\d+)?(\s*,\s*\d+(\s*-\s*\d+)?)*\s*$')]
    [string]
    $Range,
    [switch]
    $Force
  )
  begin {
    if ($null -eq ('DocumentFormat.OpenXml.Packaging.PresentationDocument' -as [type])) {
      $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
          [InvalidOperationException]::new('The Open XML SDK assembly is not loaded. Import the Automation.Desktop module before calling this function.')
          , 'OpenXmlAssemblyNotFound'
          , [ErrorCategory]::NotInstalled
          , $null
        ))
    }
    $slideIndexes = ConvertTo-SlideIndex -Range $Range
  }
  process {
    $items = switch ($PSCmdlet.ParameterSetName) {
      'PathSet' {
        Get-Item -Path $Path -ErrorAction Stop
      }
      'LiteralPathSet' {
        Get-Item -LiteralPath $LiteralPath -ErrorAction Stop
      }
    }
    foreach ($item in $items) {
      $documentType = Get-OpenXmlDocumentType -LiteralPath $item.FullName
      if ($null -eq $documentType -or $documentType -ne [OpenXmlDocumentType]::Presentation) {
        $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
            [NotSupportedException]::new("'$($item.FullName)' is not a supported presentation document.")
            , 'UnsupportedPresentationDocument'
            , [ErrorCategory]::InvalidArgument
            , $item.FullName
          ))
      }
      try {
        $document = [PresentationDocument]::Open($item.FullName, $false)
      } catch {
        $exception = if ($_.Exception.InnerException -is [FileFormatException]) {
          [InvalidDataException]::new("'$($item.FullName)' is not a valid Open XML package.", $_.Exception.InnerException)
        } else {
          [IOException]::new("Cannot open '$($item.FullName)' for reading.", $_.Exception)
        }
        $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
            $exception
            , 'InvalidOpenXmlPackage'
            , [ErrorCategory]::ReadError
            , $item.FullName
          ))
      }
      $notes = [List[SpeakerNote]]::new()
      try {
        $presentationPart = $document.PresentationPart
        $presentation = $null
        if ($null -ne $presentationPart) {
          $presentation = $presentationPart.Presentation
        }
        if ($null -eq $presentation) {
          $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
              [InvalidDataException]::new("'$($item.FullName)' does not contain a presentation part.")
              , 'InvalidPresentationDocument'
              , [ErrorCategory]::InvalidData
              , $item.FullName
            ))
        }
        $slideIds = @($presentation.SlideIdList?.ChildElements | Where-Object { $_ -is [SlideId] })
        $targets = $slideIndexes
        if ($null -eq $targets) {
          $targets = if ($slideIds.Count -eq 0) {
            @()
          } else {
            1..$slideIds.Count
          }
        }
        foreach ($index in $targets) {
          if ($index -lt 1 -or $index -gt $slideIds.Count) {
            $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
                [ArgumentOutOfRangeException]::new('Range', $index, "Slide $index does not exist. The presentation contains $($slideIds.Count) slide(s).")
                , 'SlideIndexOutOfRange'
                , [ErrorCategory]::InvalidArgument
                , $index
              ))
          }
          $slidePart = $presentationPart.GetPartById($slideIds[$index - 1].RelationshipId.Value) -as [SlidePart]
          $slide = $null
          if ($null -ne $slidePart) {
            $slide = $slidePart.Slide
          }
          if ($null -eq $slide) {
            continue
          }
          if (-not $Force -and $null -ne $slide.Show -and -not $slide.Show.Value) {
            continue
          }
          $text = Get-NotesSlideText -NotesSlide $slidePart.NotesSlidePart?.NotesSlide
          if ([string]::IsNullOrEmpty($text)) {
            continue
          }
          $notes.Add([SpeakerNote]@{
              Page = $index
              Text = $text
            })
        }
      } finally {
        $document.Dispose()
      }
      [SpeakerNotes]@{
        Path  = $item.FullName
        Items = $notes.ToArray()
      }
    }
  }
}
#endregion

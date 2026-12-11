using namespace System.Collections.Generic
using namespace System.Diagnostics.CodeAnalysis
using namespace System.IO
using namespace System.IO.Compression
using namespace System.Management.Automation
using namespace System.Text

Set-StrictMode -Version Latest

#region Private
class VoicevoxConstant {
  static [string] $SequencePattern = '%(?<flag>0?)(?<width>\d*)[diouxXeEfFgGcrs]'
  static [string[]] $TextExtensions = @(
    '.csv'
    '.htm'
    '.html'
    '.ini'
    '.json'
    '.log'
    '.markdown'
    '.md'
    '.rst'
    '.srt'
    '.text'
    '.tsv'
    '.txt'
    '.xml'
    '.yaml'
    '.yml'
  )
}
class VoicevoxSpeaker {
  [int] $Id
  [string] $Speaker
  [string] $Style
  [string] ToString() {
    return '{0} ({1})' -f $this.Speaker, $this.Style
  }
}
function ConvertTo-VoicevoxText {
  <#
  .SYNOPSIS
    Converts text into the format that the VOICEVOX API accepts.

  .DESCRIPTION
    Replaces Ruby annotations such as `{漢字|かんじ}` with the reading and removes memo annotations such as `[memo]`.

  .PARAMETER Text
    Specifies the text to convert.

  .OUTPUTS
    System.String
    The converted text.
  #>
  [CmdletBinding()]
  [OutputType([string])]
  param (
    [AllowEmptyString()]
    [string]
    $Text
  )
  $Text = $Text -replace '[{｛][^{|｜}｛｝]+[|｜]([^{}｛｝]+)[}｝]', '$1'
  return $Text -replace '\[[^\[\]\［］]*\]|［[^\[\]\［］]*］', [string]::Empty
}
function Get-VoicevoxWaveChunk {
  <#
  .SYNOPSIS
    Reads the format and data chunks from WAV data.

  .DESCRIPTION
    Parses the RIFF structure of the specified WAV data and returns the `fmt ` chunk and the concatenated `data` chunks.

  .PARAMETER Bytes
    Specifies the WAV data to parse.

  .OUTPUTS
    System.Management.Automation.PSCustomObject
    An object with the `Format` and `Data` chunks.
  #>
  [CmdletBinding()]
  [OutputType([PSCustomObject])]
  param (
    [Parameter(Mandatory)]
    [byte[]]
    $Bytes
  )
  if ($Bytes.Length -lt 12 -or
    [Encoding]::ASCII.GetString($Bytes, 0, 4) -ne 'RIFF' -or
    [Encoding]::ASCII.GetString($Bytes, 8, 4) -ne 'WAVE') {
    throw [InvalidDataException]::new('The data is not a valid WAV stream.')
  }
  $format = $null
  $data = [List[byte]]::new()
  $offset = 12
  while ($offset + 8 -le $Bytes.Length) {
    $id = [Encoding]::ASCII.GetString($Bytes, $offset, 4)
    $size = [BitConverter]::ToUInt32($Bytes, $offset + 4)
    $start = $offset + 8
    if ($start + $size -gt $Bytes.Length) {
      throw [InvalidDataException]::new("The '$id' chunk exceeds the WAV stream.")
    }
    if ($size -gt 0) {
      $chunk = [byte[]]::new($size)
      [Array]::Copy($Bytes, $start, $chunk, 0, $size)
      switch -Exact -CaseSensitive ($id) {
        'fmt ' {
          $format = $chunk
        }
        'data' {
          $data.AddRange($chunk)
        }
      }
    }
    $offset = $start + $size + ($size % 2)
  }
  if ($null -eq $format) {
    throw [InvalidDataException]::new("The WAV stream does not contain a 'fmt ' chunk.")
  }
  return [PSCustomObject]@{
    Format = [byte[]] $format
    Data   = $data.ToArray()
  }
}
function Join-VoicevoxWave {
  <#
  .SYNOPSIS
    Joins WAV data into a single WAV stream.

  .DESCRIPTION
    Uses the `fmt ` chunk of the first WAV data and concatenates the `data` chunks of all WAV data.

  .PARAMETER Wave
    Specifies the WAV data to join.

  .OUTPUTS
    System.Byte[]
    The joined WAV data.
  #>
  [CmdletBinding()]
  [OutputType([byte[]])]
  param (
    [Parameter(Mandatory)]
    [byte[][]]
    $Wave
  )
  $chunks = @($Wave | ForEach-Object { Get-VoicevoxWaveChunk -Bytes $_ })
  $format = $chunks[0].Format
  $data = [List[byte]]::new()
  foreach ($chunk in $chunks) {
    $data.AddRange($chunk.Data)
  }
  $formatPadding = $format.Length % 2
  $dataPadding = $data.Count % 2
  $riffSize = 4 + 8 + $format.Length + $formatPadding + 8 + $data.Count + $dataPadding
  $buffer = [MemoryStream]::new()
  try {
    $writer = [BinaryWriter]::new($buffer)
    $writer.Write([Encoding]::ASCII.GetBytes('RIFF'))
    $writer.Write([uint32] $riffSize)
    $writer.Write([Encoding]::ASCII.GetBytes('WAVE'))
    $writer.Write([Encoding]::ASCII.GetBytes('fmt '))
    $writer.Write([uint32] $format.Length)
    $writer.Write($format)
    if ($formatPadding -ne 0) {
      $writer.Write([byte] 0)
    }
    $writer.Write([Encoding]::ASCII.GetBytes('data'))
    $writer.Write([uint32] $data.Count)
    $writer.Write($data.ToArray())
    if ($dataPadding -ne 0) {
      $writer.Write([byte] 0)
    }
    $writer.Flush()
    $PSCmdlet.WriteObject($buffer.ToArray(), $false)
  } finally {
    $buffer.Dispose()
  }
}
function Test-VoicevoxSequenceTemplate {
  <#
  .SYNOPSIS
    Determines whether a value contains a printf-style sequence template.

  .DESCRIPTION
    Returns `$true` when the specified value contains a placeholder such as `%03d`.

  .PARAMETER Value
    Specifies the value to evaluate.

  .OUTPUTS
    System.Boolean
    `$true` when the value contains a sequence template; otherwise, `$false`.
  #>
  [CmdletBinding()]
  [OutputType([bool])]
  param (
    [AllowEmptyString()]
    [string]
    $Value
  )
  return $Value -match [VoicevoxConstant]::SequencePattern
}
function ConvertTo-VoicevoxSequencePath {
  <#
  .SYNOPSIS
    Expands a printf-style sequence template into a file path.

  .DESCRIPTION
    Replaces the sequence placeholders in the template, such as `%03d`, with the specified index.

  .PARAMETER Template
    Specifies the sequence template to expand.

  .PARAMETER Index
    Specifies the value that replaces the sequence placeholders.

  .OUTPUTS
    System.String
    The expanded path.
  #>
  [CmdletBinding()]
  [OutputType([string])]
  param (
    [Parameter(Mandatory)]
    [string]
    $Template,
    [Parameter(Mandatory)]
    [int]
    $Index
  )
  $pattern = [regex]::new([VoicevoxConstant]::SequencePattern)
  $result = $Template
  $offset = 0
  while ($true) {
    $match = $pattern.Match($result, $offset)
    if (-not $match.Success) {
      break
    }
    $value = [string] $Index
    $width = $match.Groups['width'].Value
    if (-not [string]::IsNullOrEmpty($width)) {
      $padding = if ($match.Groups['flag'].Value -ceq '0') {
        '0'
      } else {
        ' '
      }
      $value = $value.PadLeft([int] $width, $padding)
    }
    $result = $result.Remove($match.Index, $match.Length).Insert($match.Index, $value)
    $offset = $match.Index + $value.Length
  }
  return $result
}
function Get-VoicevoxSplitPath {
  <#
  .SYNOPSIS
    Builds the output paths for split synthesis.

  .DESCRIPTION
    Expands a sequence template, or creates a directory named after the source file when the destination is a directory.
    The output file names are sequential numbers padded to the width of the file count.

  .PARAMETER Destination
    Specifies the destination directory or sequence template.

  .PARAMETER SourcePath
    Specifies the source file path that names the destination directory.

  .PARAMETER Count
    Specifies the number of output files.

  .OUTPUTS
    System.String[]
    The output file paths.
  #>
  [CmdletBinding()]
  [OutputType([string[]])]
  param (
    [Parameter(Mandatory)]
    [string]
    $Destination,
    [Parameter(Mandatory)]
    [string]
    $SourcePath,
    [Parameter(Mandatory)]
    [int]
    $Count
  )
  if (Test-VoicevoxSequenceTemplate -Value $Destination) {
    $paths = [string[]] @(
      for ($index = 1; $index -le $Count; $index++) {
        ConvertTo-VoicevoxSequencePath -Template $Destination -Index $index
      }
    )
    return $paths
  }
  $directory = if (Test-Path -LiteralPath $Destination -PathType Container) {
    $Destination | Join-Path -ChildPath ([WildcardPattern]::Escape($SourcePath) | Split-Path -LeafBase)
  } else {
    $Destination
  }
  $width = ([string] $Count).Length
  $paths = [string[]] @(
    for ($index = 1; $index -le $Count; $index++) {
      $name = $index.ToString("D$width")
      $directory | Join-Path -ChildPath "$name.wav"
    }
  )
  return $paths
}
function Get-VoicevoxSourceLine {
  <#
  .SYNOPSIS
    Reads the source lines that are synthesized from a file.

  .DESCRIPTION
    Returns the speaker note text of a presentation, or the non-empty lines of a text file.

  .PARAMETER LiteralPath
    Specifies the source file path.

  .OUTPUTS
    System.String[]
    The source lines.
  #>
  [CmdletBinding()]
  [OutputType([string[]])]
  param (
    [Parameter(Mandatory)]
    [string]
    $LiteralPath
  )
  if (Test-PresentationExtension -LiteralPath $LiteralPath) {
    $notes = Get-PresentationSpeakerNote -LiteralPath $LiteralPath -Force
    return [string[]] @($notes.Items.Text)
  }
  $extension = [WildcardPattern]::Escape($LiteralPath) | Split-Path -Extension
  if ($extension -notin [VoicevoxConstant]::TextExtensions) {
    throw [NotSupportedException]::new("'$LiteralPath' is not a supported source file. Specify a text file or a PowerPoint presentation.")
  }
  $lines = [string[]] @(
    [File]::ReadAllLines($LiteralPath, [Encoding]::UTF8) |
    ForEach-Object { $_.Trim() } |
    Where-Object { -not [string]::IsNullOrEmpty($_) }
  )
  return $lines
}
function New-VoicevoxAudioQuery {
  <#
  .SYNOPSIS
    Creates a VOICEVOX audio query.

  .DESCRIPTION
    Calls the `/audio_query` endpoint and adds the default pre- and post-phoneme lengths to the query.

  .PARAMETER Url
    Specifies the base URL of the VOICEVOX engine.

  .PARAMETER Text
    Specifies the text to synthesize.

  .PARAMETER Speaker
    Specifies the VOICEVOX speaker style ID.

  .OUTPUTS
    System.Management.Automation.PSCustomObject
    The audio query.
  #>
  [CmdletBinding()]
  [OutputType([PSCustomObject])]
  [SuppressMessage('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This function only creates an in-memory audio query and does not change state.')]
  param (
    [Parameter(Mandatory)]
    [string]
    $Url,
    [Parameter(Mandatory)]
    [AllowEmptyString()]
    [string]
    $Text,
    [Parameter(Mandatory)]
    [int]
    $Speaker
  )
  try {
    $query = Invoke-RestMethod -Method Post -Uri "$Url/audio_query?text=$([Uri]::EscapeDataString($Text))&speaker=$Speaker" -TimeoutSec 10
  } catch {
    throw [InvalidOperationException]::new("Failed to create a VOICEVOX audio query for the text '$Text'.", $_.Exception)
  }
  $query | Add-Member -NotePropertyName 'prePhonemeLength' -NotePropertyValue 0.25 -Force
  $query | Add-Member -NotePropertyName 'postPhonemeLength' -NotePropertyValue 0.25 -Force
  return $query
}
function Get-VoicevoxSynthesis {
  <#
  .SYNOPSIS
    Synthesizes multiple audio queries with VOICEVOX.

  .DESCRIPTION
    Calls the `/multi_synthesis` endpoint and extracts the individual WAV data from the returned ZIP archive.
    The WAV data is returned in the archive file name order.

  .PARAMETER Url
    Specifies the base URL of the VOICEVOX engine.

  .PARAMETER Query
    Specifies the audio queries to synthesize.

  .PARAMETER Speaker
    Specifies the VOICEVOX speaker style ID.

  .OUTPUTS
    System.Byte[][]
    The synthesized WAV data.
  #>
  [CmdletBinding()]
  [OutputType([byte[][]])]
  param (
    [Parameter(Mandatory)]
    [string]
    $Url,
    [Parameter(Mandatory)]
    [object[]]
    $Query,
    [Parameter(Mandatory)]
    [int]
    $Speaker
  )
  $file = [Path]::GetTempFileName()
  try {
    $body = ConvertTo-Json -InputObject @($Query) -Depth 100 -Compress
    try {
      Invoke-WebRequest -Method Post -Uri "$Url/multi_synthesis?speaker=$Speaker" -ContentType 'application/json' -Body $body -TimeoutSec (10 * $Query.Count) -OutFile $file
    } catch {
      throw [InvalidOperationException]::new('Failed to synthesize the audio with VOICEVOX.', $_.Exception)
    }
    $archive = [ZipFile]::OpenRead($file)
    try {
      $waveList = [List[byte[]]]::new()
      foreach ($entry in @($archive.Entries | Where-Object { $_.Name -like '*.wav' } | Sort-Object -Property Name)) {
        $stream = $entry.Open()
        try {
          $buffer = [MemoryStream]::new()
          try {
            $stream.CopyTo($buffer)
            $waveList.Add($buffer.ToArray())
          } finally {
            $buffer.Dispose()
          }
        } finally {
          $stream.Dispose()
        }
      }
      if ($waveList.Count -eq 0) {
        throw [InvalidDataException]::new('The VOICEVOX synthesis archive does not contain any WAV data.')
      }
      $PSCmdlet.WriteObject($waveList.ToArray(), $false)
    } finally {
      $archive.Dispose()
    }
  } finally {
    Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
  }
}
function Select-VoicevoxSpeaker {
  <#
  .SYNOPSIS
    Prompts for a VOICEVOX speaker style ID.

  .DESCRIPTION
    Shows the speaker styles that the VOICEVOX engine provides and reads the selected style ID from the host.

  .PARAMETER Url
    Specifies the base URL of the VOICEVOX engine.

  .OUTPUTS
    System.Int32
    The selected speaker style ID.
  #>
  [CmdletBinding()]
  [OutputType([int])]
  param (
    [Parameter(Mandatory)]
    [string]
    $Url
  )
  $speakers = @(Get-VoicevoxSpeaker -Url $Url)
  if ($speakers.Count -eq 0) {
    throw [InvalidOperationException]::new("The VOICEVOX engine at $Url does not provide any speakers.")
  }
  '--- Available Speakers ---' | Out-Host
  foreach ($group in ($speakers | Group-Object -Property Speaker)) {
    "name:`t$($group.Name)" | Out-Host
    foreach ($speaker in $group.Group) {
      "`tid:`t$($speaker.Id)`tname:`t$($speaker.Style)" | Out-Host
    }
  }
  while ($true) {
    $choice = Read-Host -Prompt 'Select Speaker ID'
    $id = 0
    if (-not [int]::TryParse($choice, [ref] $id)) {
      'Please enter a valid integer ID.' | Out-Host
      continue
    }
    $selected = $speakers | Where-Object { $_.Id -eq $id } | Select-Object -First 1
    $label = if ($null -eq $selected) {
      'Unknown'
    } else {
      $selected.ToString()
    }
    "Selected Speaker: $label" | Out-Host
    return $id
  }
}
#endregion
#region Public
function Get-VoicevoxSpeaker {
  <#
  .SYNOPSIS
    Gets the speaker styles that the VOICEVOX engine provides.

  .DESCRIPTION
    Calls the `/speakers` endpoint of the VOICEVOX engine and returns one object for each speaker style.
    The `Id` value can be passed to the `Speaker` parameter of `ConvertTo-VoicevoxAudio`.

  .PARAMETER Url
    Specifies the base URL of the VOICEVOX engine.

  .EXAMPLE
    ```powershell
    Get-VoicevoxSpeaker
    ```

    Gets the speaker styles from the VOICEVOX engine at http://localhost:50021.

  .EXAMPLE
    ```powershell
    Get-VoicevoxSpeaker -Url 'http://localhost:50022' | Where-Object Speaker -EQ '四国めたん'
    ```

    Gets the speaker styles of the specified speaker from another VOICEVOX engine.

  .NOTES
    Requires a running VOICEVOX engine.

  .LINK
    https://voicevox.hiroshiba.jp/
  #>
  [CmdletBinding()]
  [OutputType([VoicevoxSpeaker])]
  param (
    [Parameter(Position = 0)]
    [string]
    $Url = 'http://localhost:50021'
  )
  try {
    $speakers = Invoke-RestMethod -Method Get -Uri "$Url/speakers" -TimeoutSec 10
  } catch {
    throw [InvalidOperationException]::new("Failed to get the speaker list from $Url.", $_.Exception)
  }
  foreach ($speaker in $speakers) {
    foreach ($style in $speaker.styles) {
      [VoicevoxSpeaker]@{
        Id      = $style.id
        Speaker = $speaker.name
        Style   = $style.name
      }
    }
  }
}
function ConvertTo-VoicevoxAudio {
  <#
  .SYNOPSIS
    Converts text or PowerPoint speaker notes to WAV audio with VOICEVOX.

  .DESCRIPTION
    Reads text files or PowerPoint speaker notes, sends each sentence to a VOICEVOX engine, and writes the synthesized audio to WAV files.
    Sentences are split at the Japanese full stop (`。`).
    Wildcards are supported for the input paths. When the input contains wildcards, the destination must be an existing directory.

  .PARAMETER Path
    Specifies the source text or presentation file paths. Wildcards are supported.

  .PARAMETER LiteralPath
    Specifies the source file paths literally. Wildcards are not interpreted.

  .PARAMETER Destination
    Specifies the destination WAV file or directory.
    When the input contains wildcards, this parameter must be an existing directory.
    When the destination is an existing directory, the file name is derived from the source file name.

  .PARAMETER Speaker
    Specifies the VOICEVOX speaker style ID. When omitted, the available speakers are shown and the ID is read from the host.

  .PARAMETER Url
    Specifies the base URL of the VOICEVOX engine.

  .PARAMETER Split
    Writes one WAV file per sentence.
    The destination must be an existing directory or a sequence template such as `output_%03d.wav`.
    When the destination is a directory, a subdirectory named after the source file is used.

  .PARAMETER Force
    Overwrites existing output files.

  .EXAMPLE
    ```powershell
    ConvertTo-VoicevoxAudio -Path '.\script.txt' -Destination '.\script.wav' -Speaker 3
    ```

    Converts the text file to a single WAV file with speaker style 3.

  .EXAMPLE
    ```powershell
    ConvertTo-VoicevoxAudio -Path '.\deck.pptx' -Destination '.\out' -Speaker 3 -Split
    ```

    Writes one WAV file per speaker note sentence to a subdirectory named after the presentation.

  .EXAMPLE
    ```powershell
    ConvertTo-VoicevoxAudio -Path '.\notes\*.txt' -Destination '.\out' -Speaker 3
    ```

    Converts every text file in the folder to a WAV file in the output directory.

  .EXAMPLE
    ```powershell
    ConvertTo-VoicevoxAudio -Path '.\script.txt' -Destination '.\out\line_%03d.wav' -Speaker 3 -Split
    ```

    Writes the sentences as `line_001.wav`, `line_002.wav`, and so on.

  .NOTES
    Requires a running VOICEVOX engine. Use `Get-VoicevoxSpeaker` to list the speaker style IDs.

  .LINK
    https://voicevox.hiroshiba.jp/
  #>
  [CmdletBinding(SupportsShouldProcess)]
  [OutputType([System.IO.FileInfo])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string[]]
    $LiteralPath,
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -IsValid })]
    [string]
    $Destination,
    [int]
    $Speaker,
    [string]
    $Url = 'http://localhost:50021',
    [switch]
    $Split,
    [switch]
    $Force
  )
  begin {
    $Destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
    $speakerId = if ($PSBoundParameters.ContainsKey('Speaker')) {
      $Speaker
    } else {
      $null
    }
  }
  process {
    $items = @(
      switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
        'PathSet' {
          Get-Item -Path $Path -ErrorAction Stop
        }
        'LiteralPathSet' {
          Get-Item -LiteralPath $LiteralPath -ErrorAction Stop
        }
      }
    )
    $value = if ($PSCmdlet.ParameterSetName -eq 'PathSet') {
      $Path[0]
    } else {
      $LiteralPath[0]
    }
    if ($items.Count -eq 0) {
      $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
          [ItemNotFoundException]::new("Cannot find any file that matches '$value'.")
          , 'InputFileNotFound'
          , [ErrorCategory]::ObjectNotFound
          , $value
        ))
    }
    $isPattern = [WildcardPattern]::ContainsWildcardCharacters($value) -and -not (Test-Path -LiteralPath $value -PathType Leaf)
    $destinationIsDirectory = Test-Path -LiteralPath $Destination -PathType Container
    if (($isPattern -or $items.Count -gt 1) -and -not $destinationIsDirectory) {
      $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
          [ArgumentException]::new('When multiple input files are processed, Destination must be an existing directory.', 'Destination')
          , 'DestinationNotDirectory'
          , [ErrorCategory]::InvalidArgument
          , $Destination
        ))
    }
    if ($Split -and -not $destinationIsDirectory -and -not (Test-VoicevoxSequenceTemplate -Value $Destination)) {
      $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
          [ArgumentException]::new("When Split is specified, Destination must be an existing directory or a sequence template such as 'output_%03d.wav'.", 'Destination')
          , 'InvalidSplitDestination'
          , [ErrorCategory]::InvalidArgument
          , $Destination
        ))
    }
    foreach ($item in $items) {
      if ($item.PSIsContainer) {
        $PSCmdlet.WriteWarning("Skipping '$($item.FullName)' because it is a directory.")
        continue
      }
      $outputFile = if ($Split) {
        $Destination
      } elseif ($isPattern -or $destinationIsDirectory) {
        $Destination | Join-Path -ChildPath "$($item.BaseName).wav"
      } else {
        $Destination
      }
      try {
        if (-not $Split) {
          if ((Test-Path -LiteralPath $outputFile) -and -not $Force) {
            $PSCmdlet.WriteWarning("Skipping '$($item.FullName)' because '$outputFile' already exists. Use -Force to overwrite.")
            continue
          }
          if (-not $PSCmdlet.ShouldProcess($outputFile, 'Write audio file')) {
            continue
          }
        } elseif (-not $PSCmdlet.ShouldProcess($Destination, "Write split audio files for '$($item.Name)'")) {
          continue
        }
        $lines = @(Get-VoicevoxSourceLine -LiteralPath $item.FullName)
        $parts = @(
          foreach ($line in $lines) {
            foreach ($part in ($line -split '。')) {
              $trimmed = $part.Trim()
              if (-not [string]::IsNullOrEmpty($trimmed)) {
                $trimmed
              }
            }
          }
        )
        if ($parts.Count -eq 0) {
          $PSCmdlet.WriteWarning("Skipping '$($item.FullName)' because it does not contain any text.")
          continue
        }
        if ($null -eq $speakerId) {
          $speakerId = Select-VoicevoxSpeaker -Url $Url
        }
        $queries = [List[object]]::new()
        for ($index = 0; $index -lt $parts.Count; $index++) {
          $cleaned = ConvertTo-VoicevoxText -Text $parts[$index]
          $number = $index + 1
          Write-Progress -Activity 'Creating queries' -Status "Creating query $number/$($parts.Count): $cleaned" -PercentComplete (($number / $parts.Count) * 100)
          $queries.Add((New-VoicevoxAudioQuery -Url $Url -Text $cleaned -Speaker $speakerId))
        }
        try {
          Write-Progress -Activity 'Synthesizing audio' -Status "Synthesizing $($queries.Count) chunks of audio."
          $waveList = Get-VoicevoxSynthesis -Url $Url -Query $queries.ToArray() -Speaker $speakerId
        } finally {
          Write-Progress -Completed
        }
        if ($Split) {
          $paths = Get-VoicevoxSplitPath -Destination $Destination -SourcePath $item.FullName -Count $waveList.Count
          for ($index = 0; $index -lt $waveList.Count; $index++) {
            $target = $paths[$index]
            if ((Test-Path -LiteralPath $target) -and -not $Force) {
              $PSCmdlet.WriteWarning("Skipping '$target' because it already exists. Use -Force to overwrite.")
              continue
            }
            New-Item -Path ([WildcardPattern]::Escape($target) | Split-Path -Parent) -ItemType Directory -Force:$Force | Out-Null
            [File]::WriteAllBytes($target, $waveList[$index])
            Get-Item -LiteralPath $target
          }
        } else {
          $audio = Join-VoicevoxWave -Wave $waveList
          New-Item -Path ([WildcardPattern]::Escape($outputFile) | Split-Path -Parent) -ItemType Directory -Force:$Force | Out-Null
          [File]::WriteAllBytes($outputFile, $audio)
          Get-Item -LiteralPath $outputFile
        }
      } catch {
        $PSCmdlet.WriteError($_)
      }
    }
  }
}
#endregion

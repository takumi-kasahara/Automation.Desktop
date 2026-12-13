#Requires -Modules Pester
using module .\..\Automation.Desktop.psd1
using namespace System.Diagnostics.CodeAnalysis
using namespace System.IO
using namespace System.IO.Compression
using namespace System.Text

[CmdletBinding()]
param ()
Set-StrictMode -Version Latest

InModuleScope -ModuleName 'Automation.Desktop' {
  BeforeAll {
    function New-TestWave {
      <#
      .SYNOPSIS
        Creates a minimal PCM WAV payload.
      #>
      [CmdletBinding()]
      [OutputType([byte[]])]
      [SuppressMessage('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This test helper only creates in-memory data.')]
      param (
        [int]
        $FrameCount = 24
      )
      $stream = [MemoryStream]::new()
      $writer = [BinaryWriter]::new($stream)
      try {
        $data = [byte[]]::new($FrameCount * 2)
        $writer.Write([Encoding]::ASCII.GetBytes('RIFF'))
        $writer.Write([uint32] (36 + $data.Length))
        $writer.Write([Encoding]::ASCII.GetBytes('WAVE'))
        $writer.Write([Encoding]::ASCII.GetBytes('fmt '))
        $writer.Write([uint32] 16)
        $writer.Write([uint16] 1)
        $writer.Write([uint16] 1)
        $writer.Write([uint32] 24000)
        $writer.Write([uint32] 48000)
        $writer.Write([uint16] 2)
        $writer.Write([uint16] 16)
        $writer.Write([Encoding]::ASCII.GetBytes('data'))
        $writer.Write([uint32] $data.Length)
        $writer.Write($data)
        $writer.Flush()
        $PSCmdlet.WriteObject($stream.ToArray(), $false)
      } finally {
        $writer.Dispose()
      }
    }
    function New-TestArchive {
      <#
      .SYNOPSIS
        Creates a ZIP archive that contains the specified number of WAV entries.
      #>
      [CmdletBinding()]
      [OutputType([byte[]])]
      [SuppressMessage('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This test helper only creates in-memory data.')]
      param (
        [Parameter(Mandatory)]
        [byte[]]
        $Wave,
        [Parameter(Mandatory)]
        [int]
        $Count
      )
      $stream = [MemoryStream]::new()
      $archive = [ZipArchive]::new($stream, [ZipArchiveMode]::Create, $true)
      try {
        for ($index = 1; $index -le $Count; $index++) {
          $entry = $archive.CreateEntry(('{0:000}.wav' -f $index))
          $entryStream = $entry.Open()
          try {
            $entryStream.Write($Wave, 0, $Wave.Length)
          } finally {
            $entryStream.Dispose()
          }
        }
      } finally {
        $archive.Dispose()
      }
      $bytes = $stream.ToArray()
      $stream.Dispose()
      $PSCmdlet.WriteObject($bytes, $false)
    }
    function New-TestTextFile {
      <#
      .SYNOPSIS
        Creates a UTF-8 text file that contains ruby and memo annotations.
      #>
      [CmdletBinding()]
      [OutputType([string])]
      [SuppressMessage('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This test helper only creates a file in the test drive.')]
      param (
        [Parameter(Mandatory)]
        [string]
        $Path,
        [string]
        $Text = 'こんにちは。{漢字|かんじ}と[memo]のテスト。最後の文。'
      )
      [File]::WriteAllText($Path, $Text, [UTF8Encoding]::new($false))
      return $Path
    }
    $wave = New-TestWave
    $archives = @{}
    foreach ($count in 0..8) {
      $archives[$count] = New-TestArchive -Wave $wave -Count $count
    }
  }
  #region Private
  Describe 'ConvertTo-VoicevoxText' {
    Context 'Output' {
      It 'replaces the ruby annotation with the reading' {
        ConvertTo-VoicevoxText -Text '{漢字|かんじ}[memo]です' | Should-BeString -Expected 'かんじです'
      }
      It 'replaces the full-width ruby annotation with the reading' {
        ConvertTo-VoicevoxText -Text '｛漢字｜かんじ｝［memo］です' | Should-BeString -Expected 'かんじです'
      }
      It 'keeps text that contains no annotation' {
        ConvertTo-VoicevoxText -Text 'こんにちは' | Should-BeString -Expected 'こんにちは'
      }
      It 'returns an empty string for an empty input' {
        ConvertTo-VoicevoxText -Text ([string]::Empty) | Should-BeEmptyString
      }
    }
  }
  Describe 'Get-VoicevoxWaveChunk' {
    Context 'Output' {
      It 'reads the format and data chunks' {
        $result = Get-VoicevoxWaveChunk -Bytes $wave

        $result.Format.Length | Should-Be -Expected 16
        [Convert]::ToBase64String($result.Data) | Should-BeString -Expected ([Convert]::ToBase64String([byte[]] $wave[44..($wave.Length - 1)]))
      }
    }
    Context 'Edge cases' {
      It 'throws when the data is not a WAV stream' {
        { Get-VoicevoxWaveChunk -Bytes ([byte[]]::new(4)) } | Should-Throw -ExceptionType ([InvalidDataException])
      }
      It 'throws when the fmt chunk is missing' {
        $header = [Encoding]::ASCII.GetBytes('RIFF')
        $stream = [MemoryStream]::new()
        $writer = [BinaryWriter]::new($stream)
        try {
          $writer.Write($header)
          $writer.Write([uint32] 4)
          $writer.Write([Encoding]::ASCII.GetBytes('WAVE'))
          $writer.Flush()
        } finally {
          $writer.Dispose()
        }

        { Get-VoicevoxWaveChunk -Bytes $stream.ToArray() } | Should-Throw -ExceptionType ([InvalidDataException])
      }
    }
  }
  Describe 'Join-VoicevoxWave' {
    Context 'Output' {
      It 'joins the WAV data into a single WAV stream' {
        $result = Join-VoicevoxWave -Wave @($wave, $wave)

        $result.GetType().Name | Should-BeString -Expected 'Byte[]'
        $chunk = Get-VoicevoxWaveChunk -Bytes $result
        [Convert]::ToBase64String($chunk.Format) | Should-BeString -Expected ([Convert]::ToBase64String([byte[]] $wave[20..35]))
        $chunk.Data.Length | Should-Be -Expected (($wave.Length - 44) * 2)
      }
    }
    Context 'Edge cases' {
      It 'throws when any input is not a WAV stream' {
        { Join-VoicevoxWave -Wave @($wave, [byte[]]::new(4)) } | Should-Throw -ExceptionType ([InvalidDataException])
      }
    }
  }
  Describe 'Get-VoicevoxSourceLine' {
    Context 'Output' {
      It 'returns the non-empty trimmed lines of a text file' {
        $path = $TestDrive | Join-Path -ChildPath 'source.txt'
        [File]::WriteAllText($path, "  first  `r`n`r`n  second  `r`n", [UTF8Encoding]::new($false))

        Get-VoicevoxSourceLine -LiteralPath $path | Should-BeCollection -Expected @('first', 'second')
      }
      It 'returns the speaker note text of a presentation' {
        $path = $TestDrive | Join-Path -ChildPath 'deck.pptx'
        New-Item -Path $path -ItemType File | Out-Null
        Mock -CommandName Get-PresentationSpeakerNote -MockWith {
          [PSCustomObject]@{
            Items = @(
              [PSCustomObject]@{ Text = 'note 1' }
              [PSCustomObject]@{ Text = 'note 2' }
            )
          }
        }

        Get-VoicevoxSourceLine -LiteralPath $path | Should-BeCollection -Expected @('note 1', 'note 2')
        Should-Invoke -CommandName Get-PresentationSpeakerNote -Times 1 -Exactly -ParameterFilter {
          $LiteralPath -eq $path -and $Force
        }
      }
    }
    Context 'Edge cases' {
      It 'throws when the file type is not supported' {
        $path = $TestDrive | Join-Path -ChildPath 'source.bin'
        [File]::WriteAllBytes($path, [byte[]] @(1, 2, 3))

        { Get-VoicevoxSourceLine -LiteralPath $path } | Should-Throw -ExceptionType ([NotSupportedException])
      }
    }
  }
  Describe 'Test-VoicevoxSequenceTemplate' {
    Context 'Other parameters' {
      It 'returns true for a printf-style sequence template' {
        Test-VoicevoxSequenceTemplate -Value 'line_%03d.wav' | Should-BeTrue
      }
      It 'returns false for a value without a sequence template' {
        Test-VoicevoxSequenceTemplate -Value 'line.wav' | Should-BeFalse
      }
    }
  }
  Describe 'ConvertTo-VoicevoxSequencePath' {
    Context 'Output' {
      It 'replaces the zero-padded placeholder with the index' {
        ConvertTo-VoicevoxSequencePath -Template 'line_%03d.wav' -Index 7 | Should-BeString -Expected 'line_007.wav'
      }
      It 'pads the index with spaces when the zero flag is omitted' {
        ConvertTo-VoicevoxSequencePath -Template 'line_%3d.wav' -Index 7 | Should-BeString -Expected 'line_  7.wav'
      }
    }
  }
  Describe 'Get-VoicevoxSplitPath' {
    Context 'Output' {
      It 'uses a subdirectory named after the source file for a directory destination' {
        $directory = $TestDrive | Join-Path -ChildPath ([guid]::NewGuid().ToString('N'))
        New-Item -Path $directory -ItemType Directory | Out-Null

        $result = Get-VoicevoxSplitPath -Destination $directory -SourcePath 'deck.pptx' -Count 2

        $result | Should-BeCollection -Expected @(
          ($directory | Join-Path -ChildPath 'deck' | Join-Path -ChildPath '1.wav')
          ($directory | Join-Path -ChildPath 'deck' | Join-Path -ChildPath '2.wav')
        )
      }
      It 'expands a sequence template' {
        $result = Get-VoicevoxSplitPath -Destination 'line_%03d.wav' -SourcePath 'deck.pptx' -Count 2

        $result | Should-BeCollection -Expected @('line_001.wav', 'line_002.wav')
      }
    }
  }
  Describe 'New-VoicevoxAudioQuery' {
    BeforeEach {
      Mock -CommandName Invoke-RestMethod -MockWith {
        [PSCustomObject]@{ text = 'こんにちは'; speaker = 1 }
      }
    }
    Context 'Output' {
      It 'adds the default pre- and post-phoneme lengths' {
        $result = New-VoicevoxAudioQuery -Url 'http://localhost:50021' -Text 'こんにちは' -Speaker 1

        $result.prePhonemeLength | Should-Be -Expected 0.25
        $result.postPhonemeLength | Should-Be -Expected 0.25
      }
    }
    Context 'Other parameters' {
      It 'escapes the text and passes the speaker in the request URI' {
        New-VoicevoxAudioQuery -Url 'http://localhost:50021' -Text 'こんにちは' -Speaker 3 | Out-Null

        Should-Invoke -CommandName Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
          $Uri -eq "http://localhost:50021/audio_query?text=$([Uri]::EscapeDataString('こんにちは'))&speaker=3"
        }
      }
    }
    Context 'Edge cases' {
      It 'throws when the audio query cannot be created' {
        Mock -CommandName Invoke-RestMethod -MockWith { throw 'Unsupported text.' }

        { New-VoicevoxAudioQuery -Url 'http://localhost:50021' -Text 'こんにちは' -Speaker 1 } |
        Should-Throw -ExceptionType ([InvalidOperationException])
      }
    }
  }
  Describe 'Get-VoicevoxSynthesis' {
    BeforeEach {
      Mock -CommandName Invoke-WebRequest -ParameterFilter { $Uri -like '*/multi_synthesis*' } -MockWith {
        param (
          [string]
          $Uri,
          [string]
          $OutFile,
          [string]
          $Body
        )
        [void] $Uri
        $count = @($Body | ConvertFrom-Json).Count
        [File]::WriteAllBytes($OutFile, $archives[$count])
      }
    }
    Context 'Output' {
      It 'returns the WAV data of the archive in file name order' {
        $result = Get-VoicevoxSynthesis -Url 'http://localhost:50021' -Query @(
          [PSCustomObject]@{ text = 'a' }
          [PSCustomObject]@{ text = 'b' }
        ) -Speaker 1

        $result.GetType().Name | Should-BeString -Expected 'Byte[][]'
        $result | Should-BeCollection -Count 2
        [Convert]::ToBase64String($result[0]) | Should-BeString -Expected ([Convert]::ToBase64String($wave))
        [Convert]::ToBase64String($result[1]) | Should-BeString -Expected ([Convert]::ToBase64String($wave))
      }
      It 'posts the queries as a JSON array with the speaker' {
        Get-VoicevoxSynthesis -Url 'http://localhost:50021' -Query @(
          [PSCustomObject]@{ text = 'a' }
          [PSCustomObject]@{ text = 'b' }
        ) -Speaker 1 | Out-Null

        Should-Invoke -CommandName Invoke-WebRequest -Times 1 -Exactly -ParameterFilter {
          $Uri -eq 'http://localhost:50021/multi_synthesis?speaker=1' -and
          @($Body | ConvertFrom-Json).Count -eq 2
        }
      }
    }
    Context 'Edge cases' {
      It 'throws when the archive does not contain any WAV data' {
        Mock -CommandName Invoke-WebRequest -ParameterFilter { $Uri -like '*/multi_synthesis*' } -MockWith {
          param (
            [string]
            $OutFile
          )
          [File]::WriteAllBytes($OutFile, $archives[0])
        }

        {
          Get-VoicevoxSynthesis -Url 'http://localhost:50021' -Query @([PSCustomObject]@{ text = 'a' }) -Speaker 1
        } | Should-Throw -ExceptionType ([InvalidDataException])
      }
    }
  }
  Describe 'Select-VoicevoxSpeaker' {
    BeforeEach {
      Mock -CommandName Invoke-RestMethod -MockWith {
        @(
          [PSCustomObject]@{
            name   = 'Speaker A'
            styles = @(
              [PSCustomObject]@{ id = 1; name = 'Normal' }
              [PSCustomObject]@{ id = 2; name = 'Happy' }
            )
          }
        )
      }
    }
    Context 'Output' {
      It 'returns the speaker id that is read from the host' {
        Mock -CommandName Read-Host -MockWith { '2' }

        Select-VoicevoxSpeaker -Url 'http://localhost:50021' | Should-Be -Expected 2
      }
      It 'repeats the prompt until a valid integer is entered' {
        $answers = [Collections.Generic.Queue[string]]::new()
        $answers.Enqueue('invalid')
        $answers.Enqueue('1')
        Mock -CommandName Read-Host -MockWith { $answers.Dequeue() }

        Select-VoicevoxSpeaker -Url 'http://localhost:50021' | Should-Be -Expected 1
        Should-Invoke -CommandName Read-Host -Times 2 -Exactly
      }
    }
    Context 'Edge cases' {
      It 'throws when the engine does not provide any speakers' {
        Mock -CommandName Invoke-RestMethod -MockWith { @() }

        { Select-VoicevoxSpeaker -Url 'http://localhost:50021' } | Should-Throw -ExceptionType ([InvalidOperationException])
      }
    }
  }
  #endregion
  #region Public
  Describe 'Get-VoicevoxSpeaker' {
    BeforeEach {
      Mock -CommandName Invoke-RestMethod -MockWith {
        @(
          [PSCustomObject]@{
            name   = 'Speaker A'
            styles = @(
              [PSCustomObject]@{ id = 1; name = 'Normal' }
              [PSCustomObject]@{ id = 2; name = 'Happy' }
            )
          }
          [PSCustomObject]@{
            name   = 'Speaker B'
            styles = @(
              [PSCustomObject]@{ id = 3; name = 'Normal' }
            )
          }
        )
      }
    }
    Context 'ParameterSetName' {
      It 'gets one object for each speaker style from the default URL' {
        $result = @(Get-VoicevoxSpeaker)

        $result | Should-BeCollection -Count 3
        $result.Id | Should-BeCollection -Expected @(1, 2, 3)
        Should-Invoke -CommandName Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
          $Uri -eq 'http://localhost:50021/speakers'
        }
      }
    }
    Context 'Output' {
      It 'returns speaker style objects' {
        $result = @(Get-VoicevoxSpeaker)

        $result[0].GetType().Name | Should-BeString -Expected 'VoicevoxSpeaker'
        $result[0].PSObject.Properties.Name | Should-BeCollection -Expected @('Id', 'Speaker', 'Style')
        $result[0].Speaker | Should-BeString -Expected 'Speaker A'
        $result[0].Style | Should-BeString -Expected 'Normal'
      }
    }
    Context 'Other parameters' {
      It 'gets the speaker styles from the specified URL' {
        Get-VoicevoxSpeaker -Url 'http://localhost:50022' | Out-Null

        Should-Invoke -CommandName Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
          $Uri -eq 'http://localhost:50022/speakers'
        }
      }
    }
    Context 'Edge cases' {
      It 'throws when the speaker list cannot be retrieved' {
        Mock -CommandName Invoke-RestMethod -MockWith { throw 'The engine is not running.' }

        { Get-VoicevoxSpeaker } | Should-Throw -ExceptionType ([InvalidOperationException])
      }
    }
  }
  Describe 'ConvertTo-VoicevoxAudio' {
    BeforeEach {
      Mock -CommandName Invoke-RestMethod -ParameterFilter { $Uri -like '*/audio_query*' } -MockWith {
        [PSCustomObject]@{ text = 'query'; speaker = 1 }
      }
      Mock -CommandName Invoke-RestMethod -ParameterFilter { $Uri -like '*/speakers*' } -MockWith {
        @(
          [PSCustomObject]@{
            name   = 'Speaker A'
            styles = @(
              [PSCustomObject]@{ id = 1; name = 'Normal' }
            )
          }
        )
      }
      Mock -CommandName Invoke-WebRequest -ParameterFilter { $Uri -like '*/multi_synthesis*' } -MockWith {
        param (
          [string]
          $Uri,
          [string]
          $OutFile,
          [string]
          $Body
        )
        [void] $Uri
        $count = @($Body | ConvertFrom-Json).Count
        [File]::WriteAllBytes($OutFile, $archives[$count])
      }
      $directory = $TestDrive | Join-Path -ChildPath "Voicevox.$([guid]::NewGuid().ToString('N'))"
      New-Item -Path $directory -ItemType Directory | Out-Null
      $inputFile = $directory | Join-Path -ChildPath 'script.txt'
      New-TestTextFile -Path $inputFile | Out-Null
      $outputDirectory = $directory | Join-Path -ChildPath 'out'
      New-Item -Path $outputDirectory -ItemType Directory | Out-Null
    }
    Context 'ParameterSetName' {
      It 'creates a single WAV file by LiteralPath' {
        $result = ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory -Speaker 1

        $result | Should-HaveType -Expected [System.IO.FileInfo]
        $result.FullName | Should-BeString -Expected ($outputDirectory | Join-Path -ChildPath 'script.wav')
      }
      It 'creates a single WAV file by Path' {
        $result = ConvertTo-VoicevoxAudio -Path $inputFile -Destination $outputDirectory -Speaker 1

        $result.FullName | Should-BeString -Expected ($outputDirectory | Join-Path -ChildPath 'script.wav')
      }
      It 'accepts the source path from the pipeline' {
        $result = $inputFile | ConvertTo-VoicevoxAudio -Destination $outputDirectory -Speaker 1

        $result.FullName | Should-BeString -Expected ($outputDirectory | Join-Path -ChildPath 'script.wav')
      }
      It 'creates one WAV file per source file for wildcard input' {
        $secondFile = $directory | Join-Path -ChildPath 'second.txt'
        New-TestTextFile -Path $secondFile | Out-Null

        $result = @(ConvertTo-VoicevoxAudio -Path ($directory | Join-Path -ChildPath '*.txt') -Destination $outputDirectory -Speaker 1)

        $result | Should-BeCollection -Count 2
        @($result.Name) | Should-ContainCollection -Expected @('script.wav', 'second.wav')
      }
      It 'treats wildcard characters in LiteralPath literally' {
        $literalFile = $directory | Join-Path -ChildPath '[script].txt'
        New-TestTextFile -Path $literalFile | Out-Null

        $result = ConvertTo-VoicevoxAudio -LiteralPath $literalFile -Destination $outputDirectory -Speaker 1

        $result.FullName | Should-BeString -Expected ($outputDirectory | Join-Path -ChildPath '[script].wav')
      }
    }
    Context 'Output' {
      It 'writes valid WAV audio for every sentence' {
        $result = ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory -Speaker 1

        $bytes = [File]::ReadAllBytes($result.FullName)
        [Encoding]::ASCII.GetString($bytes, 0, 4) | Should-BeString -Expected 'RIFF'
        (Get-VoicevoxWaveChunk -Bytes $bytes).Data.Length | Should-Be -Expected 144
      }
      It 'creates one audio query for each sentence' {
        ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory -Speaker 1 | Out-Null

        Should-Invoke -CommandName Invoke-RestMethod -Times 3 -Exactly -ParameterFilter {
          $Uri -like '*/audio_query?text=*' -and $Uri -like '*&speaker=1'
        }
      }
    }
    Context 'SupportsShouldProcess' {
      It 'does not write the audio file when WhatIf is specified' {
        ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory -Speaker 1 -WhatIf

        (Test-Path -LiteralPath ($outputDirectory | Join-Path -ChildPath 'script.wav')) | Should-BeFalse
        Should-Invoke -CommandName Invoke-WebRequest -Times 0 -Exactly
      }
      It 'writes the audio file when Confirm is accepted' {
        ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory -Speaker 1 -Confirm:$false

        (Test-Path -LiteralPath ($outputDirectory | Join-Path -ChildPath 'script.wav')) | Should-BeTrue
      }
      It 'does not write split audio files when WhatIf is specified' {
        ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory -Speaker 1 -Split -WhatIf

        @(Get-ChildItem -Path $outputDirectory -File -Filter '*.wav') | Should-BeCollection -Count 0
      }
    }
    Context 'Other parameters' {
      It 'writes one WAV file per sentence with Split' {
        $result = @(ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory -Speaker 1 -Split)

        $splitDirectory = $outputDirectory | Join-Path -ChildPath 'script'
        $result.FullName | Should-BeCollection -Expected @(
          ($splitDirectory | Join-Path -ChildPath '1.wav')
          ($splitDirectory | Join-Path -ChildPath '2.wav')
          ($splitDirectory | Join-Path -ChildPath '3.wav')
        )
      }
      It 'expands a sequence template when Split is specified' {
        $destination = $directory | Join-Path -ChildPath 'line_%03d.wav'

        $result = @(ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $destination -Speaker 1 -Split)

        $result.Name | Should-BeCollection -Expected @('line_001.wav', 'line_002.wav', 'line_003.wav')
      }
      It 'overwrites an existing file when Force is specified' {
        $outputFile = $outputDirectory | Join-Path -ChildPath 'script.wav'
        [File]::WriteAllBytes($outputFile, [byte[]] @(1, 2, 3))

        ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory -Speaker 1 -Force | Out-Null

        (Get-Item -LiteralPath $outputFile).Length | Should-BeGreaterThan -Expected 3
      }
      It 'passes the specified URL to the API calls' {
        ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory -Speaker 1 -Url 'http://localhost:50022' | Out-Null

        Should-Invoke -CommandName Invoke-RestMethod -Times 3 -Exactly -ParameterFilter {
          $Uri -like 'http://localhost:50022/audio_query*'
        }
        Should-Invoke -CommandName Invoke-WebRequest -Times 1 -Exactly -ParameterFilter {
          $Uri -like 'http://localhost:50022/multi_synthesis*'
        }
      }
      It 'prompts for the speaker when Speaker is omitted' {
        Mock -CommandName Read-Host -MockWith { '1' }

        ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory | Out-Null

        (Test-Path -LiteralPath ($outputDirectory | Join-Path -ChildPath 'script.wav')) | Should-BeTrue
      }
    }
    Context 'Edge cases' {
      It 'throws when the input file does not exist' {
        {
          ConvertTo-VoicevoxAudio -LiteralPath ($directory | Join-Path -ChildPath 'missing.txt') -Destination $outputDirectory -Speaker 1
        } | Should-Throw
      }
      It 'throws when the input pattern does not match any file' {
        {
          ConvertTo-VoicevoxAudio -Path ($directory | Join-Path -ChildPath '*.md') -Destination $outputDirectory -Speaker 1
        } | Should-Throw
      }
      It 'throws when the input file type is not supported' {
        $path = $directory | Join-Path -ChildPath 'source.bin'
        [File]::WriteAllBytes($path, [byte[]] @(1, 2, 3))

        {
          ConvertTo-VoicevoxAudio -LiteralPath $path -Destination $outputDirectory -Speaker 1
        } | Should-Throw -ExceptionType ([NotSupportedException])
      }
      It 'warns when the input file does not contain any text' {
        $path = $directory | Join-Path -ChildPath 'empty.txt'
        [File]::WriteAllText($path, " `r`n`r`n", [UTF8Encoding]::new($false))

        $null = ConvertTo-VoicevoxAudio -LiteralPath $path -Destination $outputDirectory -Speaker 1 -WarningVariable warnings -WarningAction SilentlyContinue

        $warnings.Count | Should-BeGreaterThan -Expected 0
        @(Get-ChildItem -Path $outputDirectory -File -Filter '*.wav') | Should-BeCollection -Count 0
      }
      It 'warns and skips an existing file when Force is omitted' {
        $outputFile = $outputDirectory | Join-Path -ChildPath 'script.wav'
        [File]::WriteAllBytes($outputFile, [byte[]] @(1, 2, 3))

        $null = ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination $outputDirectory -Speaker 1 -WarningVariable warnings -WarningAction SilentlyContinue

        $warnings.Count | Should-BeGreaterThan -Expected 0
        (Get-Item -LiteralPath $outputFile).Length | Should-Be -Expected 3
        Should-Invoke -CommandName Invoke-WebRequest -Times 0 -Exactly
      }
      It 'throws when multiple input files are matched without a destination directory' {
        $secondFile = $directory | Join-Path -ChildPath 'second.txt'
        New-TestTextFile -Path $secondFile | Out-Null

        {
          ConvertTo-VoicevoxAudio -Path ($directory | Join-Path -ChildPath '*.txt') -Destination ($directory | Join-Path -ChildPath 'single.wav') -Speaker 1
        } | Should-Throw -ExceptionType ([ArgumentException])
      }
      It 'throws when Split is specified without a destination directory or sequence template' {
        {
          ConvertTo-VoicevoxAudio -LiteralPath $inputFile -Destination ($directory | Join-Path -ChildPath 'single.wav') -Speaker 1 -Split
        } | Should-Throw -ExceptionType ([ArgumentException])
      }
    }
  }
  #endregion
}

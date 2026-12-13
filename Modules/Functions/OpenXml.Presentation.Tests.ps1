#Requires -Modules Pester
using module .\..\Automation.Desktop.psd1
using namespace System.Diagnostics.CodeAnalysis

[CmdletBinding()]
[SuppressMessage('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Test scripts often use variables for setup and verification that may not be assigned in a way that satisfies this rule')]
param ()
Set-StrictMode -Version Latest

InModuleScope -ModuleName 'Automation.Desktop' {
  BeforeAll {
    function New-TestPresentation {
      [CmdletBinding()]
      [OutputType([string])]
      [SuppressMessage('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This test helper only creates temporary files and does not change system state.')]
      param (
        [Parameter(Mandatory)]
        [string]
        $Path,
        [Parameter()]
        [hashtable[]]
        $Slide = @()
      )
      $slideNamespace = 'http://schemas.openxmlformats.org/presentationml/2006/main'
      $drawingNamespace = 'http://schemas.openxmlformats.org/drawingml/2006/main'
      $document = [DocumentFormat.OpenXml.Packaging.PresentationDocument]::Create($Path, [DocumentFormat.OpenXml.PresentationDocumentType]::Presentation)
      try {
        $presentationPart = $document.AddPresentationPart()
        $presentationPart.Presentation = [DocumentFormat.OpenXml.Presentation.Presentation]::new()
        $slideIdList = $presentationPart.Presentation.AppendChild([DocumentFormat.OpenXml.Presentation.SlideIdList]::new())
        $page = 0
        foreach ($specification in $Slide) {
          $page++
          $attributes = if ($specification.ContainsKey('Hidden') -and $specification.Hidden) {
            ' show="0"'
          } else {
            [string]::Empty
          }
          $slidePart = $presentationPart.AddNewPart[DocumentFormat.OpenXml.Packaging.SlidePart]()
          $slidePart.Slide = [DocumentFormat.OpenXml.Presentation.Slide]::new("<p:sld xmlns:p=`"$slideNamespace`" xmlns:a=`"$drawingNamespace`"$attributes><p:cSld><p:spTree/></p:cSld></p:sld>")
          if ($specification.ContainsKey('Text') -and -not [string]::IsNullOrEmpty($specification.Text)) {
            $paragraphs = foreach ($line in ($specification.Text -split '\r\n|\n')) {
              "<a:p><a:r><a:t>$line</a:t></a:r></a:p>"
            }
            $notesSlidePart = $slidePart.AddNewPart[DocumentFormat.OpenXml.Packaging.NotesSlidePart]()
            $notesSlidePart.NotesSlide = [DocumentFormat.OpenXml.Presentation.NotesSlide]::new("<p:notes xmlns:p=`"$slideNamespace`" xmlns:a=`"$drawingNamespace`"><p:cSld><p:spTree><p:sp><p:nvSpPr><p:cNvPr id=`"2`" name=`"Notes Placeholder`"/><p:cNvSpPr/><p:nvPr><p:ph type=`"body`"/></p:nvPr></p:nvSpPr><p:spPr/><p:txBody><a:bodyPr/>$($paragraphs -join [string]::Empty)</p:txBody></p:sp></p:spTree></p:cSld></p:notes>")
          }
          $slideId = $slideIdList.AppendChild([DocumentFormat.OpenXml.Presentation.SlideId]::new())
          $slideId.Id = [uint32](255 + $page)
          $slideId.RelationshipId = $presentationPart.GetIdOfPart($slidePart)
        }
      } finally {
        $document.Dispose()
      }
      return $Path
    }
  }
  Describe 'Get-PresentationSpeakerNote' {
    BeforeEach {
      $directory = $TestDrive | Join-Path -ChildPath "OpenXml.$([guid]::NewGuid().ToString('N'))"
      New-Item -Path $directory -ItemType Directory | Out-Null
      $path = $directory | Join-Path -ChildPath 'Presentation.pptx'
      $text = [guid]::NewGuid().ToString('N')
    }
    Context 'ParameterSetName' {
      It 'gets speaker notes by Path' {
        New-TestPresentation -Path $path -Slide @(@{ Text = $text }) | Out-Null

        $result = Get-PresentationSpeakerNote -Path $path

        $result.Items[0].Text | Should-BeString -Expected $text
      }
      It 'gets speaker notes by LiteralPath' {
        New-TestPresentation -Path $path -Slide @(@{ Text = $text }) | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path

        $result.Items[0].Text | Should-BeString -Expected $text
      }
      It 'gets speaker notes from the pipeline by property name' {
        New-TestPresentation -Path $path -Slide @(@{ Text = $text }) | Out-Null

        $result = [PSCustomObject]@{ Path = $path } | Get-PresentationSpeakerNote

        $result.Items[0].Text | Should-BeString -Expected $text
      }
    }
    Context 'Output' {
      It 'returns a SpeakerNotes object' {
        New-TestPresentation -Path $path -Slide @(@{ Text = $text }) | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path

        $result.GetType().Name | Should-BeString -Expected 'SpeakerNotes'
        $result.Path | Should-BeString -Expected $path
        $result.Items.GetType().Name | Should-BeString -Expected 'SpeakerNote[]'
      }
      It 'numbers each note by the slide index' {
        New-TestPresentation -Path $path -Slide @(@{ }, @{ Text = $text }) | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path

        $result.Items | Should-BeCollection -Count 1
        $result.Items[0].Page | Should-Be -Expected 2
      }
      It 'keeps every paragraph of a note' {
        New-TestPresentation -Path $path -Slide @(@{ Text = "first`r`nsecond" }) | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path

        $result.Items[0].Text | Should-BeString -Expected "first`rsecond"
      }
      It 'does not include slides without a note' {
        New-TestPresentation -Path $path -Slide @(@{ }, @{ Text = $text }) | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path

        $result.Items | Should-BeCollection -Count 1
      }
      It 'returns no item when the presentation has no slide' {
        New-TestPresentation -Path $path | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path

        $result.Items | Should-BeCollection -Count 0
      }
    }
    Context 'Other parameters' {
      It 'does not include hidden slides by default' {
        New-TestPresentation -Path $path -Slide @(@{ Text = 'visible' }, @{ Text = 'hidden'; Hidden = $true }) | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path

        $result.Items | Should-BeCollection -Count 1
        $result.Items[0].Text | Should-BeString -Expected 'visible'
      }
      It 'includes hidden slides with Force' {
        New-TestPresentation -Path $path -Slide @(@{ Text = 'visible' }, @{ Text = 'hidden'; Hidden = $true }) | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path -Force

        $result.Items | Should-BeCollection -Count 2
        $result.Items[1].Text | Should-BeString -Expected 'hidden'
      }
      It 'selects the slides specified by Range' {
        New-TestPresentation -Path $path -Slide @(@{ Text = 'one' }, @{ Text = 'two' }, @{ Text = 'three' }) | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path -Range '1, 3'

        $result.Items | Should-BeCollection -Count 2
        $result.Items[0].Page | Should-Be -Expected 1
        $result.Items[1].Page | Should-Be -Expected 3
      }
      It 'selects the slides specified by a reverse Range' {
        New-TestPresentation -Path $path -Slide @(@{ Text = 'one' }, @{ Text = 'two' }) | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path -Range '2-1'

        $result.Items | Should-BeCollection -Count 2
        $result.Items[0].Page | Should-Be -Expected 2
        $result.Items[1].Page | Should-Be -Expected 1
      }
    }
    Context 'Edge cases' {
      It 'does not treat wildcard characters in LiteralPath as wildcards' {
        $path = $directory | Join-Path -ChildPath '[Presentation].pptx'
        New-TestPresentation -Path $path -Slide @(@{ Text = $text }) | Out-Null

        $result = Get-PresentationSpeakerNote -LiteralPath $path

        $result.Items[0].Text | Should-BeString -Expected $text
      }
      It 'throws when the document is not a presentation' {
        $path = $directory | Join-Path -ChildPath 'Book.xlsx'
        Out-File -LiteralPath $path

        { Get-PresentationSpeakerNote -LiteralPath $path } | Should-Throw -ExceptionType ([NotSupportedException])
      }
      It 'throws when the presentation has no presentation part' {
        New-Item -Path $path -ItemType File | Out-Null

        { Get-PresentationSpeakerNote -LiteralPath $path } | Should-Throw -ExceptionType ([InvalidDataException])
      }
      It 'throws when the file is not an Open XML package' {
        Out-File -LiteralPath $path -InputObject 'not a package'

        { Get-PresentationSpeakerNote -LiteralPath $path } | Should-Throw -ExceptionType ([InvalidDataException])
      }
      It 'throws when the Range exceeds the slide count' {
        New-TestPresentation -Path $path -Slide @(@{ Text = $text }) | Out-Null

        { Get-PresentationSpeakerNote -LiteralPath $path -Range '2' } | Should-Throw -ExceptionType ([ArgumentOutOfRangeException])
      }
      It 'throws when the presentation has no slide and Range is specified' {
        New-TestPresentation -Path $path | Out-Null

        { Get-PresentationSpeakerNote -LiteralPath $path -Range '1' } | Should-Throw -ExceptionType ([ArgumentOutOfRangeException])
      }
      It 'throws when the Range cannot be parsed' {
        New-TestPresentation -Path $path -Slide @(@{ Text = $text }) | Out-Null

        { Get-PresentationSpeakerNote -LiteralPath $path -Range 'a' } | Should-Throw
      }
    }
  }
}

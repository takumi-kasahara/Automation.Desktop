#Requires -Modules Pester
using module .\..\Automation.Desktop.psd1
using namespace System.Diagnostics.CodeAnalysis
using namespace System.Management.Automation

[CmdletBinding()]
[SuppressMessage('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Test scripts often use variables for setup and verification that may not be assigned in a way that satisfies this rule')]
param ()
Set-StrictMode -Version Latest

InModuleScope -ModuleName 'Automation.Desktop' {
  BeforeAll {
    function New-TestPackage {
      [CmdletBinding()]
      [OutputType([string])]
      [SuppressMessage('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This test helper only creates temporary files and does not change system state.')]
      param (
        [Parameter(Mandatory)]
        [string]
        $Path,
        [Parameter(Mandatory)]
        [ValidateSet('Spreadsheet', 'Presentation', 'Wordprocessing')]
        [string]
        $DocumentType,
        [hashtable]
        $Property = @{}
      )
      $document = switch -Exact -CaseSensitive ($DocumentType) {
        'Spreadsheet' {
          [DocumentFormat.OpenXml.Packaging.SpreadsheetDocument]::Create($Path, [DocumentFormat.OpenXml.SpreadsheetDocumentType]::Workbook)
        }
        'Presentation' {
          [DocumentFormat.OpenXml.Packaging.PresentationDocument]::Create($Path, [DocumentFormat.OpenXml.PresentationDocumentType]::Presentation)
        }
        'Wordprocessing' {
          [DocumentFormat.OpenXml.Packaging.WordprocessingDocument]::Create($Path, [DocumentFormat.OpenXml.WordprocessingDocumentType]::Document)
        }
      }
      try {
        switch -Exact -CaseSensitive ($DocumentType) {
          'Spreadsheet' {
            $workbookPart = $document.AddWorkbookPart()
            $workbookPart.Workbook = [DocumentFormat.OpenXml.Spreadsheet.Workbook]::new()
          }
          'Presentation' {
            $presentationPart = $document.AddPresentationPart()
            $presentationPart.Presentation = [DocumentFormat.OpenXml.Presentation.Presentation]::new()
          }
          'Wordprocessing' {
            $mainDocumentPart = $document.AddMainDocumentPart()
            $mainDocumentPart.Document = [DocumentFormat.OpenXml.Wordprocessing.Document]::new()
          }
        }
        $packageProperties = $document.PackageProperties
        foreach ($name in $Property.Keys) {
          $packageProperties.$name = $Property[$name]
        }
      } finally {
        $document.Dispose()
      }
      return $Path
    }
  }
  Describe 'Get-OpenXmlPackageProperty' {
    BeforeEach {
      $directory = $TestDrive | Join-Path -ChildPath "OpenXml.$([guid]::NewGuid().ToString('N'))"
      New-Item -Path $directory -ItemType Directory | Out-Null
      $path = $directory | Join-Path -ChildPath 'Book.xlsx'
      $title = [guid]::NewGuid().ToString('N')
    }
    Context 'ParameterSetName' {
      It 'reads properties by Path' {
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null

        $result = Get-OpenXmlPackageProperty -Path $path

        $result.Title | Should-BeString -Expected $title
      }
      It 'reads properties by Path with wildcard' {
        $paths = @(
          $directory | Join-Path -ChildPath '1.xlsx'
          $directory | Join-Path -ChildPath '2.xlsx'
        )
        $paths | ForEach-Object { New-TestPackage -Path $_ -DocumentType Spreadsheet | Out-Null }

        $results = @(Get-OpenXmlPackageProperty -Path ($directory | Join-Path -ChildPath '*.xlsx'))

        $results | Should-BeCollection -Count 2
        $results.Path | Should-BeCollection -Expected $paths
      }
      It 'reads properties by Path with ValueFromPipeline' {
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null

        $result = $path | Get-OpenXmlPackageProperty

        $result.Title | Should-BeString -Expected $title
      }
      It 'reads properties by Path with ValueFromPipelineByPropertyName' {
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null

        $result = [PSCustomObject]@{ Path = $path } | Get-OpenXmlPackageProperty

        $result.Title | Should-BeString -Expected $title
      }
      It 'reads properties by LiteralPath' {
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null

        $result = Get-OpenXmlPackageProperty -LiteralPath $path

        $result.Title | Should-BeString -Expected $title
      }
      It 'reads properties by LiteralPath with ValueFromPipelineByPropertyName' {
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null

        $result = [PSCustomObject]@{ PSPath = $path } | Get-OpenXmlPackageProperty

        $result.Title | Should-BeString -Expected $title
      }
    }
    Context 'Output' {
      It 'returns an OpenXmlPackageProperty object' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        $result = Get-OpenXmlPackageProperty -LiteralPath $path

        $result.GetType().Name | Should-BeString -Expected 'OpenXmlPackageProperty'
        $result.Path | Should-BeString -Expected $path
      }
      It 'returns Spreadsheet for a spreadsheet document' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        $result = Get-OpenXmlPackageProperty -LiteralPath $path

        $result.DocumentType.ToString() | Should-BeString -Expected 'Spreadsheet'
      }
      It 'returns Presentation for a presentation document' {
        $path = $directory | Join-Path -ChildPath 'Presentation.pptx'
        New-TestPackage -Path $path -DocumentType Presentation | Out-Null

        $result = Get-OpenXmlPackageProperty -LiteralPath $path

        $result.DocumentType.ToString() | Should-BeString -Expected 'Presentation'
      }
      It 'returns Wordprocessing for a word processing document' {
        $path = $directory | Join-Path -ChildPath 'Document.docx'
        New-TestPackage -Path $path -DocumentType Wordprocessing | Out-Null

        $result = Get-OpenXmlPackageProperty -LiteralPath $path

        $result.DocumentType.ToString() | Should-BeString -Expected 'Wordprocessing'
      }
      It 'returns all package property values' {
        $lastPrinted = [datetime]::new(2024, 1, 2, 3, 4, 5, [DateTimeKind]::Utc)
        $created = [datetime]::new(2024, 2, 3, 4, 5, 6, [DateTimeKind]::Utc)
        $modified = [datetime]::new(2024, 3, 4, 5, 6, 7, [DateTimeKind]::Utc)
        $properties = @{
          Title          = $title
          Subject        = 'Subject'
          Creator        = 'Creator'
          Keywords       = 'Keywords'
          Description    = 'Description'
          LastModifiedBy = 'LastModifiedBy'
          Revision       = '7'
          LastPrinted    = $lastPrinted
          Created        = $created
          Modified       = $modified
          Category       = 'Category'
          Identifier     = 'Identifier'
          ContentType    = 'ContentType'
          Language       = 'Language'
          Version        = '1.2.3'
          ContentStatus  = 'ContentStatus'
        }
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property $properties | Out-Null

        $result = Get-OpenXmlPackageProperty -LiteralPath $path

        foreach ($name in $properties.Keys) {
          if ($properties[$name] -is [datetime]) {
            $result.$name.ToUniversalTime() | Should-Be -Expected $properties[$name]
          } else {
            $result.$name | Should-BeString -Expected $properties[$name]
          }
        }
      }
      It 'returns empty strings for unset string package properties' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        $result = Get-OpenXmlPackageProperty -LiteralPath $path

        foreach ($name in 'Title', 'Subject', 'Creator', 'Keywords', 'Description', 'LastModifiedBy', 'Revision', 'Category', 'Identifier', 'ContentType', 'Language', 'Version', 'ContentStatus') {
          $result.$name | Should-BeEmptyString
        }
      }
      It 'returns null for unset date package properties' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        $result = Get-OpenXmlPackageProperty -LiteralPath $path

        $result.LastPrinted | Should-BeNull
        $result.Created | Should-BeNull
        $result.Modified | Should-BeNull
      }
      It 'does not modify the file' {
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null
        $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash

        $null = Get-OpenXmlPackageProperty -LiteralPath $path

        (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash | Should-BeString -Expected $hash
      }
    }
    Context 'Edge cases' {
      It 'does not treat wildcard characters in LiteralPath as wildcards' {
        $path = $directory | Join-Path -ChildPath '[Book].xlsx'
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null

        $result = Get-OpenXmlPackageProperty -LiteralPath $path

        $result.Path | Should-BeString -Expected $path
        $result.Title | Should-BeString -Expected $title
      }
      It 'throws when the document extension is not supported' {
        $path = $directory | Join-Path -ChildPath 'Document.txt'
        New-Item -Path $path -ItemType File | Out-Null

        { Get-OpenXmlPackageProperty -LiteralPath $path } | Should-Throw -ExceptionType ([NotSupportedException])
      }
      It 'throws when the file is not an Open XML package' {
        $path = $directory | Join-Path -ChildPath 'Invalid.xlsx'
        New-Item -Path $path -ItemType File | Out-Null

        { Get-OpenXmlPackageProperty -LiteralPath $path } | Should-Throw -ExceptionType ([InvalidDataException])
      }
    }
  }
  Describe 'Set-OpenXmlPackageProperty' {
    BeforeEach {
      $directory = $TestDrive | Join-Path -ChildPath "OpenXml.$([guid]::NewGuid().ToString('N'))"
      New-Item -Path $directory -ItemType Directory | Out-Null
      $path = $directory | Join-Path -ChildPath 'Book.xlsx'
      $title = [guid]::NewGuid().ToString('N')
    }
    Context 'ParameterSetName' {
      It 'writes a property by Path' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        Set-OpenXmlPackageProperty -Path $path -Name Title -Value $title

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
      It 'writes a property by Path with wildcard' {
        $paths = @(
          $directory | Join-Path -ChildPath '1.xlsx'
          $directory | Join-Path -ChildPath '2.xlsx'
        )
        $paths | ForEach-Object { New-TestPackage -Path $_ -DocumentType Spreadsheet | Out-Null }

        Set-OpenXmlPackageProperty -Path ($directory | Join-Path -ChildPath '*.xlsx') -Name Category -Value 'Archive'

        (Get-OpenXmlPackageProperty -Path ($directory | Join-Path -ChildPath '*.xlsx')).Category | Should-BeCollection -Expected @('Archive', 'Archive')
      }
      It 'writes a property by Path with ValueFromPipeline' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        $path | Set-OpenXmlPackageProperty -Name Title -Value $title

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
      It 'writes a property by Path with ValueFromPipelineByPropertyName' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        [PSCustomObject]@{ Path = $path } | Set-OpenXmlPackageProperty -Name Title -Value $title

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
      It 'writes a property by LiteralPath' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value $title

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
      It 'writes a property by LiteralPath with ValueFromPipelineByPropertyName' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        [PSCustomObject]@{ PSPath = $path } | Set-OpenXmlPackageProperty -Name Title -Value $title

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
      It 'writes several properties by Path with InputObject' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        Set-OpenXmlPackageProperty -Path $path -InputObject ([PSCustomObject]@{ Title = $title; Creator = 'Automation'; Revision = 3 })

        $result = Get-OpenXmlPackageProperty -LiteralPath $path
        $result.Title | Should-BeString -Expected $title
        $result.Creator | Should-BeString -Expected 'Automation'
        $result.Revision | Should-BeString -Expected '3'
      }
      It 'writes several properties by LiteralPath with a dictionary InputObject' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -InputObject @{ Subject = 'Subject'; Keywords = 'report;quarterly' }

        $result = Get-OpenXmlPackageProperty -LiteralPath $path
        $result.Subject | Should-BeString -Expected 'Subject'
        $result.Keywords | Should-BeString -Expected 'report;quarterly'
      }
      It 'writes properties from the output of Get-OpenXmlPackageProperty' {
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null

        Get-OpenXmlPackageProperty -LiteralPath $path |
        Set-OpenXmlPackageProperty -InputObject @{ Category = 'Archived' }

        $result = Get-OpenXmlPackageProperty -LiteralPath $path
        $result.Title | Should-BeString -Expected $title
        $result.Category | Should-BeString -Expected 'Archived'
      }
    }
    Context 'Output' {
      It 'does not emit output by default' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        $result = Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value $title

        $result | Should-BeNull
      }
      It 'returns the updated properties with PassThru' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        $result = Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value $title -PassThru

        $result.GetType().Name | Should-BeString -Expected 'OpenXmlPackageProperty'
        $result.Path | Should-BeString -Expected $path
        $result.Title | Should-BeString -Expected $title
      }
      It 'returns each document updated by a wildcard with PassThru' {
        $paths = @(
          $directory | Join-Path -ChildPath '1.xlsx'
          $directory | Join-Path -ChildPath '2.xlsx'
        )
        $paths | ForEach-Object { New-TestPackage -Path $_ -DocumentType Spreadsheet | Out-Null }

        $results = @(Set-OpenXmlPackageProperty -Path ($directory | Join-Path -ChildPath '*.xlsx') -Name Category -Value 'Archive' -PassThru)

        $results | Should-BeCollection -Count 2
        $results.Category | Should-BeCollection -Expected @('Archive', 'Archive')
      }
      It 'writes to a presentation document' {
        $path = $directory | Join-Path -ChildPath 'Presentation.pptx'
        New-TestPackage -Path $path -DocumentType Presentation | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value $title

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
      It 'writes to a word processing document' {
        $path = $directory | Join-Path -ChildPath 'Document.docx'
        New-TestPackage -Path $path -DocumentType Wordprocessing | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value $title

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
    }
    Context 'Property values' {
      It 'matches the property name case-insensitively' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -Name 'title' -Value $title

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
      It 'converts the value to the property type' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -Name Revision -Value 42

        (Get-OpenXmlPackageProperty -LiteralPath $path).Revision | Should-BeString -Expected '42'
      }
      It 'converts date values to UTC' {
        $local = [datetime]::new(2024, 5, 6, 7, 8, 9, [DateTimeKind]::Local)
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -Name Created -Value $local

        $result = Get-OpenXmlPackageProperty -LiteralPath $path
        $result.Created.ToUniversalTime() | Should-Be -Expected $local.ToUniversalTime()
      }
      It 'clears a property with an empty string' {
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value ([string]::Empty)

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeEmptyString
      }
      It 'clears a property with a null value' {
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value $null

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeEmptyString
      }
      It 'ignores input object properties that are not package properties' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -InputObject ([PSCustomObject]@{ Title = $title; Path = 'ignore'; DocumentType = 'ignore'; Unknown = 'ignore' })

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
    }
    Context 'Other parameters' {
      It 'does not modify the document with WhatIf' {
        New-TestPackage -Path $path -DocumentType Spreadsheet -Property @{ Title = $title } | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value 'Changed' -WhatIf 6>$null

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
    }
    Context 'Edge cases' {
      It 'does not treat wildcard characters in LiteralPath as wildcards' {
        $path = $directory | Join-Path -ChildPath '[Book].xlsx'
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value $title

        (Get-OpenXmlPackageProperty -LiteralPath $path).Title | Should-BeString -Expected $title
      }
      It 'throws when the property name is unknown' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        { Set-OpenXmlPackageProperty -LiteralPath $path -Name 'Unknown' -Value $title } | Should-Throw -ExceptionType ([ArgumentException])
      }
      It 'throws when the input object has no writable package property' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        { Set-OpenXmlPackageProperty -LiteralPath $path -InputObject ([PSCustomObject]@{ Path = $path; Unknown = 'ignore' }) } | Should-Throw -ExceptionType ([ArgumentException])
      }
      It 'throws when the value cannot be converted' {
        New-TestPackage -Path $path -DocumentType Spreadsheet | Out-Null

        { Set-OpenXmlPackageProperty -LiteralPath $path -Name Created -Value 'not a date' } | Should-Throw -ExceptionType ([ArgumentException])
      }
      It 'throws when the document extension is not supported' {
        $path = $directory | Join-Path -ChildPath 'Document.txt'
        New-Item -Path $path -ItemType File | Out-Null

        { Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value $title } | Should-Throw -ExceptionType ([NotSupportedException])
      }
      It 'throws when the file is not an Open XML package' {
        $path = $directory | Join-Path -ChildPath 'Invalid.xlsx'
        Out-File -LiteralPath $path -InputObject 'not a package'

        { Set-OpenXmlPackageProperty -LiteralPath $path -Name Title -Value $title } | Should-Throw -ExceptionType ([InvalidDataException])
      }
    }
  }
  Describe '<FunctionName>' -ForEach @(
    @{
      FunctionName     = 'Test-SpreadsheetExtension'
      Extensions       = '.xlam', '.xlsm', '.xlsx', '.xltm', '.xltx'
      PrimaryExtension = '.xlsx'
      OtherExtensions  = '.ods', '.xls'
    }
    @{
      FunctionName     = 'Test-PresentationExtension'
      Extensions       = '.potm', '.potx', '.ppam', '.ppsm', '.ppsx', '.pptm', '.pptx'
      PrimaryExtension = '.pptx'
      OtherExtensions  = '.odp', '.ppt'
    }
    @{
      FunctionName     = 'Test-WordprocessingExtension'
      Extensions       = '.docm', '.docx', '.dotm', '.dotx'
      PrimaryExtension = '.docx'
      OtherExtensions  = '.odt', '.doc'
    }
  ) {
    BeforeEach {
      $directory = $TestDrive | Join-Path -ChildPath "OpenXml.$([guid]::NewGuid().ToString('N'))"
      New-Item -Path $directory -ItemType Directory | Out-Null
      $path = $directory | Join-Path -ChildPath "File$PrimaryExtension"
      Out-File -LiteralPath $path
      $otherPaths = foreach ($extension in $OtherExtensions) {
        $otherPath = $directory | Join-Path -ChildPath "Other$extension"
        Out-File -LiteralPath $otherPath
        $otherPath
      }
    }
    Context 'ParameterSetName' {
      It 'returns true by Path' {
        & $FunctionName -Path $path | Should-BeTrue
      }
      It 'returns true by Path with wildcard' {
        & $FunctionName -Path ($directory | Join-Path -ChildPath "*$PrimaryExtension") | Should-BeTrue
      }
      It 'returns true by Path with ValueFromPipeline' {
        $path | & $FunctionName | Should-BeTrue
      }
      It 'returns true by Path with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ Path = $path } | & $FunctionName | Should-BeTrue
      }
      It 'returns true by LiteralPath' {
        & $FunctionName -LiteralPath $path | Should-BeTrue
      }
      It 'returns true by LiteralPath with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ PSPath = $path } | & $FunctionName | Should-BeTrue
      }
    }
    Context 'Output' {
      It 'returns true for all supported extensions' {
        foreach ($extension in $Extensions) {
          $file = $directory | Join-Path -ChildPath "File$extension"
          Out-File -LiteralPath $file

          & $FunctionName -Path $file | Should-BeTrue -Because "the $extension extension is supported"
        }
      }
      It 'returns false for other document type extensions' {
        foreach ($otherPath in $otherPaths) {
          $extension = [IO.Path]::GetExtension($otherPath)

          & $FunctionName -Path $otherPath | Should-BeFalse -Because "$extension is not a supported extension"
        }
      }
      It 'returns false for a directory with a supported extension' {
        $folder = $directory | Join-Path -ChildPath "Folder$PrimaryExtension"
        New-Item -Path $folder -ItemType Directory | Out-Null

        & $FunctionName -Path $folder | Should-BeFalse
      }
      It 'returns true when only one of multiple paths is supported' {
        $paths = @($otherPaths) + @($path)

        & $FunctionName -Path $paths | Should-BeTrue
        & $FunctionName -LiteralPath $paths | Should-BeTrue
      }
      It 'returns a single boolean when multiple files match' {
        $results = @(& $FunctionName -Path ($directory | Join-Path -ChildPath '*'))

        $results | Should-BeCollection -Count 1
        $results[0] | Should-HaveType -Expected [bool]
        $results[0] | Should-BeTrue
      }
    }
    Context 'Edge cases' {
      It 'returns false when the wildcard matches no file' {
        & $FunctionName -Path ($directory | Join-Path -ChildPath '*.zip') -ErrorAction SilentlyContinue | Should-BeFalse
      }
      It 'returns false when the file does not exist' {
        & $FunctionName -Path ($directory | Join-Path -ChildPath "Missing$PrimaryExtension") -ErrorAction SilentlyContinue | Should-BeFalse
      }
      It 'returns false when Get-Item throws ItemNotFoundException' {
        Mock -CommandName Get-Item -MockWith { throw [ItemNotFoundException]::new('not found') }

        & $FunctionName -Path $path | Should-BeFalse
      }
      It 'matches the extension case-insensitively' {
        $upperPath = $directory | Join-Path -ChildPath "Upper$($PrimaryExtension.ToUpperInvariant())"
        Out-File -LiteralPath $upperPath

        & $FunctionName -Path $upperPath | Should-BeTrue
      }
      It 'matches hidden files with a wildcard' {
        $hiddenPath = $directory | Join-Path -ChildPath "Hidden$PrimaryExtension"
        Out-File -LiteralPath $hiddenPath
        (Get-Item -LiteralPath $hiddenPath).Attributes = [IO.FileAttributes]::Hidden

        & $FunctionName -Path ($directory | Join-Path -ChildPath 'Hidden.*') | Should-BeTrue
      }
      It 'treats wildcard characters literally only with LiteralPath' {
        $literalPath = $directory | Join-Path -ChildPath "[Book]$PrimaryExtension"
        Out-File -LiteralPath $literalPath

        & $FunctionName -LiteralPath $literalPath | Should-BeTrue
        & $FunctionName -Path $literalPath -ErrorAction SilentlyContinue | Should-BeFalse
      }
      It 'returns false when the supported extension is not final' {
        $nestedPath = $directory | Join-Path -ChildPath "File$PrimaryExtension.txt"
        Out-File -LiteralPath $nestedPath

        & $FunctionName -Path $nestedPath | Should-BeFalse
      }
      It 'throws when LiteralPath is not a valid path' {
        { & $FunctionName -LiteralPath 'C:\invalid|name.xlsx' } | Should-Throw
      }
    }
  }
}

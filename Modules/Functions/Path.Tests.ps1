using module .\..\Automation.Desktop.psd1
using namespace System.Management.Automation
using namespace System.Security.AccessControl
using namespace System.Security.Principal

[CmdletBinding()]
param ()
Set-StrictMode -Version Latest

InModuleScope 'Automation.Desktop' {
  BeforeAll {
    Set-Item -LiteralPath 'Function:\wsl.exe' -Value { $args }
  }
  Describe 'Compress-EnvironmentVariable' {
    BeforeAll {
      Mock -CommandName Get-ChildItem -ParameterFilter { $LiteralPath -eq 'Env:' } -MockWith {
        @(
          [PSCustomObject]@{
            Name  = 'HOME'
            Value = 'C:\Users\User'
          }
          [PSCustomObject]@{
            Name  = 'PATH'
            Value = 'C:\Users'
          }
          [PSCustomObject]@{
            Name  = 'EMPTY'
            Value = [string]::Empty
          }
        )
      }
    }
    Context 'Output' {
      It 'replaces environment variable values with percent-wrapped names' {
        $inputString = 'Begin C:\Users\User and then C:\Users end'

        $result = Compress-EnvironmentVariable -InputString $inputString

        $result | Should-BeString 'Begin %HOME% and then %PATH% end'
      }
    }
    Context 'Edge cases' {
      It 'skips empty environment variable values' {
        $inputString = 'Value C:\Users\User and empty text'

        $result = Compress-EnvironmentVariable -InputString $inputString

        $result | Should-NotMatchString '%EMPTY%'
      }
      It 'replaces longer matches before shorter substrings' {
        Mock -CommandName Get-ChildItem -ParameterFilter { $LiteralPath -eq 'Env:' } -MockWith {
          @(
            [PSCustomObject]@{
              Name  = 'LONG'
              Value = 'C:\Foo\Bar'
            }
            [PSCustomObject]@{
              Name  = 'SHORT'
              Value = 'C:\Foo'
            }
          )
        }

        $result = Compress-EnvironmentVariable -InputString 'Path C:\Foo\Bar'

        $result | Should-BeString 'Path %LONG%'
      }
    }
  }
  Describe 'ConvertTo-localPath' {
    BeforeAll {
      $script:oldComputerName = [Environment]::GetEnvironmentVariable('COMPUTERNAME', 'Process')
      [Environment]::SetEnvironmentVariable('COMPUTERNAME', 'Server', 'Process')
      Mock -CommandName Compress-EnvironmentVariable -MockWith { $InputString }
      Mock -CommandName Test-Path -MockWith { $true }
      Mock -CommandName Get-CimInstance -ParameterFilter { $ClassName -eq 'Win32_Share' } -MockWith {
        @(
          [PSCustomObject]@{
            Name = 'share'
            Path = 'C:\share'
          }
        )
      }
      Mock -CommandName Get-Item -ParameterFilter { $Path -eq '\\server\share\*' } -MockWith {
        [PSCustomObject]@{ FullName = '\\server\share\dir\file.txt' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq '\\server\share\dir\file.txt' } -MockWith {
        [PSCustomObject]@{ FullName = '\\server\share\dir\file.txt' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\local\dir\file.txt' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\local\dir\file.txt' }
      }
    }
    AfterAll {
      [Environment]::SetEnvironmentVariable('COMPUTERNAME', $script:oldComputerName, 'Process')
    }
    Context 'ParameterSetName' {
      It 'converts UNC share paths by Path with wildcards' {
        $result = ConvertTo-LocalPath -Path '\\server\share\*'

        $result | Should-BeString 'C:\share\dir\file.txt'
      }
      It 'converts UNC share paths by Path with ValueFromPipeline' {
        '\\server\share\*' | ConvertTo-LocalPath | Should-BeString 'C:\share\dir\file.txt'
      }
      It 'converts UNC share paths by Path with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ Path = '\\server\share\*' } | ConvertTo-LocalPath | Should-BeString 'C:\share\dir\file.txt'
      }
      It 'converts UNC share paths by LiteralPath' {
        $result = ConvertTo-LocalPath -LiteralPath '\\server\share\dir\file.txt'

        $result | Should-BeString 'C:\share\dir\file.txt'
      }
    }
    Context 'Edge cases' {
      It 'returns a non-UNC local path unchanged' {
        $result = ConvertTo-LocalPath -Path 'C:\local\dir\file.txt'

        $result | Should-BeString 'C:\local\dir\file.txt'
      }
    }
  }
  Describe 'ConvertTo-NetworkPath' {
    BeforeAll {
      $script:oldComputerName = [Environment]::GetEnvironmentVariable('COMPUTERNAME', 'Process')
      [Environment]::SetEnvironmentVariable('COMPUTERNAME', 'Server', 'Process')
      Mock -CommandName Test-Path -MockWith { $true }
      Mock -CommandName Get-CimInstance -ParameterFilter { $ClassName -eq 'Win32_Share' } -MockWith {
        @(
          [PSCustomObject]@{
            Name = 'share'
            Path = 'C:\share'
          }
        )
      }
      Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\share\dir\*' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\share\dir\file.txt' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\share\dir\file.txt' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\share\dir\file.txt' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $Path -eq '\\server\share\dir\file.txt' } -MockWith {
        [PSCustomObject]@{ FullName = '\\server\share\dir\file.txt' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\share\dir\file.txt' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\share\dir\file.txt' }
      }
    }
    AfterAll {
      [Environment]::SetEnvironmentVariable('COMPUTERNAME', $script:oldComputerName, 'Process')
    }
    Context 'ParameterSetName' {
      It 'converts local paths to UNC paths by Path with wildcards' {
        $result = ConvertTo-NetworkPath -Path 'C:\share\dir\*'

        $result | Should-BeString '\\server\share\dir\file.txt'
      }
      It 'converts local paths to UNC paths by Path with ValueFromPipeline' {
        'C:\share\dir\*' | ConvertTo-NetworkPath | Should-BeString '\\server\share\dir\file.txt'
      }
      It 'converts local paths to UNC paths by Path with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ Path = 'C:\share\dir\*' } | ConvertTo-NetworkPath | Should-BeString '\\server\share\dir\file.txt'
      }
      It 'converts local paths to UNC paths by LiteralPath' {
        $result = ConvertTo-NetworkPath -LiteralPath 'C:\share\dir\file.txt'

        $result | Should-BeString '\\server\share\dir\file.txt'
      }
    }
    Context 'Edge cases' {
      It 'returns an already UNC path unchanged' {
        $result = ConvertTo-NetworkPath -Path '\\server\share\dir\file.txt'

        $result | Should-BeString '\\server\share\dir\file.txt'
      }
    }
  }
  Describe 'ConvertTo-WSLPath' {
    BeforeAll {
      Mock -CommandName wsl.exe -MockWith { "WSL_PATH:$([string]::Join(' ', $args))" }
      Mock -CommandName Test-Path -MockWith { $true }
      Mock -CommandName Get-Item -ParameterFilter { -not [string]::IsNullOrEmpty($Path) } -MockWith {
        [PSCustomObject]@{ FullName = $Path }
      }
      Mock -CommandName Get-Item -ParameterFilter { -not [string]::IsNullOrEmpty($LiteralPath) } -MockWith {
        [PSCustomObject]@{ FullName = $LiteralPath }
      }
    }
    Context 'ParameterSetName' {
      It 'converts a Path Windows path to WSL path' {
        $result = ConvertTo-WSLPath -Path 'C:\Users\User\file.txt'

        $result | Should-BeString 'WSL_PATH:wslpath -a -u C:/Users/User/file.txt'
      }
      It 'converts a Path Windows path to WSL path with ValueFromPipeline' {
        'C:\Users\User\file.txt' | ConvertTo-WSLPath | Should-BeString 'WSL_PATH:wslpath -a -u C:/Users/User/file.txt'
      }
      It 'converts a Path Windows path to WSL path with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ Path = 'C:\Users\User\file.txt' } | ConvertTo-WSLPath | Should-BeString 'WSL_PATH:wslpath -a -u C:/Users/User/file.txt'
      }
      It 'converts a LiteralPath Windows path to WSL path' {
        $result = ConvertTo-WSLPath -LiteralPath 'C:\Users\User\file.txt'

        $result | Should-BeString 'WSL_PATH:wslpath -a -u C:/Users/User/file.txt'
      }
    }
    Context 'Other parameters' {
      It 'passes additional arguments to wsl.exe' {
        $result = ConvertTo-WSLPath -Path 'C:\Users\User\file.txt' -ArgumentList '--quiet'

        $result | Should-BeString 'WSL_PATH:--quiet wslpath -a -u C:/Users/User/file.txt'
      }
    }
  }
  Describe 'Get-NormalizedPath' {
    BeforeAll {
      Mock -CommandName Test-Path -MockWith { $true }
      Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\dir\*' } -MockWith {
        @(
          [PSCustomObject]@{
            FullName      = 'C:\dir\file1.txt'
            Name          = 'file1.txt'
            PSIsContainer = $false
            Directory     = [PSCustomObject]@{ FullName = 'C:\dir' }
          }
          [PSCustomObject]@{
            FullName      = 'C:\dir\file2.txt'
            Name          = 'file2.txt'
            PSIsContainer = $false
            Directory     = [PSCustomObject]@{ FullName = 'C:\dir' }
          }
        )
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\dir\file.txt' } -MockWith {
        [PSCustomObject]@{
          FullName      = 'C:\dir\file.txt'
          Name          = 'file.txt'
          PSIsContainer = $false
          Directory     = [PSCustomObject]@{ FullName = 'C:\dir' }
        }
      }
    }
    Context 'ParameterSetName' {
      It 'normalizes a wildcard Path using Get-Item' {
        $result = Get-NormalizedPath -Path 'C:\dir\*'

        $result | Should -HaveCount 2
        $result | Should-BeCollection @(
          'C:\dir\file1.txt',
          'C:\dir\file2.txt'
        )
      }
      It 'normalizes a wildcard Path with ValueFromPipeline' {
        'C:\dir\*' | Get-NormalizedPath | Should -HaveCount 2
      }
      It 'normalizes a wildcard Path with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ Path = 'C:\dir\*' } | Get-NormalizedPath | Should -HaveCount 2
      }
      It 'normalizes a LiteralPath directly' {
        $result = Get-NormalizedPath -LiteralPath 'C:\dir\file.txt'

        $result | Should-BeString 'C:\dir\file.txt'
      }
    }
    Context 'Other parameters' {
      It 'supports compatible normalization mode' {
        $result = Get-NormalizedPath -Path 'C:\dir\*' -Compatible

        $result | Should -HaveCount 2
        $result | Should-BeCollection @(
          'C:\dir\file1.txt',
          'C:\dir\file2.txt'
        )
      }
    }
  }
  Describe 'Move-NormalizedPath' {
    BeforeAll {
      $mockSource = 'C:\Mock\file.txt'
      $mockDest = 'C:\Mock\file.normalized.txt'
      Mock -CommandName Get-Item -MockWith {
        [PSCustomObject]@{
          FullName      = $mockSource
          PSIsContainer = $false
        }
      }
      Mock -CommandName Get-ChildItem -MockWith {
        [PSCustomObject]@{
          FullName      = $mockSource
          PSIsContainer = $false
        }
      }
      Mock -CommandName Get-NormalizedPath -MockWith {
        $mockDest
      }
      Mock -CommandName Test-Path -MockWith {
        param (
          [string]
          $Path,
          [string]
          $LiteralPath
        )
        if ($PSBoundParameters.ContainsKey('Path')) {
          return $Path -eq $mockSource
        }
        if ($PSBoundParameters.ContainsKey('LiteralPath')) {
          return $LiteralPath -eq $mockSource
        }
        return $false
      }
      Mock -CommandName Move-Item -MockWith {
        param (
          [string]
          $LiteralPath,
          [string]
          $Destination,
          [switch]
          $PassThru
        )
        if ($PassThru) {
          return [PSCustomObject]@{
            Source      = $LiteralPath
            Destination = $Destination
          }
        }
      }
    }
    Context 'ParameterSetName' {
      It 'moves a item to its normalized destination by Path' {
        Move-NormalizedPath -Path $mockSource

        Should-Invoke -CommandName Move-Item -Times 1 -Exactly
      }
      It 'moves a item to its normalized destination by Path with ValueFromPipeline' {
        $mockSource | Move-NormalizedPath

        Should-Invoke -CommandName Move-Item -Times 1 -Exactly
      }
      It 'moves a item to its normalized destination by Path with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ Path = $mockSource } | Move-NormalizedPath

        Should-Invoke -CommandName Move-Item -Times 1 -Exactly
      }
      It 'moves a item to its normalized destination by LiteralPath' {
        Move-NormalizedPath -LiteralPath $mockSource

        Should-Invoke -CommandName Move-Item -Times 1 -Exactly
      }
    }
    Context 'SupportsShouldProcess' {
      It 'does not move the item when WhatIf is specified' {
        Move-NormalizedPath -Path $mockSource -Force -WhatIf

        Should-Invoke -CommandName Move-Item -Times 0 -Exactly
      }
      It 'suppresses ShouldProcess when Force is supplied with Confirm' {
        Move-NormalizedPath -Path $mockSource -Force -Confirm

        Should-Invoke -CommandName Move-Item -Times 1 -Exactly
      }
    }
    Context 'Other parameters' {
      It 'returns PSObject when PassThru is specified' {
        $result = Move-NormalizedPath -Path $mockSource -PassThru

        $result | Should -BeOfType [PSObject]
        $result.Source | Should-BeString $mockSource
        $result.Destination | Should-BeString $mockDest
      }
    }
    Context 'Edge cases' {
    }
  }
  Describe 'Test-ArchiveExtension' {
    BeforeAll {
      Mock -CommandName Test-Path -MockWith {
        if ($PSBoundParameters.ContainsKey('IsValid')) {
          return $true
        }
        $target = if ($LiteralPath -is [string]) {
          $LiteralPath
        } elseif ($null -ne $LiteralPath -and $LiteralPath.PSObject.Properties.Name -contains 'FullName') {
          $LiteralPath.FullName
        } else {
          [string]$LiteralPath
        }
        if ($PathType -eq 'Leaf') {
          return $target -notlike '*\folder'
        }
        return $true
      }
      Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\docs\*' } -MockWith {
        @(
          [PSCustomObject]@{ FullName = 'C:\docs\archive.zip' }
          [PSCustomObject]@{ FullName = 'C:\docs\notes.txt' }
        )
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\docs\archive.zip' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\docs\archive.zip' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\docs\notes.txt' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\docs\notes.txt' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\docs\folder' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\docs\folder' }
      }
    }
    Context 'ParameterSetName' {
      It 'returns true for archive files by Path with wildcards' {
        Test-ArchiveExtension -Path 'C:\docs\*' | Should -BeTrue
      }
      It 'returns true by Path with ValueFromPipeline' {
        'C:\docs\*' | Test-ArchiveExtension | Should -BeTrue
      }
      It 'returns true by Path with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ Path = 'C:\docs\*' } | Test-ArchiveExtension | Should -BeTrue
      }
      It 'returns true by LiteralPath' {
        Test-ArchiveExtension -LiteralPath 'C:\docs\archive.zip' | Should -BeTrue
      }
      It 'returns true by LiteralPath with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ LiteralPath = 'C:\docs\archive.zip' } | Test-ArchiveExtension | Should -BeTrue
      }
    }
    Context 'Other parameters' {
      It 'returns false when none of the files have archive extensions' {
        Test-ArchiveExtension -LiteralPath 'C:\docs\notes.txt' | Should -BeFalse
      }
      It 'matches archive extensions case-insensitively' {
        Test-ArchiveExtension -LiteralPath 'C:\docs\archive.ZIP' | Should -BeTrue
      }
    }
    Context 'Edge cases' {
      It 'returns false for non-leaf items' {
        Test-ArchiveExtension -LiteralPath 'C:\docs\folder' | Should -BeFalse
      }
      It 'returns false when Get-Item throws ItemNotFoundException' {
        Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\docs\missing.*' } -MockWith {
          throw [ItemNotFoundException]::new('Not found')
        }

        Test-ArchiveExtension -Path 'C:\docs\missing.*' | Should -BeFalse
      }
    }
  }
  Describe 'Test-IsWritableByNonAdmin' {
    BeforeAll {
      Mock -CommandName Test-Path -MockWith { $true }
      Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\Program Files\*' } -MockWith {
        [PSCustomObject]@{
          FullName      = 'C:\Program Files\Safe'
          PSIsContainer = $true
        }
      }
      Mock -CommandName Get-Item -ParameterFilter {
        $LiteralPath -in @(
          'C:\Program Files\Safe'
          'C:\Program Files\Writable'
          'C:\Program Files\Authenticated'
          'C:\Program Files\Denied'
          'C:\Program Files\Inherited'
          'C:\Program Files\NoRules'
          'C:\Program Files\Unreadable'
          'C:\Program Files\tool.exe'
          'C:\Program Files\UntrustedOwner'
          'C:\Program Files\UnresolvedOwner'
          'C:\Program Files\TrustedOwner'
          'C:\Program Files\SddlOwner'
          'C:\Program Files\ExplicitUser'
          'C:\Program Files\CustomGroup'
          'C:\Program Files\ChangePermissions'
          'C:\Program Files\TakeOwnership'
          'C:\Program Files\CreatorOwner'
          'C:\Program Files\BrokenAcl'
        )
      } -MockWith {
        [PSCustomObject]@{
          FullName      = $LiteralPath
          PSIsContainer = $LiteralPath -notlike '*.exe'
        }
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\Program Files\Missing' } -MockWith {
        throw [ItemNotFoundException]::new('Not found')
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\Safe' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-545'), [FileSystemRights]::ReadAndExecute, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\Writable' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-1-0'), [FileSystemRights]::Modify, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\Authenticated' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-11').Translate([NTAccount]), [FileSystemRights]::Write, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\Denied' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-545'), [FileSystemRights]::Modify, [AccessControlType]::Deny)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\Inherited' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new(
              [SecurityIdentifier]::new('S-1-5-32-545'),
              [FileSystemRights]::Modify,
              [InheritanceFlags]::ContainerInherit,
              [PropagationFlags]::InheritOnly,
              [AccessControlType]::Allow
            )
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\NoRules' } -MockWith {
        [PSCustomObject]@{
          Access = @()
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\Unreadable' } -MockWith {
        throw [System.UnauthorizedAccessException]::new('Denied')
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\UntrustedOwner' } -MockWith {
        # A standard user created the directory and owns it, so they can rewrite its ACL.
        [PSCustomObject]@{
          Owner  = 'S-1-5-21-1004336348-1177238915-682003330-1001'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-545'), [FileSystemRights]::ReadAndExecute, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\UnresolvedOwner' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'Unknown\Nobody'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\TrustedOwner' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-18'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-545'), [FileSystemRights]::ReadAndExecute, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\SddlOwner' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'O:S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-545'), [FileSystemRights]::ReadAndExecute, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\ExplicitUser' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-21-1004336348-1177238915-682003330-1001'), [FileSystemRights]::Write, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\CustomGroup' } -MockWith {
        # A custom local group is not a trusted principal even when it holds full control.
        [PSCustomObject]@{
          Owner  = 'S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-21-1004336348-1177238915-682003330-1004'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\BrokenAcl' } -MockWith {
        $brokenAcl = [PSCustomObject]@{ Owner = 'S-1-5-32-544' }
        $brokenAcl | Add-Member -MemberType ScriptProperty -Name Access -Value { throw [System.InvalidOperationException]::new('Broken') }
        return $brokenAcl
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\ChangePermissions' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-545'), [FileSystemRights]::ChangePermissions, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\TakeOwnership' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-545'), [FileSystemRights]::TakeOwnership, [AccessControlType]::Allow)
          )
        }
      }
      Mock -CommandName Get-Acl -ParameterFilter { $LiteralPath -eq 'C:\Program Files\CreatorOwner' } -MockWith {
        [PSCustomObject]@{
          Owner  = 'S-1-5-32-544'
          Access = @(
            [FileSystemAccessRule]::new([SecurityIdentifier]::new('S-1-5-32-544'), [FileSystemRights]::FullControl, [AccessControlType]::Allow)
            [FileSystemAccessRule]::new(
              [SecurityIdentifier]::new('S-1-3-0'),
              [FileSystemRights]::FullControl,
              [InheritanceFlags]::ContainerInherit,
              [PropagationFlags]::InheritOnly,
              [AccessControlType]::Allow
            )
          )
        }
      }
    }
    Context 'ParameterSetName' {
      It 'returns false for a safe directory by Path with wildcards' {
        Test-IsWritableByNonAdmin -Path 'C:\Program Files\*' | Should -BeFalse
      }
      It 'returns false by Path with ValueFromPipeline' {
        'C:\Program Files\*' | Test-IsWritableByNonAdmin | Should -BeFalse
      }
      It 'returns false by Path with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ Path = 'C:\Program Files\*' } | Test-IsWritableByNonAdmin | Should -BeFalse
      }
      It 'returns true by LiteralPath' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\Writable' | Should -BeTrue
      }
      It 'returns true by LiteralPath with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ LiteralPath = 'C:\Program Files\Writable' } | Test-IsWritableByNonAdmin | Should -BeTrue
      }
    }
    Context 'Access rules' {
      It 'returns false when only administrators have write access' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\Safe' | Should -BeFalse
      }
      It 'returns true when Everyone has write access' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\Writable' | Should -BeTrue
      }
      It 'returns true when Authenticated Users has write access' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\Authenticated' | Should -BeTrue
      }
      It 'returns false when write access is denied' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\Denied' | Should -BeFalse
      }
      It 'returns false when rules only apply to child objects' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\Inherited' | Should -BeFalse
      }
      It 'returns true when a specific user account has write access' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\ExplicitUser' | Should -BeTrue
      }
      It 'returns true when a custom group has full control' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\CustomGroup' | Should -BeTrue
      }
      It 'returns true when the access rules cannot be read' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\BrokenAcl' | Should -BeTrue
      }
      It 'returns true when a non-administrator can change permissions' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\ChangePermissions' | Should -BeTrue
      }
      It 'returns true when a non-administrator can take ownership' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\TakeOwnership' | Should -BeTrue
      }
      It 'returns false when only trusted principals and a CREATOR OWNER child rule are present' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\CreatorOwner' | Should -BeFalse
      }
      It 'returns false when trusted principals own and control the directory' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\TrustedOwner' | Should -BeFalse
      }
    }
    Context 'Directory owner' {
      It 'returns true when a non-administrator owns the directory' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\UntrustedOwner' | Should -BeTrue
      }
      It 'returns true when the owner cannot be resolved' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\UnresolvedOwner' | Should -BeTrue
      }
      It 'returns false when a trusted owner is reported in SDDL form' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\SddlOwner' | Should -BeFalse
      }
    }
    Context 'Edge cases' {
      It 'returns true when the ACL has no access rules' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\NoRules' | Should -BeTrue
      }
      It 'returns true when the ACL cannot be read' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\Unreadable' | Should -BeTrue
      }
      It 'returns true when the path cannot be resolved' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\Missing' | Should -BeTrue
      }
      It 'returns true for a file' {
        Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\tool.exe' | Should -BeTrue
      }
    }
  }
  Describe 'Test-PdfExtension' {
    BeforeAll {
      Mock -CommandName Test-Path -MockWith {
        if ($PSBoundParameters.ContainsKey('IsValid')) {
          return $true
        }
        $target = if ($LiteralPath -is [string]) {
          $LiteralPath
        } elseif ($null -ne $LiteralPath -and $LiteralPath.PSObject.Properties.Name -contains 'FullName') {
          $LiteralPath.FullName
        } else {
          [string]$LiteralPath
        }
        if ($PathType -eq 'Leaf') {
          return $target -notlike '*\folder'
        }
        return $true
      }
      Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\docs\*.pdf' } -MockWith {
        @(
          [PSCustomObject]@{ FullName = 'C:\docs\manual.pdf' }
          [PSCustomObject]@{ FullName = 'C:\docs\notes.txt' }
        )
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\docs\manual.pdf' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\docs\manual.pdf' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\docs\notes.txt' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\docs\notes.txt' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\docs\folder' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\docs\folder' }
      }
    }
    Context 'ParameterSetName' {
      It 'returns true for PDF files by Path with wildcards' {
        Test-PdfExtension -Path 'C:\docs\*.pdf' | Should -BeTrue
      }
      It 'returns true by Path with ValueFromPipeline' {
        'C:\docs\*.pdf' | Test-PdfExtension | Should -BeTrue
      }
      It 'returns true by Path with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ Path = 'C:\docs\*.pdf' } | Test-PdfExtension | Should -BeTrue
      }
      It 'returns true by LiteralPath' {
        Test-PdfExtension -LiteralPath 'C:\docs\manual.pdf' | Should -BeTrue
      }
      It 'returns true by LiteralPath with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ LiteralPath = 'C:\docs\manual.pdf' } | Test-PdfExtension | Should -BeTrue
      }
    }
    Context 'Other parameters' {
      It 'returns false when none of the files are PDFs' {
        Test-PdfExtension -LiteralPath 'C:\docs\notes.txt' | Should -BeFalse
      }
      It 'matches PDF extensions case-insensitively' {
        Test-PdfExtension -LiteralPath 'C:\docs\manual.PDF' | Should -BeTrue
      }
    }
    Context 'Edge cases' {
      It 'returns false for non-leaf items' {
        Test-PdfExtension -LiteralPath 'C:\docs\folder' | Should -BeFalse
      }
      It 'returns false when Get-Item throws ItemNotFoundException' {
        Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\docs\missing.pdf' } -MockWith {
          throw [ItemNotFoundException]::new('Not found')
        }

        Test-PdfExtension -Path 'C:\docs\missing.pdf' | Should -BeFalse
      }
    }
  }
  Describe 'Test-PictureExtension' {
    BeforeAll {
      Mock -CommandName Test-Path -MockWith {
        if ($PSBoundParameters.ContainsKey('IsValid')) {
          return $true
        }
        $target = if ($LiteralPath -is [string]) {
          $LiteralPath
        } elseif ($null -ne $LiteralPath -and $LiteralPath.PSObject.Properties.Name -contains 'FullName') {
          $LiteralPath.FullName
        } else {
          [string]$LiteralPath
        }
        if ($PathType -eq 'Leaf') {
          return $target -notlike '*\folder'
        }
        return $true
      }
      Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\Pictures\*' } -MockWith {
        @(
          [PSCustomObject]@{ FullName = 'C:\Pictures\photo.jpg' }
          [PSCustomObject]@{ FullName = 'C:\Pictures\notes.txt' }
        )
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\Pictures\photo.jpg' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\Pictures\photo.jpg' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\Pictures\notes.txt' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\Pictures\notes.txt' }
      }
      Mock -CommandName Get-Item -ParameterFilter { $LiteralPath -eq 'C:\Pictures\folder' } -MockWith {
        [PSCustomObject]@{ FullName = 'C:\Pictures\folder' }
      }
    }
    Context 'ParameterSetName' {
      It 'returns true for picture files by Path with wildcards' {
        Test-PictureExtension -Path 'C:\Pictures\*' | Should -BeTrue
      }
      It 'returns true by Path with ValueFromPipeline' {
        'C:\Pictures\*' | Test-PictureExtension | Should -BeTrue
      }
      It 'returns true by Path with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ Path = 'C:\Pictures\*' } | Test-PictureExtension | Should -BeTrue
      }
      It 'returns true by LiteralPath' {
        Test-PictureExtension -LiteralPath 'C:\Pictures\photo.jpg' | Should -BeTrue
      }
      It 'returns true by LiteralPath with ValueFromPipelineByPropertyName' {
        [PSCustomObject]@{ LiteralPath = 'C:\Pictures\photo.jpg' } | Test-PictureExtension | Should -BeTrue
      }
    }
    Context 'Other parameters' {
      It 'returns false when none of the files are pictures' {
        Test-PictureExtension -LiteralPath 'C:\Pictures\notes.txt' | Should -BeFalse
      }
      It 'matches picture extensions case-insensitively' {
        Test-PictureExtension -LiteralPath 'C:\Pictures\photo.JPG' | Should -BeTrue
      }
    }
    Context 'Edge cases' {
      It 'returns false for non-leaf items' {
        Test-PictureExtension -LiteralPath 'C:\Pictures\folder' | Should -BeFalse
      }
      It 'returns false when Get-Item throws ItemNotFoundException' {
        Mock -CommandName Get-Item -ParameterFilter { $Path -eq 'C:\Pictures\missing.*' } -MockWith {
          throw [ItemNotFoundException]::new('Not found')
        }

        Test-PictureExtension -Path 'C:\Pictures\missing.*' | Should -BeFalse
      }
    }
  }
}

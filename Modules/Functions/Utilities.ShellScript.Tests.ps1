using module .\..\Automation.Desktop.psd1

[CmdletBinding()]
param ()
Set-StrictMode -Version Latest

InModuleScope 'Automation.Desktop' {
  Describe 'Get-GitBashPath' {
    BeforeAll {
      Mock -CommandName Test-Path -MockWith { $true }
    }
    Context 'Output' {
      It 'derives bash.exe from the git.exe location' {
        Mock -CommandName Get-Command -ParameterFilter { $Name -eq 'git.exe' } -MockWith {
          [PSCustomObject]@{ Source = 'C:\Program Files\Git\cmd\git.exe' }
        }

        $result = Get-GitBashPath

        $result | Should-BeString 'C:\Program Files\Git\bin\bash.exe'
      }
    }
    Context 'Edge cases' {
      It 'returns nothing when git.exe is not found' {
        Mock -CommandName Get-Command -ParameterFilter { $Name -eq 'git.exe' } -MockWith { $null }

        $result = Get-GitBashPath

        Should-BeNull $result
      }
      It 'returns nothing when bash.exe does not exist' {
        Mock -CommandName Get-Command -ParameterFilter { $Name -eq 'git.exe' } -MockWith {
          [PSCustomObject]@{ Source = 'C:\Program Files\Git\cmd\git.exe' }
        }
        Mock -CommandName Test-Path -MockWith { $false }

        $result = Get-GitBashPath

        Should-BeNull $result
      }
    }
  }
  Describe 'Get-WSLDistribution' {
    BeforeAll {
      Mock -CommandName Get-Command -ParameterFilter { $Name -eq 'wsl.exe' } -MockWith {
        [PSCustomObject]@{ Source = 'C:\Windows\System32\wsl.exe' }
      }
    }
    Context 'Output' {
      It 'returns the installed distribution names' {
        Mock -CommandName wsl.exe -MockWith {
          "D`0e`0b`0i`0a`0n`0"
          "`0"
          "U`0b`0u`0n`0t`0u`0"
        }

        $result = @(Get-WSLDistribution)

        $result | Should-BeCollection -Count 2
        $result[0] | Should-BeString 'Debian'
        $result[1] | Should-BeString 'Ubuntu'
      }
    }
    Context 'Edge cases' {
      It 'returns nothing when wsl.exe is not found' {
        Mock -CommandName Get-Command -ParameterFilter { $Name -eq 'wsl.exe' } -MockWith { $null }

        $result = @(Get-WSLDistribution)

        $result.Count | Should -Be 0
      }
      It 'returns nothing when wsl.exe fails' {
        Mock -CommandName wsl.exe -MockWith {
          $global:LASTEXITCODE = 1
          [string]::Empty
        }

        $result = @(Get-WSLDistribution)

        $result.Count | Should -Be 0
      }
    }
  }
  Describe 'Get-ShellProfile' {
    Context 'Output' {
      It 'returns Git Bash followed by WSL distributions' {
        Mock -CommandName Get-GitBashPath -MockWith { 'C:\Program Files\Git\bin\bash.exe' }
        Mock -CommandName Get-WSLDistribution -MockWith { 'Debian' }

        $result = @(Get-ShellProfile)

        $result | Should-BeCollection -Count 2
        $result[0].Name | Should-BeString 'Git Bash'
        $result[0].Kind | Should-BeString 'Git'
        $result[0].Executable | Should-BeString 'C:\Program Files\Git\bin\bash.exe'
        $result[1].Name | Should-BeString 'Debian'
        $result[1].Kind | Should-BeString 'WSL'
        $result[1].Distro | Should-BeString 'Debian'
      }
    }
    Context 'Edge cases' {
      It 'returns nothing when no shell is available' {
        Mock -CommandName Get-GitBashPath -MockWith { $null }
        Mock -CommandName Get-WSLDistribution -MockWith { }

        $result = @(Get-ShellProfile)

        $result.Count | Should -Be 0
      }
    }
  }
  Describe 'Invoke-ShellScript' {
    BeforeAll {
      Mock -CommandName Get-ShellProfile -MockWith {
        [PSCustomObject]@{ Name = 'Git Bash'; Kind = 'Git'; Distro = [string]::Empty; Executable = 'bash.exe' }
        [PSCustomObject]@{ Name = 'Debian'; Kind = 'WSL'; Distro = 'Debian'; Executable = 'wsl.exe' }
      }
      Mock -CommandName Get-Item -MockWith {
        [PSCustomObject]@{ FullName = 'C:\scripts\build.sh' }
      }
      Mock -CommandName Test-Path -MockWith { $true }
      Mock -CommandName bash.exe -MockWith { 'bash output' }
      Mock -CommandName wsl.exe -MockWith {
        if ($args -contains 'wslpath') {
          return '/mnt/c/scripts/build.sh'
        }
        return 'wsl output'
      }
    }
    Context 'ParameterSetName' {
      It 'runs the script with the Git Bash profile' {
        Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Git Bash'

        Should-Invoke -CommandName bash.exe -Times 1 -Exactly
      }
      It 'runs the script with a WSL profile' {
        Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Debian'

        Should-Invoke -CommandName wsl.exe -Times 2 -Exactly
      }
      It 'accepts Path from the pipeline' {
        'C:\scripts\build.sh' | Invoke-ShellScript -Profile 'Git Bash'

        Should-Invoke -CommandName bash.exe -Times 1 -Exactly
      }
      It 'accepts Path from the pipeline by property name' {
        [PSCustomObject]@{ Path = 'C:\scripts\build.sh' } | Invoke-ShellScript -Profile 'Git Bash'

        Should-Invoke -CommandName bash.exe -Times 1 -Exactly
      }
    }
    Context 'Output' {
      It 'returns the output of the shell script' {
        $result = Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Git Bash'

        $result | Should-BeString 'bash output'
      }
    }
    Context 'SupportsShouldProcess' {
      It 'does not run the script when WhatIf is specified' {
        Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Git Bash' -WhatIf

        Should-Invoke -CommandName bash.exe -Times 0 -Exactly
      }
      It 'runs the script when Confirm is accepted' {
        Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Git Bash' -Confirm:$false

        Should-Invoke -CommandName bash.exe -Times 1 -Exactly
      }
    }
    Context 'Other parameters' {
      It 'passes the script path with forward slashes to Git Bash' {
        Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Git Bash'

        Should-Invoke -CommandName bash.exe -ParameterFilter { $args -contains 'C:/scripts/build.sh' } -Times 1 -Exactly
      }
      It 'converts the script path to a WSL path' {
        Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Debian'

        Should-Invoke -CommandName wsl.exe -ParameterFilter { $args -contains 'wslpath' } -Times 1 -Exactly
      }
      It 'passes the script path with forward slashes to wslpath' {
        Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Debian'

        Should-Invoke -CommandName wsl.exe -ParameterFilter { $args -contains 'C:/scripts/build.sh' } -Times 1 -Exactly
      }
      It 'runs the script with bash inside the WSL distribution' {
        Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Debian'

        Should-Invoke -CommandName wsl.exe -ParameterFilter { ($args -contains 'bash') -and ($args -contains '/mnt/c/scripts/build.sh') } -Times 1 -Exactly
      }
    }
    Context 'Edge cases' {
      It 'throws when Profile is not specified' {
        { Invoke-ShellScript -Path 'C:\scripts\build.sh' } | Should-Throw
      }
      It 'throws when no runnable shell is available' {
        Mock -CommandName Get-ShellProfile -MockWith { }

        { Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Git Bash' } | Should-Throw
      }
      It 'throws when the profile is not available' {
        { Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Unknown' } | Should-Throw
      }
      It 'throws when the shell script exits with a non-zero code' {
        Mock -CommandName bash.exe -MockWith {
          $global:LASTEXITCODE = 1
          'failed'
        }

        { Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Git Bash' } | Should-Throw
      }
      It 'throws when the WSL path conversion fails' {
        Mock -CommandName wsl.exe -MockWith {
          $global:LASTEXITCODE = 1
          [string]::Empty
        }

        { Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Debian' } | Should-Throw
      }
    }
  }
}
Describe 'Module exports' {
  It 'exports Get-ShellProfile' {
    $module = Get-Module -Name 'Automation.Desktop'

    $module.ExportedFunctions.ContainsKey('Get-ShellProfile') | Should-BeTrue
  }
}

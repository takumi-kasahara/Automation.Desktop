#Requires -Modules Pester
using module .\..\Automation.Desktop.psd1
[CmdletBinding()]
param ()
Set-StrictMode -Version Latest

InModuleScope -ModuleName 'Automation.Desktop' {
  BeforeAll {
    Set-Item -LiteralPath 'Function:\Robocopy.exe' -Value { $args }
  }
  Describe 'Invoke-Robocopy' {
    BeforeAll {
      $script:robocopyArguments = $null
      Mock -CommandName Robocopy.exe -MockWith {
        param (
          [string]
          $Source,
          [string]
          $Destination
        )
        $script:robocopyArguments = @($Source, $Destination) + $args
      }
      Mock -CommandName Test-Path -MockWith { $true }
    }
    Context 'ParameterSetName' {
      It 'handles Source and Destination parameters' {
        Invoke-Robocopy -Source 'C:\Source' -Destination 'C:\Destination'

        Should-Invoke -CommandName Robocopy.exe -Times 1
        $script:robocopyArguments[0] | Should-BeString -Expected 'C:\Source'
        $script:robocopyArguments[1] | Should-BeString -Expected 'C:\Destination'
      }
      It 'handles Source, Destination, and NDL parameters' {
        Invoke-Robocopy -Source 'C:\Source' -Destination 'C:\Destination' -NDL

        $script:robocopyArguments | Should-ContainCollection -Expected '/NDL'
      }
      It 'handles Source, Destination, and NFL parameters' {
        Invoke-Robocopy -Source 'C:\Source' -Destination 'C:\Destination' -NFL

        $script:robocopyArguments | Should-ContainCollection -Expected '/NFL'
      }
      It 'handles Source, Destination, NDL, and NFL parameters' {
        Invoke-Robocopy -Source 'C:\Source' -Destination 'C:\Destination' -NDL -NFL

        $script:robocopyArguments | Should-ContainCollection -Expected '/NDL'
        $script:robocopyArguments | Should-ContainCollection -Expected '/NFL'
      }
      It 'fails when NoClobber is specified and destination exists' {
        Mock -CommandName Test-Path -MockWith { $true }

        { Invoke-Robocopy -Source 'C:\Source' -Destination 'C:\Destination' -NoClobber } | Should-Throw
      }
    }
    Context 'Output' {
      It 'returns PSCustomObject with Source, Destination, and Log properties' {
        $result = Invoke-Robocopy -Source 'C:\Source' -Destination 'C:\Destination'

        $result | Should-HaveType -Expected [PSCustomObject]
        $result.Source | Should-BeString -Expected 'C:\Source'
        $result.Destination | Should-BeString -Expected 'C:\Destination'
        $result.Log | Should-NotBeNull
      }
    }
    Context 'ShouldProcess' {
      It 'respects -WhatIf parameter' {
        Invoke-Robocopy -Source 'C:\Source' -Destination 'C:\Destination' -WhatIf

        Should-Invoke -CommandName Robocopy.exe -Times 1
        $script:robocopyArguments | Should-ContainCollection -Expected '/L'
      }
    }
  }
}

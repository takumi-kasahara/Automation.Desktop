using namespace System.Collections.ObjectModel
using namespace System.IO
using namespace System.Management.Automation

Set-StrictMode -Version Latest

#region Private
class ShellProfile {
  [string]$Name
  [string]$Kind
  [string]$Distro
  [string]$Executable
}
function Get-GitBashPath {
  <#
  .SYNOPSIS
    Gets the path to the Git Bash executable.

  .DESCRIPTION
    Locates `git.exe` on the system and derives the sibling `bash.exe` that ships with Git for Windows.
    The expected layout is `<Git>\cmd\git.exe` and `<Git>\bin\bash.exe`.

  .OUTPUTS
    System.String
      The full path to `bash.exe`, or nothing when Git Bash is not installed.

  .NOTES
    This function is used internally by `Get-ShellProfile`.
  #>
  [CmdletBinding()]
  [OutputType([string])]
  param ()
  $git = Get-Command -Name 'git.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $git) {
    return
  }
  $bash = [WildcardPattern]::Escape($git.Source) |
  Split-Path -Parent |
  Split-Path -Parent |
  Join-Path -ChildPath 'bin' |
  Join-Path -ChildPath 'bash.exe'
  if (-not (Test-Path -LiteralPath $bash -PathType Leaf)) {
    return
  }
  return $bash
}
function Get-WSLDistribution {
  <#
  .SYNOPSIS
    Gets the names of installed WSL distributions.

  .DESCRIPTION
    Enumerates the WSL distributions registered on the system by running `wsl.exe --list --quiet`.
    The output is UTF-16LE encoded, so NUL characters are stripped before returning the names.

  .OUTPUTS
    System.String[]
      The installed WSL distribution names, or nothing when WSL is unavailable.

  .NOTES
    This function is used internally by `Get-ShellProfile`.
  #>
  [CmdletBinding()]
  [OutputType([string[]])]
  param ()
  if (-not (Get-Command -Name 'wsl.exe' -CommandType Application -ErrorAction SilentlyContinue)) {
    return
  }
  $global:LASTEXITCODE = 0
  $output = @(wsl.exe --list --quiet 2>$null)
  if ($global:LASTEXITCODE -ne 0) {
    return
  }
  $output |
  ForEach-Object { ($_ -replace "`0", [string]::Empty).Trim() } |
  Where-Object { $_ }
}
#endregion
#region Public
function Get-ShellProfile {
  <#
  .SYNOPSIS
    Gets the shell profiles available for running shell scripts.

  .DESCRIPTION
    Builds the list of runnable shell profiles. Git Bash is listed first when available, followed by each installed WSL distribution.
    The `Name` property of each profile is the value accepted by the `-Profile` parameter of `Invoke-ShellScript`.

  .EXAMPLE
    ```powershell
    Get-ShellProfile
    ```

    Lists the available shell profiles.

  .NOTES
    This function is used internally by `Invoke-ShellScript` to populate the `-Profile` parameter.
  #>
  [CmdletBinding()]
  [OutputType([ShellProfile])]
  param ()
  $bash = Get-GitBashPath
  if ($bash) {
    [ShellProfile]@{
      Name       = 'Git Bash'
      Kind       = 'Git'
      Distro     = [string]::Empty
      Executable = $bash
    }
  }
  Get-WSLDistribution |
  ForEach-Object {
    [ShellProfile]@{
      Name       = $_
      Kind       = 'WSL'
      Distro     = $_
      Executable = 'wsl.exe'
    }
  }
}
function Invoke-ShellScript {
  <#
  .SYNOPSIS
    Runs a shell script with the specified shell.

  .DESCRIPTION
    Runs a shell script using Git Bash or a WSL distribution.
    The `-Profile` parameter is populated dynamically from the shells available on the system:
    Git Bash is derived from `git.exe`, and each installed WSL distribution is listed by name.
    A terminating error is raised when no runnable shell exists.

  .PARAMETER Path
    Specifies the path of the shell script to run.

  .PARAMETER Profile
    Specifies the shell profile to use. Valid values are the names returned by the available shells,
    such as `Git Bash` or a WSL distribution name.

  .EXAMPLE
    ```powershell
    Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Git Bash'
    ```

    Runs the script with Git Bash.

  .EXAMPLE
    ```powershell
    Invoke-ShellScript -Path 'C:\scripts\build.sh' -Profile 'Ubuntu'
    ```

    Runs the script inside the Ubuntu WSL distribution.

  .NOTES
    A terminating error is raised when the shell script exits with a non-zero code.
  #>
  [CmdletBinding(SupportsShouldProcess)]
  [OutputType([string[]])]
  param (
    [Alias('FullName')]
    [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]
    $Path
  )
  dynamicparam {
    $profiles = @(Get-ShellProfile)
    if ($profiles.Count -eq 0) {
      $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
          [InvalidOperationException]::new('No runnable shell was found. Install Git for Windows or enable WSL.')
          , 'ShellNotFound'
          , [ErrorCategory]::ObjectNotFound
          , $null
        ))
    }
    $attributeCollection = [Collection[Attribute]]::new()
    $parameter = [ParameterAttribute]::new()
    $parameter.Mandatory = $true
    $attributeCollection.Add($parameter)
    $attributeCollection.Add([ValidateSetAttribute]::new([string[]]@($profiles.Name)))
    $dynamic = [RuntimeDefinedParameter]::new('Profile', [string], $attributeCollection)
    $dict = [RuntimeDefinedParameterDictionary]::new()
    $dict.Add('Profile', $dynamic)
    return $dict
  }
  process {
    $item = Get-Item -LiteralPath $Path -Force
    $profiles = @(Get-ShellProfile)
    if ($profiles.Count -eq 0) {
      $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
          [InvalidOperationException]::new('No runnable shell was found. Install Git for Windows or enable WSL.')
          , 'ShellNotFound'
          , [ErrorCategory]::ObjectNotFound
          , $null
        ))
    }
    $profileName = $PSBoundParameters['Profile']
    $selectedProfile = $profiles | Where-Object -Property Name -EQ $profileName | Select-Object -First 1
    if (-not $selectedProfile) {
      $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
          [ArgumentException]::new("The profile '$profileName' is not available. Valid values are: $($profiles.Name -join ', ').")
          , 'ShellProfileNotFound'
          , [ErrorCategory]::InvalidArgument
          , $profileName
        ))
    }
    if (-not $PSCmdlet.ShouldProcess($item.FullName, "Run with $($selectedProfile.Name)")) {
      return
    }
    switch -Exact -CaseSensitive ($selectedProfile.Kind) {
      'Git' {
        $scriptPath = $item.FullName.Replace([Path]::DirectorySeparatorChar, [Path]::AltDirectorySeparatorChar)
        $global:LASTEXITCODE = 0
        $output = & $selectedProfile.Executable $scriptPath
        if ($global:LASTEXITCODE -ne 0) {
          $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
              [InvalidOperationException]::new("The shell script '$($item.FullName)' exited with code $($global:LASTEXITCODE).")
              , 'ShellScriptFailed'
              , [ErrorCategory]::OperationStopped
              , $item.FullName
            ))
        }
        return $output
      }
      'WSL' {
        $global:LASTEXITCODE = 0
        $windowsPath = $item.FullName.Replace([Path]::DirectorySeparatorChar, [Path]::AltDirectorySeparatorChar)
        [string]$wslPath = wsl.exe --distribution $selectedProfile.Distro --exec wslpath -a -u $windowsPath
        if ($global:LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($wslPath)) {
          $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
              [InvalidOperationException]::new("Failed to convert '$($item.FullName)' to a WSL path in '$($selectedProfile.Distro)'.")
              , 'WSLPathConversionFailed'
              , [ErrorCategory]::InvalidOperation
              , $item.FullName
            ))
        }
        $global:LASTEXITCODE = 0
        $output = wsl.exe --distribution $selectedProfile.Distro --exec bash $wslPath
        if ($global:LASTEXITCODE -ne 0) {
          $PSCmdlet.ThrowTerminatingError([ErrorRecord]::new(
              [InvalidOperationException]::new("The shell script '$($item.FullName)' exited with code $($global:LASTEXITCODE).")
              , 'ShellScriptFailed'
              , [ErrorCategory]::OperationStopped
              , $item.FullName
            ))
        }
        return $output
      }
    }
  }
}
#endregion

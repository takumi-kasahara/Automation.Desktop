using namespace Microsoft.VisualBasic
using namespace System.Globalization
using namespace System.IO
using namespace System.Management.Automation
using namespace System.Security.AccessControl
using namespace System.Security.Principal
using namespace System.Text

Set-StrictMode -Version Latest

function Compress-EnvironmentVariable {
  <#
  .SYNOPSIS
    Replaces environment variable values in a string with %NAME% tokens.

  .DESCRIPTION
    Scans the input string for environment variable values and replaces each occurrence with the corresponding variable name wrapped in percent signs (for example, %PATH%).
    Uses all environment variables from the Env: provider, sorting them by the length of their value in descending order to ensure longer values are replaced before shorter substrings.

  .PARAMETER InputString
    The string to compress by replacing environment variable values.

  .EXAMPLE
    ```powershell
    Compress-EnvironmentVariable -InputString 'Path is C:\Users\User; temp is C:\dir'
    ```

    Replaces matching path values with environment-variable references.

  .EXAMPLE
    ```powershell
    Compress-EnvironmentVariable -InputString 'My home is C:\Users\User and path is C:\Users'
    ```

    Replaces matching path values with environment-variable references.

  .NOTES
    Empty environment variable values are ignored.
  #>
  [CmdletBinding()]
  [OutputType([string])]
  param (
    [string]
    $InputString
  )
  $envVars = @(Get-ChildItem -LiteralPath Env: | Sort-Object { $_.Value.Length } -Descending)
  foreach ($var in $envVars) {
    if (-not [string]::IsNullOrEmpty($var.Value)) {
      $InputString = $InputString -replace [regex]::Escape($var.Value), "%$($var.Name)%"
    }
  }
  return $InputString
}
function ConvertTo-LocalPath {
  <#
  .SYNOPSIS
    Converts a network share path to its local filesystem path.

  .DESCRIPTION
    Accepts a UNC path that begins with a share name and converts it to the corresponding local path on the current computer.
    When a matching Win32 share is found, the share prefix is replaced with the share's local path.
    Non-UNC paths are returned unchanged after optional environment-variable compression.

  .PARAMETER Path
    Specifies wildcard-compatible UNC or local paths to convert.

  .PARAMETER LiteralPath
    Specifies literal UNC or local paths to convert.

  .EXAMPLE
    ```powershell
    ConvertTo-LocalPath -Path '\\MYPC\Share\Folder\File.txt'
    ```

    Converts a UNC path to its local path when the share is available locally.

  .EXAMPLE
    ```powershell
    ConvertTo-LocalPath -LiteralPath '\\MYPC\Share\Folder\File.txt'
    ```

    Converts the specified literal UNC path to its local path when the share is available locally.

  .NOTES
    This function uses Win32 share information from Get-CimInstance.
    It also delegates environment-variable compression to Compress-EnvironmentVariable.
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([string])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -IsValid })]
    [string[]]
    $LiteralPath
  )
  begin {
    try {
      $shares = @(Get-CimInstance -ClassName Win32_Share | Sort-Object { $_.Path.Length } -Descending)
    } catch {
      $shares = @()
    }
  }
  process {
    $items = @(
      switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
        'PathSet' {
          Get-Item -Path $Path -Force
        }
        'LiteralPathSet' {
          Get-Item -LiteralPath $LiteralPath -Force
        }
      }
    )
    $items |
    ForEach-Object {
      if ($_.FullName.StartsWith('\\')) {
        foreach ($share in $shares) {
          $shareName = "\\$env:COMPUTERNAME\$($share.Name)"
          if ($_.FullName -like "$shareName\*") {
            $regex = [regex]::Escape("$shareName")
            $substitute = $share.Path.TrimEnd('\')
            $replaced = $_.FullName -replace $regex, $substitute
            return Compress-EnvironmentVariable -InputString $replaced
          }
        }
      }
      return Compress-EnvironmentVariable -InputString $_.FullName
    }
  }
}
function ConvertTo-NetworkPath {
  <#
  .SYNOPSIS
    Converts a local filesystem path to a network share path.

  .DESCRIPTION
    Accepts a local path that begins with a shared folder path and converts it to the corresponding UNC path on the current computer.
    If the local path does not match a defined Win32 share, the local path is returned.

  .PARAMETER Path
    Specifies wildcard-compatible local or UNC paths to convert.

  .PARAMETER LiteralPath
    Specifies literal local or UNC paths to convert.

  .EXAMPLE
    ```powershell
    ConvertTo-NetworkPath -Path 'C:\Shared\Folder\File.txt'
    ```

    Converts a local path to its corresponding UNC path.

  .EXAMPLE
    ```powershell
    ConvertTo-NetworkPath -LiteralPath 'C:\Shared\Folder\File.txt'
    ```

    Converts the specified local path to its corresponding UNC path.

  .NOTES
    This function uses Win32 share information from `Get-CimInstance`.
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([string])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -IsValid })]
    [string[]]
    $LiteralPath
  )
  begin {
    try {
      $shares = @(Get-CimInstance -ClassName Win32_Share | Sort-Object { $_.Path.Length } -Descending)
    } catch {
      $shares = @()
    }
  }
  process {
    $items = @(
      switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
        'PathSet' {
          Get-Item -Path $Path -Force
        }
        'LiteralPathSet' {
          Get-Item -LiteralPath $LiteralPath -Force
        }
      }
    )
    $items |
    ForEach-Object {
      if (-not $_.FullName.StartsWith('\\')) {
        foreach ($share in $shares) {
          if ($_.FullName -like "$($share.Path.TrimEnd('\'))\*") {
            $shareName = "\\$env:COMPUTERNAME\$($share.Name)"
            $regex = [regex]::Escape($share.Path.TrimEnd('\'))
            $substitute = $shareName
            $replaced = $_.FullName -replace $regex, $substitute
            return $replaced
          }
        }
      }
      return $_.FullName
    }
  }
}
function ConvertTo-WSLPath {
  <#
  .SYNOPSIS
    Converts a Windows path to a WSL path.

  .DESCRIPTION
    Converts a Windows filesystem path into the corresponding WSL (Windows Subsystem for Linux) path by invoking `wsl.exe wslpath -a -u`.
    Accepts wildcard and literal paths and returns the converted path string(s).

  .PARAMETER Path
    Specifies wildcard-compatible Windows paths to convert.

  .PARAMETER LiteralPath
    Specifies literal Windows paths to convert.

  .PARAMETER ArgumentList
    Specifies additional arguments passed to `wsl.exe` before `wslpath`.

  .EXAMPLE
    ```powershell
    ConvertTo-WSLPath -Path 'C:\Users\User\file.txt'
    ```

    Converts the Windows path to its WSL representation.

  .EXAMPLE
    ```powershell
    ConvertTo-WSLPath -LiteralPath 'C:\Users\User\file.txt' -ArgumentList '--quiet'
    ```

    Converts the specified Windows path to its WSL representation without displaying output.

  .NOTES
    This function uses `Get-Item` to resolve the input path and delegates path
    conversion to WSL via `wsl.exe`.

  .OUTPUTS
    System.String
      The converted WSL path.
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [ValidateScript({ Test-Path -Path $_ })]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ })]
    [string[]]
    $LiteralPath,
    [string[]]
    $ArgumentList = @()
  )
  process {
    $items = @(
      switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
        'PathSet' {
          Get-Item -Path $Path -Force
        }
        'LiteralPathSet' {
          Get-Item -LiteralPath $LiteralPath -Force
        }
      }
    )
    $items |
    ForEach-Object {
      wsl.exe @ArgumentList wslpath -a -u $_.FullName.Replace([Path]::DirectorySeparatorChar, [Path]::AltDirectorySeparatorChar)
    }
  }
}
function Get-NormalizedPath {
  <#
  .SYNOPSIS
    Normalizes Windows file and directory paths.

  .DESCRIPTION
    Normalizes each input path by resolving the target item and normalizing the final path component.
    Preserves parent directories and converts invalid file name characters as needed.
    Use `-Compatible` for compatibility normalization forms and `-Decompose` to decompose Unicode characters before re-composition.

  .PARAMETER Path
    Specifies wildcard-compatible paths to normalize.

  .PARAMETER LiteralPath
    Specifies literal paths to normalize.

  .PARAMETER Decompose
    Decomposes Unicode characters before normalization.

  .PARAMETER Compatible
    Uses compatibility normalization forms for path component normalization.

  .EXAMPLE
    ```powershell
    Get-NormalizedPath -Path 'C:\Users\Public\Document.txt'
    ```

    Returns the normalized form of the specified path.

  .EXAMPLE
    ```powershell
    Get-NormalizedPath -LiteralPath 'C:\Users\Public\Document.txt' -Compatible
    ```

    Returns the normalized form of the specified path using compatibility normalization forms.

  .NOTES
    This function uses `Get-Item` to resolve paths and only changes the final path component when normalization is required.
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([string])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [ValidateScript({ Test-Path -Path $_ })]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ })]
    [string[]]
    $LiteralPath,
    [switch]
    $Decompose,
    [switch]
    $Compatible
  )
  begin {
    $PreCompose = $Compatible ?
    ($Decompose ? [NormalizationForm]::FormKD : [NormalizationForm]::FormKC) :
    ($Decompose ? [NormalizationForm]::FormD :  [NormalizationForm]::FormC)
    $Compose = $Compatible ? [NormalizationForm]::FormKC : [NormalizationForm]::FormC
    $LCID = [CultureInfo]::GetCultureInfo('ja-JP').LCID
  }
  process {
    $items = @(
      switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
        'PathSet' {
          Get-Item -Path $Path -Force
        }
        'LiteralPathSet' {
          Get-Item -LiteralPath $LiteralPath -Force
        }
      }
    )
    $items |
    ForEach-Object {
      $parent = $_.PSIsContainer ? $_.Parent : $_.Directory
      if ($null -eq $parent) {
        return $_.FullName
      }
      $escaped = -join (
        ($_.Name -replace '\s+', ' ').
        Trim().
        Normalize($PreCompose).
        ToCharArray() |
        Where-Object {
          [CharUnicodeInfo]::GetUnicodeCategory($_) -notin @(
            [UnicodeCategory]::NonSpacingMark
            [UnicodeCategory]::SpacingCombiningMark
            [UnicodeCategory]::Format
            [UnicodeCategory]::Control
          )
        } |
        ForEach-Object {
          switch -CaseSensitive ($_) {
            '\' {
              '＼'
            } # REVERSE SOLIDUS -> FULLWIDTH REVERSE SOLIDUS
            { $_ -eq [char]0x301C } {
              [char]0xFF5E
            } # WAVE DASH -> FULLWIDTH TILDE
            default {
              $_
            }
          }
        } |
        ForEach-Object {
          switch -CaseSensitive ($_) {
            { $_ -in [Path]::GetInvalidFileNameChars() } {
              [Strings]::StrConv($_, [VbStrConv]::Wide, $LCID)
            }
            default {
              $_
            }
          }
        }
      )
      $normalized = $Decompose ? $escaped.Normalize($Compose) : $escaped
      return $parent.FullName | Join-Path -ChildPath $normalized
    } |
    ForEach-Object {
      if (-not (Test-Path -LiteralPath $_ -IsValid)) {
        throw [ArgumentException]::new("$_ is not valid.")
      }
      return $_
    }
  }
}
function Move-NormalizedPath {
  <#
  .SYNOPSIS
    Moves items using normalized paths.

  .DESCRIPTION
    Resolves each specified path, normalizes the final path component, and moves the item to the normalized destination when the path changes.
    Supports wildcard and literal paths.

  .PARAMETER Path
    Specifies wildcard-compatible paths to move and normalize.

  .PARAMETER LiteralPath
    Specifies literal paths to move and normalize.

  .PARAMETER Recurse
    Includes child items when resolving the source path.

  .PARAMETER Force
    Bypasses confirmation and moves items even if they already exist.

  .PARAMETER PassThru
    Returns moved items when the operation succeeds.

  .EXAMPLE
    ```powershell
    Move-NormalizedPath -Path 'C:\dir\*' -WhatIf
    ```

    Shows how matching paths would be renamed to their normalized forms.

  .EXAMPLE
    ```powershell
    Move-NormalizedPath -LiteralPath 'C:\dir\file.txt' -Force
    ```

    Moves file.txt to its normalized path, bypassing confirmation if the file already exists.
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet', SupportsShouldProcess)]
  [OutputType([PSObject], [void])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [ValidateScript({ Test-Path -Path $_ })]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ })]
    [string[]]
    $LiteralPath,
    [switch]
    $Recurse,
    [switch]
    $Force,
    [switch]
    $PassThru
  )
  begin {
    Write-Progress -Activity 'Move normalized paths.'
  }
  process {
    $items = @(
      switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
        'PathSet' {
          Get-Item -Path $Path -Force
        }
        'LiteralPathSet' {
          Get-Item -LiteralPath $LiteralPath -Force
        }
      }
    )
    $items |
    ForEach-Object { Get-ChildItem -LiteralPath $_ -Recurse:$Recurse -Force } |
    ForEach-Object {
      return [PSCustomObject]@{
        Source      = $_.FullName
        Destination = Get-NormalizedPath -LiteralPath $_.FullName -Compatible
        ItemType    = $_.PSIsContainer ? 'Directory' : 'File'
      }
    } |
    Where-Object { -not $_.Source.Equals($_.Destination) } |
    ForEach-Object {
      $target = "Source: $($_.Source), Destination: $($_.Destination)"
      $action = "Move $($_.ItemType)"
      if (-not (($Force -and -not $WhatIfPreference) -or $PSCmdlet.ShouldProcess($target, $action))) {
        return
      }
      if (Test-Path -LiteralPath $_.Destination) {
        Write-Warning -Message "$($_.Destination) already exists."
        if (Test-Path -LiteralPath $_.Source -PathType Container) {
          Get-ChildItem -LiteralPath $_.Source -Force |
          Move-Item -Destination $_.Destination -PassThru:$PassThru -WhatIf:$WhatIfPreference -Confirm:$false
        }
      } else {
        Move-Item -LiteralPath $_.Source -Destination $_.Destination -PassThru:$PassThru -WhatIf:$WhatIfPreference -Confirm:$false
      }
    }
  }
  clean {
    Write-Progress -Completed
  }
}
function Test-ArchiveExtension {
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([bool])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -IsValid })]
    [string[]]
    $LiteralPath
  )
  process {
    try {
      $items = @(
        switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
          'PathSet' {
            Get-Item -Path $Path -Force
          }
          'LiteralPathSet' {
            Get-Item -LiteralPath $LiteralPath -Force
          }
        }
      )
    } catch [ItemNotFoundException] {
      return $false
    }
    return @(
      $items |
      Where-Object {
        if (-not (Test-Path -LiteralPath $_ -PathType Leaf)) {
          return $false
        }
        return ([WildcardPattern]::Escape($_.FullName) | Split-Path -Extension) -imatch '^\.(7z|ace|arj|bz2|cab|gz|gzip|jar|r00|r01|r02|r03|r04|r05|r06|r07|r08|r09|r10|r11|r12|r13|r14|r15|r16|r17|r18|r19|r20|r21|r22|r23|r24|r25|r26|r27|r28|r29|rar|tar|tgz|z|zip)$'
      }
    ).Count -gt 0
  }
}
function Test-IsWritableByNonAdmin {
  <#
  .SYNOPSIS
    Tests whether a directory can be written by non-administrator principals.

  .DESCRIPTION
    Inspects the owner and discretionary access control list of each specified path and returns `$true` when a principal other than SYSTEM, BUILTIN\Administrators, or TrustedInstaller can control the item.
    A path is treated as writable when it is owned by an untrusted principal, because the owner can always rewrite the access control list, or when an allow rule grants write, change-permission, or take-ownership rights to any principal that is not one of those trusted identities, including a specific user account or a custom local or domain group.
    An identity that cannot be resolved to a security identifier is treated as untrusted.
    Use this test before adding an item to a machine-wide search path so that a user-writable folder cannot be used to hijack executable or library loading.
    Allow rules that apply only to child objects are ignored, so a CREATOR OWNER rule that only applies to new children does not make the item writable.
    A path that cannot be resolved, that is not a directory, or whose access control list cannot be read is treated as writable.

  .PARAMETER Path
    Specifies wildcard-compatible directory paths to test.

  .PARAMETER LiteralPath
    Specifies literal directory paths to test.

  .EXAMPLE
    ```powershell
    Test-IsWritableByNonAdmin -LiteralPath 'C:\Program Files\7-Zip'
    ```

    Returns `$false` when only administrators can write to the directory.

  .EXAMPLE
    ```powershell
    Test-IsWritableByNonAdmin -LiteralPath 'C:\Users\User\AppData\Local\Tools'
    ```

    Returns `$true` because BUILTIN\Users can write to the directory.
  .LINK
    https://learn.microsoft.com/en-us/windows/win32/secauthz/well-known-sids
  #>
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([bool])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -IsValid })]
    [string[]]
    $LiteralPath
  )
  begin {
    # Rights that let a principal modify the directory contents or take control of the directory itself.
    $controllingRights = [FileSystemRights]::Write -bor
    [FileSystemRights]::DeleteSubdirectoriesAndFiles -bor
    [FileSystemRights]::ChangePermissions -bor
    [FileSystemRights]::TakeOwnership
    # Only principals that always hold administrator-equivalent rights are trusted.
    # Every other identity, including a specific user or a custom group, is treated as able to control the directory.
    $trustedPrincipals = @(
      'S-1-5-18' # NT AUTHORITY\SYSTEM
      'S-1-5-32-544' # BUILTIN\Administrators
      'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464' # NT SERVICE\TrustedInstaller
    )
    $resolvePrincipal = {
      param ($IdentityReference)
      if ($null -eq $IdentityReference) {
        return $null
      }
      $name = [string] $IdentityReference
      # Get-Acl reports an SDDL-form owner, such as "O:S-1-5-32-544", when the account cannot be resolved by name.
      $name = $name -replace '^[OG]:', ''
      if ($name -match '^S-1-') {
        return $name
      }
      try {
        return ([NTAccount]::new($name)).Translate([SecurityIdentifier]).Value
      } catch {
        return $null
      }
    }
  }
  process {
    $targets = switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
      'PathSet' {
        $Path
      }
      'LiteralPathSet' {
        $LiteralPath
      }
    }
    $targets |
    ForEach-Object {
      $targetPath = $_
      try {
        $items = @(
          switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
            'PathSet' {
              Get-Item -Path $targetPath -Force -ErrorAction Stop
            }
            'LiteralPathSet' {
              Get-Item -LiteralPath $targetPath -Force -ErrorAction Stop
            }
          }
        )
      } catch {
        return $true
      }
      $items |
      ForEach-Object {
        if (-not $_.PSIsContainer) {
          return $true
        }
        try {
          $acl = Get-Acl -LiteralPath $_.FullName -ErrorAction Stop
        } catch {
          return $true
        }
        try {
          $access = @($acl.Access)
          $hasOwner = [bool] $acl.PSObject.Properties['Owner']
          $owner = if ($hasOwner) { $acl.Owner } else { $null }
        } catch {
          return $true
        }
        if ($access.Count -eq 0) {
          # A null DACL grants full control to everyone but exposes no access rules.
          return $true
        }
        if ($hasOwner) {
          $ownerSid = & $resolvePrincipal $owner
          if ($null -eq $ownerSid -or $ownerSid -notin $trustedPrincipals) {
            # The owner can always rewrite the discretionary access control list.
            return $true
          }
        }
        foreach ($rule in $access) {
          if ($rule -isnot [FileSystemAccessRule]) {
            # A rule that cannot be read cannot be established as trusted.
            return $true
          }
          if ($rule.AccessControlType -ne [AccessControlType]::Allow) {
            continue
          }
          if (($rule.FileSystemRights -band $controllingRights) -eq 0) {
            continue
          }
          if (($rule.PropagationFlags -band [PropagationFlags]::InheritOnly) -ne 0) {
            # The rule applies only to new child objects, such as a CREATOR OWNER rule.
            continue
          }
          $sid = & $resolvePrincipal $rule.IdentityReference
          if ($null -eq $sid -or $sid -notin $trustedPrincipals) {
            return $true
          }
        }
        return $false
      }
    }
  }
}
function Test-PdfExtension {
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([bool])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -IsValid })]
    [string[]]
    $LiteralPath
  )
  process {
    try {
      $items = @(
        switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
          'PathSet' {
            Get-Item -Path $Path -Force
          }
          'LiteralPathSet' {
            Get-Item -LiteralPath $LiteralPath -Force
          }
        }
      )
    } catch [ItemNotFoundException] {
      return $false
    }
    return @(
      $items |
      Where-Object {
        if (-not (Test-Path -LiteralPath $_ -PathType Leaf)) {
          return $false
        }
        return ([WildcardPattern]::Escape($_.FullName) | Split-Path -Extension) -imatch '^\.pdf$'
      }
    ).Count -gt 0
  }
}
function Test-PictureExtension {
  [CmdletBinding(DefaultParameterSetName = 'PathSet')]
  [OutputType([bool])]
  param (
    [Parameter(Mandatory, ParameterSetName = 'PathSet', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [SupportsWildcards()]
    [string[]]
    $Path,
    [Alias('PSPath', 'LP')]
    [Parameter(Mandatory, ParameterSetName = 'LiteralPathSet', ValueFromPipelineByPropertyName)]
    [ValidateScript({ Test-Path -LiteralPath $_ -IsValid })]
    [string[]]
    $LiteralPath
  )
  process {
    try {
      $items = @(
        switch -Exact -CaseSensitive ($PSCmdlet.ParameterSetName) {
          'PathSet' {
            Get-Item -Path $Path -Force
          }
          'LiteralPathSet' {
            Get-Item -LiteralPath $LiteralPath -Force
          }
        }
      )
    } catch [ItemNotFoundException] {
      return $false
    }
    return @(
      $items |
      Where-Object {
        if (-not (Test-Path -LiteralPath $_ -PathType Leaf)) {
          return $false
        }
        return ([WildcardPattern]::Escape($_.FullName) | Split-Path -Extension) -imatch '^\.(ani|bmp|gif|ico|jpe|jpeg|jpg|pcx|png|psd|tga|tif|tiff|webp|wmf)$'
      }
    ).Count -gt 0
  }
}

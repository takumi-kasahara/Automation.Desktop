@{
  RootModule        = 'Automation.Desktop.psm1'
  ModuleVersion     = '1.0.0'
  Author            = 'Kasahara Takumi'
  Description       = 'A collection of PowerShell modules and helper scripts for Windows file system, path, shell, and utility automation.'
  FunctionsToExport = @(
    #region Compare.psm1
    'Compare-Csv'
    #endregion
    #region Item.psm1
    'Get-DuplicateFile'
    'Get-EmptyDirectory'
    'Measure-Directory'
    'Set-ItemAttribute'
    'Remove-ItemAttribute'
    'Set-ItemDate'
    'Sync-DirectoryDate'
    'Sync-ItemDate'
    'Export-ItemDate'
    'Import-ItemDate'
    #endregion
    #region OpenXml.ps1
    'Get-OpenXmlPackageProperty'
    'Set-OpenXmlPackageProperty'
    'Test-SpreadsheetExtension'
    'Test-PresentationExtension'
    'Test-WordprocessingExtension'
    #endregion
    #region OpenXml.Presentation.ps1
    'Get-PresentationSpeakerNote'
    #endregion
    #region Path.psm1
    'Compress-EnvironmentVariable'
    'ConvertTo-LocalPath'
    'ConvertTo-NetworkPath'
    'ConvertTo-WSLPath'
    'Get-NormalizedPath'
    'Move-NormalizedPath'
    'Test-ArchiveExtension'
    'Test-IsWritableByNonAdmin'
    'Test-PdfExtension'
    'Test-PictureExtension'
    #endregion
    #region Shell.psm1
    'Get-ItemDetail'
    'Find-Application'
    'Get-Application'
    'Get-SpecialFolder'
    'Get-Startup'
    'Get-UriScheme'
    'Move-ItemToRecycleBin'
    'New-Shortcut'
    'New-UrlShortcut'
    'Get-Shortcut'
    'Test-Shortcut'
    'New-NetworkDrive'
    'New-NetworkShortcut'
    #endregion
    #region Utilities.*.psm1
    'Get-ArchivedItem'
    'Sync-ArchivedItemDate'
    'Get-ExifDate'
    'Set-ExifDate'
    'Remove-ExifDate'
    'Export-PdfDump'
    'Import-PdfDump'
    'Join-Pdf'
    'Split-Pdf'
    'ConvertTo-Qdf'
    'ConvertFrom-Qdf'
    'Unblock-Pdf'
    'Get-PdfPage'
    'Invoke-Robocopy'
    'Get-OllamaModel'
    'Remove-OllamaModel'
    'Update-OllamaModel'
    'Invoke-OllamaModel'
    'Stop-OllamaModel'
    'Get-ShellProfile'
    'Invoke-ShellScript'
    #endregion
    #region Utilities.Voicevox.ps1
    'ConvertTo-VoicevoxAudio'
    'Get-VoicevoxSpeaker'
    #endregion
  )
  CmdletsToExport   = @()
  VariablesToExport = @()
  AliasesToExport   = @()
}

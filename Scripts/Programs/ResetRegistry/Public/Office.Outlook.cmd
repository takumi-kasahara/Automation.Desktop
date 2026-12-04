@echo off
setlocal enableextensions disabledelayedexpansion

set "OUTLOOK=HKEY_CURRENT_USER\Software\Microsoft\Office\16.0\Outlook"
reg export "%OUTLOOK%" "%TEMP%\Outlook.reg" /y
if errorlevel 1 (
  echo ERROR: Failed to export "%OUTLOOK%".
  exit /B %errorlevel%
)
reg delete "%OUTLOOK%\Office Finder" /f

exit /B %errorlevel%

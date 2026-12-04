@echo off
setlocal enableextensions disabledelayedexpansion

set "ROOT=HKCU\Software\Microsoft\Office\16.0\OneNote"
reg export "%ROOT%" "%TEMP%\OneNote.reg" /y
if errorlevel 1 (
  echo ERROR: Failed to export "%ROOT%".
  exit /B %errorlevel%
)
reg delete "%ROOT%\General" /v "NavigationBarSize" /f
reg delete "%ROOT%\General" /v "PageTabSize" /f
reg delete "%ROOT%\Options" /v "FontMru" /f

exit /B %errorlevel%

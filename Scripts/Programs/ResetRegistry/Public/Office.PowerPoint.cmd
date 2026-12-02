@echo off
setlocal enableextensions disabledelayedexpansion

set "ROOT=HKCU\Software\Microsoft\Office\16.0\PowerPoint"
reg export "%ROOT%" "%TEMP%\PowerPoint.reg" /y
if errorlevel 1 (
  echo ERROR: Failed to export "%ROOT%".
  exit /B %errorlevel%
)
reg delete "%ROOT%\DocumentTemplateCache" /f

exit /B %errorlevel%

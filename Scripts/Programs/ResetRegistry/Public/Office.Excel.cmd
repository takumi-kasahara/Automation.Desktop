@echo off
setlocal enableextensions disabledelayedexpansion

set "ROOT=HKCU\Software\Microsoft\Office\16.0\Excel"
reg export "%ROOT%" "%TEMP%\Excel.reg" /y
if errorlevel 1 (
  echo ERROR: Failed to export "%ROOT%".
  exit /B %errorlevel%
)
reg delete "%ROOT%\DocumentTemplateCache" /f
reg delete "%ROOT%\Options" /v "MRUFuncs" /f
reg delete "%ROOT%\Options" /v "Pos" /f

exit /B %errorlevel%

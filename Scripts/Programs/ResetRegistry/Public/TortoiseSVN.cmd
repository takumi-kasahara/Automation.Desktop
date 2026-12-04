@echo off
setlocal enableextensions disabledelayedexpansion

set "ROOT=HKCU\Software\TortoiseSVN\TortoiseProc\ResizableState"
reg export "%ROOT%" "%TEMP%\TortoiseSVN.reg" /y
if errorlevel 1 (
  echo ERROR: Failed to export "%ROOT%".
  exit /B %errorlevel%
)
reg delete "%ROOT%" /f

exit /B %errorlevel%

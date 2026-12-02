@echo off
setlocal enableextensions disabledelayedexpansion

set "ROOT=HKCU\Software\TortoiseGit\TortoiseProc\ResizableState"
reg export "%ROOT%" "%TEMP%\TortoiseGit.reg" /y
if errorlevel 1 (
  echo ERROR: Failed to export "%ROOT%".
  exit /B %errorlevel%
)
reg delete "%ROOT%" /f

exit /B %errorlevel%

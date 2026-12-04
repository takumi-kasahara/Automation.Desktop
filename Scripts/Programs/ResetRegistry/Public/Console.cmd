@echo off
setlocal enableextensions disabledelayedexpansion

set "ROOT=HKCU\Console"
reg export "%ROOT%" "%TEMP%\Console.reg" /y
if errorlevel 1 (
  echo ERROR: Failed to export "%ROOT%".
  exit /B %errorlevel%
)
reg delete "%ROOT%" /f

exit /B %errorlevel%

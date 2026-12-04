@echo off
setlocal enableextensions disabledelayedexpansion

:process
set "HKCU=HKCU\Software\Microsoft\Command Processor"
call :export "%HKCU%" "%TEMP%\Command Processor (HKCU).reg"

set "HKLM=HKLM\SOFTWARE\Microsoft\Command Processor"
call :export "%HKLM%" "%TEMP%\Command Processor (HKLM).reg"

:end
exit /B %errorlevel%

:export
  reg export "%~1" "%~2" /y
  if errorlevel 1 (
    echo ERROR: Failed to export "%~1".
    exit /B %errorlevel%
  )
  reg delete "%~1" /v "AutoRun" /f
  exit /B %errorlevel%
:: end export

@echo off
setlocal enableextensions disabledelayedexpansion

set "ROOT=HKCU\Software\7-Zip\FM"
reg export "%ROOT%" "%TEMP%\7zFM.reg" /y
if errorlevel 1 (
  echo ERROR: Failed to export "%ROOT%".
  exit /B %errorlevel%
)
reg delete "%ROOT%" /v "FolderHistory" /f
reg delete "%ROOT%" /v "FlatViewArc0" /f
reg delete "%ROOT%" /v "FlatViewArc1" /f
reg delete "%ROOT%" /v "PanelPath0" /f
reg delete "%ROOT%" /v "PanelPath1" /f

exit /B %errorlevel%

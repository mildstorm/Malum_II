@echo off
set P=%~1
if "%P%"=="" set P=COM17
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0hangul.ps1" -Port %P%
pause

@echo off
rem Contractor for VODKA: puts the mod beside vodka.exe. Double-click, or drag the folder
rem vodka.exe is in onto this file if VODKA is somewhere unusual.
title Zazatsar Hitman Mod Beta - Install
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\contractor-setup.ps1" -Action Install -Vodka "%~1"
echo.
pause

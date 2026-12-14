@echo off
rem Contractor for VODKA: turns VISE's overlay off again. Close the game first.
title Zazatsar Hitman Mod Beta - Tracker overlay off
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\contractor-setup.ps1" -Action OverlayOff
echo.
pause

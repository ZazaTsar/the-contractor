@echo off
rem Contractor for VODKA: takes out what Install.cmd put beside vodka.exe. Your progress and the
rem Buckme ledger are kept; "Uninstall.cmd purge" from a command prompt removes them as well.
title Zazatsar Hitman Mod Beta - Uninstall
if /I "%~1"=="purge" (
    "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\contractor-setup.ps1" -Action Uninstall -Purge
) else (
    "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\contractor-setup.ps1" -Action Uninstall -Vodka "%~1"
)
echo.
pause

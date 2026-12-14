@echo off
rem Contractor for VODKA: brings your closed files, earnings and the Buckme ledger over from a
rem LarpCity install of the mod (its usual folder is found; or drag LarpCity's "bin" folder here).
rem Run Install.cmd first. What VODKA had is kept beside the new files (.before-import-...).
title Zazatsar Hitman Mod Beta - Import progress from LarpCity
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\contractor-setup.ps1" -Action Import -From "%~1"
echo.
pause

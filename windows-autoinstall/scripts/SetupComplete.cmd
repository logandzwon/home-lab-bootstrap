@echo off

powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%SystemRoot%\Setup\Scripts\Configure-Windows.ps1"

exit /b %ERRORLEVEL%

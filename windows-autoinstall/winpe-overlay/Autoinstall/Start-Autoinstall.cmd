@echo off

echo === WINDOWS AUTOINSTALL ===
echo Initializing Windows PE...

wpeinit

echo Starting PowerShell orchestration...

powershell.exe -NoProfile -ExecutionPolicy Bypass -File X:\Autoinstall\Start-Autoinstall.ps1

echo.
echo Autoinstall orchestration has exited.
echo Opening diagnostic shell.

cmd.exe /k

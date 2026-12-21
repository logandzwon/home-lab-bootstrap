#Requires -Version 5.1

$ErrorActionPreference = 'Stop'

try {
    $Installer = & "$PSScriptRoot\Find-Installer.ps1"

    $Script = Join-Path $Installer.Root 'scripts\Install-Windows.ps1'

    if (-not (Test-Path -LiteralPath $Script)) {
        throw 'Installation orchestration script not found.'
    }

    & $Script -Execute
}
catch {
    Write-Host "AUTOINSTALL FAILED: $_" -ForegroundColor Red
    exit 1
}

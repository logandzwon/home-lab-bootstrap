#Requires -Version 5.1

$ErrorActionPreference = 'Stop'

$LogDirectory = 'X:\Autoinstall\Logs'

New-Item -ItemType Directory -Path $LogDirectory -Force |
    Out-Null

Start-Transcript -Path "$LogDirectory\install.log" -Force

try {
    Write-Host '=== INSTALLATION MEDIA ==='

    $Installer = & "$PSScriptRoot\Find-Installer.ps1"
    $Installer | Format-List | Out-Host

    Write-Host '=== LOAD VIRTIO DRIVERS ==='

    & "$PSScriptRoot\Load-Drivers.ps1" `
        -MediaRoot $Installer.Root

    Write-Host '=== REDISCOVER INSTALLATION MEDIA ==='

    $Installer = & "$PSScriptRoot\Find-Installer.ps1"

    Write-Host '=== TARGET DISK SELECTION ==='

    $Target = & "$PSScriptRoot\Select-Disk.ps1" `
        -InstallerDiskNumber $Installer.DiskNumber

    $Target | Format-List | Out-Host

    Write-Host '=== GENERATE ANSWER FILE ==='

    $AnswerFile = & "$PSScriptRoot\Generate-AnswerFile.ps1" `
        -DiskNumber $Target.Number

    Write-Host '=== PARTITIONING PLAN ==='

    $Plan = & "$PSScriptRoot\Partition-Disk.ps1" `
        -DiskNumber $Target.Number `
        -InstallerDiskNumber $Installer.DiskNumber

    $Plan | Out-Host

    Write-Host '=== WINDOWS SETUP COMMAND ==='

    $Setup = Join-Path $Installer.Root 'setup.exe'

    if (-not (Test-Path -LiteralPath $Setup)) {
        throw 'Windows Setup executable not found.'
    }

    Write-Host "$Setup /unattend:$AnswerFile"

    Write-Host '=== PREVIEW COMPLETE ==='
    Write-Host 'No disks have been modified.'
    Write-Host 'Windows Setup has not been launched.'
}
catch {
    Write-Host "INSTALLATION ABORTED: $_" -ForegroundColor Red
    throw
}
finally {
    Stop-Transcript
}

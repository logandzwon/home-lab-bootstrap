#Requires -Version 5.1
#Requires -RunAsAdministrator

$ErrorActionPreference = 'Stop'

$LogDirectory = 'C:\ProgramData\AutoInstall\Logs'

New-Item -ItemType Directory -Path $LogDirectory -Force |
    Out-Null

Start-Transcript -Path "$LogDirectory\configure.log" -Append

try {
    Write-Host '=== DISABLE AUTOMATIC DEVICE ENCRYPTION ==='

    $BitLockerPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\BitLocker'

    New-Item -Path $BitLockerPath -Force | Out-Null

    New-ItemProperty `
        -Path $BitLockerPath `
        -Name PreventDeviceEncryption `
        -Value 1 `
        -PropertyType DWord `
        -Force | Out-Null

    Write-Host '=== ENABLE REMOTE DESKTOP ==='

    $TerminalServer = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'

    Set-ItemProperty `
        -Path $TerminalServer `
        -Name fDenyTSConnections `
        -Value 0

    Set-ItemProperty `
        -Path "$TerminalServer\WinStations\RDP-Tcp" `
        -Name UserAuthentication `
        -Value 1

    Enable-NetFirewallRule -DisplayGroup 'Remote Desktop'

    Write-Host '=== DETECT VIRTUALIZATION ==='

    $System = Get-CimInstance Win32_ComputerSystem

    if ("$($System.Manufacturer) $($System.Model)" -match 'QEMU|KVM|KubeVirt') {

        Write-Host 'QEMU/KVM virtual machine detected.'

        $Agent = Join-Path $PSScriptRoot 'guest-tools\qemu-ga-x86_64.msi'

        if (-not (Test-Path $Agent)) {
            throw 'QEMU Guest Agent installer not found.'
        }

        $Process = Start-Process `
            -FilePath 'msiexec.exe' `
            -ArgumentList "/i `"$Agent`" /qn /norestart" `
            -Wait `
            -PassThru

        if ($Process.ExitCode -notin @(0, 3010)) {
            throw "Guest Agent installation failed: $($Process.ExitCode)"
        }
    }
    else {
        Write-Host 'Skipping QEMU Guest Agent installation.'
    }

    Write-Host '=== CONFIGURATION COMPLETE ==='
}
finally {
    Stop-Transcript
}

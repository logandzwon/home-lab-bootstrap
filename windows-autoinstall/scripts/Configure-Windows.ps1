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

    Write-Host '=== INSTALL OPENSSH SERVER ==='

    $Capability = Get-WindowsCapability -Online |
        Where-Object Name -like 'OpenSSH.Server*'

    if ($Capability.State -ne 'Installed') {
        Add-WindowsCapability -Online -Name $Capability.Name
    }

    Set-Service -Name sshd -StartupType Automatic
    Start-Service sshd

    Write-Host '=== CONFIGURE SSH FIREWALL ==='

    $Rule = Get-NetFirewallRule `
        -Name 'OpenSSH-Server-In-TCP' `
        -ErrorAction SilentlyContinue

    if ($Rule) {
        Enable-NetFirewallRule -Name 'OpenSSH-Server-In-TCP'
    }
    else {
        New-NetFirewallRule `
            -Name 'OpenSSH-Server-In-TCP' `
            -DisplayName 'OpenSSH Server' `
            -Enabled True `
            -Direction Inbound `
            -Protocol TCP `
            -LocalPort 22 `
            -Action Allow | Out-Null
    }

    Write-Host '=== CONFIGURE POWERSHELL AS SSH DEFAULT SHELL ==='

    New-Item -Path 'HKLM:\SOFTWARE\OpenSSH' -Force |
        Out-Null

    New-ItemProperty `
        -Path 'HKLM:\SOFTWARE\OpenSSH' `
        -Name DefaultShell `
        -Value "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" `
        -PropertyType String `
        -Force | Out-Null

    Restart-Service sshd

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

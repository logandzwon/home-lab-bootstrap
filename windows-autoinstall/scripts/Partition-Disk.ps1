#Requires -Version 5.1

param(
    [Parameter(Mandatory = $true)]
    [int]$DiskNumber,

    [Parameter(Mandatory = $true)]
    [int]$InstallerDiskNumber,

    [string]$ExpectedUniqueId,

    [switch]$Execute
)

$ErrorActionPreference = 'Stop'

if ($DiskNumber -eq $InstallerDiskNumber) {
    throw 'Refusing to partition the installation media.'
}

$Disk = Get-Disk -Number $DiskNumber

if ($Disk.IsOffline -or $Disk.IsReadOnly) {
    throw 'Target disk is offline or read-only.'
}

if ($Disk.BusType -in @('USB', 'SD', 'MMC', 'Unknown')) {
    throw 'Refusing to partition unsupported media.'
}

if ($Disk.Size -lt 64GB) {
    throw 'Target disk does not meet minimum capacity.'
}

$DiskPartScript = @"
select disk $DiskNumber
clean
convert gpt

create partition efi size=512
format quick fs=fat32 label="System"

create partition msr size=16

create partition primary
format quick fs=ntfs label="Windows"
shrink desired=2048 minimum=2048

create partition primary
format quick fs=ntfs label="Recovery"
set id="de94bba4-06d1-4d40-a16a-bfd50179d6ac"
gpt attributes=0x8000000000000001

exit
"@

if (-not $Execute) {
    $DiskPartScript
    return
}

# Revalidate installer and target immediately before erasing.
$Installer = & "$PSScriptRoot\Find-Installer.ps1"
$Disk = Get-Disk -Number $DiskNumber

if ($Installer.DiskNumber -ne $InstallerDiskNumber -or
    $Disk.Number -eq $Installer.DiskNumber) {
    throw 'Installer disk identity check failed.'
}

if (-not $ExpectedUniqueId -or
    $Disk.UniqueId -ne $ExpectedUniqueId -or
    $Disk.UniqueId -eq $Installer.UniqueId) {
    throw 'Target disk identity check failed.'
}

if ($Disk.IsOffline -or $Disk.IsReadOnly -or
    $Disk.Size -lt 64GB -or
    $Disk.BusType -in @('USB', 'SD', 'MMC', 'Unknown')) {
    throw 'Target disk safety check failed.'
}

$Selected = & "$PSScriptRoot\Select-Disk.ps1" `
    -InstallerDiskNumber $Installer.DiskNumber

if ($Selected.Number -ne $DiskNumber) {
    throw 'Target disk selection has changed.'
}

$ScriptPath = 'X:\Autoinstall\partition.txt'

Set-Content -LiteralPath $ScriptPath `
    -Value $DiskPartScript -Encoding ASCII

Write-Host "Partitioning disk $DiskNumber..."

& diskpart.exe /s $ScriptPath | Out-Host

if ($LASTEXITCODE -ne 0) {
    throw "DiskPart failed with exit code $LASTEXITCODE."
}

Update-HostStorageCache

$Disk = Get-Disk -Number $DiskNumber
$Partitions = @(Get-Partition -DiskNumber $DiskNumber |
    Sort-Object PartitionNumber)

if ($Disk.PartitionStyle -ne 'GPT' -or
    $Partitions.Count -ne 4) {
    throw 'Unexpected partition layout.'
}

$ExpectedTypes = @(
    '{c12a7328-f81f-11d2-ba4b-00a0c93ec93b}',
    '{e3c9e316-0b5c-4db8-817d-f92df00215ae}',
    '{ebd0a0a2-b9e5-4433-87c0-68b6b72699c7}',
    '{de94bba4-06d1-4d40-a16a-bfd50179d6ac}'
)

for ($i = 0; $i -lt 4; $i++) {
    if ($Partitions[$i].PartitionNumber -ne ($i + 1) -or
        $Partitions[$i].GptType -ne $ExpectedTypes[$i]) {
        throw "Unexpected partition type or number at index $i."
    }
}

if ($Partitions[0].Size -ne 512MB -or
    $Partitions[1].Size -ne 16MB -or
    $Partitions[3].Size -lt 2GB) {
    throw 'Unexpected partition sizes.'
}

foreach ($Index in @(0, 2, 3)) {
    $Volume = $Partitions[$Index] | Get-Volume

    $ExpectedFS = if ($Index -eq 0) {
        'FAT32'
    } else {
        'NTFS'
    }

    if ($Volume.FileSystemType -ne $ExpectedFS) {
        throw "Unexpected filesystem on partition $($Index + 1)."
    }
}

$Partitions | Format-Table | Out-Host

Write-Host 'Disk partitioning completed successfully.'

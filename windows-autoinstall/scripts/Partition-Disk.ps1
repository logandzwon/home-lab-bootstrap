#Requires -Version 5.1

param(
    [Parameter(Mandatory = $true)]
    [int]$DiskNumber,

    [Parameter(Mandatory = $true)]
    [int]$InstallerDiskNumber
)

$ErrorActionPreference = 'Stop'

if ($DiskNumber -eq $InstallerDiskNumber) {
    throw 'Refusing to partition the installation media.'
}

$Disk = Get-Disk -Number $DiskNumber

if ($Disk.IsOffline -or $Disk.IsReadOnly) {
    throw 'Target disk is offline or read-only.'
}

if ($Disk.BusType -in @('USB', 'SD', 'MMC')) {
    throw 'Refusing to partition removable media.'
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
shrink minimum=2048
format quick fs=ntfs label="Windows"

create partition primary
format quick fs=ntfs label="Recovery"
set id="de94bba4-06d1-4d40-a16a-bfd50179d6ac"
gpt attributes=0x8000000000000001

exit
"@

$DiskPartScript

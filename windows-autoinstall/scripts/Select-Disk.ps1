#Requires -Version 5.1

param(
    [Parameter(Mandatory = $true)]
    [int]$InstallerDiskNumber
)

$ErrorActionPreference = 'Stop'

$Candidates = @()

foreach ($Disk in Get-Disk) {

    if ($Disk.Number -eq $InstallerDiskNumber) {
        continue
    }

    if ($Disk.IsOffline -or $Disk.IsReadOnly) {
        continue
    }

    if ($Disk.BusType -in @('USB', 'SD', 'MMC', 'Unknown')) {
        continue
    }

    if ($Disk.Size -lt 64GB) {
        continue
    }

    $Priority = $null

    if ($Disk.BusType -eq 'NVMe') {
        $Priority = 1
    }
    elseif ($Disk.BusType -in @('SATA', 'ATA', 'SAS')) {

        $Physical = @(
            Get-PhysicalDisk | Where-Object {
                $_.UniqueId -and
                $Disk.UniqueId -and
                $_.UniqueId -eq $Disk.UniqueId
            }
        )

        if ($Physical.Count -eq 1) {
            switch ($Physical[0].MediaType) {
                'SSD' { $Priority = 2 }
                'HDD' { $Priority = 3 }
            }
        }
    }
    elseif ($Disk.BusType -in @('Virtual', 'File Backed Virtual')) {
        $Priority = 2
    }
    elseif ($Disk.BusType -eq 'SCSI' -and
            $Disk.FriendlyName -eq 'Red Hat VirtIO') {
        $Priority = 2
    }

    if ($null -ne $Priority) {
        $Candidates += [PSCustomObject]@{
            Number       = $Disk.Number
            FriendlyName = $Disk.FriendlyName
            BusType      = $Disk.BusType
            Size         = $Disk.Size
            Priority     = $Priority
        }
    }
}

if ($Candidates.Count -eq 0) {
    throw 'No eligible installation disks found.'
}

$BestPriority = ($Candidates |
    Measure-Object -Property Priority -Minimum).Minimum

$Best = @(
    $Candidates | Where-Object {
        $_.Priority -eq $BestPriority
    }
)

if ($Best.Count -ne 1) {
    throw 'Ambiguous disk selection. Installation aborted.'
}

$Best[0]

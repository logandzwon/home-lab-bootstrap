#Requires -Version 5.1

$ErrorActionPreference = 'Stop'

$MarkerName = '.autoinstall-media'
$MarkerValue = 'WINDOWS-AUTOINSTALL-MEDIA-V1'

$Matches = @(
    foreach ($Volume in Get-Volume) {

        if (-not $Volume.DriveLetter) {
            continue
        }

        $Root = "$($Volume.DriveLetter):\"
        $Marker = Join-Path $Root $MarkerName

        if (-not (Test-Path -LiteralPath $Marker)) {
            continue
        }

        if ((Get-Content -LiteralPath $Marker -Raw).Trim() -ne $MarkerValue) {
            continue
        }

        if (-not (Test-Path (Join-Path $Root 'sources\boot.wim'))) {
            continue
        }

        if (-not (Test-Path (Join-Path $Root 'sources\install.swm'))) {
            continue
        }

        $Partition = Get-Partition -DriveLetter $Volume.DriveLetter
        $Disk = Get-Disk -Number $Partition.DiskNumber

        [PSCustomObject]@{
            DriveLetter = $Volume.DriveLetter
            Root        = $Root
            DiskNumber  = $Disk.Number
            UniqueId    = $Disk.UniqueId
            BusType     = $Disk.BusType
            Size        = $Disk.Size
        }
    }
)

if ($Matches.Count -ne 1) {
    throw "Expected exactly one installation disk; found $($Matches.Count)."
}

$Matches[0]

#Requires -Version 5.1

$ErrorActionPreference = 'Stop'

$MarkerName = '.autoinstall-media'
$MarkerValue = 'WINDOWS-AUTOINSTALL-MEDIA-V1'
$EfiType = '{c12a7328-f81f-11d2-ba4b-00a0c93ec93b}'

$Partitions = @(Get-Partition)

function Get-MountedVolumes {
    foreach ($Drive in Get-PSDrive -PSProvider FileSystem) {

        if ($Drive.Root -notmatch '^[A-Z]:\\$') {
            continue
        }

        $VolumePath = (
            & mountvol.exe $Drive.Root /L 2>$null |
                Out-String
        ).Trim()

        if ($LASTEXITCODE -ne 0 -or -not $VolumePath) {
            continue
        }

        [PSCustomObject]@{
            DriveLetter = $Drive.Name
            Root        = $Drive.Root
            VolumePath  = $VolumePath
        }
    }
}

# Discover already mounted filesystems.
$Mounted = @(Get-MountedVolumes)

# Mount unmounted FAT32 EFI partitions for inspection.
foreach ($Partition in $Partitions) {

    if ($Partition.GptType -ne $EfiType) {
        continue
    }

    $Volume = $Partition | Get-Volume

    if ($Volume.FileSystemType -ne 'FAT32') {
        continue
    }

    $VolumePath = $Partition.AccessPaths |
        Where-Object { $_ -like '\\?\Volume{*}\' } |
        Select-Object -First 1

    if (-not $VolumePath) {
        continue
    }

    if ($Mounted.VolumePath -contains $VolumePath) {
        continue
    }

    $UsedLetters = @(
        Get-PSDrive -PSProvider FileSystem |
            Select-Object -ExpandProperty Name
    )

    $Letter = 90..68 |
        ForEach-Object { [string][char]$_ } |
        Where-Object { $_ -notin $UsedLetters } |
        Select-Object -First 1

    if (-not $Letter) {
        throw 'No available drive letter for EFI inspection.'
    }

    $Root = "${Letter}:\"

    & mountvol.exe $Root $VolumePath | Out-Null

    if ($LASTEXITCODE -ne 0) {
        throw "Unable to mount EFI volume $VolumePath"
    }

    $Mounted += [PSCustomObject]@{
        DriveLetter = $Letter
        Root        = $Root
        VolumePath  = $VolumePath
    }
}

# Positively identify installation media.
$InstallerMatches = @(
    foreach ($Entry in $Mounted) {

        $Root = $Entry.Root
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

        $MatchingPartitions = @(
            $Partitions | Where-Object {
                $_.AccessPaths -contains $Entry.VolumePath
            }
        )

        if ($MatchingPartitions.Count -ne 1) {
            throw "Unable to uniquely identify installer partition."
        }

        $Partition = $MatchingPartitions[0]
        $Disk = Get-Disk -Number $Partition.DiskNumber

        [PSCustomObject]@{
            DriveLetter = $Entry.DriveLetter
            Root        = $Root
            DiskNumber  = $Disk.Number
            UniqueId    = $Disk.UniqueId
            BusType     = $Disk.BusType
            Size        = $Disk.Size
        }
    }
)

if ($InstallerMatches.Count -ne 1) {
    throw "Expected exactly one installation disk; found $($InstallerMatches.Count)."
}

$InstallerMatches[0]

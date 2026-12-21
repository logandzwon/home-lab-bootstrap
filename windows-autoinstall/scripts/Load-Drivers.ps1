#Requires -Version 5.1

param(
    [Parameter(Mandatory = $true)]
    [string]$MediaRoot
)

$ErrorActionPreference = 'Stop'

$Drivers = @(
    'viostor\viostor.inf'
    'vioscsi\vioscsi.inf'
    'NetKVM\netkvm.inf'
)

foreach ($Driver in $Drivers) {

    $Path = Join-Path $MediaRoot "drivers\virtio\$Driver"

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Driver package not found: $Path"
    }

    Write-Host "Loading driver: $Driver"

    & drvload.exe $Path | Out-Host

    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Driver load returned $LASTEXITCODE`: $Driver"
    }
}

Update-HostStorageCache

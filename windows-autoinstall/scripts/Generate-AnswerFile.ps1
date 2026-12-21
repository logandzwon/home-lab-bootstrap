#Requires -Version 5.1

param(
    [Parameter(Mandatory = $true)]
    [ValidateRange(0, 65535)]
    [int]$DiskNumber,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z]:\\$')]
    [string]$MediaRoot,

    [string]$Template = "$PSScriptRoot\Autounattend.template.xml",

    [string]$Output = 'X:\Autoinstall\Autounattend.xml'
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Template)) {
    throw 'Answer file template not found.'
}

$Content = Get-Content -LiteralPath $Template -Raw

if ([regex]::Matches($Content, '__TARGET_DISK__').Count -ne 1) {
    throw 'Invalid target disk placeholder.'
}

$Content = $Content.Replace(
    '__TARGET_DISK__',
    $DiskNumber.ToString()
)

if ([regex]::Matches($Content, '__MEDIA_ROOT__').Count -ne 1) {
    throw 'Invalid media root placeholder.'
}

$Content = $Content.Replace(
    '__MEDIA_ROOT__',
    $MediaRoot
)

if ($Content -match '__[A-Z_]+__') {
    throw 'Unresolved answer file placeholders.'
}

# Validate XML before writing
[xml]$Document = $Content

New-Item -ItemType Directory `
    -Path (Split-Path -Parent $Output) `
    -Force | Out-Null

$Encoding = New-Object System.Text.UTF8Encoding($false)

[System.IO.File]::WriteAllText(
    $Output,
    $Content,
    $Encoding
)

Write-Host 'Runtime answer file generated successfully.'

$Output

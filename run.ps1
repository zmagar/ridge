# Start the Connect IQ simulator with connectiq before running this script.
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    monkeyc -d epix2 -f monkey.jungle -o bin\Ridge.prg -y developer_key.der -w
    if ($LASTEXITCODE -ne 0) {
        throw "Ridge build failed with exit code $LASTEXITCODE."
    }

    $settingsDir = Join-Path $env:TEMP 'com.garmin.connectiq\GARMIN\Settings'
    [System.IO.Directory]::CreateDirectory($settingsDir) | Out-Null
    Copy-Item -LiteralPath 'bin\Ridge-settings.json' -Destination (Join-Path $settingsDir 'RIDGE-settings.json') -Force

    monkeydo bin\Ridge.prg epix2
    if ($LASTEXITCODE -ne 0) {
        throw "monkeydo failed with exit code $LASTEXITCODE."
    }
} finally {
    Pop-Location
}

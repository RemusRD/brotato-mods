Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$manifestPath = Join-Path $PSScriptRoot '..\mods-unpacked\RemusRD-Utils\manifest.json'
$manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json

if ($manifest.namespace -ne 'RemusRD') {
    throw 'Expected namespace RemusRD.'
}

if ($manifest.name -ne 'Utils') {
    throw 'Expected mod name Utils.'
}

if ($manifest.version_number -ne '0.1.0') {
    throw 'Expected version 0.1.0.'
}

if ($manifest.extra.godot.compatible_game_version[0] -ne '1.1.14.1') {
    throw 'Expected compatible game version 1.1.14.1.'
}

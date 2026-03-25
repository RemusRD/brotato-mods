param(
    [Parameter(Mandatory = $true)]
    [string]$PackageName,
    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$packageRoot = Join-Path $repoRoot "packages\$PackageName"
$modsUnpackedRoot = Join-Path $packageRoot 'mods-unpacked'

if (-not (Test-Path -LiteralPath $modsUnpackedRoot)) {
    throw "Package mods-unpacked folder not found: $modsUnpackedRoot"
}

$modDir = Get-ChildItem $modsUnpackedRoot -Directory | Select-Object -First 1
if ($null -eq $modDir) {
    throw "No mod directory found under $modsUnpackedRoot"
}

$outDir = Join-Path $repoRoot 'out\publish'
$stageRoot = Join-Path $repoRoot 'out\stage'
$stageDir = Join-Path $stageRoot $PackageName
$zipPath = Join-Path $outDir ($modDir.Name + '.zip')

New-Item -ItemType Directory -Force -Path $outDir | Out-Null
New-Item -ItemType Directory -Force -Path $stageRoot | Out-Null

if (Test-Path -LiteralPath $stageDir) {
    Remove-Item -LiteralPath $stageDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $stageDir | Out-Null

$stageModsUnpacked = Join-Path $stageDir 'mods-unpacked'
Copy-Item -LiteralPath $modsUnpackedRoot -Destination $stageModsUnpacked -Recurse

if ((Test-Path -LiteralPath $zipPath) -and -not $Force) {
    throw "Zip already exists: $zipPath. Use -Force to overwrite."
}

if (Test-Path -LiteralPath $zipPath) {
    Remove-Item -LiteralPath $zipPath -Force
}

Compress-Archive -Path (Join-Path $stageDir '*') -DestinationPath $zipPath -CompressionLevel Optimal

Write-Output "Built $zipPath"

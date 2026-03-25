Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'TestHelpers.ps1')

$testFiles = @(
    'Test-Manifest.ps1',
    'Test-ApiSurface.ps1'
)

foreach ($testFile in $testFiles) {
    $path = Join-Path $PSScriptRoot $testFile
    Invoke-TestScript -Path $path
    Write-Output "[PASS] $testFile"
}

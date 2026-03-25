Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Invoke-TestScript {
    param([string]$Path)
    & $Path
    $exitCodeVar = Get-Variable LASTEXITCODE -ErrorAction SilentlyContinue
    if ($exitCodeVar -and $exitCodeVar.Value -ne 0) {
        throw "Test script failed: $Path"
    }
}

function Assert-Contains {
    param(
        [string]$Path,
        [string]$Pattern,
        [string]$Message
    )

    $match = Select-String -Path $Path -Pattern $Pattern -SimpleMatch
    if (-not $match) {
        throw $Message
    }
}

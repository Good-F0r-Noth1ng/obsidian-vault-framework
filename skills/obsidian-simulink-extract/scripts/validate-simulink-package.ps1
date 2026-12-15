[CmdletBinding()]
param(
    [Parameter(Mandatory)][string[]]$PackagePath,
    [string]$VaultRoot,
    [switch]$AsObject
)

$ErrorActionPreference = 'Stop'
$core = Join-Path $PSScriptRoot 'simulink_package.py'
if (-not (Test-Path -LiteralPath $core -PathType Leaf)) { throw "Missing Simulink package validator: $core" }
$python = (Get-Command python -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source)
if (-not $python) { throw "Simulink validation needs Python 3 and PyYAML available to python -I -B." }
$paths = @(foreach ($item in $PackagePath) {
    if (-not (Test-Path -LiteralPath $item -PathType Container)) { throw "Invalid package directory: $item" }
    (Resolve-Path -LiteralPath $item).ProviderPath
})
$root = if ($VaultRoot) { (Resolve-Path -LiteralPath $VaultRoot).ProviderPath } else { $null }
# One batch per scan. ASCII transport preserves Unicode in Windows PowerShell 5.1.
$request = @{PackagePath = $paths; VaultRoot = $root} | ConvertTo-Json -Compress
$payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($request))
$json = $payload | & $python -I -B $core
if ($LASTEXITCODE -ne 0 -or -not $json) { throw 'Shared Simulink validation failed. Check Python 3 and PyYAML.' }
$results = @(($json | ConvertFrom-Json).results)
if ($results.Count -ne $paths.Count) { throw 'Incomplete Simulink validation response.' }
if ($AsObject) { $results }
elseif ($results.Count -eq 1) { $results[0] | ConvertTo-Json -Depth 8 }
else { ConvertTo-Json -InputObject $results -Depth 8 }

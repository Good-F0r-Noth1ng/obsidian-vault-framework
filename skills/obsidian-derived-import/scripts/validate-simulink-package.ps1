[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$PackagePath,
    [string]$VaultRoot
)

$ErrorActionPreference = 'Stop'
$validator = Join-Path $PSScriptRoot '../../obsidian-simulink-extract/scripts/validate-simulink-package.ps1'
if (-not (Test-Path -LiteralPath $validator -PathType Leaf)) { throw "Cannot verify declared Simulink packages. Install obsidian-simulink-extract alongside this skill. Missing validator: $validator" }
& $validator @PSBoundParameters

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$VaultRoot,

    [Parameter(Mandatory)]
    [string]$SourcePath,

    [Parameter(Mandatory)]
    [string]$TargetPath
)

$ErrorActionPreference = 'Stop'

function Test-PathInside {
    param(
        [Parameter(Mandatory)] [string]$Child,
        [Parameter(Mandatory)] [string]$Parent
    )

    $childFull = [IO.Path]::GetFullPath($Child).TrimEnd('\', '/')
    $parentFull = [IO.Path]::GetFullPath($Parent).TrimEnd('\', '/')
    return $childFull.StartsWith(
        $parentFull + [IO.Path]::DirectorySeparatorChar,
        [StringComparison]::OrdinalIgnoreCase
    )
}

$result = [ordered]@{
    SourcePath = [IO.Path]::GetFullPath($SourcePath)
    TargetPath = [IO.Path]::GetFullPath($TargetPath)
    SourceLength = $null
    TargetLength = $null
    SourceSHA256 = $null
    TargetSHA256 = $null
    LengthMatch = $false
    HashMatch = $false
    Pass = $false
    FailureReason = $null
}

try {
    $vault = (Resolve-Path -LiteralPath $VaultRoot).Path
    $rawRoot = Join-Path $vault 'raw'
    if (-not (Test-Path -LiteralPath $rawRoot -PathType Container)) {
        throw "Vault raw directory does not exist: $rawRoot"
    }

    $source = Get-Item -LiteralPath $SourcePath -Force
    $target = Get-Item -LiteralPath $TargetPath -Force
    if ($source.PSIsContainer -or $target.PSIsContainer) {
        throw 'SourcePath and TargetPath must both be files.'
    }

    if (-not (Test-PathInside -Child $target.FullName -Parent $rawRoot)) {
        throw "TargetPath must resolve inside the vault raw directory: $($target.FullName)"
    }

    if ($source.FullName.Equals($target.FullName, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'SourcePath and TargetPath must not resolve to the same file.'
    }

    $sourceHash = (Get-FileHash -LiteralPath $source.FullName -Algorithm SHA256).Hash
    $targetHash = (Get-FileHash -LiteralPath $target.FullName -Algorithm SHA256).Hash
    $lengthMatch = [int64]$source.Length -eq [int64]$target.Length
    $hashMatch = $sourceHash -eq $targetHash

    $result.SourcePath = $source.FullName
    $result.TargetPath = $target.FullName
    $result.SourceLength = [int64]$source.Length
    $result.TargetLength = [int64]$target.Length
    $result.SourceSHA256 = $sourceHash
    $result.TargetSHA256 = $targetHash
    $result.LengthMatch = $lengthMatch
    $result.HashMatch = $hashMatch
    $result.Pass = $lengthMatch -and $hashMatch

    if (-not $lengthMatch) {
        $result.FailureReason = 'length-mismatch'
    }
    elseif (-not $hashMatch) {
        $result.FailureReason = 'sha256-mismatch'
    }
}
catch {
    $result.FailureReason = $_.Exception.Message
}

$result | ConvertTo-Json -Depth 5
if (-not $result.Pass) {
    exit 2
}

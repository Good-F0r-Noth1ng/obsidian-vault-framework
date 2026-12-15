[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$VaultRoot,

    [Parameter(Mandatory)]
    [string]$SourceRoot,

    [Parameter(Mandatory)]
    [string]$TargetRoot,

    [ValidateSet('All', 'Critical')]
    [string]$HashMode = 'All'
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

function Get-TreeRelativePath {
    param(
        [Parameter(Mandatory)] [string]$FullPath,
        [Parameter(Mandatory)] [string]$Root
    )

    $full = [IO.Path]::GetFullPath($FullPath)
    $rootFull = [IO.Path]::GetFullPath($Root).TrimEnd('\', '/')
    $prefix = $rootFull + [IO.Path]::DirectorySeparatorChar
    if (-not $full.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Path escapes tree root: $full"
    }
    return $full.Substring($prefix.Length).Replace('\', '/')
}

function Test-CriticalFile {
    param([Parameter(Mandatory)] [IO.FileInfo]$File)

    $criticalNames = @(
        'metadata.md',
        'full.md',
        'model_overview.md',
        'dependencies.md',
        'checks.md'
    )
    $criticalExtensions = @(
        '.md', '.json', '.yaml', '.yml', '.txt', '.csv',
        '.pdf', '.mat', '.slx', '.mdl'
    )
    return ($criticalNames -contains $File.Name) -or
        ($criticalExtensions -contains $File.Extension)
}

function Get-TreeRecords {
    param(
        [Parameter(Mandatory)] [string]$Root,
        [Parameter(Mandatory)] [string]$SelectedHashMode
    )

    $records = @()
    foreach ($file in Get-ChildItem -LiteralPath $Root -Recurse -File -Force) {
        $shouldHash = $SelectedHashMode -eq 'All' -or (Test-CriticalFile -File $file)
        $records += [pscustomobject]@{
            Path = Get-TreeRelativePath -FullPath $file.FullName -Root $Root
            Length = [int64]$file.Length
            SHA256 = if ($shouldHash) {
                (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
            }
            else {
                $null
            }
        }
    }
    return @($records | Sort-Object Path)
}

$result = [ordered]@{
    SourceRoot = [IO.Path]::GetFullPath($SourceRoot)
    TargetRoot = [IO.Path]::GetFullPath($TargetRoot)
    HashMode = $HashMode
    Strength = if ($HashMode -eq 'All') { 'cryptographic' } else { 'high-confidence' }
    SourceFileCount = 0
    TargetFileCount = 0
    SourceTotalBytes = 0
    TargetTotalBytes = 0
    MissingInTarget = @()
    ExtraInTarget = @()
    LengthMismatches = @()
    HashMismatches = @()
    Pass = $false
    FailureReason = $null
}

try {
    $vault = (Resolve-Path -LiteralPath $VaultRoot).Path
    $derivedRoot = Join-Path $vault 'derived'
    if (-not (Test-Path -LiteralPath $derivedRoot -PathType Container)) {
        throw "Vault derived directory does not exist: $derivedRoot"
    }

    $source = (Resolve-Path -LiteralPath $SourceRoot).Path
    $target = (Resolve-Path -LiteralPath $TargetRoot).Path
    if (-not (Test-Path -LiteralPath $source -PathType Container)) {
        throw "SourceRoot must be a directory: $source"
    }
    if (-not (Test-Path -LiteralPath $target -PathType Container)) {
        throw "TargetRoot must be a directory: $target"
    }
    if (-not (Test-PathInside -Child $target -Parent $derivedRoot)) {
        throw "TargetRoot must resolve inside the vault derived directory: $target"
    }
    if ($source.Equals($target, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'SourceRoot and TargetRoot must not resolve to the same directory.'
    }

    $sourceRecords = @(Get-TreeRecords -Root $source -SelectedHashMode $HashMode)
    $targetRecords = @(Get-TreeRecords -Root $target -SelectedHashMode $HashMode)
    $sourceMap = @{}
    $targetMap = @{}
    foreach ($record in $sourceRecords) { $sourceMap[$record.Path] = $record }
    foreach ($record in $targetRecords) { $targetMap[$record.Path] = $record }

    $missing = @($sourceMap.Keys | Where-Object { -not $targetMap.ContainsKey($_) } | Sort-Object)
    $extra = @($targetMap.Keys | Where-Object { -not $sourceMap.ContainsKey($_) } | Sort-Object)
    $lengthMismatches = @()
    $hashMismatches = @()

    foreach ($path in @($sourceMap.Keys | Where-Object { $targetMap.ContainsKey($_) } | Sort-Object)) {
        $before = $sourceMap[$path]
        $after = $targetMap[$path]
        if ([int64]$before.Length -ne [int64]$after.Length) {
            $lengthMismatches += [pscustomobject]@{
                Path = $path
                SourceLength = [int64]$before.Length
                TargetLength = [int64]$after.Length
            }
        }
        if ($null -ne $before.SHA256 -and $before.SHA256 -ne $after.SHA256) {
            $hashMismatches += [pscustomobject]@{
                Path = $path
                SourceSHA256 = $before.SHA256
                TargetSHA256 = $after.SHA256
            }
        }
    }

    $sourceBytes = ($sourceRecords | Measure-Object -Property Length -Sum).Sum
    $targetBytes = ($targetRecords | Measure-Object -Property Length -Sum).Sum
    if ($null -eq $sourceBytes) { $sourceBytes = 0 }
    if ($null -eq $targetBytes) { $targetBytes = 0 }

    $result.SourceRoot = $source
    $result.TargetRoot = $target
    $result.SourceFileCount = $sourceRecords.Count
    $result.TargetFileCount = $targetRecords.Count
    $result.SourceTotalBytes = [int64]$sourceBytes
    $result.TargetTotalBytes = [int64]$targetBytes
    $result.MissingInTarget = $missing
    $result.ExtraInTarget = $extra
    $result.LengthMismatches = $lengthMismatches
    $result.HashMismatches = $hashMismatches
    $result.Pass = (
        $sourceRecords.Count -eq $targetRecords.Count -and
        [int64]$sourceBytes -eq [int64]$targetBytes -and
        $missing.Count -eq 0 -and
        $extra.Count -eq 0 -and
        $lengthMismatches.Count -eq 0 -and
        $hashMismatches.Count -eq 0
    )

    if (-not $result.Pass) {
        $result.FailureReason = 'source-target-tree-mismatch'
    }
}
catch {
    $result.FailureReason = $_.Exception.Message
}

$result | ConvertTo-Json -Depth 8
if (-not $result.Pass) {
    exit 2
}

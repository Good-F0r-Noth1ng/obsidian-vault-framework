#requires -Version 7.5
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('Snapshot', 'Verify')]
    [string]$Mode,

    [Parameter(Mandatory)]
    [string]$VaultRoot,

    [Parameter(Mandatory)]
    [string]$ManifestPath,

    [string[]]$SourcePaths
)

$ErrorActionPreference = 'Stop'

function Test-PathInside {
    param(
        [Parameter(Mandatory)] [string]$Child,
        [Parameter(Mandatory)] [string]$Parent
    )

    $childFull = [IO.Path]::GetFullPath($Child).TrimEnd('\', '/')
    $parentFull = [IO.Path]::GetFullPath($Parent).TrimEnd('\', '/')
    return $childFull.Equals($parentFull, [StringComparison]::OrdinalIgnoreCase) -or
        $childFull.StartsWith(
            $parentFull + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase
        )
}

function Get-VaultRelativePath {
    param(
        [Parameter(Mandatory)] [string]$FullPath,
        [Parameter(Mandatory)] [string]$Vault
    )

    $full = [IO.Path]::GetFullPath($FullPath)
    $vaultFull = [IO.Path]::GetFullPath($Vault).TrimEnd('\', '/')
    $prefix = $vaultFull + [IO.Path]::DirectorySeparatorChar
    if (-not $full.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Path escapes the vault: $full"
    }
    return $full.Substring($prefix.Length).Replace('\', '/')
}

function Assert-ManifestLocation {
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Vault
    )

    $manifestFull = [IO.Path]::GetFullPath($Path)
    foreach ($layer in @('raw', 'derived', 'wiki')) {
        $layerRoot = Join-Path $Vault $layer
        if (Test-PathInside -Child $manifestFull -Parent $layerRoot) {
            throw "ManifestPath must be outside raw, derived, and wiki: $manifestFull"
        }
    }
}

function Assert-NoPathLinks {
    param([string]$Path)

    # Check ancestors too. A junction can redirect a literal raw path outside the vault.
    while ($Path) {
        if ((Test-Path -LiteralPath $Path) -and
            ((Get-Item -LiteralPath $Path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Linked path requires review: $Path"
        }
        $Path = [IO.Path]::GetDirectoryName($Path)
    }
}

function Resolve-RawPath {
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path) -or $Path -match '(^|[\\/])\.\.([\\/]|$)') {
        throw "Invalid source path: $Path"
    }
    $full = [IO.Path]::GetFullPath($Path, $vault)
    if (-not (Test-PathInside -Child $full -Parent $rawRoot) -or $full -eq $rawRoot) {
        throw "Source must be inside raw/: $Path"
    }
    Assert-NoPathLinks -Path $full
    return $full
}

function Get-SourceRecord {
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Vault
    )

    $file = Get-Item -LiteralPath $Path -Force
    if ($file.PSIsContainer) {
        throw "Source path must be a file: $Path"
    }
    return [pscustomobject]@{
        Path = Get-VaultRelativePath -FullPath $file.FullName -Vault $Vault
        Length = [int64]$file.Length
        LastWriteTimeUtc = $file.LastWriteTimeUtc.ToString('o')
        SHA256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    }
}

$vault = (Resolve-Path -LiteralPath $VaultRoot).Path
$rawRoot = Join-Path $vault 'raw'
if (-not (Test-Path -LiteralPath $rawRoot -PathType Container)) {
    throw "Missing raw directory: $rawRoot"
}

$manifestFull = [IO.Path]::GetFullPath($ManifestPath)
Assert-ManifestLocation -Path $manifestFull -Vault $vault
Assert-NoPathLinks -Path $manifestFull

if ($Mode -eq 'Snapshot' -or $PSBoundParameters.ContainsKey('SourcePaths')) {
    if (-not $SourcePaths) { throw 'SourcePaths cannot be empty.' }
    $selected = @($SourcePaths | ForEach-Object { Resolve-RawPath -Path $_ } | Sort-Object -Unique)
    if (-not ($selected -match '\.(slx|mdl)$')) {
        throw 'Include the selected .slx or .mdl model in SourcePaths.'
    }
}

if ($Mode -eq 'Snapshot') {
    $records = @(foreach ($resolved in $selected) {
        Get-SourceRecord -Path $resolved -Vault $vault
    })

    $manifest = [ordered]@{
        SchemaVersion = 'obsidian-simulink-source-baseline/v1'
        VaultRoot = $vault
        CreatedAtUtc = [DateTime]::UtcNow.ToString('o')
        Files = $records
    }
    $manifestDirectory = Split-Path -Parent $manifestFull
    if (-not (Test-Path -LiteralPath $manifestDirectory -PathType Container)) {
        throw "Manifest parent directory does not exist: $manifestDirectory"
    }
    $json = $manifest | ConvertTo-Json -Depth 8
    $stream = [IO.File]::Open($manifestFull, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($json)
        $stream.Write($bytes, 0, $bytes.Length)
    }
    finally { $stream.Dispose() }

    [ordered]@{
        Mode = 'Snapshot'
        Pass = $true
        ManifestPath = $manifestFull
        SourceFileCount = $records.Count
        Files = $records
    } | ConvertTo-Json -Depth 8
    exit 0
}

if (-not (Test-Path -LiteralPath $manifestFull -PathType Leaf)) {
    throw "Manifest does not exist: $manifestFull"
}

$manifest = Get-Content -LiteralPath $manifestFull -Raw -Encoding UTF8 | ConvertFrom-Json -DateKind String
if ($manifest.SchemaVersion -ne 'obsidian-simulink-source-baseline/v1') {
    throw "Unsupported manifest schema: $($manifest.SchemaVersion)"
}
if (-not ([IO.Path]::GetFullPath([string]$manifest.VaultRoot)).Equals(
    [IO.Path]::GetFullPath($vault),
    [StringComparison]::OrdinalIgnoreCase
)) {
    throw 'Manifest VaultRoot does not match the requested vault.'
}

if (-not $manifest.Files) { throw 'Empty source baseline.' }
$recorded = @(foreach ($entry in $manifest.Files) {
    if ($entry.Path -notmatch '^raw/') { throw "Invalid baseline path: $($entry.Path)" }
    Resolve-RawPath -Path $entry.Path
})
if (-not ($recorded -match '\.(slx|mdl)$')) { throw 'Missing model in source baseline.' }
if ($PSBoundParameters.ContainsKey('SourcePaths') -and
    (Compare-Object -ReferenceObject $selected -DifferenceObject $recorded)) {
    throw 'SourcePaths do not match the baseline.'
}

$missing = @()
$changed = @()
for ($index = 0; $index -lt $recorded.Count; $index++) {
    $before = $manifest.Files[$index]
    $currentPath = $recorded[$index]
    if (-not (Test-Path -LiteralPath $currentPath -PathType Leaf)) {
        $missing += [string]$before.Path
        continue
    }

    $after = Get-SourceRecord -Path $currentPath -Vault $vault
    if (
        [int64]$before.Length -ne [int64]$after.Length -or
        [string]$before.LastWriteTimeUtc -ne [string]$after.LastWriteTimeUtc -or
        [string]$before.SHA256 -ne [string]$after.SHA256
    ) {
        $changed += [pscustomobject]@{
            Path = [string]$before.Path
            BeforeLength = [int64]$before.Length
            AfterLength = [int64]$after.Length
            BeforeLastWriteTimeUtc = [string]$before.LastWriteTimeUtc
            AfterLastWriteTimeUtc = [string]$after.LastWriteTimeUtc
            BeforeSHA256 = [string]$before.SHA256
            AfterSHA256 = [string]$after.SHA256
        }
    }
}

$pass = $missing.Count -eq 0 -and $changed.Count -eq 0
[ordered]@{
    Mode = 'Verify'
    Pass = $pass
    ManifestPath = $manifestFull
    SourceFileCount = @($manifest.Files).Count
    Missing = $missing
    Changed = $changed
} | ConvertTo-Json -Depth 8

if (-not $pass) {
    exit 2
}

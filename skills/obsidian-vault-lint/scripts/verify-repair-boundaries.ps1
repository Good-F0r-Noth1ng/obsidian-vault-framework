[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('Snapshot', 'Verify')]
    [string]$Mode,

    [Parameter(Mandatory)]
    [string]$VaultRoot,

    [Parameter(Mandatory)]
    [string]$ManifestPath,

    [string[]]$AllowedWikiPaths,

    [string[]]$AllowedCreatedWikiDirectories,

    [string[]]$AllowedRemovedWikiDirectories,

    [ValidateSet('All', 'Critical')]
    [string]$HashMode = 'All',

    [switch]$RequireLogAppend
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
        if (Test-PathInside -Child $manifestFull -Parent (Join-Path $Vault $layer)) {
            throw "ManifestPath must be outside raw, derived, and wiki: $manifestFull"
        }
    }
}

function Convert-AllowedWikiPaths {
    param(
        [string[]]$Paths,
        [Parameter(Mandatory)] [string]$Vault,
        [Parameter(Mandatory)] [string]$WikiRoot
    )

    if ($null -eq $Paths -or $Paths.Count -eq 0) {
        throw 'AllowedWikiPaths must contain exact confirmed Wiki file paths.'
    }

    $normalized = @()
    foreach ($path in $Paths) {
        if ([string]::IsNullOrWhiteSpace($path)) {
            throw 'AllowedWikiPaths contains an empty path.'
        }
        if ([WildcardPattern]::ContainsWildcardCharacters($path)) {
            throw "Wildcards are not allowed in AllowedWikiPaths: $path"
        }

        $full = if ([IO.Path]::IsPathRooted($path)) {
            [IO.Path]::GetFullPath($path)
        }
        else {
            [IO.Path]::GetFullPath((Join-Path $Vault $path))
        }
        if (-not (Test-PathInside -Child $full -Parent $WikiRoot) -or
            $full.Equals([IO.Path]::GetFullPath($WikiRoot), [StringComparison]::OrdinalIgnoreCase)) {
            throw "Allowed path must be a file inside wiki: $path"
        }
        if (Test-Path -LiteralPath $full -PathType Container) {
            throw "Directories are not allowed in AllowedWikiPaths: $path"
        }
        $normalized += Get-VaultRelativePath -FullPath $full -Vault $Vault
    }

    $normalized = @($normalized | Sort-Object -Unique)
    if ('wiki/log.md' -notin $normalized) {
        throw 'AllowedWikiPaths must include wiki/log.md.'
    }
    return $normalized
}

function Test-CriticalFile {
    param([Parameter(Mandatory)] [IO.FileInfo]$File)

    $extensions = @('.md', '.json', '.yaml', '.yml', '.txt', '.csv')
    return $extensions -contains $File.Extension
}

function Get-RootRecords {
    param(
        [Parameter(Mandatory)] [string]$Root,
        [Parameter(Mandatory)] [string]$Vault,
        [Parameter(Mandatory)] [string]$Scope,
        [Parameter(Mandatory)] [string]$SelectedHashMode,
        [string[]]$ExcludedRelativePaths = @()
    )

    $excluded = @{}
    foreach ($path in $ExcludedRelativePaths) { $excluded[$path] = $true }
    $records = @()
    foreach ($file in Get-ChildItem -LiteralPath $Root -Recurse -File -Force) {
        $relative = Get-VaultRelativePath -FullPath $file.FullName -Vault $Vault
        if ($excluded.ContainsKey($relative)) {
            continue
        }
        $shouldHash = $SelectedHashMode -eq 'All' -or (Test-CriticalFile -File $file)
        $records += [pscustomobject]@{
            Scope = $Scope
            Path = $relative
            Length = [int64]$file.Length
            LastWriteTimeUtc = $file.LastWriteTimeUtc.ToString('o')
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

function Convert-ToUtcTicks {
    param(
        [Parameter(Mandatory)]$Value,
        [Parameter(Mandatory)][string]$FieldName
    )

    if ($Value -is [DateTimeOffset]) {
        return $Value.UtcDateTime.Ticks
    }
    if ($Value -is [DateTime]) {
        $dateValue = [DateTime]$Value
        if ($dateValue.Kind -eq [DateTimeKind]::Unspecified) {
            $dateValue = [DateTime]::SpecifyKind($dateValue, [DateTimeKind]::Utc)
        }
        return $dateValue.ToUniversalTime().Ticks
    }

    try {
        $parsed = [DateTimeOffset]::ParseExact(
            [string]$Value,
            'o',
            [Globalization.CultureInfo]::InvariantCulture,
            [Globalization.DateTimeStyles]::AssumeUniversal
        )
        return $parsed.UtcDateTime.Ticks
    }
    catch {
        throw "Invalid UTC timestamp in ${FieldName}: $Value"
    }
}

function Compare-RecordSets {
    param(
        [object[]]$Before,
        [object[]]$After
    )

    $beforeMap = @{}
    $afterMap = @{}
    foreach ($record in @($Before)) { $beforeMap[[string]$record.Path] = $record }
    foreach ($record in @($After)) { $afterMap[[string]$record.Path] = $record }

    $added = @($afterMap.Keys | Where-Object { -not $beforeMap.ContainsKey($_) } | Sort-Object)
    $removed = @($beforeMap.Keys | Where-Object { -not $afterMap.ContainsKey($_) } | Sort-Object)
    $changed = @()
    foreach ($path in @($beforeMap.Keys | Where-Object { $afterMap.ContainsKey($_) } | Sort-Object)) {
        $beforeRecord = $beforeMap[$path]
        $afterRecord = $afterMap[$path]
        $hashChanged = (
            $null -ne $beforeRecord.SHA256 -and
            [string]$beforeRecord.SHA256 -ne [string]$afterRecord.SHA256
        )
        $beforeTimeTicks = Convert-ToUtcTicks -Value $beforeRecord.LastWriteTimeUtc -FieldName "Before.LastWriteTimeUtc[$path]"
        $afterTimeTicks = Convert-ToUtcTicks -Value $afterRecord.LastWriteTimeUtc -FieldName "After.LastWriteTimeUtc[$path]"
        $timeChanged = $beforeTimeTicks -ne $afterTimeTicks
        if (
            [int64]$beforeRecord.Length -ne [int64]$afterRecord.Length -or
            $timeChanged -or
            $hashChanged
        ) {
            $changed += [pscustomobject]@{
                Path = $path
                BeforeLength = [int64]$beforeRecord.Length
                AfterLength = [int64]$afterRecord.Length
                BeforeSHA256 = $beforeRecord.SHA256
                AfterSHA256 = $afterRecord.SHA256
            }
        }
    }

    $renamed = @()
    foreach ($oldPath in $removed) {
        $old = $beforeMap[$oldPath]
        foreach ($newPath in $added) {
            $new = $afterMap[$newPath]
            if (
                [int64]$old.Length -eq [int64]$new.Length -and
                $null -ne $old.SHA256 -and
                [string]$old.SHA256 -eq [string]$new.SHA256
            ) {
                $renamed += [pscustomobject]@{
                    From = $oldPath
                    To = $newPath
                }
            }
        }
    }

    return [pscustomobject]@{
        Added = $added
        Removed = $removed
        Changed = $changed
        RenamedCandidates = $renamed
    }
}

function Test-BytePrefix {
    param(
        [byte[]]$Before,
        [byte[]]$After
    )

    if ($After.Length -lt $Before.Length) {
        return $false
    }
    for ($i = 0; $i -lt $Before.Length; $i++) {
        if ($Before[$i] -ne $After[$i]) {
            return $false
        }
    }
    return $true
}

function Get-AllowedStatus {
    param(
        [string[]]$Paths,
        [Parameter(Mandatory)] [string]$Vault,
        [object[]]$BeforeRecords
    )

    $beforeMap = @{}
    foreach ($record in @($BeforeRecords)) { $beforeMap[[string]$record.Path] = $record }
    $statuses = @()
    foreach ($path in $Paths) {
        $full = Join-Path $Vault $path.Replace('/', '\')
        $exists = Test-Path -LiteralPath $full -PathType Leaf
        $before = if ($beforeMap.ContainsKey($path)) { $beforeMap[$path] } else { $null }
        $state = if (-not $exists -and $null -eq $before) {
            'Missing'
        }
        elseif (-not $exists) {
            'Deleted'
        }
        elseif ($null -eq $before) {
            'Created'
        }
        else {
            $file = Get-Item -LiteralPath $full -Force
            $hash = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash
            if ([int64]$before.Length -eq [int64]$file.Length -and [string]$before.SHA256 -eq $hash) {
                'Unchanged'
            }
            else {
                'Changed'
            }
        }
        $statuses += [pscustomobject]@{
            Path = $path
            Exists = $exists
            State = $state
        }
    }
    return $statuses
}

function Get-GovernanceRecord {
    param([string]$Vault)
    $path = Join-Path $Vault 'AGENTS.md'
    $file = Get-Item -LiteralPath $path -Force
    return [pscustomobject]@{ Scope = 'Governance'; Path = 'AGENTS.md'; Length = [int64]$file.Length; LastWriteTimeUtc = $file.LastWriteTimeUtc.ToString('o'); SHA256 = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
}

function Get-VaultDirectories {
    param([string]$Vault)
    $paths = @()
    foreach ($layer in @('raw', 'derived', 'wiki')) {
        $layerPath = Join-Path $Vault $layer
        if (Test-Path -LiteralPath $layerPath -PathType Container) {
            $paths += $layer
            $paths += @(Get-ChildItem -LiteralPath $layerPath -Directory -Recurse -Force | ForEach-Object { Get-VaultRelativePath -FullPath $_.FullName -Vault $Vault })
        }
    }
    return @($paths | Sort-Object -Unique)
}

function Convert-DirectoryActions {
    param([string[]]$Paths, [string]$Vault, [ValidateSet('Create','Remove')][string]$Action)
    $wikiRoot = Join-Path $Vault 'wiki'
    $result = @()
    foreach ($path in $Paths) {
        if ([string]::IsNullOrWhiteSpace($path) -or [WildcardPattern]::ContainsWildcardCharacters($path)) { throw 'Directory actions require exact nonempty paths.' }
        $full = if ([IO.Path]::IsPathRooted($path)) { [IO.Path]::GetFullPath($path) } else { [IO.Path]::GetFullPath((Join-Path $Vault $path)) }
        if (-not (Test-PathInside -Child $full -Parent $wikiRoot) -or $full.TrimEnd('\','/') -eq $wikiRoot.TrimEnd('\','/')) { throw "Directory action must be strictly inside wiki: $path" }
        $exists = Test-Path -LiteralPath $full
        if ($Action -eq 'Create' -and $exists) { throw "Creation target already exists: $path" }
        if ($Action -eq 'Remove' -and -not (Test-Path -LiteralPath $full -PathType Container)) { throw "Removal directory does not exist: $path" }
        $result += Get-VaultRelativePath -FullPath $full -Vault $Vault
    }
    return @($result | Sort-Object -Unique)
}

function Get-ContentParentDirectories {
    param([string[]]$Paths, [string]$Vault)
    $wikiRoot = [IO.Path]::GetFullPath((Join-Path $Vault 'wiki')).TrimEnd('\','/')
    $parents = @()
    foreach ($path in $Paths) {
        $directory = [IO.DirectoryInfo]::new((Split-Path -Parent (Join-Path $Vault $path)))
        while ($null -ne $directory -and $directory.FullName.TrimEnd('\','/') -ne $wikiRoot) {
            if (-not (Test-PathInside -Child $directory.FullName -Parent $wikiRoot)) { throw 'Content parent escapes wiki.' }
            $parents += Get-VaultRelativePath -FullPath $directory.FullName -Vault $Vault
            $directory = $directory.Parent
        }
    }
    return @($parents | Sort-Object -Unique)
}

try {
$vault = (Resolve-Path -LiteralPath $VaultRoot).Path
$rawRoot = Join-Path $vault 'raw'
$derivedRoot = Join-Path $vault 'derived'
$wikiRoot = Join-Path $vault 'wiki'
$indexPath = Join-Path $wikiRoot 'index.md'
$logPath = Join-Path $wikiRoot 'log.md'

foreach ($requiredRoot in @($rawRoot, $derivedRoot, $wikiRoot)) {
    if (-not (Test-Path -LiteralPath $requiredRoot -PathType Container)) {
        throw "Required vault layer does not exist: $requiredRoot"
    }
}
if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) {
    throw "wiki/index.md does not exist: $indexPath"
}
if (-not (Test-Path -LiteralPath $logPath -PathType Leaf)) {
    throw "wiki/log.md does not exist: $logPath"
}

$manifestFull = [IO.Path]::GetFullPath($ManifestPath)
Assert-ManifestLocation -Path $manifestFull -Vault $vault

if ($manifestFull -eq (Join-Path $vault 'AGENTS.md')) {
    throw 'ManifestPath cannot be the vault governance file.'
}
# Apply the same path policy when reading the approved snapshot.
$ancestor = $manifestFull
while ($ancestor) {
    if ((Test-Path -LiteralPath $ancestor) -and
        ((Get-Item -LiteralPath $ancestor -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Linked manifest path requires review: $ancestor"
    }
    $ancestor = [IO.Path]::GetDirectoryName($ancestor)
}

if ($Mode -eq 'Snapshot') {
    $allowed = @(Convert-AllowedWikiPaths -Paths $AllowedWikiPaths -Vault $vault -WikiRoot $wikiRoot)
    $createdDirectories = @(Convert-DirectoryActions -Paths $AllowedCreatedWikiDirectories -Vault $vault -Action Create)
    $removedDirectories = @(Convert-DirectoryActions -Paths $AllowedRemovedWikiDirectories -Vault $vault -Action Remove)
    $contentParents = @(Get-ContentParentDirectories -Paths $allowed -Vault $vault)
    $directories = @(Get-VaultDirectories -Vault $vault)
    $records = @(Get-GovernanceRecord -Vault $vault)
    $records += Get-RootRecords -Root $rawRoot -Vault $vault -Scope 'Raw' -SelectedHashMode $HashMode
    $records += Get-RootRecords -Root $derivedRoot -Vault $vault -Scope 'Derived' -SelectedHashMode $HashMode
    $records += Get-RootRecords -Root $wikiRoot -Vault $vault -Scope 'WikiProtected' -SelectedHashMode $HashMode -ExcludedRelativePaths $allowed
    $records = @($records | Sort-Object Path)

    $allowedBefore = @()
    foreach ($path in $allowed) {
        $full = Join-Path $vault $path.Replace('/', '\')
        if (Test-Path -LiteralPath $full -PathType Leaf) {
            $file = Get-Item -LiteralPath $full -Force
            $allowedBefore += [pscustomobject]@{
                Path = $path
                Length = [int64]$file.Length
                SHA256 = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash
            }
        }
    }

    $manifest = [ordered]@{
        SchemaVersion = 'obsidian-lint-repair-boundary/v2'
        VaultRoot = $vault
        CreatedAtUtc = [DateTime]::UtcNow.ToString('o')
        HashMode = $HashMode
        RequireLogAppend = [bool]$RequireLogAppend
        AllowedWikiPaths = $allowed
        AllowedCreatedWikiDirectories = $createdDirectories
        AllowedRemovedWikiDirectories = $removedDirectories
        AllowedContentParentDirectories = $contentParents
        Directories = $directories
        AllowedWikiBefore = $allowedBefore
        LogBeforeBase64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($logPath))
        Files = $records
    }
    $manifestDirectory = Split-Path -Parent $manifestFull
    if (-not (Test-Path -LiteralPath $manifestDirectory -PathType Container)) {
        throw "Manifest parent directory does not exist: $manifestDirectory"
    }
    $bytes = [Text.Encoding]::UTF8.GetBytes(($manifest | ConvertTo-Json -Depth 10))
    $stream = [IO.File]::Open($manifestFull, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try { $stream.Write($bytes, 0, $bytes.Length) }
    finally { $stream.Dispose() }

    [ordered]@{
        Mode = 'Snapshot'
        Pass = $true
        ManifestPath = $manifestFull
        HashMode = $HashMode
        Strength = if ($HashMode -eq 'All') { 'cryptographic' } else { 'high-confidence' }
        RequireLogAppend = [bool]$RequireLogAppend
        ProtectedFileCount = $records.Count
        AllowedWikiPaths = $allowed
    } | ConvertTo-Json -Depth 8
    exit 0
}

if (-not (Test-Path -LiteralPath $manifestFull -PathType Leaf)) {
    throw "Manifest does not exist: $manifestFull"
}
$manifest = Get-Content -LiteralPath $manifestFull -Raw -Encoding UTF8 | ConvertFrom-Json
if ($manifest.SchemaVersion -ne 'obsidian-lint-repair-boundary/v2') {
    throw "Unsupported manifest schema: $($manifest.SchemaVersion). Rebuild a v2 snapshot before mutation; old snapshots lack governance/directory protection."
}
if (-not ([IO.Path]::GetFullPath([string]$manifest.VaultRoot)).Equals(
    [IO.Path]::GetFullPath($vault),
    [StringComparison]::OrdinalIgnoreCase
)) {
    throw 'Manifest VaultRoot does not match the requested vault.'
}

$allowed = @($manifest.AllowedWikiPaths)
$currentRecords = @(Get-GovernanceRecord -Vault $vault)
$currentRecords += Get-RootRecords -Root $rawRoot -Vault $vault -Scope 'Raw' -SelectedHashMode $manifest.HashMode
$currentRecords += Get-RootRecords -Root $derivedRoot -Vault $vault -Scope 'Derived' -SelectedHashMode $manifest.HashMode
$currentRecords += Get-RootRecords -Root $wikiRoot -Vault $vault -Scope 'WikiProtected' -SelectedHashMode $manifest.HashMode -ExcludedRelativePaths $allowed
$currentRecords = @($currentRecords | Sort-Object Path)

$comparison = Compare-RecordSets -Before @($manifest.Files) -After $currentRecords
$rawChanges = @(
    @($comparison.Added) + @($comparison.Removed) + @($comparison.Changed.Path) |
        Where-Object { $_ -like 'raw/*' }
)
$derivedChanges = @(
    @($comparison.Added) + @($comparison.Removed) + @($comparison.Changed.Path) |
        Where-Object { $_ -like 'derived/*' }
)
$unexpectedWikiChanges = @(
    @($comparison.Added) + @($comparison.Removed) + @($comparison.Changed.Path) |
        Where-Object { $_ -like 'wiki/*' }
)

$governanceChanges = @(@($comparison.Added) + @($comparison.Removed) + @($comparison.Changed.Path) | Where-Object { $_ -eq 'AGENTS.md' })
$currentDirectories = @(Get-VaultDirectories -Vault $vault)
$addedDirectories = @($currentDirectories | Where-Object { $_ -notin @($manifest.Directories) })
$removedDirectories = @($manifest.Directories | Where-Object { $_ -notin $currentDirectories })
$allowedAdditions = @($manifest.AllowedCreatedWikiDirectories) + @($manifest.AllowedContentParentDirectories)
$unexpectedDirectoryChanges = @($addedDirectories | Where-Object { $_ -notin $allowedAdditions }) + @($removedDirectories | Where-Object { $_ -notin @($manifest.AllowedRemovedWikiDirectories) })
$incompleteDirectoryActions = @(@($manifest.AllowedCreatedWikiDirectories) | Where-Object { $_ -notin $currentDirectories }) + @(@($manifest.AllowedRemovedWikiDirectories) | Where-Object { $_ -in $currentDirectories })

$logBefore = [Convert]::FromBase64String([string]$manifest.LogBeforeBase64)
$logAfter = [IO.File]::ReadAllBytes($logPath)
$logPrefixPass = Test-BytePrefix -Before $logBefore -After $logAfter
$logAppendOccurred = $logAfter.Length -gt $logBefore.Length
$logAppendOnlyPass = $logPrefixPass -and (
    -not [bool]$manifest.RequireLogAppend -or $logAppendOccurred
)
$allowedStatus = Get-AllowedStatus -Paths $allowed -Vault $vault -BeforeRecords @($manifest.AllowedWikiBefore)

$rawPass = $rawChanges.Count -eq 0
$derivedPass = $derivedChanges.Count -eq 0
$wikiScopePass = $unexpectedWikiChanges.Count -eq 0
$indexExists = Test-Path -LiteralPath $indexPath -PathType Leaf
$governancePass = $governanceChanges.Count -eq 0
$directoryScopePass = $unexpectedDirectoryChanges.Count -eq 0
$directoryActionsPass = $incompleteDirectoryActions.Count -eq 0
$pass = $rawPass -and $derivedPass -and $wikiScopePass -and $indexExists -and $logAppendOnlyPass -and $governancePass -and $directoryScopePass -and $directoryActionsPass

[ordered]@{
    Mode = 'Verify'
    Pass = $pass
    ManifestPath = $manifestFull
    HashMode = [string]$manifest.HashMode
    Strength = if ($manifest.HashMode -eq 'All') { 'cryptographic' } else { 'high-confidence' }
    RequireLogAppend = [bool]$manifest.RequireLogAppend
    RawPass = $rawPass
    DerivedPass = $derivedPass
    WikiScopePass = $wikiScopePass
    GovernancePass = $governancePass
    DirectoryScopePass = $directoryScopePass
    DirectoryActionsPass = $directoryActionsPass
    GovernanceChanges = $governanceChanges
    AddedDirectories = $addedDirectories
    RemovedDirectories = $removedDirectories
    UnexpectedDirectoryChanges = $unexpectedDirectoryChanges
    IncompleteDirectoryActions = $incompleteDirectoryActions
    IndexExists = $indexExists
    LogPrefixPass = $logPrefixPass
    LogAppendOccurred = $logAppendOccurred
    LogAppendOnlyPass = $logAppendOnlyPass
    Added = @($comparison.Added)
    Removed = @($comparison.Removed)
    Changed = @($comparison.Changed)
    RenamedCandidates = @($comparison.RenamedCandidates)
    UnexpectedWikiChanges = $unexpectedWikiChanges
    AllowedWikiStatus = $allowedStatus
} | ConvertTo-Json -Depth 10

if (-not $pass) {
    exit 2
}

}
catch {
    [ordered]@{ Mode = $Mode; Pass = $false; Error = $_.Exception.Message } | ConvertTo-Json -Depth 5
    exit 2
}

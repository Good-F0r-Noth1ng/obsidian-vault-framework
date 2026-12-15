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
        $childFull.StartsWith($parentFull + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)
}

function Get-VaultRelativePath {
    param(
        [Parameter(Mandatory)] [string]$FullPath,
        [Parameter(Mandatory)] [string]$Vault
    )

    $full = [IO.Path]::GetFullPath($FullPath)
    $vaultFull = [IO.Path]::GetFullPath($Vault).TrimEnd('\', '/')
    $vaultPrefix = $vaultFull + [IO.Path]::DirectorySeparatorChar
    if (-not $full.StartsWith($vaultPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Path escapes the vault: $full"
    }
    return $full.Substring($vaultPrefix.Length).Replace('\', '/')
}

function ConvertTo-AllowedWikiPath {
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Vault,
        [Parameter(Mandatory)] [string]$WikiRoot
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        throw 'AllowedWikiPaths cannot contain an empty path.'
    }
    if ([IO.Path]::IsPathRooted($Path)) {
        throw "Allowed Wiki path must be vault-relative: $Path"
    }
    if ($Path.IndexOfAny([char[]]'*?[]') -ge 0) {
        throw "Allowed Wiki path cannot contain wildcards: $Path"
    }

    $normalizedInput = $Path.Replace('/', [IO.Path]::DirectorySeparatorChar).Replace('\', [IO.Path]::DirectorySeparatorChar)
    $candidate = [IO.Path]::GetFullPath((Join-Path $Vault $normalizedInput))
    if (-not (Test-PathInside -Child $candidate -Parent $WikiRoot) -or
        $candidate.Equals([IO.Path]::GetFullPath($WikiRoot), [StringComparison]::OrdinalIgnoreCase)) {
        throw "Allowed Wiki path must identify a file under wiki/: $Path"
    }
    if ((Test-Path -LiteralPath $candidate) -and (Get-Item -LiteralPath $candidate -Force).PSIsContainer) {
        throw "Allowed Wiki path must identify a file, not a directory: $Path"
    }
    return Get-VaultRelativePath -FullPath $candidate -Vault $Vault
}

function Get-FileRecord {
    param(
        [Parameter(Mandatory)] [IO.FileInfo]$File,
        [Parameter(Mandatory)] [string]$Vault,
        [Parameter(Mandatory)] [string]$Scope,
        [Parameter(Mandatory)] [string]$SelectedHashMode
    )

    $criticalExtensions = @(
        '.md', '.json', '.pdf', '.slx', '.mdl', '.docx', '.pptx', '.ppt',
        '.txt', '.csv', '.tsv', '.yaml', '.yml', '.m', '.mat', '.sldd'
    )
    $shouldHash = $SelectedHashMode -eq 'All' -or $criticalExtensions -contains $File.Extension.ToLowerInvariant()
    $hash = if ($shouldHash) { (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash } else { $null }

    return [pscustomobject]@{
        Path = Get-VaultRelativePath -FullPath $File.FullName -Vault $Vault
        Scope = $Scope
        Length = [int64]$File.Length
        SHA256 = $hash
    }
}

function Get-RootRecords {
    param(
        [Parameter(Mandatory)] [string]$Root,
        [Parameter(Mandatory)] [string]$Vault,
        [Parameter(Mandatory)] [string]$Scope,
        [Parameter(Mandatory)] [string]$SelectedHashMode,
        [Collections.Generic.HashSet[string]]$ExcludedRelativePaths
    )

    if (-not (Test-Path -LiteralPath $Root -PathType Container)) {
        return @()
    }

    $records = foreach ($file in @(Get-ChildItem -LiteralPath $Root -Recurse -File -Force | Sort-Object FullName)) {
        $relative = Get-VaultRelativePath -FullPath $file.FullName -Vault $Vault
        if ($ExcludedRelativePaths -and $ExcludedRelativePaths.Contains($relative)) {
            continue
        }
        Get-FileRecord -File $file -Vault $Vault -Scope $Scope -SelectedHashMode $SelectedHashMode
    }
    return @($records)
}

function Get-RootDirectories {
    param(
        [Parameter(Mandatory)] [string]$Root,
        [Parameter(Mandatory)] [string]$Vault
    )

    if (-not (Test-Path -LiteralPath $Root -PathType Container)) {
        return @()
    }

    return @(
        Get-ChildItem -LiteralPath $Root -Recurse -Directory -Force |
            ForEach-Object { Get-VaultRelativePath -FullPath $_.FullName -Vault $Vault } |
            Sort-Object -Unique
    )
}

function Get-AllowedWikiDirectories {
    param(
        [Parameter(Mandatory)] [string[]]$Paths,
        [Parameter(Mandatory)] [string]$Vault,
        [Parameter(Mandatory)] [string]$WikiRoot
    )

    $directories = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $wikiFull = [IO.Path]::GetFullPath($WikiRoot).TrimEnd('\', '/')
    foreach ($relative in $Paths) {
        $fileFull = [IO.Path]::GetFullPath((Join-Path $Vault $relative.Replace('/', [IO.Path]::DirectorySeparatorChar)))
        $parent = [IO.DirectoryInfo]::new((Split-Path -Parent $fileFull))
        while ($parent -and
            (Test-PathInside -Child $parent.FullName -Parent $wikiFull) -and
            -not $parent.FullName.TrimEnd('\', '/').Equals($wikiFull, [StringComparison]::OrdinalIgnoreCase)) {
            [void]$directories.Add((Get-VaultRelativePath -FullPath $parent.FullName -Vault $Vault))
            $parent = $parent.Parent
        }
    }
    return @($directories | Sort-Object)
}

function Get-AllowedWikiStatus {
    param(
        [Parameter(Mandatory)] [string[]]$Paths,
        [Parameter(Mandatory)] [string]$Vault,
        [object[]]$BeforeRecords
    )

    $beforeByPath = [Collections.Generic.Dictionary[string, object]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($record in @($BeforeRecords)) {
        $beforeByPath[$record.Path] = $record
    }

    $status = foreach ($relative in $Paths) {
        $full = Join-Path $Vault $relative.Replace('/', [IO.Path]::DirectorySeparatorChar)
        $before = if ($beforeByPath.ContainsKey($relative)) { $beforeByPath[$relative] } else { $null }
        if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
            [pscustomobject]@{
                Path = $relative
                Exists = $false
                State = if ($before) { 'Deleted' } else { 'Missing' }
                Length = $null
                SHA256 = $null
            }
            continue
        }

        $item = Get-Item -LiteralPath $full -Force
        $hash = (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash
        $state = if (-not $before) {
            'Created'
        }
        elseif ([int64]$before.Length -ne [int64]$item.Length -or $before.SHA256 -ne $hash) {
            'Modified'
        }
        else {
            'Unchanged'
        }
        [pscustomobject]@{
            Path = $relative
            Exists = $true
            State = $state
            Length = [int64]$item.Length
            SHA256 = $hash
        }
    }
    return @($status)
}

function Test-BytePrefix {
    param(
        [Parameter(Mandatory)] [byte[]]$Before,
        [Parameter(Mandatory)] [byte[]]$After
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

function Compare-RecordSets {
    param(
        [Parameter(Mandatory)] [object[]]$Before,
        [Parameter(Mandatory)] [object[]]$After
    )

    $beforeByPath = [Collections.Generic.Dictionary[string, object]]::new([StringComparer]::OrdinalIgnoreCase)
    $afterByPath = [Collections.Generic.Dictionary[string, object]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($record in $Before) { $beforeByPath[$record.Path] = $record }
    foreach ($record in $After) { $afterByPath[$record.Path] = $record }

    $added = @($afterByPath.Keys | Where-Object { -not $beforeByPath.ContainsKey($_) } | Sort-Object)
    $removed = @($beforeByPath.Keys | Where-Object { -not $afterByPath.ContainsKey($_) } | Sort-Object)
    $changed = foreach ($path in @($beforeByPath.Keys | Where-Object { $afterByPath.ContainsKey($_) } | Sort-Object)) {
        $beforeRecord = $beforeByPath[$path]
        $afterRecord = $afterByPath[$path]
        $hashChanged = $beforeRecord.SHA256 -and $afterRecord.SHA256 -and $beforeRecord.SHA256 -ne $afterRecord.SHA256
        if ([int64]$beforeRecord.Length -ne [int64]$afterRecord.Length -or $hashChanged) {
            [pscustomobject]@{
                Path = $path
                Scope = $beforeRecord.Scope
                BeforeLength = [int64]$beforeRecord.Length
                AfterLength = [int64]$afterRecord.Length
                BeforeSHA256 = $beforeRecord.SHA256
                AfterSHA256 = $afterRecord.SHA256
            }
        }
    }
    $changed = @($changed)

    $renamedCandidates = foreach ($removedPath in $removed) {
        $removedRecord = $beforeByPath[$removedPath]
        if (-not $removedRecord.SHA256) { continue }
        foreach ($addedPath in $added) {
            $addedRecord = $afterByPath[$addedPath]
            if ($addedRecord.SHA256 -and $removedRecord.SHA256 -eq $addedRecord.SHA256) {
                [pscustomobject]@{
                    From = $removedPath
                    To = $addedPath
                    SHA256 = $removedRecord.SHA256
                }
            }
        }
    }

    return [pscustomobject]@{
        Added = $added
        Removed = $removed
        Changed = $changed
        RenamedCandidates = @($renamedCandidates)
        BeforeByPath = $beforeByPath
        AfterByPath = $afterByPath
    }
}

$vault = (Resolve-Path -LiteralPath $VaultRoot).Path
$rawRoot = Join-Path $vault 'raw'
$derivedRoot = Join-Path $vault 'derived'
$wikiRoot = Join-Path $vault 'wiki'
$indexPath = Join-Path $wikiRoot 'index.md'
$logPath = Join-Path $wikiRoot 'log.md'
$agentsPath = Join-Path $vault 'AGENTS.md'

$manifestFull = [IO.Path]::GetFullPath($ManifestPath)
foreach ($protectedRoot in @($rawRoot, $derivedRoot, $wikiRoot)) {
    if (Test-PathInside -Child $manifestFull -Parent $protectedRoot) {
        throw 'ManifestPath must stay outside raw/, derived/, and wiki/.'
    }
}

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
    foreach ($requiredRoot in @($rawRoot, $derivedRoot, $wikiRoot)) {
        if (-not (Test-Path -LiteralPath $requiredRoot -PathType Container)) {
            throw "Required vault layer is missing: $requiredRoot"
        }
    }
    foreach ($requiredFile in @($indexPath, $logPath, $agentsPath)) {
        if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
            throw "Required Wiki control file is missing: $requiredFile"
        }
    }
    if (-not $AllowedWikiPaths -or $AllowedWikiPaths.Count -eq 0) {
        throw 'Snapshot mode requires exact -AllowedWikiPaths values.'
    }

    $allowed = @($AllowedWikiPaths | ForEach-Object {
        ConvertTo-AllowedWikiPath -Path $_ -Vault $vault -WikiRoot $wikiRoot
    } | Sort-Object -Unique)
    $allowedSet = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($path in $allowed) { [void]$allowedSet.Add($path) }
    if (-not $allowedSet.Contains('wiki/log.md')) {
        throw 'AllowedWikiPaths must include wiki/log.md'
    }
    $allowedWikiDirectories = @(Get-AllowedWikiDirectories -Paths $allowed -Vault $vault -WikiRoot $wikiRoot)

    $records = @()
    $records += Get-FileRecord -File (Get-Item -LiteralPath $agentsPath -Force) -Vault $vault -Scope 'Governance' -SelectedHashMode $HashMode
    $records += Get-RootRecords -Root $rawRoot -Vault $vault -Scope 'Raw' -SelectedHashMode $HashMode
    $records += Get-RootRecords -Root $derivedRoot -Vault $vault -Scope 'Derived' -SelectedHashMode $HashMode
    $records += Get-RootRecords -Root $wikiRoot -Vault $vault -Scope 'WikiProtected' -SelectedHashMode $HashMode -ExcludedRelativePaths $allowedSet
    $records = @($records | Sort-Object Path)
    $directories = @(
        @(Get-RootDirectories -Root $rawRoot -Vault $vault) +
        @(Get-RootDirectories -Root $derivedRoot -Vault $vault) +
        @(Get-RootDirectories -Root $wikiRoot -Vault $vault) |
            Sort-Object -Unique
    )

    $allowedBefore = foreach ($relative in $allowed) {
        $full = Join-Path $vault $relative.Replace('/', [IO.Path]::DirectorySeparatorChar)
        if (Test-Path -LiteralPath $full -PathType Leaf) {
            $file = Get-Item -LiteralPath $full -Force
            [pscustomobject]@{
                Path = $relative
                Length = [int64]$file.Length
                SHA256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
            }
        }
    }
    $logBeforeBytes = [IO.File]::ReadAllBytes($logPath)

    $manifestDirectory = Split-Path -Parent $manifestFull
    if (-not (Test-Path -LiteralPath $manifestDirectory -PathType Container)) {
        [void][IO.Directory]::CreateDirectory($manifestDirectory)
    }
    $manifest = [ordered]@{
        SchemaVersion = 3
        CreatedAt = (Get-Date).ToString('o')
        VaultRoot = $vault
        HashMode = $HashMode
        RequireLogAppend = [bool]$RequireLogAppend
        AllowedWikiPaths = $allowed
        AllowedWikiDirectories = $allowedWikiDirectories
        LayerExists = [ordered]@{
            Raw = $true
            Derived = $true
            Wiki = $true
        }
        Files = $records
        Directories = $directories
        AllowedWikiBefore = @($allowedBefore)
        LogBeforeBase64 = [Convert]::ToBase64String($logBeforeBytes)
    }
    $bytes = [Text.Encoding]::UTF8.GetBytes(($manifest | ConvertTo-Json -Depth 8))
    $stream = [IO.File]::Open($manifestFull, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try { $stream.Write($bytes, 0, $bytes.Length) }
    finally { $stream.Dispose() }

    [pscustomobject]@{
        Mode = 'Snapshot'
        Pass = $true
        ManifestPath = $manifestFull
        HashMode = $HashMode
        Strength = if ($HashMode -eq 'All') { 'cryptographic' } else { 'high-confidence' }
        RequireLogAppend = [bool]$RequireLogAppend
        ProtectedFileCount = $records.Count
        ProtectedTotalBytes = ($records | Measure-Object Length -Sum).Sum
        AllowedWikiPaths = $allowed
        AllowedWikiDirectories = $allowedWikiDirectories
        ProtectedDirectoryCount = $directories.Count
    } | ConvertTo-Json -Depth 6
    return
}

if (-not (Test-Path -LiteralPath $manifestFull -PathType Leaf)) {
    throw "Manifest does not exist: $manifestFull"
}

$manifest = Get-Content -Raw -LiteralPath $manifestFull -Encoding UTF8 | ConvertFrom-Json
if ($manifest.SchemaVersion -ne 3) {
    throw "Unsupported manifest schema: $($manifest.SchemaVersion)"
}
if (-not ([IO.Path]::GetFullPath($manifest.VaultRoot).Equals($vault, [StringComparison]::OrdinalIgnoreCase))) {
    throw 'Manifest vault does not match -VaultRoot.'
}

$allowed = @($manifest.AllowedWikiPaths)
$allowedSet = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($path in $allowed) { [void]$allowedSet.Add([string]$path) }
$allowedWikiDirectorySet = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($path in @($manifest.AllowedWikiDirectories)) { [void]$allowedWikiDirectorySet.Add([string]$path) }

$currentRecords = @()
$currentRecords += if (Test-Path -LiteralPath $agentsPath -PathType Leaf) {
    Get-FileRecord -File (Get-Item -LiteralPath $agentsPath -Force) -Vault $vault -Scope 'Governance' -SelectedHashMode $manifest.HashMode
}
$currentRecords += Get-RootRecords -Root $rawRoot -Vault $vault -Scope 'Raw' -SelectedHashMode $manifest.HashMode
$currentRecords += Get-RootRecords -Root $derivedRoot -Vault $vault -Scope 'Derived' -SelectedHashMode $manifest.HashMode
$currentRecords += Get-RootRecords -Root $wikiRoot -Vault $vault -Scope 'WikiProtected' -SelectedHashMode $manifest.HashMode -ExcludedRelativePaths $allowedSet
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
$governanceChanges = @(
    @($comparison.Added) + @($comparison.Removed) + @($comparison.Changed.Path) |
        Where-Object { $_ -eq 'AGENTS.md' }
)

$currentDirectories = @(
    @(Get-RootDirectories -Root $rawRoot -Vault $vault) +
    @(Get-RootDirectories -Root $derivedRoot -Vault $vault) +
    @(Get-RootDirectories -Root $wikiRoot -Vault $vault) |
        Sort-Object -Unique
)
$beforeDirectorySet = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$currentDirectorySet = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($path in @($manifest.Directories)) { [void]$beforeDirectorySet.Add([string]$path) }
foreach ($path in $currentDirectories) { [void]$currentDirectorySet.Add([string]$path) }
$addedDirectories = @($currentDirectorySet | Where-Object { -not $beforeDirectorySet.Contains($_) } | Sort-Object)
$removedDirectories = @($beforeDirectorySet | Where-Object { -not $currentDirectorySet.Contains($_) } | Sort-Object)
$unexpectedAddedDirectories = @(
    $addedDirectories | Where-Object {
        $_ -like 'raw/*' -or
        $_ -like 'derived/*' -or
        ($_ -like 'wiki/*' -and -not $allowedWikiDirectorySet.Contains($_))
    }
)
$unexpectedDirectoryChanges = @($unexpectedAddedDirectories + $removedDirectories | Sort-Object -Unique)

$allowedStatus = Get-AllowedWikiStatus -Paths $allowed -Vault $vault -BeforeRecords @($manifest.AllowedWikiBefore)
$logBeforeBytes = [Convert]::FromBase64String([string]$manifest.LogBeforeBase64)
$logAfterBytes = if (Test-Path -LiteralPath $logPath -PathType Leaf) {
    [IO.File]::ReadAllBytes($logPath)
}
else {
    [byte[]]@()
}
$logPrefixPass = Test-BytePrefix -Before $logBeforeBytes -After $logAfterBytes
$logAppendOccurred = $logAfterBytes.Length -gt $logBeforeBytes.Length
$logAppendOnlyPass = $logPrefixPass -and (-not [bool]$manifest.RequireLogAppend -or $logAppendOccurred)

$rawPass = (Test-Path -LiteralPath $rawRoot -PathType Container) -and $rawChanges.Count -eq 0
$derivedPass = (Test-Path -LiteralPath $derivedRoot -PathType Container) -and $derivedChanges.Count -eq 0
$wikiScopePass = (Test-Path -LiteralPath $wikiRoot -PathType Container) -and $unexpectedWikiChanges.Count -eq 0
$governancePass = (Test-Path -LiteralPath $agentsPath -PathType Leaf) -and $governanceChanges.Count -eq 0
$directoryScopePass = $unexpectedDirectoryChanges.Count -eq 0
$indexExists = Test-Path -LiteralPath $indexPath -PathType Leaf
$pass = $rawPass -and $derivedPass -and $wikiScopePass -and $governancePass -and $directoryScopePass -and $indexExists -and $logAppendOnlyPass

$result = [ordered]@{
    Mode = 'Verify'
    Pass = $pass
    ManifestPath = $manifestFull
    HashMode = $manifest.HashMode
    Strength = if ($manifest.HashMode -eq 'All') { 'cryptographic' } else { 'high-confidence' }
    RequireLogAppend = [bool]$manifest.RequireLogAppend
    RawPass = $rawPass
    DerivedPass = $derivedPass
    WikiScopePass = $wikiScopePass
    GovernancePass = $governancePass
    DirectoryScopePass = $directoryScopePass
    IndexExists = $indexExists
    LogPrefixPass = $logPrefixPass
    LogAppendOccurred = $logAppendOccurred
    LogAppendOnlyPass = $logAppendOnlyPass
    BeforeProtectedFileCount = @($manifest.Files).Count
    AfterProtectedFileCount = $currentRecords.Count
    Added = @($comparison.Added)
    Removed = @($comparison.Removed)
    Changed = @($comparison.Changed)
    RenamedCandidates = @($comparison.RenamedCandidates)
    UnexpectedWikiChanges = $unexpectedWikiChanges
    GovernanceChanges = $governanceChanges
    AddedDirectories = $addedDirectories
    RemovedDirectories = $removedDirectories
    UnexpectedDirectoryChanges = $unexpectedDirectoryChanges
    AllowedWikiStatus = $allowedStatus
}
$result | ConvertTo-Json -Depth 8
if (-not $pass) { exit 2 }

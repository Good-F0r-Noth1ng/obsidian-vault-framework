[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$verifier = Join-Path $PSScriptRoot 'verify-write-boundaries.ps1'
$utf8 = [Text.UTF8Encoding]::new($false)
$temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\', '/')
$name = 'obsidian-ingest-test-' + [guid]::NewGuid().ToString('N')
$root = Join-Path $temp $name

function Assert-BoundaryTest([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw "$case failed: $Message" }
}

$cases = @(
    'T01-note-only', 'T02-index-edit', 'T03-same-length', 'T04-newlines',
    'T05-index-authorized', 'T06-index-deleted', 'T07-child-index',
    'T08-log-omitted', 'T09-log-rewritten', 'T10a-other-page',
    'T10b-raw', 'T10c-derived', 'T11-existing', 'T12-governance', 'T13-中文路径'
)

$null = New-Item -ItemType Directory -Path $root
try {
    foreach ($case in $cases) {
        $vault = Join-Path $root $case
        foreach ($dir in 'raw', 'derived', 'wiki/notes') {
            [void][IO.Directory]::CreateDirectory((Join-Path $vault $dir))
        }
        $index = Join-Path $vault 'wiki/index.md'
        $log = Join-Path $vault 'wiki/log.md'
        foreach ($file in 'AGENTS.md', 'wiki/log.md', 'wiki/other.md', 'wiki/notes/index.md', 'raw/file.txt', 'derived/file.md') {
            [IO.File]::WriteAllText((Join-Path $vault $file), "original`n", $utf8)
        }
        [IO.File]::WriteAllText($index, "# Index`n", $utf8)

        $allowed = @('wiki/notes/new.md')
        if ($case -ne 'T08-log-omitted') { $allowed += 'wiki/log.md' }
        if ($case -in 'T05-index-authorized', 'T06-index-deleted') { $allowed += 'wiki/index.md' }
        if ($case -eq 'T07-child-index') { $allowed += 'wiki/notes/index.md' }

        $manifest = Join-Path $root "$case.json"
        if ($case -eq 'T13-中文路径') {
            $allowed[0] = 'wiki/notes/实验记录.md'
            [IO.File]::WriteAllText((Join-Path $vault 'raw/原始资料.txt'), '资料', $utf8)
        }
        if ($case -in 'T11-existing', 'T12-governance') {
            if ($case -eq 'T11-existing') { [IO.File]::WriteAllText($manifest, 'existing snapshot', $utf8) }
            else { $manifest = Join-Path $vault 'AGENTS.md' }
            $hash = (Get-FileHash -LiteralPath $manifest).Hash
            $rejected = $false
            try { $null = & $verifier -Mode Snapshot -VaultRoot $vault -ManifestPath $manifest -AllowedWikiPaths $allowed }
            catch { $rejected = $true }
            Assert-BoundaryTest ($rejected -and (Get-FileHash -LiteralPath $manifest).Hash -eq $hash) 'Snapshot overwrote an existing file'
            Write-Output "PASS $case"
            continue
        }
        $argsForGuard = @{ VaultRoot = $vault; ManifestPath = $manifest }
        try {
            $snapshot = & $verifier @argsForGuard -Mode Snapshot -AllowedWikiPaths $allowed -HashMode All -RequireLogAppend | ConvertFrom-Json
        } catch {
            if ($case -ne 'T08-log-omitted' -or $_.Exception.Message -ne 'AllowedWikiPaths must include wiki/log.md') { throw }
            Assert-BoundaryTest (-not (Test-Path -LiteralPath $manifest)) 'Rejected snapshot wrote a manifest'
            Write-Output "PASS $case"
            continue
        }
        Assert-BoundaryTest ($snapshot.Pass -and $case -ne 'T08-log-omitted') 'Unexpected snapshot result'
        $baseline = [IO.File]::ReadAllText($manifest) | ConvertFrom-Json
        $protected = @($baseline.Files | Where-Object { $_.Scope -eq 'WikiProtected' })
        Assert-BoundaryTest (('wiki/index.md' -in $protected.Path) -eq ('wiki/index.md' -notin $allowed)) 'Wrong index protection'

        [IO.File]::WriteAllText((Join-Path $vault $allowed[0]), "# New`n", $utf8)
        [IO.File]::AppendAllText($log, "entry`n", $utf8)
        switch ($case) {
            'T02-index-edit'       { [IO.File]::AppendAllText($index, "unexpected`n", $utf8) }
            'T03-same-length'      { [IO.File]::WriteAllText($index, "# Other`n", $utf8) }
            'T04-newlines'         { [IO.File]::WriteAllText($index, "# Index`r`n", $utf8) }
            'T05-index-authorized' { [IO.File]::AppendAllText($index, "[[notes/new]]`n", $utf8) }
            'T06-index-deleted'    { Remove-Item -LiteralPath $index }
            'T07-child-index'      { [IO.File]::AppendAllText((Join-Path $vault 'wiki/notes/index.md'), "[[new]]`n", $utf8) }
            'T09-log-rewritten'    { [IO.File]::WriteAllText($log, "replaced`nentry`n", $utf8) }
            'T10a-other-page'      { [IO.File]::AppendAllText((Join-Path $vault 'wiki/other.md'), 'x', $utf8) }
            'T10b-raw'             { [IO.File]::AppendAllText((Join-Path $vault 'raw/file.txt'), 'x', $utf8) }
            'T10c-derived'         { [IO.File]::AppendAllText((Join-Path $vault 'derived/file.md'), 'x', $utf8) }
        }

        $LASTEXITCODE = 0
        $json = & $verifier @argsForGuard -Mode Verify
        $code = $LASTEXITCODE
        $result = $json | ConvertFrom-Json
        $shouldPass = $case -in 'T01-note-only', 'T05-index-authorized', 'T07-child-index', 'T13-中文路径'
        $expectedCode = if ($shouldPass) { 0 } else { 2 }
        Assert-BoundaryTest ($code -eq $expectedCode -and $result.Pass -eq $shouldPass) "Exit $code, $json"
        $modified = @($result.AllowedWikiStatus | Where-Object State -eq 'Modified').Path
        switch ($case) {
            { $_ -in 'T02-index-edit', 'T03-same-length', 'T04-newlines' } {
                Assert-BoundaryTest (-not $result.WikiScopePass -and 'wiki/index.md' -in $result.UnexpectedWikiChanges) 'Index drift missed'
            }
            'T05-index-authorized' { Assert-BoundaryTest ('wiki/index.md' -in $modified) 'Index edit missing' }
            'T06-index-deleted'    { Assert-BoundaryTest ($result.IndexExists -eq $false) 'Index deletion missed' }
            'T07-child-index'      { Assert-BoundaryTest ('wiki/notes/index.md' -in $modified) 'Child index edit missing' }
            'T09-log-rewritten'    { Assert-BoundaryTest ($result.LogPrefixPass -eq $false) 'Log rewrite missed' }
            'T10a-other-page'      { Assert-BoundaryTest ('wiki/other.md' -in $result.UnexpectedWikiChanges) 'Other edit missed' }
            'T10b-raw'             { Assert-BoundaryTest ($result.RawPass -eq $false) 'Raw edit missed' }
            'T13-中文路径'         { Assert-BoundaryTest ('wiki/notes/实验记录.md' -in $result.AllowedWikiStatus.Path) 'Chinese path did not round trip' }
            'T10c-derived'         { Assert-BoundaryTest ($result.DerivedPass -eq $false) 'Derived edit missed' }
        }
        Write-Output "PASS $case"
    }
    Write-Output "Passed $($cases.Count) cases on PowerShell $($PSVersionTable.PSVersion)"
} finally {
    $resolved = (Resolve-Path -LiteralPath $root).ProviderPath
    if ((Split-Path -Parent $resolved) -ne $temp -or (Split-Path -Leaf $resolved) -ne $name) {
        throw "Unexpected test directory: $resolved"
    }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}

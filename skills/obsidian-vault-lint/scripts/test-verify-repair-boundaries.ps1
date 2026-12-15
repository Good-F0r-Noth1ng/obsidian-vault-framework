[CmdletBinding()]
param()

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "ASSERTION FAILED: $Message" }
}

function New-Fixture {
    param([string]$Container)
    $vault = Join-Path $Container 'vault'
    foreach ($relative in @('raw', 'derived', 'wiki')) {
        [void](New-Item -ItemType Directory -Path (Join-Path $vault $relative) -Force)
    }
    $encoding = New-Object Text.UTF8Encoding($false)
    [IO.File]::WriteAllText((Join-Path $vault 'AGENTS.md'), "# Rules`n", $encoding)
    [IO.File]::WriteAllText((Join-Path $vault 'raw\source.txt'), "raw-one`n", $encoding)
    [IO.File]::WriteAllText((Join-Path $vault 'derived\readable.md'), "derived-one`n", $encoding)
    [IO.File]::WriteAllText((Join-Path $vault 'wiki\index.md'), "# Index`n`n- [[page]]`n", $encoding)
    [IO.File]::WriteAllText((Join-Path $vault 'wiki\log.md'), "# Log`n", $encoding)
    [IO.File]::WriteAllText((Join-Path $vault 'wiki\page.md'), "# Page`n", $encoding)
    return $vault
}

function Invoke-Guard {
    param(
        [string]$Engine, [string]$Verifier, [string]$Mode, [string]$Vault, [string]$Manifest,
        [string[]]$AllowedFiles = @('wiki/log.md'),
        [string[]]$CreatedDirectories = @(), [string[]]$RemovedDirectories = @(),
        [switch]$RequireLogAppend
    )
    $quote = { param([string]$Value) "'" + $Value.Replace("'", "''") + "'" }
    $command = '[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false); & ' + (& $quote $Verifier) + ' -Mode ' + $Mode + ' -VaultRoot ' + (& $quote $Vault) + ' -ManifestPath ' + (& $quote $Manifest)
    if ($Mode -eq 'Snapshot') {
        $fileArgs = '@(' + (($AllowedFiles | ForEach-Object { & $quote $_ }) -join ',') + ')'
        $command += ' -AllowedWikiPaths ' + $fileArgs + ' -HashMode All'
        if ($null -ne $CreatedDirectories -and $CreatedDirectories.Count -gt 0) { $command += ' -AllowedCreatedWikiDirectories @(' + (($CreatedDirectories | ForEach-Object { & $quote $_ }) -join ',') + ')' }
        if ($null -ne $RemovedDirectories -and $RemovedDirectories.Count -gt 0) { $command += ' -AllowedRemovedWikiDirectories @(' + (($RemovedDirectories | ForEach-Object { & $quote $_ }) -join ',') + ')' }
        if ($RequireLogAppend) { $command += ' -RequireLogAppend' }
    }
    $command += '; exit $LASTEXITCODE'
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    $output = & $Engine -NoLogo -NoProfile -ExecutionPolicy Bypass -EncodedCommand $encoded 2>&1
    $exitCode = $LASTEXITCODE
    $text = @($output | ForEach-Object { [string]$_ }) -join "`n"
    try { $result = $text | ConvertFrom-Json } catch { throw "Invalid verifier JSON under $Engine (exit $exitCode): $text" }
    return [pscustomobject]@{ ExitCode = $exitCode; Result = $result }
}

function New-Scenario {
    param([string]$Base, [string]$Name)
    $container = Join-Path $Base $Name
    [void](New-Item -ItemType Directory -Path $container -Force)
    return [pscustomobject]@{
        Vault = New-Fixture -Container $container
        Manifest = Join-Path $container 'manifest.json'
    }
}

$verifier = Join-Path $PSScriptRoot 'verify-repair-boundaries.ps1'
$engines = @(@('powershell.exe', 'pwsh.exe') | ForEach-Object {
    $command = Get-Command $_ -ErrorAction SilentlyContinue
    if ($null -ne $command) { $command.Source }
} | Sort-Object -Unique)
Assert-True ($engines.Count -gt 0) 'No PowerShell engine is available for boundary tests.'

$tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\', '/')
$testRoot = Join-Path $tempBase ("obsidian-lint-boundary-test-" + [Guid]::NewGuid().ToString('N'))
$utf8NoBom = New-Object Text.UTF8Encoding($false)

try {
    [void](New-Item -ItemType Directory -Path $testRoot)

    foreach ($engine in $engines) {
        $engineName = [IO.Path]::GetFileNameWithoutExtension($engine)

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-unchanged"
        Assert-True ((Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest).ExitCode -eq 0) "Snapshot failed under $engine."
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 0 -and [bool]$verified.Result.Pass) "Unchanged tree failed under $engine."

        foreach ($target in @($scenario.Manifest, (Join-Path $scenario.Vault 'AGENTS.md'))) {
            $before = (Get-FileHash -LiteralPath $target).Hash
            $rejected = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $target
            Assert-True ($rejected.ExitCode -eq 2 -and !$rejected.Result.Pass) "Existing manifest or governance path accepted under $engine."
            Assert-True ((Get-FileHash -LiteralPath $target).Hash -eq $before) "Protected file overwritten under $engine."
        }

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-time"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest)
        $rawPath = Join-Path $scenario.Vault 'raw\source.txt'
        $rawItem = Get-Item -LiteralPath $rawPath
        $rawItem.LastWriteTimeUtc = $rawItem.LastWriteTimeUtc.AddMinutes(1)
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 2 -and -not [bool]$verified.Result.Pass) "Timestamp-only change was not rejected under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-hash"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest)
        $rawPath = Join-Path $scenario.Vault 'raw\source.txt'
        $originalTime = (Get-Item -LiteralPath $rawPath).LastWriteTimeUtc
        [IO.File]::WriteAllText($rawPath, "raw-two`n", $utf8NoBom)
        (Get-Item -LiteralPath $rawPath).LastWriteTimeUtc = $originalTime
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 2 -and @($verified.Result.Changed | Where-Object { $_.Path -eq 'raw/source.txt' }).Count -eq 1) "Equal-length hash change was not rejected under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-add"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest)
        [IO.File]::WriteAllText((Join-Path $scenario.Vault 'derived\unexpected.md'), "unexpected`n", $utf8NoBom)
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 2 -and 'derived/unexpected.md' -in @($verified.Result.Added)) "Out-of-scope add was not rejected under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-delete"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest)
        Remove-Item -LiteralPath (Join-Path $scenario.Vault 'raw\source.txt') -Force
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 2 -and 'raw/source.txt' -in @($verified.Result.Removed)) "Out-of-scope delete was not rejected under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-log-append"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest -RequireLogAppend)
        [IO.File]::AppendAllText((Join-Path $scenario.Vault 'wiki\log.md'), "- appended`n", $utf8NoBom)
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 0 -and [bool]$verified.Result.LogAppendOnlyPass) "Valid log append failed under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-log-rewrite"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest -RequireLogAppend)
        [IO.File]::WriteAllText((Join-Path $scenario.Vault 'wiki\log.md'), "# Changed log`n- appended`n", $utf8NoBom)
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 2 -and -not [bool]$verified.Result.LogPrefixPass) "Historical log rewrite was not rejected under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-governance"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest)
        [IO.File]::WriteAllText((Join-Path $scenario.Vault 'AGENTS.md'), "# Unexpected governance edit`n", $utf8NoBom)
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 2 -and -not $verified.Result.GovernancePass) "Governance mutation was not rejected under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-directory-add"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest)
        [void](New-Item -ItemType Directory -Path (Join-Path $scenario.Vault 'wiki/unexpected-empty'))
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 2 -and -not $verified.Result.DirectoryScopePass) "Unapproved empty directory was not rejected under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-directory-create"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest -CreatedDirectories @('wiki/文献','wiki/综合'))
        foreach ($relative in @('wiki/文献','wiki/综合')) { [void](New-Item -ItemType Directory -Path (Join-Path $scenario.Vault $relative)) }
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 0 -and $verified.Result.DirectoryScopePass -and $verified.Result.DirectoryActionsPass) "Approved directory creation failed under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-directory-incomplete"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest -CreatedDirectories @('wiki/planned'))
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 2 -and -not $verified.Result.DirectoryActionsPass) "Unfinished directory action was not detected under $engine."

        foreach ($isApproved in @($false,$true)) {
            $scenario = New-Scenario -Base $testRoot -Name "$engineName-directory-remove-$isApproved"
            $emptyPath = Join-Path $scenario.Vault 'wiki/empty'
            [void](New-Item -ItemType Directory -Path $emptyPath)
            $removeArgs = @(); if ($isApproved) { $removeArgs = @('wiki/empty') }
            [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest -RemovedDirectories $removeArgs)
            # This is a verified empty synthetic path strictly inside this scenario's vault.
            Assert-True ([IO.Path]::GetFullPath($emptyPath).StartsWith([IO.Path]::GetFullPath($scenario.Vault) + [IO.Path]::DirectorySeparatorChar)) 'Unsafe test directory target.'
            [IO.Directory]::Delete($emptyPath)
            $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
            Assert-True (($verified.ExitCode -eq 0) -eq $isApproved) "Directory removal authorization mismatch under $engine."
        }

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-content-parent"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest -AllowedFiles @('wiki/log.md','wiki/文献/new.md'))
        [void](New-Item -ItemType Directory -Path (Join-Path $scenario.Vault 'wiki/文献'))
        [IO.File]::WriteAllText((Join-Path $scenario.Vault 'wiki/文献/new.md'), "# Content`n", $utf8NoBom)
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 0 -and $verified.Result.DirectoryScopePass) "Approved content parent was rejected under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-directory-escape"
        $invalid = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest -CreatedDirectories @('raw/unauthorized')
        Assert-True ($invalid.ExitCode -eq 2 -and -not $invalid.Result.Pass) "Source-layer directory action was accepted under $engine."

        $scenario = New-Scenario -Base $testRoot -Name "$engineName-old-manifest"
        [void](Invoke-Guard -Engine $engine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest)
        $legacy = [IO.File]::ReadAllText($scenario.Manifest).Replace('obsidian-lint-repair-boundary/v2','obsidian-lint-repair-boundary/v1')
        [IO.File]::WriteAllText($scenario.Manifest, $legacy, $utf8NoBom)
        $verified = Invoke-Guard -Engine $engine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
        Assert-True ($verified.ExitCode -eq 2 -and $verified.Result.Error -match 'Rebuild') "Old manifest did not require rebuilding under $engine."

    }

    if ($engines.Count -gt 1) {
        for ($i = 0; $i -lt $engines.Count; $i++) {
            $snapshotEngine = $engines[$i]
            $verifyEngine = $engines[($i + 1) % $engines.Count]
            $scenario = New-Scenario -Base $testRoot -Name "cross-$i"
            $snap = Invoke-Guard -Engine $snapshotEngine -Verifier $verifier -Mode Snapshot -Vault $scenario.Vault -Manifest $scenario.Manifest
            $verified = Invoke-Guard -Engine $verifyEngine -Verifier $verifier -Mode Verify -Vault $scenario.Vault -Manifest $scenario.Manifest
            Assert-True ($snap.ExitCode -eq 0 -and $verified.ExitCode -eq 0 -and [bool]$verified.Result.Pass) "Cross-engine snapshot/verify failed: $snapshotEngine -> $verifyEngine."
        }
    }

    Write-Output "PASS: repair-boundary tests passed under $($engines.Count) engine(s), including cross-engine v2 manifests, governance, directory actions, old-manifest rejection, file hashes and append-only logs."
}
finally {
    $resolvedTestRoot = [IO.Path]::GetFullPath($testRoot)
    if ($resolvedTestRoot.StartsWith($tempBase + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -and
        [IO.Path]::GetFileName($resolvedTestRoot).StartsWith('obsidian-lint-boundary-test-', [StringComparison]::Ordinal)) {
        if (Test-Path -LiteralPath $resolvedTestRoot) { Remove-Item -LiteralPath $resolvedTestRoot -Recurse -Force }
    }
}

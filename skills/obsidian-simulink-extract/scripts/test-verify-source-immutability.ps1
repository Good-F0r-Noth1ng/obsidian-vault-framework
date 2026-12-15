#requires -Version 7.5
# Isolated file fixtures only. No model is loaded or executed.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$verify = Join-Path $PSScriptRoot 'verify-source-immutability.ps1'
$root = [IO.Directory]::CreateTempSubdirectory('obsidian-model-test-').FullName
$vault = Join-Path $root 'vault'
$script:passed = 0

function Assert-Result($Condition, $Name) {
    if (-not $Condition) { throw "Failed: $Name" }
    $script:passed++
}

function Assert-Rejected([scriptblock]$Action, [string]$Pattern) {
    try { $null = & $Action }
    catch {
        if ($_.Exception.Message -notmatch $Pattern) { throw }
        $script:passed++
        return
    }
    throw "Expected rejection: $Pattern"
}

function New-FixtureFile($RelativePath, $Text) {
    $path = Join-Path $vault $RelativePath
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
    [IO.File]::WriteAllText($path, $Text)
    return $path
}

try {
    $project = 'raw/实验项目/[A] 反激/仿真'
    $model = New-FixtureFile "$project/control.slx" 'model'
    $dict = New-FixtureFile "$project/参数.sldd" 'abcd'
    $init = New-FixtureFile "$project/init.m" 'x=1'
    $data = New-FixtureFile "$project/params.mat" 'data'
    $doc = New-FixtureFile 'raw/说明文档/配套.docx' 'ref'
    $outside = New-FixtureFile 'derived/control.slx' 'outside'
    $other = New-FixtureFile "$project/other.m" 'extra'
    $files = @($model, $dict, $init, $data, $doc)
    $argsForTest = @{ VaultRoot = $vault; ManifestPath = Join-Path $root 'baseline.json' }
    $snap = & $verify @argsForTest -Mode Snapshot -SourcePaths $files | ConvertFrom-Json
    Assert-Result ($snap.Pass -and $snap.SourceFileCount -eq 5) 'project with dependencies and reference'
    $ok = & $verify @argsForTest -Mode Verify -SourcePaths $files | ConvertFrom-Json
    Assert-Result ($ok.Pass -and $ok.Changed.Count -eq 0) 'unchanged round trip'
    [IO.File]::AppendAllText($other, 'unrelated')
    $ok = & $verify @argsForTest -Mode Verify | ConvertFrom-Json
    Assert-Result $ok.Pass 'unlisted sibling and original Verify interface'

    $twin = New-FixtureFile 'raw/仿真模型/control.slx' 'model'
    $legacy = New-FixtureFile 'raw/其他项目/control.mdl' 'legacy'
    $separate = @{ VaultRoot = $vault; ManifestPath = Join-Path $root 'paths.json' }
    $paths = @("$project/control.slx", $twin, $legacy, $twin)
    $identities = & $verify @separate -Mode Snapshot -SourcePaths $paths | ConvertFrom-Json
    Assert-Result ($identities.SourceFileCount -eq 3) 'deduplicate exact paths only'
    $ok = & $verify @separate -Mode Verify -SourcePaths $paths | ConvertFrom-Json
    Assert-Result $ok.Pass 'same content at separate paths and arbitrary raw category'
    Assert-Rejected { & $verify @argsForTest -Mode Verify -SourcePaths (@($twin) + $files[1..4]) } 'do not match'
    Assert-Rejected { & $verify @argsForTest -Mode Verify -SourcePaths $model } 'do not match'

    # Isolate hash detection by restoring the timestamp after an equal-length edit.
    $mtime = [IO.File]::GetLastWriteTimeUtc($dict)
    [IO.File]::WriteAllText($dict, 'dcba')
    [IO.File]::SetLastWriteTimeUtc($dict, $mtime)
    $bad = & $verify @argsForTest -Mode Verify -SourcePaths $files | ConvertFrom-Json
    Assert-Result ($LASTEXITCODE -eq 2 -and !$bad.Pass -and $bad.Changed.Count -eq 1 -and
        $bad.Changed[0].Path -eq "$project/参数.sldd" -and
        $bad.Changed[0].BeforeSHA256 -ne $bad.Changed[0].AfterSHA256) 'dictionary hash only'
    [IO.File]::AppendAllText($twin, 'changed')
    $bad = & $verify @separate -Mode Verify | ConvertFrom-Json
    Assert-Result (!$bad.Pass -and $bad.Changed.Count -eq 1 -and
        $bad.Changed[0].Path -eq 'raw/仿真模型/control.slx') 'only modified namesake'
    Rename-Item -LiteralPath $init -NewName 'init-away.m'
    $bad = & $verify @argsForTest -Mode Verify -SourcePaths $files | ConvertFrom-Json
    Assert-Result (!$bad.Pass -and $bad.Missing -contains "$project/init.m") 'missing dependency'

    $reject = @{ VaultRoot = $vault; ManifestPath = Join-Path $root 'rejected.json' }
    Assert-Rejected { & $verify @reject -Mode Snapshot -SourcePaths @() } 'empty'
    Assert-Rejected { & $verify @reject -Mode Snapshot -SourcePaths $dict } 'selected'
    Assert-Rejected { & $verify @reject -Mode Snapshot -SourcePaths $outside } 'inside raw'
    Assert-Rejected { & $verify @reject -Mode Snapshot -SourcePaths 'raw/../derived/control.slx' } 'Invalid source'
    Assert-Rejected { & $verify @reject -Mode Snapshot -SourcePaths @($model, $project) } 'must be a file'
    Assert-Rejected { & $verify -VaultRoot $vault -Mode Snapshot -SourcePaths $model -ManifestPath "$vault/raw/new.json" } 'outside raw'
    $baseline = Get-Content -LiteralPath $argsForTest.ManifestPath -Raw | ConvertFrom-Json -DateKind String
    $baseline.Files[0].Path = 'raw/../derived/control.slx'
    [IO.File]::WriteAllText($reject.ManifestPath, ($baseline | ConvertTo-Json -Depth 8))
    Assert-Rejected { & $verify @reject -Mode Verify } 'Invalid source'
    $baseline.Files = @()
    [IO.File]::WriteAllText($reject.ManifestPath, ($baseline | ConvertTo-Json -Depth 8))
    Assert-Rejected { & $verify @reject -Mode Verify } 'Empty source baseline'
    Write-Output "PASS: $script:passed model source checks."
}
finally {
    $resolved = (Resolve-Path -LiteralPath $root).ProviderPath
    $temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\', '/')
    if ($resolved -ne $root -or (Split-Path -Parent $resolved) -ne $temp -or
        (Split-Path -Leaf $resolved) -notlike 'obsidian-model-test-*' -or
        ((Get-Item -LiteralPath $resolved -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Unexpected fixture directory: $resolved"
    }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
exit 0

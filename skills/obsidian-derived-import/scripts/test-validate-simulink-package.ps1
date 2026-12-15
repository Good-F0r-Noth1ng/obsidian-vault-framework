[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$validator = Join-Path $PSScriptRoot 'validate-simulink-package.ps1'
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ("obsidian-simulink-contract-{0}" -f [guid]::NewGuid())
$vault = Join-Path $testRoot 'vault'
$rawDirectory = Join-Path $vault 'raw\仿真模型'
$packages = Join-Path $testRoot 'packages'

function Assert-Equal {
    param($Actual, $Expected, [string]$Message)
    if ($Actual -ne $Expected) {
        throw "$Message Expected='$Expected' Actual='$Actual'"
    }
}

function New-TestPackage {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Metadata,
        [switch]$OmitFull
    )

    $path = Join-Path $packages $Name
    New-Item -ItemType Directory -Path $path -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $path 'metadata.md'), $Metadata, [Text.UTF8Encoding]::new($false))
    foreach ($file in @('model_overview.md', 'dependencies.md', 'checks.md')) {
        [IO.File]::WriteAllText((Join-Path $path $file), "# $file", [Text.UTF8Encoding]::new($false))
    }
    if (-not $OmitFull) {
        [IO.File]::WriteAllText((Join-Path $path 'full.md'), '# full', [Text.UTF8Encoding]::new($false))
    }
    return $path
}

function Invoke-Case {
    param([string]$Name, [string]$Metadata, [string]$ExpectedContent, [string]$ExpectedComputed, [switch]$OmitFull)
    $path = New-TestPackage -Name $Name -Metadata $Metadata -OmitFull:$OmitFull
    $result = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
    Assert-Equal $result.ContentStatus $ExpectedContent "$Name content status."
    Assert-Equal $result.ComputedStatus $ExpectedComputed "$Name computed status."
}

try {
    New-Item -ItemType Directory -Path $rawDirectory -Force | Out-Null
    New-Item -ItemType Directory -Path $packages -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $rawDirectory 'example.slx'), 'source', [Text.UTF8Encoding]::new($false))

    $valid = @'
---
artifact_type: simulink-model
schema_version: obsidian-simulink-package/v1
package_status: complete
source_path: raw/仿真模型/example.slx
source_file: example.slx
processing_depth: []
screenshots_requested: []
simulation_requested: false
simulation_executed: false
simulation_status: not-requested
required_files:
  - metadata.md
  - model_overview.md
  - full.md
  - dependencies.md
  - checks.md
conditional_artifacts: {}
artifact_status: {}
missing_files: []
known_issues: []
---
'@

    Invoke-Case 'valid' $valid 'complete' 'complete'
    Invoke-Case 'missing-source-field' ($valid -replace '(?m)^source_path:.*\r?\n', '') 'contract-mismatch' 'contract-mismatch'
    Invoke-Case 'source-file-mismatch' ($valid -replace 'source_file: example\.slx', 'source_file: other.slx') 'contract-mismatch' 'contract-mismatch'
    $invalidTuple = $valid -replace 'simulation_requested: false', 'simulation_requested: true'
    $invalidTuple = $invalidTuple -replace 'simulation_status: not-requested', 'simulation_status: passed'
    Invoke-Case 'invalid-simulation-tuple' $invalidTuple 'contract-mismatch' 'contract-mismatch'
    Invoke-Case 'missing-required' ($valid -replace 'package_status: complete', 'package_status: incomplete') 'incomplete' 'incomplete' -OmitFull
    Invoke-Case 'declared-status-mismatch' ($valid -replace 'package_status: complete', 'package_status: degraded') 'complete' 'contract-mismatch'

    $inline = $valid -replace '(?ms)^required_files:.*?^conditional_artifacts:', 'required_files: ["metadata.md","model_overview.md","full.md","dependencies.md","checks.md"]
conditional_artifacts:'
    $inline = $inline.Replace('conditional_artifacts: {}', 'conditional_artifacts: {"code_analysis.md":"analysis","images/a.png":"screenshot"}')
    $inline = $inline.Replace('artifact_status: {}', 'artifact_status: {"code_analysis.md":"skipped","images/a.png":"generated"}')
    $body = "$inline" + [Environment]::NewLine + 'code_analysis.md：跳过。未发现直接引用的外部 MATLAB 文件。'
    $path = New-TestPackage 'inline' $body
    $missing = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
    Assert-Equal $missing.ContentStatus 'incomplete' 'Missing generated file must be incomplete.'
    Assert-Equal $missing.ComputedStatus 'contract-mismatch' 'Incorrect declaration was not detected.'
    Assert-Equal $missing.GeneratedFilesMissing[0] 'images/a.png' 'Inline map silently dropped an artifact.'
    Assert-Equal $missing.BlockImport $true 'Missing generated artifact accepted.'
    $null = New-Item -ItemType Directory -Path (Join-Path $path 'images')
    [IO.File]::WriteAllText((Join-Path $path 'images/a.png'), 'fixture')
    $ok = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
    Assert-Equal $ok.ComputedStatus 'complete' 'Inline package.'
    Assert-Equal $ok.CheckedArtifacts.Count 2 'Both conditional files must be checked.'
    Assert-Equal $ok.BlockImport $false 'Chinese body explanation rejected.'

    $unrelated = $body.Replace('code_analysis.md：', 'other.md：')
    $path = New-TestPackage 'unrelated' ($unrelated.Replace('"images/a.png":"generated"', '"images/a.png":"skipped"'))
    $pending = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
    Assert-Equal $pending.PendingVerification.Count 2 'Unrelated reasons must not explain an artifact.'
    Assert-Equal $pending.ComputedStatus 'complete' 'Reason uncertainty changed the structural status.'
    Assert-Equal $pending.BlockImport $true 'Unresolved evidence must pause import.'

    $path = New-TestPackage 'legacy-status' ($valid -replace '(?m)^package_status:.*\r?\n','')
    $legacy = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
    Assert-Equal $legacy.Findings.Count 1 'Missing status duplicated.'
    Assert-Equal $legacy.Findings[0].rule_id 'SIM-CONTRACT-FIELD-MISSING' 'Wrong legacy diagnosis.'

    $shot = $inline.Replace('code_analysis.md','dependency_facts.json').Replace('"skipped"','"generated"').Replace('"images/a.png":"generated"', '"images/a.png":"skipped"')
    $path = New-TestPackage 'legacy-screenshot' $shot
    $facts = Join-Path $path 'dependency_facts.json'
    $evidence = '{"screenshots":[{"path":"images/a.png","status":"skipped","reason":"mask initialization risk"}]}'
    [IO.File]::WriteAllText($facts, $evidence)
    $checked = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
    Assert-Equal $checked.BlockImport $false 'Matching screenshot record was ignored.'
    [IO.File]::WriteAllText($facts, $evidence.Replace('a.png','b.png'))
    $checked = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
    Assert-Equal $checked.PendingVerification.Count 1 'Wrong screenshot record accepted.'

    foreach ($case in @('unknown','duplicate','malformed')) {
        $meta = switch ($case) {
            unknown { $valid.Replace('package/v1','package/v99') }
            duplicate { $valid.Replace('known_issues: []', "artifact_status: {}`nknown_issues: []") }
            malformed { $valid.Replace('artifact_status: {}','artifact_status: {"a":') }
        }
        $path = New-TestPackage $case $meta
        $r = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
        Assert-Equal $r.BlockImport $true "$case was not blocked."
        Assert-Equal $r.ComputedStatus $null "$case fabricated a result."
        Assert-Equal $r.PendingVerification.Count 1 "$case must request verification."
    }
    Invoke-Case 'invalid-map' ($valid.Replace('artifact_status: {}','artifact_status: []')) 'contract-mismatch' 'contract-mismatch'
    Invoke-Case 'escape' ($valid.Replace('raw/仿真模型/example.slx','raw/../example.slx')) 'contract-mismatch' 'contract-mismatch'
    Invoke-Case 'generated-incomplete' ($body.Replace('package_status: complete','package_status: incomplete').Replace('missing_files: []','missing_files: ["images/a.png"]')) 'incomplete' 'incomplete'

    $single = $valid.Replace('conditional_artifacts: {}', 'conditional_artifacts: {"code_analysis.md":"analysis"}').Replace('artifact_status: {}', 'artifact_status: {"code_analysis.md":"skipped"}')
    $path = New-TestPackage 'table' $single
    [IO.File]::WriteAllText((Join-Path $path 'checks.md'), '| code_analysis.md | skipped | 无外部脚本 |')
    $r = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
    Assert-Equal $r.BlockImport $false 'Exact artifact row in checks.md was not accepted.'
    [IO.File]::WriteAllText((Join-Path $path 'checks.md'), 'code_analysis.md and other.md skipped because no external source was found.')
    $r = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
    Assert-Equal $r.PendingVerification.Count 1 'Ambiguous explanation accepted.'
    $blocked = $valid.Replace('simulation_requested: false','simulation_requested: true').Replace('not-requested','blocked').Replace('known_issues: []','known_issues: ["preflight blocked"]')
    Invoke-Case 'blocked-no-run' $blocked 'complete' 'complete'
    $cases = 21
    foreach ($status in 'passed', 'failed') {
        $executed = $valid.Replace('simulation_requested: false','simulation_requested: true').Replace('simulation_executed: false','simulation_executed: true').Replace('not-requested',$status)
        foreach ($kind in 'undeclared','skipped','absent','empty','directory','present') {
            $meta = $executed
            if ($kind -ne 'undeclared') {
                $state = if ($kind -eq 'skipped') { 'skipped' } else { 'generated' }
                $meta = $meta.Replace('conditional_artifacts: {}','conditional_artifacts: {run_report.md: execution}').Replace('artifact_status: {}',"artifact_status: {run_report.md: $state}")
            }
            $path = New-TestPackage "$status-$kind" $meta
            $report = Join-Path $path 'run_report.md'
            switch ($kind) {
                'empty'     { [IO.File]::WriteAllText($report, '') }
                'directory' {
                    [void][IO.Directory]::CreateDirectory($report)
                    [IO.File]::WriteAllText((Join-Path $report 'nested.txt'), 'fixture')
                }
                'present'   { [IO.File]::WriteAllText($report, "Synthetic run: $status") }
            }
            $r = & $validator -PackagePath $path -VaultRoot $vault | ConvertFrom-Json
            $expected = if ($kind -eq 'present') { 'complete' } elseif ($kind -in 'undeclared','skipped') { 'contract-mismatch' } else { 'incomplete' }
            Assert-Equal $r.ContentStatus $expected "$status-$kind report status."
            Assert-Equal $r.BlockImport ($kind -ne 'present') "$status-$kind import gate."
            $cases++
        }
    }
    [pscustomobject]@{ Pass = $true; Cases = $cases } | ConvertTo-Json
}
finally {
    if (Test-Path -LiteralPath $testRoot) {
        $resolvedTestRoot = [IO.Path]::GetFullPath($testRoot).TrimEnd('\', '/')
        $resolvedTemp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\', '/')
        if (-not $resolvedTestRoot.StartsWith($resolvedTemp + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -or
            [IO.Path]::GetFileName($resolvedTestRoot) -notlike 'obsidian-simulink-contract-*') {
            throw "Refusing to remove unexpected test path: $resolvedTestRoot"
        }
        Remove-Item -LiteralPath $resolvedTestRoot -Recurse -Force
    }
}

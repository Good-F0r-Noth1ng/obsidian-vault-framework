[CmdletBinding()]
param()

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "ASSERTION FAILED: $Message" }
}

function Get-TreeHash {
    param([string]$Root)
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $builder = New-Object Text.StringBuilder
        foreach ($file in @(Get-ChildItem -LiteralPath $Root -File -Recurse | Sort-Object FullName)) {
            $relative = $file.FullName.Substring($Root.TrimEnd('\', '/').Length + 1).Replace('\', '/')
            $bytes = [IO.File]::ReadAllBytes($file.FullName)
            $hash = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant()
            [void]$builder.Append($relative).Append('|').Append($file.Length).Append('|').Append($hash).Append("`n")
        }
        $manifestBytes = [Text.Encoding]::UTF8.GetBytes($builder.ToString())
        return [BitConverter]::ToString($sha.ComputeHash($manifestBytes)).Replace('-', '').ToLowerInvariant()
    }
    finally {
        $sha.Dispose()
    }
}

function Invoke-Scanner {
    param([string]$Engine, [string]$Scanner, [string]$Root)
    $output = & $Engine -NoLogo -NoProfile -ExecutionPolicy Bypass -File $Scanner -VaultRoot $Root -Scope Full -Compact 2>&1
    $exitCode = $LASTEXITCODE
    $text = @($output | ForEach-Object { [string]$_ }) -join "`n"
    if ($exitCode -ne 0) { throw "Scanner exited with $exitCode`: $text" }
    return $text
}


function Invoke-SelectedScanner {
    param([string]$Engine, [string]$Scanner, [string]$Root, [string[]]$Paths, [string]$SelectedScope = 'Wiki')
    $quote = { param([string]$Value) "'" + $Value.Replace("'", "''") + "'" }
    $pathArgs = '@(' + (($Paths | ForEach-Object { & $quote $_ }) -join ',') + ')'
    $command = '[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false); & ' + (& $quote $Scanner) + ' -VaultRoot ' + (& $quote $Root) + ' -Scope ' + $SelectedScope + ' -WikiPaths ' + $pathArgs + ' -Compact'
    $command += '; exit $LASTEXITCODE'
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    $output = & $Engine -NoLogo -NoProfile -ExecutionPolicy Bypass -EncodedCommand $encoded 2>&1
    $code = $LASTEXITCODE
    $json = @($output | ForEach-Object { [string]$_ }) -join "`n"
    return [pscustomobject]@{ ExitCode = $code; Result = ($json | ConvertFrom-Json) }
}

$skillRoot = Split-Path -Parent $PSScriptRoot
$scanner = Join-Path $PSScriptRoot 'scan-vault-structure.ps1'
$fixturePath = Join-Path $skillRoot 'tests\fixtures\cases.json'
$fixture = Get-Content -LiteralPath $fixturePath -Raw -Encoding UTF8 | ConvertFrom-Json
$tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\', '/')
$tempRoot = Join-Path $tempBase ("obsidian-vault-lint-fixture-" + [Guid]::NewGuid().ToString('N'))
$engines = @(@('powershell.exe', 'pwsh.exe') | ForEach-Object {
    $command = Get-Command $_ -ErrorAction SilentlyContinue
    if ($null -ne $command) { $command.Source }
} | Sort-Object -Unique)
Assert-True ($engines.Count -gt 0) 'No PowerShell engine is available for scanner tests.'

try {
    [void](New-Item -ItemType Directory -Path $tempRoot)
    foreach ($relative in $fixture.directories) {
        [void](New-Item -ItemType Directory -Path (Join-Path $tempRoot ([string]$relative)) -Force)
    }
    $utf8NoBom = New-Object Text.UTF8Encoding($false)
    foreach ($entry in $fixture.files) {
        $target = Join-Path $tempRoot ([string]$entry.path)
        [void](New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force)
        $content = [string]$entry.content
        if ($entry.path -like '*/complete/metadata.md') {
            $content = $content.Replace('artifact_type: simulink-model', "'artifact_type': 'simulink-model' # quoted")
        }
        if ($entry.path -like '*/degraded/metadata.md') {
            $content = $content.Replace('artifact_type: simulink-model', '"artifact_type": "simulink-model"')
        }
        [IO.File]::WriteAllText($target, $content, $utf8NoBom)
    }
    $samples = @{
        body = "---`ntitle: demo`n---`nartifact_type: simulink-model"
        example = "# Example`n``````yaml`ngenerated_by: obsidian-simulink-extract`n``````"
        unclosed = "---`nartifact_type: simulink-model`n"
        generator = "---`n`"generated_by`": 'obsidian-simulink-extract'`nschema_version: example/v99`n---"
    }
    foreach ($key in $samples.Keys) {
        $folder = Join-Path $tempRoot "derived/仿真模型/$key"
        [void][IO.Directory]::CreateDirectory($folder)
        [IO.File]::WriteAllText((Join-Path $folder 'metadata.md'), $samples[$key].Replace("`n","`r`n"), $utf8NoBom)
    }

    foreach ($engine in $engines) {
        $before = Get-TreeHash $tempRoot
        $json1 = Invoke-Scanner -Engine $engine -Scanner $scanner -Root $tempRoot
        $after = Get-TreeHash $tempRoot
        Assert-True ($before -eq $after) "The scanner changed the fixture tree under $engine."

        $json2 = Invoke-Scanner -Engine $engine -Scanner $scanner -Root $tempRoot
        Assert-True ($json1 -eq $json2) "Compact JSON output is not deterministic under $engine."
        $result = $json1 | ConvertFrom-Json

        Assert-True ($result.schema_version -eq 'obsidian-vault-lint-scan/v1') "Unexpected scan schema under $engine."
        Assert-True ($result.scan_status -eq 'completed') "Scan did not complete under $engine."
        Assert-True ([int]$result.counts.simulink_packages -eq (1 + [int]$fixture.expected.simulink_package_count)) "Unexpected Simulink package count under $engine."

        $scanned = @($result.simulink_packages.items | ForEach-Object { $_.path })
        Assert-True ($scanned -contains 'derived/仿真模型/generator') "Quoted generator missed under $engine."
        Assert-True (-not ($scanned -match '/(example|body|unclosed)$')) "Body or incomplete header triggered validation under $engine."
        $uncertain = @($result.findings | Where-Object { $_.rule_id -eq 'SIM-DECLARATION-UNCERTAIN' })
        Assert-True ($uncertain.Count -eq 1 -and $uncertain[0].finding_type -eq 'pending_verification' -and $uncertain[0].path -like '*/unclosed/metadata.md') "Ambiguous header detection failed under $engine."
        $rules = @($result.findings | ForEach-Object { $_.rule_id })
        foreach ($expectedRule in $fixture.expected.present_rules) {
            Assert-True ([string]$expectedRule -in $rules) "Expected rule was not reported under $engine`: $expectedRule"
        }
        $evidenceText = @($result.findings | ForEach-Object { $_.evidence }) -join "`n"
        foreach ($term in $fixture.expected.forbidden_evidence_terms) {
            Assert-True ($evidenceText.IndexOf([string]$term, [StringComparison]::OrdinalIgnoreCase) -lt 0) "Code example was scanned as a link under $engine`: $term"
        }

        foreach ($property in $fixture.expected.package_statuses.PSObject.Properties) {
            $suffix = '/derived/仿真模型/' + $property.Name
            $package = @($result.simulink_packages.items | Where-Object { ('/' + $_.path).EndsWith($suffix, [StringComparison]::OrdinalIgnoreCase) })
            Assert-True ($package.Count -eq 1) "Package result not found under $engine`: $($property.Name)"
            Assert-True ($package[0].computed_package_status -eq [string]$property.Value) "Unexpected computed status under $engine for $($property.Name)."
        }

        Assert-True (@($result.links.broken_page_links | Where-Object { $_.target -eq 'MissingPage' }).Count -eq 1) "Missing page fixture was not detected exactly once under $engine."
        Assert-True (@($result.links.ambiguous_page_links | Where-Object { $_.target -eq 'Dup' }).Count -eq 1) "Ambiguous page fixture was not detected under $engine."
        Assert-True (@($result.links.broken_heading_links | Where-Object { $_.target -in @('TopicB#Missing Heading', '#Missing Local') }).Count -eq 2) "Missing heading targets were not detected under $engine."
        Assert-True (@($result.links.broken_block_links | Where-Object { $_.target -in @('TopicB#^missing-block', '#^missing-local') }).Count -eq 2) "Missing block targets were not detected under $engine."
        Assert-True (@($result.links.broken_heading_links | Where-Object { $_.target -in @('TopicB#Heading', '#Local Heading', 'MissingPage#Missing Heading') }).Count -eq 0) "Valid or page-missing anchors produced duplicate heading findings under $engine."
        Assert-True (@($result.links.broken_block_links | Where-Object { $_.target -in @('TopicB#^block', '#^local-block') }).Count -eq 0) "Valid block targets were reported broken under $engine."
        Assert-True (@($result.links.unverified_anchor_links | Where-Object { $_.target -eq 'TopicB#Parent#Child' }).Count -eq 1) "Complex heading anchor was not marked unverified under $engine."
        Assert-True (@($result.links.broken_resources | Where-Object { $_.target -eq 'TopicB' }).Count -eq 0) "Page embed was classified as a resource under $engine."
        Assert-True ('log.md' -notin @($result.structure.unreachable_formal_pages)) "wiki/log.md must be excluded from formal unreachable pages under $engine."
        Assert-True (@($result.findings | Where-Object { $_.path -eq 'wiki/log.md' }).Count -eq 0) "Historical log references triggered findings under $engine."
        Assert-True ('log.md' -in $result.structure.reachable_from_index -and 'Unreachable.md' -in $result.structure.unreachable_formal_pages) "Links to the log must resolve without extending navigation through it under $engine."
        Assert-True ('SourceLinks.md' -in $result.structure.low_connectivity_candidates) "Historical log links affected incoming counts under $engine."

        Assert-True (@($result.findings | Where-Object { $_.rule_id -eq 'STRUCT-RAW-TOP-LEVEL-UNMAPPED' }).Count -eq 0) "Optional derived absence was treated as a defect under $engine."
        Assert-True ($result.counts.defects + $result.counts.pending_verification -eq $result.counts.findings) "Finding classifications do not sum under $engine."
        foreach ($name in @('body-reason', 'known-reason')) {
            Assert-True (@($result.findings | Where-Object { $_.rule_id -eq 'SIM-ARTIFACT-REASON-UNVERIFIED' -and $_.path.EndsWith('/' + $name) }).Count -eq 0) "A documented skip reason was not recognized: $name under $engine."
        }
        foreach ($name in @($fixture.expected.pending_reason_packages)) {
            $pending = @($result.findings | Where-Object { $_.rule_id -eq 'SIM-ARTIFACT-REASON-UNVERIFIED' -and $_.path.EndsWith('/' + $name) })
            Assert-True ($pending.Count -eq 1 -and $pending[0].finding_type -eq 'pending_verification') "Unrecognized reason was not classified as pending: $name under $engine."
            Assert-True (@($result.findings | Where-Object { $_.rule_id -eq 'SIM-PACKAGE-STATUS-MISMATCH' -and $_.path.EndsWith('/' + $name) }).Count -eq 0) "Reason uncertainty became a false integrity mismatch: $name under $engine."
        }
        $scopeHashBefore = Get-TreeHash -Root $tempRoot
        # Source wikilinks may omit .md. Images, explicit extensions and inline paths stay literal.
        $sourceLinks = Invoke-SelectedScanner -Engine $engine -Scanner $scanner -Root $tempRoot -Paths @('wiki/SourceLinks.md')
        $links = $sourceLinks.Result.links
        Assert-True ($sourceLinks.ExitCode -eq 0 -and $sourceLinks.Result.counts.resource_references -eq 15) "Source references were skipped or misclassified under $engine."
        $missing = @($links.missing_source_paths | ForEach-Object { $_.target } | Sort-Object)
        $expectedMissing = @('derived/A.pdf/missing', 'derived/A.pdf/image.png', 'derived/A.pdf/image', 'derived/A.pdf/literal', 'derived/%2e%2e/%2e%2e/') | Sort-Object
        Assert-True (($missing -join '|') -eq ($expectedMissing -join '|')) "Unexpected missing sources under $engine`: $missing"
        $ambiguous = @($links.ambiguous_resources | ForEach-Object { $_.target } | Sort-Object)
        Assert-True (($ambiguous -join '|') -eq 'derived/A.pdf/both%20names|derived/A.pdf/dual') "Unexpected ambiguous sources under $engine`: $ambiguous"
        Assert-True ($sourceLinks.Result.counts.findings -eq 7) "Unexpected additional source link findings under $engine."

        $selected = Invoke-SelectedScanner -Engine $engine -Scanner $scanner -Root $tempRoot -Paths @('wiki/文献','wiki/综合')
        Assert-True ($selected.ExitCode -eq 0 -and $selected.Result.counts.wiki_markdown_files -eq 2) "Joint scope did not select two files under $engine."
        Assert-True ($selected.Result.counts.findings -eq 0 -and $selected.Result.counts.page_links -eq 2) "Context defects leaked into selected results under $engine."
        Assert-True (@($selected.Result.selection.context_paths).Count -gt 0 -and $selected.Result.counts.context_wiki_files -gt 0) "Structural context was not disclosed under $engine."
        Assert-True (@($selected.Result.selection.effective_paths | Where-Object { $_ -notin @($fixture.expected.scope_targets) }).Count -eq 0) "Effective scope differs under $engine."
        $single = Invoke-SelectedScanner -Engine $engine -Scanner $scanner -Root $tempRoot -Paths @('wiki/文献')
        Assert-True ($single.ExitCode -eq 0 -and $single.Result.counts.wiki_markdown_files -eq 1 -and $single.Result.counts.findings -eq 0) "Single paper without a synthesis requirement failed under $engine."
        $fileSelection = Invoke-SelectedScanner -Engine $engine -Scanner $scanner -Root $tempRoot -Paths @('wiki/文献/SinglePaper.md')
        Assert-True ($fileSelection.ExitCode -eq 0 -and $fileSelection.Result.counts.wiki_markdown_files -eq 1) "Exact file scope failed under $engine."
        $empty = Invoke-SelectedScanner -Engine $engine -Scanner $scanner -Root $tempRoot -Paths @('wiki/综合/empty')
        Assert-True ($empty.ExitCode -eq 0 -and $empty.Result.counts.wiki_markdown_files -eq 0 -and $empty.Result.counts.findings -eq 0) "Empty selected directory became a defect under $engine."
        $custom = Invoke-SelectedScanner -Engine $engine -Scanner $scanner -Root $tempRoot -Paths @('wiki/folder1')
        Assert-True ($custom.ExitCode -eq 0 -and $custom.Result.counts.wiki_markdown_files -eq 1 -and 'folder1/Dup.md' -in @($custom.Result.selection.effective_paths)) "Custom directory selection failed under $engine."
        foreach ($badPath in @('wiki/missing','raw/仿真模型/complete.slx','../escaped')) {
            $invalid = Invoke-SelectedScanner -Engine $engine -Scanner $scanner -Root $tempRoot -Paths @($badPath)
            Assert-True ($invalid.ExitCode -eq 2 -and $invalid.Result.scan_status -eq 'failed') "Invalid scope accepted: $badPath under $engine."
        }
        $invalidMode = Invoke-SelectedScanner -Engine $engine -Scanner $scanner -Root $tempRoot -Paths @('wiki/文献') -SelectedScope Simulink
        Assert-True ($invalidMode.ExitCode -eq 2 -and $invalidMode.Result.scan_status -eq 'failed') "Wiki paths were silently ignored under Simulink scope in $engine."
        Assert-True ((Get-TreeHash -Root $tempRoot) -eq $scopeHashBefore) "Selected scans wrote fixture files under $engine."

    }

    Write-Output "PASS: scanner tests passed under $($engines.Count) PowerShell engine(s), including scoped/context separation, empty directories, skip-reason classification, deterministic links/anchors/package checks, and read-only hashes."
}
finally {
    $resolvedTemp = [IO.Path]::GetFullPath($tempRoot)
    if ($resolvedTemp.StartsWith($tempBase + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -and
        [IO.Path]::GetFileName($resolvedTemp).StartsWith('obsidian-vault-lint-fixture-', [StringComparison]::Ordinal)) {
        if (Test-Path -LiteralPath $resolvedTemp) { Remove-Item -LiteralPath $resolvedTemp -Recurse -Force }
    }
}

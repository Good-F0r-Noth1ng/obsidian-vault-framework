[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$VaultRoot,

    [ValidateSet('Full', 'Wiki', 'Simulink')]
    [string]$Scope = 'Full',

    [string[]]$WikiPaths,

    [switch]$Compact
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

function New-List {
    $list = New-Object System.Collections.ArrayList
    return ,$list
}

function Add-ListItem {
    param(
        [Parameter(Mandatory = $true)]$List,
        [Parameter(Mandatory = $true)]$Value
    )
    [void]$List.Add($Value)
}

function Convert-ToForwardSlash {
    param([string]$Path)
    if ($null -eq $Path) { return $null }
    return $Path.Replace('\', '/')
}

function Get-RelativePathCompat {
    param(
        [Parameter(Mandatory = $true)][string]$BasePath,
        [Parameter(Mandatory = $true)][string]$TargetPath
    )

    $base = [IO.Path]::GetFullPath($BasePath).TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $target = [IO.Path]::GetFullPath($TargetPath)
    if (-not $target.StartsWith($base, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Target path is outside the base path: $TargetPath"
    }
    return Convert-ToForwardSlash $target.Substring($base.Length)
}

function Test-IsWithinPath {
    param(
        [Parameter(Mandatory = $true)][string]$BasePath,
        [Parameter(Mandatory = $true)][string]$TargetPath
    )
    $base = [IO.Path]::GetFullPath($BasePath).TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $target = [IO.Path]::GetFullPath($TargetPath)
    return $target.StartsWith($base, [StringComparison]::OrdinalIgnoreCase)
}

function New-Finding {
    param(
        [Parameter(Mandatory = $true)][string]$RuleId,
        [Parameter(Mandatory = $true)][ValidateSet('P0', 'P1', 'P2', 'P3')][string]$Severity,
        [Parameter(Mandatory = $true)][string]$ObjectType,
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Evidence,
        [Parameter(Mandatory = $true)][string]$SuggestedAction,
        [ValidateSet('defect', 'pending_verification')][string]$FindingType = 'defect'
    )
    return [pscustomobject][ordered]@{
        rule_id          = $RuleId
        finding_type     = $FindingType
        severity         = $Severity
        object_type      = $ObjectType
        path             = Convert-ToForwardSlash $Path
        evidence         = $Evidence
        suggested_action = $SuggestedAction
    }
}

function Remove-MarkdownFences {
    param([string]$Text)
    return [regex]::Replace(
        $Text,
        '(?ms)^[ \t]*(`{3,}|~{3,})[^\r\n]*\r?\n.*?^[ \t]*\1[ \t]*$',
        ''
    )
}

function Remove-MarkdownCode {
    param([string]$Text)
    $withoutFences = Remove-MarkdownFences $Text
    return [regex]::Replace($withoutFences, '(?m)(?<!`)`[^`\r\n]*`', '')
}

function Normalize-WikiHeading {
    param([string]$Value)
    if ($null -eq $Value) { return '' }
    $decoded = $Value
    try { $decoded = [Uri]::UnescapeDataString($Value) } catch { }
    return ([regex]::Replace($decoded.Trim(), '\s+', ' ')).ToLowerInvariant()
}

function Split-WikiTarget {
    param([Parameter(Mandatory = $true)][string]$Target)

    $page = $Target.Trim()
    $anchorKind = $null
    $anchor = $null
    $unverifiedReason = $null
    $hashIndex = $page.IndexOf('#')
    if ($hashIndex -ge 0) {
        $anchorText = $page.Substring($hashIndex + 1).Trim()
        $page = $page.Substring(0, $hashIndex).Trim()
        if ($anchorText.StartsWith('^')) {
            $anchorKind = 'block'
            $anchor = $anchorText.Substring(1)
            if ($anchor -notmatch '^[A-Za-z0-9-]+$') {
                $unverifiedReason = 'Block anchor is empty or contains unsupported characters.'
            }
        }
        elseif (-not [string]::IsNullOrWhiteSpace($anchorText)) {
            $anchorKind = 'heading'
            $anchor = $anchorText
            if ($anchorText.Contains('#')) {
                $unverifiedReason = 'Hierarchical heading anchors are not validated deterministically.'
            }
        }
    }

    return [pscustomobject]@{
        Page             = $page
        AnchorKind       = $anchorKind
        Anchor           = $anchor
        UnverifiedReason = $unverifiedReason
    }
}

function Remove-OuterQuotes {
    param([string]$Value)
    if ($null -eq $Value) { return $null }
    $trimmed = $Value.Trim()
    if ($trimmed.Length -ge 2) {
        if (($trimmed[0] -eq '"' -and $trimmed[$trimmed.Length - 1] -eq '"') -or
            ($trimmed[0] -eq "'" -and $trimmed[$trimmed.Length - 1] -eq "'")) {
            return $trimmed.Substring(1, $trimmed.Length - 2)
        }
    }
    return $trimmed
}

function Invoke-SimulinkPackageScan {
    param(
        [Parameter(Mandatory = $true)][string]$Root,
        [Parameter(Mandatory = $true)]$Findings
    )

    $packages = New-List
    $derivedRoot = Join-Path $Root 'derived'
    if (-not (Test-Path -LiteralPath $derivedRoot -PathType Container)) {
        return $packages
    }

    $metadataFiles = @(Get-ChildItem -LiteralPath $derivedRoot -Filter 'metadata.md' -File -Recurse)
    $metadataDirs = @{}
    foreach ($metadataFile in $metadataFiles) { $metadataDirs[$metadataFile.Directory.FullName.ToLowerInvariant()] = $true }

    foreach ($candidate in @(Get-ChildItem -LiteralPath $derivedRoot -Filter 'model_overview.md' -File -Recurse)) {
        $dirKey = $candidate.Directory.FullName.ToLowerInvariant()
        if (-not $metadataDirs.ContainsKey($dirKey) -and (Test-Path -LiteralPath (Join-Path $candidate.Directory.FullName 'checks.md'))) {
            $relative = Get-RelativePathCompat -BasePath $Root -TargetPath $candidate.Directory.FullName
            Add-ListItem $Findings (New-Finding 'SIM-METADATA-MISSING-CANDIDATE' 'P2' 'simulink-package' $relative 'A derived folder contains model_overview.md and checks.md but no metadata.md.' 'Review in a separate derived workflow; do not repair during lint.' -FindingType 'pending_verification')
            Add-ListItem $packages ([pscustomobject][ordered]@{
                path = $relative; metadata_parse_status = 'missing'; schema_version = $null
                declared_package_status = $null; computed_package_status = $null; status_match = $false
                finding_rule_ids = @('SIM-METADATA-MISSING-CANDIDATE')
            })
        }
    }

    # Detect top-level declarations only. Leave YAML validation to the optional validator.
    $declaration = '(?m)^(?:(["'']?)artifact_type\1[ \t]*:[ \t]+(["'']?)simulink-model\2|(["'']?)generated_by\3[ \t]*:[ \t]+(["'']?)obsidian-simulink-extract\4)(?:[ \t]+#.*)?[ \t]*\r?$'
    $targets = @(foreach ($metadataFile in $metadataFiles) {
        $metadataText = [IO.File]::ReadAllText($metadataFile.FullName)
        $parts = $metadataText -csplit '(?m)^---[ \t]*\r?$', 3
        if ($parts.Count -lt 2 -or $parts[0].Trim()) { continue }
        $header = $parts[1]
        if ($parts.Count -eq 3 -and $header -cmatch $declaration) {
            $metadataFile.Directory.FullName
        }
        elseif ($header -match '(?m)^[ \t]*["'']?(?:artifact_type|generated_by|schema_version)["'']?[ \t]*:.*(?:simulink-model|obsidian-simulink-(?:extract|package/))') {
            $relative = Get-RelativePathCompat -BasePath $Root -TargetPath $metadataFile.FullName
            Add-ListItem $Findings (New-Finding 'SIM-DECLARATION-UNCERTAIN' 'P2' 'simulink-package' $relative 'Possible Simulink declaration in ambiguous frontmatter.' 'Check the header and its closing delimiter.' -FindingType 'pending_verification')
        }
    })
    if ($targets.Count -eq 0) { return $packages }

    $validator = Join-Path $PSScriptRoot '../../obsidian-simulink-extract/scripts/validate-simulink-package.ps1'
    if (-not (Test-Path -LiteralPath $validator -PathType Leaf)) { throw "Cannot verify declared Simulink packages. Install obsidian-simulink-extract alongside this skill. Missing validator: $validator" }
    $results = @(& $validator -PackagePath $targets -VaultRoot $Root -AsObject)
    foreach ($result in $results) {
        $relative = Get-RelativePathCompat -BasePath $Root -TargetPath $result.PackagePath
        $rules = @(foreach ($issue in $result.Findings) {
            $action = if ($issue.finding_type -eq 'pending_verification') {
                'Check the original evidence before classifying this as a defect.'
            } else { 'Review the package in a separate derived workflow.' }
            Add-ListItem $Findings (New-Finding $issue.rule_id $issue.severity 'simulink-package' $relative $issue.evidence $action $issue.finding_type)
            $issue.rule_id
        })
        Add-ListItem $packages ([pscustomobject][ordered]@{
            path                    = $relative
            metadata_parse_status   = $result.MetadataParseStatus
            schema_version          = $result.SchemaVersion
            declared_package_status = $result.DeclaredStatus
            content_package_status  = $result.ContentStatus
            computed_package_status = $result.ComputedStatus
            status_match            = $result.StatusConsistent
            simulation_tuple_valid  = $result.SimulationTupleValid
            conditional_count       = $result.ConditionalCount
            checked_artifact_count  = @($result.CheckedArtifacts).Count
            pending_verification    = @($result.PendingVerification).Count
            finding_rule_ids        = @($rules | Sort-Object -Unique)
        })
    }

    return $packages
}

function Resolve-ResourceTarget {
    param(
        [string]$Root,
        [string]$SourceDirectory,
        [string]$Target,
        [switch]$AllowDirectory,
        [switch]$AllowMarkdownExtension
    )
    $clean = Remove-OuterQuotes $Target.Trim('<', '>')
    if ($clean -match '^(?i)(https?|mailto|obsidian|data):') { return [pscustomobject]@{ Status = 'external'; Path = $null } }
    $clean = $clean.Split('#')[0].Split('?')[0]
    if ([string]::IsNullOrWhiteSpace($clean)) { return [pscustomobject]@{ Status = 'ignored'; Path = $null } }
    $base = if ($clean -match '^(?i)(raw|derived|wiki)/') { $Root } else { $SourceDirectory }
    $variants = @($clean)
    try {
        $decoded = [Uri]::UnescapeDataString($clean)
        if ($decoded -ne $clean) { $variants += $decoded }
    } catch { return [pscustomobject]@{ Status = 'invalid'; Path = $clean } }

    $found = @()
    foreach ($variant in $variants) {
        $relative = $variant.Replace('/', [IO.Path]::DirectorySeparatorChar)
        try { $path = [IO.Path]::GetFullPath((Join-Path $base $relative)) }
        catch { return [pscustomobject]@{ Status = 'invalid'; Path = $clean } }
        $candidates = @($path)
        $leaf = [IO.Path]::GetFileName($relative)
        if ($AllowMarkdownExtension -and $leaf -and -not $leaf.EndsWith('.') -and -not [IO.Path]::HasExtension($leaf)) {
            $candidates += $path + '.md'
        }
        foreach ($candidate in $candidates) {
            if (-not (Test-IsWithinPath -BasePath $Root -TargetPath $candidate)) {
                return [pscustomobject]@{ Status = 'invalid'; Path = $clean }
            }
            # Only the exact source path may be a directory.
            $kind = if ($AllowDirectory -and $candidate -eq $path) { 'Any' } else { 'Leaf' }
            if ($candidate -notin $found -and (Test-Path -LiteralPath $candidate -PathType $kind)) {
                $found += $candidate
            }
        }
    }
    if ($found.Count -gt 1) { return [pscustomobject]@{ Status = 'ambiguous'; Path = $clean } }
    if ($found.Count -eq 1) { return [pscustomobject]@{ Status = 'resolved'; Path = $found[0] } }
    return [pscustomobject]@{ Status = 'missing'; Path = $clean }
}

function Resolve-WikiSelection {
    param([string]$Root, [object[]]$WikiFiles, [string[]]$Paths)
    $wikiRoot = [IO.Path]::GetFullPath((Join-Path $Root 'wiki')).TrimEnd('\', '/')
    $requested = @()
    $selected = @{}
    if ($null -ne $Paths -and $Paths.Count -gt 0) {
        foreach ($path in $Paths) {
            if ([string]::IsNullOrWhiteSpace($path)) { throw 'WikiPaths cannot contain empty paths.' }
            $full = if ([IO.Path]::IsPathRooted($path)) { [IO.Path]::GetFullPath($path) } else { [IO.Path]::GetFullPath((Join-Path $Root $path)) }
            if ($full -ne $wikiRoot -and -not (Test-IsWithinPath -BasePath $wikiRoot -TargetPath $full)) { throw "WikiPaths must remain inside wiki: $path" }
            if (-not (Test-Path -LiteralPath $full)) { throw "Selected Wiki path does not exist: $path" }
            $item = Get-Item -LiteralPath $full
            if (-not $item.PSIsContainer -and $item.Extension -ne '.md') { throw "Selected file must be Markdown: $path" }
            $requested += Get-RelativePathCompat -BasePath $Root -TargetPath $full
            foreach ($file in $WikiFiles) {
                if ($file.FullName -eq $full -or ($item.PSIsContainer -and (Test-IsWithinPath -BasePath $full -TargetPath $file.FullName))) {
                    $rel = Get-RelativePathCompat -BasePath $wikiRoot -TargetPath $file.FullName
                    $selected[$rel] = $true
                }
            }
        }
    }
    else {
        foreach ($file in $WikiFiles) { $selected[(Get-RelativePathCompat -BasePath $wikiRoot -TargetPath $file.FullName)] = $true }
    }
    $context = @($WikiFiles | ForEach-Object { Get-RelativePathCompat -BasePath $wikiRoot -TargetPath $_.FullName } | Where-Object { -not $selected.ContainsKey($_) } | Sort-Object)
    return [pscustomobject]@{ requested_paths = @($requested | Sort-Object -Unique); effective_paths = @($selected.Keys | Sort-Object); context_paths = $context }
}

function Invoke-WikiScan {
    param(
        [Parameter(Mandatory = $true)][string]$Root,
        [Parameter(Mandatory = $true)]$Findings,
        [string[]]$RequestedPaths
    )
    $wikiRoot = Join-Path $Root 'wiki'
    $wikiFiles = @(Get-ChildItem -LiteralPath $wikiRoot -Filter '*.md' -File -Recurse | Sort-Object FullName)
    $selection = Resolve-WikiSelection -Root $Root -WikiFiles $wikiFiles -Paths $RequestedPaths
    $selectedSet = @{}
    foreach ($path in $selection.effective_paths) { $selectedSet[$path] = $true }
    $contextWarnings = New-List
    $exactMap = @{}
    $baseMap = @{}
    $headingMap = @{}
    $blockMap = @{}
    foreach ($file in $wikiFiles) {
        $rel = Get-RelativePathCompat -BasePath $wikiRoot -TargetPath $file.FullName
        $key = ([IO.Path]::ChangeExtension($rel, $null)).TrimEnd('.').ToLowerInvariant()
        $exactMap[$key] = $rel
        $basename = [IO.Path]::GetFileNameWithoutExtension($file.Name).ToLowerInvariant()
        if (-not $baseMap.ContainsKey($basename)) { $baseMap[$basename] = New-List }
        Add-ListItem $baseMap[$basename] $rel

        $pageText = Remove-MarkdownCode (Get-Content -LiteralPath $file.FullName -Encoding UTF8 -Raw)
        $headings = @{}
        foreach ($headingMatch in [regex]::Matches($pageText, '(?m)^[ \t]{0,3}#{1,6}[ \t]+(.+?)[ \t]*#*[ \t]*$')) {
            $headingKey = Normalize-WikiHeading $headingMatch.Groups[1].Value
            if (-not [string]::IsNullOrWhiteSpace($headingKey)) { $headings[$headingKey] = $true }
        }
        $blocks = @{}
        foreach ($blockMatch in [regex]::Matches($pageText, '(?m)(?:^|[ \t])\^([A-Za-z0-9-]+)[ \t]*$')) {
            $blocks[$blockMatch.Groups[1].Value.ToLowerInvariant()] = $true
        }
        $headingMap[$rel] = $headings
        $blockMap[$rel] = $blocks
    }

    $edges = @{}
    $incoming = @{}
    foreach ($file in $wikiFiles) {
        $sourceRel = Get-RelativePathCompat -BasePath $wikiRoot -TargetPath $file.FullName
        $edges[$sourceRel] = New-List
        $incoming[$sourceRel] = 0
    }
    $brokenPages = New-List
    $ambiguousPages = New-List
    $brokenResources = New-List
    $ambiguousResources = New-List
    $missingSourcePaths = New-List
    $brokenHeadings = New-List
    $brokenBlocks = New-List
    $unverifiedAnchors = New-List
    $sourceFindingKeys = @{}
    $pageReferenceCount = 0
    $resourceReferenceCount = 0
    $anchorReferenceCount = 0

    foreach ($file in $wikiFiles) {
        $sourceRel = Get-RelativePathCompat -BasePath $wikiRoot -TargetPath $file.FullName
        if ($sourceRel -eq 'log.md') { continue }
        $isSelected = $selectedSet.ContainsKey($sourceRel)
        $pageFindings = $Findings
        if (-not $isSelected) { $pageFindings = New-List }
        $text = Get-Content -LiteralPath $file.FullName -Encoding UTF8 -Raw
        $scanText = Remove-MarkdownCode $text
        $fenceFreeText = Remove-MarkdownFences $text
        foreach ($match in [regex]::Matches($scanText, '(!?)\[\[([^\]\r\n]+)\]\]')) {
            $isEmbed = $match.Groups[1].Value -eq '!'
            $inner = $match.Groups[2].Value.Trim()
            $target = ([regex]::Split($inner, '\\?\|', 2))[0].Trim()
            $targetParts = Split-WikiTarget -Target $target
            $targetWithoutAnchor = $targetParts.Page
            $extension = [IO.Path]::GetExtension($targetWithoutAnchor).ToLowerInvariant()
            $isResource = $targetWithoutAnchor -match '^(?i)(raw|derived)/' -or $extension -in @('.png','.jpg','.jpeg','.gif','.svg','.webp','.pdf','.docx','.ppt','.pptx','.slx','.mdl','.mat','.json','.csv','.xlsx','.zip')
            if ($isResource) {
                if ([string]::IsNullOrWhiteSpace($targetWithoutAnchor)) { continue }
                if ($isSelected) { $resourceReferenceCount++ }
                $sourceLike = $targetWithoutAnchor -match '^(?i)(raw|derived)/'
                $resolvedResource = Resolve-ResourceTarget -Root $Root -SourceDirectory $file.Directory.FullName -Target $targetWithoutAnchor -AllowDirectory:$sourceLike -AllowMarkdownExtension:$sourceLike
                if ($resolvedResource.Status -eq 'missing' -or $resolvedResource.Status -eq 'invalid') {
                    if ($targetWithoutAnchor -match '^(?i)(raw|derived)/') {
                        $sourceKey = ($sourceRel + '|' + $targetWithoutAnchor).ToLowerInvariant()
                        if (-not $sourceFindingKeys.ContainsKey($sourceKey)) {
                            $sourceFindingKeys[$sourceKey] = $true
                            Add-ListItem $missingSourcePaths ([pscustomobject]@{ source = $sourceRel; target = $targetWithoutAnchor })
                            Add-ListItem $pageFindings (New-Finding 'SOURCE-PATH-MISSING' 'P1' 'source-path' "wiki/$sourceRel" "Missing vault source path: $targetWithoutAnchor." 'Confirm the intended raw or derived source before repairing the reference.')
                        }
                    }
                    else {
                        Add-ListItem $brokenResources ([pscustomobject]@{ source = $sourceRel; target = $targetWithoutAnchor })
                        Add-ListItem $pageFindings (New-Finding 'RESOURCE-BROKEN' 'P1' 'resource-link' "wiki/$sourceRel" "Missing resource target: $targetWithoutAnchor." 'Correct the reference after confirming the intended resource.')
                    }
                }
                elseif ($resolvedResource.Status -eq 'ambiguous') {
                    Add-ListItem $ambiguousResources ([pscustomobject]@{ source = $sourceRel; target = $targetWithoutAnchor })
                    Add-ListItem $pageFindings (New-Finding 'RESOURCE-AMBIGUOUS' 'P2' 'resource-link' "wiki/$sourceRel" "Multiple resource targets exist for $targetWithoutAnchor." 'Choose the intended exact resource path.')
                }
                continue
            }

            if ($isSelected) { $pageReferenceCount++ }
            $resolvedPage = $null
            if ([string]::IsNullOrWhiteSpace($targetWithoutAnchor)) {
                if ($null -eq $targetParts.AnchorKind) { continue }
                $resolvedPage = $sourceRel
            }
            else {
                $normalized = Convert-ToForwardSlash $targetWithoutAnchor
                if ($normalized.StartsWith('wiki/', [StringComparison]::OrdinalIgnoreCase)) { $normalized = $normalized.Substring(5) }
                if ($normalized.EndsWith('.md', [StringComparison]::OrdinalIgnoreCase)) { $normalized = $normalized.Substring(0, $normalized.Length - 3) }
                $exactKey = $normalized.ToLowerInvariant()
                if ($exactMap.ContainsKey($exactKey)) {
                    $resolvedPage = $exactMap[$exactKey]
                }
                else {
                    $baseKey = [IO.Path]::GetFileName($normalized).ToLowerInvariant()
                    if ($baseMap.ContainsKey($baseKey) -and $baseMap[$baseKey].Count -eq 1) {
                        $resolvedPage = $baseMap[$baseKey][0]
                    }
                    elseif ($baseMap.ContainsKey($baseKey) -and $baseMap[$baseKey].Count -gt 1) {
                        Add-ListItem $ambiguousPages ([pscustomobject]@{ source = $sourceRel; target = $targetWithoutAnchor; candidates = @($baseMap[$baseKey]) })
                        Add-ListItem $pageFindings (New-Finding 'LINK-AMBIGUOUS-PAGE' 'P2' 'page-link' "wiki/$sourceRel" "Ambiguous page target '$targetWithoutAnchor': $($baseMap[$baseKey] -join ', ')." 'Replace the basename link with an exact wiki-relative path.')
                        continue
                    }
                }
            }

            if ($null -eq $resolvedPage) {
                Add-ListItem $brokenPages ([pscustomobject]@{ source = $sourceRel; target = $targetWithoutAnchor })
                Add-ListItem $pageFindings (New-Finding 'LINK-BROKEN-PAGE' 'P1' 'page-link' "wiki/$sourceRel" "Missing page target: $targetWithoutAnchor." 'Confirm the intended page and repair the link after approval.')
            }
            else {
                if ($resolvedPage -ne $sourceRel) {
                    if ($resolvedPage -notin $edges[$sourceRel]) { Add-ListItem $edges[$sourceRel] $resolvedPage }
                    $incoming[$resolvedPage] = [int]$incoming[$resolvedPage] + 1
                }

                if ($null -ne $targetParts.AnchorKind) {
                    if ($isSelected) { $anchorReferenceCount++ }
                    if ($null -ne $targetParts.UnverifiedReason) {
                        Add-ListItem $unverifiedAnchors ([pscustomobject]@{ source = $sourceRel; target = $target; reason = $targetParts.UnverifiedReason })
                    }
                    elseif ($targetParts.AnchorKind -eq 'heading') {
                        $headingKey = Normalize-WikiHeading $targetParts.Anchor
                        if (-not $headingMap[$resolvedPage].ContainsKey($headingKey)) {
                            Add-ListItem $brokenHeadings ([pscustomobject]@{ source = $sourceRel; target = $target; page = $resolvedPage; heading = $targetParts.Anchor })
                            Add-ListItem $pageFindings (New-Finding 'LINK-BROKEN-HEADING' 'P1' 'heading-link' "wiki/$sourceRel" "Missing heading target '$($targetParts.Anchor)' in wiki/$resolvedPage." 'Confirm the intended heading and repair the anchor after approval.')
                        }
                    }
                    elseif ($targetParts.AnchorKind -eq 'block') {
                        $blockKey = $targetParts.Anchor.ToLowerInvariant()
                        if (-not $blockMap[$resolvedPage].ContainsKey($blockKey)) {
                            Add-ListItem $brokenBlocks ([pscustomobject]@{ source = $sourceRel; target = $target; page = $resolvedPage; block = $targetParts.Anchor })
                            Add-ListItem $pageFindings (New-Finding 'LINK-BROKEN-BLOCK' 'P1' 'block-link' "wiki/$sourceRel" "Missing block target '^$($targetParts.Anchor)' in wiki/$resolvedPage." 'Confirm the intended block and repair the anchor after approval.')
                        }
                    }
                }
            }
        }

        foreach ($match in [regex]::Matches($scanText, '!\[[^\]]*\]\((<[^>]+>|[^\s\)]+)(?:\s+["''][^"'']*["''])?\)')) {
            $target = $match.Groups[1].Value.Trim('<', '>')
            if ($isSelected) { $resourceReferenceCount++ }
            $sourceLike = $target -match '^(?i)(raw|derived)/'
            $resolvedResource = Resolve-ResourceTarget -Root $Root -SourceDirectory $file.Directory.FullName -Target $target -AllowDirectory:$sourceLike
            if ($resolvedResource.Status -eq 'missing' -or $resolvedResource.Status -eq 'invalid') {
                if ($target -match '^(?i)(raw|derived)/') {
                    $sourceKey = ($sourceRel + '|' + $target).ToLowerInvariant()
                    if (-not $sourceFindingKeys.ContainsKey($sourceKey)) {
                        $sourceFindingKeys[$sourceKey] = $true
                        Add-ListItem $missingSourcePaths ([pscustomobject]@{ source = $sourceRel; target = $target })
                        Add-ListItem $pageFindings (New-Finding 'SOURCE-PATH-MISSING' 'P1' 'source-path' "wiki/$sourceRel" "Missing vault source path: $target." 'Confirm the intended raw or derived source before repairing the reference.')
                    }
                }
                else {
                    Add-ListItem $brokenResources ([pscustomobject]@{ source = $sourceRel; target = $target })
                    Add-ListItem $pageFindings (New-Finding 'RESOURCE-BROKEN' 'P1' 'resource-link' "wiki/$sourceRel" "Missing Markdown resource target: $target." 'Correct the reference after confirming the intended resource.')
                }
            }
            elseif ($resolvedResource.Status -eq 'ambiguous') {
                Add-ListItem $ambiguousResources ([pscustomobject]@{ source = $sourceRel; target = $target })
                Add-ListItem $pageFindings (New-Finding 'RESOURCE-AMBIGUOUS' 'P2' 'resource-link' "wiki/$sourceRel" "Literal and decoded resource paths both exist: $target." 'Choose the intended exact resource path.')
            }
        }

        foreach ($match in [regex]::Matches($fenceFreeText, '(?m)(?<!`)`((?:raw|derived)/[^`\r\n]+)`')) {
            $target = $match.Groups[1].Value.Trim()
            if (([regex]::Matches($target, '/')).Count -lt 2 -or $target -match '资料名|示例|<|>') { continue }
            $sourceKey = ($sourceRel + '|' + $target).ToLowerInvariant()
            if ($sourceFindingKeys.ContainsKey($sourceKey)) { continue }
            $resolvedSource = Resolve-ResourceTarget -Root $Root -SourceDirectory $file.Directory.FullName -Target $target -AllowDirectory
            if ($resolvedSource.Status -eq 'missing' -or $resolvedSource.Status -eq 'invalid') {
                $sourceFindingKeys[$sourceKey] = $true
                Add-ListItem $missingSourcePaths ([pscustomobject]@{ source = $sourceRel; target = $target })
                Add-ListItem $pageFindings (New-Finding 'SOURCE-PATH-MISSING' 'P1' 'source-path' "wiki/$sourceRel" "Missing inline vault source path: $target." 'Confirm the intended raw or derived source before repairing the reference.')
            }
        }
    }

    $reachable = @{}
    $queue = New-Object System.Collections.Queue
    if ($edges.ContainsKey('index.md')) { $queue.Enqueue('index.md'); $reachable['index.md'] = $true }
    while ($queue.Count -gt 0) {
        $current = [string]$queue.Dequeue()
        foreach ($target in $edges[$current]) {
            if (-not $reachable.ContainsKey($target)) { $reachable[$target] = $true; $queue.Enqueue($target) }
        }
    }
    $unreachable = @($wikiFiles | ForEach-Object { Get-RelativePathCompat -BasePath $wikiRoot -TargetPath $_.FullName } | Where-Object { $selectedSet.ContainsKey($_) -and $_ -notin @('index.md', 'log.md') -and -not $reachable.ContainsKey($_) } | Sort-Object)
    if (-not (Test-Path -LiteralPath (Join-Path $wikiRoot 'index.md') -PathType Leaf)) {
        if (@($selection.requested_paths).Count -gt 0) { Add-ListItem $contextWarnings 'The vault has no wiki/index.md. Selected navigation cannot be fully assessed.' } else {
        Add-ListItem $Findings (New-Finding 'WIKI-INDEX-MISSING' 'P1' 'index' 'wiki/index.md' 'The vault has no wiki/index.md.' 'Create or restore the index only after a confirmed Wiki repair plan.')
        }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $wikiRoot 'log.md') -PathType Leaf)) {
        if (@($selection.requested_paths).Count -gt 0) { Add-ListItem $contextWarnings 'The vault has no wiki/log.md. Selected navigation cannot be fully assessed.' } else {
        Add-ListItem $Findings (New-Finding 'WIKI-LOG-MISSING' 'P1' 'log' 'wiki/log.md' 'The vault has no wiki/log.md.' 'Create or restore the append-only log only after a confirmed Wiki repair plan.')
        }
    }
    foreach ($page in $unreachable) {
        Add-ListItem $Findings (New-Finding 'WIKI-UNREACHABLE' 'P2' 'wiki-page' "wiki/$page" 'Formal page is not transitively reachable from wiki/index.md.' 'Review navigation and topic routing before editing.')
    }
    $lowConnectivity = @($edges.Keys | Where-Object { $selectedSet.ContainsKey($_) -and $_ -notin @('index.md', 'log.md') -and (([int]$incoming[$_] + $edges[$_].Count) -le 1) } | Sort-Object)

    return [pscustomobject][ordered]@{
        selection                  = $selection
        context_warnings           = @($contextWarnings)
        wiki_markdown_files        = @($selection.effective_paths).Count
        page_link_references       = $pageReferenceCount
        anchor_link_references     = $anchorReferenceCount
        resource_references        = $resourceReferenceCount
        broken_page_links           = [object[]]@($brokenPages | Where-Object { $selectedSet.ContainsKey([string]$_.source) } | Sort-Object source, target)
        ambiguous_page_links        = [object[]]@($ambiguousPages | Where-Object { $selectedSet.ContainsKey([string]$_.source) } | Sort-Object source, target)
        broken_resources            = [object[]]@($brokenResources | Where-Object { $selectedSet.ContainsKey([string]$_.source) } | Sort-Object source, target)
        ambiguous_resources         = [object[]]@($ambiguousResources | Where-Object { $selectedSet.ContainsKey([string]$_.source) } | Sort-Object source, target)
        missing_source_paths        = [object[]]@($missingSourcePaths | Where-Object { $selectedSet.ContainsKey([string]$_.source) } | Sort-Object source, target)
        broken_heading_links        = [object[]]@($brokenHeadings | Where-Object { $selectedSet.ContainsKey([string]$_.source) } | Sort-Object source, target)
        broken_block_links          = [object[]]@($brokenBlocks | Where-Object { $selectedSet.ContainsKey([string]$_.source) } | Sort-Object source, target)
        unverified_anchor_links     = [object[]]@($unverifiedAnchors | Where-Object { $selectedSet.ContainsKey([string]$_.source) } | Sort-Object source, target)
        reachable_from_index        = [object[]]@($reachable.Keys | Where-Object { $selectedSet.ContainsKey($_) } | Sort-Object)
        unreachable_formal_pages    = [object[]]$unreachable
        low_connectivity_candidates = [object[]]$lowConnectivity
    }
}

function Get-TopLevelDirectoryComparison {
    param([string]$Root, $Findings)
    $rawRoot = Join-Path $Root 'raw'
    $derivedRoot = Join-Path $Root 'derived'
    $raw = if (Test-Path -LiteralPath $rawRoot) { @(Get-ChildItem -LiteralPath $rawRoot -Directory | Select-Object -ExpandProperty Name | Sort-Object) } else { @() }
    $derived = if (Test-Path -LiteralPath $derivedRoot) { @(Get-ChildItem -LiteralPath $derivedRoot -Directory | Select-Object -ExpandProperty Name | Sort-Object) } else { @() }
    $rawOnly = @($raw | Where-Object { $_ -notin $derived })
    $derivedOnly = @($derived | Where-Object { $_ -notin $raw })
    foreach ($name in $derivedOnly) {
        Add-ListItem $Findings (New-Finding 'STRUCT-DERIVED-TOP-LEVEL-EXTRA' 'P2' 'structure-directory' "derived/$name" 'No same-named first-level directory exists under raw/.' 'Review the source mapping before any repair.' -FindingType 'pending_verification')
    }
    return [pscustomobject][ordered]@{ raw = $raw; derived = $derived; raw_only = $rawOnly; derived_only = $derivedOnly }
}

try {
    $root = [IO.Path]::GetFullPath($VaultRoot)
    if (-not (Test-Path -LiteralPath $root -PathType Container)) { throw "Vault root does not exist: $root" }
    if (-not (Test-Path -LiteralPath (Join-Path $root 'AGENTS.md') -PathType Leaf)) { throw 'Vault root must contain AGENTS.md.' }
    if (-not (Test-Path -LiteralPath (Join-Path $root 'wiki') -PathType Container)) { throw 'Vault root must contain wiki/.' }
    if (-not (Test-Path -LiteralPath (Join-Path $root 'raw')) -and -not (Test-Path -LiteralPath (Join-Path $root 'derived'))) { throw 'Vault root must contain raw/ or derived/.' }

    if ($Scope -eq 'Simulink' -and $null -ne $WikiPaths -and $WikiPaths.Count -gt 0) { throw 'WikiPaths cannot be used with Simulink-only scope.' }
    $findings = New-List
    $topLevel = $null
    $wiki = $null
    $simulink = New-List
    if ($Scope -eq 'Full') { $topLevel = Get-TopLevelDirectoryComparison -Root $root -Findings $findings }
    if ($Scope -in @('Full', 'Wiki')) { $wiki = Invoke-WikiScan -Root $root -Findings $findings -RequestedPaths $WikiPaths }
    if ($Scope -in @('Full', 'Simulink')) { $simulink = Invoke-SimulinkPackageScan -Root $root -Findings $findings }

    $sortedFindings = @($findings | Sort-Object severity, rule_id, path, evidence)
    $simulinkItems = @($simulink | Sort-Object path)
    [object[]]$reachableOutput = @()
    [object[]]$unreachableOutput = @()
    [object[]]$lowConnectivityOutput = @()
    [object[]]$brokenPageOutput = @()
    [object[]]$ambiguousPageOutput = @()
    [object[]]$brokenResourceOutput = @()
    [object[]]$ambiguousResourceOutput = @()
    [object[]]$missingSourceOutput = @()
    [object[]]$brokenHeadingOutput = @()
    [object[]]$brokenBlockOutput = @()
    [object[]]$unverifiedAnchorOutput = @()
    [object[]]$contextWarningOutput = @()
    if ($null -ne $wiki) {
        $reachableOutput = [object[]]@($wiki.reachable_from_index)
        $unreachableOutput = [object[]]@($wiki.unreachable_formal_pages)
        $lowConnectivityOutput = [object[]]@($wiki.low_connectivity_candidates)
        $brokenPageOutput = [object[]]@($wiki.broken_page_links)
        $ambiguousPageOutput = [object[]]@($wiki.ambiguous_page_links)
        $brokenResourceOutput = [object[]]@($wiki.broken_resources)
        $ambiguousResourceOutput = [object[]]@($wiki.ambiguous_resources)
        $missingSourceOutput = [object[]]@($wiki.missing_source_paths)
        $brokenHeadingOutput = [object[]]@($wiki.broken_heading_links)
        $brokenBlockOutput = [object[]]@($wiki.broken_block_links)
        $unverifiedAnchorOutput = [object[]]@($wiki.unverified_anchor_links)
        $contextWarningOutput = [object[]]@($wiki.context_warnings)
    }
    $result = [pscustomobject][ordered]@{
        schema_version = 'obsidian-vault-lint-scan/v1'
        scan_status    = 'completed'
        scope          = $Scope
        selection      = if ($null -ne $wiki) { $wiki.selection } else { $null }
        vault_root     = Convert-ToForwardSlash $root
        counts         = [pscustomobject][ordered]@{
            findings             = $sortedFindings.Count
            defects              = @($sortedFindings | Where-Object { $_.finding_type -eq 'defect' }).Count
            pending_verification = @($sortedFindings | Where-Object { $_.finding_type -eq 'pending_verification' }).Count
            context_wiki_files   = if ($null -ne $wiki) { @($wiki.selection.context_paths).Count } else { 0 }
            wiki_markdown_files  = if ($null -ne $wiki) { $wiki.wiki_markdown_files } else { 0 }
            page_links            = if ($null -ne $wiki) { $wiki.page_link_references } else { 0 }
            anchor_links          = if ($null -ne $wiki) { $wiki.anchor_link_references } else { 0 }
            resource_references   = if ($null -ne $wiki) { $wiki.resource_references } else { 0 }
            simulink_packages     = $simulinkItems.Count
            simulink_status_match = @($simulinkItems | Where-Object { $_.status_match -eq $true }).Count
        }
        structure      = [pscustomobject][ordered]@{
            raw_derived_top_level       = $topLevel
            reachable_from_index        = $reachableOutput
            unreachable_formal_pages    = $unreachableOutput
            low_connectivity_candidates = $lowConnectivityOutput
        }
        links          = [pscustomobject][ordered]@{
            broken_page_links    = $brokenPageOutput
            ambiguous_page_links = $ambiguousPageOutput
            broken_resources     = $brokenResourceOutput
            ambiguous_resources  = $ambiguousResourceOutput
            missing_source_paths = $missingSourceOutput
            broken_heading_links = $brokenHeadingOutput
            broken_block_links = $brokenBlockOutput
            unverified_anchor_links = $unverifiedAnchorOutput
        }
        simulink_packages = [pscustomobject][ordered]@{
            items = $simulinkItems
        }
        findings = $sortedFindings
        warnings = [object[]](@($unverifiedAnchorOutput | ForEach-Object { "Unverified anchor in wiki/$($_.source): $($_.target) ($($_.reason))" }) + @($contextWarningOutput))
    }
    $depth = 14
    if ($Compact) { $result | ConvertTo-Json -Depth $depth -Compress } else { $result | ConvertTo-Json -Depth $depth }
    exit 0
}
catch {
    $failure = [pscustomobject][ordered]@{
        schema_version = 'obsidian-vault-lint-scan/v1'
        scan_status = 'failed'
        scope = $Scope
        vault_root = Convert-ToForwardSlash $VaultRoot
        error = $_.Exception.Message
        stack_trace = $_.ScriptStackTrace
    }
    if ($Compact) { $failure | ConvertTo-Json -Depth 5 -Compress } else { $failure | ConvertTo-Json -Depth 5 }
    exit 2
}

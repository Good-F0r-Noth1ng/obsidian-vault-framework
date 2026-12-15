[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$SourcePath
)

$ErrorActionPreference = 'Stop'

function Get-EncodingClue {
    param([byte[]]$Bytes)

    if ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) {
        return 'utf-8-bom'
    }
    if ($Bytes.Length -ge 2 -and $Bytes[0] -eq 0xFF -and $Bytes[1] -eq 0xFE) {
        return 'utf-16-le'
    }
    if ($Bytes.Length -ge 2 -and $Bytes[0] -eq 0xFE -and $Bytes[1] -eq 0xFF) {
        return 'utf-16-be'
    }

    try {
        $strictUtf8 = [Text.UTF8Encoding]::new($false, $true)
        [void]$strictUtf8.GetString($Bytes)
        return 'utf-8-or-ascii'
    }
    catch {
        return 'legacy-or-unknown'
    }
}

function Get-ModelText {
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$ContainerClue,
        [Parameter(Mandatory)] [byte[]]$Bytes
    )

    if ($ContainerClue -in @('classic-mdl-text', 'mathworks-opc-text-package')) {
        return [Text.Encoding]::GetEncoding(28591).GetString($Bytes)
    }

    if ($ContainerClue -ne 'slx-opc-zip') {
        return ''
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $parts = [Collections.Generic.List[string]]::new()
    $archive = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        foreach ($entry in $archive.Entries) {
            if ($entry.FullName -notmatch '\.(xml|rels)$') {
                continue
            }
            $stream = $entry.Open()
            $reader = [IO.StreamReader]::new($stream, [Text.Encoding]::UTF8, $true)
            try {
                $parts.Add($reader.ReadToEnd())
            }
            finally {
                $reader.Dispose()
            }
        }
    }
    finally {
        $archive.Dispose()
    }
    return $parts -join "`n"
}

function Get-UniqueMatches {
    param(
        [AllowEmptyString()] [string]$Text,
        [Parameter(Mandatory)] [string[]]$Patterns
    )

    $found = [Collections.Generic.List[string]]::new()
    foreach ($pattern in $Patterns) {
        if ($Text -match $pattern) {
            $found.Add($Matches[0])
        }
    }
    return @($found | Sort-Object -Unique)
}

$resolved = (Resolve-Path -LiteralPath $SourcePath).Path
$file = Get-Item -LiteralPath $resolved -Force
if ($file.PSIsContainer) {
    throw "SourcePath must be a file: $resolved"
}

$extension = [IO.Path]::GetExtension($resolved).ToLowerInvariant()
if ($extension -notin @('.slx', '.mdl')) {
    throw "Unsupported model extension: $resolved"
}

$bytes = [IO.File]::ReadAllBytes($resolved)
$containerClue = 'unrecognized'
$containerStatus = 'invalid'

if ($bytes.Length -gt 0) {
    $headerLength = [Math]::Min(4096, $bytes.Length)
    $headerStream = [IO.MemoryStream]::new($bytes, 0, $headerLength, $false)
    $headerReader = [IO.StreamReader]::new($headerStream, [Text.Encoding]::UTF8, $true)
    try {
        $header = $headerReader.ReadToEnd()
    }
    finally {
        $headerReader.Dispose()
    }
    $trimmedHeader = $header.TrimStart([char[]]" `t`r`n")

    if ($extension -eq '.slx' -and $bytes.Length -ge 4 -and
        $bytes[0] -eq 0x50 -and $bytes[1] -eq 0x4B -and $bytes[2] -eq 0x03 -and $bytes[3] -eq 0x04) {
        $containerClue = 'slx-opc-zip'
        $containerStatus = 'recognized'
    }
    elseif ($extension -eq '.mdl' -and $trimmedHeader.StartsWith('# MathWorks OPC Text Package')) {
        $containerClue = 'mathworks-opc-text-package'
        $containerStatus = 'recognized'
    }
    elseif ($extension -eq '.mdl' -and $trimmedHeader -match '^Model\s*\{') {
        $containerClue = 'classic-mdl-text'
        $containerStatus = 'recognized'
    }
    elseif ($extension -eq '.mdl' -and $trimmedHeader -match '(?i)<!doctype\s+html|<html\b|<head\b|<body\b|<div\b|<a\b') {
        $containerClue = 'html-mislabeled-as-mdl'
    }
    elseif ($extension -eq '.slx') {
        $containerClue = 'non-zip-mislabeled-as-slx'
    }
}
else {
    $containerClue = 'empty-file'
}

$encodingClue = if ($containerClue -eq 'slx-opc-zip') {
    'binary-opc-zip'
}
else {
    Get-EncodingClue -Bytes $bytes
}
$modelText = ''
$scanError = $null
if ($containerStatus -eq 'recognized') {
    try {
        $modelText = Get-ModelText -Path $resolved -ContainerClue $containerClue -Bytes $bytes
    }
    catch {
        $scanError = $_.Exception.Message
    }
}

$loadTimeCallbacks = @(Get-UniqueMatches -Text $modelText -Patterns @(
    '\bPreLoadFcn\b', '\bPostLoadFcn\b', '\bLoadFcn\b'
))
$openTimeCallbacks = @(Get-UniqueMatches -Text $modelText -Patterns @('\bOpenFcn\b'))
$simulationTimeCallbacks = @(Get-UniqueMatches -Text $modelText -Patterns @(
    '\bInitFcn\b', '\bStartFcn\b', '\bStopFcn\b', '\bPauseFcn\b', '\bContinueFcn\b'
))
$riskFindings = @(Get-UniqueMatches -Text $modelText -Patterns @(
    '\bsystem\s*\(', '\bdos\s*\(', '\bunix\s*\(', '\beval\s*\(', '\bevalin\s*\(',
    '\bfeval\s*\(', '\bfopen\s*\(', '\bdelete\s*\(', '\bmovefile\s*\(', '\bcopyfile\s*\(',
    '\bwebread\s*\(', '\bwebwrite\s*\(', '\btcpclient\s*\(', '\budpport\s*\(',
    '\bserialport\s*\(', '\bdaq\s*\(', '\bcanChannel\s*\('
))

$referencedSymbols = [Collections.Generic.List[string]]::new()
foreach ($pattern in @(
    '<P\s+Name="(?:MATLABFcn|FunctionName)">([^<]+)</P>',
    '(?:MATLABFcn|FunctionName)\s+"([^"]+)"'
)) {
    foreach ($match in [regex]::Matches($modelText, $pattern, [Text.RegularExpressions.RegexOptions]::IgnoreCase)) {
        $value = [Net.WebUtility]::HtmlDecode($match.Groups[1].Value).Trim()
        if ($value) {
            $referencedSymbols.Add($value)
        }
    }
}

$requiresReview = $loadTimeCallbacks.Count -gt 0 -or $riskFindings.Count -gt 0 -or $null -ne $scanError
$status = if ($containerStatus -eq 'invalid') {
    'invalid'
}
elseif ($requiresReview) {
    'review-required'
}
else {
    'recognized'
}

[ordered]@{
    SourcePath = $resolved
    SourceFormat = $extension.TrimStart('.')
    ContainerStatus = $containerStatus
    ContainerClue = $containerClue
    Status = $status
    RequiresReview = $requiresReview
    FileLength = [int64]$file.Length
    SHA256 = if ($bytes.Length -gt 0) { (Get-FileHash -LiteralPath $resolved -Algorithm SHA256).Hash } else { $null }
    EncodingClue = $encodingClue
    LoadTimeCallbacks = $loadTimeCallbacks
    OpenTimeCallbacks = $openTimeCallbacks
    SimulationTimeCallbacks = $simulationTimeCallbacks
    ReferencedMatlabSymbols = @($referencedSymbols | Sort-Object -Unique)
    RiskFindings = $riskFindings
    ScanError = $scanError
    Limitations = @(
        'Container and token scans are heuristic and do not prove model safety.',
        'Use Simulink.MDLInfo without loading and require BlockDiagramType=Model before load.',
        'Do not infer dependency files from symbols or adjacent filenames alone.'
    )
} | ConvertTo-Json -Depth 8

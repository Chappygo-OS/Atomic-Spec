#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Reverse-traceability check (v0.2+).

.DESCRIPTION
    Walks every file touched by the current feature branch and verifies it
    appears in <FEATURE_DIR>/traceability.md. Files that don't (the "Docker
    without asking" class) are reported as orphans.

    v0.6+: this gate ENFORCES by default (orphans exit 1, also with -Json).
    It shipped warn-only in v0.2.0 with a promise to flip in v0.2.1, which
    never shipped. Pass -WarnOnly for the legacy behavior.

    v0.6+ (R9): paths listed in specs/_defaults/adhoc-log.md or in the
    "## Files" section of any specs/**/changes/CH-*.md also count as mapped.

.PARAMETER WarnOnly
    Report orphans without failing (legacy pre-v0.6 behavior).

.PARAMETER Enforce
    Accepted for backwards compatibility; enforcement is the default.

.PARAMETER FeatureDir
    v0.6+: explicit feature folder (e.g. specs/_changes); skips the branch check.

.PARAMETER Json
    Emit a structured JSON report instead of human-readable text.

.EXAMPLE
    .\check-traceability.ps1
    .\check-traceability.ps1 -WarnOnly
    .\check-traceability.ps1 -Json | ConvertFrom-Json
#>

[CmdletBinding()]
param(
    [switch]$Enforce,
    [switch]$WarnOnly,
    [switch]$Json,
    [string]$FeatureDir,
    [switch]$Help
)

$ErrorActionPreference = 'Stop'
$EnforceMode = -not $WarnOnly

if ($Help) {
    Get-Help $PSCommandPath -Detailed
    exit 0
}

. "$PSScriptRoot/common.ps1"

$paths = Get-FeaturePathsEnv

if ($FeatureDir) {
    if (-not (Test-Path -LiteralPath $FeatureDir -PathType Container)) {
        Write-Output "ERROR: feature dir not found: $FeatureDir"
        exit 2
    }
    $fdResolved = (Resolve-Path -LiteralPath $FeatureDir).Path
    $traceability = Join-Path $fdResolved 'traceability.md'
    $featureDirShown = $fdResolved
} else {
    if (-not (Test-FeatureBranch -Branch $paths.CURRENT_BRANCH -HasGit:$paths.HAS_GIT)) {
        exit 2
    }
    $traceability = $paths.TRACEABILITY
    $featureDirShown = $paths.FEATURE_DIR
}
if (-not (Test-Path $traceability -PathType Leaf)) {
    if ($Json) {
        @{ error = "traceability.md not found"; feature_dir = $featureDirShown } | ConvertTo-Json -Compress
    } else {
        Write-Output "ERROR: $traceability not found"
        Write-Output "Run /atomicspec.tasks first — traceability.md is generated there."
    }
    exit 2
}

# Find the merge base with the main branch. Fall back to HEAD~1 if neither
# main nor master exists, then to working-tree only if there's no parent.
$mergeBase = $null
foreach ($base in @('main', 'master')) {
    try {
        & git rev-parse --verify $base *> $null
        if ($LASTEXITCODE -eq 0) {
            # `git merge-base` can return multiple lines in criss-cross merge
            # cases — take the first line only.
            $mb = (& git merge-base HEAD $base 2>$null) | Select-Object -First 1
            if ($LASTEXITCODE -eq 0 -and $mb) {
                $mergeBase = $mb.Trim()
                break
            }
        }
    } catch { }
}

if (-not $mergeBase) {
    try {
        $headPrev = (& git rev-parse HEAD~1 2>$null)
        if ($LASTEXITCODE -eq 0 -and $headPrev) {
            $mergeBase = $headPrev.Trim()
        }
    } catch {
        $mergeBase = $null
    }
}

$changedSet = New-Object System.Collections.Generic.HashSet[string]

# Run git with NUL-separated (-z), unquoted (core.quotepath=off) output and
# return the records. UTF-8 decoding so non-ASCII paths survive PS 5.1.
function Get-GitZRecords {
    param([string[]]$GitArgs)
    $prevEnc = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
        $raw = (& git -c core.quotepath=off @GitArgs 2>$null) -join "`n"
    } catch {
        $raw = ''
    } finally {
        [Console]::OutputEncoding = $prevEnc
    }
    if (-not $raw) { return @() }
    return @($raw -split "`0")
}

if ($mergeBase) {
    foreach ($rec in (Get-GitZRecords @('diff', '--name-only', '-z', $mergeBase, 'HEAD'))) {
        $p = $rec.Trim("`n")
        if ($p) { [void]$changedSet.Add($p) }
    }
} else {
    if (-not $Json) {
        Write-Warning "Cannot determine merge base; comparing against working tree only."
    }
}

# Add uncommitted changes too — these are files the AI just touched.
# `status --porcelain -z -uall`: records are "XY <path>" (never quoted; every
# untracked file inside a new folder listed individually). A rename/copy
# (X or Y = R/C) is "XY <new>" followed by a separate "<old>" record, which is
# skipped — the destination is the touched file.
$skipNext = $false
foreach ($rec in (Get-GitZRecords @('status', '--porcelain', '-z', '-uall'))) {
    $r = $rec.Trim("`n")
    if ($skipNext) { $skipNext = $false; continue }
    if ($r.Length -lt 4) { continue }
    $xy = $r.Substring(0, 2)
    if ($xy -cmatch '^[RC]|^.[RC]') { $skipNext = $true }
    [void]$changedSet.Add($r.Substring(3))
}

$changed = @($changedSet | Sort-Object)

# Exempt patterns — feature artifacts, framework, CI, registry, release docs.
function Test-IsExempt {
    param([string]$Path)
    $exempt = @(
        '^specs/',
        '^\.specify/',
        '^\.claude/',
        '^\.github/',
        '^\.cursor/',
        '^\.gemini/',
        '^\.windsurf/',
        '^memory/',
        '^\.gitignore$',
        '^\.gitattributes$',
        '^CHANGELOG\.md$',
        '^README\.md$',
        '^package-lock\.json$',
        '^yarn\.lock$',
        '^pnpm-lock\.yaml$',
        '^Cargo\.lock$',
        '^go\.sum$',
        '^uv\.lock$',
        '^poetry\.lock$'
    )
    $normalized = $Path -replace '\\', '/'
    foreach ($pattern in $exempt) {
        if ($normalized -match $pattern) { return $true }
    }
    return $false
}

$traceabilityText = Get-Content -LiteralPath $traceability -Raw

# Capture only structured-table-row lines (start with `|`) so prose,
# comments, and inline mentions can't spoof a mapping.
$tableRowLines = ($traceabilityText -split "`n") | Where-Object { $_ -match '^\|' }
$tableRows = ($tableRowLines -join "`n")

# v0.6+ (R9): ad-hoc work outside the commands counts as mapped.
#   1. specs/_defaults/adhoc-log.md - lines `date | provider | files | why`
#      (optionally a markdown table row or bullet); files comma-separated.
#   2. `## Files` section of any specs/**/changes/CH-*.md change record -
#      bullet/table lines; the first `backticked` token, else the whole first
#      table cell, else (bullets) the first word - a path containing spaces
#      must be backticked in a bullet.
function ConvertTo-ListedPath {
    param([string]$Raw)
    $p = $Raw.Replace('`', '').Replace('\', '/').Trim()
    if ($p.StartsWith('./')) { $p = $p.Substring(2) }
    return $p
}

$adhocSet = New-Object System.Collections.Generic.HashSet[string]
$repoRootForAdhoc = $paths.REPO_ROOT
$adhocLog = Join-Path $repoRootForAdhoc 'specs/_defaults/adhoc-log.md'
if (Test-Path -LiteralPath $adhocLog -PathType Leaf) {
    foreach ($rawLine in (Get-Content -LiteralPath $adhocLog -Encoding UTF8)) {
        $line = $rawLine.Trim()
        if ($line.StartsWith('- ') -or $line.StartsWith('* ')) { $line = $line.Substring(2) }
        if ($line.StartsWith('|')) { $line = $line.Substring(1) }
        $cols = $line -split '\|'
        if ($cols.Count -lt 4) { continue }
        foreach ($piece in ($cols[2] -split ',')) {
            $f = ConvertTo-ListedPath $piece
            if (-not $f -or $f -eq 'files' -or $f -eq 'file1' -or $f.StartsWith('-')) { continue }
            [void]$adhocSet.Add($f)
        }
    }
}
$specsRoot = Join-Path $repoRootForAdhoc 'specs'
if (Test-Path -LiteralPath $specsRoot -PathType Container) {
    $chFiles = Get-ChildItem -LiteralPath $specsRoot -Recurse -File -Filter 'CH-*.md' -ErrorAction SilentlyContinue |
               Where-Object { $_.Directory.Name -eq 'changes' }
    foreach ($ch in $chFiles) {
        $inFiles = $false
        foreach ($rawLine in (Get-Content -LiteralPath $ch.FullName -Encoding UTF8)) {
            if ($rawLine -match '^##\s+Files\s*$') { $inFiles = $true; continue }
            if ($inFiles -and $rawLine -match '^##?\s') { $inFiles = $false }
            if (-not $inFiles) { continue }
            $line = $rawLine.Trim()
            $isCell = $false
            if ($line.StartsWith('- ') -or $line.StartsWith('* ')) {
                $line = $line.Substring(2)
            } elseif ($line.StartsWith('|')) {
                $line = ($line.Substring(1) -split '\|')[0]
                $isCell = $true
            } else {
                continue
            }
            if ($line -match '`([^`]*)`') {
                $tok = $Matches[1]
            } elseif ($isCell) {
                $tok = $line
            } else {
                $tok = (($line.Trim()) -split '\s+')[0]
            }
            $tok = (ConvertTo-ListedPath $tok).TrimEnd(',').TrimEnd(':')
            if (-not $tok -or $tok.StartsWith('-') -or $tok -eq 'File' -or $tok -eq 'Path') { continue }
            [void]$adhocSet.Add($tok)
        }
    }
}

function Test-IsMapped {
    param([string]$Path)
    $normalized = $Path -replace '\\', '/'

    # IndexOf with Ordinal comparison is safe against `-like` wildcard
    # characters in the path (`[`, `]`, `*`, `?`).
    if ($tableRows.IndexOf($normalized, [System.StringComparison]::Ordinal) -ge 0) {
        return $true
    }
    # Basename match — require a leading "/" so foo.ts in a different
    # directory doesn't false-match a different foo.ts.
    $base = Split-Path -Leaf $normalized
    if ($tableRows.IndexOf("/$base", [System.StringComparison]::Ordinal) -ge 0) {
        return $true
    }
    # Tier 3 (v0.6+, R9): exact path listed in adhoc-log.md or a CH-*.md `## Files`.
    if ($adhocSet.Contains($normalized)) {
        return $true
    }
    return $false
}

$total = 0
$mapped = 0
$exemptCount = 0
$orphans = New-Object System.Collections.Generic.List[string]

foreach ($f in $changed) {
    if (-not $f) { continue }
    $total++
    if (Test-IsExempt $f) {
        $exemptCount++
        continue
    }
    if (Test-IsMapped $f) {
        $mapped++
    } else {
        $orphans.Add($f)
    }
}

if ($Json) {
    [PSCustomObject]@{
        total    = $total
        mapped   = $mapped
        exempt   = $exemptCount
        orphans  = $orphans
        enforced = [bool]$EnforceMode
    } | ConvertTo-Json -Compress
    if ($EnforceMode -and $orphans.Count -gt 0) { exit 1 }
} else {
    Write-Output ""
    Write-Output "════════════════════════════════════════════════════════════"
    Write-Output "🔍 REVERSE-TRACEABILITY CHECK"
    Write-Output "════════════════════════════════════════════════════════════"
    Write-Output "  Total files changed:        $total"
    Write-Output "  Mapped to traceability.md:  $mapped"
    Write-Output "  Exempt (framework/spec):    $exemptCount"
    Write-Output "  Orphans:                    $($orphans.Count)"

    if ($orphans.Count -gt 0) {
        Write-Output ""
        Write-Output "Orphan files (modified but not referenced in traceability.md):"
        foreach ($f in $orphans) { Write-Output "  X $f" }
        Write-Output ""
        Write-Output "Per Constitution Directive 7 (v0.2 amendment), structural files"
        Write-Output "should have been gated by AskUserQuestion during /atomicspec.implement."
        Write-Output ""
        Write-Output "Fix options:"
        Write-Output "  1. Amend $traceability to map each orphan to a task ID + FR"
        Write-Output "  2. Delete the orphan file (it shouldn't have been created)"
        Write-Output "  3. Add the file's pattern to the exempt list (rare; document why)"
        Write-Output ""

        if ($EnforceMode) {
            Write-Output "BLOCKED: $($orphans.Count) orphan file(s) found (enforced by default; -WarnOnly to report only)."
            Write-Output "════════════════════════════════════════════════════════════"
            exit 1
        } else {
            Write-Output "WARN-ONLY: orphans reported but not blocking (-WarnOnly set)."
            Write-Output "Drop -WarnOnly to make this a hard failure (the v0.6+ default)."
        }
    } else {
        Write-Output ""
        Write-Output "OK: All non-exempt files map to traceability.md."
    }
    Write-Output "════════════════════════════════════════════════════════════"
    Write-Output ""
}

exit 0

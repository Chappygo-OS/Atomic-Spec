#!/usr/bin/env pwsh
<#
.SYNOPSIS
    check-review (v0.6+) -- scripted gate for the feature-level review loop.

.DESCRIPTION
    Reads the LATEST conformance and visual review reports of a feature
    (specs/<feature>/reviews/{conformance,visual}-YYYY-MM-DDTHH-MM-SSZ.md,
    latest by filename timestamp) and fails while a CRITICAL finding is still
    unresolved (Status OPEN or FIX-TASK). Identical behavior to
    scripts/bash/check-review.sh.

    Policy: review.feature_review in specs/_defaults/registry.yaml
    (required | advisory | off; missing file/key = required). A feature is
    v0.6-governed iff traceability.md contains "## Reviews"; others are skipped.

    Exit codes:
      0 pass / skipped / advisory
      1 unresolved CRITICAL in the latest conformance or visual report
      2 -Hook block: index.md phase is Complete and the gate fails (reason on stderr)
      3 no conformance report while required
      4 malformed report
      5 usage / setup error

.PARAMETER FeatureDir
    Feature folder (default: derived from the current branch).

.PARAMETER Json
    Emit a JSON result.

.PARAMETER Hook
    Claude Code TaskCompleted hook mode: only blocks (exit 2) when index.md
    phase is Complete; never exits non-zero otherwise.

.EXAMPLE
    .\check-review.ps1 -FeatureDir specs/001-demo -Json
#>
[CmdletBinding()]
param(
    [string]$FeatureDir,
    [switch]$Json,
    [switch]$Hook,
    [switch]$Help
)

$ErrorActionPreference = 'Stop'

if ($Help) {
    Write-Output 'Usage: check-review.ps1 [-FeatureDir <dir>] [-Json] [-Hook]'
    Write-Output ''
    Write-Output 'Gate for the v0.6 feature review loop. Fails while the latest conformance or'
    Write-Output 'visual review report has an unresolved CRITICAL finding.'
    Write-Output 'Exit: 0 pass/skipped/advisory, 1 open CRITICAL, 2 hook block,'
    Write-Output '      3 no conformance report (required), 4 malformed report, 5 usage error.'
    exit 0
}

function Exit-SetupError {
    param([string]$Message)
    if ($Hook) { exit 0 }
    if ($Json) {
        [PSCustomObject]@{ status = 'error'; exit = 5; error = $Message } | ConvertTo-Json -Compress
    } else {
        [Console]::Error.WriteLine("ERROR: $Message")
    }
    exit 5
}

. "$PSScriptRoot/common.ps1"

if ($FeatureDir) {
    if (-not (Test-Path -LiteralPath $FeatureDir -PathType Container)) {
        Exit-SetupError "feature dir not found: $FeatureDir"
    }
    $FeatureDir = (Resolve-Path -LiteralPath $FeatureDir).Path
} else {
    $paths = Get-FeaturePathsEnv
    $FeatureDir = $paths.FEATURE_DIR
    if (-not (Test-Path -LiteralPath $FeatureDir -PathType Container)) {
        Exit-SetupError "feature dir not found: $FeatureDir (pass -FeatureDir)"
    }
}

$registry = Join-Path (Split-Path -Parent $FeatureDir) '_defaults/registry.yaml'
if (-not (Test-Path -LiteralPath $registry -PathType Leaf)) {
    $registry = Join-Path (Get-RepoRoot) 'specs/_defaults/registry.yaml'
}
$traceability = Join-Path $FeatureDir 'traceability.md'
$index = Join-Path $FeatureDir 'index.md'
$reviewsDir = Join-Path $FeatureDir 'reviews'

function Get-FeatureReviewMode {
    if (-not (Test-Path -LiteralPath $registry -PathType Leaf)) { return 'required' }
    $inReview = $false
    foreach ($line in (Get-Content -LiteralPath $registry -Encoding UTF8)) {
        if ($line -match '^review:\s*(#.*)?$') { $inReview = $true; continue }
        if ($inReview -and $line -match '^[^\s#]') { $inReview = $false }
        if ($inReview -and $line -match '^\s+feature_review:') {
            $v = $line -replace '^\s+feature_review:\s*', ''
            $v = $v -replace '\s+#.*$', ''
            $v = ($v -replace '["''\s]', '').ToLowerInvariant()
            if (@('required', 'advisory', 'off') -contains $v) { return $v }
            return 'required'
        }
    }
    return 'required'
}

function Get-IndexPhase {
    if (-not (Test-Path -LiteralPath $index -PathType Leaf)) { return '' }
    foreach ($line in (Get-Content -LiteralPath $index -Encoding UTF8)) {
        if ($line -match '^\s*(\*\*)?Phase(\*\*)?\s*:' -or $line -match '^\s*\*\*Phase:\*\*') {
            $v = ($line -replace '^[^:]*:', '') -replace '[*`]', ''
            $v = $v.Trim()
            if (-not $v) { return '' }
            return ($v -split '\s+')[0]
        }
        if ($line -match '^\s*\|\s*\**Phase\**\s*\|') {
            $cells = $line -split '\|'
            if ($cells.Count -lt 3) { return '' }
            $v = ($cells[2] -replace '[*`]', '').Trim()
            if (-not $v) { return '' }
            return ($v -split '\s+')[0]
        }
    }
    return ''
}

function Get-LatestReport {
    param([string]$Kind)
    if (-not (Test-Path -LiteralPath $reviewsDir -PathType Container)) { return $null }
    $pattern = "^$Kind-\d{4}-\d{2}-\d{2}T\d{2}-\d{2}-\d{2}Z\.md$"
    $files = Get-ChildItem -LiteralPath $reviewsDir -File -ErrorAction SilentlyContinue |
             Where-Object { $_.Name -cmatch $pattern } |
             Sort-Object -Property Name
    if (-not $files) { return $null }
    return @($files)[-1].FullName
}

function ConvertTo-CleanCell {
    param([string]$Cell)
    return ($Cell -replace '[*`]', '').Trim().ToUpperInvariant()
}

# Mirrors parse_report() in check-review.sh.
function Read-Report {
    param([string]$Path)
    $kind = ''; $rows = 0; $co = 0; $wo = 0; $err = ''
    $inTable = $false; $found = $false; $sevi = 0; $stai = 0
    foreach ($raw in (Get-Content -LiteralPath $Path -Encoding UTF8)) {
        $line = $raw.TrimEnd("`r")
        if ($kind -eq '' -and $line -match '^[\s>*-]*Kind[*\s]*:') {
            $v = (($line -replace '^[^:]*:', '') -replace '[*`]', '').Trim()
            if ($v) { $kind = ($v -split '\s+')[0].ToLowerInvariant() }
        }
        if ($line -match '^\s*\|') {
            $l = $line.Replace('\|', [string][char]1)
            $l = $l -replace '^\s*\|', ''
            $l = $l -replace '\|\s*$', ''
            $c = @('') + @($l -split '\|')   # 1-based like awk
            if (-not $inTable) {
                $hSev = 0; $hSta = 0; $hFin = 0; $hNum = 0
                for ($i = 1; $i -lt $c.Count; $i++) {
                    $t = ConvertTo-CleanCell $c[$i]
                    if ($t -eq 'SEVERITY') { $hSev = $i }
                    elseif ($t -eq 'STATUS') { $hSta = $i }
                    elseif ($t -eq 'FINDING') { $hFin = $i }
                    elseif ($t -eq '#') { $hNum = $i }
                }
                if ($hSev -and $hSta -and $hFin -and $hNum) {
                    $inTable = $true; $found = $true; $sevi = $hSev; $stai = $hSta
                }
                continue
            }
            if ($line -match '^\s*\|[-:|\s]+$') { continue }
            $rows++
            $sevRaw = if ($sevi -lt $c.Count) { $c[$sevi] } else { '' }
            $staRaw = if ($stai -lt $c.Count) { $c[$stai] } else { '' }
            $sev = ConvertTo-CleanCell $sevRaw
            $sta = ConvertTo-CleanCell $staRaw
            $s = ''
            if ($sev -match 'CRITICAL') { $s = 'C' }
            elseif ($sev -match 'WARNING') { $s = 'W' }
            elseif ($sev -match 'SUGGESTION') { $s = 'S' }
            if ($s -eq '') {
                if ($err -eq '') { $err = "row ${rows}: unknown Severity `"$($sevRaw.Trim())`"" }
                continue
            }
            $open = -1
            if ($sta -match '^OPEN' -or $sta -match '^FIX-TASK') { $open = 1 }
            elseif ($sta -match '^ACCEPTED-DEVIATION' -or $sta -match '^REGISTRY-UPDATED' -or $sta -match '^DISMISSED') { $open = 0 }
            if ($open -lt 0) {
                if ($err -eq '') { $err = "row ${rows}: unknown Status `"$($staRaw.Trim())`"" }
                continue
            }
            if ($open -eq 1 -and $s -eq 'C') { $co++ }
            if ($open -eq 1 -and $s -eq 'W') { $wo++ }
            continue
        }
        $inTable = $false
    }
    if ($kind -eq '' -and $err -eq '') { $err = 'missing "Kind:" header line' }
    if (-not $found -and $err -eq '') { $err = 'findings table (# | Severity | Check | Evidence | Finding | Status) not found' }
    return [PSCustomObject]@{ Kind = $kind; Rows = $rows; CritOpen = $co; WarnOpen = $wo; Err = $err }
}

$mode = Get-FeatureReviewMode
$phase = Get-IndexPhase
$governed = $false
if (Test-Path -LiteralPath $traceability -PathType Leaf) {
    foreach ($line in (Get-Content -LiteralPath $traceability -Encoding UTF8)) {
        if ($line -match '^##\s+Reviews\s*$') { $governed = $true; break }
    }
}

$status = 'pass'
$code = 0
$reasons = New-Object System.Collections.Generic.List[string]
$results = @{ conformance = $null; visual = $null }

if (-not $governed) {
    $status = 'skipped'; $reasons.Add("not v0.6-governed (traceability.md has no '## Reviews' section)")
} elseif ($mode -eq 'off') {
    $status = 'skipped'; $reasons.Add('review.feature_review is off')
} else {
    $malformed = 0; $critTotal = 0
    foreach ($kind in @('conformance', 'visual')) {
        $rf = Get-LatestReport -Kind $kind
        if (-not $rf) { continue }
        $r = Read-Report -Path $rf
        $perr = $r.Err
        if (-not $perr -and $r.Kind -ne $kind) {
            $perr = "Kind: '$($r.Kind)' does not match file name kind '$kind'"
        }
        $results[$kind] = [ordered]@{
            file = $rf; rows = $r.Rows; critical_open = $r.CritOpen; warning_open = $r.WarnOpen
            error = $(if ($perr) { $perr } else { $null })
        }
        $leaf = Split-Path -Leaf $rf
        if ($perr) {
            $malformed++
            $reasons.Add("malformed ${leaf}: $perr")
        } elseif ($r.CritOpen -gt 0) {
            $critTotal += $r.CritOpen
            $reasons.Add("$($r.CritOpen) unresolved CRITICAL finding(s) in $leaf")
        }
    }
    if ($malformed -gt 0) {
        $status = 'malformed'; $code = 4
    } elseif ($critTotal -gt 0) {
        $status = 'open_critical'; $code = 1
    } elseif ($null -eq $results['conformance']) {
        $status = 'missing_report'; $code = 3
        $reasons.Add("no conformance report in $reviewsDir (run /atomicspec.review)")
    }
    if ($code -ne 0 -and $mode -eq 'advisory') {
        $status = 'advisory'; $code = 0
    }
}

if ($Hook) {
    if ($code -ne 0 -and $phase.ToLowerInvariant() -eq 'complete') {
        $status = 'hook_block'; $code = 2
    } else {
        $code = 0
    }
}

if ($Json) {
    [PSCustomObject][ordered]@{
        feature_dir = $FeatureDir
        mode        = $mode
        governed    = $governed
        phase       = $phase
        status      = $status
        exit        = $code
        reports     = [ordered]@{ conformance = $results['conformance']; visual = $results['visual'] }
        reasons     = @($reasons)
    } | ConvertTo-Json -Compress -Depth 5
} elseif ($Hook) {
    if ($code -eq 2) {
        [Console]::Error.WriteLine('Atomic Spec review gate: feature is marked Complete but the review has not converged.')
        foreach ($r in $reasons) { [Console]::Error.WriteLine("  - $r") }
        [Console]::Error.WriteLine('Run /atomicspec.review (fresh session) and the fix tasks, then /atomicspec.review --reverify.')
    }
} else {
    [Console]::Error.WriteLine("check-review: $(Split-Path -Leaf $FeatureDir) - mode=$mode status=$status")
    foreach ($r in $reasons) { [Console]::Error.WriteLine("  - $r") }
    switch ($status) {
        'pass'     { [Console]::Error.WriteLine('OK: Review gate passed.') }
        'skipped'  { [Console]::Error.WriteLine('Review gate skipped.') }
        'advisory' { [Console]::Error.WriteLine('WARN: Review gate problems reported (advisory mode - not blocking).') }
        default    { [Console]::Error.WriteLine('FAILED: Review gate. Run /atomicspec.review (fresh session), implement the fix tasks, then /atomicspec.review --reverify.') }
    }
}

exit $code

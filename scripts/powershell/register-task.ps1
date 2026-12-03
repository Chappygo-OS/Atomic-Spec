#!/usr/bin/env pwsh
<#
.SYNOPSIS
    register-task (v0.6+) -- the ONE append-only task registration path (R6).

.DESCRIPTION
    Identical behavior to scripts/bash/register-task.sh.

    Step 1 (-Reserve) claims the next free task path and prints it:
      register-task.ps1 -Reserve -FeatureDir <dir> -Range review|change -Slug <slug> [-Json]
      review -> <dir>/tasks/T-1NN-converge-<slug>.md (T-100..T-199)
      change -> <dir>/tasks/T-2NN-change-<slug>.md   (T-200..T-299)
      The reserved path is created as an EMPTY PLACEHOLDER file (under the lock
      folder <dir>/tasks/.register-task.lock, waited for up to ~10s) so a
      concurrent or later reserve never returns the same ID. Overwrite the
      placeholder with the full task body, then -Commit it (a still-empty
      placeholder fails with exit 4). Delete it to abandon the reservation.

    Step 2 (-Commit) registers the written task file:
      register-task.ps1 -Commit <path> -Title <t> -Requirement <FR-xxx|REVIEW:<report>#<row>|CH-NNN>
                        [-Provider <name>] [-Model <m>] [-FeatureDir <dir>] [-Json]
      - task file must exist with a "## Embedded Context" section (exit 4)
      - stamp-lifecycle init -Lifecycle both -Closed -VerifyDepth deep
      - Requirement Coverage + Lifecycle Ledger rows in traceability.md
        (fallback: "## Appended Tasks (v0.6+)" table there)
      - row in index.md "## Appended Tasks (v0.6+)" (ID | Kind | Requirement | Description | Status)
      - index.md "**Phase**: Complete|Reviewing" -> "**Phase**: Implementing"
      Idempotent on re-commit.

    Exit: 0 ok, 2 usage, 3 range full / bad feature dir, 4 task file missing,
    empty placeholder or no Embedded Context, 5 stamp/write/lock failure.
#>
[CmdletBinding()]
param(
    [switch]$Reserve,
    [string]$Commit,
    [string]$FeatureDir,
    [string]$Range,
    [string]$Slug,
    [string]$Title,
    [string]$Requirement,
    [string]$Provider,
    [string]$Model,
    [switch]$Json,
    [switch]$Help
)

$ErrorActionPreference = 'Stop'

if ($Help) {
    Write-Output 'Usage:'
    Write-Output '  register-task.ps1 -Reserve -FeatureDir <dir> -Range review|change -Slug <slug> [-Json]'
    Write-Output '  register-task.ps1 -Commit <task-path> -Title <title> -Requirement <FR-xxx|REVIEW:<report>#<row>|CH-NNN>'
    Write-Output '                    [-Provider <name>] [-Model <m>] [-FeatureDir <dir>] [-Json]'
    Write-Output ''
    Write-Output '-Reserve creates the reserved file as an EMPTY PLACEHOLDER (serialized by the'
    Write-Output 'lock folder <dir>/tasks/.register-task.lock) so two reserves never return the'
    Write-Output 'same ID. Overwrite the placeholder with the full task body, then -Commit it'
    Write-Output '(an empty placeholder has no Embedded Context -> exit 4). Delete the'
    Write-Output 'placeholder to abandon the reservation.'
    Write-Output 'Exit: 0 ok, 2 usage, 3 range full / bad feature dir, 4 no task file / empty placeholder / Embedded Context, 5 stamp/write/lock failure.'
    exit 0
}

function Stop-WithCode {
    param([int]$Code, [string]$Message)
    [Console]::Error.WriteLine("ERROR: $Message")
    exit $Code
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
function Read-Lines { param([string]$Path) return @(Get-Content -LiteralPath $Path -Encoding UTF8) }
function Write-Lines {
    param([string]$Path, [System.Collections.Generic.List[string]]$Lines)
    [System.IO.File]::WriteAllText($Path, (($Lines -join "`n") + "`n"), $utf8NoBom)
}

# ===========================================================================
# -Reserve
# ===========================================================================
if ($Reserve) {
    if (-not $FeatureDir) { Stop-WithCode 2 '-Reserve requires -FeatureDir' }
    if (-not (Test-Path -LiteralPath $FeatureDir -PathType Container)) { Stop-WithCode 3 "feature dir not found: $FeatureDir" }
    switch ($Range) {
        'review' { $lo = 100; $hi = 199; $prefix = 'converge' }
        'change' { $lo = 200; $hi = 299; $prefix = 'change' }
        default  { Stop-WithCode 2 "-Range must be 'review' or 'change' (got '$Range')" }
    }
    $cleanSlug = (($Slug + '').ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
    if ($cleanSlug.Length -gt 48) { $cleanSlug = $cleanSlug.Substring(0, 48).TrimEnd('-') }
    if (-not $cleanSlug) { Stop-WithCode 2 '-Slug is required (letters/digits/hyphens)' }

    $tasksDir = Join-Path $FeatureDir 'tasks'
    # Serialize concurrent reserves: directory creation is atomic, so only one
    # process holds tasks/.register-task.lock at a time. The reserved path is
    # claimed with an empty placeholder before the lock is released.
    try {
        if (-not (Test-Path -LiteralPath $tasksDir -PathType Container)) {
            New-Item -ItemType Directory -Path $tasksDir -Force -ErrorAction Stop | Out-Null
        }
    } catch { Stop-WithCode 3 "cannot create $tasksDir" }
    $lockDir = Join-Path $tasksDir '.register-task.lock'
    $lockHeld = $false
    for ($try = 0; $try -lt 50 -and -not $lockHeld; $try++) {
        try {
            # No -Force: New-Item must FAIL when the lock folder already exists.
            New-Item -ItemType Directory -Path $lockDir -ErrorAction Stop | Out-Null
            $lockHeld = $true
        } catch {
            Start-Sleep -Milliseconds 200
        }
    }
    if (-not $lockHeld) {
        Stop-WithCode 5 "could not acquire $lockDir within ~10s (another reserve running? remove the folder if it is stale)"
    }
    $code = 0
    try {
        $max = $lo - 1
        foreach ($f in (Get-ChildItem -LiteralPath $tasksDir -File -Filter 'T-*.md')) {
            if ($f.Name -match '^T-(\d{3})-') {
                $n = [int]$Matches[1]
                if ($n -ge $lo -and $n -le $hi -and $n -gt $max) { $max = $n }
            }
        }
        $next = $max + 1
        if ($next -gt $hi) {
            if ($Json) { [PSCustomObject]@{ error = 'range full'; range = $Range; exit = 3 } | ConvertTo-Json -Compress }
            [Console]::Error.WriteLine("ERROR: range '$Range' (T-$lo..T-$hi) is full in $tasksDir")
            $code = 3
        } else {
            $id = 'T-{0:D3}' -f $next
            $rel = "tasks/$id-$prefix-$cleanSlug.md"
            $full = ($FeatureDir.TrimEnd('/', '\')) + '/' + $rel
            # Claim the ID: an empty placeholder (replaced by the real body before -Commit).
            try {
                [System.IO.File]::WriteAllText((Join-Path $tasksDir "$id-$prefix-$cleanSlug.md"), '', $utf8NoBom)
            } catch {
                [Console]::Error.WriteLine("ERROR: cannot create placeholder $full")
                $code = 5
            }
            if ($code -eq 0) {
                if ($Json) {
                    [PSCustomObject][ordered]@{ id = $id; range = $Range; path = $full; relative_path = $rel } | ConvertTo-Json -Compress
                } else {
                    Write-Output $full
                }
            }
        }
    } finally {
        Remove-Item -LiteralPath $lockDir -Force -ErrorAction SilentlyContinue
    }
    exit $code
}

# ===========================================================================
# -Commit
# ===========================================================================
if (-not $Commit) { Stop-WithCode 2 'use -Reserve or -Commit <task-path> (see -Help)' }
if (-not $Title) { Stop-WithCode 2 '-Commit requires -Title' }
if (-not $Requirement) { Stop-WithCode 2 '-Commit requires -Requirement' }
if ($Requirement -cnotmatch '^(FR-[0-9A-Za-z_-]+|REVIEW:[^#\s]+#[0-9]+|CH-[0-9]{3})$') {
    Stop-WithCode 2 "-Requirement must be FR-xxx | REVIEW:<report>#<row> | CH-NNN (got '$Requirement')"
}

$taskPath = $Commit
if (-not (Test-Path -LiteralPath $taskPath -PathType Leaf) -and $FeatureDir -and
    (Test-Path -LiteralPath (Join-Path $FeatureDir $Commit) -PathType Leaf)) {
    $taskPath = Join-Path $FeatureDir $Commit
}
if (-not (Test-Path -LiteralPath $taskPath -PathType Leaf)) {
    Stop-WithCode 4 "task file not found: $Commit (write the task body at the reserved path first)"
}
if ((Get-Item -LiteralPath $taskPath).Length -eq 0) {
    Stop-WithCode 4 "task file $Commit is still the empty -Reserve placeholder (write the full task body there first)"
}
$taskAbs = (Resolve-Path -LiteralPath $taskPath).Path
$taskName = Split-Path -Leaf $taskAbs
if ($taskName -notmatch '^(T-(\d{3}))-.+\.md$') { Stop-WithCode 2 "task file name must look like T-NNN-<slug>.md (got $taskName)" }
$taskId = $Matches[1]
$taskNum = [int]$Matches[2]
$taskDir = Split-Path -Parent $taskAbs
if ((Split-Path -Leaf $taskDir) -ne 'tasks') { Stop-WithCode 2 "task file must live in a tasks/ folder (got $taskDir)" }
$featureDirAbs = Split-Path -Parent $taskDir
$trace = Join-Path $featureDirAbs 'traceability.md'
$index = Join-Path $featureDirAbs 'index.md'

$hasEmbedded = $false
foreach ($l in (Read-Lines $taskAbs)) {
    if ($l -match ('^##\s+(' + [char]0xD83D + [char]0xDCCB + '\s*)?Embedded Context')) { $hasEmbedded = $true; break }
}
if (-not $hasEmbedded) {
    Stop-WithCode 4 "$taskName has no '## Embedded Context' section - embed the full D8 context before committing"
}

if ($taskNum -ge 100 -and $taskNum -le 199) { $kind = 'review_fix' }
elseif ($taskNum -ge 200 -and $taskNum -le 299) { $kind = 'change' }
else { $kind = 'feature'; [Console]::Error.WriteLine("WARNING: $taskId is outside the append-only ranges (T-100..T-299)") }

if ($Requirement.StartsWith('REVIEW:')) { $story = 'REVIEW' }
elseif ($Requirement.StartsWith('CH-')) { $story = $Requirement }
elseif ($kind -eq 'review_fix') { $story = 'REVIEW' }
else { $story = 'CHANGE' }

$cleanTitle = ($Title -replace "[`r`n]", '').Replace('|', '/')

if (-not $Provider) {
    if ($env:ATOMICSPEC_PROVIDER) { $Provider = $env:ATOMICSPEC_PROVIDER }
    else {
        $Provider = 'legacy'
        [Console]::Error.WriteLine("WARNING: no -Provider and ATOMICSPEC_PROVIDER unset; stamping authoring as 'legacy'")
    }
}

# --- 1. Lifecycle Markers --------------------------------------------------
$tl = Read-Lines $taskAbs
$hasBlock = $false
foreach ($l in $tl) { if ($l -match '^#{2,6}\s+Lifecycle Markers\s*$') { $hasBlock = $true; break } }
if (-not $hasBlock) {
    $out = New-Object System.Collections.Generic.List[string]
    $done = $false
    foreach ($l in $tl) {
        $out.Add($l)
        if (-not $done -and $l -match '^#\s') { $out.Add(''); $out.Add('## Lifecycle Markers'); $done = $true }
    }
    if (-not $done) { $out.Add(''); $out.Add('## Lifecycle Markers') }
    try { Write-Lines $taskAbs $out } catch { Stop-WithCode 5 "could not add Lifecycle Markers heading to $taskName" }
}
$stampArgs = @{ Command = 'init'; Artifact = $taskAbs; Lifecycle = 'both'; Closed = $true; Provider = $Provider; VerifyDepth = 'deep'; Quiet = $true }
if ($Model) { $stampArgs['Model'] = $Model }
$global:LASTEXITCODE = 0
try {
    & (Join-Path $PSScriptRoot 'stamp-lifecycle.ps1') @stampArgs
} catch {
    Stop-WithCode 5 "stamp-lifecycle init failed for ${taskName}: $($_.Exception.Message)"
}
if ($LASTEXITCODE -ne 0) { Stop-WithCode 5 "stamp-lifecycle init failed for $taskName (exit $LASTEXITCODE)" }

$authEnd = '—'
foreach ($l in (Read-Lines $taskAbs)) {
    if ($l -match '^-\s+Authored end:\s+(.+)$') { $authEnd = $Matches[1].Trim(); break }
}
$now = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')

# --- helpers (mirror the awk helpers in register-task.sh) -------------------
# Insert $Row after the last table line of the H2 section matching $Heading.
# Section without a table: header + row right after the heading.
# Returns $false when the section does not exist.
function Add-RowToSection {
    param([string]$Path, [string]$Heading, [string]$Row, [string[]]$Header = @())
    $lines = Read-Lines $Path
    $hl = -1; $last = -1; $sec = $false
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($hl -lt 0 -and $lines[$i] -match $Heading) { $hl = $i; $sec = $true; continue }
        if ($sec -and $lines[$i] -match '^#{1,2}\s') { $sec = $false }
        if ($sec -and $lines[$i] -match '^\s*\|') { $last = $i }
    }
    if ($hl -lt 0) { return $false }
    $out = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $out.Add($lines[$i])
        if ($last -ge 0 -and $i -eq $last) { $out.Add($Row) }
        if ($last -lt 0 -and $i -eq $hl) { $out.Add(''); foreach ($h in $Header) { $out.Add($h) }; $out.Add($Row) }
    }
    try { Write-Lines $Path $out } catch { Stop-WithCode 5 "write failed: $Path" }
    return $true
}

# Does a table row start with $First (first cell) and contain $Needle?
function Test-TableRow {
    param([string]$Path, [string]$First, [string]$Needle)
    foreach ($l in (Read-Lines $Path)) {
        if ($l -match '^\s*\|') {
            $rest = $l -replace '^\s*\|\s*', ''
            if ($rest.StartsWith($First, [System.StringComparison]::Ordinal) -and
                $l.IndexOf($Needle, [System.StringComparison]::Ordinal) -ge 0) { return $true }
        }
    }
    return $false
}

function Add-SectionAtEnd {
    param([string]$Path, [string[]]$Header, [string]$Row)
    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($l in (Read-Lines $Path)) { $lines.Add($l) }
    $lines.Add(''); $lines.Add('## Appended Tasks (v0.6+)'); $lines.Add('')
    foreach ($h in $Header) { $lines.Add($h) }
    $lines.Add($Row)
    try { Write-Lines $Path $lines } catch { Stop-WithCode 5 "write failed: $Path" }
}

$traceRowsAdded = 0
$indexRowAdded = $false
$phaseReverted = $false
$appendedHeader = @('| Task | Requirement | Title | State |', '|------|-------------|-------|-------|')
$appendedHeading = '^##\s+Appended Tasks \(v0\.6\+\)'
$pending = [string][char]0xD83D + [char]0xDD34

# --- 2. traceability.md ----------------------------------------------------
if (Test-Path -LiteralPath $trace -PathType Leaf) {
    $covRow = "| $story | — | $Requirement | $taskId | $pending Pending |"
    if (-not (Test-TableRow $trace "$story " "| $taskId |") -and -not (Test-TableRow $trace "$taskId " $Requirement)) {
        if (Add-RowToSection -Path $trace -Heading '^##\s.*Requirement Coverage' -Row $covRow) {
            $traceRowsAdded++
        } else {
            $row = "| $taskId | $Requirement | $cleanTitle | authored |"
            if (-not (Add-RowToSection -Path $trace -Heading $appendedHeading -Row $row -Header $appendedHeader)) {
                Add-SectionAtEnd -Path $trace -Header $appendedHeader -Row $row
            }
            $traceRowsAdded++
        }
    }
    $ledgerRow = "| $taskId | authored | $authEnd | — | deep | $now |"
    if (-not (Test-TableRow $trace "$taskId " '|')) {
        if (Add-RowToSection -Path $trace -Heading '^##\s.*Lifecycle Ledger' -Row $ledgerRow) { $traceRowsAdded++ }
    }
} else {
    [Console]::Error.WriteLine("WARNING: $trace not found - traceability rows skipped")
}

# --- 3. index.md -----------------------------------------------------------
if (Test-Path -LiteralPath $index -PathType Leaf) {
    $idxRow = "| [$taskId](./tasks/$taskName) | $kind | $Requirement | $cleanTitle | $pending Todo |"
    $idxHeader = @('| ID | Kind | Requirement | Description | Status |', '|----|------|-------------|-------------|--------|')
    $idxText = [System.IO.File]::ReadAllText($index)
    if ($idxText.IndexOf("[$taskId](", [System.StringComparison]::Ordinal) -lt 0) {
        if (-not (Add-RowToSection -Path $index -Heading $appendedHeading -Row $idxRow -Header $idxHeader)) {
            Add-SectionAtEnd -Path $index -Header $idxHeader -Row $idxRow
        }
        $indexRowAdded = $true
    }
    $lines = Read-Lines $index
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($l in $lines) {
        if ($l -cmatch '^\*\*Phase\*\*:\s*(Complete|Reviewing)\b') { $out.Add('**Phase**: Implementing'); $phaseReverted = $true }
        else { $out.Add($l) }
    }
    if ($phaseReverted) {
        try { Write-Lines $index $out } catch { Stop-WithCode 5 "write failed: $index" }
    }
} else {
    [Console]::Error.WriteLine("WARNING: $index not found - queue row skipped")
}

if ($Json) {
    [PSCustomObject][ordered]@{
        task = $taskAbs; id = $taskId; kind = $kind; requirement = $Requirement; stamped = $true
        traceability_rows_added = $traceRowsAdded; index_row_added = $indexRowAdded; phase_reverted = $phaseReverted
    } | ConvertTo-Json -Compress
} else {
    $state = if ($indexRowAdded) { 'added' } else { 'present' }
    [Console]::Error.WriteLine("Registered $taskId ($kind, $Requirement): traceability rows +$traceRowsAdded, index row $state, phase reverted: $phaseReverted")
}
exit 0

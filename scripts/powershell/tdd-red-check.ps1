#!/usr/bin/env pwsh
<#
.SYNOPSIS
    tdd-red-check (v0.6+) -- prove a TDD "red" task's test actually fails.

.DESCRIPTION
    Reads the task file's **Command**: line, runs it from the repository root
    (cmd.exe /c on Windows, sh -c elsewhere) and classifies the result.
    Identical classification to scripts/bash/tdd-red-check.sh:

      exit 0  RED proven: non-zero exit AND a failing test/assertion named in
              the output. A "### RED evidence" block (UTC timestamp, command,
              exit code, last 20 output lines) is appended under the task's
              "## Completion Log" section.
      exit 1  NOT red: the command passed. No evidence written.
      exit 2  error / inconclusive. Classification order:
              1. not runnable (exit 126/127/9009, "command not found", "is not
                 recognized as", "not found in PATH") or timeout: ALWAYS exit 2;
              2. a failing test/assertion is named: RED (exit 0) - runtime
                 errors inside a named failing test (FileNotFoundError ...)
                 are genuine reds;
              3. import/compile errors with no named failing test: exit 2 with
                 a hint to create a minimal stub of the unit under test;
              4. otherwise: exit 2.

    The evidence block preserves the task file's line endings (LF or CRLF).

    Env ATOMICSPEC_TDD_TIMEOUT = seconds before the command is killed (default 300).

.PARAMETER TaskFile
    Path to the task file (tasks/T-XXX-*.md).

.PARAMETER Json
    Emit a JSON result.

.EXAMPLE
    .\tdd-red-check.ps1 specs/001-demo/tasks/T-010-red-login.md -Json
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$TaskFile,
    [switch]$Json,
    [switch]$Help
)

$ErrorActionPreference = 'Stop'

if ($Help) {
    Write-Output 'Usage: tdd-red-check.ps1 <task-file> [-Json]'
    Write-Output '  exit 0  RED proven, "### RED evidence" appended to the Completion Log'
    Write-Output '  exit 1  command passed (test is not red)'
    Write-Output '  exit 2  error / inconclusive'
    exit 0
}

$script:Command = ''
$script:Rc = $null
$script:Result = ''
$script:Reason = ''
$script:Evidence = $false

function Complete-Run {
    param([int]$Code)
    if ($Json) {
        [PSCustomObject][ordered]@{
            task             = $TaskFile
            command          = $script:Command
            exit_code        = $script:Rc
            result           = $script:Result
            reason           = $script:Reason
            evidence_written = $script:Evidence
            exit             = $Code
        } | ConvertTo-Json -Compress
    } else {
        switch ($Code) {
            0 { [Console]::Error.WriteLine("RED proven: $($script:Reason)") }
            1 { [Console]::Error.WriteLine("NOT RED: $($script:Reason)") }
            default { [Console]::Error.WriteLine("INCONCLUSIVE: $($script:Reason)") }
        }
    }
    exit $Code
}

if (-not $TaskFile) {
    $script:Result = 'inconclusive'; $script:Reason = 'missing <task-file> argument'; Complete-Run 2
}
if (-not (Test-Path -LiteralPath $TaskFile -PathType Leaf)) {
    $script:Result = 'inconclusive'; $script:Reason = "task file not found: $TaskFile"; Complete-Run 2
}
$taskAbs = (Resolve-Path -LiteralPath $TaskFile).Path
$taskLines = @(Get-Content -LiteralPath $taskAbs -Encoding UTF8)

# Parse the first **Command**: line, strip backticks + whitespace.
foreach ($line in $taskLines) {
    if ($line -match '^\s*\*\*Command\*\*:(.*)$') {
        $script:Command = $Matches[1].Replace('`', '').Trim()
        break
    }
}
if (-not $script:Command -or $script:Command.StartsWith('[')) {
    $script:Result = 'inconclusive'; $script:Reason = "no runnable **Command**: line in $TaskFile"; Complete-Run 2
}

# Repo root = git toplevel of the task file's folder, else common.ps1 fallback.
$taskDir = Split-Path -Parent $taskAbs
$repoRoot = $null
Push-Location -LiteralPath $taskDir
try {
    $top = & git rev-parse --show-toplevel 2>$null
    if ($LASTEXITCODE -eq 0 -and $top) { $repoRoot = ($top | Select-Object -First 1).Trim() }
} catch { $repoRoot = $null } finally { Pop-Location }
if (-not $repoRoot) {
    . "$PSScriptRoot/common.ps1"
    $repoRoot = Get-RepoRoot
}

# --- Run -------------------------------------------------------------------
$timeoutSecs = 300
if ($env:ATOMICSPEC_TDD_TIMEOUT -match '^\d+$') { $timeoutSecs = [int]$env:ATOMICSPEC_TDD_TIMEOUT }

$isWin = ($env:OS -eq 'Windows_NT')
$psi = New-Object System.Diagnostics.ProcessStartInfo
if ($isWin) {
    $psi.FileName = $env:ComSpec
    if (-not $psi.FileName) { $psi.FileName = 'cmd.exe' }
    $psi.Arguments = '/d /s /c "' + $script:Command + '"'
} else {
    $psi.FileName = '/bin/sh'
    $psi.Arguments = '-c "' + $script:Command.Replace('\', '\\').Replace('"', '\"') + '"'
}
$psi.WorkingDirectory = $repoRoot
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.RedirectStandardInput = $true
$psi.CreateNoWindow = $true

$timedOut = $false
$output = ''
try {
    $proc = [System.Diagnostics.Process]::Start($psi)
    $proc.StandardInput.Close()
    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()
    if (-not $proc.WaitForExit($timeoutSecs * 1000)) {
        $timedOut = $true
        try { $proc.Kill() } catch { }
        $proc.WaitForExit()
    }
    $output = $outTask.Result + $errTask.Result
    $script:Rc = $proc.ExitCode
} catch {
    $script:Result = 'inconclusive'; $script:Reason = "could not start the command: $($_.Exception.Message)"; Complete-Run 2
}

$clean = ($output -replace "\x1b\[[0-9;]*[A-Za-z]", '') -replace "`r", ''

# --- Classify (same pattern sets as tdd-red-check.sh; case-sensitive) --------
$notRunnableRe = 'command not found|is not recognized as|not found in PATH'
$compileRe = 'SyntaxError|error TS[0-9]+|[Cc]annot find module|ModuleNotFoundError|ImportError|error\[E[0-9]+\]|could not compile|[Cc]ompilation (failed|error)|error CS[0-9]+|Build FAILED|IndentationError|ParseError'
$failRe = '(^|[^A-Za-z])FAIL(ED|URES?)?([^A-Za-z]|$)|[0-9]+ (failed|failing|failures?)|--- FAIL|AssertionError|[Aa]ssert(ion)? ?[Ff]ail|panicked|Expected|' +
          [char]0x2715 + '|' + [char]0x2717 + '|' + [char]0x00D7 +
          '|Failures: [1-9]|Failed[!:]|XCTAssert|Test Case .* failed|not ok [0-9]'
$strongRe = 'AssertionError|[Aa]ssert(ion)? ?[Ff]ail|Expected|panicked|--- FAIL|' + [char]0x2715 +
            '|Failures: [1-9]|Tests: +[1-9][0-9]* failed|passed, [1-9][0-9]* failed|FAILED [^ ]+::[^ ]+|Failed[!:]|XCTAssert|Test Case .* failed|not ok [0-9]'
$stubHint = 'The test fails on import/compile, not on an assertion. In test-first mode the red task should also create a minimal stub of the unit under test (signature only, throwing/returning a placeholder) so the test reaches its assertion.'
$mOpt = [System.Text.RegularExpressions.RegexOptions]::Multiline

function Test-Out { param([string]$Re) return [regex]::IsMatch($clean, $Re, $mOpt) }

if ($timedOut) {
    $script:Result = 'inconclusive'; $script:Reason = "command timed out after ${timeoutSecs}s"; Complete-Run 2
}
if ($script:Rc -eq 0) {
    $script:Result = 'not_red'
    $script:Reason = "command passed (exit 0) - the test does not fail, so it doesn't test the new behavior yet"
    Complete-Run 1
}
# 1. Command-not-found class: ALWAYS inconclusive.
if (@(126, 127, 9009) -contains $script:Rc) {
    $script:Result = 'inconclusive'; $script:Reason = "command not runnable (exit $($script:Rc))"; Complete-Run 2
}
if (Test-Out $notRunnableRe) {
    $script:Result = 'inconclusive'; $script:Reason = "command not runnable (command not found in output) - exit $($script:Rc)"; Complete-Run 2
}
# 2. Named failing test/assertion -> RED. 3. import/compile -> stub hint. 4. else.
# With compile/import errors present, suite/build-level markers ("FAIL x.test.ts",
# "Build FAILED") do not name a test; only the stronger subset counts then.
$hasCompile = Test-Out $compileRe
$namedRe = $failRe
if ($hasCompile) { $namedRe = $strongRe }
if (-not (Test-Out $namedRe)) {
    if ($hasCompile) {
        $script:Result = 'inconclusive'; $script:Reason = "import/compile error, no failing test named - exit $($script:Rc). $stubHint"; Complete-Run 2
    }
    $script:Result = 'inconclusive'; $script:Reason = "non-zero exit ($($script:Rc)) but no failing test/assertion named in output"; Complete-Run 2
}

# --- RED proven -> append evidence under ## Completion Log ------------------
$ts = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
$outLines = @($clean.TrimEnd("`n") -split "`n")
$tail = @($outLines | Select-Object -Last 20) | ForEach-Object { $_.Replace('```', "'''") }
$fence = '```'
$block = @('', '### RED evidence', '', "- Timestamp: $ts", "- Command: ``$($script:Command)``", "- Exit code: $($script:Rc)", '', "${fence}text") + @($tail) + @($fence)

$newLines = New-Object System.Collections.Generic.List[string]
$inSec = $false; $done = $false; $hasSection = $false
foreach ($line in $taskLines) {
    if (-not $done -and -not $inSec -and $line -match '^##\s.*Completion Log') {
        $inSec = $true; $hasSection = $true; $newLines.Add($line); continue
    }
    if ($inSec -and $line -match '^##?\s') {
        foreach ($b in $block) { $newLines.Add($b) }
        $newLines.Add('')
        $inSec = $false; $done = $true
    }
    $newLines.Add($line)
}
if ($inSec -and -not $done) { foreach ($b in $block) { $newLines.Add($b) }; $done = $true }
if (-not $hasSection) {
    $newLines.Add('')
    $newLines.Add(([string][char]0xD83D + [char]0xDCDD + ' Completion Log').Insert(0, '## '))
    foreach ($b in $block) { $newLines.Add($b) }
}

try {
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    # Preserve the task file's line endings (CRLF stays CRLF).
    $eol = "`n"
    if ([System.IO.File]::ReadAllText($taskAbs).Contains("`r`n")) { $eol = "`r`n" }
    [System.IO.File]::WriteAllText($taskAbs, (($newLines -join $eol) + $eol), $utf8NoBom)
    $script:Evidence = $true
} catch {
    $script:Result = 'inconclusive'; $script:Reason = "RED observed but evidence could not be written to $TaskFile"; Complete-Run 2
}

$script:Result = 'red'
$script:Reason = "command failed (exit $($script:Rc)) with a failing test named; evidence written to $TaskFile"
Complete-Run 0

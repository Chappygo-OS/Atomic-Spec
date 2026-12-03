#!/usr/bin/env bash
#
# tdd-red-check (v0.6+) — prove a TDD "red" task's test actually fails.
#
# Reads the task file's `**Command**: `...`` line (under `## ✅ Verification`),
# runs it from the repository root, and classifies the result:
#
#   exit 0  RED proven — the command exited non-zero AND its output names a
#           failing test / assertion. A `### RED evidence` block (UTC timestamp,
#           command, exit code, last 20 output lines) is appended under the
#           task's `## 📝 Completion Log` section.
#   exit 1  NOT red — the command passed, so the test does not exercise the new
#           behavior yet (or it was implemented already). No evidence written.
#   exit 2  error / inconclusive. Classification order:
#             1. command not runnable — exit 126/127/9009, "command not found",
#                "is not recognized as", "not found in PATH" (ALWAYS exit 2,
#                even if the output also mentions a failure), or a timeout;
#             2. a failing test / assertion is named → RED (exit 0). Runtime
#                errors inside a named failing test (e.g. pytest
#                `FAILED t.py::test_x - FileNotFoundError: No such file`) are
#                genuine reds;
#             3. import / compile errors (Cannot find module,
#                ModuleNotFoundError, ImportError, SyntaxError, error TS...)
#                with no named failing test → exit 2: the test never reached
#                its assertion — in test-first mode the red task should also
#                create a minimal stub of the unit under test;
#             4. otherwise (non-zero exit, nothing named) → exit 2.
#           No evidence written.
#
# The evidence block preserves the task file's line endings (LF or CRLF).
#
# Used by /atomicspec.implement §4.4 for tasks with `**TDD Phase**: red`
# (registry testing.approach: test_first) and by /atomicspec.change for the
# reproduce-first test.
#
# USAGE
#   tdd-red-check.sh <task-file> [--json]
#
# ENV
#   ATOMICSPEC_TDD_TIMEOUT  seconds before the command is killed (default 300;
#                           only enforced when `timeout`/`gtimeout` exists)

set -u

JSON_MODE=false
TASK_FILE=""

usage() {
    cat << 'EOF'
Usage: tdd-red-check.sh <task-file> [--json]

Runs the task's **Command** and proves it fails for the right reason (RED).
  exit 0  RED proven, `### RED evidence` appended to the task's Completion Log
  exit 1  command passed (test is not red)
  exit 2  error / inconclusive (not runnable, compile error, no failing test named)
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --json) JSON_MODE=true; shift ;;
        --help|-h) usage; exit 0 ;;
        -*) echo "ERROR: unknown flag '$1'. See --help." >&2; exit 2 ;;
        *)
            if [[ -n "$TASK_FILE" ]]; then echo "ERROR: only one task file allowed" >&2; exit 2; fi
            TASK_FILE="$1"; shift ;;
    esac
done

json_escape() {
    local s="$1"
    s="${s//\\/\\\\}"
    s="${s//\"/\\\"}"
    s="${s//$'\t'/\\t}"
    s="${s//$'\r'/}"
    s="${s//$'\n'/\\n}"
    printf '%s' "$s"
}

COMMAND=""
RC=""
RESULT=""
REASON=""
EVIDENCE=false

finish() {
    local code="$1"
    if $JSON_MODE; then
        local rc_json="null"
        [[ -n "$RC" ]] && rc_json="$RC"
        printf '{"task":"%s","command":"%s","exit_code":%s,"result":"%s","reason":"%s","evidence_written":%s,"exit":%d}\n' \
            "$(json_escape "$TASK_FILE")" "$(json_escape "$COMMAND")" "$rc_json" "$RESULT" \
            "$(json_escape "$REASON")" "$EVIDENCE" "$code"
    else
        case "$code" in
            0) echo "✅ RED proven: $REASON" >&2 ;;
            1) echo "❌ NOT RED: $REASON" >&2 ;;
            *) echo "⚠ INCONCLUSIVE: $REASON" >&2 ;;
        esac
    fi
    exit "$code"
}

[[ -z "$TASK_FILE" ]] && { RESULT="inconclusive"; REASON="missing <task-file> argument"; usage >&2; finish 2; }
[[ -f "$TASK_FILE" ]] || { RESULT="inconclusive"; REASON="task file not found: $TASK_FILE"; finish 2; }

# ---------------------------------------------------------------------------
# Parse **Command**: line (first one), strip backticks + whitespace.
# ---------------------------------------------------------------------------
COMMAND=$(grep -m1 -E '^[[:space:]]*\*\*Command\*\*:' "$TASK_FILE" 2>/dev/null | tr -d '\r')
COMMAND="${COMMAND#*\*\*Command\*\*:}"
COMMAND="${COMMAND//\`/}"
COMMAND="${COMMAND#"${COMMAND%%[![:space:]]*}"}"
COMMAND="${COMMAND%"${COMMAND##*[![:space:]]}"}"
if [[ -z "$COMMAND" || "${COMMAND:0:1}" == "[" ]]; then
    RESULT="inconclusive"; REASON="no runnable **Command**: line in $TASK_FILE"
    finish 2
fi

# Repo root = git toplevel of the task file's location, else common.sh fallback.
TASK_DIR="$(CDPATH="" cd "$(dirname "$TASK_FILE")" && pwd)"
TASK_FILE_ABS="$TASK_DIR/$(basename "$TASK_FILE")"
REPO_ROOT=$(cd "$TASK_DIR" && git rev-parse --show-toplevel 2>/dev/null || true)
if [[ -z "$REPO_ROOT" ]]; then
    SCRIPT_DIR="$(CDPATH="" cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    # shellcheck source=common.sh
    source "$SCRIPT_DIR/common.sh"
    REPO_ROOT=$(get_repo_root)
fi

# ---------------------------------------------------------------------------
# Run
# ---------------------------------------------------------------------------
TIMEOUT_SECS="${ATOMICSPEC_TDD_TIMEOUT:-300}"
TIMEOUT_BIN=""
if command -v timeout >/dev/null 2>&1; then TIMEOUT_BIN="timeout"
elif command -v gtimeout >/dev/null 2>&1; then TIMEOUT_BIN="gtimeout"
fi

OUT_FILE=$(mktemp 2>/dev/null || echo "${TMPDIR:-/tmp}/tdd-red-check.$$")
trap 'rm -f "$OUT_FILE"' EXIT

if [[ -n "$TIMEOUT_BIN" ]]; then
    (cd "$REPO_ROOT" && "$TIMEOUT_BIN" "$TIMEOUT_SECS" bash -c "$COMMAND") > "$OUT_FILE" 2>&1 < /dev/null
else
    (cd "$REPO_ROOT" && bash -c "$COMMAND") > "$OUT_FILE" 2>&1 < /dev/null
fi
RC=$?

# Strip ANSI colour codes and CRs before matching.
CLEAN_OUT=$(sed -e 's/\x1b\[[0-9;]*[A-Za-z]//g' -e 's/\r$//' "$OUT_FILE" 2>/dev/null)

# ---------------------------------------------------------------------------
# Classify (same pattern sets as tdd-red-check.ps1)
# ---------------------------------------------------------------------------
# Command-not-found class: the command never ran. Always inconclusive.
NOT_RUNNABLE_RE='command not found|is not recognized as|not found in PATH'
# Compile / syntax / import errors: the test never reached its assertion.
COMPILE_RE='SyntaxError|error TS[0-9]+|[Cc]annot find module|ModuleNotFoundError|ImportError|error\[E[0-9]+\]|could not compile|[Cc]ompilation (failed|error)|error CS[0-9]+|Build FAILED|IndentationError|ParseError'
# Failing test named (jest/vitest/pytest/go/cargo/junit/rspec/phpunit/dotnet/xctest).
FAIL_RE='(^|[^A-Za-z])FAIL(ED|URES?)?([^A-Za-z]|$)|[0-9]+ (failed|failing|failures?)|--- FAIL|AssertionError|[Aa]ssert(ion)? ?[Ff]ail|panicked|Expected|✕|✗|×|Failures: [1-9]|Failed[!:]|XCTAssert|Test Case .* failed|not ok [0-9]'
# When compile/import errors are present, suite- or build-level markers
# ("FAIL src/x.test.ts" next to "Cannot find module", "Build FAILED") do not
# name a test; only this stronger subset counts as a named failing test then.
STRONG_RE='AssertionError|[Aa]ssert(ion)? ?[Ff]ail|Expected|panicked|--- FAIL|✕|Failures: [1-9]|Tests: +[1-9][0-9]* failed|passed, [1-9][0-9]* failed|FAILED [^ ]+::[^ ]+|Failed[!:]|XCTAssert|Test Case .* failed|not ok [0-9]'
STUB_HINT="The test fails on import/compile, not on an assertion. In test-first mode the red task should also create a minimal stub of the unit under test (signature only, throwing/returning a placeholder) so the test reaches its assertion."

out_matches() { printf '%s\n' "$CLEAN_OUT" | grep -qE -- "$1"; }

if [[ $RC -eq 0 ]]; then
    RESULT="not_red"
    REASON="command passed (exit 0) — the test does not fail, so it doesn't test the new behavior yet"
    finish 1
fi
# 1. Command-not-found class / timeout: ALWAYS inconclusive.
if [[ -n "$TIMEOUT_BIN" && $RC -eq 124 ]]; then
    RESULT="inconclusive"; REASON="command timed out after ${TIMEOUT_SECS}s"; finish 2
fi
if [[ $RC -eq 126 || $RC -eq 127 || $RC -eq 9009 ]]; then
    RESULT="inconclusive"; REASON="command not runnable (exit $RC)"; finish 2
fi
if out_matches "$NOT_RUNNABLE_RE"; then
    RESULT="inconclusive"; REASON="command not runnable (command not found in output) — exit $RC"; finish 2
fi
# 2. Named failing test/assertion → RED. 3. import/compile → stub hint. 4. else.
HAS_COMPILE=false
out_matches "$COMPILE_RE" && HAS_COMPILE=true
NAMED_RE="$FAIL_RE"
$HAS_COMPILE && NAMED_RE="$STRONG_RE"
if ! out_matches "$NAMED_RE"; then
    if $HAS_COMPILE; then
        RESULT="inconclusive"; REASON="import/compile error, no failing test named — exit $RC. $STUB_HINT"; finish 2
    fi
    RESULT="inconclusive"; REASON="non-zero exit ($RC) but no failing test/assertion named in output"; finish 2
fi

# ---------------------------------------------------------------------------
# RED proven → append evidence under ## 📝 Completion Log
# ---------------------------------------------------------------------------
TS=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
TAIL=$(printf '%s\n' "$CLEAN_OUT" | tail -n 20 | sed 's/```/'"'''"'/g')
# Preserve the task file's line endings: a CRLF file gets CRLF block lines.
# (tr, not grep: Windows grep/awk builds strip CRs in text mode. BINMODE=3
# keeps gawk-on-Windows from stripping/adding CRs; other awks ignore it.)
EOL=""
if [[ $(tr -cd '\r' < "$TASK_FILE_ABS" 2>/dev/null | wc -c) -gt 0 ]]; then EOL=$'\r'; fi
BLOCK_FILE=$(mktemp 2>/dev/null || echo "${TMPDIR:-/tmp}/tdd-red-block.$$")
{
    printf '\n### RED evidence\n\n'
    printf -- '- Timestamp: %s\n' "$TS"
    printf -- '- Command: `%s`\n' "$COMMAND"
    printf -- '- Exit code: %s\n\n' "$RC"
    printf '```text\n%s\n```\n' "$TAIL"
} | LC_ALL=C awk -v BINMODE=3 -v eol="$EOL" '{ sub(/\r$/, ""); printf "%s%s\n", $0, eol }' > "$BLOCK_FILE"

TMP_TASK="${TASK_FILE_ABS}.tmp-red-$$"
# LC_ALL=C: byte-wise matching of the emoji heading ("## 📝 Completion Log").
# `##?` rather than an interval expression: old mawk has no `{1,2}` support.
if LC_ALL=C grep -qE '^##[[:space:]].*Completion Log' "$TASK_FILE_ABS"; then
    # Insert at the end of the Completion Log section (before the next H1/H2 or
    # EOF), leaving a blank line between the block and the next heading.
    LC_ALL=C awk -v BINMODE=3 -v bf="$BLOCK_FILE" -v eol="$EOL" '
        function emit() { while ((getline l < bf) > 0) print l; close(bf); done = 1 }
        /^##[[:space:]].*Completion Log/ && !done { insec = 1; print; next }
        insec && /^##?[[:space:]]/ { emit(); printf "%s\n", eol; insec = 0 }
        { print }
        END { if (insec && !done) emit() }
    ' "$TASK_FILE_ABS" > "$TMP_TASK"
else
    { cat "$TASK_FILE_ABS"; printf '%s\n## 📝 Completion Log%s\n' "$EOL" "$EOL"; cat "$BLOCK_FILE"; } > "$TMP_TASK"
fi
rm -f "$BLOCK_FILE"
if mv "$TMP_TASK" "$TASK_FILE_ABS"; then
    EVIDENCE=true
else
    rm -f "$TMP_TASK"
    RESULT="inconclusive"; REASON="RED observed but evidence could not be written to $TASK_FILE"; finish 2
fi

RESULT="red"
REASON="command failed (exit $RC) with a failing test named; evidence written to $TASK_FILE"
finish 0

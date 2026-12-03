#!/usr/bin/env bash
#
# Reverse-traceability check (v0.2+) — closes the "silent scope creep" loop.
#
# Walks every file touched by the current feature branch and verifies that it
# appears in `<FEATURE_DIR>/traceability.md`. Files that don't (the "Docker
# without asking" class — config or scaffolding the AI created that no FR
# demanded) are reported as ORPHANS.
#
# v0.6+: this gate ENFORCES by default (orphans exit 1). It shipped warn-only
# in v0.2.0 with a promise to flip in v0.2.1, which never shipped; v0.6 keeps
# that promise. Pass `--warn-only` for the legacy behavior (e.g. while cleaning
# up pre-v0.6 orphans). `--enforce` is still accepted as a no-op.
#
# Exempt patterns: feature artifacts (the spec/plan/tasks themselves),
# framework files, CI, and registry files — these don't need to map to a
# task because they ARE the framework or the feature artifacts.
#
# v0.6+ (R9): paths listed in specs/_defaults/adhoc-log.md (Tier 1 "Fast"
# work, `date | provider | files | why`) or in the `## Files` section of any
# specs/**/changes/CH-*.md change record also count as mapped.
#
# USAGE
#   check-traceability.sh [--warn-only] [--json] [--feature-dir <dir>]
#   (--feature-dir, v0.6+: explicit feature folder, e.g. specs/_changes; skips
#    the feature-branch check)
#
# OUTPUTS
#   Text mode: human-readable report with orphan list and remediation hint.
#   JSON mode: { "total": N, "mapped": M, "orphans": [...], "exempt": K }
#
# EXIT CODES
#   0 — no orphans, or --warn-only set and orphans were only warnings
#   1 — orphans found (default enforce mode, text and --json)
#   2 — usage / setup error (no git, no traceability.md, etc.)

set -e

ENFORCE=true
JSON_MODE=false
FEATURE_DIR_ARG=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --enforce)   ENFORCE=true; shift ;;
        --warn-only) ENFORCE=false; shift ;;
        --json)    JSON_MODE=true; shift ;;
        --feature-dir)
            [[ $# -lt 2 ]] && { echo "ERROR: --feature-dir needs a value" >&2; exit 2; }
            FEATURE_DIR_ARG="$2"; shift 2 ;;
        --help|-h)
            cat << 'EOF'
Usage: check-traceability.sh [--warn-only] [--json] [--feature-dir <dir>]

Verifies every file in the current feature branch is referenced in
traceability.md. Default (v0.6+) fails on orphans; pass --warn-only to only report.
EOF
            exit 0 ;;
        *) echo "ERROR: unknown flag '$1'. See --help." >&2; exit 2 ;;
    esac
done

SCRIPT_DIR="$(CDPATH="" cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_feature_paths
if [[ -n "$FEATURE_DIR_ARG" ]]; then
    [[ -d "$FEATURE_DIR_ARG" ]] || { echo "ERROR: feature dir not found: $FEATURE_DIR_ARG" >&2; exit 2; }
    FEATURE_DIR="$(CDPATH="" cd "$FEATURE_DIR_ARG" && pwd)"
    TRACEABILITY="$FEATURE_DIR/traceability.md"
else
    check_feature_branch "$CURRENT_BRANCH" "$HAS_GIT" || exit 2
fi

if [[ ! -f "$TRACEABILITY" ]]; then
    if $JSON_MODE; then
        printf '{"error":"traceability.md not found","feature_dir":"%s"}\n' "$FEATURE_DIR"
    else
        echo "ERROR: $TRACEABILITY not found" >&2
        echo "Run /atomicspec.tasks first — traceability.md is generated there." >&2
    fi
    exit 2
fi

# Find the merge base with the main branch. If we can't find one, fall back
# to comparing against the previous commit (less ideal, but works for spike
# branches without a clear parent). In rare criss-cross-merge cases
# git merge-base returns multiple lines — take the first.
MERGE_BASE=""
for base_branch in main master; do
    if git rev-parse --verify "$base_branch" >/dev/null 2>&1; then
        MERGE_BASE=$(git merge-base HEAD "$base_branch" 2>/dev/null | head -1 || true)
        [[ -n "$MERGE_BASE" ]] && break
    fi
done

if [[ -z "$MERGE_BASE" ]]; then
    MERGE_BASE=$(git rev-parse HEAD~1 2>/dev/null || true)
fi

# Parse `git status --porcelain -z -uall` — NUL-separated, never quoted, so
# paths with spaces / non-ASCII are exact, and -uall lists every untracked
# file inside a new folder individually. Records are `XY <path>`; a rename or
# copy (X or Y = R/C) is `XY <new>` followed by a separate `<old>` record,
# which is skipped (the destination is the touched file).
porcelain_paths() {
    local rec xy skip_next=false
    while IFS= read -r -d '' rec; do
        if $skip_next; then skip_next=false; continue; fi
        [[ ${#rec} -lt 4 ]] && continue
        xy="${rec:0:2}"
        case "$xy" in R*|C*|?R|?C) skip_next=true ;; esac
        printf '%s\n' "${rec:3}"
    done < <(git -c core.quotepath=off status --porcelain -z -uall 2>/dev/null || true)
}

diff_paths() {
    git -c core.quotepath=off diff --name-only -z "$MERGE_BASE" HEAD 2>/dev/null | tr '\0' '\n' || true
}

if [[ -z "$MERGE_BASE" ]]; then
    $JSON_MODE || echo "WARNING: cannot determine merge base; comparing against working tree only" >&2
    CHANGED_FILES=$(porcelain_paths)
else
    CHANGED_FILES=$(printf '%s\n%s\n' "$(diff_paths)" "$(porcelain_paths)")
fi

# Dedupe + filter empty lines (|| true suppresses grep's exit 1 on no matches under set -e)
CHANGED_FILES=$(printf '%s\n' "$CHANGED_FILES" | sort -u | grep -v '^$' || true)

# Files exempt from traceability — these are feature artifacts, framework
# files, or operational concerns that aren't expected to map to a task.
is_exempt() {
    local f="$1"
    case "$f" in
        specs/*)                return 0 ;;  # spec/plan/tasks/traceability for this OR sibling features
        .specify/*)             return 0 ;;  # framework knowledge + subagents + scripts
        .claude/*|.github/*|.cursor/*|.gemini/*|.windsurf/*) return 0 ;;
        .gitignore|.gitattributes) return 0 ;;
        memory/*)               return 0 ;;  # framework constitution
        CHANGELOG.md|README.md) return 0 ;;  # release-time documentation updates
        package-lock.json|yarn.lock|pnpm-lock.yaml|Cargo.lock|go.sum|uv.lock|poetry.lock) return 0 ;;
    esac
    return 1
}

# Load the file paths mentioned in traceability.md. Look for any line that
# contains a file path under src/, lib/, app/, server/, or similar common
# code directories — or absolute task-id references that the implementer
# put in the doc.
TRACEABILITY_TEXT=$(cat "$TRACEABILITY")

# v0.6+ (R9): ad-hoc work outside the commands counts as mapped.
#   1. specs/_defaults/adhoc-log.md — lines `date | provider | files | why`
#      (optionally as a markdown table row or bullet); files comma-separated.
#   2. `## Files` section of any specs/**/changes/CH-*.md change record —
#      bullet/table lines; the first `backticked` token, else the whole first
#      table cell, else (bullets) the first word — so a path containing spaces
#      must be backticked in a bullet.
# Paths are normalized (backticks, leading "./" stripped) and matched exactly.
normalize_listed_path() {
    local p="$1"
    p="${p//\`/}"
    p="${p//\\//}"
    p="${p#"${p%%[![:space:]]*}"}"
    p="${p%"${p##*[![:space:]]}"}"
    p="${p#./}"
    printf '%s' "$p"
}

collect_adhoc_paths() {
    local log="$REPO_ROOT/specs/_defaults/adhoc-log.md"
    if [[ -f "$log" ]]; then
        local line rest files
        while IFS= read -r line || [[ -n "$line" ]]; do
            line="${line%$'\r'}"
            line="${line#"${line%%[![:space:]]*}"}"
            line="${line#- }"; line="${line#\* }"
            line="${line#|}"
            # need at least 3 separators: date | provider | files | why
            [[ "$line" == *"|"*"|"*"|"* ]] || continue
            rest="${line#*|}"          # drop date
            rest="${rest#*|}"          # drop provider
            files="${rest%%|*}"        # files column
            local f
            while IFS= read -r f; do
                f=$(normalize_listed_path "$f")
                [[ -z "$f" || "$f" == "files" || "$f" == "file1" || "$f" == -* ]] && continue
                printf '%s\n' "$f"
            done < <(printf '%s\n' "$files" | tr ',' '\n')
        done < "$log"
    fi
    if [[ -d "$REPO_ROOT/specs" ]]; then
        local ch
        while IFS= read -r ch; do
            [[ -z "$ch" ]] && continue
            awk '
                /^##[[:space:]]+Files[[:space:]]*$/ { in_files = 1; next }
                in_files && /^##?[[:space:]]/ { in_files = 0 }
                in_files { print }
            ' "$ch" | while IFS= read -r line || [[ -n "$line" ]]; do
                line="${line%$'\r'}"
                line="${line#"${line%%[![:space:]]*}"}"
                local tok is_cell=false
                case "$line" in
                    "- "*|"* "*) line="${line:2}" ;;
                    "|"*) line="${line#|}"; line="${line%%|*}"; is_cell=true ;;
                    *) continue ;;
                esac
                if [[ "$line" == *\`*\`* ]]; then
                    tok="${line#*\`}"; tok="${tok%%\`*}"
                elif $is_cell; then
                    tok="$line"
                else
                    read -r tok _ <<< "$line" || true
                fi
                tok=$(normalize_listed_path "$tok")
                tok="${tok%,}"; tok="${tok%:}"
                [[ -z "$tok" || "$tok" == -* || "$tok" == "File" || "$tok" == "Path" ]] && continue
                printf '%s\n' "$tok"
            done
        done < <(find "$REPO_ROOT/specs" -type f -path '*/changes/CH-*.md' 2>/dev/null)
    fi
}

ADHOC_PATHS=$(collect_adhoc_paths | sort -u || true)

# Determine whether a file path is referenced in traceability.md.
#
# Two-tier match, both restricted to MARKDOWN TABLE ROWS (lines starting
# with `|`) so prose / comments / inline mentions can't spoof a mapping:
#   1. Full path appears in any table row — solid match.
#   2. Basename appears with a preceding "/" in any table row — softer match,
#      but the leading slash blocks "auth.ts" matching when only
#      "src/auth/middleware.ts" is mapped (a different file in another dir).
#
# Returns 0 if mapped, 1 if not. `|| true` on every grep prevents `set -e`
# from silently killing the script on legitimate no-matches.
is_mapped() {
    local f="$1"
    local base
    base=$(basename "$f")

    # Capture only structured-table-row lines once per call.
    local table_rows
    table_rows=$(printf '%s' "$TRACEABILITY_TEXT" | grep '^|' || true)

    # Tier 1: full path verbatim in a table row.
    if printf '%s' "$table_rows" | grep -qF -- "$f" 2>/dev/null; then
        return 0
    fi

    # Tier 2: "/basename" in a table row (path-separator anchor avoids the
    # "any file with the same basename anywhere" false positive).
    if printf '%s' "$table_rows" | grep -qF -- "/$base" 2>/dev/null; then
        return 0
    fi

    # Tier 3 (v0.6+, R9): exact path listed in adhoc-log.md or a CH-*.md `## Files`.
    if [[ -n "$ADHOC_PATHS" ]] && printf '%s\n' "$ADHOC_PATHS" | grep -qxF -- "$f" 2>/dev/null; then
        return 0
    fi

    return 1
}

TOTAL=0
MAPPED=0
EXEMPT_COUNT=0
declare -a ORPHANS=()

while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    TOTAL=$((TOTAL + 1))
    if is_exempt "$f"; then
        EXEMPT_COUNT=$((EXEMPT_COUNT + 1))
        continue
    fi
    if is_mapped "$f"; then
        MAPPED=$((MAPPED + 1))
    else
        ORPHANS+=("$f")
    fi
done <<< "$CHANGED_FILES"

ORPHAN_COUNT=${#ORPHANS[@]}

# JSON-escape a single path: backslash and double-quote must be escaped.
# Tab/newline are also handled defensively in case a pathological filename
# slips through (rare on POSIX; possible on NTFS).
json_escape() {
    local s="$1"
    s="${s//\\/\\\\}"      # backslash first
    s="${s//\"/\\\"}"      # then double-quote
    s="${s//$'\t'/\\t}"
    s="${s//$'\n'/\\n}"
    printf '%s' "$s"
}

# Output
if $JSON_MODE; then
    printf '{"total":%d,"mapped":%d,"exempt":%d,"orphans":[' "$TOTAL" "$MAPPED" "$EXEMPT_COUNT"
    for i in "${!ORPHANS[@]}"; do
        [[ $i -gt 0 ]] && printf ','
        printf '"%s"' "$(json_escape "${ORPHANS[$i]}")"
    done
    printf '],"enforced":%s}\n' "$ENFORCE"
    if $ENFORCE && [[ ${#ORPHANS[@]} -gt 0 ]]; then exit 1; fi
else
    echo "" >&2
    echo "════════════════════════════════════════════════════════════" >&2
    echo "🔍 REVERSE-TRACEABILITY CHECK" >&2
    echo "════════════════════════════════════════════════════════════" >&2
    echo "  Total files changed:        $TOTAL" >&2
    echo "  Mapped to traceability.md:  $MAPPED" >&2
    echo "  Exempt (framework/spec):    $EXEMPT_COUNT" >&2
    echo "  Orphans:                    $ORPHAN_COUNT" >&2

    if [[ $ORPHAN_COUNT -gt 0 ]]; then
        echo "" >&2
        echo "Orphan files (modified but not referenced in traceability.md):" >&2
        for f in "${ORPHANS[@]}"; do
            echo "  ✗ $f" >&2
        done
        echo "" >&2
        echo "Per Constitution Directive 7 (v0.2 amendment), structural files" >&2
        echo "should have been gated by AskUserQuestion during /atomicspec.implement." >&2
        echo "" >&2
        echo "Fix options:" >&2
        echo "  1. Amend $TRACEABILITY to map each orphan to a task ID + FR" >&2
        echo "  2. Delete the orphan file (it shouldn't have been created)" >&2
        echo "  3. Add the file's pattern to the exempt list (rare; document why)" >&2
        echo "" >&2
        if $ENFORCE; then
            echo "❌ BLOCKED: $ORPHAN_COUNT orphan file(s) found and --enforce is set." >&2
            echo "════════════════════════════════════════════════════════════" >&2
            exit 1
        else
            echo "⚠  WARN-ONLY: orphans reported but not blocking (--warn-only set)." >&2
            echo "   Drop --warn-only to make this a hard failure (the v0.6+ default)." >&2
        fi
    else
        echo "" >&2
        echo "✅ All non-exempt files map to traceability.md." >&2
    fi
    echo "════════════════════════════════════════════════════════════" >&2
    echo "" >&2
fi

exit 0

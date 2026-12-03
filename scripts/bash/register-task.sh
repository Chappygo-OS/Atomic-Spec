#!/usr/bin/env bash
#
# register-task (v0.6+) — the ONE append-only task registration path (R6).
#
# Review fix tasks (/atomicspec.review, range T-100..T-199) and change tasks
# (/atomicspec.change, range T-200..T-299) are added to an existing feature
# after /atomicspec.tasks ran. Two steps:
#
#   1. --reserve  claims the next free task path and prints it:
#        register-task.sh --reserve --feature-dir <dir> --range review|change --slug <slug> [--json]
#      → <dir>/tasks/T-NNN-converge-<slug>.md   (review)
#      → <dir>/tasks/T-NNN-change-<slug>.md     (change)
#      The reserved path is created as an EMPTY PLACEHOLDER file (under the
#      lock <dir>/tasks/.register-task.lock, held ≤ ~10s) so a concurrent or
#      later reserve never hands out the same ID. The AI then OVERWRITES the
#      placeholder with the full task body (D8 Embedded Context) and runs
#      --commit; committing a still-empty placeholder fails with exit 4.
#      An abandoned reservation is released by deleting the placeholder.
#
#   2. --commit   registers the written task file:
#        register-task.sh --commit <path> --title <t> --requirement <req> \
#                         [--provider <name>] [--model <m>] [--feature-dir <dir>] [--json]
#      <req> = FR-xxx | REVIEW:<report path relative to feature dir>#<row> | CH-NNN
#      - requires the file to exist with an `## 📋 Embedded Context` (or
#        `## Embedded Context`) section
#      - stamp-lifecycle init --lifecycle both --closed --verify-depth deep
#        (authoring closed, implementation ready to start)
#      - appends a Requirement Coverage row + a Lifecycle Ledger row to
#        traceability.md (falls back to a `## Appended Tasks (v0.6+)` table there)
#      - appends a row to index.md `## Appended Tasks (v0.6+)`
#        (`ID | Kind | Requirement | Description | Status`)
#      - index.md `**Phase**: Complete|Reviewing` → `**Phase**: Implementing`
#      Idempotent: re-committing the same task adds no duplicate rows.
#
# Provider for the closed authoring stamp: --provider, else $ATOMICSPEC_PROVIDER,
# else `legacy` (with a warning).
#
# EXIT CODES
#   0  success
#   2  usage error (bad/missing flags, invalid requirement or file name)
#   3  range full (reserve) / feature dir or tasks dir problem
#   4  task file missing or has no Embedded Context section (commit)
#   5  stamp-lifecycle, file write or reserve lock (timeout) failed

set -u
# Byte-wise matching: headings carry emoji (e.g. "## 🗺️ Requirement Coverage")
# that some UTF-8 regex engines refuse to match with `.*`.
export LC_ALL=C

MODE=""
FEATURE_DIR_ARG=""
RANGE=""
SLUG=""
COMMIT_PATH=""
TITLE=""
REQUIREMENT=""
PROVIDER=""
MODEL=""
JSON_MODE=false

usage() {
    cat << 'EOF'
Usage:
  register-task.sh --reserve --feature-dir <dir> --range review|change --slug <slug> [--json]
  register-task.sh --commit <task-path> --title <title> --requirement <FR-xxx|REVIEW:<report>#<row>|CH-NNN>
                   [--provider <name>] [--model <m>] [--feature-dir <dir>] [--json]

Ranges: review = T-100..T-199 (converge-<slug>), change = T-200..T-299 (change-<slug>).

--reserve creates the reserved file as an EMPTY PLACEHOLDER (serialized by the
lock folder <dir>/tasks/.register-task.lock) so two reserves never return the
same ID. Overwrite the placeholder with the full task body, then --commit it
(an empty placeholder has no Embedded Context -> exit 4). Delete the
placeholder to abandon the reservation.
Exit: 0 ok, 2 usage, 3 range full / bad feature dir, 4 task file missing, empty
placeholder or no Embedded Context, 5 stamp/write/lock failure.
EOF
}

die() { local code="$1"; shift; echo "ERROR: $*" >&2; exit "$code"; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --reserve) MODE="reserve"; shift ;;
        --commit)
            [[ $# -lt 2 ]] && die 2 "--commit needs a task path"
            MODE="commit"; COMMIT_PATH="$2"; shift 2 ;;
        --feature-dir) [[ $# -lt 2 ]] && die 2 "--feature-dir needs a value"; FEATURE_DIR_ARG="$2"; shift 2 ;;
        --range)       [[ $# -lt 2 ]] && die 2 "--range needs a value"; RANGE="$2"; shift 2 ;;
        --slug)        [[ $# -lt 2 ]] && die 2 "--slug needs a value"; SLUG="$2"; shift 2 ;;
        --title)       [[ $# -lt 2 ]] && die 2 "--title needs a value"; TITLE="$2"; shift 2 ;;
        --requirement) [[ $# -lt 2 ]] && die 2 "--requirement needs a value"; REQUIREMENT="$2"; shift 2 ;;
        --provider)    [[ $# -lt 2 ]] && die 2 "--provider needs a value"; PROVIDER="$2"; shift 2 ;;
        --model)       [[ $# -lt 2 ]] && die 2 "--model needs a value"; MODEL="$2"; shift 2 ;;
        --json) JSON_MODE=true; shift ;;
        --help|-h) usage; exit 0 ;;
        *) die 2 "unknown argument '$1'. See --help." ;;
    esac
done

[[ -z "$MODE" ]] && { usage >&2; exit 2; }

SCRIPT_DIR="$(CDPATH="" cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

json_escape() {
    local s="$1"
    s="${s//\\/\\\\}"; s="${s//\"/\\\"}"; s="${s//$'\t'/\\t}"; s="${s//$'\r'/}"; s="${s//$'\n'/\\n}"
    printf '%s' "$s"
}

# ===========================================================================
# --reserve
# ===========================================================================
if [[ "$MODE" == "reserve" ]]; then
    [[ -z "$FEATURE_DIR_ARG" ]] && die 2 "--reserve requires --feature-dir"
    [[ -d "$FEATURE_DIR_ARG" ]] || die 3 "feature dir not found: $FEATURE_DIR_ARG"
    case "$RANGE" in
        review) LO=100; HI=199; PREFIX="converge" ;;
        change) LO=200; HI=299; PREFIX="change" ;;
        *) die 2 "--range must be 'review' or 'change' (got '$RANGE')" ;;
    esac
    CLEAN_SLUG=$(printf '%s' "$SLUG" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//' | cut -c1-48)
    CLEAN_SLUG="${CLEAN_SLUG%-}"
    [[ -z "$CLEAN_SLUG" ]] && die 2 "--slug is required (letters/digits/hyphens)"

    # Serialize concurrent reserves: mkdir is atomic, so only one process
    # holds <feature-dir>/tasks/.register-task.lock at a time. The reserved
    # path is claimed with an empty placeholder file before the lock is
    # released, so the next reserve skips it.
    mkdir -p "$FEATURE_DIR_ARG/tasks" 2>/dev/null || die 3 "cannot create $FEATURE_DIR_ARG/tasks"
    LOCK_DIR="$FEATURE_DIR_ARG/tasks/.register-task.lock"
    LOCK_HELD=false
    trap '$LOCK_HELD && rmdir "$LOCK_DIR" 2>/dev/null' EXIT
    for ((_try = 0; _try < 50; _try++)); do
        if mkdir "$LOCK_DIR" 2>/dev/null; then LOCK_HELD=true; break; fi
        sleep 0.2 2>/dev/null || sleep 1
    done
    $LOCK_HELD || die 5 "could not acquire $LOCK_DIR within ~10s (another reserve running? remove the folder if it is stale)"

    MAX=$((LO - 1))
    if [[ -d "$FEATURE_DIR_ARG/tasks" ]]; then
        for f in "$FEATURE_DIR_ARG"/tasks/T-*.md; do
            [[ -f "$f" ]] || continue
            n=$(basename "$f" | sed -nE 's/^T-([0-9]{3})-.*/\1/p')
            [[ -z "$n" ]] && continue
            n=$((10#$n))
            if [[ $n -ge $LO && $n -le $HI && $n -gt $MAX ]]; then MAX=$n; fi
        done
    fi
    NEXT=$((MAX + 1))
    if [[ $NEXT -gt $HI ]]; then
        if $JSON_MODE; then
            printf '{"error":"range full","range":"%s","exit":3}\n' "$RANGE"
        fi
        die 3 "range '$RANGE' (T-$LO..T-$HI) is full in $FEATURE_DIR_ARG/tasks"
    fi
    ID=$(printf 'T-%03d' "$NEXT")
    REL="tasks/$ID-$PREFIX-$CLEAN_SLUG.md"
    FULL="${FEATURE_DIR_ARG%/}/$REL"
    # Claim the ID: an empty placeholder (replaced by the real body before --commit).
    : > "$FULL" 2>/dev/null || die 5 "cannot create placeholder $FULL"
    if $JSON_MODE; then
        printf '{"id":"%s","range":"%s","path":"%s","relative_path":"%s"}\n' \
            "$ID" "$RANGE" "$(json_escape "$FULL")" "$REL"
    else
        printf '%s\n' "$FULL"
    fi
    exit 0
fi

# ===========================================================================
# --commit
# ===========================================================================
[[ -z "$TITLE" ]] && die 2 "--commit requires --title"
[[ -z "$REQUIREMENT" ]] && die 2 "--commit requires --requirement"
if ! [[ "$REQUIREMENT" =~ ^(FR-[0-9A-Za-z_-]+|REVIEW:[^#[:space:]]+#[0-9]+|CH-[0-9]{3})$ ]]; then
    die 2 "--requirement must be FR-xxx | REVIEW:<report>#<row> | CH-NNN (got '$REQUIREMENT')"
fi

TASK_PATH="$COMMIT_PATH"
if [[ ! -f "$TASK_PATH" && -n "$FEATURE_DIR_ARG" && -f "$FEATURE_DIR_ARG/$COMMIT_PATH" ]]; then
    TASK_PATH="$FEATURE_DIR_ARG/$COMMIT_PATH"
fi
[[ -f "$TASK_PATH" ]] || die 4 "task file not found: $COMMIT_PATH (write the task body at the reserved path first)"
[[ -s "$TASK_PATH" ]] || die 4 "task file $COMMIT_PATH is still the empty --reserve placeholder (write the full task body there first)"

TASK_NAME=$(basename "$TASK_PATH")
[[ "$TASK_NAME" =~ ^(T-([0-9]{3}))-.+\.md$ ]] || die 2 "task file name must look like T-NNN-<slug>.md (got $TASK_NAME)"
TASK_ID="${BASH_REMATCH[1]}"
TASK_NUM=$((10#${BASH_REMATCH[2]}))

TASK_DIR="$(CDPATH="" cd "$(dirname "$TASK_PATH")" && pwd)"
TASK_ABS="$TASK_DIR/$TASK_NAME"
[[ "$(basename "$TASK_DIR")" == "tasks" ]] || die 2 "task file must live in a tasks/ folder (got $TASK_DIR)"
FEATURE_DIR="$(dirname "$TASK_DIR")"
TRACE="$FEATURE_DIR/traceability.md"
INDEX="$FEATURE_DIR/index.md"

grep -qE '^##[[:space:]]+(📋[[:space:]]*)?Embedded Context' "$TASK_ABS" \
    || die 4 "$TASK_NAME has no '## 📋 Embedded Context' section — embed the full D8 context before committing"

if [[ $TASK_NUM -ge 100 && $TASK_NUM -le 199 ]]; then KIND="review_fix"
elif [[ $TASK_NUM -ge 200 && $TASK_NUM -le 299 ]]; then KIND="change"
else KIND="feature"; echo "WARNING: $TASK_ID is outside the append-only ranges (T-100..T-299)" >&2
fi

case "$REQUIREMENT" in
    REVIEW:*) STORY="REVIEW" ;;
    CH-*)     STORY="$REQUIREMENT" ;;
    *)        if [[ "$KIND" == "review_fix" ]]; then STORY="REVIEW"; else STORY="CHANGE"; fi ;;
esac

CLEAN_TITLE=$(printf '%s' "$TITLE" | tr -d '\r\n' | sed 's/|/\//g')

if [[ -z "$PROVIDER" ]]; then
    if [[ -n "${ATOMICSPEC_PROVIDER:-}" ]]; then
        PROVIDER="$ATOMICSPEC_PROVIDER"
    else
        PROVIDER="legacy"
        echo "WARNING: no --provider and ATOMICSPEC_PROVIDER unset; stamping authoring as 'legacy'" >&2
    fi
fi

# --- 1. Lifecycle Markers (closed authoring, implementation ready) ----------
if ! grep -qE '^#{2,6}[[:space:]]+Lifecycle Markers[[:space:]]*$' "$TASK_ABS"; then
    # Insert the heading right after the H1 title (or at the top if none).
    tmp="$TASK_ABS.tmp-reg-$$"
    awk '
        !done && /^#[[:space:]]/ { print; print ""; print "## Lifecycle Markers"; done = 1; next }
        { print }
        END { if (!done) { print ""; print "## Lifecycle Markers" } }
    ' "$TASK_ABS" > "$tmp" && mv "$tmp" "$TASK_ABS" || { rm -f "$tmp"; die 5 "could not add Lifecycle Markers heading to $TASK_NAME"; }
fi
STAMP_ARGS=(init "$TASK_ABS" --lifecycle both --closed --provider "$PROVIDER" --verify-depth deep --quiet)
[[ -n "$MODEL" ]] && STAMP_ARGS+=(--model "$MODEL")
if ! bash "$SCRIPT_DIR/stamp-lifecycle.sh" "${STAMP_ARGS[@]}"; then
    die 5 "stamp-lifecycle init failed for $TASK_NAME"
fi
AUTH_END=$(sed -nE 's/^-[[:space:]]+Authored end:[[:space:]]+(.+)$/\1/p' "$TASK_ABS" | head -n1)
[[ -z "$AUTH_END" ]] && AUTH_END="—"
NOW=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# --- helpers ---------------------------------------------------------------
# append_row_to_section <file> <heading-ERE> <row> [<header-lines>]
# Inserts <row> after the last table line (`|...`) of the H2 section whose
# heading matches. A section without a table gets <header-lines> + row right
# after the heading. Returns 1 when the section does not exist.
append_row_to_section() {
    local file="$1" heading="$2" row="$3" header="${4:-}"
    grep -qE "$heading" "$file" || return 1
    local tmp="$file.tmp-reg-$$"
    # Pass values through ENVIRON (awk -v would mangle regex backslashes).
    RT_H="$heading" RT_ROW="$row" RT_HEADER="$header" awk '
        { lines[NR] = $0 }
        END {
            h = ENVIRON["RT_H"]; row = ENVIRON["RT_ROW"]; header = ENVIRON["RT_HEADER"]
            sec = 0; last = 0; hl = 0
            for (i = 1; i <= NR; i++) {
                if (!hl && lines[i] ~ h) { hl = i; sec = 1; continue }
                if (sec && lines[i] ~ /^#{1,2}[[:space:]]/) { sec = 0 }
                if (sec && lines[i] ~ /^[[:space:]]*\|/) last = i
            }
            for (i = 1; i <= NR; i++) {
                print lines[i]
                if (last && i == last) print row
                if (!last && i == hl) { print ""; if (header != "") print header; print row }
            }
        }
    ' "$file" > "$tmp" && mv "$tmp" "$file" || { rm -f "$tmp"; return 2; }
    return 0
}

# Does any table row of <file> start with `| <cell1>` and contain <needle>?
has_table_row() {
    local file="$1" first="$2" needle="$3"
    RT_FIRST="$first" RT_NEEDLE="$needle" awk '
        BEGIN { first = ENVIRON["RT_FIRST"]; needle = ENVIRON["RT_NEEDLE"] }
        /^[[:space:]]*\|/ {
            line = $0; sub(/^[[:space:]]*\|[[:space:]]*/, "", line)
            if (index(line, first) == 1 && index($0, needle) > 0) { found = 1; exit }
        }
        END { exit(found ? 0 : 1) }
    ' "$file"
}

TRACE_ROWS_ADDED=0
INDEX_ROW_ADDED=false
PHASE_REVERTED=false
APPENDED_HEADER=$'| Task | Requirement | Title | State |\n|------|-------------|-------|-------|'

# --- 2. traceability.md ----------------------------------------------------
if [[ -f "$TRACE" ]]; then
    COV_ROW="| $STORY | — | $REQUIREMENT | $TASK_ID | 🔴 Pending |"
    if ! has_table_row "$TRACE" "$STORY " "| $TASK_ID |" && ! has_table_row "$TRACE" "$TASK_ID " "$REQUIREMENT"; then
        if append_row_to_section "$TRACE" '^##[[:space:]].*Requirement Coverage' "$COV_ROW"; then
            TRACE_ROWS_ADDED=$((TRACE_ROWS_ADDED + 1))
        else
            ROW="| $TASK_ID | $REQUIREMENT | $CLEAN_TITLE | authored |"
            if ! append_row_to_section "$TRACE" '^##[[:space:]]+Appended Tasks \(v0\.6\+\)' "$ROW" "$APPENDED_HEADER"; then
                printf '\n## Appended Tasks (v0.6+)\n\n%s\n%s\n' "$APPENDED_HEADER" "$ROW" >> "$TRACE" || die 5 "write failed: $TRACE"
            fi
            TRACE_ROWS_ADDED=$((TRACE_ROWS_ADDED + 1))
        fi
    fi
    LEDGER_ROW="| $TASK_ID | authored | $AUTH_END | — | deep | $NOW |"
    if ! has_table_row "$TRACE" "$TASK_ID " "|"; then
        if append_row_to_section "$TRACE" '^##[[:space:]].*Lifecycle Ledger' "$LEDGER_ROW"; then
            TRACE_ROWS_ADDED=$((TRACE_ROWS_ADDED + 1))
        fi
    fi
else
    echo "WARNING: $TRACE not found — traceability rows skipped" >&2
fi

# --- 3. index.md -----------------------------------------------------------
if [[ -f "$INDEX" ]]; then
    REL_LINK="./tasks/$TASK_NAME"
    IDX_ROW="| [$TASK_ID]($REL_LINK) | $KIND | $REQUIREMENT | $CLEAN_TITLE | 🔴 Todo |"
    IDX_HEADER=$'| ID | Kind | Requirement | Description | Status |\n|----|------|-------------|-------------|--------|'
    if ! grep -qF "[$TASK_ID](" "$INDEX"; then
        if ! append_row_to_section "$INDEX" '^##[[:space:]]+Appended Tasks \(v0\.6\+\)' "$IDX_ROW" "$IDX_HEADER"; then
            printf '\n## Appended Tasks (v0.6+)\n\n%s\n%s\n' "$IDX_HEADER" "$IDX_ROW" >> "$INDEX" || die 5 "write failed: $INDEX"
        fi
        INDEX_ROW_ADDED=true
    fi
    if grep -qE '^\*\*Phase\*\*:[[:space:]]*(Complete|Reviewing)([^A-Za-z]|$)' "$INDEX"; then
        tmp="$INDEX.tmp-reg-$$"
        sed -E 's/^\*\*Phase\*\*:[[:space:]]*(Complete|Reviewing)([^A-Za-z].*)?$/**Phase**: Implementing/' "$INDEX" > "$tmp" \
            && mv "$tmp" "$INDEX" || { rm -f "$tmp"; die 5 "write failed: $INDEX"; }
        PHASE_REVERTED=true
    fi
else
    echo "WARNING: $INDEX not found — queue row skipped" >&2
fi

if $JSON_MODE; then
    printf '{"task":"%s","id":"%s","kind":"%s","requirement":"%s","stamped":true,"traceability_rows_added":%d,"index_row_added":%s,"phase_reverted":%s}\n' \
        "$(json_escape "$TASK_ABS")" "$TASK_ID" "$KIND" "$(json_escape "$REQUIREMENT")" \
        "$TRACE_ROWS_ADDED" "$INDEX_ROW_ADDED" "$PHASE_REVERTED"
else
    echo "Registered $TASK_ID ($KIND, $REQUIREMENT): traceability rows +$TRACE_ROWS_ADDED, index row $( $INDEX_ROW_ADDED && echo added || echo present ), phase reverted: $PHASE_REVERTED" >&2
fi
exit 0

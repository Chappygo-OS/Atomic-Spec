#!/usr/bin/env bash
#
# check-review (v0.6+) — scripted gate for the feature-level review loop.
#
# Reads the LATEST conformance and visual review reports of a feature
# (specs/<feature>/reviews/{conformance,visual}-YYYY-MM-DDTHH-MM-SSZ.md, latest
# by filename timestamp) and fails while a CRITICAL finding is still unresolved.
# Implement Phase 8.4 (Final Verification) runs it; the optional Claude Code
# `TaskCompleted` hook runs it with --hook.
#
# Policy comes from `review.feature_review` in specs/_defaults/registry.yaml:
#   required (default; also when the key or the file is missing)
#   advisory (problems are reported, exit 0)
#   off      (skipped, exit 0)
# A feature is v0.6-governed iff its traceability.md contains `## Reviews`;
# older features are skipped (exit 0).
#
# Report format (frozen, R7): a `Kind: conformance|visual` header line and a
# findings table with columns `# | Severity | Check | Evidence | Finding | Status`.
#   Severity ∈ CRITICAL | WARNING | SUGGESTION
#   Status   ∈ OPEN | FIX-TASK T-1NN | ACCEPTED-DEVIATION | REGISTRY-UPDATED | DISMISSED
# A CRITICAL row is unresolved while its Status is OPEN or FIX-TASK (the fix
# task has not been re-verified by `/atomicspec.review --reverify` yet).
#
# USAGE
#   check-review.sh [--feature-dir <dir>] [--json] [--hook]
#
# EXIT CODES
#   0  pass / skipped (not v0.6-governed, feature_review: off) / advisory
#   1  unresolved CRITICAL in the latest conformance or visual report
#   2  --hook mode block: index.md phase is Complete and the gate fails
#      (reason on stderr). In --hook mode nothing else ever exits non-zero.
#   3  no conformance report while feature_review is required
#   4  malformed report (missing Kind line, findings table, or bad cell values)
#   5  usage / setup error (unknown flag, feature dir not found)

set -u
# Byte-wise matching (report cells / headings may carry emoji).
export LC_ALL=C

JSON_MODE=false
HOOK_MODE=false
FEATURE_DIR_ARG=""

usage() {
    cat << 'EOF'
Usage: check-review.sh [--feature-dir <dir>] [--json] [--hook]

Gate for the v0.6 feature review loop. Fails while the latest conformance or
visual review report of the feature has an unresolved CRITICAL finding.

  --feature-dir <dir>  Feature folder (default: derived from the current branch)
  --json               Emit a JSON result on stdout
  --hook               Claude Code TaskCompleted hook mode: only blocks (exit 2,
                       reason on stderr) when index.md phase is Complete
  --help, -h           Show this help

Exit: 0 pass/skipped/advisory, 1 open CRITICAL, 2 hook block,
      3 no conformance report (required), 4 malformed report, 5 usage error.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --feature-dir)
            [[ $# -lt 2 ]] && { echo "ERROR: --feature-dir needs a value" >&2; exit 5; }
            FEATURE_DIR_ARG="$2"; shift 2 ;;
        --feature-dir=*) FEATURE_DIR_ARG="${1#*=}"; shift ;;
        --json) JSON_MODE=true; shift ;;
        --hook) HOOK_MODE=true; shift ;;
        --help|-h) usage; exit 0 ;;
        *) echo "ERROR: unknown flag '$1'. See --help." >&2; exit 5 ;;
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

# In hook mode a setup problem must never block task completion.
setup_error() {
    local msg="$1"
    if $HOOK_MODE; then
        exit 0
    fi
    if $JSON_MODE; then
        printf '{"status":"error","exit":5,"error":"%s"}\n' "$(json_escape "$msg")"
    else
        echo "ERROR: $msg" >&2
    fi
    exit 5
}

# ---------------------------------------------------------------------------
# Resolve feature dir + repo root
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(CDPATH="" cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

if [[ -n "$FEATURE_DIR_ARG" ]]; then
    [[ -d "$FEATURE_DIR_ARG" ]] || setup_error "feature dir not found: $FEATURE_DIR_ARG"
    FEATURE_DIR="$(CDPATH="" cd "$FEATURE_DIR_ARG" && pwd)"
else
    load_feature_paths
    [[ -d "$FEATURE_DIR" ]] || setup_error "feature dir not found: $FEATURE_DIR (pass --feature-dir)"
fi

# Registry: prefer the specs/ tree that holds the feature (specs/<feature>/../_defaults),
# fall back to <repo root>/specs/_defaults.
REGISTRY="$(dirname "$FEATURE_DIR")/_defaults/registry.yaml"
if [[ ! -f "$REGISTRY" ]]; then
    REGISTRY="$(get_repo_root)/specs/_defaults/registry.yaml"
fi

TRACEABILITY="$FEATURE_DIR/traceability.md"
INDEX="$FEATURE_DIR/index.md"
REVIEWS_DIR="$FEATURE_DIR/reviews"

# ---------------------------------------------------------------------------
# review.feature_review — minimal YAML read (no yq): the `feature_review:` key
# inside the top-level `review:` block. Missing file/key/null = required.
# ---------------------------------------------------------------------------
read_feature_review() {
    [[ -f "$REGISTRY" ]] || { printf 'required'; return; }
    local v
    v=$(awk '
        { sub(/\r$/, "") }
        /^review:[[:space:]]*(#.*)?$/ { inr = 1; next }
        inr && /^[^[:space:]#]/ { inr = 0 }
        inr && /^[[:space:]]+feature_review:/ {
            v = $0
            sub(/^[[:space:]]+feature_review:[[:space:]]*/, "", v)
            sub(/[[:space:]]+#.*$/, "", v)
            gsub(/["'\''[:space:]]/, "", v)
            print tolower(v); exit
        }
    ' "$REGISTRY" 2>/dev/null)
    case "$v" in
        required|advisory|off) printf '%s' "$v" ;;
        *) printf 'required' ;;
    esac
}

# index.md phase: `**Phase**: X`, `Phase: X`, or a `| Phase | X |` table row.
read_index_phase() {
    [[ -f "$INDEX" ]] || { printf ''; return; }
    awk '
        { sub(/\r$/, "") }
        /^[[:space:]]*(\*\*)?Phase(\*\*)?[[:space:]]*:/ || /^[[:space:]]*\*\*Phase:\*\*/ {
            v = $0; sub(/^[^:]*:/, "", v); gsub(/[*`]/, "", v)
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", v)
            split(v, w, /[[:space:]]+/); print w[1]; exit
        }
        /^[[:space:]]*\|[[:space:]]*\**Phase\**[[:space:]]*\|/ {
            n = split($0, c, "|"); v = c[3]; gsub(/[*`]/, "", v)
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", v)
            split(v, w, /[[:space:]]+/); print w[1]; exit
        }
    ' "$INDEX" 2>/dev/null
}

# Latest report of a kind, by filename timestamp (lexical order == time order).
latest_report() {
    local kind="$1"
    [[ -d "$REVIEWS_DIR" ]] || return 0
    local f name latest=""
    for f in "$REVIEWS_DIR"/"$kind"-*.md; do
        [[ -f "$f" ]] || continue
        name=$(basename "$f")
        [[ "$name" =~ ^${kind}-[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}-[0-9]{2}-[0-9]{2}Z\.md$ ]] || continue
        if [[ -z "$latest" || "$name" > "$(basename "$latest")" ]]; then
            latest="$f"
        fi
    done
    printf '%s' "$latest"
}

# Parse one report. Prints key=value lines: KIND ROWS CRIT_OPEN WARN_OPEN ERR.
parse_report() {
    awk '
        function trim(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
        function clean(s) { gsub(/[*`]/, "", s); return toupper(trim(s)) }
        BEGIN { kind = ""; rows = 0; co = 0; wo = 0; err = ""; intable = 0; sevi = 0; stai = 0; found = 0 }
        { sub(/\r$/, "") }
        kind == "" && /^[[:space:]>*-]*Kind[*[:space:]]*:/ {
            v = $0; sub(/^[^:]*:/, "", v); gsub(/[*`]/, "", v); v = trim(v)
            split(v, w, /[[:space:]]+/); kind = tolower(w[1])
        }
        /^[[:space:]]*\|/ {
            line = $0; gsub(/\\\|/, "\001", line)
            sub(/^[[:space:]]*\|/, "", line); sub(/\|[[:space:]]*$/, "", line)
            n = split(line, c, "|")
            if (!intable) {
                h_sev = 0; h_sta = 0; h_fin = 0; h_num = 0
                for (i = 1; i <= n; i++) {
                    t = clean(c[i])
                    if (t == "SEVERITY") h_sev = i
                    else if (t == "STATUS") h_sta = i
                    else if (t == "FINDING") h_fin = i
                    else if (t == "#") h_num = i
                }
                if (h_sev && h_sta && h_fin && h_num) { intable = 1; found = 1; sevi = h_sev; stai = h_sta }
                next
            }
            if ($0 ~ /^[[:space:]]*\|[-:|[:space:]]+$/) next
            rows++
            sev = clean(c[sevi]); sta = clean(c[stai])
            s = ""
            if (sev ~ /CRITICAL/) { s = "C" }
            else if (sev ~ /WARNING/) { s = "W" }
            else if (sev ~ /SUGGESTION/) { s = "S" }
            if (s == "") {
                if (err == "") err = "row " rows ": unknown Severity \"" trim(c[sevi]) "\""
                next
            }
            open = -1
            if (sta ~ /^OPEN/ || sta ~ /^FIX-TASK/) { open = 1 }
            else if (sta ~ /^ACCEPTED-DEVIATION/ || sta ~ /^REGISTRY-UPDATED/ || sta ~ /^DISMISSED/) { open = 0 }
            if (open < 0) {
                if (err == "") err = "row " rows ": unknown Status \"" trim(c[stai]) "\""
                next
            }
            if (open && s == "C") co++
            if (open && s == "W") wo++
            next
        }
        { intable = 0 }
        END {
            if (kind == "" && err == "") err = "missing \"Kind:\" header line"
            if (!found && err == "") err = "findings table (# | Severity | Check | Evidence | Finding | Status) not found"
            printf "KIND=%s\nROWS=%d\nCRIT_OPEN=%d\nWARN_OPEN=%d\nERR=%s\n", kind, rows, co, wo, err
        }
    ' "$1"
}

# ---------------------------------------------------------------------------
# Evaluate
# ---------------------------------------------------------------------------
MODE=$(read_feature_review)
PHASE=$(read_index_phase)
GOVERNED=false
if [[ -f "$TRACEABILITY" ]] && grep -qE '^##[[:space:]]+Reviews[[:space:]]*$' "$TRACEABILITY" 2>/dev/null; then
    GOVERNED=true
fi

STATUS="pass"
CODE=0
REASONS=()
# Per-kind results live in plain variables (bash 3.2 has no associative arrays):
# RF_<kind> file, RR_<kind> rows, RC_<kind> open critical, RW_<kind> open warning, RE_<kind> error.
for kind in conformance visual; do
    printf -v "RF_$kind" '%s' ""; printf -v "RR_$kind" '%s' 0; printf -v "RC_$kind" '%s' 0
    printf -v "RW_$kind" '%s' 0; printf -v "RE_$kind" '%s' ""
done

if ! $GOVERNED; then
    STATUS="skipped"; REASONS+=("not v0.6-governed (traceability.md has no '## Reviews' section)")
elif [[ "$MODE" == "off" ]]; then
    STATUS="skipped"; REASONS+=("review.feature_review is off")
else
    MALFORMED=0; CRIT_TOTAL=0
    for kind in conformance visual; do
        rf=$(latest_report "$kind")
        printf -v "RF_$kind" '%s' "$rf"
        [[ -z "$rf" ]] && continue
        parsed=$(parse_report "$rf")
        pkind=$(printf '%s
' "$parsed" | sed -n 's/^KIND=//p')
        rows=$(printf '%s
' "$parsed" | sed -n 's/^ROWS=//p')
        co=$(printf '%s
' "$parsed" | sed -n 's/^CRIT_OPEN=//p')
        wo=$(printf '%s
' "$parsed" | sed -n 's/^WARN_OPEN=//p')
        perr=$(printf '%s
' "$parsed" | sed -n 's/^ERR=//p')
        if [[ -z "$perr" && "$pkind" != "$kind" ]]; then
            perr="Kind: '$pkind' does not match file name kind '$kind'"
        fi
        printf -v "RR_$kind" '%s' "${rows:-0}"; printf -v "RC_$kind" '%s' "${co:-0}"
        printf -v "RW_$kind" '%s' "${wo:-0}"; printf -v "RE_$kind" '%s' "$perr"
        if [[ -n "$perr" ]]; then
            MALFORMED=$((MALFORMED + 1))
            REASONS+=("malformed $(basename "$rf"): $perr")
        elif [[ "${co:-0}" -gt 0 ]]; then
            CRIT_TOTAL=$((CRIT_TOTAL + co))
            REASONS+=("$co unresolved CRITICAL finding(s) in $(basename "$rf")")
        fi
    done
    if [[ $MALFORMED -gt 0 ]]; then
        STATUS="malformed"; CODE=4
    elif [[ $CRIT_TOTAL -gt 0 ]]; then
        STATUS="open_critical"; CODE=1
    elif [[ -z "$RF_conformance" ]]; then
        STATUS="missing_report"; CODE=3
        REASONS+=("no conformance report in $REVIEWS_DIR (run /atomicspec.review)")
    fi
    if [[ $CODE -ne 0 && "$MODE" == "advisory" ]]; then
        STATUS="advisory"; CODE=0
    fi
fi

# Hook mode: block only when the feature claims to be Complete.
if $HOOK_MODE; then
    phase_lc=$(printf '%s' "$PHASE" | tr '[:upper:]' '[:lower:]')
    if [[ $CODE -ne 0 && "$phase_lc" == "complete" ]]; then
        STATUS="hook_block"; CODE=2
    else
        CODE=0
    fi
fi

# ---------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------
report_json() {
    local kind="$1"
    local fv="RF_$kind" rv="RR_$kind" cv="RC_$kind" wv="RW_$kind" ev="RE_$kind"
    local rf="${!fv}"
    if [[ -z "$rf" ]]; then printf 'null'; return; fi
    printf '{"file":"%s","rows":%d,"critical_open":%d,"warning_open":%d,"error":'         "$(json_escape "$rf")" "${!rv}" "${!cv}" "${!wv}"
    if [[ -n "${!ev}" ]]; then printf '"%s"}' "$(json_escape "${!ev}")"; else printf 'null}'; fi
}

if $JSON_MODE; then
    printf '{"feature_dir":"%s","mode":"%s","governed":%s,"phase":"%s","status":"%s","exit":%d,"reports":{"conformance":%s,"visual":%s},"reasons":[' \
        "$(json_escape "$FEATURE_DIR")" "$MODE" "$GOVERNED" "$(json_escape "$PHASE")" "$STATUS" "$CODE" \
        "$(report_json conformance)" "$(report_json visual)"
    for i in "${!REASONS[@]}"; do
        [[ $i -gt 0 ]] && printf ','
        printf '"%s"' "$(json_escape "${REASONS[$i]}")"
    done
    printf ']}\n'
elif $HOOK_MODE; then
    if [[ $CODE -eq 2 ]]; then
        echo "Atomic Spec review gate: feature is marked Complete but the review has not converged." >&2
        for r in "${REASONS[@]}"; do echo "  - $r" >&2; done
        echo "Run /atomicspec.review (fresh session) and the fix tasks, then /atomicspec.review --reverify." >&2
    fi
else
    echo "check-review: $(basename "$FEATURE_DIR") — mode=$MODE status=$STATUS" >&2
    for r in "${REASONS[@]}"; do echo "  - $r" >&2; done
    case "$STATUS" in
        pass) echo "✅ Review gate passed." >&2 ;;
        skipped) echo "ℹ Review gate skipped." >&2 ;;
        advisory) echo "⚠ Review gate problems reported (advisory mode — not blocking)." >&2 ;;
        *) echo "❌ Review gate FAILED. Run /atomicspec.review (fresh session), implement the fix tasks, then /atomicspec.review --reverify." >&2 ;;
    esac
fi

exit $CODE

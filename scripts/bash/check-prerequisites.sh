#!/usr/bin/env bash

# Consolidated prerequisite checking script
#
# This script provides unified prerequisite checking for Spec-Driven Development workflow.
# It replaces the functionality previously spread across multiple scripts.
#
# Usage: ./check-prerequisites.sh [OPTIONS]
#
# OPTIONS:
#   --json              Output in JSON format
#   --require-tasks     Require tasks/ directory to exist (for implementation phase)
#   --include-tasks     Include tasks/ in AVAILABLE_DOCS list
#   --paths-only        Only output path variables (no validation)
#   --check-gates       Validate Knowledge Station gate criteria (blocks on failure)
#   --gate-context CTX  Gate context: 'tasks' or 'implement' (determines which gates to check)
#   --help, -h          Show help message
#
# OUTPUTS:
#   JSON mode: {"FEATURE_DIR":"...", "AVAILABLE_DOCS":["..."]}
#   Text mode: FEATURE_DIR:... \n AVAILABLE_DOCS: \n ✓/✗ file.md
#   Paths only: REPO_ROOT: ... \n BRANCH: ... \n FEATURE_DIR: ... etc.
#
# NOTE: Per Constitution Article IX (Atomic Injunction), tasks are now stored in
#       a tasks/ directory with individual T-XXX-[name].md files, not tasks.md

set -e

# Parse command line arguments
JSON_MODE=false
REQUIRE_TASKS=false
INCLUDE_TASKS=false
PATHS_ONLY=false
CHECK_GATES=false
GATE_CONTEXT=""
FEATURE_DIR_ARG=""

i=1
while [ $i -le $# ]; do
    arg="${!i}"
    case "$arg" in
        --json)
            JSON_MODE=true
            ;;
        --require-tasks)
            REQUIRE_TASKS=true
            ;;
        --include-tasks)
            INCLUDE_TASKS=true
            ;;
        --paths-only)
            PATHS_ONLY=true
            ;;
        --check-gates)
            CHECK_GATES=true
            ;;
        --gate-context)
            i=$((i + 1))
            GATE_CONTEXT="${!i}"
            ;;
        --feature-dir)
            i=$((i + 1))
            FEATURE_DIR_ARG="${!i:-}"
            ;;
        --help|-h)
            cat << 'EOF'
Usage: check-prerequisites.sh [OPTIONS]

Consolidated prerequisite checking for Spec-Driven Development workflow.

OPTIONS:
  --json              Output in JSON format
  --require-tasks     Require tasks/ directory to exist (for implementation phase)
  --include-tasks     Include tasks/ in AVAILABLE_DOCS list
  --paths-only        Only output path variables (no prerequisite validation)
  --check-gates       Validate Knowledge Station gate criteria (blocks on failure)
  --gate-context CTX  Gate context: 'tasks' or 'implement' (which gates to check)
  --feature-dir DIR   Use DIR as the feature folder instead of the branch-derived
                      one (v0.6+; e.g. specs/_changes — no spec.md/plan.md needed)
  --help, -h          Show this help message

EXAMPLES:
  # Check task prerequisites (plan.md required)
  ./check-prerequisites.sh --json

  # Check with gate validation (Plan → Tasks transition)
  ./check-prerequisites.sh --json --check-gates --gate-context tasks

  # Check implementation prerequisites (plan.md + tasks/ required)
  ./check-prerequisites.sh --json --require-tasks --include-tasks

  # Get feature paths only (no validation)
  ./check-prerequisites.sh --paths-only
  
EOF
            exit 0
            ;;
        *)
            echo "ERROR: Unknown option '$arg'. Use --help for usage information." >&2
            exit 1
            ;;
    esac
    i=$((i + 1))
done

# Source common functions
SCRIPT_DIR="$(CDPATH="" cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# v0.3: self-healing orientation injection. Idempotent (~50ms when sentinel
# exists in every existing agent file). Set ATOMIC_SPEC_NO_INJECT=1 to skip.
# Failures here are best-effort — never block the command (|| true).
if [[ -z "${ATOMIC_SPEC_NO_INJECT:-}" ]] && [[ -x "$SCRIPT_DIR/inject-orientation.sh" ]]; then
    "$SCRIPT_DIR/inject-orientation.sh" --quiet >/dev/null 2>&1 || true
fi

# Get feature paths and validate branch
load_feature_paths
IS_CHANGES_DIR=false
if [[ -n "$FEATURE_DIR_ARG" ]]; then
    # v0.6+: explicit feature folder (e.g. the standing maintenance folder
    # specs/_changes/ used by /atomicspec.change off a feature branch).
    if [[ ! -d "$FEATURE_DIR_ARG" ]]; then
        echo "ERROR: Feature directory not found: $FEATURE_DIR_ARG" >&2
        exit 1
    fi
    FEATURE_DIR="$(CDPATH="" cd "$FEATURE_DIR_ARG" && pwd)"
    FEATURE_SPEC="$FEATURE_DIR/spec.md"
    IMPL_PLAN="$FEATURE_DIR/plan.md"
    TASKS_DIR="$FEATURE_DIR/tasks"
    INDEX="$FEATURE_DIR/index.md"
    TRACEABILITY="$FEATURE_DIR/traceability.md"
    RESEARCH="$FEATURE_DIR/research.md"
    DATA_MODEL="$FEATURE_DIR/data-model.md"
    QUICKSTART="$FEATURE_DIR/quickstart.md"
    CONTRACTS_DIR="$FEATURE_DIR/contracts"
    [[ "$(basename "$FEATURE_DIR")" == "_changes" ]] && IS_CHANGES_DIR=true
else
    check_feature_branch "$CURRENT_BRANCH" "$HAS_GIT" || exit 1
fi

# If paths-only mode, output paths and exit (support JSON + paths-only combined)
if $PATHS_ONLY; then
    if $JSON_MODE; then
        # Minimal JSON paths payload (no validation performed)
        printf '{"REPO_ROOT":"%s","BRANCH":"%s","FEATURE_DIR":"%s","FEATURE_SPEC":"%s","IMPL_PLAN":"%s","TASKS_DIR":"%s"}\n' \
            "$REPO_ROOT" "$CURRENT_BRANCH" "$FEATURE_DIR" "$FEATURE_SPEC" "$IMPL_PLAN" "$TASKS_DIR"
    else
        echo "REPO_ROOT: $REPO_ROOT"
        echo "BRANCH: $CURRENT_BRANCH"
        echo "FEATURE_DIR: $FEATURE_DIR"
        echo "FEATURE_SPEC: $FEATURE_SPEC"
        echo "IMPL_PLAN: $IMPL_PLAN"
        echo "TASKS_DIR: $TASKS_DIR"
    fi
    exit 0
fi

# Validate required directories and files
if [[ ! -d "$FEATURE_DIR" ]]; then
    echo "ERROR: Feature directory not found: $FEATURE_DIR" >&2
    echo "Run /atomicspec.specify first to create the feature structure." >&2
    exit 1
fi

if [[ ! -f "$IMPL_PLAN" ]] && ! $IS_CHANGES_DIR; then
    echo "ERROR: plan.md not found in $FEATURE_DIR" >&2
    echo "Run /atomicspec.plan first to create the implementation plan." >&2
    exit 1
fi

#==============================================================================
# Gate Validation (Knowledge Station Prerequisites)
#==============================================================================

check_gate_file() {
    local station_file="$1"
    local gate_name="$2"
    local required_pattern="$3"

    if [[ ! -f "$station_file" ]]; then
        echo "⚠ GATE SKIP: $gate_name - Station file not found" >&2
        return 0  # Don't fail if station doesn't exist (might be optional)
    fi

    # Check if the file has been customized (not just template content)
    if grep -q "$required_pattern" "$station_file" 2>/dev/null; then
        echo "✓ GATE PASS: $gate_name" >&2
        return 0
    else
        echo "✗ GATE FAIL: $gate_name" >&2
        echo "  → Review: $station_file" >&2
        return 1
    fi
}

# Returns 0 if the named **Field**: line in $1 carries a real (non-placeholder) value.
# Rejected placeholder forms:
#   - empty or whitespace-only
#   - starts with "[" (the template convention: "[e.g., ...]", "[REQUIRED — ...]")
#   - contains the literal marker "NEEDS CLARIFICATION" anywhere
# A trailing bracketed annotation (e.g., "Python 3.11 [checked 2026-04-20]") is
# accepted — only a LEADING "[" signals an unfilled template slot.
# Bash 3.x / BSD-grep safe. $field is sourced from a hardcoded list in this script,
# not user input; regex-escaping is not applied because the known field names
# contain only letters, spaces, and "/".
check_plan_field() {
    local file="$1"
    local field="$2"  # e.g., "Language/Version"

    local line
    line=$(grep -E "^\*\*${field}\*\*:" "$file" 2>/dev/null | head -n 1)
    [[ -z "$line" ]] && return 1

    local value="${line#*:}"                       # strip "**Field**:"
    value="${value#"${value%%[![:space:]]*}"}"     # ltrim
    value="${value%"${value##*[![:space:]]}"}"     # rtrim

    [[ -z "$value" ]] && return 1
    [[ "${value:0:1}" == "[" ]] && return 1
    case "$value" in *"NEEDS CLARIFICATION"*) return 1 ;; esac
    return 0
}

# Classifies specs/_defaults/registry.yaml into one of three states:
#   - missing   (file does not exist)
#   - empty     (file exists but every value is `null` or `[]` — user hasn't filled anything)
#   - populated (at least one non-null scalar value is set)
#
# Bash 3.x / BSD-grep safe. No YAML parser required — we use a structural heuristic
# that matches how the template looks: lines of the form `  key: value` where value
# is neither `null`, nor `[]`, nor an empty string. Comment lines and block headers
# are skipped. The heuristic returns `populated` on the first non-null leaf, which
# is correct for this file's shape (flat sections of key:value pairs).
check_registry_state() {
    local registry_file="$REPO_ROOT/specs/_defaults/registry.yaml"
    if [[ ! -f "$registry_file" ]]; then
        echo "missing"
        return
    fi
    # Match "  key: value" where value is not null/[]/empty.
    # Strip leading whitespace, skip comments, skip pure-section headers,
    # reject `null`, `[]`, and empty RHS.
    if awk '
        /^[[:space:]]*#/ { next }                              # skip comments
        /^[[:space:]]*$/ { next }                              # skip blank lines
        /:[[:space:]]*$/ { next }                              # section header: "foo:"
        /:[[:space:]]*null[[:space:]]*$/ { next }              # "foo: null"
        /:[[:space:]]*\[\][[:space:]]*$/ { next }              # "foo: []"
        /:[[:space:]]*\{\}[[:space:]]*$/ { next }              # "foo: {}" empty-mapping placeholder; populated dicts like "{k: v}" do not match this rule
        /:[[:space:]]*~[[:space:]]*$/ { next }                 # "foo: ~" (YAML null alias)
        /^[[:space:]]*(version|schema_version|last_updated|last_updated_by|created|applied_to|interview_completed):/ { next }  # structural / lifecycle markers, not project decisions
        /:/ { print; exit }
    ' "$registry_file" | grep -q .; then
        echo "populated"
    else
        echo "empty"
    fi
}

# Echoes the first word of a `**Field**: value` line in plan.md, lowercased,
# with backticks / brackets stripped. Empty when the field is absent.
get_plan_field_word() {
    local file="$1"
    local field="$2"
    local line
    line=$(grep -E "^\*\*${field}\*\*:" "$file" 2>/dev/null | head -n 1)
    [[ -z "$line" ]] && return 0
    local value="${line#*:}"
    value=$(printf '%s' "$value" | tr -d '`' | tr '[:upper:]' '[:lower:]')
    # first whitespace-separated word (read avoids globbing)
    local first=""
    read -r first _ <<< "$value" || true
    printf '%s' "$first"
}

# v0.6+ (R11): per-feature screen-inventory gate. plan.md carries
# `**UI Feature**: yes|no` and `**Flow Fidelity**: 1|2|3` in Technical Context.
# UI Feature = yes AND fidelity <= 2 → screens.md required; fidelity 1 also
# requires user-flows.md and ia-map.md. Absent fields = legacy feature → skip.
# Increments the caller's `gate_failures` (bash dynamic scoping).
check_screens_gate() {
    [[ -f "$IMPL_PLAN" ]] || return 0
    local ui fid
    ui=$(get_plan_field_word "$IMPL_PLAN" "UI Feature")
    fid=$(get_plan_field_word "$IMPL_PLAN" "Flow Fidelity")
    if [[ -z "$ui" || -z "$fid" || "${ui:0:1}" == "[" || "${fid:0:1}" == "[" ]]; then
        echo "⚠ GATE SKIP: screen inventory (plan.md **UI Feature** / **Flow Fidelity** missing or still a [placeholder] — legacy feature)" >&2
        return 0
    fi
    case "$ui" in yes|true|y) ;; *)
        echo "✓ GATE PASS: screen inventory not required (UI Feature: $ui)" >&2
        return 0 ;;
    esac
    fid="${fid//[!0-9]/}"
    if [[ -z "$fid" ]]; then
        echo "⚠ GATE SKIP: screen inventory (Flow Fidelity is not a number)" >&2
        return 0
    fi
    if [[ "$fid" -gt 2 ]]; then
        echo "✓ GATE PASS: screen inventory not required (Flow Fidelity: $fid)" >&2
        return 0
    fi
    local required=("screens.md")
    [[ "$fid" -le 1 ]] && required+=("user-flows.md" "ia-map.md")
    local f
    for f in "${required[@]}"; do
        if [[ -f "$FEATURE_DIR/$f" ]]; then
            echo "✓ GATE PASS: $f present (UI Feature, Flow Fidelity $fid)" >&2
        else
            echo "✗ GATE FAIL: $f missing — plan.md declares UI Feature: yes with Flow Fidelity $fid" >&2
            echo "  → Run /atomicspec.plan Phase 1 to write $FEATURE_DIR/$f (Screen/State Inventory)," >&2
            echo "    or set **Flow Fidelity** to 3 in plan.md if a screen inventory is not wanted" >&2
            gate_failures=$((gate_failures + 1))
        fi
    done
    return 0
}

validate_gates() {
    local context="$1"
    local gate_failures=0
    local stations_dir="$REPO_ROOT/.specify/knowledge/stations"

    # Registry gate — applies to both tasks and implement contexts.
    # Directive 7 (Project Defaults Registry) requires the file to exist.
    # Escape hatch: ATOMIC_SPEC_NO_REGISTRY=1 downgrades MISSING to a warning
    # (for CI / legacy migrations that can't run interactive discovery).
    case "$context" in
        tasks|implement)
            local registry_state
            registry_state=$(check_registry_state)
            case "$registry_state" in
                missing)
                    if [[ "${ATOMIC_SPEC_NO_REGISTRY:-0}" == "1" ]]; then
                        echo "⚠ GATE WARN: specs/_defaults/registry.yaml missing (ATOMIC_SPEC_NO_REGISTRY=1 override active)" >&2
                        # Append an audit trail entry so overrides are never silent
                        local _cl_dir="$REPO_ROOT/specs/_defaults"
                        mkdir -p "$_cl_dir" 2>/dev/null || true
                        printf '\n## [%s] — ATOMIC_SPEC_NO_REGISTRY=1 override active (gate: %s)\n\n- Registry file absent. Override suppressed BLOCK → WARN for this run.\n' \
                            "$(date +%Y-%m-%d 2>/dev/null || echo 'unknown-date')" "$context" >> "$_cl_dir/changelog.md" 2>/dev/null || true
                    else
                        echo "✗ GATE FAIL: specs/_defaults/registry.yaml not found" >&2
                        echo "  → Run /atomicspec.registry to discover project defaults and create the file" >&2
                        echo "  → Or set ATOMIC_SPEC_NO_REGISTRY=1 to proceed with graceful degradation" >&2
                        gate_failures=$((gate_failures + 1))
                    fi
                    ;;
                empty)
                    echo "⚠ GATE WARN: registry.yaml exists but is empty (all values null)" >&2
                    echo "  → Run /atomicspec.registry to populate, or let /atomicspec.plan Phase 0.9 populate from decisions" >&2
                    ;;
                populated)
                    echo "✓ GATE PASS: registry.yaml populated" >&2
                    ;;
            esac
            ;;
    esac

    echo "" >&2
    echo "════════════════════════════════════════════════════════════" >&2
    echo "🛑 GATE VALIDATION - $context" >&2
    echo "════════════════════════════════════════════════════════════" >&2

    local eff_context="$context"
    if $IS_CHANGES_DIR && [[ "$context" == "tasks" ]]; then eff_context="changes-tasks"; fi

    case "$eff_context" in
        changes-tasks)
            # specs/_changes has no spec.md / plan.md by design (R10).
            echo "⚠ GATE SKIP: spec.md / plan.md checks (specs/_changes maintenance folder)" >&2
            ;;

        tasks)
            # Plan → Tasks gate criteria
            # These are the gates that should be satisfied before generating tasks

            # Check if spec.md exists and has requirements
            if [[ -f "$FEATURE_SPEC" ]] && grep -qE "^## (Functional Requirements|User Stories)" "$FEATURE_SPEC" 2>/dev/null; then
                echo "✓ GATE PASS: spec.md has requirements defined" >&2
            else
                echo "✗ GATE FAIL: spec.md missing or lacks requirements section" >&2
                gate_failures=$((gate_failures + 1))
            fi

            # Check that plan.md Technical Context fields are actually filled (not [placeholder])
            local required_fields=(
                "Language/Version"
                "Primary Dependencies"
                "Storage"
                "Testing"
                "Target Platform"
                "Project Type"
            )
            for field in "${required_fields[@]}"; do
                if [[ -f "$IMPL_PLAN" ]] && check_plan_field "$IMPL_PLAN" "$field"; then
                    echo "✓ GATE PASS: plan.md field '$field' filled" >&2
                else
                    echo "✗ GATE FAIL: plan.md field '$field' is missing, empty, or still a [placeholder]" >&2
                    echo "  → Edit $IMPL_PLAN and replace the [...] placeholder with a real value" >&2
                    gate_failures=$((gate_failures + 1))
                fi
            done

            # Check Tech Stack Approval (HITL checkpoint)
            if [[ -f "$IMPL_PLAN" ]] && grep -qE "^\*\*Approval Status\*\*: Approved" "$IMPL_PLAN" 2>/dev/null; then
                echo "✓ GATE PASS: Tech Stack approved by user" >&2
            else
                echo "✗ GATE FAIL: Tech Stack not approved (HITL checkpoint)" >&2
                echo "  → Run /atomicspec.plan and complete Phase 0.5 approval" >&2
                gate_failures=$((gate_failures + 1))
            fi

            # Check Tech Stack Validation (Phase 0.6/0.7)
            if [[ -f "$IMPL_PLAN" ]] && grep -qE "^\*\*Validation Status\*\*: (PASS|PASS_WITH_WARNINGS|PASS_WITH_OVERRIDES)" "$IMPL_PLAN" 2>/dev/null; then
                echo "✓ GATE PASS: Tech Stack validation completed" >&2
            else
                echo "✗ GATE FAIL: Tech Stack validation not completed" >&2
                echo "  → Run /atomicspec.plan and complete Phase 0.6/0.7 validation" >&2
                gate_failures=$((gate_failures + 1))
            fi
            ;;

        implement)
            # Tasks → Implementation gate criteria

            # Check for atomic task structure
            if [[ -d "$TASKS_DIR" ]] && [[ -n "$(ls -A "$TASKS_DIR" 2>/dev/null)" ]]; then
                echo "✓ GATE PASS: tasks/ directory exists with task files" >&2
            else
                echo "✗ GATE FAIL: tasks/ directory missing or empty" >&2
                gate_failures=$((gate_failures + 1))
            fi

            # Check for index.md
            if [[ -f "$INDEX" ]]; then
                echo "✓ GATE PASS: index.md exists" >&2
            else
                echo "✗ GATE FAIL: index.md missing (required for navigation)" >&2
                gate_failures=$((gate_failures + 1))
            fi

            # Check for traceability.md
            if [[ -f "$TRACEABILITY" ]]; then
                echo "✓ GATE PASS: traceability.md exists" >&2
            else
                echo "✗ GATE FAIL: traceability.md missing (required for coverage)" >&2
                gate_failures=$((gate_failures + 1))
            fi
            ;;

        *)
            echo "WARNING: Unknown gate context '$context'. Skipping validation." >&2
            return 0
            ;;
    esac

    # v0.6+ (R11): screens.md gate applies to both tasks and implement contexts.
    check_screens_gate

    echo "════════════════════════════════════════════════════════════" >&2

    if [[ $gate_failures -gt 0 ]]; then
        echo "" >&2
        echo "❌ BLOCKED: $gate_failures gate(s) failed. Fix issues before proceeding." >&2
        echo "" >&2
        return 1
    else
        echo "" >&2
        echo "✅ All gates passed. Proceeding..." >&2
        echo "" >&2
        return 0
    fi
}

# Run gate validation if requested
if $CHECK_GATES; then
    if [[ -z "$GATE_CONTEXT" ]]; then
        echo "ERROR: --check-gates requires --gate-context (tasks|implement)" >&2
        exit 1
    fi

    if ! validate_gates "$GATE_CONTEXT"; then
        exit 1
    fi
fi

#==============================================================================
# Task Structure Validation
#==============================================================================

# Check for atomic task structure if required (Constitution Article IX compliance)
if $REQUIRE_TASKS; then
    # Per Constitution Article IX (Directive 2: Atomic Injunction), the canonical
    # output is a tasks/ directory of T-XXX-[name].md files. A single tasks.md
    # is FORBIDDEN.
    if [[ -d "$TASKS_DIR" ]] && [[ -n "$(ls -A "$TASKS_DIR" 2>/dev/null)" ]]; then
        # Atomic structure exists - this is the correct format
        :
    elif [[ -f "$FEATURE_DIR/tasks.md" ]]; then
        # Legacy tasks.md detected - refuse to proceed; require explicit migration
        echo "ERROR: Found legacy tasks.md in $FEATURE_DIR" >&2
        echo "Per Constitution Article IX (Directive 2), a single tasks.md is FORBIDDEN." >&2
        echo "Run: scripts/bash/migrate-legacy-tasks.sh \"$FEATURE_DIR\"" >&2
        echo "to convert it to the atomic tasks/ directory structure." >&2
        exit 1
    else
        echo "ERROR: No task structure found in $FEATURE_DIR" >&2
        echo "Run /atomicspec.tasks first to create atomic task files." >&2
        exit 1
    fi

    # Also check for required Atomic Traceability files
    if [[ ! -f "$INDEX" ]]; then
        echo "WARNING: index.md not found. Required for Atomic Traceability Model." >&2
    fi
    if [[ ! -f "$TRACEABILITY" ]]; then
        echo "WARNING: traceability.md not found. Required for Atomic Traceability Model." >&2
    fi
fi

# Build list of available documents
docs=()

# Always check these optional docs
[[ -f "$RESEARCH" ]] && docs+=("research.md")
[[ -f "$DATA_MODEL" ]] && docs+=("data-model.md")

# Check contracts directory (only if it exists and has files)
if [[ -d "$CONTRACTS_DIR" ]] && [[ -n "$(ls -A "$CONTRACTS_DIR" 2>/dev/null)" ]]; then
    docs+=("contracts/")
fi

[[ -f "$QUICKSTART" ]] && docs+=("quickstart.md")

# Include atomic traceability files if they exist
[[ -f "$INDEX" ]] && docs+=("index.md")
[[ -f "$TRACEABILITY" ]] && docs+=("traceability.md")

# Include tasks/ directory if requested and it exists (Atomic Traceability Model)
if $INCLUDE_TASKS; then
    if [[ -d "$TASKS_DIR" ]] && [[ -n "$(ls -A "$TASKS_DIR" 2>/dev/null)" ]]; then
        docs+=("tasks/")
    fi
fi

# Output results
if $JSON_MODE; then
    # Build JSON array of documents
    if [[ ${#docs[@]} -eq 0 ]]; then
        json_docs="[]"
    else
        json_docs=$(printf '"%s",' "${docs[@]}")
        json_docs="[${json_docs%,}]"
    fi
    
    printf '{"FEATURE_DIR":"%s","AVAILABLE_DOCS":%s}\n' "$FEATURE_DIR" "$json_docs"
else
    # Text output
    echo "FEATURE_DIR:$FEATURE_DIR"
    echo "AVAILABLE_DOCS:"
    
    # Show status of each potential document
    check_file "$RESEARCH" "research.md"
    check_file "$DATA_MODEL" "data-model.md"
    check_dir "$CONTRACTS_DIR" "contracts/"
    check_file "$QUICKSTART" "quickstart.md"
    
    # Check atomic traceability files
    check_file "$INDEX" "index.md"
    check_file "$TRACEABILITY" "traceability.md"

    if $INCLUDE_TASKS; then
        check_dir "$TASKS_DIR" "tasks/"
    fi
fi

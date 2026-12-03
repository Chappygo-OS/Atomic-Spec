---
description: Perform a non-destructive cross-artifact consistency and quality analysis across spec.md, plan.md, and the tasks/ directory after task generation.
scripts:
  sh: scripts/bash/check-prerequisites.sh --json --require-tasks --include-tasks
  ps: scripts/powershell/check-prerequisites.ps1 -Json -RequireTasks -IncludeTasks
---

## User Input

```text
$ARGUMENTS
```

You **MUST** consider the user input before proceeding (if not empty).

## Goal

Identify inconsistencies, duplications, ambiguities, and underspecified items across the three core artifacts (`spec.md`, `plan.md`, `tasks/` directory) before implementation. This command MUST run only after `/atomicspec.tasks` has successfully produced a complete `tasks/` directory with individual `T-XXX-[name].md` task files.

## Operating Constraints

**STRICTLY READ-ONLY**: Do **not** modify any files. Output a structured analysis report. Offer an optional remediation plan (user must explicitly approve before any follow-up editing commands would be invoked manually).

**Constitution Authority**: The project constitution (`/memory/constitution.md`) is **non-negotiable** within this analysis scope. Constitution conflicts are automatically CRITICAL and require adjustment of the spec, plan, or tasks—not dilution, reinterpretation, or silent ignoring of the principle. If a principle itself needs to change, that must occur in a separate, explicit constitution update outside `/atomicspec.analyze`.

## Execution Steps

### 1. Initialize Analysis Context

Run `{SCRIPT}` once from repo root and parse JSON for FEATURE_DIR and AVAILABLE_DOCS. Derive absolute paths:

- SPEC = FEATURE_DIR/spec.md
- PLAN = FEATURE_DIR/plan.md
- TASKS_DIR = FEATURE_DIR/tasks/ (individual T-XXX-*.md files)
- TRACEABILITY = FEATURE_DIR/traceability.md

Abort with an error message if any required artifact is missing (instruct the user to run missing prerequisite command). If `tasks/` directory is missing, do not fall back to a single `tasks.md` — that artifact no longer exists in this framework.
For single quotes in args like "I'm Groot", use escape syntax: e.g 'I'\''m Groot' (or double-quote if possible: "I'm Groot").

### 2. Load Artifacts (Progressive Disclosure)

Load only the minimal necessary context from each artifact:

**From spec.md:**

- Overview/Context
- Functional Requirements
- Non-Functional Requirements
- User Stories
- Edge Cases (if present)

**From plan.md:**

- Architecture/stack choices
- Data Model references
- Phases
- Technical constraints

**From tasks/ directory (individual T-XXX-*.md files):**

- Task IDs (from filenames and frontmatter)
- Descriptions
- Phase grouping
- Parallel markers [P]
- Referenced file paths
- Embedded context (registry values, gate criteria)

**From constitution:**

- Load `/memory/constitution.md` for principle validation

**From registry (per Constitution Directive 7):**

- Load `specs/_defaults/registry.yaml` for project defaults validation
- Extract all non-null values as "expected" tech decisions
- **Critical sections**: `architecture.*`, `code_patterns.*` - these affect code structure
- Verify plan.md architecture decisions match registry

**Design & consistency inputs (v0.6+)** — presence checks only; read headings/fields, not bodies:

- plan.md Technical Context fields `**UI Feature**: yes|no` and `**Flow Fidelity**: 1|2|3`
  (absent = legacy pre-v0.6 feature → pass G is skipped for screen checks, see below)
- plan.md `## Reuse Decisions` table (rows: artifact, `Reuse | Extend | New`, existing id, justification)
- spec.md `## Reuse & Overlap` (presence only)
- Existence of `FEATURE_DIR/screens.md`, `FEATURE_DIR/user-flows.md`, `FEATURE_DIR/ia-map.md`,
  `FEATURE_DIR/data-model.md`, `FEATURE_DIR/contracts/`
- Design brief: `registry.ui_specs.visual_direction.brief_path`, default `specs/_defaults/design-brief.md` (existence only)
- Inventory: `specs/_inventory/inventory.yaml` or any `specs/_inventory/features/*.yaml` (existence only)
- Registry keys `code_patterns.dto_strategy`, `code_patterns.mapping_approach`,
  `code_patterns.shared_types_location`, `code_patterns.validation_boundary`,
  `frontend.state_architecture` (missing key = null)
- Per task file: `**Task Target**`, `**Target Layer**` (Implementation Context), and whether the
  Embedded Context contains a `Design Slice` heading and a `Reuse Context` heading or line
  (presence only)

### 3. Build Semantic Models

Create internal representations (do not include raw artifacts in output):

- **Requirements inventory**: Each functional + non-functional requirement with a stable key (derive slug based on imperative phrase; e.g., "User can upload file" → `user-can-upload-file`)
- **User story/action inventory**: Discrete user actions with acceptance criteria
- **Task coverage mapping**: Map each task to one or more requirements or stories (inference by keyword / explicit reference patterns like IDs or key phrases)
- **Constitution rule set**: Extract principle names and MUST/SHOULD normative statements

### 4. Detection Passes (Token-Efficient Analysis)

Focus on high-signal findings. Limit to 50 findings total; aggregate remainder in overflow summary.

#### A. Duplication Detection

- Identify near-duplicate requirements
- Mark lower-quality phrasing for consolidation

#### B. Ambiguity Detection

- Flag vague adjectives (fast, scalable, secure, intuitive, robust) lacking measurable criteria
- Flag unresolved placeholders (TODO, TKTK, ???, `<placeholder>`, etc.)

#### C. Underspecification

- Requirements with verbs but missing object or measurable outcome
- User stories missing acceptance criteria alignment
- Tasks referencing files or components not defined in spec/plan

#### D. Constitution Alignment

- Any requirement or plan element conflicting with a MUST principle
- Missing mandated sections or quality gates from constitution

#### E. Coverage Gaps

- Requirements with zero associated tasks
- Tasks with no mapped requirement/story
- Non-functional requirements not reflected in tasks (e.g., performance, security)

#### E2. Registry Alignment (per Constitution Directive 7)

- Tech decisions in plan.md that differ from registry without DEVIATION block
- Missing registry values that should have been set during planning
- Undocumented deviations from project defaults
- Tasks using technologies not matching registry (e.g., registry says `zustand` but task uses `redux`)

**Registry alignment issues are automatically HIGH severity** - they indicate either:
1. Plan was created before registry existed (needs sync)
2. Deviation was made without proper documentation
3. Registry was updated but plan/tasks weren't

#### F. Inconsistency

- Terminology drift (same concept named differently across files)
- Data entities referenced in plan but absent in spec (or vice versa)
- Task ordering contradictions (e.g., integration tasks before foundational setup tasks without dependency note)
- Conflicting requirements (e.g., one requires Next.js while other specifies Vue)

#### G. Design & Consistency (v0.6+)

**Scope (R20)**: presence and justification ONLY. `/analyze` does not judge whether a reuse
decision is right or whether two components really duplicate each other — that is
`/atomicspec.review` (code-level) and `/atomicspec.cleanup` (functional duplicates).

**Legacy guard**: a feature is v0.6-governed when plan.md carries `**UI Feature**` OR a
`## Reuse Decisions` heading OR traceability.md has `## Reviews`. For older features, emit a single
LOW note "pre-v0.6 feature — design & consistency checks skipped" and run none of G1–G6.

| ID | Check | Condition | Severity |
|----|-------|-----------|----------|
| G1 | Reuse Decisions present | plan.md introduces new pages/routes/endpoints/components/DTOs (from plan structure, data-model.md, contracts/) but has no `## Reuse Decisions` section, or an introduced artifact has no row | HIGH |
| G2 | No unjustified `New` | a Reuse Decisions row with decision `New` and an empty / placeholder justification (`-`, `TBD`, `N/A`, `[...]`) | HIGH |
| G2b | Spec scan ran | spec.md has no `## Reuse & Overlap` section | MEDIUM |
| G3 | Screen inventory | `**UI Feature**: yes` and `**Flow Fidelity**` ≤ 2 and `screens.md` missing; at fidelity 1 also `user-flows.md` and `ia-map.md` missing (one finding per missing file). Fidelity 3 → nothing required. Fields absent → not checked | CRITICAL (Gate Compliance, Directive 4 — check-prerequisites should have blocked /tasks) |
| G4 | Design brief | `**UI Feature**: yes` and no design brief file at `brief_path` / default path | MEDIUM (warn — tasks fall back to "No design brief — follow ui_specs + visual-direction implementer rules") |
| G5 | DTO / state decisions | `contracts/` or `data-model.md` exists and any of `code_patterns.dto_strategy`, `mapping_approach`, `shared_types_location`, `validation_boundary` is null; for UI features also `frontend.state_architecture` null | MEDIUM (warn — Directive 7 decision left open) |
| G6a | Design Slice embedded | `**UI Feature**: yes` and a non-test task with `**Target Layer**` `frontend` or `mobile` (incl. UI `wiring` tasks) lacks a `Design Slice` heading in its Embedded Context | HIGH (Directive 8 — the implementer may not read the brief under Context Pinning) |
| G6b | Reuse Context embedded | an inventory exists and a non-`setup` task has neither a `Reuse Context` heading nor a `Reuse Context:` line (a line such as "no matching inventory entries" or "grep-based (no inventory)" counts as present) | MEDIUM |

Report G findings in the main findings table with Category `Design & Consistency` and IDs `G1…`.

### 5. Severity Assignment

Use this heuristic to prioritize findings:

- **CRITICAL**: Violates constitution MUST, missing core spec artifact, or requirement with zero coverage that blocks baseline functionality
- **HIGH**: Duplicate or conflicting requirement, ambiguous security/performance attribute, untestable acceptance criterion
- **MEDIUM**: Terminology drift, missing non-functional task coverage, underspecified edge case
- **LOW**: Style/wording improvements, minor redundancy not affecting execution order

### 6. Produce Compact Analysis Report

Output a Markdown report (no file writes) with the following structure:

## Specification Analysis Report

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| A1 | Duplication | HIGH | spec.md:L120-134 | Two similar requirements ... | Merge phrasing; keep clearer version |

(Add one row per finding; generate stable IDs prefixed by category initial.)

**Coverage Summary Table:**

| Requirement Key | Has Task? | Task IDs | Notes |
|-----------------|-----------|----------|-------|

**Constitution Alignment Issues:** (if any)

**Registry Alignment Issues:** (if any - per Directive 7)

| Key | Registry Value | Plan/Task Value | Status |
|-----|---------------|-----------------|--------|
| backend.framework | fastapi | express | ⚠️ UNDOCUMENTED DEVIATION |

**Unmapped Tasks:** (if any)

**Design & Consistency (v0.6+):** (omit for pre-v0.6 features)

| Check | Result |
|-------|--------|
| Reuse Decisions rows / `New` without justification | 7 rows / 0 |
| spec.md `## Reuse & Overlap` | present |
| UI Feature / Flow Fidelity | yes / 2 |
| screens.md · user-flows.md · ia-map.md | ✅ · n/a · n/a |
| Design brief | present |
| DTO / state registry keys null | 0 |
| UI tasks missing Design Slice / tasks missing Reuse Context | 0 / 0 |

**Metrics:**

- Total Requirements
- Total Tasks
- Coverage % (requirements with >=1 task)
- Ambiguity Count
- Duplication Count
- Critical Issues Count

### 7. Provide Next Actions

At end of report, output a concise Next Actions block:

- If CRITICAL issues exist: Recommend resolving before `/atomicspec.implement`
- If only LOW/MEDIUM: User may proceed, but provide improvement suggestions
- Provide explicit command suggestions: e.g., "Run /atomicspec.specify with refinement", "Run /atomicspec.plan to adjust architecture", "Manually add a task file in tasks/ to add coverage for 'performance-metrics'"

### 8. Offer Remediation

Ask the user: "Would you like me to suggest concrete remediation edits for the top N issues?" (Do NOT apply them automatically.)

## Operating Principles

### Context Efficiency

- **Minimal high-signal tokens**: Focus on actionable findings, not exhaustive documentation
- **Progressive disclosure**: Load artifacts incrementally; don't dump all content into analysis
- **Token-efficient output**: Limit findings table to 50 rows; summarize overflow
- **Deterministic results**: Rerunning without changes should produce consistent IDs and counts

### Analysis Guidelines

- **NEVER modify files** (this is read-only analysis)
- **NEVER hallucinate missing sections** (if absent, report them accurately)
- **Prioritize constitution violations** (these are always CRITICAL)
- **Use examples over exhaustive rules** (cite specific instances, not generic patterns)
- **Report zero issues gracefully** (emit success report with coverage statistics)

## Context

{ARGS}

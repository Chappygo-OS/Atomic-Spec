# Implementation Plan: [FEATURE]

**Branch**: `[###-feature-name]` | **Date**: [DATE] | **Spec**: [link]
**Input**: Feature specification from `/specs/[###-feature-name]/spec.md`

**Note**: This template is filled in by the `/atomicspec.plan` command. See `.specify/templates/commands/plan.md` for the execution workflow.

## Lifecycle Markers

<!--
  Script-managed. Do NOT hand-edit. (v0.3+)
  Populated by scripts/{bash,powershell}/stamp-lifecycle.{sh,ps1} during
  /atomicspec.plan. Authoring lifecycle only — plan.md is never "implemented"
  (Article IX, Directive 9). Empty section = legacy / pre-v0.3 artifact,
  treated as `legacy_closed`.
-->

## Planning Configuration

<!--
  This section is filled during the Initial Configuration phase of /atomicspec.plan.
  The AI interviews the user using AskUserQuestion to gather preferences.
-->

**Configured At**: [timestamp]

| Setting | Value |
|---------|-------|
| Subagents | [Enabled/Disabled] |
| Available Subagents | [list or "None"] |
| Competitive Analysis | [Yes/No/Pending] |
| Review Depth | [Full/Quick/Auto] |

**Subagent Details** (if enabled):
- [ ] api-contracts.md - API design, OpenAPI
- [ ] data-architecture.md - Database, tenancy
- [ ] auth-rbac.md - Authentication, permissions
- [ ] [custom subagents...]

<!--
  ============================================================================
  CONSTITUTION ARTICLE IX COMPLIANCE: GATE COMPLIANCE (Directive 4)

  Before this plan can proceed to task generation, the following Knowledge
  Station gates MUST be verified:

  - Station 06 (API Contracts): OpenAPI covers MVP, error schema standardized
  - Station 07 (Data Architecture): Tenancy model documented, isolation plan exists
  - Station 08 (Auth & RBAC): ADRs exist, permission matrix defined
  - Station 12 (CI/CD): Environments spec exists, release checklist defined
  - Station 13 (Security): Threat model MVP exists, security baseline checked

  This is NON-NEGOTIABLE per the Constitution.
  ============================================================================
-->

## Summary

[Extract from feature spec: primary requirement + technical approach from research]

## Technical Context

<!--
  🛑 STOP: MANDATORY GATES - ARCHITECTURE STATIONS

  BEFORE planning the architecture, you MUST read and verify gates for ALL relevant stations:

  📋 STATION 06 - API Contracts (IF API involved)
  READ: `.specify/knowledge/stations/06-api-contracts.md`
  GATES:
  - [ ] OpenAPI/contract covers all MVP endpoints
  - [ ] Error schema is standardized (error.code, error.message, requestId)
  - [ ] Tenant scoping is consistent across all endpoints
  - [ ] Idempotency strategy defined for mutations

  📋 STATION 07 - Data Architecture (IF Database involved)
  READ: `.specify/knowledge/stations/07-data-architecture.md`
  GATES:
  - [ ] Tenancy model documented (Shared DB/Schema, Shared DB/Sep Schema, Sep DB)
  - [ ] Enforcement pattern defined (server-side only, no naked queries)
  - [ ] Baseline entities included (Tenant, User, Membership, Role, etc.)
  - [ ] Isolation test plan exists

  📋 STATION 08 - Auth & RBAC (IF Auth involved)
  READ: `.specify/knowledge/stations/08-auth-rbac.md`
  GATES:
  - [ ] ADRs exist for auth decisions (Session vs JWT)
  - [ ] Permission Matrix defined (Roles → Permissions)
  - [ ] Membership requirement documented
  - [ ] Billing/Limit integration into auth flow specified

  📋 STATION 12 - CI/CD & Release (ALWAYS)
  READ: `.specify/knowledge/stations/12-cicd-release.md`
  GATES:
  - [ ] Environments Spec defined (Local, Dev, Staging, Prod)
  - [ ] CI Pipeline Spec defined (Lint, Tests, Security scans)
  - [ ] Release Checklist exists (migrations, feature flags, monitoring)

  📋 STATION 13 - Security Baseline (ALWAYS)
  READ: `.specify/knowledge/stations/13-security.md`
  GATES:
  - [ ] Threat Model MVP defined (top threats identified)
  - [ ] Security Baseline Checklist completed
  - [ ] Rate limiting strategy defined for auth endpoints

  If ANY gate cannot be satisfied, STOP and document what's missing.
-->

<!--
  ACTION REQUIRED: Replace the content in this section with the technical details
  for the project. The structure here is presented in advisory capacity to guide
  the iteration process.
-->

<!--
  The six fields below are REQUIRED — `check-prerequisites --check-gates` will
  reject unfilled `[placeholder]` values. Replace every bracketed hint with a real
  answer. For Storage on services with no persistence, use `N/A` (not a bracketed
  placeholder). For Project Type, pick one of `single`, `web`, or `mobile`.
-->
**Language/Version**: [e.g., Python 3.11, Swift 5.9, Rust 1.75 or NEEDS CLARIFICATION]
**Primary Dependencies**: [e.g., FastAPI, UIKit, LLVM or NEEDS CLARIFICATION]
**Storage**: [REQUIRED — write actual storage (e.g., PostgreSQL, CoreData, files) or literal N/A]
**Testing**: [e.g., pytest, XCTest, cargo test or NEEDS CLARIFICATION]
**Target Platform**: [e.g., Linux server, iOS 15+, WASM or NEEDS CLARIFICATION]
**Project Type**: [REQUIRED — one of: single, web, mobile]
**Performance Goals**: [domain-specific, e.g., 1000 req/s, 10k lines/sec, 60 fps or NEEDS CLARIFICATION]
**Constraints**: [domain-specific, e.g., <200ms p95, <100MB memory, offline-capable or NEEDS CLARIFICATION]
**Scale/Scope**: [domain-specific, e.g., 10k users, 1M LOC, 50 screens or NEEDS CLARIFICATION]

<!--
  v0.6+: written by /atomicspec.plan Phase 0.8 Step 8 for EVERY feature.
  `check-prerequisites` (tasks phase) reads them: UI Feature = yes with
  Flow Fidelity ≤ 2 requires screens.md; Flow Fidelity 1 also requires
  user-flows.md + ia-map.md. Absent fields = legacy feature, not blocked.
-->
**UI Feature**: [yes | no]
**Flow Fidelity**: [1 | 2 | 3 — use 3 when UI Feature is no]

## Tech Stack Approval

<!--
  CONSTITUTION ARTICLE IX, DIRECTIVE 6: Human-In-The-Loop Checkpoints

  This section is filled during Phase 0.5 (Tech Stack Review Checkpoint).
  The AI MUST pause after Phase 0 research and present all decisions for user approval
  before proceeding to Phase 1 (Design & Contracts).

  DO NOT proceed to Phase 1 until this section shows "Approved" status.
-->

| Decision          | Value | Source   | Approved |
|-------------------|-------|----------|----------|
| Language/Version  |       | Spec/Assumed | [ ] |
| Primary Framework |       | Spec/Assumed | [ ] |
| Storage           |       | Spec/Assumed | [ ] |
| ORM/Data Layer    |       | Spec/Assumed | [ ] |
| Testing Framework |       | Spec/Assumed | [ ] |
| Target Platform   |       | Spec/Assumed | [ ] |

**Assumptions Made** (items marked "Assumed" above):

| Item | Assumed Value | Rationale |
|------|---------------|-----------|
| [item] | [value] | [why assumed] |

**Approval Status**: Pending
**Approved By**: [awaiting user confirmation]
**Approved At**: [timestamp]
**Revisions**: [none / list any changes made during review]

## Coding Standards

<!--
  This section is filled during Phase 0.5 (Tech Stack Review Checkpoint).
  The user selects coding conventions via AskUserQuestion.
  These conventions MUST be followed in all task files and implementation.
-->

### Naming Conventions

| Context | Convention | Example |
|---------|------------|---------|
| Variables | [camelCase/snake_case] | `userName` / `user_name` |
| Functions | [camelCase/snake_case] | `getUserById()` / `get_user_by_id()` |
| Classes | PascalCase | `UserService` |
| Constants | SCREAMING_SNAKE_CASE | `MAX_RETRY_COUNT` |
| Files (components) | [PascalCase/kebab-case] | `UserProfile.tsx` / `user-profile.tsx` |
| Files (utilities) | kebab-case | `date-utils.ts` |
| Database tables | snake_case | `user_profiles` |
| Database columns | snake_case | `created_at` |
| API endpoints | kebab-case | `/api/user-profiles` |
| CSS classes | kebab-case | `user-profile-card` |
| Environment vars | SCREAMING_SNAKE_CASE | `DATABASE_URL` |

### Tooling

| Tool | Configuration | Command |
|------|---------------|---------|
| Linter | [config file path] | `[lint command]` |
| Formatter | [config file path] | `[format command]` |
| Type Checker | [config file path] | `[type check command]` |

### Agreed Standards

- **Language Style Guide**: [link or name, e.g., "Airbnb JavaScript Style Guide"]
- **Pre-commit Hooks**: [Yes/No]
- **Enforced in CI**: [Yes/No]

**Standards Approved By**: [user]
**Standards Approved At**: [timestamp]

## Tech Stack Validation

<!--
  CONSTITUTION ARTICLE IX, DIRECTIVE 6: Human-In-The-Loop Checkpoints

  This section is filled during Phase 0.6 (Compatibility Validation).
  After the user approves tech stack CHOICES (Phase 0.5), the system validates:
  - Package freshness (last publish date)
  - Deprecation notices
  - Peer dependency conflicts
  - Version compatibility
  - Security advisories

  The user then reviews findings in Phase 0.7 and either:
  - Accepts recommendations
  - Provides alternatives
  - Overrides with documented reason

  DO NOT proceed to Phase 1 until validation is complete.
-->

**Validation Date**: [timestamp]
**Validation Status**: [NOT_RUN | PASS | PASS_WITH_WARNINGS | PASS_WITH_OVERRIDES | FAIL]

### Validation Results

| Package | Proposed | Validated | Status | Notes |
|---------|----------|-----------|--------|-------|
| [package] | [version] | [resolved] | [PASS/WARN/FAIL] | [notes] |

### Warnings

| Package | Issue | Recommendation |
|---------|-------|----------------|
| [package] | [issue found] | [what to do] |

### User Overrides

<!--
  Document any warnings the user chose to accept despite recommendations.
  This creates an audit trail for future debugging.
-->

| Package | Issue | User Decision | Reason |
|---------|-------|---------------|--------|
| [package] | [issue] | [Accept/Change to X] | [user's reason] |

**Validation Approval**: Pending
**Validated By**: [awaiting user confirmation]
**Validated At**: [timestamp]

## Test Strategy

<!--
  CONSTITUTION ARTICLE IX, DIRECTIVE 6 (Extended Scope v0.5+):
  Human-In-The-Loop Checkpoints — this section is filled during Phase 0.85
  (Test Strategy Derivation) IF the user opted in via testing.enabled at
  /clarify or via the Phase 0 migration hook. If testing.enabled is false
  or null in a non-interactive session, this section stays as a placeholder
  and Phase 0.85 logs a skip reason.

  Directive 8 (Self-Contained Tasks) v0.5+: `/atomicspec.tasks` slices the
  table below per test-writing T-XXX file and embeds the relevant row as
  the "Test Strategy Slice" — so implementer respects Context Pinning (D3)
  without ever reading plan.md.

  Rows use MANUAL-CONFIGURE fallback when no matching subagent is found
  in `.specify/subagents/testing/`. Never silent.
-->

**Consent Status**: [derived / skipped-user-opted-out / skipped-non-interactive / migrated_v0.5]
**Consent Provenance**: [human / accepted_recommendation / migrated_v0.5]
**Test Approach**: [test_first / test_after] <!-- v0.6+: registry testing.approach, asked once in Phase 0.85 -->

| Layer | Test Type | Tool (default) | Coverage | Task-Range Slot | Subagent / Source | Rationale |
|-------|-----------|----------------|----------|-----------------|-------------------|-----------|
| [filled by Phase 0.85] | [unit/integration/e2e/perf/a11y/security] | [tool or `MANUAL-CONFIGURE — no subagent matched X`] | [%] | [T-NNN or interleaved] | [.specify/subagents/testing/...] | [why this row] |

**Approval**: Pending
**Approved By**: [awaiting user confirmation]
**Approved At**: [timestamp]

**Row-level overrides**: [list any row where user chose Change tool / Change coverage / Drop this layer, with reason]

## Frontend/UI Specifications

<!--
  CONSTITUTION ARTICLE IX, DIRECTIVE 6: Human-In-The-Loop Checkpoints

  This section is filled during Phase 0.8 (Frontend/UI Specifications Checkpoint).
  ONLY applies if the feature involves frontend/UI work.

  The AI interviews the user using AskUserQuestion to gather UI preferences.
  All UI implementation MUST follow these specifications.

  Skip this section if:
  - Feature is backend-only (API, CLI, worker)
  - No frontend framework in tech stack
-->

**UI Specifications Status**: [N/A - Backend Only | Pending | Approved]

### Core UI Stack

| Setting          | Value                          | Notes                |
|------------------|--------------------------------|----------------------|
| UI Library       | [e.g., Tailwind + Headless UI] | [why chosen]         |
| Design System    | [Existing tokens/Minimal/None] | [token source]       |
| State Management | [Context/Zustand/Redux/TanStack] | [scope notes]      |
| Form Handling    | [RHF + Zod/Formik/Native]      | [validation approach]|

### UI Features

| Feature              | Enabled | Implementation Notes            |
|----------------------|---------|---------------------------------|
| Dark Mode            | [ ]     | [theme provider, storage]       |
| Responsive/Mobile    | [ ]     | [breakpoints strategy]          |
| Accessibility (WCAG) | [ ]     | [compliance level, testing]     |
| Animations           | [ ]     | [library, motion guidelines]    |

### Design Tokens

<!--
  If using existing design tokens, document the source and format.
-->

| Token Category | Source         | Format     | Location          |
|----------------|----------------|------------|-------------------|
| Colors         | [Figma/Manual] | [CSS/JSON] | [path to tokens]  |
| Typography     | [Figma/Manual] | [CSS/JSON] | [path to tokens]  |
| Spacing        | [Figma/Manual] | [CSS/JSON] | [path to tokens]  |
| Breakpoints    | [Figma/Manual] | [CSS/JSON] | [path to tokens]  |

### Component Standards

<!--
  Rules that ALL components must follow. Enforced by the conformance review (`/atomicspec.review`, implement Phase 8.3).
-->

| Standard              | Rule                                         |
|-----------------------|----------------------------------------------|
| Component naming      | [PascalCase/kebab-case]                      |
| File structure        | [component per file / feature folders]       |
| Props interface       | [TypeScript interface / PropTypes]           |
| Default exports       | [Yes/No - named exports preferred]           |
| Styling approach      | [CSS modules / Tailwind / styled-components] |
| Test file location    | [alongside / __tests__ folder]               |

### Additional UI Requirements

<!--
  Any custom specifications provided by the user during Phase 0.8.
-->

[List any additional UI rules, constraints, or preferences specified by user]

### UI Specifications Approval

**Approved By**: [awaiting user confirmation]
**Approved At**: [timestamp]
**Revisions**: [none / list changes made during review]

## Visual Direction

<!--
  v0.6+: filled during Phase 0.8 Step 3.5 (Visual Direction) for UI features.
  The brief is project-level (specs/_defaults/design-brief.md); this section
  records how THIS feature uses it. Under Context Pinning the implementer
  never reads the brief — /atomicspec.tasks embeds a Design Slice per UI task.
  Backend-only features: write "N/A - Backend Only".
-->

**Visual Direction Status**: [N/A - Backend Only | Used existing | Extended | Revised | New]
**Brief**: `specs/_defaults/design-brief.md` | **Tokens**: `specs/_defaults/design-tokens.json`
**Chosen Direction**: [name — palette names, display/body type pairing, signature element]
**Source**: [design_system_import | user_samples | competitor_research | theme_description | mixed]
**Impression**: [3–5 adjectives] | **Must NOT feel like**: [1–2 statements]
**Approved By**: [awaiting user confirmation]
**Approved At**: [timestamp]

## Constitution Check

_GATE: Must pass before Phase 0 research. Re-check after Phase 1 design._

[Gates determined based on constitution file]

## Project Structure

### Documentation (this feature)

```text
specs/[###-feature]/
├── spec.md              # Feature specification (/atomicspec.specify output)
├── plan.md              # This file (/atomicspec.plan output)
├── research.md          # Phase 0 output (/atomicspec.plan)
├── data-model.md        # Phase 1 output (/atomicspec.plan)
├── quickstart.md        # Phase 1 output (/atomicspec.plan)
├── contracts/           # Phase 1 output (/atomicspec.plan)
├── screens.md           # Phase 1 output, UI features at Flow Fidelity ≤ 2 (v0.6+)
├── user-flows.md        # Phase 1 output, Flow Fidelity 1 only (v0.6+)
├── ia-map.md            # Phase 1 output, Flow Fidelity 1 only (v0.6+)
│
│   🆕 ATOMIC TRACEABILITY STRUCTURE (created by /atomicspec.tasks):
│
├── index.md             # Feature dashboard - entry point
├── traceability.md      # Requirement-to-task mapping matrix
└── tasks/               # Atomic task directory (NOT a single tasks.md!)
    ├── T-001-setup-project.md
    ├── T-010-create-user-model.md
    ├── T-020-implement-endpoint.md
    └── ...
```

<!--
  Per Constitution Article IX (Atomic Injunction):
  - The /atomicspec.tasks command MUST create a tasks/ directory
  - It is FORBIDDEN to create a single tasks.md file
  - Each task is an individual T-XXX-[name].md file
-->

### Source Code (repository root)

<!--
  ACTION REQUIRED: Replace the placeholder tree below with the concrete layout
  for this feature. Delete unused options and expand the chosen structure with
  real paths (e.g., apps/admin, packages/something). The delivered plan must
  not include Option labels.
-->

```text
# [REMOVE IF UNUSED] Option 1: Single project (DEFAULT)
src/
├── models/
├── services/
├── cli/
└── lib/

tests/
├── contract/
├── integration/
└── unit/

# [REMOVE IF UNUSED] Option 2: Web application (when "frontend" + "backend" detected)
backend/
├── src/
│   ├── models/
│   ├── services/
│   └── api/
└── tests/

frontend/
├── src/
│   ├── components/
│   ├── pages/
│   └── services/
└── tests/

# [REMOVE IF UNUSED] Option 3: Mobile + API (when "iOS/Android" detected)
api/
└── [same as backend above]

ios/ or android/
└── [platform-specific structure: feature modules, UI flows, platform tests]
```

**Structure Decision**: [Document the selected structure and reference the real
directories captured above]

## Reuse Decisions

<!--
  v0.6+: filled in Phase 1 step 0, BEFORE data-model / contracts / screens are
  generated. Inputs: specs/_inventory/inventory.yaml + specs/_inventory/features/*.yaml
  (and a codebase grep when there is no inventory or coverage is partial).
  One row per page / route / endpoint / component / service / store / DTO the
  design introduces. GATE: no `New` row without a justification; overlap with an
  existing purpose is resolved by the user (AskUserQuestion).
  /atomicspec.tasks embeds the matching rows as each task's Reuse Context (Directive 8).
-->

| Artifact | Kind | Decision | Existing id / path | Justification |
|----------|------|----------|--------------------|---------------|
| [name] | [page/route/endpoint/component/service/store/dto] | [Reuse/Extend/New] | [inventory id or path / —] | [why — required for New] |

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

| Violation                  | Why Needed         | Simpler Alternative Rejected Because |
| -------------------------- | ------------------ | ------------------------------------ |
| [e.g., 4th project]        | [current need]     | [why 3 projects insufficient]        |
| [e.g., Repository pattern] | [specific problem] | [why direct DB access insufficient]  |

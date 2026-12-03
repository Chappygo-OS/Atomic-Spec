---
description: Execute the implementation planning workflow using the plan template to generate design artifacts.
handoffs:
  - label: Create Tasks
    agent: atomicspec.tasks
    prompt: Break the plan into tasks
    send: true
  - label: Create Checklist
    agent: atomicspec.checklist
    prompt: Create a checklist for the following domain...
scripts:
  sh: scripts/bash/setup-plan.sh --json
  ps: scripts/powershell/setup-plan.ps1 -Json
validation_scripts:
  sh: scripts/bash/validate-tech-stack.sh --json
  ps: scripts/powershell/validate-tech-stack.ps1 -Json
agent_scripts:
  sh: scripts/bash/update-agent-context.sh __AGENT__
  ps: scripts/powershell/update-agent-context.ps1 -AgentType __AGENT__
---

## User Input

```text
$ARGUMENTS
```

You **MUST** consider the user input before proceeding (if not empty).

## Outline

1. **Setup**: Run `{SCRIPT}` from repo root and parse JSON for FEATURE_SPEC, IMPL_PLAN, SPECS_DIR, BRANCH.

1.5. **Pre-flight: detect unfinished earlier work (v0.3+, per Constitution Directive 9)**:

   Check BOTH `spec.md` AND `clarify-log.md` (the latter only if it exists — clarify is optional). Either being in `authoring_in_progress` blocks planning.

   ```bash
   scripts/bash/stamp-lifecycle.sh status "$FEATURE_SPEC" --json
   # If clarify-log.md exists, also:
   [ -f "$SPECS_DIR/$BRANCH/clarify-log.md" ] && scripts/bash/stamp-lifecycle.sh status "$SPECS_DIR/$BRANCH/clarify-log.md" --json
   ```
   ```powershell
   scripts\powershell\stamp-lifecycle.ps1 -Command status -Artifact "$FEATURE_SPEC" -Json
   $clog = "$SPECS_DIR\$BRANCH\clarify-log.md"
   if (Test-Path $clog) { scripts\powershell\stamp-lifecycle.ps1 -Command status -Artifact $clog -Json }
   ```

   Parse each JSON. If ANY reports `state=authoring_in_progress`, ABORT with:
   > "Unfinished <phase> detected (artifact: <path>, started <ts> by <provider>). Run /atomicspec.<phase> to finish, or /atomicspec.implement for the full resume procedure."

   This is the lightweight cross-phase guard. Only `/atomicspec.implement` performs the full Phase 0 Orientation.

2. **Load context**: Read FEATURE_SPEC and `/memory/constitution.md`. Load IMPL_PLAN template (already copied).

2.5. **Stamp Lifecycle Markers — open authoring on plan.md (v0.3+)**:

   IMPL_PLAN was just copied by setup-plan and contains the `## Lifecycle Markers` heading. Initialize and open the authoring lifecycle:

   ```bash
   scripts/bash/stamp-lifecycle.sh init  "$IMPL_PLAN" --lifecycle authoring
   scripts/bash/stamp-lifecycle.sh start "$IMPL_PLAN" --lifecycle authoring --provider {{AGENT_NAME}} --verify-depth deep
   ```
   ```powershell
   scripts\powershell\stamp-lifecycle.ps1 -Command init  -Artifact "$IMPL_PLAN" -Lifecycle authoring
   scripts\powershell\stamp-lifecycle.ps1 -Command start -Artifact "$IMPL_PLAN" -Lifecycle authoring -Provider {{AGENT_NAME}} -VerifyDepth deep
   ```

   `verify-depth deep` is set on plan.md because plan changes touch many downstream decisions — light verify on a half-done plan is insufficient. The resumer obeys this value; do not re-decide.

3. **Load Project Defaults Registry + Interview Gate (v0.2+)**: Read `specs/_defaults/registry.yaml` per Constitution Directive 7. Extract existing defaults to pre-populate decisions.

   **Interview gate (v0.2+)** — before any planning work, check the registry's `interview_completed` field:

   - **Validate `interview_completed` value type**: must be either `null`, missing, or a valid ISO date string (`YYYY-MM-DD`). If a truthy non-date value is found (e.g. `true`, `yes`, `1`), treat it as `null` and proceed to the null branch.

   - **If `interview_completed: null` (or missing or malformed)** (genesis behaviour):
     - Use `AskUserQuestion` (don't abort — let the user choose):
       ```
       The pre-plan interview hasn't been completed. The architectural-lurker
       registry fields aren't pinned, so /atomicspec.plan will either need to
       AskUserQuestion at every structural decision (per Directive 7) or make
       assumptions you'll have to clean up later.

       How do you want to handle it?
         A) Run /atomicspec.clarify now (recommended) — ~5-15 min, then come back
         B) Proceed with assumed defaults — plan will AskUserQuestion inline
            as structural decisions arise (slower, less structured)
         C) Cancel — exit /atomicspec.plan without doing anything
       ```
     - If user picks A: abort with exit code 0 (redirect) and print: `Run /atomicspec.clarify, then re-run /atomicspec.plan.`
     - If user picks B: set the plan.md frontmatter field `interview_skipped: true` and proceed. Downstream phases will flag this in their reports.
     - If user picks C: abort with exit code 0 and print a one-line confirmation.

   - **If `interview_completed: <YYYY-MM-DD>` (valid date)**:
     - Proceed normally. Phase 0.5/0.7 checkpoints will still surface assumptions, but the baseline is "interview ran on `<date>`".
     - If `<date>` is more than 90 days old AND the spec mentions new infrastructure areas (e.g. payment / email / scheduling) NOT pinned in the registry, advise (do not block): "Interview is N days old; consider running `/atomicspec.clarify` again to top up registry decisions for new feature areas."

   - **If the registry file is absent entirely**:
     - Instruct the user to run `/atomicspec.registry` first (it scaffolds the registry from project manifests), then return to plan. Do NOT call the gate's AskUserQuestion in this case; the user has different work to do first.

3.5. **Testing-Consent Migration Check (v0.5+)** — Runs alongside the `interview_completed` genesis check above, BEFORE Phase 0.5 begins. Handles v0.3/v0.4 registries that pre-date the `testing.enabled` field. See `docs/testing-derivation.md`.

   - Read `registry.testing.enabled` from the loaded registry.
   - **If the key is present** (value is `null`, `true`, `false`, or `"later"`): skip this hook; the value is respected as-is. Phase 0.85 handles the branching later.
   - **If the key is absent entirely** (v0.4-shaped registry, never seen this field):
     - **In non-interactive session** (`--no-review` flag OR no TTY): skip silently with logged reason `testing_migration_skipped_non_interactive`. Phase 0.85 later hits branch #5 (null in non-interactive) and skips derivation. No infinite loop.
     - **In interactive session**: use `AskUserQuestion`:
       ```
       Automated testing for this feature?

         Yes → /plan Phase 0.85 will derive per-layer test strategy
               (framework, coverage, task placement) with your row-by-row
               approval. Test tasks scheduled alongside feature work.

         No  → No test scaffolding, no derivation. This choice is
               persisted; you will not be re-asked on subsequent runs.
       ```
     - **On Yes**: write `testing.enabled: true` to registry with `_provenance.testing.enabled: migrated_v0.5`. Phase 0.85 will fire branch #2 (inline confirm-migration) before deriving.
     - **On No**: write `testing.enabled: false` with `_provenance.testing.enabled: human`. Log to `specs/_defaults/changelog.md`: `"YYYY-MM-DD: v0.5 migration — testing.enabled: false via user opt-out."` Never re-ask on subsequent runs; the presence of the key (even at `false`) suppresses re-prompt.
   - This hook mirrors the `interview_completed` genesis-branch precedent above — it is intentionally NOT inside Phase 0.5, because Phase 0.5 already fires 4 `AskUserQuestion` calls; stacking a 5th mid-flow risks question-collision UX regression.

4. **Initial Configuration (HITL)**: Use AskUserQuestion to gather preferences before starting work.

5. **Execute plan workflow**: Follow the structure in IMPL_PLAN template with configured preferences.

6. **Registry Sync (HITL)**: After all decisions are made, sync new decisions to registry with user approval.

6.5. **Stamp Lifecycle Markers — close authoring on plan.md (v0.3+)**:

   ONLY after all of:
   - Phase 13 gates pass (`check-prerequisites.sh --check-gates --gate-context plan`)
   - All 4 HITL checkpoints recorded in plan.md
   - Registry Sync (step 6) confirmed by user (and the Phase 1 Registry Sync addendum, if one was needed — v0.6+)
   - v0.6+: plan.md `## Reuse Decisions` has no unjustified `New` row; for UI features the files required by `**Flow Fidelity**` exist

   close the authoring lifecycle:

   ```bash
   scripts/bash/stamp-lifecycle.sh end "$IMPL_PLAN" --lifecycle authoring --provider {{AGENT_NAME}}
   ```
   ```powershell
   scripts\powershell\stamp-lifecycle.ps1 -Command end -Artifact "$IMPL_PLAN" -Lifecycle authoring -Provider {{AGENT_NAME}}
   ```

   If any gate failed, do NOT write the end stamp — the plan is intentionally left open so the next session can resume from where the gate failed.

7. **Stop and report**: Command ends after Phase 1 planning. Report branch, IMPL_PLAN path, and generated artifacts.

## Initial Configuration

**MANDATORY: Before any planning work, interview the user using AskUserQuestion.**

### Configuration Interview

Use AskUserQuestion with the following questions:

```
Question 1: "Would you like to use specialized subagents for this planning phase?"
Header: "Subagents"
Options:
  - Label: "Yes, use specialized agents (Recommended)"
    Description: "AI will use domain-specific agents (API design, data architecture, etc.) if available in .specify/subagents/"
  - Label: "No, use general knowledge"
    Description: "AI will handle all domains with general knowledge - faster but less specialized"

Question 2: "Do you have existing competitive analysis for this feature?"
Header: "Competitive"
Options:
  - Label: "Yes, at competitive-analysis/summary.md"
    Description: "AI will use your competitive insights to inform technical decisions"
  - Label: "No competitive analysis"
    Description: "AI will make decisions based on general best practices"
  - Label: "Run /atomicspec.AnalyzeCompetitors first"
    Description: "Stop here and run competitive analysis before planning"

Question 3: "What level of detail do you want for HITL checkpoints?"
Header: "Review depth"
Options:
  - Label: "Full review (Recommended)"
    Description: "Pause for approval at each checkpoint with detailed options"
  - Label: "Quick review"
    Description: "Show summary, ask for quick approval"
  - Label: "Auto-approve with logging"
    Description: "Proceed automatically, log decisions for later review"
```

### Subagent Discovery

If user selected "Yes, use specialized agents":

1. **Scan the subagents folder** at `.specify/subagents/`:
   - Recursively list all `**/*.md` files in the folder and all subdirectories
   - **Exclude** files starting with `_` (e.g., `_index.md`, `_template.md`)

2. **For each subagent file found**, read the YAML frontmatter to extract:
   - `name`: The subagent identifier
   - `description`: What it does and when to use it
   - `model`: Which model it prefers (if specified)

3. **List discovered subagents to the user** (names shown are **illustrative only** — real output is populated from the files actually present under `.specify/subagents/`):
   ```
   ══════════════════════════════════════════════════════════════
   📦 DISCOVERED SUBAGENTS
   ══════════════════════════════════════════════════════════════

   Found [N] specialized subagents in .specify/subagents/:

   | Subagent            | Domain (from YAML description)          |
   |---------------------|-----------------------------------------|
   | <name from file 1>  | <description from file 1>               |
   | <name from file 2>  | <description from file 2>               |
   | [...]               | [...]                                   |

   These agents will be matched dynamically to tasks in later
   phases per _subagent-discovery.md (semantic-similarity scoring).
   ══════════════════════════════════════════════════════════════
   ```

   Do NOT hardcode or assume specific agent names exist — every entry in the rendered table must come from an actual file on disk.

4. **If no subagents found** (empty folder), inform user:
   ```
   No subagents found in .specify/subagents/
   Falling back to general knowledge for all domains.
   ```

5. **Store discovered agents** in plan.md for later reference during Phase 1

### Record Configuration

Store configuration in plan.md:

```markdown
## Planning Configuration

**Configured At**: [timestamp]
**Detected Platform**: [web/ios/android/react-native/flutter/backend-only/both]

| Setting | Value |
|---------|-------|
| Platform | [web/ios/android/react-native/flutter/backend-only/both] |
| Subagents | [Enabled/Disabled] |
| Available Subagents | [list or "None"] |
| Competitive Analysis | [Yes/No/Pending] |
| Review Depth | [Full/Quick/Auto] |
```

## Phases

### Phase 0.0: Load Project Defaults Registry

**Per Constitution Article IX, Directive 7 - This step is MANDATORY.**

Before any planning work, load the project defaults registry:

**Phase 1 Prelude — Efficiency Hint (v0.4+)** _(advisory)_

Run: `atomicspec select-model --phase coordinator`

If a non-empty model name is printed, the project has configured an advisory tier for coordinator-role turns like this Phase 0.x work; agents that support per-turn model selection (Claude Code subagent `Task` tool) MAY honor it. When Phase 1 begins (Technical Context, architecture drafting, actual planning), re-run with `--phase implementer` for that phase's advisory tier. For HITL checkpoints (Phase 0.5, 0.7, 0.8, 0.9), `--phase hitl` applies. If the command prints nothing, `advisor_enabled` is `false` (v0.4 default) — proceed with default behavior; byte-for-byte v0.3 compatibility is preserved.

Advisory only: does not affect Directive 3 pinning, gate criteria, or the HITL checkpoints below. Per-feature measurement lands in a later release.

1. **Read registry file**:
   ```
   Read: specs/_defaults/registry.yaml
   ```

2. **If registry exists**, extract relevant sections for planning:
   - `architecture.*` - **CRITICAL**: System pattern, layers, API style, communication
   - `code_patterns.*` - Data access, DI, error handling, validation approach; data contracts (v0.6+): `dto_strategy`, `mapping_approach`, `shared_types_location`, `validation_boundary` (consumed in Phase 1)
   - `api.*` - API versioning, pagination, error format, resource naming
   - `backend.*` - Language, framework, ORM, auth, caching
   - `frontend.*` - Framework, rendering, UI library, state management, `state_architecture` (v0.6+)
   - `database.*` - Type, tenancy model, migrations, naming conventions
   - `error_handling.*` - Logging format, error tracking, tracing
   - `testing.*` - Frameworks, coverage targets, `approach` (v0.6+)
   - `security.*` - CORS, CSRF, rate limiting
   - `conventions.*` - Naming conventions, commit format
   - `ui_specs.*` - Dark mode, responsive, accessibility; v0.6+: `flow_fidelity`, `visual_direction.*`, `visual_review.*`

   Missing v0.6 keys read as `null` — never a migration prompt; the phases below ask only when a value is actually needed.

   **Architecture is foundational** - if `architecture.*` is null, prompt user to set it first:
   ```
   ══════════════════════════════════════════════════════════════
   ⚠️ ARCHITECTURE NOT DEFINED
   ══════════════════════════════════════════════════════════════

   The project registry has no architecture defined yet.
   Architecture decisions affect EVERYTHING else.

   We need to establish:
   - System pattern (monolith vs microservices vs serverless)
   - Code layers (clean architecture vs MVC vs vertical slice)
   - API style (REST vs GraphQL vs gRPC)
   - Communication (sync vs async vs event-driven)

   These will be set during the Tech Stack Review checkpoint.
   ══════════════════════════════════════════════════════════════
   ```

3. **If registry doesn't exist**, STOP and direct the user to create it:
   ```
   ══════════════════════════════════════════════════════════════
   🛑 PROJECT DEFAULTS REGISTRY NOT FOUND
   ══════════════════════════════════════════════════════════════

   No registry found at specs/_defaults/registry.yaml

   Per Constitution Article IX, Directive 7, all planning MUST read
   project defaults from this file. Without it, every decision in this
   plan becomes feature-specific — exactly the drift this framework
   exists to prevent.

   Recommended: run /atomicspec.registry first. It will:
     1. Scan your project manifests (package.json, pyproject.toml,
        Cargo.toml, go.mod, Dockerfile, CI workflows, etc.)
     2. Present discovered values for your confirmation (batched HITL)
     3. Interview you for non-discoverable fields (tenancy, architecture)
     4. Write specs/_defaults/registry.yaml + changelog.md atomically

   Then re-run /atomicspec.plan.
   ══════════════════════════════════════════════════════════════
   ```

   Use `AskUserQuestion` with three choices:
   - **Pause and run `/atomicspec.registry` now** (recommended) — halt planning; user runs the discovery command, then restarts `/atomicspec.plan`
   - **Proceed without registry (explicit override)** — continue with every decision marked `Source: Assumed (no registry)`; Phase 0.9 will offer to create the registry from accumulated decisions
   - **Cancel** — abort `/atomicspec.plan`

   Do NOT silently proceed. The Atomic Traceability Model requires the absence to be made visible.

4. **If registry exists but is EMPTY** (all values `null`): warn but proceed. Phase 0.9 (Registry Sync) will populate it from the decisions made during this plan.

5. **Store loaded defaults** for use in subsequent phases:
   - These will pre-populate tech stack decisions
   - Any decision matching registry = Source: "Registry"
   - Any decision NOT in registry = Source: "Assumed" (candidate for registry)

**Output**: Registry defaults loaded into planning context

### Phase 0.1: Platform Detection (MANDATORY - NEVER SKIP)

**This phase runs for ALL features, including backend-only.**

**See also**: `.specify/knowledge/_platform-resolution.md` for the canonical platform resolution algorithm that ALL commands must follow.

Platform detection must happen BEFORE tech stack validation because:
- A backend FOR a mobile app is different from a backend for web
- Platform determines verification commands, subagent selection, and wiring requirements
- Tech stack validation (Phase 0.5-0.7) needs platform context

**Registry Validation (per _platform-resolution.md)**:
Before proceeding, validate the registry exists and has target_platform set. Never silently default to web.

1. **Check spec.md for Platform header**:
   ```
   Read: FEATURE_DIR/spec.md
   → Look for "Platform:" header in frontmatter or body
   ```

2. **If not in spec.md, check registry**:
   ```
   Read: specs/_defaults/registry.yaml
   → Look for target_platform.primary
   ```

3. **If still unknown, ask user**:
   ```
   Question: "What is the target platform for this feature?"
   Header: "Platform"
   Options:
     - Label: "Web (Browser)"
       Description: "React, Vue, Angular, Svelte, or similar web framework"
     - Label: "iOS (Native)"
       Description: "Swift/SwiftUI or UIKit"
     - Label: "Android (Native)"
       Description: "Kotlin/Jetpack Compose or XML Views"
     - Label: "React Native"
       Description: "Cross-platform with React Native"
     - Label: "Flutter"
       Description: "Cross-platform with Flutter/Dart"
     - Label: "Backend-only"
       Description: "API, CLI, worker, or service with no UI"
     - Label: "Mobile + Backend"
       Description: "Mobile app with its own backend/API (interviews for BOTH stacks)"
   ```

   If user selects "Mobile + Backend", ask follow-up:
   ```
   Question: "Which mobile framework for the frontend?"
   Header: "Mobile Framework"
   Options:
     - Label: "iOS (Native)"
       Description: "Swift/SwiftUI or UIKit"
     - Label: "Android (Native)"
       Description: "Kotlin/Jetpack Compose or XML Views"
     - Label: "React Native"
       Description: "Cross-platform with React Native"
     - Label: "Flutter"
       Description: "Cross-platform with Flutter/Dart"
   ```
   Store the selected mobile framework in `mobile_framework` registry field.
   Store `Detected Platform: both`.

4. **Store detected platform** in plan.md output header:
   ```markdown
   ## Planning Configuration

   **Configured At**: [timestamp]
   **Detected Platform**: [web/ios/android/react-native/flutter/backend-only/both]

   | Setting | Value |
   |---------|-------|
   | Platform | [detected value] |
   | Subagents | [Enabled/Disabled] |
   ...
   ```

**Why this matters**: Even backend-only features need platform context. A REST API for a mobile app may need different response formats, pagination styles, or authentication flows than one for web. This information propagates to:
- Tech stack validation commands (Phase 0.6)
- Subagent selection (mobile subagents vs web subagents)
- Knowledge wiring in generated tasks

**Output**: Platform detected and stored in plan.md configuration

### Phase 0.2: Load Domain Knowledge (Assembly Line Manual)

**Per Constitution Article IX, Directive 8 - This step is MANDATORY.**

Before designing, load relevant stations and subagents based on feature domains.

**⚠️ DO NOT hard-code agent names. Use dynamic discovery.**

1. **Discover available subagents**:

   a. **Scan the subagents folder** at `.specify/subagents/`:
      - Recursively list all `**/*.md` files in the folder and all subdirectories
      - **Exclude** files starting with `_` (e.g., `_index.md`, `_template.md`)

   b. **For each subagent file found**, read the YAML frontmatter to extract:
      - `name`: The subagent identifier
      - `description`: What it does and when to use it (contains matching keywords)

   c. **Build an agent catalog** with extracted descriptions:
      ```
      | Agent Name | Description (for matching) |
      |------------|---------------------------|
      | [name from frontmatter] | [description from frontmatter] |
      | ... | ... |
      ```

2. **Extract domain keywords from spec.md**:

   Scan the feature specification for domain-relevant terms:
   - Technical terms: API, database, auth, payment, UI, tests, deploy, etc.
   - User story contexts: "user can pay", "admin dashboard", "login flow"
   - Entity mentions: users, orders, subscriptions, products, etc.
   - Actions: create, update, delete, search, filter, etc.

3. **Match spec keywords to agent descriptions** (semantic similarity):

   For each agent in the catalog:
   a. Check if agent's `description` contains keywords from the spec
   b. Check if spec context relates to agent's stated purpose
   c. **Score match quality**:
      - Multiple keyword matches → Strong match (load this agent)
      - Single keyword match → Moderate match (consider loading)
      - No overlap → Do not load

   **Example matching**:
   - Spec mentions "REST API", "endpoints" → Agent with "REST, API, microservice" in description → Match
   - Spec mentions "payment", "subscription" → Agent with "payment, billing, stripe" → Match
   - Spec mentions "React components" → Agent with "components, UI, frontend" → Match

4. **For each matched agent**:

   a. **Load the subagent file**:
      ```
      Read: .specify/subagents/[matched-agent-name].md
      ```

   b. **Extract and store**:
      - Key patterns/rules (e.g., "Every query MUST filter by tenant_id")
      - Gate criteria checklists
      - Common pitfalls to avoid
      - Required outputs/artifacts

5. **If no subagents exist but stations might help**:

   Fall back to station discovery:
   ```
   Read: .specify/knowledge/stations/00-station-map.md
   → Find relevant station for unmatched domain
   → Read: .specify/knowledge/stations/[XX]-[domain].md
   ```

6. **If NO knowledge base exists** (no stations, no subagents):

   Use AskUserQuestion:
   ```
   Question: "No Assembly Line knowledge base found. How should we proceed?"
   Header: "Knowledge"
   Options:
     - Label: "Use general best practices (Recommended)"
       Description: "AI will use training knowledge - less SaaS-specific"
     - Label: "Set up defaults now"
       Description: "I'll answer questions to establish patterns"
     - Label: "Import from template"
       Description: "Use a standard SaaS template as starting point"
   ```

4. **Report loaded knowledge**:

   ```
   ══════════════════════════════════════════════════════════════
   📚 DOMAIN KNOWLEDGE LOADED
   ══════════════════════════════════════════════════════════════

   Detected domains from spec:
   - [domain 1]: Loaded from [subagent/station]
   - [domain 2]: Loaded from [subagent/station]
   - [domain 3]: No knowledge available - using general practices

   Key rules that will be applied:
   - [Rule 1 from domain 1]
   - [Rule 2 from domain 1]
   - [Rule 3 from domain 2]

   Gate criteria to verify:
   - [ ] [Gate from domain 1]
   - [ ] [Gate from domain 2]
   ══════════════════════════════════════════════════════════════
   ```

5. **Store loaded knowledge** for use in subsequent phases:
   - These patterns inform data model design
   - Gate criteria will be embedded in task files during `/atomicspec.tasks`
   - Rules will be checked by the conformance review (`/atomicspec.review`, implement Phase 8.3)

**Output**: Domain knowledge loaded into planning context, rules documented

### Phase 0: Outline & Research

1. **Extract unknowns from Technical Context** above:
   - For each NEEDS CLARIFICATION → research task
   - For each dependency → best practices task
   - For each integration → patterns task

2. **Generate and dispatch research agents**:

   ```text
   For each unknown in Technical Context:
     Task: "Research {unknown} for {feature context}"
   For each technology choice:
     Task: "Find best practices for {tech} in {domain}"
   ```

3. **Consolidate findings** in `research.md` using format:
   - Decision: [what was chosen]
   - Rationale: [why chosen]
   - Alternatives considered: [what else evaluated]

**Output**: research.md with all NEEDS CLARIFICATION resolved

### Phase 0.5: Tech Stack Review Checkpoint (HITL #1)

**Per Constitution Article IX, Directive 6 - This checkpoint is MANDATORY.**

After Phase 0 completes, present the tech stack and get approval:

⚠️ **CRITICAL EXECUTION ORDER - YOU MUST FOLLOW THESE STEPS EXACTLY:**

1. **FIRST: Output the summary table as plain text** (DO NOT use AskUserQuestion yet!):

   ```
   ══════════════════════════════════════════════════════════════
   🛑 TECH STACK REVIEW - Phase 0.5 Checkpoint
   ══════════════════════════════════════════════════════════════

   Based on your spec, registry defaults, and research:

   | Decision          | Value             | Source       |
   |-------------------|-------------------|--------------|
   | Target Platform   | [from Phase 0.1]  | Phase 0.1    |
   | Language/Version  | [value]           | Registry/Spec/Assumed |
   | Primary Framework | [value]           | Registry/Spec/Assumed |
   | Storage           | [value]           | Registry/Spec/Assumed |
   | ORM/Data Layer    | [value]           | Registry/Spec/Assumed |
   | Testing Framework | [value]           | Registry/Spec/Assumed |

   Source Legend:
   - Phase 0.1 = Detected in Platform Detection phase
   - Registry = From specs/_defaults/registry.yaml (project standard)
   - Spec = Explicitly stated in feature spec
   - Assumed = Inferred by AI (candidate for registry)

   ⚠️ NEW DECISIONS (not in registry - will prompt to add):
   [list decisions with Source: "Assumed"]
   ══════════════════════════════════════════════════════════════
   ```

   **YOU MUST OUTPUT THIS TABLE TO THE USER BEFORE PROCEEDING.**
   The user cannot approve something they haven't seen.

2. **THEN: Use AskUserQuestion for approval** (only AFTER showing the table above):

   ```
   Question 1: "Do you approve this tech stack?"
   Header: "Tech Stack"
   Options:
     - Label: "Approve all (Recommended)"
       Description: "Accept all decisions as shown above"
     - Label: "Approve with changes"
       Description: "I'll specify what to change"
     - Label: "Reject - need different approach"
       Description: "Start over with different technology choices"

   Question 2: "Select your coding conventions" (multiSelect: true)
   Header: "Conventions"
   Options:
     - Label: "camelCase for variables/functions"
       Description: "JavaScript/TypeScript standard"
     - Label: "snake_case for variables/functions"
       Description: "Python/Ruby standard"
     - Label: "PascalCase for classes/components"
       Description: "Standard for class-based code"
     - Label: "kebab-case for files"
       Description: "URL-friendly file naming"
   ```

3. **Handle "Approve with changes" response**:

   If user selects "Approve with changes", use follow-up AskUserQuestion:

   ```
   Question: "What would you like to change?"
   Header: "Changes"
   Options:
     - Label: "Language/Version"
       Description: "Change programming language or version"
     - Label: "Framework"
       Description: "Change primary framework"
     - Label: "Database/Storage"
       Description: "Change database or storage solution"
     - Label: "Multiple items"
       Description: "I'll specify in detail"
   ```

   Then gather specifics and re-present checkpoint.

4. **Record approval** in plan.md `## Tech Stack Approval` section:
   - Mark all decisions as approved
   - Add approval timestamp
   - Record selected coding conventions
   - Note any revisions made

5. **Skip conditions** (if ALL are true AND Review Depth = "Auto-approve"):
   - Every Technical Context field was explicit in spec (Source = "Spec" for all)
   - No assumptions were made

**Output**: User-approved technical decisions and coding conventions recorded in plan.md

### Phase 0.6: Tech Stack Validation

**Per Constitution Article IX, Directive 6 - This validation is MANDATORY after HITL #1.**

After the user approves tech stack CHOICES (Phase 0.5), run compatibility validation:

1. **Run validation script**:

   Run `{VALIDATION_SCRIPT}` to check:
   - Package freshness (last publish date)
   - Deprecation notices
   - Peer dependency conflicts
   - Version compatibility
   - Known issues

2. **Parse validation results**:

   The script returns JSON with status and findings:
   ```json
   {
     "status": "PASS | PASS_WITH_WARNINGS | FAIL",
     "packages": [...],
     "warnings": [...]
   }
   ```

3. **Update plan.md** `## Tech Stack Validation` section with results.

**Output**: Validation results populated in plan.md

### Phase 0.7: Validation Review Checkpoint (HITL #2)

**Per Constitution Article IX, Directive 6 - This checkpoint is MANDATORY if warnings exist.**

If validation found warnings or issues, present them and get decisions:

⚠️ **CRITICAL EXECUTION ORDER - YOU MUST FOLLOW THESE STEPS EXACTLY:**

1. **FIRST: Output the validation summary as plain text** (DO NOT use AskUserQuestion yet!):

   ```
   ══════════════════════════════════════════════════════════════
   🔍 TECH STACK VALIDATION - Phase 0.7 Checkpoint
   ══════════════════════════════════════════════════════════════

   Validation Status: [PASS_WITH_WARNINGS]

   | Package       | Proposed | Validated | Status | Notes              |
   |---------------|----------|-----------|--------|--------------------|
   | [package]     | latest   | 5.7.1     | WARN   | [issue found]      |

   ⚠️ WARNINGS FOUND: [count] issues requiring decision
   ══════════════════════════════════════════════════════════════
   ```

   **YOU MUST OUTPUT THIS TABLE TO THE USER BEFORE PROCEEDING.**
   The user cannot make decisions about warnings they haven't seen.

2. **THEN: Use AskUserQuestion for each warning** (only AFTER showing the table above):

   ```
   Question: "[Package] has compatibility warning: [issue]. How should we proceed?"
   Header: "[Package]"
   Options:
     - Label: "Accept recommendation (Recommended)"
       Description: "[specific recommendation, e.g., 'Upgrade to v5.15+']"
     - Label: "Keep current version"
       Description: "I accept the risk - will be documented"
     - Label: "Use alternative package"
       Description: "I'll specify a different package"
     - Label: "Need more information"
       Description: "Explain the issue in more detail"
   ```

3. **Handle responses**:
   - "Accept recommendation" → Apply fix, continue
   - "Keep current version" → Use follow-up AskUserQuestion for reason:
     ```
     Question: "Please provide a reason for accepting this risk (for documentation)"
     Header: "Override reason"
     Options:
       - Label: "Deployment environment handles it"
         Description: "Our infrastructure mitigates this issue"
       - Label: "Will address post-MVP"
         Description: "Known tech debt, will fix later"
       - Label: "Not applicable to our use case"
         Description: "The warning doesn't affect our implementation"
     ```
   - "Use alternative package" → Ask for alternative, re-run validation
   - "Need more information" → Explain, then re-ask

4. **Record in plan.md** `## Tech Stack Validation` section:
   - Update Validation Status
   - Add any user overrides with their selected reasons
   - Add validation approval timestamp

5. **Loop handling**:
   - If user changes packages, re-run Phase 0.6 validation
   - Continue until all warnings are resolved (accepted, overridden, or fixed)

6. **Skip conditions** (validation review may be skipped if):
   - Validation status is PASS (no warnings)
   - Review Depth = "Auto-approve" (log decisions automatically)

**Output**: User-reviewed validation with documented decisions

### Phase 0.8: Frontend/UI Specifications Checkpoint (HITL #3)

**Per Constitution Article IX, Directive 6 - This checkpoint is MANDATORY if feature has UI.**

After tech stack validation, if the feature involves frontend/UI, gather UI framework specifications.

⚠️ **Registry writes (v0.6+)**: every "→ Store in: registry.…" line in this phase means *record the value in plan.md and queue it for the Phase 0.9 Registry Sync table*. Phase 0.8 never writes `registry.yaml` directly (Directive 7). The design brief and token files written in Step 3.5 are files, not registry values, and are written in Step 3.5.

⚠️ **CRITICAL EXECUTION ORDER - YOU MUST FOLLOW THESE STEPS EXACTLY:**

---

#### Step 1: Check if UI specifications are needed

**Platform was already detected in Phase 0.1.** This phase focuses on UI FRAMEWORK specifics.

Skip this phase ONLY if:
- Platform = "backend-only" (detected in Phase 0.1)
- User explicitly marked "No UI" in spec
- UI Feature = no per the flag below (spec `**UI Surface**: no`, or inferred from the spec) — v0.6+

**DO NOT skip this phase just because it's a backend feature.** If the backend serves a mobile app, the platform context (detected in Phase 0.1) is still valuable, but UI framework questions can be skipped.

**UI Feature flag (v0.6+)** — per feature, decided here, in this order (first match wins):
1. Platform = "backend-only", or the spec says "No UI" → `no`.
2. spec.md header `**UI Surface**: yes|no` (set by /specify step 0.e) → use it.
3. No UI Surface field (spec from before v0.6): infer it from spec.md the same way /specify step 0.e does —
   user stories / acceptance scenarios where a user sees, opens, fills in or navigates something (pages,
   screens, forms, dialogs, visual states, user-read notifications) → `yes`; only endpoints, jobs, webhooks,
   CLI, migrations, integrations, system actors → `no`. Clear → record with a one-line evidence quote, no
   question. Mixed / unclear → ONE question: "Does this feature add or change anything a user sees?"
The project's platform alone NEVER makes a feature a UI feature: a web or mobile project can have
backend-only features. When UI Feature = `no`, skip Steps 2–8 of this phase (no visual direction, no UI
framework questions), but still write the Step 8 records. Write `**UI Feature**: yes|no` + `**Flow Fidelity**`
(and the evidence as a trailing comment) to plan.md Technical Context even when this phase is skipped; it gates
Step 3.5, Step 3.6, the Phase 1 screen inventory, Design Slices in /tasks and the Visual Review in /implement.

---

#### Step 1.5: COMPOSITE PLATFORM HANDLING (Platform = "both" only)

**This block ONLY triggers when Detected Platform = "both". For single platforms, skip entirely to Step 2.**

When Platform = "both", this feature targets a mobile frontend with its own backend/API. Both stacks need specification:

1. **Read mobile framework from registry/plan config**:
   ```
   Read from plan.md: "Detected Platform: both"
   Read from registry or plan config: mobile_framework → [ios/android/react-native/flutter]
   ```

2. **Run mobile platform interview branch**:
   Based on `mobile_framework`, execute the corresponding mobile platform branch questions below (iOS, Android, React Native, or Flutter) to gather UI framework specifics for the mobile frontend.
   Record results under the appropriate `mobile_*` registry fields (`mobile_framework`, `mobile_platforms`).

3. **Present backend tech stack questions**:
   ```
   Question 1: "What backend language?"
   Header: "Backend Language"
   Options:
     - Label: "TypeScript/Node.js"
     - Label: "Python"
     - Label: "Go"
     - Label: "Rust"
     - Label: "Java/Kotlin"
     - Label: "Other"
   Store → backend.language

   Question 2: "What backend framework?"
   Header: "Backend Framework"
   (Options vary by selected language, e.g., Express/Fastify/NestJS for Node, Django/FastAPI for Python, etc.)
   Store → backend.framework

   Question 3: "What ORM/database layer?"
   Header: "ORM / Database Layer"
   (Options vary by selected language, e.g., Prisma/Drizzle/TypeORM for Node, SQLAlchemy/Django ORM for Python, etc.)
   Store → backend.orm
   ```

4. **Record both stacks in plan.md**:
   ```markdown
   ### Composite Stack (Platform = both)

   **Mobile Frontend**:
   - Framework: [mobile_framework value]
   - Platforms: [mobile_platforms value]
   - UI specifications: [from mobile branch interview above]

   **Backend/API**:
   - Language: [backend.language]
   - Framework: [backend.framework]
   - ORM: [backend.orm]
   ```

After completing this composite block, skip Step 3 and Step 4 (single-platform branches), but still run **Step 3.5 (Visual Direction)** and **Step 3.6 (Flow & Review Settings)** for the mobile frontend, then Steps 7–8 (summary + record), then proceed to Phase 0.85.

---

#### Step 2: Retrieve detected platform

The platform was detected in Phase 0.1 and stored in plan.md configuration.

```
Read from plan.md: "Detected Platform: [value]"
```

If platform is "backend-only" — or Step 1 decided UI Feature = no (v0.6+) — record `**UI Feature**: no` (Step 8) and skip to Phase 0.85.

---

#### Step 3: Present platform-specific context

```
══════════════════════════════════════════════════════════════
🎨 FRONTEND/UI SPECIFICATIONS - Phase 0.8 Checkpoint
══════════════════════════════════════════════════════════════

Your tech stack includes frontend work. Let's define UI standards
to ensure consistent implementation across all components.

Detected Platform: [Web/iOS/Android/React Native/Flutter]
Detected Framework: [React/SwiftUI/Jetpack Compose/etc.]
══════════════════════════════════════════════════════════════
```

**YOU MUST OUTPUT THIS CONTEXT TO THE USER BEFORE PROCEEDING.**

---

#### Step 3.5: Visual Direction (v0.6+ — project-level, every UI platform incl. "both")

Runs when UI Feature = yes, before the tech questions, so an imported design system can pre-answer them. It is project-level: the first UI feature writes the brief, later features reuse it.

**Depth is delegated** to the `design/visual-direction` subagent (`.specify/subagents/design/visual-direction.md`: direction proposals, competitor UI research, brief authoring, contrast check). Subagents disabled → follow that file inline. File absent → follow the steps below with general knowledge (graceful degradation).

**A. Brief exists** (`ui_specs.visual_direction.brief_path`, else `specs/_defaults/design-brief.md`) → ONE question, no interview:

```
Question: "A project design brief exists ([direction name] — [impression adjectives]). How should this feature use it?"
Header: "Visual Direction"
Options:
  - Label: "Use existing brief (Recommended)"
    Description: "No further questions — this feature follows the brief as-is"
  - Label: "Extend it for this feature"
    Description: "Add the surfaces/components this feature introduces (prompts 4–5 below, scoped to the new screens)"
  - Label: "Revise it"
    Description: "Re-run the interview; changes are appended to the brief's Change log"
```

**B. No brief** → interview, **at most 5 prompts** (batch related questions into one AskUserQuestion call; pre-fill from spec.md and the registry; never ask what can be imported):

1. **Existing source of truth?** — DESIGN.md, DTCG `tokens.json`, a repo/npm design system (shadcn/MUI theme, Tailwind config), a Figma library, or "None — start fresh". If one exists: ask its path/URL, import it, extract tokens, and ask only for gaps afterwards. It pre-answers WEB Question 2 "Design system approach" (format → `ui_specs.design_tokens`, path/URL → `ui_specs.design_token_source`) → source `design_system_import`.
2. **Product context + constraints** (one combined prompt): audience and expertise; the primary job of the main screen (one sentence); usage context (dense daily tool | occasional visit | glanceable); accessibility target (default WCAG AA); dark mode; locales / RTL; motion tolerance (full | reduced | minimal); brand assets that must be used (logo, colors, fonts). These answers pre-fill Step 5 — Step 5 asks only what remains.
3. **Impression**: 3–5 adjectives from the fixed list (calm, confident, precise, playful, warm, editorial, technical, premium, utilitarian, friendly, bold, minimal, dense, airy, trustworthy, energetic, crafted, serious) + 1–2 "must NOT feel like" statements.
4. **References route** (multiSelect: true):
   - **(a) User samples** — screenshots / URLs saved to `specs/_defaults/design-refs/`; for each ask "what do you want to take from this?" and record it as a pattern, not a look.
   - **(b) AI competitor UI research** — reuse the `## UI Patterns Summary` of `competitive-analysis/summary.md` if present; else a light web pass over 3–6 products (Mobbin / Refero MCP if available) producing a benchmark table. No web access → say so and fall back to (c).
   - **(c) Words only** — proceed from prompts 2–3.
5. **Directions** — FIRST output 2–3 distinct directions as plain text (each: name + one-line mood; palette of 4–6 **named** colors with light, and dark if in scope, values; display + body type pairing; density / radius / elevation stance; **one signature element**; an ASCII wireframe of the main screen). Directions must differ in more than hue. THEN ask: pick A / B / C, mix (user specifies), or regenerate. Record the choice and why the others were rejected. **Never auto-pick**, not even under Review Depth = "Auto-approve".

⚠️ **Legal guard**: borrow patterns and structure only — never logos, wordmarks, icon sets, illustrations, UI/marketing copy, an exact palette + type pairing from a single source, or a pixel-close layout of a specific product.

**C. Write** (new brief, Extend, or Revise; "Use existing" writes nothing):
- `specs/_defaults/design-brief.md` from `templates/design-brief-template.md` — front-matter tokens are binding; fill §1–§14 or mark a section "deferred" with a reason; chosen + rejected directions in §4; Extend/Revise append to the Change log.
- `specs/_defaults/design-tokens.json` — the same tokens in W3C DTCG 2025.10 (`$value` / `$type`).
- Run a WCAG AA contrast check on every text/background and primary-contrast/primary pair before writing; fix failures.
- Do **NOT** stamp Lifecycle Markers on the brief — it is project-level; leave its placeholder untouched.
- No import and no existing tokens → WEB Question 2 is pre-answered "Create minimal tokens" (`ui_specs.design_tokens: generated`). `ui_specs.design_tokens` stays the token FORMAT key; the generated file's path goes in `visual_direction.tokens_path`.
- Queue for Phase 0.9: `ui_specs.visual_direction.brief_path`, `.tokens_path`, `.source` (design_system_import | user_samples | competitor_research | theme_description | mixed), `.impression`, `.anti_impression` (plus `ui_specs.design_tokens` / `design_token_source` when set here). "Use existing" queues only keys that are still null.

---

#### Step 3.6: Flow & Review Settings (v0.6+, UI features only)

Ask in ONE AskUserQuestion call, and only for keys that are null in the registry:

```
Question 1: "How detailed should screen/flow design be for UI features?"   (only if ui_specs.flow_fidelity is null)
Header: "Flow Fidelity"
Options:
  - Label: "2 — Screen inventory (Recommended)"
    Description: "Phase 1 writes screens.md: every screen, its one job, route, states, API touchpoints, RBAC"
  - Label: "1 — Full flows"
    Description: "screens.md + user-flows.md + ia-map.md (Station 05 templates)"
  - Label: "3 — Spec only"
    Description: "Flows stay in spec.md; no screen inventory"
→ Store in: registry.ui_specs.flow_fidelity (1 | 2 | 3). Auto-approve / non-interactive → 2.

Question 2: "Run an automated visual review (screenshots + a11y + token lint) after implementation?"   (only if ui_specs.visual_review.enabled is null)
Header: "Visual Review"
Options:
  - Label: "Enable (Recommended when browser automation was detected)"
    Description: "implement Phase 8.2 screenshots every new route at the registry viewports/themes"
  - Label: "Manual checklist only"
    Description: "Phase 8.2 produces a checklist and a list of routes for you to open"
→ Store in: registry.ui_specs.visual_review.enabled (true | false)
```

Browser automation is "detected" when Playwright MCP tools are available, or `playwright` / `@playwright/test` is a project dependency, or `npx playwright --version` succeeds. Recommend "Enable" only then; under Auto-approve use the detection result. When enabled and `visual_review.base_url` / `start_command` are null, infer them from the manifests (e.g. the `dev` script and the framework's default port) and show them for confirmation in the same call; if unknown, leave null (implement Phase 8.2 asks). All values are queued for Phase 0.9.

---

#### Step 4: Platform-specific questions

**Branch to the appropriate platform section below based on Step 2 detection.**

---

### Platform Branch: WEB

**Registry prefix**: `frontend.*`

```
Question 1: "Which UI component library/framework?"
Header: "UI Library"
Options:
  - Label: "Tailwind CSS + Headless UI (Recommended)"
    Description: "Utility-first CSS with accessible headless components"
  - Label: "Shadcn/ui"
    Description: "Re-usable components built with Radix and Tailwind"
  - Label: "Material UI / MUI"
    Description: "Google's Material Design components for React"
  - Label: "Chakra UI"
    Description: "Simple, modular and accessible component library"
  - Label: "Ant Design"
    Description: "Enterprise-level React components"
  - Label: "Other"
    Description: "I'll specify a different library"
→ Store in: registry.frontend.ui_library

Question 2: "Design system approach?"
Header: "Design System"
Options:
  - Label: "Use existing design tokens (Recommended)"
    Description: "I have design tokens/Figma variables to import"
  - Label: "Create minimal tokens"
    Description: "Define basic colors, spacing, typography from scratch"
  - Label: "No design system"
    Description: "Use library defaults, customize as needed"
→ Store in: registry.ui_specs.design_tokens using the registry enum, NOT the label:
  - "Use existing design tokens" → resolved by the follow-up below (figma | css-variables | tokens-json | style-dictionary)
  - "Create minimal tokens"      → generated   (tokens are produced from the Visual Direction brief, Phase 0.8 Step 3.5)
  - "No design system"           → none
  Skip this question when Step 3.5 already pre-answered it (import or generated tokens) — show the value instead.

Question 3: "State management approach?"
Header: "State Mgmt"
Options:
  - Label: "React Context + hooks (Recommended for MVP)"
    Description: "Built-in React state, good for small-medium apps"
  - Label: "Zustand"
    Description: "Lightweight, minimal boilerplate state management"
  - Label: "Redux Toolkit"
    Description: "Full-featured state management with dev tools"
  - Label: "TanStack Query only"
    Description: "Server state management, minimal client state"
  - Label: "Jotai"
    Description: "Primitive and flexible state management"
  - Label: "Other"
    Description: "I'll specify a different solution"
→ Store in: registry.frontend.state_management

Question 4: "Form handling approach?"
Header: "Forms"
Options:
  - Label: "React Hook Form + Zod (Recommended)"
    Description: "Performant forms with schema validation"
  - Label: "Formik + Yup"
    Description: "Popular form library with Yup validation"
  - Label: "TanStack Form"
    Description: "Headless, type-safe form library"
  - Label: "Native form handling"
    Description: "Manual form state, custom validation"
  - Label: "Other"
    Description: "I'll specify a different library"
→ Store in: registry.frontend.form_library
```

**Follow-up for design tokens** (if "Use existing design tokens" selected):

```
Question: "Where are your design tokens located?"
Header: "Tokens"
Options:
  - Label: "Figma Variables (will export)"
    Description: "I'll export from Figma to JSON/CSS"
  - Label: "CSS custom properties file"
    Description: "Already have :root variables defined"
  - Label: "tokens.json / design-tokens.json"
    Description: "Have a JSON token file ready"
  - Label: "Style Dictionary config"
    Description: "Using Style Dictionary for token management"
→ Store the FORMAT in: registry.ui_specs.design_tokens
  (Figma Variables → figma | CSS custom properties → css-variables | tokens.json → tokens-json | Style Dictionary → style-dictionary)

Then ask for the location as free text ("Path or URL of the token file/export?")
→ Store the PATH/URL in: registry.ui_specs.design_token_source (a file path or URL — never an option label)
```

---

### Platform Branch: iOS (Native)

**Registry prefix**: `ios.*`

```
Question 1: "Which UI framework?"
Header: "UI Framework"
Options:
  - Label: "SwiftUI (Recommended)"
    Description: "Modern declarative UI framework, iOS 15+"
  - Label: "UIKit"
    Description: "Imperative UI framework, broader iOS version support"
  - Label: "SwiftUI + UIKit hybrid"
    Description: "SwiftUI for new screens, UIKit for complex components"
  - Label: "Other"
    Description: "I'll specify a different approach"
→ Store in: registry.ios.ui_framework

Question 2: "State management approach?"
Header: "State Mgmt"
Options:
  - Label: "@Observable + SwiftUI (Recommended)"
    Description: "Modern Observation framework (iOS 17+)"
  - Label: "ObservableObject + @Published"
    Description: "Combine-based state (iOS 13+)"
  - Label: "TCA (The Composable Architecture)"
    Description: "Unidirectional data flow with Point-Free library"
  - Label: "MVVM with Combine"
    Description: "Traditional MVVM pattern"
  - Label: "Redux-like (ReSwift)"
    Description: "Centralized state with ReSwift"
  - Label: "Other"
    Description: "I'll specify a different approach"
→ Store in: registry.ios.state_management

Question 3: "Navigation approach?"
Header: "Navigation"
Options:
  - Label: "NavigationStack (Recommended)"
    Description: "SwiftUI navigation, iOS 16+"
  - Label: "NavigationView (Legacy)"
    Description: "Older SwiftUI navigation, iOS 13+"
  - Label: "UINavigationController"
    Description: "UIKit navigation with coordinators"
  - Label: "Coordinator pattern"
    Description: "Decoupled navigation with coordinator objects"
  - Label: "SwiftUI Router"
    Description: "Custom enum-based routing"
  - Label: "Other"
    Description: "I'll specify a different approach"
→ Store in: registry.ios.navigation

Question 4: "Local data persistence?"
Header: "Data"
Options:
  - Label: "SwiftData (Recommended)"
    Description: "Modern persistence framework (iOS 17+)"
  - Label: "Core Data"
    Description: "Apple's ORM, broader version support"
  - Label: "Realm"
    Description: "Third-party object database"
  - Label: "UserDefaults + Codable"
    Description: "Simple key-value storage"
  - Label: "GRDB / SQLite"
    Description: "Direct SQLite access"
  - Label: "Other"
    Description: "I'll specify a different solution"
→ Store in: registry.ios.local_database

Question 5: "Networking layer?"
Header: "Networking"
Options:
  - Label: "URLSession + async/await (Recommended)"
    Description: "Native networking with Swift concurrency"
  - Label: "Alamofire"
    Description: "Popular networking library"
  - Label: "Moya"
    Description: "Network abstraction layer over Alamofire"
  - Label: "URLSession + Combine"
    Description: "Reactive networking with Combine"
  - Label: "Other"
    Description: "I'll specify a different library"
→ Store in: registry.ios.networking
```

---

### Platform Branch: Android (Native)

**Registry prefix**: `android.*`

```
Question 1: "Which UI framework?"
Header: "UI Framework"
Options:
  - Label: "Jetpack Compose (Recommended)"
    Description: "Modern declarative UI toolkit"
  - Label: "XML Views"
    Description: "Traditional View system with XML layouts"
  - Label: "Compose + Views hybrid"
    Description: "Compose for new screens, Views for complex components"
  - Label: "Other"
    Description: "I'll specify a different approach"
→ Store in: registry.android.ui_framework

Question 2: "State management approach?"
Header: "State Mgmt"
Options:
  - Label: "ViewModel + StateFlow (Recommended)"
    Description: "Android Architecture Components with Kotlin Flow"
  - Label: "ViewModel + LiveData"
    Description: "Classic Android lifecycle-aware state"
  - Label: "MVI with Orbit"
    Description: "Model-View-Intent pattern with Orbit library"
  - Label: "Redux-like (Mobius)"
    Description: "Unidirectional data flow"
  - Label: "Compose State only"
    Description: "Simple remember/mutableStateOf for small apps"
  - Label: "Other"
    Description: "I'll specify a different approach"
→ Store in: registry.android.state_management

Question 3: "Navigation approach?"
Header: "Navigation"
Options:
  - Label: "Navigation Compose (Recommended)"
    Description: "Jetpack Navigation with Compose integration"
  - Label: "Navigation Component (Fragments)"
    Description: "XML-based navigation with Fragments"
  - Label: "Voyager"
    Description: "Multiplatform navigation library"
  - Label: "Decompose"
    Description: "Lifecycle-aware components for navigation"
  - Label: "Simple Activity/Fragment stack"
    Description: "Manual navigation management"
  - Label: "Other"
    Description: "I'll specify a different approach"
→ Store in: registry.android.navigation

Question 4: "Local data persistence?"
Header: "Data"
Options:
  - Label: "Room (Recommended)"
    Description: "SQLite abstraction with compile-time verification"
  - Label: "DataStore"
    Description: "Preferences and typed data storage"
  - Label: "Realm"
    Description: "Third-party object database"
  - Label: "SQLDelight"
    Description: "Type-safe SQL with multiplatform support"
  - Label: "SharedPreferences"
    Description: "Simple key-value storage (small data only)"
  - Label: "Other"
    Description: "I'll specify a different solution"
→ Store in: registry.android.local_database

Question 5: "Dependency injection?"
Header: "DI"
Options:
  - Label: "Hilt (Recommended)"
    Description: "Android-optimized DI built on Dagger"
  - Label: "Koin"
    Description: "Lightweight Kotlin DI framework"
  - Label: "Dagger 2"
    Description: "Full Dagger without Android extensions"
  - Label: "Manual DI"
    Description: "Constructor injection without framework"
  - Label: "Other"
    Description: "I'll specify a different solution"
→ Store in: registry.android.dependency_injection
```

---

### Platform Branch: React Native

**Registry prefix**: `react_native.*`

```
Question 1: "Which component library?"
Header: "UI Library"
Options:
  - Label: "React Native Paper (Recommended)"
    Description: "Material Design components for React Native"
  - Label: "NativeBase"
    Description: "Cross-platform UI components"
  - Label: "Tamagui"
    Description: "Universal design system with performance focus"
  - Label: "React Native Elements"
    Description: "Cross-platform UI toolkit"
  - Label: "Gluestack UI"
    Description: "Universal components with NativeWind"
  - Label: "Custom with NativeWind/Tailwind"
    Description: "Tailwind-style styling for React Native"
  - Label: "Other"
    Description: "I'll specify a different library"
→ Store in: registry.react_native.ui_library

Question 2: "State management approach?"
Header: "State Mgmt"
Options:
  - Label: "Zustand (Recommended)"
    Description: "Lightweight, works great with React Native"
  - Label: "Redux Toolkit"
    Description: "Full-featured state management"
  - Label: "Jotai"
    Description: "Atomic state management"
  - Label: "TanStack Query + Context"
    Description: "Server state with minimal client state"
  - Label: "MobX"
    Description: "Observable-based state management"
  - Label: "Other"
    Description: "I'll specify a different solution"
→ Store in: registry.react_native.state_management

Question 3: "Navigation solution?"
Header: "Navigation"
Options:
  - Label: "React Navigation (Recommended)"
    Description: "Most popular RN navigation library"
  - Label: "Expo Router"
    Description: "File-based routing for Expo apps"
  - Label: "React Native Navigation (Wix)"
    Description: "Native navigation with better performance"
  - Label: "Solito"
    Description: "Cross-platform navigation (web + native)"
  - Label: "Other"
    Description: "I'll specify a different solution"
→ Store in: registry.react_native.navigation

Question 4: "Local data persistence?"
Header: "Data"
Options:
  - Label: "AsyncStorage + MMKV (Recommended)"
    Description: "Simple storage with MMKV for performance"
  - Label: "WatermelonDB"
    Description: "Reactive database for large datasets"
  - Label: "Realm"
    Description: "Object database with sync capabilities"
  - Label: "SQLite (expo-sqlite)"
    Description: "Direct SQLite access"
  - Label: "Other"
    Description: "I'll specify a different solution"
→ Store in: registry.react_native.local_database

Question 5: "Development approach?"
Header: "Dev Approach"
Options:
  - Label: "Expo (Managed) (Recommended)"
    Description: "Simplified development with Expo SDK"
  - Label: "Expo (Bare)"
    Description: "Expo tools with native code access"
  - Label: "React Native CLI"
    Description: "Full native access, no Expo"
  - Label: "Other"
    Description: "I'll specify a different approach"
→ Store in: registry.react_native.dev_approach
```

---

### Platform Branch: Flutter

**Registry prefix**: `flutter.*`

```
Question 1: "UI approach?"
Header: "UI Approach"
Options:
  - Label: "Material 3 (Recommended)"
    Description: "Google's Material Design 3 widgets"
  - Label: "Cupertino"
    Description: "iOS-style widgets for Apple platforms"
  - Label: "Adaptive (Material + Cupertino)"
    Description: "Platform-adaptive UI switching"
  - Label: "Custom design system"
    Description: "Custom widgets matching brand design"
  - Label: "Other"
    Description: "I'll specify a different approach"
→ Store in: registry.flutter.ui_approach

Question 2: "State management approach?"
Header: "State Mgmt"
Options:
  - Label: "Riverpod (Recommended)"
    Description: "Type-safe, compile-time validated state management"
  - Label: "BLoC"
    Description: "Business Logic Component pattern"
  - Label: "Provider"
    Description: "Simple dependency injection and state"
  - Label: "GetX"
    Description: "All-in-one state, navigation, and DI"
  - Label: "MobX"
    Description: "Observable-based reactive state"
  - Label: "Other"
    Description: "I'll specify a different solution"
→ Store in: registry.flutter.state_management

Question 3: "Navigation approach?"
Header: "Navigation"
Options:
  - Label: "GoRouter (Recommended)"
    Description: "Declarative routing with deep linking support"
  - Label: "Navigator 2.0"
    Description: "Flutter's declarative navigation API"
  - Label: "AutoRoute"
    Description: "Code-generated type-safe routing"
  - Label: "GetX Navigation"
    Description: "Simple navigation from GetX"
  - Label: "Navigator 1.0 (imperative)"
    Description: "Classic push/pop navigation"
  - Label: "Other"
    Description: "I'll specify a different solution"
→ Store in: registry.flutter.navigation

Question 4: "Local data persistence?"
Header: "Data"
Options:
  - Label: "Drift (moor) (Recommended)"
    Description: "Type-safe SQLite wrapper with reactive queries"
  - Label: "Hive"
    Description: "Fast key-value database"
  - Label: "Isar"
    Description: "High-performance NoSQL database"
  - Label: "sqflite"
    Description: "Direct SQLite access"
  - Label: "SharedPreferences"
    Description: "Simple key-value storage"
  - Label: "Other"
    Description: "I'll specify a different solution"
→ Store in: registry.flutter.local_database

Question 5: "Networking approach?"
Header: "Networking"
Options:
  - Label: "Dio (Recommended)"
    Description: "Powerful HTTP client with interceptors"
  - Label: "http package"
    Description: "Dart's standard HTTP package"
  - Label: "Retrofit"
    Description: "Type-safe HTTP client generator"
  - Label: "Chopper"
    Description: "HTTP client with built-in converter"
  - Label: "Other"
    Description: "I'll specify a different library"
→ Store in: registry.flutter.networking
```

---

#### Step 5: Cross-platform UI specifications (ALL platforms)

After platform-specific questions, ask these for ALL platforms (v0.6+: dark mode, accessibility and motion already answered in Step 3.5 prompt 2 are pre-selected — ask only the rest):

```
Question: "Select additional UI requirements" (multiSelect: true)
Header: "UI Features"
Options:
  - Label: "Dark mode support"
    Description: "Theme switching between light and dark"
  - Label: "Accessibility support"
    Description: "VoiceOver/TalkBack, dynamic type, high contrast"
  - Label: "Animation/transitions"
    Description: "Smooth animations and micro-interactions"
  - Label: "Tablet/iPad support"
    Description: "Optimized layouts for larger screens"
  - Label: "Landscape orientation"
    Description: "Support for landscape mode"
→ Store in registry.ui_specs.* using the registry enums, NOT Yes/No labels:
  - Dark mode            → dark_mode: true | false
  - Tablet/iPad support  → tablet_support: true | false
  - Landscape            → landscape_support: true | false   (key is `landscape_support`, not `landscape`)
  - Accessibility        → accessibility: wcag-aa if selected (ask "WCAG AA or AAA?" when the spec mentions
                           compliance/public sector), basic if not selected
  - Animation            → if selected, follow up: "Which animation library?" with the options listed for this
                           platform in registry-template.yaml `ui_specs.animations`; if not selected → none
```

---

#### Step 6: Custom UI specifications prompt

After structured questions, always ask:

```
Question: "Do you have additional UI specifications to add?"
Header: "Custom UI"
Options:
  - Label: "Yes, I have more requirements"
    Description: "I'll describe additional UI rules/constraints"
  - Label: "No, these choices are complete"
    Description: "Proceed with the selections above"
```

If "Yes", use follow-up AskUserQuestion:

```
Question: "What additional UI specifications should we follow?"
Header: "Extra specs"
Options:
  - Label: "Specific design guidelines"
    Description: "Brand guidelines, spacing rules, typography"
  - Label: "Icon library preference"
    Description: "SF Symbols, Material Icons, custom icons"
  - Label: "Animation guidelines"
    Description: "Specific timing, easing, or motion rules"
  - Label: "Multiple specifications"
    Description: "I'll describe all additional requirements"
```

---

#### Step 7: Final UI confirmation

Present summary and confirm:

```
══════════════════════════════════════════════════════════════
📋 UI SPECIFICATIONS SUMMARY
══════════════════════════════════════════════════════════════

Platform: [Web/iOS/Android/React Native/Flutter]

| Setting          | Value                    | Registry Key                |
|------------------|--------------------------|------------------------------|
| UI Framework     | [selected]               | [platform].ui_framework      |
| State Management | [selected]               | [platform].state_management  |
| Navigation       | [selected]               | [platform].navigation        |
| Data Persistence | [selected]               | [platform].local_database    |
| [Platform-specific] | [selected]            | [platform].[key]             |

Cross-Platform Settings:
| Setting          | Value    | Registry Key                |
|------------------|----------|------------------------------|
| Dark Mode        | [true/false] | ui_specs.dark_mode           |
| Accessibility    | [wcag-aa/wcag-aaa/basic] | ui_specs.accessibility |
| Animations       | [library/none] | ui_specs.animations        |
| Tablet Support   | [true/false] | ui_specs.tablet_support      |
| Landscape        | [true/false] | ui_specs.landscape_support   |

Visual Direction (v0.6+):
| Setting          | Value    | Registry Key                |
|------------------|----------|------------------------------|
| Brief            | [used / extended / revised / new] specs/_defaults/design-brief.md | ui_specs.visual_direction.brief_path |
| Tokens           | specs/_defaults/design-tokens.json | ui_specs.visual_direction.tokens_path |
| Direction        | [chosen direction name — signature element] | (brief §4) |
| Source           | [design_system_import/user_samples/competitor_research/theme_description/mixed] | ui_specs.visual_direction.source |
| Impression       | [adjectives] / not: [anti-impression] | ui_specs.visual_direction.impression / anti_impression |
| Flow Fidelity    | [1/2/3]  | ui_specs.flow_fidelity       |
| Visual Review    | [enabled/manual] — [base_url or "ask at 8.2"] | ui_specs.visual_review.* |

Additional specifications:
[any custom specs provided]
══════════════════════════════════════════════════════════════
```

```
Question: "Confirm these UI specifications?"
Header: "Confirm UI"
Options:
  - Label: "Approve all (Recommended)"
    Description: "These specifications are correct"
  - Label: "Make changes"
    Description: "I need to modify some choices"
  - Label: "Add more specifications"
    Description: "I have additional requirements to add"
```

---

#### Step 8: Record in plan.md

Record in `## Frontend/UI Specifications` section:
- Platform detected
- All selected options with registry keys
- Design token source (if applicable)
- Additional requirements
- Approval timestamp

Record in `## Visual Direction` section (v0.6+, UI features): brief path, chosen direction summary (name, palette names, type pairing, signature element), source, impression / anti-impression, brief action (used / extended / revised / new), approval timestamp.

Record in `## Technical Context` (v0.6+, ALL features — `check-prerequisites` reads these):
- `**UI Feature**: yes|no`
- `**Flow Fidelity**: 1|2|3` — the registry/Step 3.6 value for UI features (default 2); `3` when UI Feature = no

---

#### Step 9: Skip conditions

Skip UI framework questions (Steps 3-8) if:
- Platform = "backend-only" (detected in Phase 0.1)
- User explicitly marked "No UI" in spec
- UI Feature = no (Step 1 — e.g. spec `**UI Surface**: no`, a backend-only feature inside a web/mobile project)
- Review Depth = "Auto-approve" AND all UI choices are in registry AND the design brief exists AND `ui_specs.flow_fidelity` / `ui_specs.visual_review.enabled` are set (v0.6+) — Step 3.5 is then recorded as "Use existing brief" and the Step 8 records are still written

Without a brief, Step 3.5 never skips for a UI feature (the direction choice is HITL). If the user declines the interview, write a minimal brief from prompts 2–3 with `source: theme_description` and mark §3/§4 "deferred".

**Note**: Platform detection itself is NEVER skipped - it happens in Phase 0.1 for ALL features. This phase (0.8) only handles UI framework specifics and (v0.6+) visual direction.

**Output**: User-approved UI specifications recorded in plan.md with platform-specific registry keys

### Phase 0.85: Test Strategy Derivation (HITL #3.5, v0.5+)

**Per Constitution Article IX, Directive 6 (Extended Scope v0.5+) — this checkpoint inherits the D6 HITL contract; it does not replace or expand the 4-checkpoint floor.**

Runs AFTER Phase 0.8 (Frontend/UI Specifications) and BEFORE Phase 0.9 (Registry Sync). By this point, `frontend.framework`, `backend.framework`, `backend.language`, `target_platform.mobile_framework`, `target_platform.mobile_platforms`, `target_platform.desktop_framework`, and `database.type` are pinned in `plan.md` (they get synced to `registry.yaml` at Phase 0.9).

**Purpose**: derive per-layer Test Strategy from the tech stack — test types, tool choices, coverage targets, task-range assignments — and get user approval row-by-row. Test tasks then get scheduled alongside feature work in `/atomicspec.tasks` (see Directive 8 Test Strategy Slice embedding).

#### 1. Consent gate (hard rule — blocks all token spend)

Read `testing.enabled` from the loaded registry. Six branches:

1. **`testing.enabled == true`, `_provenance ∈ {human, accepted_recommendation}`** → proceed to derivation (step 2).
2. **`testing.enabled == true`, `_provenance == migrated_v0.5`** → inline `AskUserQuestion` ("Confirm migrated testing preference? [Recommended: Yes]"). On Yes: upgrade provenance to `human` and proceed to derivation. On No: write `testing.enabled: false` and skip.
3. **`testing.enabled == true`, `_provenance` key absent entirely** (hand-edited v0.4 registry) → treat identically to branch #2 (fire inline confirm before deriving).
4. **`testing.enabled == null` in interactive session** → this should have been handled by Phase 0's migration hook. If reached here, fire an inline `AskUserQuestion` with Recommended: Yes; write result with `_provenance: human`; then continue.
5. **`testing.enabled == null` in non-interactive/auto-approve session** → skip Phase 0.85 with logged reason `phase_0_85_skipped_null_non_interactive`. Never silent, never infinite loop.
6. **`testing.enabled == false | "later"`** → skip silent. Log skip reason `phase_0_85_skipped_user_opted_out`.

**Value coercion rule** at gate entry: `testing.enabled` MUST be boolean `true`/`false`, `null`, or the literal string `"later"`. Any other value (string `"yes"`/`"true"`/`"1"`) triggers a hard warning + logged coercion attempt + fallback to branch #5. The registry-template comment `# true | false | later | null` is documentation; this gate is enforcement.

#### 1.5. Test ordering (v0.6+)

Only when the gate proceeds to derivation (`testing.enabled: true`). If `testing.approach` is null, ask once:

```
Question: "Write each feature's tests before or after its code?"
Header: "Test Order"
Options:
  - Label: "Test after (Recommended for prototypes)"
    Description: "Tests are written alongside/after the code (pre-v0.6 behavior)"
  - Label: "Test first"
    Description: "/tasks pairs a failing-test task before each feature task; /implement proves the test FAILS (tdd-red-check) before writing code. About the same token cost, more task files."
→ Store in: registry.testing.approach (test_first | test_after) — queued for Phase 0.9
```

Non-interactive / `--no-review` → `test_after`, logged. A non-null value is respected without asking. Record the value in the `## Test Strategy` header (`**Test Approach**:`).

#### 2. Derivation

Inputs:
- Registry tech-stack fields (as pinned in plan.md through Phase 0.8): `frontend.framework`, `backend.framework`, `backend.language`, `target_platform.mobile_framework`, `target_platform.mobile_platforms`, `target_platform.desktop_framework`, `database.type`.
- Testing subagents at `.specify/subagents/testing/` (matched by semantic keyword against tech-stack fields per `templates/commands/_subagent-discovery.md` protocol).
- Knowledge stations: Station 12 (`12-cicd-release.md`) test pyramid guidance.
- Platform registry: `.specify/knowledge/_platform-registry.yaml`.

Emit a **Test Strategy table** into `plan.md`'s `## Test Strategy` section (7 columns):

```markdown
| Layer | Test Type | Tool (default) | Coverage | Task-Range Slot | Subagent / Source | Rationale |
```

Rows correspond to the layers detected in the tech stack — typical set: `Frontend Unit`, `Backend Unit`, `Backend Integration`, `E2E`, `Cross-Cutting (a11y/perf/security)`. Rows collapse when no matching subagent exists — emit `tool: MANUAL-CONFIGURE — no subagent matched <keyword>` and `Subagent: (none — configure manually)`. This matches `_platform-registry.yaml` graceful-degradation at lines 159–183. Never silent.

Task-range slot values reference the existing reservations in the `/atomicspec.tasks` command template:
- Unit + integration tests: interleaved per feature (T-020+ per US, respecting P1/P2/P3 slice boundaries)
- Wiring tests: T-037 / T-057 / T-077 (Wire USn slots)
- Cross-cutting (a11y / perf / security): T-080–089
- E2E: T-090–099

If a feature already occupies T-080-089 or T-090-099 for non-test work, `/atomicspec.tasks` probes for collision and falls back to append-at-tail.

#### 3. HITL variant — per-row edits (NOT approve/reject)

**Copy Phase 0.7's per-warning pattern (see this file above, at the "Use AskUserQuestion for each warning" block)**. Do NOT copy Phase 0.5's coarse approve/change/reject pattern; row granularity matters for test-strategy adjustments.

For each row in the emitted Test Strategy table, fire one `AskUserQuestion`:

```
Question: "Test Strategy row: [Layer] — [Test Type] — [Tool] @ [Coverage]. Accept?"
Header: "[Layer]"
Options:
  - Label: "Accept (Recommended)"
    Description: "Row applied as-shown"
  - Label: "Change tool"
    Description: "Pick a different testing framework/tool for this layer"
  - Label: "Change coverage target"
    Description: "Raise or lower the coverage percentage"
  - Label: "Drop this layer"
    Description: "Skip test scheduling for this layer entirely"
```

Handle responses:
- "Accept" → row committed, continue to next row
- "Change tool" → follow-up `AskUserQuestion` listing subagent alternatives that match the layer (or `MANUAL-CONFIGURE` write-in)
- "Change coverage" → follow-up prompt for percentage (0-100)
- "Drop this layer" → mark row as `dropped` in plan.md with reason; no test tasks generated for this layer

Record all decisions in the `plan.md ## Test Strategy` section with `Approval:` / `Approved By:` / `Approved At:` fields (same shape as Tech Stack Approval).

**Skip conditions** (checkpoint may be abbreviated, per D6 skip clause):
- `testing.enabled == false | "later" | null` (handled by branches #5, #6 above)
- User passes `--no-review` flag: apply all-Accept and log the auto-approval

**Output**: `plan.md` `## Test Strategy` section populated + approval recorded + Phase 0.85 marker in Lifecycle Markers.

### Phase 0.9: Registry Sync Checkpoint (HITL #4)

**Per Constitution Article IX, Directive 7 - This checkpoint is MANDATORY.**

After all tech decisions are approved, sync new decisions to the project registry:

1. **Collect all new decisions** that are NOT already in registry:
   - From Phase 0.5: Language, framework, ORM, database, etc.
   - From Phase 0.8: UI library, state management, form handling, etc.; v0.6+: `ui_specs.design_tokens` / `design_token_source`, `ui_specs.visual_direction.*`, `ui_specs.flow_fidelity`, `ui_specs.visual_review.*` (Steps 3.5–3.6)
   - From Phase 0.85 (v0.6+): `testing.approach`
   - Any conventions selected

   **1a. Pre-resolve Phase 1 data-contract keys (v0.6+, Directive 7)**: if the feature has entities or API/UI data flows (Phase 1 will write `data-model.md` / `contracts/`) and any of `code_patterns.dto_strategy`, `code_patterns.mapping_approach`, `code_patterns.shared_types_location`, `code_patterns.validation_boundary`, `frontend.state_architecture` (frontend features only) is null, ask them now in ONE AskUserQuestion call (options = the enums in `registry-template.yaml`; `shared_types_location` as a path) and add the answers to this sync table. Usually /atomicspec.clarify already pinned them.

   Scope note: Accept-deviation / Update-registry outcomes from the conformance review are NOT handled here — they are queued into `/atomicspec.implement` Phase 9.

2. **Present registry sync summary**:

   ```
   ══════════════════════════════════════════════════════════════
   📋 REGISTRY SYNC - Phase 0.9 Checkpoint
   ══════════════════════════════════════════════════════════════

   The following decisions were made in this planning session
   and are NOT yet in the project defaults registry:

   | Key                      | Value           | Add to Registry? |
   |--------------------------|-----------------|------------------|
   | backend.language         | typescript      | Candidate        |
   | backend.framework        | express         | Candidate        |
   | frontend.ui_library      | shadcn          | Candidate        |
   | frontend.state_management| zustand         | Candidate        |
   | api.versioning           | url             | Candidate        |
   | ui_specs.visual_direction.brief_path | specs/_defaults/design-brief.md | Candidate |
   | ui_specs.flow_fidelity   | 2               | Candidate        |
   | code_patterns.dto_strategy | separate_dtos | Candidate        |
   | testing.approach         | test_after      | Candidate        |

   Adding these to the registry means ALL future features
   will use these as defaults (with HITL override option).
   ══════════════════════════════════════════════════════════════
   ```

3. **Use AskUserQuestion for each candidate** (batch if many):

   ```
   Question: "Add these decisions to project defaults registry?"
   Header: "Registry Sync"
   Options:
     - Label: "Add all to registry (Recommended)"
       Description: "All decisions become project defaults for future features"
     - Label: "Select which to add"
       Description: "I'll choose which decisions to add individually"
     - Label: "Skip - keep feature-specific"
       Description: "Don't add any to registry, only apply to this feature"
   ```

4. **If "Select which to add"**, present each decision:

   ```
   Question: "Add [key] = [value] to project defaults?"
   Header: "[category]"
   Options:
     - Label: "Yes, add to registry"
       Description: "Future features will use this by default"
     - Label: "No, feature-specific only"
       Description: "Only this feature uses this setting"
   ```

5. **Update registry files** for approved additions:

   a. **Update `specs/_defaults/registry.yaml`**:
      - Set each approved key to its value
      - Update `last_updated` to current timestamp
      - Update `last_updated_by: human`
      - Add feature to `applied_to` list

   b. **Append to `specs/_defaults/changelog.md`**:
      ```markdown
      ### [DATE] | [key.path]
      - **Changed**: `null` → `[value]`
      - **Why**: Decided during [feature-name] planning
      - **Source**: specs/[feature-name]/plan.md
      - **Approved by**: Human (accept)
      ```

6. **Report sync results**:

   ```
   ══════════════════════════════════════════════════════════════
   ✅ REGISTRY SYNC COMPLETE
   ══════════════════════════════════════════════════════════════

   Added to registry: [count] decisions
   Kept feature-specific: [count] decisions

   Updated files:
   - specs/_defaults/registry.yaml
   - specs/_defaults/changelog.md

   Future features will inherit these project defaults.
   ══════════════════════════════════════════════════════════════
   ```

7. **Skip conditions**:
   - No new decisions were made (all came from registry)
   - Review Depth = "Auto-approve" (add all automatically, log in changelog)

**Output**: Registry updated with user-approved defaults, changelog appended

### Phase 1: Design & Contracts

**Prerequisites:** `research.md` complete, Tech Stack Validation complete

0. **Reuse Decisions (v0.6+, BEFORE generating any design artifact)**:

   a. **Read what exists**: `specs/_inventory/inventory.yaml` and every `specs/_inventory/features/*.yaml` fragment, plus spec.md `## Reuse & Overlap` if /specify recorded one. If there is no inventory, or its header says `coverage: partial`, ALSO grep the codebase (route definitions, page/screen files, controllers/handlers, components, services, DTO/schema types) — "no entry" ≠ "no code".

   b. **List every artifact the design will introduce** — each page/screen, route, endpoint, component, service, store and DTO implied by the spec's FRs and user stories — and write one row per artifact in plan.md `## Reuse Decisions`:

      | Artifact | Kind | Decision | Existing id / path | Justification |
      |----------|------|----------|--------------------|---------------|
      | `<name>` | page \| route \| endpoint \| component \| service \| store \| dto | Reuse \| Extend \| New | `<inventory id or path>` / — | `<why>` |

      A spec.md `## Reuse & Overlap` decision of `Replace` becomes a `New` row whose justification reads `replaces <existing id>`; implement later marks the old inventory entry `status: deprecated` + `replaced_by` through the feature's inventory fragment.

   c. **Gate**: no `New` row without a justification. When a `New` artifact overlaps the purpose of an existing one, ask:
      ```
      Question: "[artifact] overlaps [existing id/path] ('[existing purpose]'). How should we proceed?"
      Header: "Reuse"
      Options:
        - Label: "Extend the existing one (Recommended)"
          Description: "Add the new behavior to [existing path]"
        - Label: "Reuse as-is"
          Description: "The existing artifact already does the job"
        - Label: "Build new (I'll justify)"
          Description: "Record why the existing one cannot serve"
      ```
      Batch several overlaps into one AskUserQuestion call. Record the answer in the row.

   d. Steps 1–3 below MUST follow these decisions (Reuse/Extend rows point at the existing path, never a parallel copy). After generating them, reconcile: every page/route/endpoint/component/DTO they contain has a row. `/atomicspec.tasks` embeds the matching rows as each task's Reuse Context.

1. **Extract entities from feature spec** → `data-model.md`:
   - Entity name, fields, relationships
   - Validation rules from requirements
   - State transitions if applicable
   - **Data contracts (v0.6+)**: follow `code_patterns.dto_strategy` (separate request/response DTOs vs shared contract types vs schema-generated vs entities exposed), `code_patterns.mapping_approach`, `code_patterns.shared_types_location` (where contract types live) and `code_patterns.validation_boundary` (which validation rules sit at the edge vs inside domain objects). For UI features, `frontend.state_architecture` decides where each piece of data lives (server cache vs local UI state vs global store) — note it per entity/view.
   - **Null key needed** → Directive 7 AskUserQuestion (options = the registry-template enums), record the answer in plan.md, and queue it: since Phase 0.9 already ran, present the same Phase 0.9 sync table as a **Registry Sync addendum** at the end of Phase 1 (one HITL for all late keys). Never assume silently.

2. **Generate API contracts** from functional requirements:
   - For each user action → endpoint
   - Use standard REST/GraphQL patterns
   - Output OpenAPI/GraphQL schema to `/contracts/`
   - Request/response shapes follow the same data-contract keys (e.g. `separate_dtos` → no ORM/entity types in contracts; `generated_from_schema` → the contract is the source and types are generated from it)

2.5. **Screen inventory (v0.6+, UI Feature = yes only)** — by the `**Flow Fidelity**` recorded in Technical Context:
   - **≤ 2** → `specs/<feature>/screens.md`, the Screen/State Inventory (Station 05 §5.11.3 template), one row per screen:

     | Screen | Purpose (the one job it does) | Route | States (default / empty / loading / error) | API touchpoints | RBAC |
     |--------|-------------------------------|-------|--------------------------------------------|-----------------|------|

     Every screen appears in `## Reuse Decisions`; routes here are what implement Phase 8.2 Visual Review screenshots.
   - **= 1** → additionally `user-flows.md` (§5.11.2 User Flow Spec, with edge states) and `ia-map.md` (§5.11.1 IA Navigation Map) from `.specify/knowledge/stations/05-user-flows.md`. Station file absent → use the column set above and a plain flow list.
   - **= 3** → none; flows stay in spec.md.

   `check-prerequisites` (tasks phase) blocks `/atomicspec.tasks` when a file required here is missing.

3. **Agent context update**:
   - Run `{AGENT_SCRIPT}`
   - These scripts detect which AI agent is in use
   - Update the appropriate agent-specific context file
   - Add only new technology from current plan
   - Preserve manual additions between markers

**Output**: data-model.md, /contracts/*, quickstart.md, agent-specific file; v0.6+: plan.md `## Reuse Decisions`, screens.md (+ user-flows.md, ia-map.md at fidelity 1) for UI features, Registry Sync addendum if late keys were decided

## Key rules

- Use absolute paths
- ERROR on gate failures or unresolved clarifications

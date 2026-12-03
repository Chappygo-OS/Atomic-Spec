---
description: Create or update the feature specification from a natural language feature description.
handoffs: 
  - label: Build Technical Plan
    agent: atomicspec.plan
    prompt: Create a plan for the spec. I am building with...
  - label: Clarify Spec Requirements
    agent: atomicspec.clarify
    prompt: Clarify specification requirements
    send: true
scripts:
  sh: scripts/bash/create-new-feature.sh --json "{ARGS}"
  ps: scripts/powershell/create-new-feature.ps1 -Json "{ARGS}"
---

## User Input

```text
$ARGUMENTS
```

You **MUST** consider the user input before proceeding (if not empty).

## Outline

The text the user typed after `/atomicspec.specify` in the triggering message **is** the feature description. Assume you always have it available in this conversation even if `{ARGS}` appears literally below. Do not ask the user to repeat it unless they provided an empty command.

Given that feature description, do this:

0. **Platform Detection** (CRITICAL - runs BEFORE all other steps):

   Platform context is essential for mobile apps and must be established first.

   a. **Check registry for existing platform**:
      Read `specs/_defaults/registry.yaml` and check for `target_platform.primary`

   b. **If platform is found in registry**:
      - Use that value as the Platform for this spec
      - Inform user: "Using platform from project defaults: [platform]"

   c. **If platform is NOT found in registry**:
      - Ask user with AskUserQuestion:
        ```
        What platform are you building for?
        - Web (browser-based application)
        - iOS (native iPhone/iPad app)
        - Android (native Android app)
        - React Native (cross-platform mobile)
        - Flutter (cross-platform mobile)
        - Mobile + Backend (mobile app with dedicated backend/API)
        - Backend-only (API / service with no user-facing frontend)
        ```
      - **If user selects "Mobile + Backend"**:
        - Ask a follow-up AskUserQuestion:
          ```
          Which mobile framework will you use?
          - React Native
          - Flutter
          - iOS (native Swift/SwiftUI)
          - Android (native Kotlin/Compose)
          ```
        - Store the mobile framework choice in `specs/_defaults/registry.yaml` under `mobile_framework`
        - Set the Platform value to `both` (the registry's `mobile_framework` and `backend.*` fields provide the specifics)
      - **If user selects "Backend-only"**:
        - Set the Platform value to `Backend-only`
      - Store the user's response for use in step 5

   d. **Platform value**: The selected platform will be stored in the spec.md output as a header field: `Platform: [value]`

   **NOTE**: Downstream commands (`/atomicspec.plan`, `/atomicspec.build`, etc.) will inherit this platform setting from the spec. This ensures consistent platform context throughout the entire feature lifecycle.

   e. **UI Surface (v0.6+ — per feature, inferred, NOT taken from the project platform)**:
      Platform is project-level; whether *this feature* has a user-facing UI is not. A web project still has
      features that are pure API, jobs, webhooks, migrations or integrations. Decide it from the feature
      description / attached PRD / brief:
      - **UI signals**: a user (not "the system") sees, opens, clicks, fills in or navigates something; named
        pages, screens, views, forms, dialogs, dashboards, emails/notifications the user reads; visual states
        (empty / loading / error); mockups, screenshots or design links attached; "add a button / tab / filter".
      - **No-UI signals**: only endpoints, CLI commands, background jobs, queues, webhooks, imports/exports,
        data migrations, SDK/library APIs, infra, performance or security hardening with no visible change;
        actors are only services or other systems; Platform = Backend-only.
      - A backend change consumed by an *existing* screen with no change to what the user sees → `no`.
        If the user-visible behaviour of a screen changes (new field, new state, new message) → `yes`.
      - **Decide**: clear signals one way → record it without asking, with a one-line evidence quote.
        Mixed or no signals → ask ONE AskUserQuestion: "Does this feature add or change anything a user
        sees? (Yes — UI work / No — backend, API, job or tooling only)". Never default to `yes` just
        because the project platform is Web/mobile, and never default to `no` just because the text is short.
      - Write `**UI Surface**: yes|no — <evidence>` in the spec header right after Platform.
      `/atomicspec.plan` derives `**UI Feature**` from it; only `yes` triggers Visual Direction, screens.md,
      Design Slices and the Visual Review.

0.5. **Phase 1 Prelude — Efficiency Hint (v0.4+)** _(advisory)_

   Run: `atomicspec select-model --phase coordinator`

   If a non-empty model name is printed (e.g., `claude-haiku-4-5`), the project has configured an advisory tier for coordinator-role turns like this one; agents that support per-turn model selection (Claude Code subagent `Task` tool) MAY honor it. If the command prints nothing, `registry.efficiency.advisor_enabled` is `false` (v0.4 default) or the efficiency block is absent — proceed with default behavior. Byte-for-byte v0.3 compatibility is preserved in the empty case.

   Advisory only: does not affect Directive 3 pinning, gate criteria, or any downstream step. Per-feature measurement lands in a later release.

1. **Check Project Defaults Registry** (per Constitution Directive 7):

   Read `specs/_defaults/registry.yaml` to check for existing project defaults.

   If registry exists with values set, inform user:
   ```
   ══════════════════════════════════════════════════════════════
   PROJECT DEFAULTS DETECTED
   ══════════════════════════════════════════════════════════════

   This project has established defaults that will be applied
   during the planning phase:

   | Category | Key Settings |
   |----------|--------------|
   | Architecture | [pattern], [layers], [api_style] |
   | Code Patterns | [data_access], [error_handling], [validation] |
   | Backend  | [language], [framework], [orm] |
   | Frontend | [framework], [ui_library], [state_management] |
   | API      | [versioning], [pagination], [error_format] |
   | Database | [type], [tenancy_model], [query_style] |

   These can be overridden per-feature during /atomicspec.plan
   with explicit justification.
   ══════════════════════════════════════════════════════════════
   ```

   If registry is empty or doesn't exist, this step is silent (no warning needed here - plan.md handles it).

1.5. **Reuse & Overlap scan — purpose level (v0.6+)**:

   Runs once the feature description is understood and BEFORE the branch is created, so a
   "this already exists" answer costs nothing. This is the **purpose-level** check only; per-artifact
   decisions happen later in `/atomicspec.plan` (`## Reuse Decisions`), and code-level duplicates are
   caught by `/atomicspec.review` and `/atomicspec.cleanup`.

   a. **Extract the jobs**: from the description, list the 1–5 user/system jobs the feature must do
      (e.g. "let an admin invite a teammate by email", "show pending invites"). Also note candidate
      screens, endpoints, and nouns (entity names, route-like words).

   b. **Read the inventory** (both, when present):
      - `specs/_inventory/inventory.yaml` (compiled; note its `coverage`)
      - every `specs/_inventory/features/*.yaml` fragment (work not yet compiled)

      Ignore `status: deprecated` entries unless their `replaced_by` is empty.

   c. **Grep fallback** — ALSO grep the codebase when there is no inventory OR `coverage: partial`
      ("no entry" ≠ "no code"): route paths / page names / component names / endpoint paths
      matching the nouns from (a) (e.g. `invite`, `/team`, `InviteModal`). Exclude `node_modules`,
      build output, `specs/`, `.specify/`. Cap at ~20 hits; read only the matched file names and a
      few surrounding lines — enough to state the job in one sentence.

   d. **Match by purpose, not name**: an entry overlaps when it already does (all or part of) one of
      the jobs from (a), even under a different name. Keep at most 8 candidates, strongest first.

   e. **If no inventory exists** and the repo already contains application source code
      (brownfield), print once and continue — do NOT block:
      ```
      No project inventory found. Overlap was checked by grep only.
      For reliable reuse checks run /atomicspec.inventory (one-time, ~10 min).
      ```
      Greenfield repo (no source yet): skip silently with one line "Reuse scan: greenfield — nothing to reuse."

   f. **If overlaps are found**, ask with AskUserQuestion — one question per overlapping entry
      (batch up to 4 per call):
      ```
      Question: "'<id>' (<path>) already does: <purpose>. How should this feature relate to it?"
      Header: "Reuse"
      Options:
        - Label: "Extend existing"
          Description: "Add the new behavior to <id>; no parallel implementation"
        - Label: "Reuse as-is"
          Description: "Use <id> unchanged; the feature builds only what's missing"
        - Label: "Build new (justify)"
          Description: "Build a separate one — you'll give the reason, recorded in the spec"
        - Label: "Replace"
          Description: "Build a successor; <id> is marked deprecated once the replacement ships"
      ```
      "Build new" REQUIRES a one-line justification from the user (ask a follow-up if not given).
      If every job is fully covered by "Reuse as-is", tell the user the feature may not need a spec
      and ask whether to continue (they may prefer `/atomicspec.change` or no work at all).

   g. **Hold the result** for step 6, which writes it into spec.md as `## Reuse & Overlap`.
      `/atomicspec.specify` never edits the inventory — a "Replace" decision is applied when the
      replacing task is DONE (implement writes the old id with `status: deprecated` +
      `replaced_by` into the feature's fragment, compiled by `/atomicspec.inventory --refresh`).

2. **Generate a concise short name** (2-4 words) for the branch:
   - Analyze the feature description and extract the most meaningful keywords
   - Create a 2-4 word short name that captures the essence of the feature
   - Use action-noun format when possible (e.g., "add-user-auth", "fix-payment-bug")
   - Preserve technical terms and acronyms (OAuth2, API, JWT, etc.)
   - Keep it concise but descriptive enough to understand the feature at a glance
   - Examples:
     - "I want to add user authentication" → "user-auth"
     - "Implement OAuth2 integration for the API" → "oauth2-api-integration"
     - "Create a dashboard for analytics" → "analytics-dashboard"
     - "Fix payment processing timeout bug" → "fix-payment-timeout"

3. **Check for existing branches before creating new one**:

   a. First, fetch all remote branches to ensure we have the latest information:

      ```bash
      git fetch --all --prune
      ```

   b. Find the highest feature number across all sources for the short-name:
      - Remote branches: `git ls-remote --heads origin | grep -E 'refs/heads/[0-9]+-<short-name>$'`
      - Local branches: `git branch | grep -E '^[* ]*[0-9]+-<short-name>$'`
      - Specs directories: Check for directories matching `specs/[0-9]+-<short-name>`

   c. Determine the next available number:
      - Extract all numbers from all three sources
      - Find the highest number N
      - Use N+1 for the new branch number

   d. Run the script `{SCRIPT}` with the calculated number and short-name:
      - Pass `--number N+1` and `--short-name "your-short-name"` along with the feature description
      - Bash example: `{SCRIPT} --json --number 5 --short-name "user-auth" "Add user authentication"`
      - PowerShell example: `{SCRIPT} -Json -Number 5 -ShortName "user-auth" "Add user authentication"`

   **IMPORTANT**:
   - Check all three sources (remote branches, local branches, specs directories) to find the highest number
   - Only match branches/directories with the exact short-name pattern
   - If no existing branches/directories found with this short-name, start with number 1
   - You must only ever run this script once per feature
   - The JSON is provided in the terminal as output - always refer to it to get the actual content you're looking for
   - The JSON output will contain BRANCH_NAME and SPEC_FILE paths
   - For single quotes in args like "I'm Groot", use escape syntax: e.g 'I'\''m Groot' (or double-quote if possible: "I'm Groot")

4. Load `templates/spec-template.md` to understand required sections.

4.5. **Stamp Lifecycle Markers — open authoring (v0.3+, per Constitution Directive 9)**:

   Immediately after `create-new-feature.sh` has bootstrapped SPEC_FILE (the file now exists with the template's `## Lifecycle Markers` heading), and BEFORE you start filling in the spec content, run from repo root:

   ```bash
   # Bash:
   scripts/bash/stamp-lifecycle.sh init  "$SPEC_FILE" --lifecycle authoring
   scripts/bash/stamp-lifecycle.sh start "$SPEC_FILE" --lifecycle authoring --provider {{AGENT_NAME}}
   ```

   ```powershell
   # PowerShell:
   scripts\powershell\stamp-lifecycle.ps1 -Command init  -Artifact "$SPEC_FILE" -Lifecycle authoring
   scripts\powershell\stamp-lifecycle.ps1 -Command start -Artifact "$SPEC_FILE" -Lifecycle authoring -Provider {{AGENT_NAME}}
   ```

   `{{AGENT_NAME}}` is resolved at template copy time by `init-project.{sh,ps1}` to your actual provider (e.g. `claude`, `codex`, `gemini`). Do NOT hand-write the stamp lines — the script enforces the canonical format. If the start stamp already exists (rerun), the script will exit 6; that is expected and means a prior session began authoring.

5. Follow this execution flow:

    1. Parse user description from Input
       If empty: ERROR "No feature description provided"
    2. Extract key concepts from description
       Identify: actors, actions, data, constraints
    3. For unclear aspects:
       - Make informed guesses based on context and industry standards
       - Only mark with [NEEDS CLARIFICATION: specific question] if:
         - The choice significantly impacts feature scope or user experience
         - Multiple reasonable interpretations exist with different implications
         - No reasonable default exists
       - **LIMIT: Maximum 3 [NEEDS CLARIFICATION] markers total**
       - Prioritize clarifications by impact: scope > security/privacy > user experience > technical details
    4. Fill User Scenarios & Testing section
       If no clear user flow: ERROR "Cannot determine user scenarios"
    5. Generate Functional Requirements
       Each requirement must be testable
       Use reasonable defaults for unspecified details (document assumptions in Assumptions section)
    6. Define Success Criteria
       Create measurable, technology-agnostic outcomes
       Include both quantitative metrics (time, performance, volume) and qualitative measures (user satisfaction, task completion)
       Each criterion must be verifiable without implementation details
    7. Identify Key Entities (if data involved)
    8. Return: SUCCESS (spec ready for planning)

6. Write the specification to SPEC_FILE using the template structure, replacing placeholders with concrete details derived from the feature description (arguments) while preserving section order and headings. **Include the Platform field from step 0 in the header section, immediately after the Status field.**

   **Reuse & Overlap section (v0.6+)** — always write it (from step 1.5). If the template has a
   `## Reuse & Overlap` placeholder, fill it in place; otherwise insert it immediately before
   `## Success Criteria` (or append at the end if that heading is absent). Downstream commands find
   it by heading only. Keep it technology-light (ids and paths are allowed here; it records what
   already exists, not how to build the new thing):

   ```markdown
   ## Reuse & Overlap _(v0.6+)_

   **Scan source**: inventory (coverage: full) | inventory (coverage: partial) + grep | grep only (no inventory) | greenfield

   | Existing (id / path) | What it already does | Overlapping job | Decision | Justification |
   |----------------------|----------------------|-----------------|----------|---------------|
   | component-invite-modal / src/components/invite-modal.tsx | Lets an admin invite one teammate by email | Invite teammates | Replace | Needs bulk invites + resend; modal can't hold a list |
   ```

   Decision ∈ `Extend` | `Reuse` | `New` | `Replace` (matching `/atomicspec.plan` Reuse Decisions
   vocabulary, plus `Replace`). `New` rows MUST carry a justification. With no overlaps, write the
   Scan source line plus "No overlapping purpose found." — the section's presence proves the scan ran.

7. **Specification Quality Validation**: After writing the initial spec, validate it against quality criteria:

   a. **Create Spec Quality Checklist**: Generate a checklist file at `FEATURE_DIR/checklists/requirements.md` using the checklist template structure with these validation items:

      ```markdown
      # Specification Quality Checklist: [FEATURE NAME]
      
      **Purpose**: Validate specification completeness and quality before proceeding to planning
      **Created**: [DATE]
      **Feature**: [Link to spec.md]
      
      ## Content Quality
      
      - [ ] No implementation details (languages, frameworks, APIs)
      - [ ] Focused on user value and business needs
      - [ ] Written for non-technical stakeholders
      - [ ] All mandatory sections completed
      
      ## Requirement Completeness
      
      - [ ] No [NEEDS CLARIFICATION] markers remain
      - [ ] Requirements are testable and unambiguous
      - [ ] Success criteria are measurable
      - [ ] Success criteria are technology-agnostic (no implementation details)
      - [ ] All acceptance scenarios are defined
      - [ ] Edge cases are identified
      - [ ] Scope is clearly bounded
      - [ ] Dependencies and assumptions identified
      
      ## Feature Readiness
      
      - [ ] All functional requirements have clear acceptance criteria
      - [ ] User scenarios cover primary flows
      - [ ] Feature meets measurable outcomes defined in Success Criteria
      - [ ] No implementation details leak into specification
      
      ## Notes
      
      - Items marked incomplete require spec updates before `/atomicspec.clarify` or `/atomicspec.plan`
      ```

   b. **Run Validation Check**: Review the spec against each checklist item:
      - For each item, determine if it passes or fails
      - Document specific issues found (quote relevant spec sections)

   c. **Handle Validation Results**:

      - **If all items pass**: Mark checklist complete and proceed to step 8

      - **If items fail (excluding [NEEDS CLARIFICATION])**:
        1. List the failing items and specific issues
        2. Update the spec to address each issue
        3. Re-run validation until all items pass (max 3 iterations)
        4. If still failing after 3 iterations, document remaining issues in checklist notes and warn user

      - **If [NEEDS CLARIFICATION] markers remain**:
        1. Extract all [NEEDS CLARIFICATION: ...] markers from the spec
        2. **LIMIT CHECK**: If more than 3 markers exist, keep only the 3 most critical (by scope/security/UX impact) and make informed guesses for the rest
        3. For each clarification needed (max 3), present options to user in this format:

           ```markdown
           ## Question [N]: [Topic]
           
           **Context**: [Quote relevant spec section]
           
           **What we need to know**: [Specific question from NEEDS CLARIFICATION marker]
           
           **Suggested Answers**:
           
           | Option | Answer | Implications |
           |--------|--------|--------------|
           | A      | [First suggested answer] | [What this means for the feature] |
           | B      | [Second suggested answer] | [What this means for the feature] |
           | C      | [Third suggested answer] | [What this means for the feature] |
           | Custom | Provide your own answer | [Explain how to provide custom input] |
           
           **Your choice**: _[Wait for user response]_
           ```

        4. **CRITICAL - Table Formatting**: Ensure markdown tables are properly formatted:
           - Use consistent spacing with pipes aligned
           - Each cell should have spaces around content: `| Content |` not `|Content|`
           - Header separator must have at least 3 dashes: `|--------|`
           - Test that the table renders correctly in markdown preview
        5. Number questions sequentially (Q1, Q2, Q3 - max 3 total)
        6. Present all questions together before waiting for responses
        7. Wait for user to respond with their choices for all questions (e.g., "Q1: A, Q2: Custom - [details], Q3: B")
        8. Update the spec by replacing each [NEEDS CLARIFICATION] marker with the user's selected or provided answer
        9. Re-run validation after all clarifications are resolved

   d. **Update Checklist**: After each validation iteration, update the checklist file with current pass/fail status

7.5. **Stamp Lifecycle Markers — close authoring (v0.3+, per Constitution Directive 9)**:

   ONLY after all of the following are true:
   - Spec content has been written to SPEC_FILE
   - Section 7 validation has reached PASS (or user has accepted resolved [NEEDS CLARIFICATION] markers)
   - The Platform field is present in the header
   - The UI Surface field is present in the header (v0.6+, step 0.e)

   Close the authoring lifecycle:

   ```bash
   scripts/bash/stamp-lifecycle.sh end "$SPEC_FILE" --lifecycle authoring --provider {{AGENT_NAME}}
   ```

   ```powershell
   scripts\powershell\stamp-lifecycle.ps1 -Command end -Artifact "$SPEC_FILE" -Lifecycle authoring -Provider {{AGENT_NAME}}
   ```

   If this step is skipped, the NEXT command run (`/atomicspec.clarify`, `/atomicspec.plan`, `/atomicspec.tasks`, or `/atomicspec.implement` — all of them check) will see `spec.md` as `authoring_in_progress` and abort with a resume prompt. This is the cross-phase guard working correctly. A forgotten end stamp blocks downstream work until the user explicitly resumes or marks the spec done.

8. Report completion with branch name, spec file path, checklist results, the Reuse & Overlap outcome (e.g. "2 overlaps: 1 Extend, 1 Replace" or "no overlap"; plus the `/atomicspec.inventory` hint if no inventory exists), and readiness for the next phase (`/atomicspec.clarify` or `/atomicspec.plan`).

9. **Soft nudge toward `/atomicspec.clarify` (v0.2+)**. After the completion report, print exactly this footer:

   ```
   ─────────────────────────────────────────────────────────────
   Spec written. Before /atomicspec.plan, run /atomicspec.clarify
   to lock in the architectural lurkers (Lite ~5 min, Detailed
   ~15 min) — or skip and you'll be prompted again at /plan.
   Skipping is fine for spikes.
   ─────────────────────────────────────────────────────────────
   ```

   Do NOT block on this. The user is free to call `/atomicspec.plan` next; plan's Phase 0 will redirect them if `interview_completed` is still null in the registry.

**NOTE:** The script creates and checks out the new branch and initializes the spec file before writing.

## General Guidelines

## Quick Guidelines

- Focus on **WHAT** users need and **WHY**.
- Avoid HOW to implement (no tech stack, APIs, code structure).
  Exception (v0.6+): `## Reuse & Overlap` may cite existing inventory ids and paths — it records
  what already exists, and the "No implementation details" checklist item does not apply to it.
- Written for business stakeholders, not developers.
- DO NOT create any checklists that are embedded in the spec. That will be a separate command.

### Section Requirements

- **Mandatory sections**: Must be completed for every feature
- **Optional sections**: Include only when relevant to the feature
- When a section doesn't apply, remove it entirely (don't leave as "N/A")

### For AI Generation

When creating this spec from a user prompt:

1. **Make informed guesses**: Use context, industry standards, and common patterns to fill gaps
2. **Document assumptions**: Record reasonable defaults in the Assumptions section
3. **Limit clarifications**: Maximum 3 [NEEDS CLARIFICATION] markers - use only for critical decisions that:
   - Significantly impact feature scope or user experience
   - Have multiple reasonable interpretations with different implications
   - Lack any reasonable default
4. **Prioritize clarifications**: scope > security/privacy > user experience > technical details
5. **Think like a tester**: Every vague requirement should fail the "testable and unambiguous" checklist item
6. **Common areas needing clarification** (only if no reasonable default exists):
   - Feature scope and boundaries (include/exclude specific use cases)
   - User types and permissions (if multiple conflicting interpretations possible)
   - Security/compliance requirements (when legally/financially significant)

**Examples of reasonable defaults** (don't ask about these):

- Data retention: Industry-standard practices for the domain
- Performance targets: Standard web/mobile app expectations unless specified
- Error handling: User-friendly messages with appropriate fallbacks
- Authentication method: Platform-aware default (session-based/OAuth2 for web; token-based/OAuth2 for mobile; API-key or OAuth2 for backend-only; combined strategy for `both`)
- Integration patterns: RESTful APIs unless specified otherwise

### Success Criteria Guidelines

Success criteria must be:

1. **Measurable**: Include specific metrics (time, percentage, count, rate)
2. **Technology-agnostic**: No mention of frameworks, languages, databases, or tools
3. **User-focused**: Describe outcomes from user/business perspective, not system internals
4. **Verifiable**: Can be tested/validated without knowing implementation details

**Good examples**:

- "Users can complete checkout in under 3 minutes"
- "System supports 10,000 concurrent users"
- "95% of searches return results in under 1 second"
- "Task completion rate improves by 40%"

**Bad examples** (implementation-focused):

- "API response time is under 200ms" (too technical, use "Users see results instantly")
- "Database can handle 1000 TPS" (implementation detail, use user-facing metric)
- "React components render efficiently" (framework-specific)
- "Redis cache hit rate above 80%" (technology-specific)

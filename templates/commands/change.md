---
description: Record a Tier-2 change (bug fix with unclear cause, or a behavior change inside an existing feature) as a change record with Current / Expected / Unchanged behavior, root cause, expected files, and a reproduce-first test — then register 2–5 append-only tasks (T-200–T-299) for /atomicspec.implement. Escalates to /atomicspec.specify when a Tier-3 trigger appears. (v0.6+)
handoffs:
  - label: Implement the Change Tasks
    agent: atomicspec.implement
    prompt: Implement the registered change tasks
  - label: Escalate to a Feature Spec
    agent: atomicspec.specify
    prompt: This is bigger than a change. Specify it as a feature...
---

## User Input

```text
$ARGUMENTS
```

You **MUST** consider the user input before proceeding (if not empty).

The text after `/atomicspec.change` is the change request (symptom, desired behavior, or both).
Optional flags: `--feature NNN-slug` (target a specific feature folder), `--type bugfix|behavior-change`.

## Where this command sits (v0.6+ work triage)

| Tier | When | Path |
|------|------|------|
| 1 — Fast | ≤3 files, no new page/route/endpoint/component/dependency, no structural (Directive 7) decision, no change to documented behavior beyond an obvious bug | inline edit + one line in `specs/_defaults/adhoc-log.md` (no command) |
| **2 — Change** | bug fix with unclear cause, or a behavior change inside an existing feature | **`/atomicspec.change`** (this command) |
| 3 — Feature | new page/route/endpoint/capability, any Directive 7 structural decision, a new dependency, cross-feature impact, or >3 files of new behavior | `/atomicspec.specify` |

**Escalate the moment a higher-tier trigger appears — never "just do it".**

## ⚠️ Rules

1. **This command authors; it never implements.** It writes the change record and task files.
   Code changes happen only in `/atomicspec.implement`, under Context Pinning (Directive 3).
2. **Tasks are real files**, T-200–T-299, registered ONLY through `register-task` (see
   `templates/commands/tasks.md` → `## Append-only Task Registration (v0.6+)`). Never hand-number,
   never hand-stamp. Directive 9 resume then covers them like any other task.
3. **Lifecycle Markers only via `stamp-lifecycle`** — never hand-written.
4. **Self-contained tasks (Directive 8)** — every change task embeds its full context; the
   implementer must never need to open the change record, spec.md, plan.md, the brief, or the
   inventory.
5. **Reproduce first** — task 1 is a test that FAILS before the fix (`TDD Phase: red`).
6. **Never modify the registry** (Directive 7). If the change needs a registry decision, that is a
   Tier-3 trigger.

---

## Phase 0: Load context (read before deciding anything)

1. `specs/_defaults/registry.yaml` — Project Standards for the task files (`architecture.*`,
   `code_patterns.*` incl. `dto_strategy` / `mapping_approach` / `shared_types_location` /
   `validation_boundary`, `conventions.*`, `frontend.state_architecture`, `testing.*`,
   `target_platform.*`, `ui_specs.*`). Missing registry → note "No registry — standards inferred
   from code" in every task's Project Standards.
2. Inventory — `specs/_inventory/inventory.yaml` (note `coverage`) + all
   `specs/_inventory/features/*.yaml`. Used for Reuse Context and the escalation check
   ("is the page/endpoint the user mentions new, or does it exist?"). No inventory → grep.
3. Design brief — `registry.ui_specs.visual_direction.brief_path` (default
   `specs/_defaults/design-brief.md`), **only if the change touches UI**. Used to build the Design
   Slice of UI tasks. No brief → "No design brief — follow ui_specs + visual-direction implementer
   rules".
4. `specs/_inventory/codebase-map.md` (if present) — where things live.

## Phase 1: Resolve the target folder

In order:

1. `--feature NNN-slug` given → `specs/NNN-slug/` (must exist; else STOP with the list of folders).
2. Current git branch matches `NNN-*` and `specs/<branch>/` exists → that folder.
3. Otherwise → the **standing maintenance folder** `specs/_changes/`.

**First use of `specs/_changes/`** — create it:

```
specs/_changes/
├── index.md          # from templates/index-template.md — title "Standing Maintenance Changes",
│                     #   Branch "n/a (maintenance)", Spec/Plan links removed, sample task rows removed,
│                     #   **Phase**: Implementing
├── traceability.md   # from templates/traceability-template.md — sample rows removed; MUST contain
│                     #   `## Reviews` (append the heading if the template lacks it; it marks the folder
│                     #   as v0.6-governed for check-review). Keep `## Accepted Deviations` /
│                     #   `## Review Flags` if the template has them.
├── tasks/
└── changes/
```

Then stamp both dashboards (closed authoring — they are generated, not authored over time):

```bash
scripts/bash/stamp-lifecycle.sh init specs/_changes/index.md        --lifecycle authoring --closed --provider {{AGENT_NAME}}
scripts/bash/stamp-lifecycle.sh init specs/_changes/traceability.md --lifecycle authoring --closed --provider {{AGENT_NAME}}
```

```powershell
scripts\powershell\stamp-lifecycle.ps1 -Command init -Artifact specs\_changes\index.md        -Lifecycle authoring -Closed -Provider {{AGENT_NAME}}
scripts\powershell\stamp-lifecycle.ps1 -Command init -Artifact specs\_changes\traceability.md -Lifecycle authoring -Closed -Provider {{AGENT_NAME}}
```

**Handoff guard (Directive 9-lite)** — for an existing target folder, run
`stamp-lifecycle status --json` on `traceability.md` and on any task file whose Ledger row is
`implementing`. An open implementation block younger than `lifecycle.stale_threshold_days` (default
7) by another provider → STOP and ask (resume that work first / proceed anyway / abort).

**Target-folder context** you MAY read (authoring, not implementation): the target's `index.md`,
`traceability.md`, task file headers, and — for a feature folder — `spec.md` Functional
Requirements + acceptance scenarios (to pin down Expected and Unchanged behavior) and the
`Platform` line of `plan.md`.

## Phase 2: Understand the change

1. Restate the request as **Current behavior** (exact steps + observed result) and **Expected
   behavior** (testable statements). Ask at most 2 clarifying questions (AskUserQuestion) if the
   symptom or the desired outcome is ambiguous.
2. **Investigate** (read-only): locate the code path (inventory → paths → grep), reproduce mentally
   or by running existing tests/commands that do not modify state. Identify the **Root cause**
   (bugfix) or the rule being changed (behavior-change). If unconfirmed, write it as
   `HYPOTHESIS — the red test confirms or refutes it`.
3. List **Unchanged behavior**: what neighbors of this code must keep doing (existing tests that
   guard it, FRs of the target feature that touch the same code, other features' entries in
   `related`).
4. Draft the **Files** list: every file the fix will create or modify.

## Phase 3: Escalation check (STOP gate)

Evaluate every Tier-3 trigger against the Phase 2 findings:

| Trigger | Tier-3 if… |
|---------|-----------|
| New page / route / endpoint / capability | the fix needs a user-facing surface or API operation that is not in the inventory/code today, or a capability the product doesn't have |
| Structural decision (Directive 7) | it needs a value for, or a deviation from, a registry key (architecture, data access, tenancy, DTO/state strategy, auth, API style, …) |
| New dependency | a package / SDK / external service not already in the manifests |
| Cross-feature impact | it changes behavior owned by another feature (another `feature` id in the inventory, another folder's FRs) beyond keeping it working |
| >3 files of new behavior | more than 3 files gain NEW behavior (pure test files and mechanical call-site updates don't count) |

**Any trigger present** → do NOT create the change record. Ask with AskUserQuestion:

```
Question: "This needs /atomicspec.specify: <trigger> (<evidence>). How to proceed?"
Header: "Escalate"
Options:
  - Label: "Escalate to /atomicspec.specify (Recommended)"
    Description: "Stop here; I'll hand you a ready-to-paste feature description"
  - Label: "The trigger is wrong"
    Description: "Tell me why; I'll re-evaluate and record your reason in the change record"
  - Label: "Cancel"
    Description: "Do nothing"
```

On escalate: print a feature description (problem, current vs expected behavior, the trigger) for
`/atomicspec.specify` and stop. On "trigger is wrong": record the user's reason in the
`## Escalation Check` row (Present? = `no`, Note = reason) and re-run the check once.

**Possibly Tier 1?** If none of the triggers apply AND the fix is ≤3 files, the cause is obvious,
and no documented behavior changes, say so in one line and offer the fast path (inline edit + one
line in `specs/_defaults/adhoc-log.md`). Continue with the change record unless the user picks the
fast path.

## Phase 4: Write the change record

1. **Number**: `CH-NNN` = highest `CH-*` in `<target>/changes/` + 1, zero-padded to 3 (first =
   `CH-001`). Slug = 2–4 kebab words. Path: `<target>/changes/CH-NNN-<slug>.md`.
2. Copy `templates/change-template.md` to that path, then open authoring:

   ```bash
   scripts/bash/stamp-lifecycle.sh init  "$CHANGE_FILE" --lifecycle authoring
   scripts/bash/stamp-lifecycle.sh start "$CHANGE_FILE" --lifecycle authoring --provider {{AGENT_NAME}}
   ```

   ```powershell
   scripts\powershell\stamp-lifecycle.ps1 -Command init  -Artifact "$CHANGE_FILE" -Lifecycle authoring
   scripts\powershell\stamp-lifecycle.ps1 -Command start -Artifact "$CHANGE_FILE" -Lifecycle authoring -Provider {{AGENT_NAME}}
   ```

3. Fill: header fields, **Summary**, **Escalation Check** (all `no`, with notes),
   **Current behavior**, **Expected behavior**, **Unchanged behavior**, **Root cause**,
   **Files** (exact form ``- `repo/relative/path` — reason``, one per line — check-traceability
   parses this section and treats these paths as mapped), **Reproduce-first test**.

## Phase 5: Author and register the tasks (2–5)

Plan the tasks first (titles + order), then register them one at a time.

| # | Task | `**Task Target**` | `**TDD Phase**` | Depends on |
|---|------|-------------------|-----------------|------------|
| 1 | Reproduce: write the failing test for Expected behavior | `change` | `red` | — |
| 2…n | Fix / adjust (smallest coherent steps; ≤4 more tasks) | `change` | `green` | task 1 (+ previous) |

For **each** task:

1. **Reserve** the path:
   ```bash
   scripts/bash/register-task.sh --reserve --feature-dir "<target>" --range change --slug "<slug>" --json
   ```
   ```powershell
   scripts\powershell\register-task.ps1 -Reserve -FeatureDir "<target>" -Range change -Slug "<slug>" -Json
   ```
2. **Write the task body** at exactly that path from `templates/atomic-task-template.md`, with:
   - `**Requirement**: CH-NNN`, `**Task Target**: change`, `**TDD Phase**: red|green`
   - **Implementation Context**: Platform, target layer, subagents (as `/atomicspec.tasks` does).
   - **Full Directive 8 Embedded Context**: Project Standards (registry values incl. the v0.6 rows),
     Domain Rules, Gate Criteria; **Design Slice** for UI tasks (brief tokens, Do's/Don'ts, state
     requirements, visual acceptance — ≤~25 lines); **Reuse Context** (inventory entries the task
     must use/extend — ≤10; or `Reuse Context: grep-based (no inventory)` + hits).
   - **Change context, embedded verbatim** (the implementer must not open the change record):
     Current / Expected / Unchanged behavior and Root cause — trimmed to what this task needs.
   - **Files to Modify/Create**: a subset of the change record's `## Files`.
   - `## Inventory Entries`: anything the task adds (usually `None` for a change).
   - **Verification** — one executable `**Command**:` line:
     - red task: runs ONLY the new test; it must exit non-zero before the fix.
       `/atomicspec.implement` runs `tdd-red-check <task-file>` for it, which writes the
       `### RED evidence` block (exit 0 = RED proven; 1 = test passed → the test does not capture
       the bug; 2 = inconclusive).
     - green tasks: runs the red test **plus** the Unchanged-behavior guards; must pass.
   - **Degradation**: no test framework in the project → the red task's Command is a scripted
     reproduction that exits non-zero on the bug (e.g. a request + assertion); nothing executable
     at all → `**TDD Phase**: n/a`, a written manual reproduction, and a WARNING in the change
     record's Reproduce-first test section.
3. **Commit** the registration:
   ```bash
   scripts/bash/register-task.sh --commit "<path>" --title "<title>" --requirement CH-NNN --provider {{AGENT_NAME}} --json
   ```
   ```powershell
   scripts\powershell\register-task.ps1 -Commit "<path>" -Title "<title>" -Requirement CH-NNN -Provider {{AGENT_NAME}} -Json
   ```
   (Stamps the task closed-authored with `verify-depth deep`, appends traceability + index rows,
   and reverts a `Complete` index phase to `Implementing`.)

`register-task` missing (older install) → STOP: tell the user to update Atomic Spec. Do not emulate
it by hand. Range T-200–T-299 exhausted → STOP and report.

4. After all tasks are committed, fill the change record's `## Tasks` table, set
   `**Status**: Tasks registered`, and close authoring:

   ```bash
   scripts/bash/stamp-lifecycle.sh end "$CHANGE_FILE" --lifecycle authoring --provider {{AGENT_NAME}}
   ```

   ```powershell
   scripts\powershell\stamp-lifecycle.ps1 -Command end -Artifact "$CHANGE_FILE" -Lifecycle authoring -Provider {{AGENT_NAME}}
   ```

## Phase 6: Hand off

```
══════════════════════════════════════════════════════════════
CHANGE RECORDED — CH-NNN <slug>
══════════════════════════════════════════════════════════════
Record:  <target>/changes/CH-NNN-<slug>.md
Tasks:   T-2NN (red) → T-2NN … (green)   [registered in <target>/index.md]
Files:   <n> expected (mapped for check-traceability)

Next:
  1. /atomicspec.implement   — runs the tasks under Context Pinning;
                               the red task is proven with tdd-red-check
     (target is not the current branch's folder → point implement at it:
      --feature-dir <target>)
  2. /atomicspec.review --change CH-NNN   — scoped conformance review in a
     FRESH context (new session or reviewer subagent), after all tasks are DONE
══════════════════════════════════════════════════════════════
```

Do not start implementing in this context.

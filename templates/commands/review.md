---
description: Feature-level Visual and Conformance Review in a separate reviewer context — goal-backward check of the finished feature against spec, plan, registry, design brief and inventory, with HITL outcomes and append-only fix tasks (Atomic Traceability Model, v0.6+)
scripts:
  sh: scripts/bash/check-prerequisites.sh --json --require-tasks --include-tasks
  ps: scripts/powershell/check-prerequisites.ps1 -Json -RequireTasks -IncludeTasks
---

## User Input

```text
$ARGUMENTS
```

You **MUST** consider the user input before proceeding (if not empty).

**Arguments** (all optional):

| Argument | Effect |
|----------|--------|
| `--reverify` | Write a NEW full report that carries forward ACCEPTED / DISMISSED / REGISTRY-UPDATED rows, re-checks every previously OPEN / FIX-TASK row, and regression-checks previous passes (§7). |
| `--visual-only` | Run only the Visual Review (§4). |
| `--conformance-only` | Run only the Conformance Review (§5). |
| `--change CH-NNN` | Scope the review to the files listed in that change record's `## Files` section (§8). |
| `--feature-dir <dir>` | Use this folder as `FEATURE_DIR` instead of the branch-derived one (e.g. `specs/_changes`). |
| `--apply <report-path>` | Internal (used by `/atomicspec.implement` when it cannot continue a reviewer subagent): skip analysis and apply the human decisions supplied with the invocation to the named report (§6.2–§6.4). |

`--visual-only` and `--conformance-only` are mutually exclusive. With neither, run Visual (UI features only) then Conformance.

## Purpose (v0.6+)

`/atomicspec.review` is the **reviewer role** of the Atomic Traceability Model. It answers, after the tasks are DONE: *did we build what the spec asked for, wired end-to-end, in the way the project decided to build things?* It is the procedure behind `/atomicspec.implement` Phase **8.2 Visual Review** and Phase **8.3 Conformance Review**, and it can be run by a human in a fresh session.

It never fixes anything itself. Every problem becomes either an **append-only fix task** (executed later by `/atomicspec.implement` under normal Context Pinning), a **recorded accepted deviation**, a **queued registry update**, or a **dismissal with a reason** — always by a human decision.

## ⛔ Directive 3 — Exit-phase carve-out (separate context ONLY)

Per Constitution Article IX, Directive 3 "Exit-phase carve-outs (v0.6+)", the review role may read artifacts the implementer may not — **only because it runs in a separate context and never implements.**

| | Allowed |
|---|---|
| **READ** | `spec.md` (functional requirements + acceptance criteria only), `plan.md` (decisions, Tech Stack, `## Reuse Decisions`, `## Visual Direction`, `**UI Feature**` / `**Flow Fidelity**`), `specs/_defaults/registry.yaml`, `specs/_defaults/design-brief.md` + `design-tokens.json`, the inventory (`specs/_inventory/inventory.yaml`, `specs/_inventory/features/*.yaml`, `codebase-map.md`), `screens.md` (+ `user-flows.md`, `ia-map.md`), the feature diff (merge-base with `main`), `index.md`, `traceability.md`, the feature's task files, `check-traceability --json` output, the Phase 8.1 results (`reviews/integration-*.md`), previous review reports, `specs/_defaults/adhoc-log.md`, change records (`changes/CH-*.md`), and application source files for evidence |
| **WRITE** | (with `--change`) the change record's `## Review` section and `**Status**:` line; review reports `specs/<feature>/reviews/<kind>-YYYY-MM-DDTHH-MM-SSZ.md` and `reviews/screenshots/`; fix-task files via `register-task` ONLY; `traceability.md` rows in `## Reviews`, `## Accepted Deviations`, and ticks in `## Review Flags`; `index.md` `**Phase**:` line and rows written by `register-task` |
| **NEVER** | Application code, tests, config, `registry.yaml`, `specs/_defaults/changelog.md` (those are queued for implement Phase 9 / `/atomicspec.registry`), hand-written lifecycle stamps, hand-numbered task files |

**Refuse to run in an implementation context.** STOP with a one-line explanation if either holds:

1. This conversation has executed `/atomicspec.implement` task work (opened or closed an implementation stamp, or edited application code). A context that used a review carve-out may not implement tasks, and an implementing context may not review — start a NEW session (or let implement spawn a reviewer subagent).
2. Any task in the feature reports `state: implementing` (run `stamp-lifecycle status` on each `tasks/T-*.md`). Finish or resolve it with `/atomicspec.implement` first.

After this command, the same context MUST NOT go on to implement the fix tasks it created: tell the user to run `/atomicspec.implement` in a new session (or, when spawned by implement, simply return).

## Running as a subagent of /atomicspec.implement

When invoked by `/atomicspec.implement` (Phase 8.2 / 8.3) as a reviewer subagent, you usually cannot talk to the user. Run §1–§5 and write the report, then **stop at §6.1**: return the report path and the CRITICAL / WARNING rows that need a decision (`#`, severity, check, one-line finding) and the line `DECISIONS NEEDED`. The implement context asks the human and hands the answers back — either by continuing you, or by spawning a fresh reviewer with `--apply <report-path>` plus the decisions. Then perform §6.2–§6.4 and §9 and return the summary. If there are no CRITICAL or WARNING rows, skip straight to §9.

## Outline

### 1. Setup

1. Run `{SCRIPT}` from the repo root; parse `FEATURE_DIR` (absolute) and `AVAILABLE_DOCS`. With `--change CH-NNN`, the change record decides the folder (§8).
2. Read `specs/_defaults/registry.yaml` (missing → every key below uses its default; say "no registry" in the report):

   | Key | Default when missing |
   |-----|----------------------|
   | `review.feature_review` | `required` |
   | `ui_specs.visual_review.enabled` | `null` (on only when browser automation is detected; else MANUAL report) |
   | `ui_specs.visual_review.base_url` / `start_command` | `null` → ASK the user (as a subagent: return `QUESTION NEEDED: base_url/start_command`); queue the answer as an `update-registry` row in `## Queued for Registry Sync` so implement Phase 9 writes it |
   | `ui_specs.visual_review.viewports` | `[375, 768, 1280]` |
   | `ui_specs.visual_review.themes` | `[light]` (+ `dark` when the brief / `ui_specs.dark_mode` enables it) |
   | `ui_specs.visual_review.max_iterations` | `2` |
   | `ui_specs.visual_review.token_lint` | `true` |
   | `ui_specs.visual_review.a11y_gate` | `wcag2aa` |
   | `ui_specs.visual_review.commit_screenshots` | `false` |

   `review.feature_review: off` → tell the user reviews are disabled for this project; continue only if the user invoked this command directly and confirms (the report is then advisory and noted as such).
3. Ensure `traceability.md` has a `## Reviews` section (headers `| Date | Kind | Report path | Result | Open CRITICAL |`). If it is missing (pre-v0.6 feature), add it with the `## Review Flags` and `## Accepted Deviations` sections from `templates/traceability-template.md` — running this command opts the feature into the v0.6 review gate; say so.
4. Set `index.md` `**Phase**: Reviewing` (leave it if it already says `Implementing` because fix tasks are open).
5. Timestamp for this run (UTC, no colons — Windows-safe):

   ```bash
   TS="$(date -u +"%Y-%m-%dT%H-%M-%SZ")"
   mkdir -p "$FEATURE_DIR/reviews"
   ```
   ```powershell
   $Ts = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH-mm-ssZ', [Globalization.CultureInfo]::InvariantCulture)
   New-Item -ItemType Directory -Force -Path "$FEATURE_DIR\reviews" | Out-Null
   ```

### 2. Preconditions

- **Feature scope**: every task in `traceability.md` that is NOT a review fix task (T-100–T-199) is `Done` (cross-check with `stamp-lifecycle status --json` → `done`). Otherwise STOP: list the open tasks and point to `/atomicspec.implement`.
- **`--reverify`**: additionally, every task referenced by a previous `FIX-TASK T-1NN` status should be Done. An unfinished fix task is not an error — its finding stays `FIX-TASK T-1NN` (still unresolved) in the new report.
- **`--change CH-NNN`**: the change record's tasks (T-200–T-299) are Done (§8).
- Phase 8.1 evidence: the newest `reviews/integration-*.md`. Missing → record a WARNING finding `Correctness: integration verification evidence missing` and do the key-link checks in §5.2 from code only.

### 3. Gather shared evidence (read once, reuse in §4 and §5)

1. **Feature diff** (same base rule as `check-traceability`):

   ```bash
   BASE="$(git merge-base HEAD main 2>/dev/null || git merge-base HEAD master 2>/dev/null || git rev-parse HEAD~1)"
   { git diff --name-only "$BASE"; git diff --name-only HEAD; git ls-files --others --exclude-standard; } | sort -u
   ```
   ```powershell
   $Base = git merge-base HEAD main 2>$null; if (-not $Base) { $Base = git merge-base HEAD master 2>$null }; if (-not $Base) { $Base = git rev-parse HEAD~1 }
   @(git diff --name-only $Base) + @(git diff --name-only HEAD) + @(git ls-files --others --exclude-standard) | Sort-Object -Unique
   ```

   Ignore `specs/` and the other reverse-traceability exempt paths. With `--change`, intersect with the change record's `## Files`.
2. **Traceability coverage**: `traceability.md` Requirement Coverage + Lifecycle Ledger, open `## Review Flags`, existing `## Accepted Deviations`.
3. **`check-traceability` JSON**: `scripts/bash/check-traceability.sh --json` / `scripts/powershell/check-traceability.ps1 -Json`. Capture stdout whatever the exit code (exit 1 = orphans, which are findings, not a reason to stop).
4. **Previous reports** of the same kind (latest by file-name timestamp) — required for `--reverify`.

### 4. Visual Review (UI features only)

Skip (and say why in the final summary, without writing a visual report) when `--conformance-only`, when `plan.md` has `**UI Feature**: no`, when the field is absent (legacy feature), or when `ui_specs.visual_review.enabled: false`.

Follow `.specify/subagents/design/visual-reviewer.md` (if this context is already that subagent, you have it; otherwise read it and apply it — it is the procedure, this section binds it to the report format):

1. **Routes**: from `screens.md` (columns `Screen | Purpose | Route | States (default / empty / loading / error) | API touchpoints | RBAC` — capture every listed state). No `screens.md` → derive routes from the diff (new page/route files) and note `routes derived from diff (no screens.md)`.
2. **Capture** every route × `viewports` × `themes`, including empty / loading / error states, against `base_url` (start it with `start_command` if it is not reachable; if either is null, ask the user per §1 and queue the answer for Phase 9). Screenshots → `reviews/screenshots/<route>-<state>-<viewport>-<theme>.png`. Unless `commit_screenshots: true`, make sure `reviews/screenshots/` is gitignored (append the path to `.gitignore` only with the user's OK; otherwise tell them).
3. **Deterministic gates** (pass / fail, no judgment):
   - **Accessibility** (`a11y_gate`; `off` skips): axe with tags `wcag2a`, `wcag2aa` (+ `wcag21a`, `wcag21aa`) on every captured route/state — zero `serious` / `critical`.
   - **Token lint** (`token_lint: true`): in the feature's changed component / style files, EXCLUDING token source files (`design-tokens.json`, `tokens.*`, `theme.*`, `tailwind.config.*`, CSS custom-property definition files):
     - raw hex: `#[0-9a-fA-F]{3,8}\b`
     - raw pixel values in style props: `\b\d+px\b`
     - Tailwind arbitrary values: `-\[[^\]]+\]`
     This gate runs even without a browser.
   - **Console**: zero `console.error` / `pageerror` during capture.
   - **Horizontal scroll** at the narrowest viewport: none.
4. **Rubric** (1–5 per criterion, against the design brief and the tasks' Design Slices): the 10 criteria of the visual-reviewer subagent. No brief → review against the implementer UI rules in `.specify/subagents/design/visual-direction.md` and say so.
5. **Severity mapping into the frozen report format** (the subagent's own scale → this report):

   | visual-reviewer severity | Report Severity |
   |--------------------------|-----------------|
   | CRITICAL, HIGH (incl. every deterministic-gate failure) | CRITICAL |
   | MEDIUM | WARNING |
   | LOW | SUGGESTION |

   Rubric average < 4.0 with no individual CRITICAL → one WARNING row `rubric average <x.x> below 4.0`.
6. **No browser automation** (no Playwright MCP, no `npx playwright`, no reachable app) → **MANUAL** report: the routes × states × viewports × themes to open, how to force each state, the token-lint results (still automated), and the rubric/gate checklist for the human. Every gate that could not run is a WARNING row `<gate> not run — manual check required`. Never claim a pass without screenshots.
7. Write the report (§6.0) with `**Kind**: visual` and the visual scorecard variant. **Human sign-off is mandatory** for visual work: the Sign-off line is ticked only by the human (ask in §6.1 together with the findings).
8. Iteration cap: if this is a `--reverify` round number > `max_iterations`, still write the report but state `iteration cap reached — remaining findings escalated to the human` in the Verdict.

### 5. Conformance Review (goal-backward)

Skip when `--visual-only`. Use the `review/architect-reviewer` and `review/code-reviewer` subagents (`.specify/subagents/review/`) for the Coherence and Correctness lenses where your agent supports subagents; if you are already running as a subagent and cannot spawn another, read their files and apply their checklists yourself. Work backward from what must be TRUE, not forward from what was done.

#### 5.1 Completeness — everything asked for exists

Input: `traceability.md` Requirement Coverage + the `check-traceability` JSON (R21 — do not recompute what they already state).

- For **every FR** in `spec.md`: mapped to Done tasks (traceability) **and** backed by code evidence `file:line` in the diff. A mapped FR with no code evidence (only stubs, or the code is missing) → CRITICAL.
- For **every acceptance criterion**: a test that exercises it (`file:line`) or a recorded manual check (Verification Log). Neither → WARNING (CRITICAL if the criterion is the FR's only success condition).
- **Orphans** from `check-traceability`: code no task asked for → WARNING (structural config → CRITICAL, Directive 7).
- No acceptance criteria in `spec.md` → skip the AC check and record `no acceptance criteria in spec.md — AC coverage not checked` in Inputs read.

#### 5.2 Correctness — key links are real and wired

Reuse the Phase 8.1 integration results (route registration, navigation, store/hook wiring); do not re-run builds. Then look in the diff for:

- stubs and placeholders: `TODO`, `FIXME`, `XXX`, `not implemented`, `throw new Error("TODO")`, `pass  # TODO`, empty handlers
- unwired handlers: event handlers / endpoints / store actions defined but never referenced; routes not in navigation
- mock or fixture data left in production paths (hard-coded arrays where a fetch is expected, `mock`, `fake`, `lorem`)
- failures recorded in 8.1 that no task fixed

Each hit is a row with `file:line`. A user-facing FR that is not reachable end-to-end → CRITICAL.

#### 5.3 Coherence — built the way the project decided

Check the diff against (skip each source that is missing and record the skip in Inputs read):

- **Registry**: `architecture.*` (layers, pattern), `code_patterns.*` (data access, DI, error handling, validation — incl. the DTO keys `dto_strategy`, `mapping_approach`, `shared_types_location`, `validation_boundary`; `entities_exposed` on a public API is at least a WARNING), `conventions.*` (naming, file placement), `frontend.state_architecture`.
- **Plan decisions**: Tech Stack / Decisions, `## Visual Direction` (UI code), and every `## Reuse Decisions` row (`Artifact | Kind | Decision | Existing id / path | Justification`) — `Reuse` / `Extend` rows must actually reuse/extend the named existing id; a `New` row needs a justification and must not duplicate an existing purpose.
- **Design brief** (UI code): token usage and Do's / Don'ts at code level (visual judgment belongs to §4).
- **Inventory**: code-level **duplicate purpose** — a new page / component / endpoint / service / DTO whose job matches an existing inventory entry (compiled file + all fragments; with `coverage: partial`, also grep). Duplicate without a justified `New` decision → WARNING (CRITICAL when it forks business logic).
- **Review Flags**: every open `## Review Flags` row becomes a finding (severity by impact; structural → CRITICAL).
- **Ad-hoc work**: `specs/_defaults/adhoc-log.md` entries and change records touching this feature's files — check them against the same rules.

Already-accepted deviations (`## Accepted Deviations`) are not re-raised.

### 6. Report and outcomes

#### 6.0 Write the report

Copy `templates/review-report-template.md` to `specs/<feature>/reviews/<kind>-$TS.md` (`kind` = `conformance` | `visual`) and fill it:

- Header: `**Kind**:`, Feature, Date, `**Mode**: initial | reverify`, Scope (`feature` | `change CH-NNN`), Reviewer (provider / model, `separate context`), previous report, iteration.
- **Inputs read** — every input with read / SKIPPED + reason (graceful degradation must be visible).
- **Summary scorecard** — Completeness / Correctness / Coherence (conformance) or the visual gates + rubric (visual).
- **Findings** — the table with exactly the columns `# | Severity | Check | Evidence | Finding | Status`; one finding per row; one row per line; no line breaks or `|` inside cells; Severity ∈ `CRITICAL | WARNING | SUGGESTION`; every new row starts as `OPEN`. With no findings, keep only the header and separator rows (no `| — | … | None |` placeholder — it makes the report malformed, exit 4) and write "No findings." in the Summary. `scripts/*/check-review` parses this table — keep it machine-simple.
- **Verdict** — `Converged` when no CRITICAL row has Status `OPEN` or `FIX-TASK`; otherwise `Not converged` plus the next step.

Then append a row to `traceability.md` `## Reviews`: `| YYYY-MM-DD | <kind> | reviews/<kind>-<ts>.md | Converged/Open | <n> |` (update the Result/Open CRITICAL cells of THIS run's row after §6.2–§6.4).

#### 6.1 Ask the human (batched — R14 HITL budget)

- **ONE** `AskUserQuestion` listing every CRITICAL row (`#`, check, one-line finding, evidence), options **per row**: **Fix** / **Accept deviation** / **Update registry** / **Dismiss**.
- **ONE** `AskUserQuestion` for all WARNING rows, same options (plus "same answer for all").
- SUGGESTION rows are listed in the summary only; they stay `OPEN` and never block.
- Visual reports: add the sign-off question (screenshots reviewed: approve / not yet) to the CRITICAL batch.
- `Update registry` only makes sense when the finding is about a registry key; `Accept deviation` needs a one-line reason — ask for it inside the same question.

Running as a subagent → return `DECISIONS NEEDED` (see above) instead of asking.

#### 6.2 Fix → append-only fix task

Follow the `/atomicspec.tasks` command's `## Append-only Task Registration (v0.6+)` procedure exactly (never hand-number, never hand-stamp):

```bash
scripts/bash/register-task.sh --reserve --feature-dir "$FEATURE_DIR" --range review --slug <slug> --json
# -> write the task body at the printed path (tasks/T-1NN-converge-<slug>.md)
scripts/bash/register-task.sh --commit <path> --title "<title>" --requirement "REVIEW:reviews/<kind>-<ts>.md#<row>" --provider {{AGENT_NAME}} --json
```
```powershell
scripts\powershell\register-task.ps1 -Reserve -FeatureDir $FEATURE_DIR -Range review -Slug <slug> -Json
scripts\powershell\register-task.ps1 -Commit <path> -Title "<title>" -Requirement "REVIEW:reviews/<kind>-<ts>.md#<row>" -Provider {{AGENT_NAME}} -Json
```

- Range `review` = T-100–T-199, shared by visual and conformance fixes.
- Task body from `templates/atomic-task-template.md` with the **full Directive 8 Embedded Context** — Project Standards, Domain Rules, Gate Criteria, `### Design Slice (from design brief) — v0.6+` (visual / UI fixes), `### Reuse Context (from inventory) — v0.6+`, Test Strategy Slice where relevant — plus `**Task Target**: review_fix`, the right `**Target Layer**:`, `**TDD Phase**: n/a` (or a red/green pair when `testing.approach: test_first` and the fix changes behavior), `## Inventory Entries`, the exact files in `Files to Create` / `Files to Update`, and one executable `**Command**:` that proves the finding is fixed. The implementer runs it under Context Pinning: copy what it needs from spec / plan / brief / report INTO the task; never write "see report".
- One fix task per finding (several findings in the same file may share one task — set each row's Status to the same id and use the lowest row number in `--requirement`).
- Status of the row → `FIX-TASK T-1NN`.
- `register-task --commit` reverts `index.md` from Complete/Reviewing to Implementing. Missing script → STOP and tell the user to update Atomic Spec.

#### 6.3 Accept deviation / Update registry → queued, not applied

- **Accept deviation** → append to `traceability.md` `## Accepted Deviations`: `| <registry key> | <registry default> | <actual> | <reason> | Human, YYYY-MM-DD | reviews/<kind>-<ts>.md#<row> |`; add a row (`Kind: accept-deviation`) to the report's `## Queued for Registry Sync`; Status → `ACCEPTED-DEVIATION`.
- **Update registry** → add a row (`Kind: update-registry`, key, new value, reason) to `## Queued for Registry Sync`; Status → `REGISTRY-UPDATED`. Do NOT edit `registry.yaml` or `changelog.md`: `/atomicspec.implement` Phase 9 writes them in its single HITL table without asking again (or the user runs `/atomicspec.registry`).

#### 6.4 Dismiss

Status → `DISMISSED`; put the human's reason into the `## Outcomes` table. Dismissing a CRITICAL needs an explicit reason.

Tick (`[x]`) every `## Review Flags` row that a finding resolved (Fix registered, Accept, Update or Dismiss), and update the `## Reviews` row (Result / Open CRITICAL).

### 7. `--reverify`

Writes a **NEW full report** (never edits the previous one) with `**Mode**: reverify` and `**Previous report**:` set:

1. **Carry forward** previous `ACCEPTED-DEVIATION`, `DISMISSED` and `REGISTRY-UPDATED` rows into `## Carried forward` (Result now = `CARRIED`), not re-checked.
2. **Re-check** every previous `OPEN` and `FIX-TASK T-1NN` row against the current code: fixed → `## Carried forward` with Result now = `RESOLVED`; still failing → a new row in `## Findings` (Check prefixed `Re-check prev #<n>:`; Status `FIX-TASK T-1NN` if the fix task is still open, else `OPEN`).
3. **Regression-check** the previous passes: re-run §4 gates / §5 checks for everything that passed before; any regression is a new `OPEN` finding.
4. New problems found on the way are new `OPEN` findings.
5. Verdict `Converged` when no CRITICAL row is `OPEN` or `FIX-TASK`. Then §6.1–§6.4 for the new rows.

### 8. `--change CH-NNN`

Scope the review to a change record (`/atomicspec.change`):

- Locate `changes/CH-NNN-*.md` in `--feature-dir <dir>` if given, else the current feature folder, else the standing maintenance folder `specs/_changes/` (no `spec.md` / `plan.md` there — Completeness uses the record). That folder is `FEATURE_DIR` for this run.
- Scope = the files in the record's `## Files` section (lines ``- `path` — reason``; diff intersected with that list). Completeness checks the record's Current / Expected / **Unchanged** behavior and its reproduce-first test instead of spec FRs; Coherence and Correctness run unchanged on the scoped files.
- Report header `Scope: change CH-NNN`; report kind is `conformance` (plus `visual` if the change touched UI files and visual review is enabled). Fix tasks still use `--range review`.
- After §6, fill the change record's `## Review` section (Report path = `reviews/<kind>-<ts>.md`, Verdict = Converged / Not converged) and set its `**Status**: Reviewed`. This is the one change-record write the review role may make; nothing else in the record is edited.

### 9. Finish

1. Run the gate and report its exit:

   ```bash
   scripts/bash/check-review.sh --feature-dir "$FEATURE_DIR" --json
   ```
   ```powershell
   scripts\powershell\check-review.ps1 -FeatureDir $FEATURE_DIR -Json
   ```

   `0` pass / skipped / advisory · `1` unresolved CRITICAL (`OPEN` or `FIX-TASK`) · `3` no conformance report while required · `4` malformed report (fix the table you just wrote) · `5` usage error. Write the exit code into the report's Verdict block.
2. Summary to the user:

   ```text
   Review (<kind>, <initial|reverify>) — <feature>
     Report:      specs/<feature>/reviews/<kind>-<ts>.md
     Scorecard:   Completeness <PASS|FAIL> · Correctness <PASS|FAIL> · Coherence <PASS|FAIL>
     Findings:    CRITICAL <n> (open <n>) · WARNING <n> (open <n>) · SUGGESTION <n>
     Outcomes:    fix tasks T-1NN..T-1NN · accepted <n> · registry queued <n> · dismissed <n>
     Verdict:     Converged | Not converged
     check-review exit: <n>
     Next:        /atomicspec.implement in a NEW session (fix tasks), then /atomicspec.review --reverify
   ```

## Graceful degradation

| Missing input | Behavior |
|---------------|----------|
| `registry.yaml` | Use the defaults in §1; skip registry Coherence; note `no registry` |
| Acceptance criteria in `spec.md` | Skip AC coverage (§5.1); FR coverage still runs |
| `spec.md` entirely (change scope) | Completeness uses the change record (§8) |
| Design brief | Visual: review against `design/visual-direction.md` implementer rules; Coherence: skip brief checks |
| Inventory | Duplicate-purpose check falls back to grep / name and route similarity; note `no inventory` |
| `screens.md` | Visual routes derived from the diff |
| Phase 8.1 results | WARNING row; key links checked from code only |
| Browser automation | MANUAL visual report (§4.6) |
| `register-task` / `check-review` scripts | STOP for fix registration (never emulate); skip the gate and say so |
| Subagents | Apply the architect-reviewer / code-reviewer checklists yourself |

Every skip is written under **Inputs read** in the report — never silent.

## Optional: Claude Code hook (documented, never auto-installed)

Projects using Claude Code can make the review gate block a task from being marked complete while a CRITICAL finding is unresolved. Opt-in only — `/atomicspec.review` and the init scripts never write this. Add to `.claude/settings.json`:

```json
{
  "hooks": {
    "TaskCompleted": [
      {
        "hooks": [
          { "type": "command", "command": "bash scripts/bash/check-review.sh --hook" }
        ]
      }
    ]
  }
}
```

On Windows use `"command": "powershell -NoProfile -File scripts/powershell/check-review.ps1 -Hook"`. In `--hook` mode the script only blocks (exit 2, reason on stderr) when `index.md` says `**Phase**: Complete` and the feature fails the gate (an unresolved CRITICAL, a missing conformance report while `feature_review: required`, or a malformed report); in every other situation — including setup errors — it exits 0. Use `TaskCompleted` only — never a `Stop` hook (it would trap ordinary sessions).

## Forbidden

- Writing or editing application code, tests or config (the reviewer reports; fix tasks fix).
- Implementing a fix task in the same context that ran this review.
- Writing `registry.yaml` or `changelog.md` directly.
- Hand-numbering fix tasks or hand-writing lifecycle stamps.
- Editing a previous report's findings (use `--reverify`); only the Status column of the report that raised a finding is updated by §6.2–§6.4.
- Asking one question per finding (batch per severity).

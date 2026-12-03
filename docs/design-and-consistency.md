# Design & Consistency (v0.6)

AI agents working under Atomic Spec used to follow the spec phase by phase, but four things still went wrong in real projects:

1. **The UI worked but looked bad.** Nothing set a visual direction, and nothing looked at the result.
2. **Nothing checked the finished feature** against the spec, the registry, or the architecture. Drift was found by you, later.
3. **New pages duplicated old ones.** Nobody asked "does something already do this job?"
4. **AI sessions working outside the commands** (a quick bug fix, "add a button") had no rules and invented things.

v0.6 adds a mechanism for each. This page explains what you will see and how to configure it.

---

## 1. Visual direction (in `/atomicspec.plan`)

When a feature has a UI, Phase 0.8 now starts with **Visual Direction** (Step 3.5) before any library question. It runs once per project; later features get one question: *use the existing brief, extend it, or revise it?*

**Does this feature have a UI at all?** That is decided per feature, not per project. `/atomicspec.specify` reads your description (or PRD) and records `**UI Surface**: yes|no` with a one-line reason: a user seeing, opening, filling in or navigating something means yes; only endpoints, jobs, webhooks, CLI, migrations or integrations means no. It asks you one question only when the signals are mixed. A backend-only feature inside a web or mobile project is a `no`, so it gets no visual direction, no `screens.md`, no Design Slices and no Visual Review. `/atomicspec.plan` turns this into `**UI Feature**` (and infers it the same way for specs written before v0.6).

The interview is at most five prompts:

| Prompt | What you give |
|---|---|
| Existing source of truth | A design system, DESIGN.md, DTCG `tokens.json`, or Figma library. If you have one, it is imported and the rest only fills gaps. |
| Product context + constraints | Audience, the main screen's job, dense daily tool vs occasional visit, accessibility target, dark mode, locales, motion tolerance, brand assets. |
| Impression | 3–5 adjectives (calm, premium, technical, playful…) and 1–2 "must NOT feel like". |
| References | Any mix of: **your samples** (screenshots or URLs saved to `specs/_defaults/design-refs/`, each with a note on what to take from it), **AI competitor UI research** (uses the UI Benchmark from `/atomicspec.AnalyzeCompetitors` if you ran it, otherwise a short web pass), or **words only**. |
| Pick a direction | The AI proposes 2–3 directions — palette, type pairing, density, one signature element, and an ASCII wireframe of the main screen. You pick one or mix them. |

**Output**

- `specs/_defaults/design-brief.md` — DESIGN.md-compatible: binding tokens in the front matter, rationale and rules in the body (components and their states, Do's and Don'ts, visual acceptance criteria).
- `specs/_defaults/design-tokens.json` — the same tokens in W3C DTCG format, ready for Style Dictionary or a Tailwind `@theme` file.
- Registry keys under `ui_specs.visual_direction`, written through the normal Phase 0.9 sync.

Every UI task file then embeds a **Design Slice**: the token values it needs, the Do's and Don'ts (including a named list of AI-design clichés to avoid), and the states the component must handle. The implementer never has to open the brief.

**Legal guard.** References are for *patterns* — layout, navigation, density. Logos, illustrations, copy, an exact palette-plus-typeface pairing, or a pixel-close layout are never copied.

---

## 2. Visual Review (implement Phase 8.2)

After all tasks are done and integration checks pass, UI features get a visual review:

1. Screenshots of every screen in `screens.md` at the registry viewports (default 375 / 768 / 1280 px), in light and dark mode if enabled, including the empty, loading and error states.
2. **Scripted gates**: axe accessibility scan (WCAG A/AA — zero serious or critical issues), a token lint (no raw hex colors, raw px values or Tailwind arbitrary values in components), and no console errors.
3. **Critique** against the brief by a reviewer in a separate context, using a rubric (hierarchy, spacing rhythm, alignment, type scale, contrast, consistency with the chosen direction, clichés, usability heuristics, microcopy, state coverage).
4. Problems become fix tasks; the loop repeats up to `max_iterations` (default 2).
5. **You approve** with the screenshots in front of you.

Configure in `specs/_defaults/registry.yaml`:

```yaml
ui_specs:
  visual_review:
    enabled: null            # null = on only when Playwright / browser automation is available
    base_url: http://localhost:3000
    start_command: npm run dev
    viewports: [375, 768, 1280]
    themes: [light]
    max_iterations: 2
    token_lint: true
    a11y_gate: wcag2aa
    commit_screenshots: false
```

Without browser automation you get a manual checklist: the routes and states to open, and what to check.

---

## 3. Conformance Review (`/atomicspec.review`, implement Phase 8.3)

Once the tasks are done, a reviewer checks the feature **goal-backward**:

| Check | Question it answers |
|---|---|
| Completeness | Does every requirement (FR) and acceptance criterion in `spec.md` have code evidence (file and line) and a test or recorded manual check? |
| Correctness | Is everything that must exist actually wired up — no stubs, TODOs, unwired handlers, or mock data left in? |
| Coherence | Does the code follow the registry (architecture layers, data access, DTO rules, error handling, conventions), the plan's decisions and Reuse Decisions, the design brief, and the inventory (no duplicate purpose)? |

Each finding is **CRITICAL**, **WARNING** or **SUGGESTION**. You resolve them in one batched question per severity:

- **Fix** — an append-only fix task (`T-100`–`T-199`) is created with full embedded context. Implement runs it under normal Context Pinning, then the review re-verifies.
- **Accept deviation** — recorded in `traceability.md` under `## Accepted Deviations` with your name and date. This is the Directive 7 deviation record.
- **Update registry** — the decision moves into the registry through the Phase 9 sync, with a changelog entry.
- **Dismiss** — a false positive, with the reason recorded.

The feature cannot be marked complete while a CRITICAL finding is open: `scripts/bash/check-review.sh` (or `scripts/powershell/check-review.ps1`) enforces this.

**Why a separate context?** The implementer is only allowed to see its current task (Directive 3). The reviewer needs to see the spec and the plan. So the review always runs in a separate context — a reviewer subagent, or `/atomicspec.review` in a new session — and any fixes go back through new task files. A context that reviewed is not allowed to implement afterwards.

**Per-task review.** Each task also gets a quick check before its verification command (`review.per_task`):

- `light` (default) — the implementer checks its work against the task's embedded standards, and a mechanical check confirms it only touched the files the task lists. Anything extra is recorded under `## Review Flags` for the feature review.
- `independent` — a fresh reviewer per task. Roughly doubles token cost; worth it for risky tasks.
- `off` — verification command only.

**Optional hook (Claude Code).** To make the gate impossible to skip, add a `TaskCompleted` hook that runs `scripts/bash/check-review.sh --hook`. It blocks only when the feature dashboard says the feature is Complete. See `/atomicspec.review` for the snippet. It is never installed automatically.

---

## 4. Inventory and reuse checks

`/atomicspec.inventory` builds `specs/_inventory/inventory.yaml`: every page, route, component, endpoint, service, store and DTO, with **one sentence saying the job it does**. It also writes a short `codebase-map.md` (structure, architecture, conventions, integrations, concerns). Run it once on an existing codebase; after that, implement keeps it current by writing each task's `## Inventory Entries` to a per-feature fragment (`specs/_inventory/features/<feature>.yaml`), and `--refresh` compiles them.

The inventory is checked at every layer:

| Where | What it checks |
|---|---|
| `/atomicspec.specify` | Does this feature's purpose overlap something that exists? Extend / reuse / build new (with a reason) / replace. Recorded in spec.md `## Reuse & Overlap`. |
| `/atomicspec.plan` | Every new page, route, endpoint, component, service and DTO gets a row in `## Reuse Decisions`. No `New` without a justification. |
| Task files | A **Reuse Context** lists the existing pieces the task must use or extend. |
| Conformance Review | Duplicate purpose in the code. |
| `/atomicspec.cleanup` | Functional duplicates (same job, different place) and drift in ad-hoc changes. |

UI features also get **`screens.md`** — each screen's purpose, route, states, API touchpoints and access rules. `ui_specs.flow_fidelity` decides how much flow documentation is required (1 = screens + user flows + IA map, 2 = screens, 3 = spec only), and `check-prerequisites` blocks `/atomicspec.tasks` if a required file is missing.

---

## 5. Data contracts and state

New registry decisions, asked during `/atomicspec.clarify` and again in `/atomicspec.plan` if still open when contracts are designed:

| Key | Options |
|---|---|
| `code_patterns.dto_strategy` | `separate_dtos`, `shared_contract_types`, `generated_from_schema`, `entities_exposed` |
| `code_patterns.mapping_approach` | `manual_mappers`, `mapping_library`, `codegen`, `none` |
| `code_patterns.shared_types_location` | a path, e.g. `packages/contracts` |
| `code_patterns.validation_boundary` | `edge_only`, `edge_and_domain` |
| `frontend.state_architecture` | `server_cache_plus_local_ui`, `global_store`, `mixed` |

They are embedded in every relevant task and checked by the conformance review.

---

## 6. Work outside the commands

Every agent file (CLAUDE.md, AGENTS.md, GEMINI.md, …) now carries orientation block v3. Before touching code, any AI reads the registry, the inventory and the codebase map, and the design brief for UI work, then triages the request:

| Tier | When | What happens |
|---|---|---|
| 1 — Fast | ≤3 files, no new page/route/endpoint/component/dependency, no structural decision, no behavior change beyond fixing an obvious bug | Do it, follow the registry and brief, run the tests, add one line to `specs/_defaults/adhoc-log.md`. |
| 2 — Change | A bug with an unclear cause, or a behavior change inside an existing feature | `/atomicspec.change`: a change record with current, expected and **unchanged** behavior, the root cause, a reproduce-first test that must fail first, 2–5 tasks (`T-200`–`T-299`), then a scoped review. |
| 3 — Feature | A new page, route, endpoint or capability; a structural decision; a new dependency; cross-feature impact; or more than 3 files of new behavior | `/atomicspec.specify`. |

If a higher-tier trigger shows up mid-way, the AI stops and escalates. If the registry, inventory or brief don't answer a question, it asks you.

Outside a feature branch, `/atomicspec.change` uses a standing maintenance folder, `specs/_changes/`.

---

## 7. Test-first (opt-in)

Set `testing.approach: test_first` (asked once in Phase 0.85 when testing is enabled). `/atomicspec.tasks` then places a **red** test task immediately before each feature task. During implement, `scripts/bash/tdd-red-check.sh` runs the red task's command and requires it to **fail for the right reason**:

| Exit | Meaning |
|---|---|
| 0 | The test fails with a named failing test or assertion. RED evidence is written into the task's Completion Log. |
| 1 | The test already passes — it doesn't test the new behavior. Implement stops and asks you. |
| 2 | It failed for the wrong reason (command not found, compile error, nothing named failing). Fix the test setup. |

The paired **green** task must then make the same test pass.

---

## Turning things down

| To… | Set |
|---|---|
| Skip the feature review gate | `review.feature_review: advisory` (warn only) or `off` |
| Skip per-task review | `review.per_task: off` |
| Skip visual review | `ui_specs.visual_review.enabled: false` |
| Stop the orphan-file check blocking | run `check-traceability` with `--warn-only` / `-WarnOnly` |
| Require fewer flow documents | `ui_specs.flow_fidelity: 3` |

Features created before v0.6 are never blocked by the new gates.

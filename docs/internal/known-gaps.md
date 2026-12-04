# Atomic Spec — Known Gaps (Internal)

Tracked framework gaps that survived independent verification but do not block
the current release. Each entry cites the verification evidence and proposes a
resolution horizon. Entries move to `CHANGELOG.md` under "Fixed" when closed.

---

## G-001 — Station 05 four-deliverable enforcement gap

**Status**: Partially closed in v0.6.0 — path (1) "progressive enforcement" adopted via `ui_specs.flow_fidelity` (1 = screens + user flows + IA map, 2 = screens.md, 3 = spec only), produced by /plan Phase 1 and gated by `check-prerequisites`. API touchpoints are folded into `screens.md`. Remaining: none planned unless teams need a separate `API_Touchpoints.md`.
**Verified**: 2026-09-06 (parallel auditor + adversarial refuter, both HIGH confidence ~90%)
**Target resolution**: v0.5+ (not v0.4.x)

### Summary

`.specify/knowledge/stations/05-user-flows.md` §5.8 lists four deliverables it
says should exist for every feature that reaches the planning phase:

1. `IA_Navigation_Map.md`
2. `User_Flows.md`
3. `Screen_State_Inventory.md`
4. `API_Touchpoints.md`

Its §5.9 gate lists corresponding pass criteria ("screen inventory exists",
"API touchpoints list exists"). Nothing in the framework pipeline enforces
their creation as separate artifacts.

### Evidence

- `templates/spec-template.md` lines 66–81: the Station 05 STOP gate only
  checks the "Edge State Checklist" topics (RBAC, tenant, limit-hit, billing,
  empty/error/loading). It does not name the four deliverable files.
- `scripts/bash/check-prerequisites.sh` and
  `scripts/powershell/check-prerequisites.ps1`: zero file-existence checks
  for any of the four filenames. `create-new-feature.sh` scaffolds `spec.md`
  only.
- `templates/commands/{specify,plan,tasks,implement,clarify,analyze}.md`: zero
  references to the four filenames or to `Screen_State_Inventory` /
  `IA_Navigation_Map` / `API_Touchpoints` in any command-template prose.
- `templates/registry-template.yaml`: no registry keys that would cause any
  phase to demand these files.
- `src/specify_cli/__init__.py`: no enforcement of feature-internal artifacts.
- `.specify/subagents/ux/interaction-patterns.md` lines 21–108 contain
  templates for all four files, but the subagent is dispatched by dynamic
  semantic keyword matching (per project `CLAUDE.md`), not wired to Station 05.
  Its `description` targets implementation-time work, so it would not
  naturally fire during `/atomicspec.specify`.
- `templates/traceability-template.md:31`: has a "Stn 05 ✅ Pass" row header
  but this is a status marker, not a file-existence check.

The only requirement-shaped text is inside Station 05 talking about itself.
Nothing outside the station reads or enforces its gate.

### Impact

- Teams pass Station 05 by writing edge-state notes inline in
  `spec.md` User Scenarios.
- Downstream Station 06 (API contracts) and Station 08 (Auth/RBAC) inherit
  an implicit definition of screens and touchpoints instead of a written one,
  which erodes the traceability model's guarantees between spec and
  implementation.
- Consumers who read Station 05 and try to comply are met with a checklist
  that only checks *topics*, not the four *files* the station itself
  enumerates. This is self-inconsistent framework documentation.

### Why deferred (not fixed in v0.4)

- v0.4 scope is already at capacity with token-efficiency work (registry
  `efficiency` block, `select-model` CLI, `cost snapshot`, `efficiency report
  --advisory`, D7 + D8 amendments).
- Closing the gap well is a full feature, not a patch: `spec-template.md`
  gate revision + `check-prerequisites.{sh,ps1}` file-existence checks + a
  graceful-degradation flag so v0.3 consumer projects do not break mid-flight
  + subagent-dispatch prose in `specify.md` + `README` + `CHANGELOG` +
  consumer-migration guidance.
- Prior open governance question: is the four-deliverable requirement
  appropriate for MVP / solo-designer / no-designer teams? Station 05 §5.5.4
  ("Flow Fidelity Levels") already grades fidelity Level 1 → Level 3, which
  suggests progressive-disclosure was intended. Hard-gating on all four files
  at the specify phase would contradict that graded fidelity model.

### Proposed resolution direction

Two paths for the release that closes G-001:

1. **Progressive enforcement** — tie required deliverables to Station 05
   Fidelity Level (Level 1 = all four; Level 2 = flows + inventory; Level 3
   = flows only). Registry key `ux.fidelity_level` (values `1|2|3`, default
   `2`) governs which files `check-prerequisites` asserts.
2. **Rewrite Station 05** — remove the four-file expectation from §5.8 /
   §5.9 and formalize the current de-facto approach (edge-state notes in
   `spec.md` + implicit screen inventory from acceptance criteria + wiring
   tasks in T-037/T-039).

Path (1) preserves station intent and closes the gap cleanly. Path (2) is
lower-effort but concedes the loss of screen-level artifacts as first-class
traceability inputs.

Decision belongs to the maintainers; log this file when closed.

---

## G-002 — Testing never asked for web / mobile / desktop apps

**Status**: Closed in v0.5.0 (2026-09-15)
**Resolution**: Phase 0.85 Test Strategy Derivation + `registry.testing.enabled`
consent gate. See CHANGELOG `[0.5.0]`. Entry restored 2026-12-02 (it was
referenced from CHANGELOG and `docs/testing-derivation.md` but missing here).

---

## G-003 — No post-hoc `atomicspec registry update <key>` CLI

**Status**: Open
**Logged**: v0.5.0 planning (entry restored 2026-12-02)
**Target resolution**: unscheduled

Changing a Test Strategy (or any registry) decision after `/plan` currently
means hand-editing `plan.md` / `registry.yaml` and re-running
`/atomicspec.tasks`. A CLI that updates one key with provenance + a changelog
entry would make post-hoc changes auditable. Referenced from
`docs/testing-derivation.md` ("How do I change a derived default").

---

## G-004 — v0.5 subagent-authoring priority backlog

**Status**: Open (authoring backlog, not a defect)
**Verified**: 2026-09-15 (open-decisions expert + adversarial validation)
**Target resolution**: v0.6+ (post v0.5.0 tag)

### Summary

v0.5.0 ships with 12 testing subagents in `.specify/subagents/testing/`.
Stacks without derived support fall back to `MANUAL-CONFIGURE` (visible
marker in the Test Strategy table). Fill order below reflects two rounds
of expert review — original ranking from the open-decisions consultation,
refined by adversarial validation that opposed some rank calls and
surfaced missing candidates.

### Ranked authoring order

Reconciled top-14 (higher = author first):

1. **Web frontend JS/TS unit** — Vitest + React Testing Library, Jest.
   Biggest coverage gap; every React spec hits MANUAL-CONFIGURE. Mature
   APIs, cheap authoring.
2. **Node/TS backend unit** — Vitest-node / Jest-node. Node dominates
   AI-era startup backends; piggybacks on #1 tooling.
3. **Contract testing** — Pact, Schemathesis. Load-bearing for
   microservices; adversarial validation moved this up from #7 given
   the microservices-shaped consumer profile.
4. **Native iOS** — XCTest + Swift Testing. Restores symmetry with
   existing Android coverage (`kotest-mockk`, `adb-ui-verification`).
   Swift Testing GA in Xcode 16 → stable target.
5. **Web accessibility** — axe-core + Playwright a11y. EU EAA-driven
   demand; extends existing Playwright work.
6. **Mutation testing** — Stryker, PIT. Mutation score is the single
   strongest quality-of-test signal; adversarial validation moved this
   up from #11 for its outsized quality impact.
7. **Testcontainers** — cross-language integration testing (Postgres,
   Kafka, Redis in tests). Missing from original ranking; huge
   integration-test value.
8. **Vue unit** — Vue Test Utils. Distinct from Vitest/RTL (different
   testing-library adapter). Author separately per adversarial critique.
9. **Svelte unit** — Svelte Testing Library. Same reasoning as Vue.
10. **Angular unit** — TestBed. Same reasoning as Vue.
11. **.NET/C#** — xUnit + Moq. Stable APIs, enterprise segment. Ranked
    lower than in the original list because Atomic Spec is not
    enterprise-specific (README frames it as "stop your AI from
    vibe-coding" — prosumer / senior-dev, not enterprise).
12. **Ruby/Rails** — RSpec + FactoryBot. Stable and consensus-driven;
    shrinking but real audience.
13. **Desktop** — Electron (Spectron/WebDriverIO), Tauri (webdriver).
    Small segment; Tauri APIs still moving.
14. **Follow-up bucket** (order TBD by demand):
    - Visual regression (Chromatic, Percy) — SaaS coupling, moving
      target, expensive.
    - SAST/DAST (Semgrep, OWASP ZAP) — security-cross-cutting; Stations
      08 + 13 partially cover in prose.
    - Database migration testing — cross-cutting; language-specific.
    - Native macOS (XCTest for AppKit/SwiftUI).

### v0.5 target-date framing

> **Update 2026-12-02:** this framing is historical. v0.5.0 shipped on 2026-09-15 (v0.4.1 was folded forward), so the dates below no longer apply. The ranked authoring order above is still the live backlog for v0.6+.

External framing: **"Q1 2027"**. Do NOT publicly commit a specific
week/month. Rationale (from open-decisions expert):
- Release cadence is genuinely lengthening (v0.1→v0.2 24d, v0.2→v0.3
  35d, v0.3→v0.4 61d — trend, not noise)
- v0.4.1 scope is large (baseline record + orientation gate + advisor
  flip); v0.5 explicitly depends on v0.4.1 shipping first
- Realistic v0.5 window is mid-January to mid-February 2027 assuming
  v0.4.1 tags late October to mid-November
- v0.2.1 slipped, v0.3.1 was skipped entirely — the point-release track
  record proves that forcing a window causes slips

### Why not close now

v0.6 authoring is a backlog, not a v0.5 blocker. The framework ships
with `MANUAL-CONFIGURE` fallback for stacks it can't cover today. The
CHANGELOG "Honest disclosures" block already tells consumers about the
gap. This entry serves as the maintainer's own authoring backlog and
external-communication reference until subagents ship.

---

# v0.6 review findings (logged 2026-12-02)

Source: maintainer review of UI quality / consistency / onboarding, verified by
an independent adversarial subagent (claims C1–C23 + 10 additional findings).
Status values: **Open** → **In progress (v0.6)** → **Closed in vX.Y.Z**.

## G-005 — No visual direction for UI; nothing reviews the built UI

**Status**: Closed in v0.6.0 (unreleased — branch `feat/v0.6-design-consistency`, 2026-12-02)
**Resolution**: Phase 0.8 Step 3.5 Visual Direction (design brief + DTCG tokens, user samples / competitor UI research / theme / design-system import); `design/visual-direction` + `design/visual-reviewer` subagents; optional UI Benchmark in AnalyzeCompetitors; Design Slice embedded in UI tasks (D8); implement Phase 8.2 Visual Review (screenshots, axe, token lint, rubric, HITL sign-off). Enum-label bug fixed.
**Update 2026-12-03**: the UI gate is per feature, not per project. `/specify` step 0.e infers `**UI Surface**: yes|no` from the description/PRD (one question only if mixed); `/plan` derives `**UI Feature**` from it (or infers it from older specs). Before this, a backend-only feature in a web project inherited Platform = web and would have run Visual Direction.

- Phase 0.8 (`templates/commands/plan.md` ~L769–1445) asks only *technology*
  questions (UI library, token approach, state, forms, a11y/dark-mode toggles).
  It never asks for samples, screenshots, inspiration sites, a theme/mood, or
  competitor UIs. Brand/typography only reachable as free text (~L1367).
- `/atomicspec.AnalyzeCompetitors` benchmarks positioning/pricing/TTV, not UI,
  and is not fed into Phase 0.8.
- `registry.ui_specs` has no visual-direction fields.
- Web has one generic 47-line `frontend/ui-ux-designer.md`; mobile has
  `mobile/03-ux-ui/` (11 files incl. `visual-design-system.md`).
- No step reviews the rendered UI (screenshots exist only inside testing
  subagents, never mandated).
- **Bug**: Phase 0.8 writes values that violate the registry enums —
  `ui_specs.design_tokens` (choice labels vs `figma|css-variables|…`),
  `design_token_source` (label vs file path), `accessibility` (Yes/No vs
  `wcag-aa|…`), `animations` (Yes/No vs library), and key `landscape` vs
  registry `landscape_support`.

## G-006 — No conformance review of code against registry / spec / architecture

**Status**: Closed in v0.6.0 (unreleased — branch `feat/v0.6-design-consistency`, 2026-12-02)
**Resolution**: `/atomicspec.review` + implement 8.3 Conformance Review in a separate context (D3 exit-phase carve-outs); per-task Task Review (§4.4.1, light/independent/off) with a mechanical boundary check; findings → fix task (T-100–T-199 via `register-task`) / Accepted Deviation / registry update / dismiss; `check-review` script gate (+ opt-in TaskCompleted hook); review subagents wired; plan-template wording fixed.

- Per task only the Verification Command is mechanically gated
  (`implement.md` §4.4). Embedded Gate Criteria + Completion Log are
  self-attested.
- `implement.md` §1.5 says registry deviations without a DEVIATION block
  should be "flagged for review" — no mechanism, reviewer, or outcome.
- After all tasks: wiring/build checks (§8.1), self-reported acceptance
  criteria (§8.2), registry sync that only *proposes registry updates* (§9),
  orphan-file check (§10). Nothing compares code to `architecture.*`,
  `code_patterns.*`, or spec acceptance criteria.
- `.specify/subagents/review/{architect-reviewer,code-reviewer}.md` exist but
  no command invokes them. `plan-template.md` says Component Standards are
  "Enforced during code review" — no code-review phase exists.
- The constitution's D7 deviation protocol (ask → DEVIATION block) is not
  wired into post-implementation phases.

## G-007 — Rule / doc hygiene contradictions

**Status**: Closed in v0.6.0 (unreleased — branch `feat/v0.6-design-consistency`, 2026-12-02)
**Resolution**: Registry read rule unified (read-only reference; D3 clarified); stale v0.4.1 targets rewritten; test-first claim corrected; `check-traceability` enforces by default (`--warn-only` escape), JSON-mode exit fixed, spaced paths fixed. Directive 4 content evaluation remains structural — partially mitigated by the conformance review.

- `implement.md` disagrees with itself on reading `registry.yaml` during
  tasks: L27 table + §1.5 allow it; §8.1 (~L595) and §9 preamble (~L894)
  forbid it; constitution D3 lists only index/task/traceability.
- Stale "targets v0.4.1" text in `templates/agent-file-template.md`,
  `memory/constitution.md` (~L344), `implement.md` (~L181), project
  `CLAUDE.md` — v0.4.1 was folded forward.
- `atomic-traceability-model.md` (~L264–294) claims "the implementation
  template enforces test-first development" — no template does.
- `check-traceability.{sh,ps1}` still warn-only; "default-enforce in v0.2.1"
  never happened.
- Directive 4 gates in `check-prerequisites` are structural only (station
  file exists / plan fields non-placeholder); no station content criteria are
  evaluated. Partially mitigated by G-006 conformance review.

## G-008 — No reuse check, no duplicate-page detection, no project inventory

**Status**: Closed in v0.6.0 (unreleased — branch `feat/v0.6-design-consistency`, 2026-12-02)
**Resolution**: Inventory (`/atomicspec.inventory`, per-feature fragments), reuse checks in specify / plan (`## Reuse Decisions`) / tasks (Reuse Context) / review / cleanup (functional duplicates), `screens.md` gated by `ui_specs.flow_fidelity` (closes the inventory half of G-001). — supersedes the inventory half of G-001

- No phase scans existing pages/components/routes/services before specifying,
  planning or building (`specify.md` only checks branch-name collisions).
- `/atomicspec.cleanup` finds *unused* code, not functional duplicates.
- `/atomicspec.analyze` finds duplicate *requirements*, artifacts only.
- No project-level map of what exists and what each page is for; feature
  knowledge is scattered across `specs/NNN-*/`.

## G-009 — No protocol for AI work outside the /atomicspec.* commands

**Status**: Closed in v0.6.0 (unreleased — branch `feat/v0.6-design-consistency`, 2026-12-02)
**Resolution**: Orientation block v3 with Tier 1 Fast / Tier 2 `/atomicspec.change` / Tier 3 `/atomicspec.specify` triage and read-first list; `adhoc-log.md`; `## Project Map` in generated agent files. Enforcement beyond check-traceability is by instruction.

- Agent file = stack + structure + last 3 features + orientation block.
  Nothing tells an agent doing a bug fix / "add a button" how to classify the
  request, what to read first, or to route new features through `/specify`.
- `inject-orientation` only runs when a command calls `check-prerequisites`.

## G-010 — No DTO / data-contract strategy; no app-state architecture rules

**Status**: Closed in v0.6.0 (unreleased — branch `feat/v0.6-design-consistency`, 2026-12-02)
**Resolution**: Registry `code_patterns.{dto_strategy,mapping_approach,shared_types_location,validation_boundary}` + `frontend.state_architecture`, asked via clarify lurkers / plan, embedded in tasks, checked by review.

- Registry has no field for DTO strategy, mapping approach, or shared-types
  location (`code_patterns` covers data_access, DI, errors, async, validation,
  null handling). Per-feature `contracts/` + `data-model.md` exist (plan
  Phase 1) and Station 06 recommends contract-first, but nothing is pinned
  project-wide.
- Web state management is a library choice only — no server-vs-client-state
  rules.

## G-011 — Test-first (TDD) not supported

**Status**: Closed in v0.6.0 (unreleased — branch `feat/v0.6-design-consistency`, 2026-12-02)
**Resolution**: `testing.approach: test_first` → red/green task pairs; `tdd-red-check` script proves RED for the right reason before the green task.

- Unit/integration test tasks are interleaved per user story (v0.5), but no
  rule makes a test exist or fail before the code. No red-green step in
  `implement.md`. TDD exists only as a commented-out constitution example.

## G-012 — Site: liquid-glass refraction dropped for performance (logged 2026-12-04)

**Status:** decided (website only, no framework impact).

An SVG-refraction "liquid glass" hero and top bar (`backdrop-filter: url(#…)`)
lagged on an integrated-GPU laptop, and badly without GPU acceleration, even
with a frame-pacing fallback. The site now uses a static glass look: no
backdrop filters anywhere on the homepage, static atom and colour fields, a
fixed rim light, and only three small compositor-animated electrons. Measured
headed at 1440x900 DPR 2: 138-145 fps idle, scrolling and pointer, with and
without GPU acceleration. If refraction is revisited, it needs a WebGL
approach behind a strict capability check (see the Stage 2 idea).

# Changelog

<!-- markdownlint-disable MD024 -->

> **Note**: Versions 0.0.1–0.0.22 are the upstream changelog from [github/spec-kit](https://github.com/github/spec-kit), the project this fork is based on. Issue links below reference the upstream repository. Atomic Spec versioning begins at 0.1.0.

All notable changes to the Specify CLI and templates are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.6.0] - Unreleased

> **v0.6 theme — design & consistency.** Close the gaps a maintainer review found (and an independent adversarial reviewer verified): AI-built UIs looked bad because nothing set a visual direction or looked at the result; nothing checked finished code against the spec, registry, or architecture; nothing stopped a new page from duplicating an existing one; AI sessions working outside the commands had no rules; DTO/state decisions were never pinned; and "test-first" was claimed but not supported. Designed after a survey of Spec Kit, Kiro, OpenSpec, BMAD, GSD, Agent OS, cc-sdd, Traycer, Cursor Bugbot, Copilot and Claude Code, and of AI UI tools (v0, Lovable, Bolt, Figma Make, Google Stitch, Magic Patterns), then revised after an expert architecture review. Closes G-005 – G-011 and the inventory half of G-001 in `docs/internal/known-gaps.md`. Nine directives stays nine: D3, D7 and D8 are amended in place.

### Added

- **Visual Direction (Phase 0.8 Step 3.5, HITL)** — `/atomicspec.plan` now sets a project visual direction before any UI tech question, for every platform branch. Routes: import an existing design system / DESIGN.md / DTCG tokens / Figma; your own samples (screenshots or URLs, each annotated with what to take from it); AI competitor UI research; or a theme described in words. The AI proposes 2–3 directions (palette, type pairing, density, one signature element, ASCII wireframe) and you pick or mix. Output: `specs/_defaults/design-brief.md` (DESIGN.md-compatible, from new `templates/design-brief-template.md`) + `specs/_defaults/design-tokens.json` (W3C DTCG 2025.10). ≤5 prompts; one question when a brief already exists. Legal guard: borrow patterns, never logos/copy/exact palette+type pairings.
- **UI Surface detection (per feature)** — `/atomicspec.specify` infers from the description/PRD whether *this feature* has anything a user sees and records `**UI Surface**: yes|no — <evidence>` in the spec header (one question only when signals are mixed). `/atomicspec.plan` derives `**UI Feature**` from it (or infers it from spec.md for older specs). The project platform alone never makes a feature a UI feature, so backend-only features in a web/mobile project skip Visual Direction, `screens.md`, Design Slices and Visual Review.
- **Design subagents** — `.specify/subagents/design/visual-direction.md` (interview, brief authoring, 12 implementer UI rules incl. a named list of AI-design clichés to avoid) and `design/visual-reviewer.md` (screenshot + rubric critique).
- **UI Benchmark in `/atomicspec.AnalyzeCompetitors`** (optional) — per-competitor UI patterns + a `## UI Patterns Summary` table that Visual Direction can consume.
- **Visual Review (implement Phase 8.2, UI features)** — screenshots of every route in `screens.md` at the registry viewports/themes incl. empty/loading/error states; deterministic gates (axe WCAG A/AA, token lint for raw hex/px/Tailwind arbitrary values, console errors); rubric critique against the brief in a separate context; fix tasks; human sign-off. Falls back to a manual checklist without browser automation.
- **Conformance Review — new `/atomicspec.review` command (implement Phase 8.3)** — goal-backward check of the finished feature: Completeness (every FR and acceptance criterion has code evidence), Correctness (stubs, TODOs, unwired handlers, mock data), Coherence (registry architecture / code patterns / DTO rules / conventions, plan decisions, design brief, inventory duplicates, review flags). Runs only in a separate context (reviewer subagent or a fresh session) so the implementer stays pinned. Findings are CRITICAL / WARNING / SUGGESTION; each one is resolved by you as Fix (append-only fix task T-100–T-199), Accept deviation (recorded in `traceability.md ## Accepted Deviations` — the Directive 7 DEVIATION protocol, finally wired), Update registry, or Dismiss. `--reverify` loops until converged.
- **Per-task review (implement §4.4)** — `review.per_task: light` (default: self-check against the task's embedded context + a mechanical check that the task only touched the files it lists; extras recorded under `## Review Flags`) or `independent` (fresh-context reviewer per task).
- **Scripted gates** — `scripts/{bash,powershell}/check-review` (blocks feature completion while a CRITICAL finding is open; `--hook` mode for an opt-in Claude Code `TaskCompleted` hook), `tdd-red-check` (proves a test fails for the right reason before the code exists — exit 2 for "command not found"/compile errors, so a broken test can't pass as RED), `register-task` (the single append-only way to add review/change tasks: next free ID, lifecycle stamps, traceability + index rows).
- **Project inventory — new `/atomicspec.inventory` command** — `specs/_inventory/inventory.yaml` lists pages, routes, components, endpoints, services, stores and DTOs with the one job each does, plus `codebase-map.md`. Brownfield bootstrap, `--refresh`, `--check`. Implement writes each task's `## Inventory Entries` to a per-feature fragment (`specs/_inventory/features/<feature>.yaml`) so parallel branches don't conflict.
- **Reuse checks at every layer** — `/specify` purpose-level overlap scan (`## Reuse & Overlap` in spec.md), `/plan` per-artifact `## Reuse Decisions` (no `New` without justification), task `Reuse Context`, review duplicate-purpose check, `/cleanup` functional-duplicates detection and ad-hoc-log drift sweep, `/analyze` presence checks.
- **Screen/State Inventory** — UI features get `screens.md` (each screen's purpose, route, states, API touchpoints, RBAC); `ui_specs.flow_fidelity` (1–3) decides whether user flows and an IA map are also required. `check-prerequisites` enforces it per feature via plan.md `**UI Feature**` / `**Flow Fidelity**` (closes the inventory half of G-001).
- **Work outside the commands — orientation block v3 + new `/atomicspec.change` command** — the agent file now tells any AI what to read first (registry, inventory, design brief) and how to triage: Tier 1 Fast (≤3 files, no new page/route/endpoint/dependency/structural decision → do it, log one line in `specs/_defaults/adhoc-log.md`), Tier 2 Change (`/atomicspec.change`: current / expected / **unchanged** behavior, root cause, reproduce-first test, 2–5 tasks T-200–T-299, scoped review), Tier 3 Feature (`/atomicspec.specify`). Generated agent files gain a `## Project Map` section.
- **Data contracts & state architecture** — registry `code_patterns.dto_strategy`, `mapping_approach`, `shared_types_location`, `validation_boundary`, `frontend.state_architecture`; asked as clarify lurkers, required by plan Phase 1 when generating contracts, embedded in tasks, checked by review.
- **Opt-in test-first** — `testing.approach: test_first` pairs a red test task before each feature task inside the same user-story slot; implement proves RED with `tdd-red-check` before the green task runs.
- **Template-integrity test suite** (`tests/test_v06_template_integrity.py`) — registry keys, every lurker field exists in the registry, command lists in sync across CLI/init scripts, orientation block identical in all agent files, constitution mirrored to the site, bash/PowerShell parity, LF line endings.

### Changed

- **Directive 3** — new "Exit-phase carve-outs (v0.6+)" table stating exactly what Visual Review, Conformance Review, Registry Sync and Reverse-Traceability may read and write; a context that used a carve-out may not implement tasks. Clarified that `registry.yaml` is a read-only reference during implementation (the task's embedded standards win; a disagreement is stop-and-ask) — `implement.md` previously contradicted itself in four places.
- **Directive 7** — scope list adds data contracts / state architecture, visual direction, and reuse-vs-re-create.
- **Directive 8** — new Embedded Context rows: Design Slice, Reuse Context, TDD Phase; new graceful-degradation rows for a missing brief or inventory.
- **`check-traceability` now enforces by default** (orphans exit 1, also with `--json`). It shipped warn-only in v0.2.0 with a promised v0.2.1 flip that never released. `--warn-only` / `-WarnOnly` restores the old behavior. Ad-hoc-log and change-record files count as mapped.
- **Task files** — `**Task Target**` now means the task kind (feature, wiring, unit_test, …, review_fix, change); the old platform meaning moved to `**Target Layer**`. Wiring/verify-depth detection uses the field instead of hard-coded T-037/057/077 (numbering kept as a legacy fallback). New `**TDD Phase**`, `## Inventory Entries`.
- **Implement phase order** — 8.1 Integration → 8.2 Visual Review → 8.3 Conformance Review → 8.4 Final Verification (runs `check-review`) → 9 Registry Sync → 10 Reverse-Traceability.
- **Registry schema v7** — new `review:` block and the keys above. All new keys default to null / conservative values; missing keys keep pre-v0.6 behavior.

### Fixed

- Phase 0.8 wrote option labels into registry fields with fixed enums (`ui_specs.design_tokens`, `design_token_source`, `accessibility`, `animations`) and wrote `landscape` instead of `landscape_support`.
- `atomic-traceability-model.md` (and its site copy) claimed "the implementation template enforces test-first development" — it did not. Rewritten to describe the v0.6 opt-in honestly.
- `plan-template.md` said Component Standards were "Enforced during code review", but no review phase existed. It now points to the conformance review.
- Stale "targets v0.4.1" text in templates, constitution, CLI help, README and site (v0.4.1 was folded forward).
- `check-traceability --json` never exited non-zero, even in enforce mode.

### Honest disclosures (v0.6.0)

- **Reviews are LLM judgement plus a few scripted gates.** `check-review`, `tdd-red-check`, `check-traceability` and the `screens.md` gate are real scripts. Whether a finding is correct, and whether the UI looks good, is decided by a reviewer model and then by you. Human sign-off stays mandatory.
- **Visual Review needs a running app.** Without Playwright / browser automation it produces a manual checklist instead of screenshots.
- **More tokens.** A full Visual Direction interview is ≤5 prompts; the conformance review is one extra pass per feature; `review.per_task: independent` roughly doubles per-task cost (off by default). Set `review.feature_review: advisory` or `off` to trade safety for speed.
- **The Directive 9 orientation runtime gate is still deferred** to a later release.

### Migration notes

Backwards compatible for in-flight work: features without `## Reviews` in their `traceability.md` are never blocked by `check-review`; features without `**UI Feature**` / `**Flow Fidelity**` in plan.md are never blocked by the `screens.md` gate. The one default that changes behavior is `check-traceability` enforcing; pass `--warn-only` while cleaning up older orphans. Existing registries keep working; new keys are asked as they become relevant. Agent files are upgraded to orientation block v3 automatically by `inject-orientation` on the next command run.

---

## [0.5.0] - 2026-09-15

> **v0.5 theme**: close the "testing is always Later" gap in AI-driven development. Every /clarify session for a web / mobile / desktop feature now asks one yes/no question — *"Do you want automated tests for this feature?"* — with app-specific rationale explaining why tests would save time. If yes, a new /plan sub-phase (Phase 0.85) derives per-layer Test Strategy autonomously from the pinned tech stack, presents a 7-column table for row-by-row HITL approval, and hands the resulting per-task slice to /tasks for Directive 8 embedding. Zero derivation tokens spent without recorded consent. Consumers who answer No never get re-asked. Feature closes G-002 in `docs/internal/known-gaps.md`.
>
> **Cadence note — v0.4.1 folded forward.** v0.4.1 was originally scoped to ship first with three carry-overs from v0.4.0: the runtime orientation-evidence enforcement gate (`check-prerequisites --check-orientation`), the per-feature `baseline record` command on Claude Code's hook API + Anthropic Console CSV import, and the `advisor_enabled: true` default flip behind the v0.4.1 evidence bar. v0.5.0 landed ahead of that release; the three v0.4.1 features are now deferred to a follow-up point release (v0.5.1 or v0.6.0 depending on scope). This is the second time the track record shows a point release folding forward (v0.3.1 was skipped between v0.3.0 and v0.4.0). Advisor default remains `false` until the evidence bar in v0.4 §8 is met.

### Added

- **`registry.testing.enabled` field (v0.5+)** — new primary field in `templates/registry-template.yaml`'s existing `testing:` block. Values: `null | true | false | "later"`. Controls whether Phase 0.85 runs. Provenance tracked in `_provenance.testing.enabled` (`human | accepted_recommendation | migrated_v0.5`). Value coercion is enforced at the gate — string `"yes"`/`"true"`/`"1"` triggers a hard warning and the value is coerced to null (which then routes through Phase 0.85 branches #4/#5 by session mode — interactive re-prompt vs non-interactive silent skip). The 6 existing testing fields (`unit_framework` etc.) become **derivation outputs** — populated by Phase 0.85 from the tech stack, never asked at /clarify.
- **`registry.lifecycle.intent` field (v0.5+)** — new field extending the existing `lifecycle:` block. Values: `production | prototype | throwaway | null`. When `production`, `suppress_when` anti-keywords are bypassed unconditionally — a "spike" or "prototype" keyword in a production spec cannot silently suppress the testing question. Framework-level setting, no HITL gate required.
- **`suppress_when` trigger-schema field (v0.5+)** — new optional predicate on triggers in `.specify/knowledge/triggers.yaml`. Structure: `{ anti_keywords: [...], lifecycle_override: production }`. Semantics: soft-warning + `AskUserQuestion` (never silent skip) when the spec matches any anti-keyword AND `lifecycle.intent != production`. Introduced to close the "payment-spike" footgun. Documented in the file's header comment block.
- **`testing.enabled` architectural lurker (v0.5+)** — added to `web_with_api`, `mobile`, and `desktop` packs in `.specify/knowledge/architectural-lurkers.yaml`. `tier: must` (fires in Lite mode, displaces one existing pack must in priority order — accepted trade). Rationale interpolates per-app-type ("Web apps ship to real users — regression cost outpaces test authoring cost within 2 sprints" / "App store review cycles amplify regression cost" / "Desktop update rollouts are slow — bugs live in the wild for weeks"). The `library:` pack is unchanged (libraries already require `testing.unit_framework` since v0.2).
- **`testing` trigger (v0.5+)** — new keyword-fired trigger in `.specify/knowledge/triggers.yaml`. Fires on `test`, `TDD`, `coverage`, `regression`, `QA`, `CI`, `flake`, `quality gate`, `reliability SLO`, `P0 bug`. Backs up the architectural-lurker path for library projects and any spec whose text signals testing concern.
- **Phase 0 Testing-Consent Migration hook (v0.5+)** — added to `templates/commands/plan.md` alongside the existing `interview_completed` genesis check. Fires ONLY when `testing.enabled` key is absent (v0.4-shaped registry). Interactive session: one-time `AskUserQuestion` with Recommended: Yes, writes `_provenance: migrated_v0.5` on Yes / `_provenance: human` + `testing.enabled: false` on No. On No: never re-asks (key presence, even at `false`, suppresses re-prompt). Non-interactive session: skips silently with logged reason. Placement is deliberately at Phase 0 (not Phase 0.5) — Phase 0.5 already fires 4 `AskUserQuestion` calls; stacking a 5th mid-flow risks question-collision UX regression.
- **Phase 0.85 — Test Strategy Derivation (HITL #3.5, v0.5+)** — new /plan sub-phase in `templates/commands/plan.md` between Phase 0.8 (Frontend/UI) and Phase 0.9 (Registry Sync). Six-branch consent gate: `enabled: true` + human/accepted_recommendation → derive; `enabled: true` + migrated_v0.5 or absent-provenance → inline confirm; `enabled: null` interactive → inline consent ask; `enabled: null` non-interactive → skip logged; `enabled: false | "later"` → skip silent. Derivation reads tech-stack fields already pinned via Phase 0.5-0.8, matches testing subagents by semantic keyword, consults Station 12 test pyramid, emits a 7-column Test Strategy table into `plan.md`. HITL variant copies Phase 0.7's per-warning pattern — one `AskUserQuestion` per Test Strategy row (options: Accept / Change tool / Change coverage / Drop this layer). Never coarse approve/reject.
- **`## Test Strategy` section in `templates/plan-template.md`** — placed between Tech Stack Validation and Frontend/UI Specifications sections. 7-col table (`Layer | Test Type | Tool | Coverage | Task-Range Slot | Subagent / Source | Rationale`), consent-status header, approval fields matching Tech Stack Approval style.
- **Test Strategy Slice extraction + embedding in `templates/commands/tasks.md`** — new Step 1c loads plan.md's `## Test Strategy` for test-writing tasks (Task Target ∈ {unit_test, integration_test, e2e_test}). New `### Test Strategy Slice` block in the task-file template embeds the matched row (Layer, Test Type, Tool, Coverage, Subagent, Rationale) — implementer respects D3 Context Pinning without ever reading plan.md.
- **12 testing subagents** imported from user's local library into `.specify/subagents/testing/`:
  - **8 SAFE** (frontmatter normalization only): `python/pytest-patterns.md` (backend), `kotlin/kotest-mockk.md` (mobile), `rust/cargo-testing.md` (universal), `go/go-testing.md` (backend), `cpp/googletest.md` (universal), `python/django-tdd.md` (backend), `java/springboot-tdd.md` (backend), `php/laravel-tdd.md` (backend).
  - **4 NEEDS-EDIT** (content sanitized on import): `web/playwright-webapp.md` ([web, backend] — /tmp paths + ❌/✅ emoji + broken helper-script refs stripped), `web/playwright-e2e.md` ([web, backend] — companion-runtime sections + `plugin:` YAML block + `📸` emoji + demo creds stripped), `android/adb-ui-verification.md` (mobile — 🛠🚀💡 emojis stripped), `cross-cutting/k6-load.md` (universal — typos fixed + cross-refs + demo creds stripped).
  - **New `## Testing` category in `.specify/subagents/_index.md`** — registers all 12 with `| Agent | File | Platform | Use When |` table + Folder Structure tree entry.
- **`docs/testing-derivation.md`** (new) — user-facing guide: how to opt in, what the Test Strategy table means, how to override derived defaults per row, roadmap for MANUAL-CONFIGURE stacks (iOS, desktop, web frontend JS/TS unit, accessibility).

### Changed

- **Directive 8 (Self-Contained Tasks) — companion row** added to the Embedded Context table: *"Test Strategy Slice (v0.5+) — Extracted from `plan.md` `## Test Strategy` table by `/tasks`, sliced per task. Required for test-writing tasks (Task Target ∈ {unit_test, integration_test, e2e_test}); optional embed for feature tasks with test-adjacency."* Row lands immediately below the v0.4 Efficiency Tier Hint row.
- **Directive 6 (HITL Checkpoints) — extended-scope rationale clarification** added to the directive body. One paragraph: *"Extended scope (v0.5+): Derivation checkpoints for tech-stack subdomains — testing (Phase 0.85), observability (Phase 0.86, reserved), etc. — inherit this directive's HITL contract. They do not replace or expand the 4-checkpoint floor; they compose alongside it under the same rules."* Not a directive amendment — a clarification for discoverability. No renumbering.
- **Constitution mirror** — `site/src/content/docs/prime-directives.mdx` updated in lockstep with `memory/constitution.md`. Same commit, same wording.

### Honest disclosures (v0.5.0)

- **Consent is a hard gate.** Zero derivation tokens spent without `testing.enabled: true` recorded in the registry with a valid provenance (`human`, `accepted_recommendation`, or `migrated_v0.5` after confirm). Users who say No are never re-asked; the key presence at `false` suppresses re-prompt on every subsequent run.
- **Subagent coverage is incomplete on purpose.** Twelve testing subagents ship with v0.5 — mostly backend + mobile + language-native. **Stacks without derived support fall back to `MANUAL-CONFIGURE`** (visible marker in the Test Strategy table, never silent): native iOS (XCTest), Electron/Tauri desktop, web frontend JS/TS unit (Vitest/Jest/RTL — Playwright is covered), web accessibility (axe/screen-reader), API security, Ruby/Rails, Node/TS backend unit (Playwright-only), .NET/C#, Vue/Svelte/Angular frontend unit, contract testing, visual regression, mutation testing. Users on those stacks see the fallback marker and configure manually. Iterated in v0.6+.
- **The `library` pack is intentionally unchanged.** Libraries have required `testing.unit_framework` since v0.2 (line 288 of `architectural-lurkers.yaml`); no new testing.enabled question there. If a library user answers Yes to that existing prompt, Phase 0.85 still derives — just with `unit_framework` pre-pinned instead of derived.
- **`suppress_when` is soft-warning + confirm, never silent skip.** A spec containing "spike" or "prototype" triggers `AskUserQuestion` ("This spec mentions 'spike' — skip testing setup? [Y/N]") rather than silently omitting the question. `lifecycle.intent: production` bypasses the suppression check unconditionally, closing the "payment-spike" footgun.
- **Reserved task-range slots may collide.** Cross-cutting tests target T-080-089 and E2E tests target T-090-099 (per `tasks.md` reservations at lines 146-147). If a feature already uses those slots for non-test work, `/atomicspec.tasks` probes for collision and falls back to append-at-tail — no overwrite.
- **No new Directive.** v0.5 amends D8 in-place (new row) and clarifies D6 (extended-scope note). Nine directives stays nine. Follows the v0.2 / v0.4 in-place-amendment precedent.

### Migration notes

**Fully backwards compatible.** Consumer projects on v0.4.x upgrade to v0.5.0 with **no behavior change** unless the user opts in at the migration prompt:

1. Existing `registry.yaml` files without `testing.enabled` key continue to work. First `/atomicspec.plan` run under v0.5 fires the Phase 0 Testing-Consent Migration hook exactly once, with Recommended: Yes and app-specific rationale.
2. On **Yes**: writes `testing.enabled: true` with `_provenance: migrated_v0.5`. Phase 0.85 fires branch #2 (inline confirm-migration) to upgrade provenance to `human` before deriving.
3. On **No**: writes `testing.enabled: false` with `_provenance: human`. Phase 0.85 skips silently on every subsequent run. Never re-asks. Log entry appears in `specs/_defaults/changelog.md`.
4. Non-interactive session (`--no-review` or no TTY): skips migration silently. Phase 0.85 later hits branch #5 (null in non-interactive) and skips derivation. No infinite loop, no silent burn.
5. Existing `testing.*` fields (v0.4 shape) with non-null values: Phase 0.85 treats registry as `enabled: true` with `_provenance: migrated_v0.5`, confirms via HITL before deriving remaining fields. Pinned values win.
6. Contract test: v0.5-migrated consumer that answered No produces byte-identical v0.4.1 output on subsequent runs.

Consumers wanting to opt in immediately without waiting for the migration prompt:
1. Edit `specs/_defaults/registry.yaml`: set `testing.enabled: true` and `_provenance.testing.enabled: human`.
2. Run `/atomicspec.plan` — Phase 0.85 fires branch #1 directly.

## [0.4.0] - 2026-08-21

> **v0.4 theme**: introduce advisory model-tier routing so consumer projects can split coordinator-role turns (Phase 0 orientation, gate checks, stamp writes) from implementer-role turns (code generation, verification loop) and HITL turns (Directive 6 checkpoints) onto different model tiers — Haiku / Sonnet / Opus by default on Anthropic, arbitrary strings for other providers. Shipped **advisor-off by default**: consumer projects on v0.3 see byte-for-byte identical behavior after upgrade. Per-feature measurement primitive lands in v0.4.1; v0.4 ships the config surface + lightweight advisory reporting so the tier map is exercisable and the promotion evidence bar is buildable. Follows the v0.3.0 "surface-first, enforcement-second" pattern for Directive 9 — with an honest correction: v0.3.1 was never released, so the runtime gate (`check-prerequisites --check-orientation`) originally scoped there now targets v0.4.1 alongside `baseline record`.

### Added

- **Registry `efficiency:` block (v0.4+)** — new top-level in `templates/registry-template.yaml`. Fields: `model_tiers.coordinator` (default `claude-haiku-4-5`), `model_tiers.implementer` (default `claude-sonnet-4-6`), `model_tiers.hitl` (default `claude-opus-4-7`), `advisor_enabled` (default `false`), `snapshot_recorded` (default `null`). Registry schema bump **5 → 6**. Governed by Directive 7 — every field is amended via the standard `/atomicspec.registry` HITL flow.
- **`atomicspec select-model --phase <coordinator|implementer|hitl>`** — machine-readable CLI subcommand for command templates. Prints the configured model on stdout, or empty on `advisor_enabled: false` / missing block / unset tier. Exit code always 0 so bash/PowerShell callers can `MODEL=$(atomicspec select-model ...)` and branch on `[ -n "$MODEL" ]` cleanly.
- **`atomicspec cost snapshot`** — single-number cost snapshot recorder. Writes `.specify/efficiency-snapshots/<date>-<scope>.md` with YAML frontmatter (amount, provider, source, feature, tokens, note). Any provider. Atomic-write pattern (`.tmp` → rename). Advisory only — not per-turn measurement.
- **`atomicspec efficiency report --advisory`** — prints tier resolution table + recent snapshots. Header labeled "advisory only" verbatim so it never reads as authoritative billing evidence. Silent no-op when no snapshots exist.
- **Phase 1 Prelude — Efficiency Hint** — advisory prose block added to `templates/commands/specify.md`, `plan.md`, `tasks.md`, and `implement.md` at their Phase 0 anchors. Invokes `atomicspec select-model` and records the resolved model in orientation evidence. Does not affect gate criteria, Directive 3 pinning, or downstream steps. Advisory-only surface; naming is deliberately "Phase 1 Prelude," never "Phase 0.5."
- **`## Efficiency` H2 block** — added to `implement.md` §0.6's per-run orientation-evidence template. Every Phase 0 run now records `advisor_enabled`, tier map source, and resolved models per phase. `atomicspec efficiency report --advisory` reads these files.
- **`src/specify_cli/_registry.py`** (new module) — `load_registry()` + `resolve_tier()` helpers using `yaml.safe_load` exclusively. Graceful degradation: missing file, missing block, malformed YAML never raise. `TierResolution` dataclass returns a `reason` diagnostic (`resolved` / `advisor-disabled` / `efficiency-block-missing` / `tier-unset` / ...) for report rendering.
- **`pyyaml>=6.0,<7`** — first YAML lib in the Python CLI. `safe_load`-only by design; every 2024–2026 PyYAML CVE is a `yaml.load()` deserialization attack, and `safe_load` is immune. Matches the upstream `github/spec-kit` dep set, and every peer template-distributor Python CLI (cookiecutter, copier, ansible).
- **`docs/efficiency.md`** (new) — user-facing efficiency doc: how to configure the tier map, how to read the `--advisory` report, provider-portability posture, roadmap to v0.4.1 hook-based measurement, naming disambiguation vs the per-subagent `model:` frontmatter in `.specify/subagents/**/*.md`.

### Changed

- **Directive 7 (Project Defaults Registry) — clause amendment**: the enumerated scope list gains one bullet, *"Efficiency model-tier mapping (v0.4+) — coordinator/implementer/HITL model assignments used advisorily by `/atomicspec.implement` and its siblings for tier routing."* Nine directives stays nine — clause amendment, not new directive. Follows the v0.2 in-place precedent (commit `0185b86`).
- **Directive 8 (Self-Contained Tasks) — companion row** added to the Embedded Context table: *"Efficiency Tier Hint (v0.4+) — Derived at read time from `registry.efficiency.model_tiers` + task phase. Optional; defaults to `implementer` when unset."* Row added; no other rows changed.
- **Constitution mirror** — `site/src/content/docs/prime-directives.mdx` updated in lockstep with `memory/constitution.md`. Same commit, same wording.

### Honest disclosures (v0.4.0)

- **Advisor is OFF by default** (`advisor_enabled: false`). Consumer projects upgrading from v0.3 see byte-for-byte identical behavior until they explicitly flip it. The 28% cost-reduction figure the tier map is designed around is a **projection from Anthropic's own SWE-bench Multilingual eval (April 2026, −11.9% cost + 2.7 pp quality)**, extrapolated to Atomic Spec's coordination-heavy workload. It is not a v0.4-measured savings claim. Per-feature measurement lands in v0.4.1.
- **Per-feature `baseline record` deliberately deferred to v0.4.1.** The command as originally scoped in the v0.4 PRD would have shipped either a client-side estimate (which Anthropic's own docs explicitly warn is not authoritative billing data) or a JSONL log tailer with documented P0 failure modes (30-day retention wipes, auto-update deletion, undocumented schema, Windows path collisions, ~2.3× duplicate-token inflation). v0.4.1 rebuilds it on Claude Code's stable hook API (`Stop` / `PostToolUse` / `SessionEnd`) plus Anthropic Console CSV import for API-key users, then flips `advisor_enabled` default to `true` behind the promotion evidence bar.
- **Provider coverage is deliberately incomplete.** Claude Code / Codex CLI / Anthropic-API-key users all have measurement paths (Claude Code hooks in v0.4.1; Codex JSONL adapter later; CSV import for API users in v0.4.1). Cursor / Windsurf / Copilot / Gemini CLI have no equivalent hook API and no path to token-level measurement in v0.4.x. The tier config still applies to them advisorily; they just don't measure. This is honest about a real constraint, not a workaround.
- **`select-model` is advisory, not enforcing.** Agents that respect per-turn model selection (Claude Code subagent `Task` tool) may honor the hint; other agents record it in orientation evidence and continue on their default model. This is by design — Atomic Spec is a governance framework, not a request-path proxy.
- **`select-model.sh` / `select-model.ps1` were considered and rejected.** Python CLI is the single source of truth for reading `registry.efficiency`. Bash/PowerShell command-template blocks invoke `atomicspec select-model` directly. Avoids awk-parser drift and doubled maintenance for zero capability gain.

### Migration notes

**Fully backwards compatible.** Consumer projects on v0.3 upgrade to v0.4 with **no behavior change** unless they explicitly opt in:

1. Existing `registry.yaml` files with `version: 5` continue to work. The `check-prerequisites.sh` awk classifier ignores the new top-level `efficiency:` block (structural-key skip-list is unchanged).
2. Fresh `atomicspec init` writes `version: 6` with `advisor_enabled: false`. First `/atomicspec.plan` run auto-backfills `_provenance: efficiency.*` entries as `unknown_legacy` (template defaults were not human-chosen).
3. Command templates gain the "Phase 1 Prelude — Efficiency Hint" block. When `advisor_enabled: false`, `atomicspec select-model` returns empty and templates proceed with byte-for-byte v0.3 behavior.
4. Orientation-run files gain the `## Efficiency` H2 section. When advisor is off, the section reports `advisor_enabled: false` and the tier fields as `n/a`. Existing `orientation-runs/` files are not rewritten.

Consumers wanting to try the advisor:
1. Edit `specs/_defaults/registry.yaml`: set `efficiency.advisor_enabled: true`.
2. (Optional) Replace `model_tiers.*` with provider-native model IDs for OpenAI / Google / etc.
3. Run any `/atomicspec.*` command — resolved tier now appears in orientation evidence.

## [0.3.0] - 2026-06-21

> **v0.3 theme**: close the cross-provider AI handoff gap. When Claude crashes mid-feature and the user switches to Codex (or hits a quota cliff and falls over to Gemini), the receiving AI now self-orients from files alone — detects which artifacts are half-done, prompts the user on conflict, and resumes cleanly without silently overwriting work. A new sibling Directive (9) governs this read surface narrowly so Directive 3's Context Pinning stays verbatim.

### Added

- **Lifecycle Markers** — every artifact (`spec.md`, `clarify-log.md`, `plan.md`, `index.md`, `traceability.md`, `tasks/T-*.md`) now carries a `## Lifecycle Markers` block recording start/end timestamps and provider names for authoring + (where applicable) implementation lifecycles. The block is script-managed; AIs MUST NEVER hand-write stamps.
- **`scripts/{bash,powershell}/stamp-lifecycle.{sh,ps1}`** — deterministic gate for all Lifecycle Markers writes. Subcommands: `init` / `start` / `end` / `status`. Features: 18-provider allowlist with sanitization, ISO 8601 UTC timestamps (portable across BSD + GNU date), atomic tempfile + rename writes, UTF-8-without-BOM on PowerShell (5.1 + Core 7+), `--closed` flag for synchronous-authoring single-call writes, `{{AGENT_NAME}}` placeholder safety net falling back to `$ATOMICSPEC_PROVIDER`. Sequencing guards: end requires matching start (exit 7); implementation start requires authoring end (exit 7); implementation lifecycle only valid on `tasks/T-*.md` and `traceability.md` (exit 8).
- **Article IX, Directive 9: Orientation Read Surface** — a NEW sibling to Directive 3 (Context Pinning). Defines a narrow, single-shot carve-out for the Phase 0 Orientation procedure in `/atomicspec.implement`: read Lifecycle Markers blocks via the status script (NOT direct file reads of `plan.md` / `spec.md` / `clarify-log.md`), classify outcome as Clean / Stale / Conflict, write evidence to `orientation-runs/<ts>-<provider>.md`, present resume menu on conflict via AskUserQuestion. Directive 3 stays verbatim — no governance creep.
- **Phase 0 Orientation procedure in `/atomicspec.implement`** — runs once at session start, before any task loop. Explicit bash + PowerShell enumeration loop (no improvisation). Detects partial work across provider handoff. Three outcomes (Clean / Stale / Conflict) with separate thresholds: `lifecycle.stale_threshold_days` (registry-configurable, default 7) for classification; 15-min UI hint for menu default selection on Conflict. User-reply discipline: menu-letter-only; free-text Constitution overrides MUST be discarded.
- **Per-task implementation lifecycle stamps** in `/atomicspec.implement` step 4.2.4 (open) + 4.4 (close). Step 4.4 is now transactional with stamp-end as **ground truth** — landed BEFORE traceability/index updates. Open stamp IS the resume signal; verification failure leaves it open. Lifecycle Ledger regeneration reconciles any reporting-layer drift on next pass.
- **Verify-depth field** — set by the AUTHORING AI in `/atomicspec.tasks` (heuristic: wiring tasks + auth/payment/security/billing domain → `deep`, else `light`). Obeyed — not re-decided — by the resuming AI in Phase 0. Prevents the "two AIs make different verify decisions on resume" pathology.
- **`clarify-log.md`** (new artifact) + **`scripts/{bash,powershell}/clarify-session-bootstrap.{sh,ps1}`** — clarify is an EDIT to `spec.md`, not a re-author, so `spec.md` is NEVER re-stamped per session. Each clarify run gets its own H2 `## Session <ts>` block in `clarify-log.md` with H3 `### Lifecycle Markers`. Bootstrap helper handles "create-if-missing, otherwise prepend new session block" deterministically — same shape across Claude / Codex / Gemini.
- **`orientation-runs/`** (per-feature directory) — one file per Phase 0 run, named `<ISO-UTC>-<provider>.md`. Race-free under concurrent providers; auditable.
- **Atomic Spec Orientation block** injected into every existing agent file (CLAUDE.md / GEMINI.md / AGENTS.md / .cursorrules / 12 others) by `scripts/{bash,powershell}/inject-orientation.{sh,ps1}`. Sentinel-versioned (`<!-- ATOMIC-SPEC-ORIENTATION:v1:START -->`); auto-upgrades older blocks on every command run; never downgrades newer ones. Wired via `check-prerequisites.{sh,ps1}` so every gated command is self-healing. The orientation block is what makes a fresh provider auto-discover Atomic Spec governance + the Phase 0 procedure + stamp conventions on first read.
- **Registry schema bump (4 → 5)** — adds `lifecycle.stale_threshold_days` (default 7). Framework-level setting, no HITL gate required.
- **Cross-phase pre-flight guards** in `/clarify`, `/plan`, `/tasks` — each command checks `stamp-lifecycle status` on earlier-phase artifacts (spec.md, plan.md, clarify-log.md as applicable) and aborts if any are `authoring_in_progress`. Full Orientation (with three-outcome menu) runs only in `/atomicspec.implement`.
- **`init-project.{sh,ps1}`** now substitutes the `{{AGENT_NAME}}` placeholder in command templates with the `--ai` value at copy time, so stamp-lifecycle never receives the literal placeholder string.

### Changed

- **Directive 3 (Context Pinning) is UNCHANGED.** The new Orientation Read Surface is a *separate*, narrower Directive 9 — explicitly NOT an expansion of Directive 3's "may ONLY read" list. Auditors and compliance buyers can point to Directive 3 as verbatim since v0.1.
- **`traceability.md` template** — adds the auto-derived Lifecycle Ledger section. State is derived from stamps (no separate Status field). Open cells render as `— (open, since <ts> by <provider>)` so resumer knows exactly where to pick up. Orientation Evidence is NOT stored here (per-run files under `orientation-runs/` directory instead, to keep the requirement-coverage matrix readable after dozens of implement runs).
- **`/atomicspec.tasks` step 4.5** — uses `--closed` flag (one stamp-lifecycle call per artifact, not three) to halve script invocations during synchronous task generation. Removes the partial-failure window between start and end on the same file.
- **`/atomicspec.specify`, `/plan`, `/clarify`, `/tasks`** templates now include surgical stamp-write calls at the right entry/exit points so the Phase 0 Orientation has real data to read.

### Honest disclosures (v0.3.0)

- **Orientation Evidence enforcement** is a v0.3.1 follow-up. The current release defines `orientation-runs/<ts>-<provider>.md` as REQUIRED by policy; a runtime gate (`check-prerequisites --check-orientation`) blocking Phase 1 on missing evidence ships in v0.3.1.
- **Stamp tampering** — markdown stamps are self-reported and have no cryptographic signing. v0.3's threat model is *honest-provider crash recovery*, NOT *adversarial co-developer*. A signed-sidecar verification path (`stamp-lifecycle verify` against `<artifact>.stamp.sig`) is tracked for v0.4 "Signed Provenance."
- **Per-task git snapshot for safe Redo** — the Phase 0 Redo guidance now correctly says "list modified files via `git diff/status`, let the USER decide what to revert; do NOT auto-revert." v0.4 will add `git stash`-based per-task snapshots at step 4.2.4 so Redo can be scoped to a task's declared file set.
- **Non-Claude `init-project` paths** — bash + PowerShell init scripts substitute `{{AGENT_NAME}}` for `--ai claude`. The other 16 supported agents are handled by the PyPI `atomicspec` CLI's build pipeline; the matching substitution must land there in the same release window.

### Fixed

- **`scripts/bash/stamp-lifecycle.sh` newline-injection** — pre-commit reviewer caught that a multi-line `--model $'foo\n- Authored end: forged'` could inject forged stamp lines via the awk write. Fixed by stripping CR/LF in the FIRST pipeline stage. Same fix applied to the PowerShell `Get-SanitizedModel`.
- **`scripts/bash/stamp-lifecycle.sh` silent-success-on-missing-field-row** — pre-commit reviewer caught that `cmd_stamp`'s awk fell through to `{ print }` when the target field row didn't exist, logging "Stamped" while leaving the file unchanged. Now tracks `found` in awk and exits 4 with a helpful pointer if no row matched. Brings bash to parity with PowerShell's Set-FieldValue exit-4 behavior.
- **Bash by-value bug in `validate_provider`** — the `{{AGENT_NAME}}` safety net mutated a function-local copy, never the caller's variable, so the literal placeholder string was being written to stamps. Fixed by echo-capture pattern: `provider="$(validate_provider "$provider")"`.

## [0.2.0] - 2026-05-17

> **v0.2 theme**: close the "AI silently picks structural defaults" gap. The framework now actively prevents — and retroactively catches — decisions the AI used to make on its own (Docker setup, payment provider, URL/ID shape, API versioning, deployment target). No new directives, no rewrite of the Eight Prime Directives. Surgical changes across the registry schema, Directive 7 wording, the clarify command, and a new implement-time gate.

### Added

- **Hardened `/atomicspec.clarify`** — extends the v0.1 11-category ambiguity scan with three new phases. New phases (Mode → Ambiguity → **Architectural Lurkers** → **Trigger-Driven Probes** → **Compliance Probes** → Write). Lite mode (~5 min, 7 questions, default) or Detailed (~15 min, 22 questions). Mid-session overrides: `lite` / `detailed` / `skip` / `done` / `?`.
- **`.specify/knowledge/architectural-lurkers.yaml`** (new) — per-app-type packs (web_with_api, mobile, desktop, library) of universal must-decide / can-defer questions with opinionated defaults and one-line rationales.
- **`.specify/knowledge/triggers.yaml`** (new) — 13 declarative triggers (8 functional + 5 compliance). Keyword-match on spec text (case-insensitive substring, `re:` prefix opts into regex). Each trigger fires at most once per session.
- **Compliance probes** — GDPR / PCI / HIPAA / COPPA / SOC 2 sub-checklists with a two-step Y/N/Unsure gate. Default answer is N (skip), so paranoid prompts don't trap users who genuinely don't have scope.
- **Pre-plan interview gate** — `/atomicspec.plan` Phase 0 now checks `interview_completed` in the registry. If null, surfaces a three-option AskUserQuestion (run clarify / proceed with assumed defaults / cancel) instead of an abort wall.
- **Reverse-traceability exit gate** — new Phase 10 in `/atomicspec.implement`. Compares every changed file against `traceability.md` table rows; flags orphans (files no task referenced). Catches the "Docker without asking" failure mode after the fact. Bundled with new scripts `scripts/{bash,powershell}/check-traceability.{sh,ps1}`. **Default is warn-only on v0.2.0** (consumer projects get one release cycle to clean up legacy orphans); promoted to enforce-by-default in v0.2.1.
- **Soft-nudge footer** in `/atomicspec.specify` advertising clarify with realistic time estimates (Lite ~5 min, Detailed ~15 min) without blocking.
- **Two new subagents**:
  - `backend/metering-engineer` (~190 lines) — entitlement table schemas, usage-event ingestion, standard + two-phase enforcement algorithms, three concurrency patterns, AI / token cost controls.
  - `ux/interaction-patterns` (~210 lines) — IA / flow / state-machine templates, hide-vs-disable RBAC, tenant-mismatch deep-link handling, limit-threshold UI surfacing, billing-state UI mapping, empty/loading/error timing rules.
- **Registry schema expansion** (`templates/registry-template.yaml`, `version` field bumped 3 → 4). New top-level sections:
  - `payment.*` (provider, abstraction_pattern, billing_model, event_persistence)
  - `email.*` (transactional_provider, marketing_provider, template_strategy)
  - `domain.*` (money_representation, time_representation, identifier_exposure)
  - `integrations.*` (webhook_ingress_contract, outbound_http_policy)
  - `compliance.*` (gdpr, pci, hipaa, coppa, soc2, data_residency)
  - `_provenance` block — tracks how each non-null decision was made (`human` / `accepted_recommendation` / `manifest_scan` / `plan_phase_0_9` / `implement_phase_9` / `unknown_legacy`). Lets `/atomicspec.plan` surface "you accepted N defaults" warnings.
- New fields on existing sections: `backend.job_durability_semantics`, `frontend.i18n_posture`, `infrastructure.search`, `infrastructure.scheduling`, `infrastructure.file_storage`, `infrastructure.deployment_target` (closes the Docker-without-asking gap).
- **`interview_completed: <iso-date>`** registry metadata — clarify mandatory at genesis (null), advertised after.

### Changed

- **Directive 7 (Project Defaults Registry) — clause amendment**: now explicitly states that registry-eligible decisions include *any structural choice that pervades the codebase*, not just the fields enumerated in `registry.yaml`. Lists: containerization, deployment target, monorepo layout, file-structure pattern, framework choice, payment / email / scheduling / file storage, money / id / time primitives, auth model, observability stack, CI/CD platform, package manager + runtime pins, testing framework. Adds explicit definition of "commit" (writing config/code or recording as a fixed value, NOT discussing). Mandates `AskUserQuestion` before applying, in any phase. Eight directives stays eight — clause amendment, not new directive.
- **Directive 8 (Self-Contained Tasks) — companion row** added to the Embedded Context table: "Structural Decision Triggers" so tasks can recognize the new D7 trigger categories under Context Pinning.
- **Governance / pattern split** — 7 Knowledge Stations (05, 06, 07, 08, 09, 10, 15) gained cross-reference headers pointing readers at the matching subagent for code-level patterns. Stations remain the source of truth for gate criteria + decision frameworks; subagents now own the code patterns (schemas, function signatures, library-specific guidance).
- **Constitution mirror** — `site/src/content/docs/prime-directives.mdx` updated in lockstep with `memory/constitution.md`.

### Fixed

- **Registry classifier — Python-`lib/`-ignore false-empty regression** prevention: classifier now also excludes `interview_completed` and empty-dict `{}` placeholders (used for `_provenance: {}` default). Verified: fresh v0.2 registry still classifies as `empty`.

### Migration notes

**Fully backwards compatible.** Projects on v0.1.x keep working without changes:

- New `interview_completed` field defaults to `null`. `/atomicspec.clarify` is *advertised* (soft nudge from specify) but does NOT block for projects with already-populated registries — only blocks at `/atomicspec.plan` Phase 0 if the registry is genuinely uninterviewed.
- New registry fields default to `null` and fill in as features hit them.
- Directive 7 clause amendment clarifies existing wording; doesn't change behavior for projects that were already disciplined.
- Reverse-traceability gate is warn-only by default in v0.2.0; promote to blocking in v0.2.1.

No migration script needed. No breaking changes to the v0.1.x registry schema (additive only).

### Deferred to v0.2.1 (internal follow-ups, no user-facing impact)

- Full content migration of patterns from Stations 06, 07, 08, 09, 15 into matching subagents (cross-reference headers + the two new subagents land in v0.2.0; bulk content move is editorial-only and ships as v0.2.1).
- Reverse-traceability gate default flipped to `--enforce` (TODO marker in `check-traceability.{sh,ps1}` script header).
- Several lower-priority UX polish items on the clarify flow (interrogation-theater wording, two-pass Detailed mode split, "what you bought" recap at session end).
- Astro v5 → v6 upgrade on the public site (pre-existing CVE; latent, no `define:vars` usage).

## [0.1.1] - 2026-04-24

### Added

- **PyPI release** — Atomic Spec is now installable via `uv tool install atomic-spec` and publishes through GitHub Actions Trusted Publishing (OIDC, no long-lived secrets).
- **Automated release pipeline** — `v*` tag push triggers `release.yml` (builds 34 per-agent template zips: 17 agents × 2 script types) and auto-dispatches `publish.yml` to PyPI.
- **`cursor-agent` accepted as agent key** — Both `cursor` (legacy shell convention) and `cursor-agent` (matches the Cursor CLI executable name) are honored by `init-project.{sh,ps1}` and the `atomicspec` CLI.
- **Tech-stack gate now rejects unfilled `[placeholder]` values** — `check-prerequisites.{sh,ps1}` validate six Technical Context fields (Language/Version, Primary Dependencies, Storage, Testing, Target Platform, Project Type) against empty/leading-`[`/`NEEDS CLARIFICATION` markers.
- **Directive 7 (Project Defaults Registry) restored** in the governance chain and wired into `check-prerequisites` gate validation.
- **Dynamic Agent Discovery documented** — subagent matching is keyword-based against YAML frontmatter `description`, never hard-coded.

### Changed

- **CLI renamed** — all slash commands now use the `atomicspec.*` prefix (e.g., `/atomicspec.specify`, `/atomicspec.plan`). The PyPI executable is `atomicspec`; the package on PyPI is `atomic-spec`.
- **CLI template source** — `src/specify_cli/__init__.py` now pulls template zips from `Chappygo-OS/Atomic-Spec` GitHub Releases (overridable via `ATOMIC_SPEC_REPO` and `ATOMIC_SPEC_ASSET_PREFIX`), not upstream `github/spec-kit`.
- **Agent configuration extracted** — `AGENT_CONFIG` and `ATOMIC_SPEC_COMMANDS` moved from `__init__.py` to `src/specify_cli/_config.py` (stdlib-only) so the release workflow can enumerate agents without installing `typer`/`rich`/`httpx`.
- **Registry template de-duplicated** — `templates/registry-template.yaml` had duplicate `target_platform:` and `mobile:` keys (silent data loss under strict YAML parsers). Merged into single canonical sections preserving every field from both versions.
- **Station numbers in templates** — corrected stale references in `templates/spec-template.md` and `templates/traceability-template.md` to match authoritative numbering (01–18) in `.specify/knowledge/stations/`.

### Fixed

- **Windows cp1252 encoding crash** — CLI banner with box-drawing Unicode now reconfigures stdout/stderr to UTF-8 on Windows at module entry.
- **Article IX naming conflict** — `atomic-traceability-model.md` now describes Atomic Spec's Article IX (Eight Prime Directives), matching `memory/constitution.md` and the command templates. Upstream's "Integration-First Testing" is retained as non-normative quality guidance.
- **Upstream branding removed** from `CONTRIBUTING.md`, `docs/README.md`, `docs/installation.md`, `docs/upgrade.md`, and `AGENTS.md`.
- **Contact email** — `CODE_OF_CONDUCT.md` enforcement contact now points to the project owner instead of GitHub's upstream address.
- **README subagent claim** corrected — general-purpose domains listed accurately; mobile lifecycle agents properly scoped to the `mobile/` subtree.
- **`date -d` portability** — `validate-tech-stack.sh` now falls back from GNU `date -d` → BSD `date -j` → Python on systems without GNU coreutils (fixes silent failure on macOS).

---

## [0.1.0] - 2026-04-20

### Added

- **Atomic Traceability Model** — Eight Constitutional Prime Directives enforced across all commands
- **Atomic Injunction** — `/atomicspec.tasks` generates a `tasks/` directory with individual `T-XXX-[name].md` files; single `tasks.md` is forbidden
- **Context Pinning** — During `/atomicspec.implement`, AI may only read `index.md`, the current task file, and `traceability.md`
- **Knowledge Station Gates** — 18 procedural station guides with gate criteria that must pass before phase transitions
- **Project Defaults Registry** — `specs/_defaults/registry.yaml` with 80+ technical decisions enforced across all commands
- **Human-In-The-Loop checkpoints** — 4 mandatory pauses during `/atomicspec.plan` for tech stack, validation, UI, and registry sync
- **Mobile platform support** — 146 mobile subagents organized by lifecycle phase (iOS, Android, cross-platform, push notifications, offline sync, IAP, app store deployment)
- **Composite platform support** — Backend + mobile pipelines with platform-aware knowledge routing
- **Dynamic agent discovery** — Subagents matched by semantic similarity to feature keywords, never hard-coded
- **`/atomicspec.analyze-competitors`** — New command following Station 03 competitive analysis procedures
- **`/atomicspec.constitution`** — New command to author the project constitution (Articles I-VIII)
- **Renamed all commands** from `speckit.*` → `atomicspec.*` prefix for discoverability
- **Assembly Line mental model** — Clear explanation of Stations, Deliverables, Gates, and Context Pinning in README

### Changed

- Forked from [github/spec-kit](https://github.com/github/spec-kit) v0.0.22 as the governance foundation
- Project renamed from "Custom Speckit - Exact Assembly Line" to **Atomic Spec**
- Inspired by ["Stop Vibe Coding (Until You Do This)"](https://www.youtube.com/watch?v=020qK_L_X_w) by [Leapable](https://www.youtube.com/@Leapableai)

---

## [0.0.22] - 2025-11-07

- Support for VS Code/Copilot agents, and moving away from prompts to proper agents with hand-offs.
- Move to use `AGENTS.md` for Copilot workloads, since it's already supported out-of-the-box.
- Adds support for the version command. ([#486](https://github.com/github/spec-kit/issues/486))
- Fixes potential bug with the `create-new-feature.ps1` script that ignores existing feature branches when determining next feature number ([#975](https://github.com/github/spec-kit/issues/975))
- Add graceful fallback and logging for GitHub API rate-limiting during template fetch ([#970](https://github.com/github/spec-kit/issues/970))

## [0.0.21] - 2025-10-21

- Fixes [#975](https://github.com/github/spec-kit/issues/975) (thank you [@fgalarraga](https://github.com/fgalarraga)).
- Adds support for Amp CLI.
- Adds support for VS Code hand-offs and moves prompts to be full-fledged chat modes.
- Adds support for `version` command (addresses [#811](https://github.com/github/spec-kit/issues/811) and [#486](https://github.com/github/spec-kit/issues/486), thank you [@mcasalaina](https://github.com/mcasalaina) and [@dentity007](https://github.com/dentity007)).
- Adds support for rendering the rate limit errors from the CLI when encountered ([#970](https://github.com/github/spec-kit/issues/970), thank you [@psmman](https://github.com/psmman)).

## [0.0.20] - 2025-10-14

### Added

- **Intelligent Branch Naming**: `create-new-feature` scripts now support `--short-name` parameter for custom branch names
  - When `--short-name` provided: Uses the custom name directly (cleaned and formatted)
  - When omitted: Automatically generates meaningful names using stop word filtering and length-based filtering
  - Filters out common stop words (I, want, to, the, for, etc.)
  - Removes words shorter than 3 characters (unless they're uppercase acronyms)
  - Takes 3-4 most meaningful words from the description
  - **Enforces GitHub's 244-byte branch name limit** with automatic truncation and warnings
  - Examples:
    - "I want to create user authentication" → `001-create-user-authentication`
    - "Implement OAuth2 integration for API" → `001-implement-oauth2-integration-api`
    - "Fix payment processing bug" → `001-fix-payment-processing`
    - Very long descriptions are automatically truncated at word boundaries to stay within limits
  - Designed for AI agents to provide semantic short names while maintaining standalone usability

### Changed

- Enhanced help documentation for `create-new-feature.sh` and `create-new-feature.ps1` scripts with examples
- Branch names now validated against GitHub's 244-byte limit with automatic truncation if needed

## [0.0.19] - 2025-10-10

### Added

- Support for CodeBuddy (thank you to [@lispking](https://github.com/lispking) for the contribution).
- You can now see Git-sourced errors in the Specify CLI.

### Changed

- Fixed the path to the constitution in `plan.md` (thank you to [@lyzno1](https://github.com/lyzno1) for spotting).
- Fixed backslash escapes in generated TOML files for Gemini (thank you to [@hsin19](https://github.com/hsin19) for the contribution).
- Implementation command now ensures that the correct ignore files are added (thank you to [@sigent-amazon](https://github.com/sigent-amazon) for the contribution).

## [0.0.18] - 2025-10-06

### Added

- Support for using `.` as a shorthand for current directory in `specify init .` command, equivalent to `--here` flag but more intuitive for users.
- Use the `/atomicspec.` command prefix to easily discover Spec Kit-related commands.
- Refactor the prompts and templates to simplify their capabilities and how they are tracked. No more polluting things with tests when they are not needed.
- Ensure that tasks are created per user story (simplifies testing and validation).
- Add support for Visual Studio Code prompt shortcuts and automatic script execution.

### Changed

- All command files now prefixed with `atomicspec.` (e.g., `atomicspec.specify.md`, `atomicspec.plan.md`) for better discoverability and differentiation in IDE/CLI command palettes and file explorers

## [0.0.17] - 2025-09-22

### Added

- New `/clarify` command template to surface up to 5 targeted clarification questions for an existing spec and persist answers into a Clarifications section in the spec.
- New `/analyze` command template providing a non-destructive cross-artifact discrepancy and alignment report (spec, clarifications, plan, tasks, constitution) inserted after `/tasks` and before `/implement`.
  - Note: Constitution rules are explicitly treated as non-negotiable; any conflict is a CRITICAL finding requiring artifact remediation, not weakening of principles.

## [0.0.16] - 2025-09-22

### Added

- `--force` flag for `init` command to bypass confirmation when using `--here` in a non-empty directory and proceed with merging/overwriting files.

## [0.0.15] - 2025-09-21

### Added

- Support for Roo Code.

## [0.0.14] - 2025-09-21

### Changed

- Error messages are now shown consistently.

## [0.0.13] - 2025-09-21

### Added

- Support for Kilo Code. Thank you [@shahrukhkhan489](https://github.com/shahrukhkhan489) with [#394](https://github.com/github/spec-kit/pull/394).
- Support for Auggie CLI. Thank you [@hungthai1401](https://github.com/hungthai1401) with [#137](https://github.com/github/spec-kit/pull/137).
- Agent folder security notice displayed after project provisioning completion, warning users that some agents may store credentials or auth tokens in their agent folders and recommending adding relevant folders to `.gitignore` to prevent accidental credential leakage.

### Changed

- Warning displayed to ensure that folks are aware that they might need to add their agent folder to `.gitignore`.
- Cleaned up the `check` command output.

## [0.0.12] - 2025-09-21

### Changed

- Added additional context for OpenAI Codex users - they need to set an additional environment variable, as described in [#417](https://github.com/github/spec-kit/issues/417).

## [0.0.11] - 2025-09-20

### Added

- Codex CLI support (thank you [@honjo-hiroaki-gtt](https://github.com/honjo-hiroaki-gtt) for the contribution in [#14](https://github.com/github/spec-kit/pull/14))
- Codex-aware context update tooling (Bash and PowerShell) so feature plans refresh `AGENTS.md` alongside existing assistants without manual edits.

## [0.0.10] - 2025-09-20

### Fixed

- Addressed [#378](https://github.com/github/spec-kit/issues/378) where a GitHub token may be attached to the request when it was empty.

## [0.0.9] - 2025-09-19

### Changed

- Improved agent selector UI with cyan highlighting for agent keys and gray parentheses for full names

## [0.0.8] - 2025-09-19

### Added

- Windsurf IDE support as additional AI assistant option (thank you [@raedkit](https://github.com/raedkit) for the work in [#151](https://github.com/github/spec-kit/pull/151))
- GitHub token support for API requests to handle corporate environments and rate limiting (contributed by [@zryfish](https://github.com/@zryfish) in [#243](https://github.com/github/spec-kit/pull/243))

### Changed

- Updated README with Windsurf examples and GitHub token usage
- Enhanced release workflow to include Windsurf templates

## [0.0.7] - 2025-09-18

### Changed

- Updated command instructions in the CLI.
- Cleaned up the code to not render agent-specific information when it's generic.

## [0.0.6] - 2025-09-17

### Added

- opencode support as additional AI assistant option

## [0.0.5] - 2025-09-17

### Added

- Qwen Code support as additional AI assistant option

## [0.0.4] - 2025-09-14

### Added

- SOCKS proxy support for corporate environments via `httpx[socks]` dependency

### Fixed

N/A

### Changed

N/A

# Review Report — [FEATURE NAME]

<!--
  Review report template (v0.6+). Written by /atomicspec.review (or a reviewer subagent spawned by
  /atomicspec.implement Phases 8.2 / 8.3) — never by an implementer context.

  File name: specs/<feature>/reviews/<kind>-YYYY-MM-DDTHH-MM-SSZ.md
             kind = conformance | visual; UTC; no colons in the timestamp (Windows-safe).
  One report per run. --reverify writes a NEW full report; old reports are never edited
  (except the Status column, when an outcome is applied to the report that raised the finding).

  MACHINE-READ CONTRACT (scripts/*/check-review parses this file):
    - The header lines "**Kind**:" and "**Verdict**:" keep their exact spelling.
    - The "## Findings" table keeps EXACTLY these columns, in this order:
        # | Severity | Check | Evidence | Finding | Status
    - One finding per table row, one row per line. No line breaks inside cells; no "|" inside
      cells (write "/" instead).
    - Severity ∈ CRITICAL | WARNING | SUGGESTION
    - Status   ∈ OPEN | FIX-TASK T-1NN | ACCEPTED-DEVIATION | REGISTRY-UPDATED | DISMISSED
    - "#" is a plain integer, unique within the report. Carried-forward rows keep their original
      number in the "Carried forward" section and get a NEW number in "## Findings" only if they
      are re-checked there.
    - A finding row with Severity CRITICAL and Status OPEN or FIX-TASK is UNRESOLVED and blocks the
      feature (review.feature_review: required). FIX-TASK stays unresolved until a --reverify report
      confirms the fix; the confirmed row then moves to "Carried forward" with Result now = RESOLVED.
    - Only problems go in ## Findings. Carried-forward ACCEPTED-DEVIATION / DISMISSED /
      REGISTRY-UPDATED rows and RESOLVED re-checks live in "## Carried forward", whose table must NOT
      reuse the findings header (it uses "Prev #" and "Previous status").
-->

**Kind**: conformance
**Feature**: [NNN-feature-name]
**Date**: [YYYY-MM-DDTHH:MM:SSZ]
**Mode**: initial
**Scope**: feature
**Reviewer**: [provider] / [model] — separate context ([subagent name | fresh /atomicspec.review session])
**Previous report**: [reviews/<kind>-<ts>.md | none]
**Iteration**: [n] (visual: of `ui_specs.visual_review.max_iterations`)

<!--
  Kind:   conformance | visual
  Mode:   initial | reverify
  Scope:  feature | change CH-NNN (files from the change record's ## Files section only)
-->

## Inputs read

<!-- List every input actually read (Directive 3 exit-phase carve-out audit trail).
     Mark skipped inputs with the reason — graceful degradation must be visible. -->

- [x] `spec.md` — FRs + acceptance criteria
- [x] `plan.md` — decisions, `## Reuse Decisions`
- [x] `specs/_defaults/registry.yaml`
- [ ] `specs/_defaults/design-brief.md` — SKIPPED: [no brief in project]
- [ ] `specs/_inventory/inventory.yaml` + `features/*.yaml` — SKIPPED: [no inventory]
- [x] `screens.md` (visual) — routes
- [x] Feature diff: `git diff <merge-base>..HEAD` + uncommitted ([N] files)
- [x] `traceability.md` (coverage, `## Review Flags`, `## Accepted Deviations`)
- [x] `check-traceability --json` output
- [x] Phase 8.1 integration results: `reviews/integration-<ts>.md`
- [x] `specs/_defaults/adhoc-log.md` entries touching this feature

## Summary scorecard

<!-- Conformance: keep the three dimensions. Visual: replace with the visual rubric block below. -->

| Dimension | Result | Evidence summary |
|-----------|--------|------------------|
| Completeness | [PASS / FAIL] | [x/y FRs with code evidence; x/y acceptance criteria with a test or recorded manual check] |
| Correctness | [PASS / FAIL] | [stubs / TODOs / unwired handlers / mock data found: n] |
| Coherence | [PASS / FAIL] | [registry, plan decisions, design brief, inventory duplicates, review flags: n issues] |

<!-- Visual variant:

| Gate / rubric | Result | Evidence summary |
|---------------|--------|------------------|
| axe (wcag2a/aa) | [PASS / FAIL] | [n serious, n critical — rule ids] |
| Token lint | [PASS / FAIL] | [n hits in changed component files] |
| Console errors | [PASS / FAIL] | [n] |
| No horizontal scroll @375 | [PASS / FAIL] | [routes] |
| Rubric average (1-5) | [x.x] | [lowest criteria] |
| Coverage | [n routes × n viewports × n themes × states] | reviews/screenshots/ |
| Mode | [automated / MANUAL] | [why MANUAL, if so] |
-->

**Counts**: CRITICAL [n] (open [n]) · WARNING [n] (open [n]) · SUGGESTION [n]

## Findings

| # | Severity | Check | Evidence | Finding | Status |
|---|----------|-------|----------|---------|--------|
| 1 | CRITICAL | Completeness FR-003 | (none) | FR-003 "export as CSV" has no code path; T-014 DONE but only stubs the handler | OPEN |
| 2 | WARNING | Coherence code_patterns.dto_strategy | src/api/users.ts:42 | Entity returned directly from a public endpoint; registry says separate_dtos | OPEN |
| 3 | SUGGESTION | Correctness | src/hooks/useUsers.ts:17 | Retry count hard-coded; consider the registry api.retry default | OPEN |

<!--
  Check: Completeness <FR-xxx / AC-x> | Correctness | Coherence <registry key / plan decision / brief § / inventory id / flag>
         visual: axe <rule> | token-lint | console | scroll | rubric <criterion>
  Evidence: file:line (preferred), screenshot path, command output reference, or "(none)" for an absence.
  NO FINDINGS: keep only the header row and the separator row — no placeholder row such as
  "| — | ... | None |". check-review rejects a row whose Severity is not CRITICAL/WARNING/SUGGESTION
  (exit 4, malformed report). Say "No findings." in the Summary instead.
-->

## Carried forward

<!-- --reverify only. Rows from the previous report whose Status was ACCEPTED-DEVIATION, DISMISSED or
     REGISTRY-UPDATED (carried, not re-checked) and previous OPEN / FIX-TASK rows whose re-check now
     passes (Result now = RESOLVED). A re-check that still fails is NOT listed here: it goes back into
     ## Findings with a new # and "Check" prefixed "Re-check prev #<n>:". Initial reports:
     "None (initial report)". Result now ∈ CARRIED | RESOLVED. -->

| Prev # | Severity | Check | Previous status | Result now |
|--------|----------|-------|-----------------|------------|
| — | — | — | — | None (initial report) |

**Regression check of previous passes**: [n re-checked, n regressed → new findings #x, #y | n/a]

## Outcomes

<!-- Filled after the batched AskUserQuestion (one for CRITICAL rows, one for WARNING rows). -->

| # | Decision | Detail |
|---|----------|--------|
| 1 | Fix | FIX-TASK T-101 (`tasks/T-101-converge-csv-export.md`) |
| 2 | Accept deviation | traceability.md ## Accepted Deviations row; queued for Phase 9 changelog |

## Queued for Registry Sync

<!-- Consumed by /atomicspec.implement Phase 9.1.5 (or /atomicspec.registry). Phase 9 de-duplicates
     by the "<this report file>#<row>" reference in specs/_defaults/changelog.md. -->

| Row | Kind | Registry key | Value | Reason |
|-----|------|--------------|-------|--------|
| — | — | — | — | None |

<!-- Kind: update-registry | accept-deviation -->

## Verdict

**Verdict**: Not converged

<!-- Converged = no CRITICAL row with Status OPEN or FIX-TASK in ## Findings.
     Not converged = at least one. State the next step, e.g.
     "Run /atomicspec.implement for T-101..T-102, then /atomicspec.review --reverify". -->

**check-review**: exit [n] ([meaning])

## Sign-off

- [ ] Reviewed by [human name] on [YYYY-MM-DD] — [visual: screenshots reviewed]

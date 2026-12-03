# Change CH-[NNN]: [Short title]

**Status**: Draft <!-- Draft | Tasks registered | Implementing | Reviewed | Closed -->
**Created**: [YYYY-MM-DD] | **Closed**: N/A
**Target folder**: `specs/[NNN-feature-slug]/` <!-- or `specs/_changes/` (standing maintenance folder) -->
**Type**: [bugfix | behavior-change]
**Tier**: 2 (Change) — escalation check passed [YYYY-MM-DD]
**Platform**: [from target plan.md Platform, or registry target_platform.primary]
**UI change**: [yes | no]

## Lifecycle Markers

<!--
  Script-managed. Do NOT hand-edit. (v0.6+)
  Populated by scripts/{bash,powershell}/stamp-lifecycle.{sh,ps1} during
  /atomicspec.change: `init --lifecycle authoring`, `start` when the record is
  created, `end` once its tasks are registered. Authoring lifecycle only — the
  implementation lifecycle lives on the change's task files (T-200–T-299).
-->

## Summary

<!-- 2–3 sentences: what is wrong or what should change, for whom, and why now. -->

## Escalation Check

<!--
  Tier 3 triggers — ANY "yes" means this is not a change: stop and run
  /atomicspec.specify. A trigger the user disputed stays "no" with the reason.
-->

| Trigger | Present? | Note |
|---------|----------|------|
| New page / route / endpoint / capability | no | |
| Structural decision (Directive 7 scope: architecture, data access, tenancy, DTO/state strategy, …) | no | |
| New dependency (package / service / SDK) | no | |
| Cross-feature impact (behavior owned by another feature changes) | no | |
| More than 3 files of NEW behavior | no | |

## Current behavior

<!-- What happens today. Exact steps, inputs, observed output/error. Cite logs or screenshots. -->

1. [Step]
2. [Step]
- **Observed**: [what happens]

## Expected behavior

<!-- What must happen after the change. Testable statements. -->

- [Given / when / then]

## Unchanged behavior

<!--
  What MUST keep working exactly as today. Each line is a regression guard the
  green tasks' Command must keep passing (existing tests named where possible).
-->

- [Behavior] — guarded by `[existing test or check]`

## Root cause

<!--
  bugfix: the confirmed cause (file:line, why it fails). If not yet confirmed,
  write the hypothesis and mark it "HYPOTHESIS — the red test confirms or refutes it".
  behavior-change: the rule/decision that changes and where it lives.
-->

## Files

<!--
  Expected files this change creates or modifies — one per line, exactly in the
  form  - `repo/relative/path.ext` — reason
  check-traceability treats every path listed here as mapped (R9). Keep it to the
  files the tasks touch; a task that needs a file not listed here must first add
  it here (re-run the escalation check if new-behavior files exceed 3).
-->

- `[path/to/file.ext]` — [why]

## Reproduce-first test

<!--
  The FIRST task of this change writes this test. It must FAIL before the fix
  (TDD Phase: red). /atomicspec.implement proves the failure with tdd-red-check,
  which writes a "### RED evidence" block into that task's Completion Log.
-->

- **Test file**: `[path/to/test]`
- **Test name**: `[name]`
- **Command**: `[exact command that runs only this test]`
- **Expected failure (before fix)**: [assertion / error that proves the bug or missing behavior]
- **RED evidence**: see the Completion Log of [T-2NN](../tasks/T-2NN-change-[slug].md)

## Tasks

<!--
  2–5 tasks, T-200–T-299, registered ONLY via register-task (--range change,
  --requirement CH-[NNN]). Task 1 = the red reproduce test. Green tasks depend on
  it and their Command includes the red test plus the Unchanged-behavior guards.
-->

| Task | Title | TDD Phase | Depends on |
|------|-------|-----------|------------|
| [T-2NN](../tasks/T-2NN-change-[slug].md) | Reproduce: [behavior] fails | red | — |
| [T-2NN](../tasks/T-2NN-change-[slug].md) | Fix: [what] | green | T-2NN |

## Review

<!--
  Filled by /atomicspec.review --change CH-[NNN] (fresh context). Report path +
  verdict; also linked from traceability.md ## Reviews.
-->

- **Report**: _pending_
- **Verdict**: _pending_

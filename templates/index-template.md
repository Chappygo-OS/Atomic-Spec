# Feature Dashboard: [FEATURE NAME]

**Branch**: `[###-feature-name]`
**Spec**: [Link to spec.md](./spec.md)
**Plan**: [Link to plan.md](./plan.md)
**Matrix**: [Link to traceability.md](./traceability.md)
**Phase**: Implementing
**UI Feature**: [yes/no — copied from plan.md by /atomicspec.tasks (v0.6+)]

<!--
  (v0.6+) Phase ∈ Implementing | Reviewing | Complete — keep this exact
  `**Phase**: <value>` line; scripts read it.
    Implementing — set by /atomicspec.tasks; also restored by
                   scripts/*/register-task whenever a review fix or change task
                   is appended (Complete/Reviewing → Implementing).
    Reviewing    — feature-level review (Phase 8.2 / 8.3 or /atomicspec.review) in progress.
    Complete     — set by /atomicspec.implement after Final Verification
                   (check-review passed). check-review's optional TaskCompleted
                   hook only blocks when Phase = Complete.
  Pre-v0.6 dashboards may say "Implementation" — read it as Implementing.
-->

## Lifecycle Markers

<!--
  Script-managed. Do NOT hand-edit. (v0.3+)
  Populated by scripts/{bash,powershell}/stamp-lifecycle.{sh,ps1} during
  /atomicspec.tasks (when index.md is first generated). Authoring lifecycle
  only — index.md is a dashboard, not implemented code. See Article IX,
  Directive 9. Empty section = legacy / pre-v0.3 artifact, treated as
  `legacy_closed`.
-->

## 📊 Status Overview

| Metric      | Value |
| ----------- | ----- |
| Total Tasks | 0     |
| Completed   | 0     |
| Verified    | 0     |
| Coverage    | 0%    |

## 📚 Knowledge Resources

_Need guidance on specific rules?_

> **[Open the Station Map](../.specify/knowledge/stations/00-station-map.md)** to find the right rulebook (API, Billing, Auth, etc).

## 🧩 Atomic Task List

| ID                              | Story | Description       | Status  | Verification                     |
| ------------------------------- | ----- | ----------------- | ------- | -------------------------------- |
| [T-001](./tasks/T-001-setup.md) | S1    | Project Setup     | 🔴 Todo | `npm test`                       |
| [T-002](./tasks/T-002-model.md) | S1    | Create User Model | 🔴 Todo | `pytest tests/unit/test_user.py` |

<!--
  INSTRUCTIONS FOR AI AGENT (CONTEXT PINNING):
  1. This file is your HOME during `/atomicspec.implement`.
  2. Pick the next "Todo" task.
  3. READ ONLY that task file (e.g., tasks/T-001-setup.md).
  4. Execute the work.
  5. Verify using the command.
  6. Return here and mark as ✅ Done.
  7. (v0.6+) Also pick up open rows in "Appended Tasks" below — review fix
     and change tasks are worked exactly like the tasks above.
-->

## Appended Tasks (v0.6+)

<!--
  Review fix tasks (T-100–T-199, from /atomicspec.review) and change tasks
  (T-200–T-299, from /atomicspec.change). Rows are APPENDED by
  scripts/{bash,powershell}/register-task --commit only — never by
  /atomicspec.tasks and never by hand. This table stays the LAST section of the
  file so the script can append at end of file.
  Kind ∈ review_fix | change. Requirement ∈ FR-xxx | REVIEW:<report>#<row> | CH-NNN.
-->

| ID | Kind | Requirement | Description | Status |
| -- | ---- | ----------- | ----------- | ------ |

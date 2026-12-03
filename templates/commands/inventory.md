---
description: Build, refresh, or check the project inventory (specs/_inventory/inventory.yaml + codebase-map.md) — one purpose line per page, route, component, endpoint, service, store, DTO, and job — so every later command can answer "does this already exist?" before new code is written. (v0.6+)
handoffs:
  - label: Specify a Feature
    agent: atomicspec.specify
    prompt: With the inventory in place, specify the feature...
  - label: Run Cleanup Scan
    agent: atomicspec.cleanup
    prompt: Scan for functional duplicates using the inventory
---

## User Input

```text
$ARGUMENTS
```

You **MUST** consider the user input before proceeding (if not empty).

## Purpose (v0.6+)

The inventory is the project's memory of **what already exists and what job it does**. It is the
input to the Reuse & Overlap scan in `/atomicspec.specify`, the Reuse Decisions table in
`/atomicspec.plan`, the Reuse Context row (Directive 8) in `/atomicspec.tasks`, the duplicate-purpose
check in `/atomicspec.review`, and the functional-duplicate detection in `/atomicspec.cleanup`.

| Artifact | Path |
|----------|------|
| Compiled inventory | `specs/_inventory/inventory.yaml` (schema: `templates/inventory-template.yaml`) |
| Per-feature fragments | `specs/_inventory/features/<NNN-slug>.yaml` (written by `/atomicspec.implement` §4.5) |
| Codebase map | `specs/_inventory/codebase-map.md` (≤150 lines) |

## Modes

Parse `$ARGUMENTS`:

| Argument | Mode | Writes? |
|----------|------|---------|
| _(none)_ | **bootstrap** — brownfield scan → draft entries → user confirms → write | yes |
| `--refresh` | **refresh** — compile all fragments + rescan for drift → write | yes |
| `--check` | **check** — read-only drift report | **no** |
| `--roots <a,b,...>` | (optional, any writing mode) restrict the scan to these source roots | — |

If bootstrap is requested but `specs/_inventory/inventory.yaml` already exists, ask with
AskUserQuestion:

```
Question: "An inventory already exists (coverage: <partial|full>, <N> entries, generated <ts>). What now?"
Header: "Inventory"
Options:
  - Label: "Refresh it (Recommended)"
    Description: "Compile feature fragments and rescan for drift; keeps existing ids and purposes"
  - Label: "Re-bootstrap"
    Description: "Rescan everything and re-confirm purposes; existing ids are kept where paths match"
  - Label: "Cancel"
    Description: "Leave the inventory as it is"
```

## ⚠️ Principles

1. **Factual, not aspirational.** Entries describe code that exists today. Never add planned work.
2. **Purpose = the job, in one sentence.** "Lets an admin cancel a subscription and see the refund
   before confirming" — not "Subscription modal". A purpose that only restates the name is not done.
3. **Never writes application code, never deletes code.** Writes only under `specs/_inventory/`.
4. **Never writes the registry.** Stack facts discovered during the scan that are missing from
   `specs/_defaults/registry.yaml` are listed at the end with a suggestion to run
   `/atomicspec.registry` (Directive 7).
5. **Exempt from traceability.** Everything this command writes lives under `specs/`, which
   reverse-traceability never treats as orphan code. No task files, no Lifecycle Markers.
6. **Degrade, don't fail.** Unknown stack → generic grep scan + `coverage: partial`. No registry →
   infer stack from manifests. Empty repo (greenfield) → write an empty inventory with
   `coverage: full` and say so.
7. **Stable ids.** Once an id exists it is never renamed (other artifacts cite it). Moved files keep
   their id; the `path` is updated.

---

## Phase 0: Load Context

1. Read `specs/_defaults/registry.yaml` (if present): `architecture.*`, `backend.language`,
   `backend.framework`, `frontend.framework`, `target_platform.primary`, `mobile_framework`,
   `code_patterns.shared_types_location`, `conventions.files`. If absent, inspect manifests
   (`package.json`, `pyproject.toml`, `requirements.txt`, `go.mod`, `Cargo.toml`, `pom.xml`,
   `build.gradle*`, `*.csproj`, `pubspec.yaml`, `Podfile`, `composer.json`, `Gemfile`).
2. Read `templates/inventory-template.yaml` for the entry schema.
3. Read the existing `specs/_inventory/inventory.yaml` and every `specs/_inventory/features/*.yaml`
   (if present). Build an id → entry map and a path → id map.
4. List feature folders `specs/[0-9][0-9][0-9]-*/` — used to attribute `feature` (see Phase 2.3).

---

## Phase 1: Scan (bootstrap and refresh)

### 1.1 Source roots

Determine roots from the registry / manifests and the directory tree. Skip `node_modules`, `.venv`,
`venv`, `dist`, `build`, `.next`, `out`, `target`, `vendor`, `Pods`, `.git`, `coverage`, generated
clients, `specs/`, `.specify/`, `memory/`, and test folders (tests are not inventory entries).

### 1.2 Stack heuristics (find candidates per kind)

Use the matching row(s); a project may match several (monorepo).

| Stack | page / route | component | endpoint | service | store | dto | job |
|-------|--------------|-----------|----------|---------|-------|-----|-----|
| Next.js (app router) | `app/**/page.*`, `app/**/layout.*`, `middleware.*` | `components/**`, `app/**/_components/**` | `app/**/route.*`, `pages/api/**` | `lib/**`, `server/**`, `services/**` | `store/**`, `stores/**`, `*Context.tsx`, query-key factories | `types/**`, `contracts/**`, zod schemas | `cron/**`, `jobs/**`, `inngest/**`, `trigger/**` |
| React SPA (Vite/CRA) + router | `<Route path=` / `createBrowserRouter` / `routes.tsx` | `src/components/**` | — (see backend) | `src/services/**`, `src/api/**` | redux slices, zustand `create(`, jotai atoms | `src/types/**` | — |
| Vue / Nuxt | `pages/**`, `router/index.*` | `components/**` | `server/api/**` | `composables/**`, `services/**` | `stores/**` (pinia) | `types/**` | `server/tasks/**` |
| Angular | `*-routing.module.ts`, `app.routes.ts` | `*.component.ts` | — | `*.service.ts` | `*.store.ts`, NgRx `createReducer` | `*.model.ts`, `*.dto.ts` | — |
| SvelteKit | `src/routes/**/+page.*` | `src/lib/components/**` | `src/routes/**/+server.*` | `src/lib/server/**` | `src/lib/stores/**` | `src/lib/types/**` | — |
| Express / Fastify / NestJS / Hono | — | — | `router.get(` / `.post(` / `.put(` / `.patch(` / `.delete(`, `@Get(` `@Post(`… | `*.service.ts`, `services/**` | — | `*.dto.ts`, `class-validator` / zod schemas | `*.processor.ts`, bull/bullmq queues, `@Cron(` |
| FastAPI / Flask / Django | Django `urls.py` (pages), templates views | — | `@app.get(` `@router.post(` …, DRF viewsets, Flask `@bp.route(` | `services/**`, `use_cases/**`, repositories | — | Pydantic `BaseModel`, DRF serializers | Celery `@shared_task`, APScheduler, RQ |
| Spring / .NET | — | — | `@GetMapping` …, `[HttpGet]` …, minimal API `MapGet(` | `@Service`, `*Service.cs` | — | `record`/`class *Dto`, `*Request`, `*Response` | `@Scheduled`, `IHostedService`, Hangfire |
| Go / Rust web | — | — | `HandleFunc(`, `r.GET(`, `Router::new().route(` | packages named `service`/`usecase` | — | request/response structs | `cron.`, `tokio::spawn` workers |
| Rails / Laravel | `config/routes.rb`, `routes/web.php` + views | partials / Blade components | controllers + `routes/api.*` | `app/services/**` | — | serializers, form requests | `app/jobs/**` |
| iOS (SwiftUI/UIKit) | `struct * : View` used as screens, `UIViewController` subclasses, navigation destinations | reusable `View`s in `Components/` | — (API client calls) | `*Service.swift`, repositories | `ObservableObject` / `@Observable` stores | `Codable` request/response types | `BGTaskScheduler` tasks |
| Android (Compose/Views) | `@Composable` screens in nav graph, `Activity`/`Fragment` | reusable composables | — | repositories, use cases | `ViewModel`, `StateFlow` holders | `@Serializable` / Moshi data classes | `WorkManager` workers |
| React Native / Expo | `app/**` (expo-router), `Stack.Screen` / `Tab.Screen` names | `components/**` | — | `services/**`, `api/**` | redux/zustand/context | `types/**` | — |
| Flutter | `GoRoute(` / `MaterialPageRoute`, `*_screen.dart`, `*_page.dart` | `widgets/**` | — | `*_repository.dart`, `*_service.dart` | Bloc/Cubit, Riverpod providers | `@JsonSerializable` / freezed models | `workmanager` callbacks |

**Unknown stack (graceful degradation):** fall back to a generic grep pass — filenames containing
page, screen, view, route, controller, handler, service, store, dto, schema, job, worker, cron — plus HTTP verb
decorators/calls (`get(`, `post(`, `@Get`, `HandleFunc`). Set `sources.scan.method: grep` and force
`coverage: partial`. Tell the user which kinds could not be detected reliably.

Large codebases: if candidates exceed ~400, ask with AskUserQuestion whether to (a) inventory all,
(b) only pages/routes/endpoints/components (the kinds reuse checks hit most), or (c) only the
roots the user names. Anything skipped → `coverage: partial`.

### 1.3 Draft entries

For each candidate, draft: `id` (`<kind>-<kebab-name>`, de-duplicated with a numeric suffix if
needed), `kind`, `path`, `purpose`, `feature`, `status: active`, `related`.

**Inferring `purpose`** — read just enough of the file: exported name, route path / HTTP method,
props or parameters, called endpoints, visible headings/labels, docstrings, and the names of
handlers. Write one sentence starting with a verb phrase about the user or system job
("Lets…", "Returns…", "Sends…", "Keeps…", "Validates…"). If the job cannot be inferred with
confidence, prefix the purpose with `UNSURE:` — these are always shown to the user.

**`related`** — imports between candidates (page → components it renders, component → endpoints it
calls, endpoint → DTOs it returns, service → store). Keep it to direct edges, max 8 per entry.

---

## Phase 2: Mode-specific steps

### 2.1 Bootstrap — confirm in batches (HITL)

Present drafts grouped by kind, 10–15 per batch, as a compact table
(`id | path | purpose`), `UNSURE:` rows first. For each batch use AskUserQuestion:

```
Question: "Batch 2/7 — components (12). Are these purposes right?"
Header: "Confirm"
Options:
  - Label: "All correct"
    Description: "Accept the 12 entries as shown"
  - Label: "Edit some"
    Description: "I'll tell you which ids to change (purpose, kind, or drop)"
  - Label: "Skip this kind"
    Description: "Leave these out for now (coverage becomes partial)"
```

On "Edit some", apply the user's corrections verbatim (purpose wording is the user's call), then
move on. Entries still marked `UNSURE:` at the end are written **with** the prefix and force
`coverage: partial`.

`coverage: full` only if every source root was scanned with stack heuristics, no kind was skipped,
and no `UNSURE:` entries remain.

### 2.2 Refresh — compile fragments + detect drift

1. **Compile fragments**: for every `specs/_inventory/features/*.yaml`, merge entries into the map:
   new id → add; existing id → update `path`, `status`, `replaced_by`, `related` (union),
   and `purpose` only if the fragment's purpose differs (show the diff to the user in the summary).
   Record each fragment path in `sources.fragments`.
2. **Rescan** (Phase 1) and diff against the map:
   - **New unlisted files** (candidate path not in path → id map): draft entries and confirm them
     with the same batched AskUserQuestion as bootstrap.
   - **Deleted paths** (entry path no longer exists): if a same-name file exists elsewhere, propose
     a path move (keep id); otherwise set `status: deprecated` with `notes: "path removed <date>"`.
     Never drop the entry — downstream artifacts may cite the id.
   - **Duplicate ids** (same id from two sources with different paths): keep the older id on the
     older path, re-id the newer one with a numeric suffix, list both in the summary.
   - **Duplicate paths** (two ids on the same path/operation): keep the id with the earliest
     `feature`, mark the other `status: deprecated` + `replaced_by`.
3. Do NOT delete or rewrite fragment files.

### 2.3 Feature attribution

`feature` = the `NNN-slug` folder whose task files (`specs/NNN-*/tasks/T-*.md`) or fragment list the
path; otherwise `pre-atomic-spec`. Do not read spec.md / plan.md bodies for this — task files,
traceability.md, and fragments are enough.

### 2.4 Check — read-only report

Run Phase 0, a fragment compile **in memory**, and the Phase 1 rescan, then print (no writes):

```
══════════════════════════════════════════════════════════════
INVENTORY CHECK  (read-only)
══════════════════════════════════════════════════════════════
Inventory: specs/_inventory/inventory.yaml  coverage: partial  generated: <ts>
Entries: <N> active, <M> deprecated
Uncompiled fragments:   <k>  (run /atomicspec.inventory --refresh)
New unlisted files:     <a>  (top 10 listed below)
Missing paths:          <b>
Duplicate ids / paths:  <c> / <d>
UNSURE purposes:        <e>
Possible same-purpose groups: <f>  (see /atomicspec.cleanup "Functional duplicates")
══════════════════════════════════════════════════════════════
```

Exit after the report. If no inventory exists, say so and recommend bootstrap.

---

## Phase 3: Write (bootstrap and refresh only)

1. Write `specs/_inventory/inventory.yaml` following `templates/inventory-template.yaml`: header
   (`version: 1`, `generated: <ISO-UTC>`, `coverage`, `sources`), then `entries:` sorted by
   `kind` then `id`. Remove the template's example entries. Create `specs/_inventory/features/`
   (empty is fine) so `/atomicspec.implement` has a place to write fragments.
2. Write `specs/_inventory/codebase-map.md` using the outline in the template (Structure /
   Architecture / Conventions / Integrations / Concerns), **≤150 lines**. On refresh, rewrite it
   only if roots, layers, or integrations changed; otherwise leave it.
   "Concerns" lists possible same-purpose groups, deprecated entries still imported, and
   `UNSURE:` counts — facts only, no fixes.
3. Validate: YAML parses; ids unique and kebab-case; every `kind` is in the enum; every `status` is
   `active|deprecated`; every `replaced_by` / `related` id exists.

## Phase 4: Report

```
══════════════════════════════════════════════════════════════
INVENTORY <BOOTSTRAPPED|REFRESHED>
══════════════════════════════════════════════════════════════
specs/_inventory/inventory.yaml   <N> entries   coverage: <partial|full>
specs/_inventory/codebase-map.md  <lines> lines
By kind: page <a> · route <b> · component <c> · endpoint <d> · service <e> · store <f> · dto <g> · job <h>
Fragments compiled: <k>   Added: <x>   Deprecated: <y>   Moved: <z>
Registry gaps noticed (not written): <list or "none"> → /atomicspec.registry
Next: /atomicspec.specify will now run its Reuse & Overlap scan against this inventory.
══════════════════════════════════════════════════════════════
```

If `coverage: partial`, add: "Reuse scans will also grep the codebase until coverage is full."

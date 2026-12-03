---
description: Generate atomic task files in tasks/ directory with index.md and traceability.md (Atomic Traceability Model)
handoffs:
  - label: Analyze For Consistency
    agent: atomicspec.analyze
    prompt: Run a project analysis for consistency
    send: true
  - label: Implement Project
    agent: atomicspec.implement
    prompt: Start the implementation in phases
    send: true
scripts:
  sh: scripts/bash/check-prerequisites.sh --json --check-gates --gate-context tasks
  ps: scripts/powershell/check-prerequisites.ps1 -Json -CheckGates -GateContext tasks
---

## User Input

```text
$ARGUMENTS
```

You **MUST** consider the user input before proceeding (if not empty).

## ⛔ MANDATORY STRUCTURAL REQUIREMENTS

**STOP. Read this section before generating ANY output.**

Per Constitution Article IX, this command has NON-NEGOTIABLE constraints:

| Constraint | Required | Forbidden |
|------------|----------|-----------|
| Task storage | `tasks/` directory with `T-XXX-[name].md` files | Single `tasks.md` file |
| Dashboard | `index.md` in FEATURE_DIR | No navigation file |
| Traceability | `traceability.md` mapping requirements ↔ tasks | Unmapped tasks |
| Task content | All 4 elements (ID, Mapping, Detail, Verification) | Incomplete tasks |

**If you are about to create a file called `tasks.md`, STOP. You are violating the Constitution.**

## Outline

### 1. Setup & Gate Compliance Check

Run `{SCRIPT}` from repo root. This script will:
1. Parse FEATURE_DIR and AVAILABLE_DOCS list
2. **Automatically validate gate criteria** (spec.md, plan.md, HITL approval)
3. **BLOCK execution if gates fail** - you will see error output

If the script outputs gate failures, report them to the user and **DO NOT PROCEED**.

### 1.25 Phase 1 Prelude — Efficiency Hint (v0.4+) _(advisory)_

Run: `atomicspec select-model --phase coordinator`

If a non-empty model name is printed, the project has configured an advisory tier for coordinator-role turns like task generation; agents that support per-turn model selection (Claude Code subagent `Task` tool) MAY honor it. If the command prints nothing, `advisor_enabled` is `false` (v0.4 default) — proceed with default behavior; byte-for-byte v0.3 compatibility is preserved.

Advisory only: does not affect Directive 3 pinning (task generation is not yet under Context Pinning; that begins at `/atomicspec.implement`), gate criteria, atomic task naming (Directive 2), or embedded-context generation (Directive 8). Per-feature measurement lands in a later release.

### 1.5 Load Project Defaults Registry

**Per Constitution Article IX, Directive 7 - Load registry before generating tasks.**

**See also**: `.specify/knowledge/_platform-resolution.md` for registry validation requirements.

Read `specs/_defaults/registry.yaml` to ensure tasks follow project standards:

1. **Extract relevant standards for task generation**:
   - `architecture.*` - System pattern, layers (determines task structure)
   - `code_patterns.*` - Data access, DI patterns (affects implementation steps)
   - `conventions.*` - File naming, function naming for task file paths
   - `backend.*` - Language/framework for verification commands
   - `frontend.*` - Framework for component task patterns
   - `database.*` - Query style, naming for database tasks
   - `testing.*` - Test framework for verification commands
   - **(v0.6+)** `code_patterns.{dto_strategy,mapping_approach,shared_types_location,validation_boundary}` - DTO / contract rules (embedded in Project Standards of API, DTO, data-model and validation tasks)
   - **(v0.6+)** `frontend.state_architecture` - server-cache vs global-store split (embedded in frontend/mobile tasks that touch state or data fetching)
   - **(v0.6+)** `testing.approach` - `test_first` turns on red/green pairing (Section 4.2.5); `test_after` / null / missing = pre-v0.6 behavior
   - **(v0.6+)** `ui_specs.visual_direction.brief_path` - design brief location for the Design Slice (default `specs/_defaults/design-brief.md`)

   Missing v0.6 keys = null. Never prompt for a migration here; null keys simply produce no extra rows (graceful degradation).

2. **Apply to task generation**:
   - Use registry conventions for file paths in tasks (e.g., `kebab-case` vs `snake_case`)
   - Use registry test framework in verification commands (e.g., `npm test` vs `pytest`)
   - Reference registry patterns when specifying implementation steps

3. **Include registry reference in tasks** (when applicable):
   ```markdown
   ### Project Standards (from registry)
   - Architecture: [architecture.pattern], [architecture.layers]
   - Code Patterns: [code_patterns.data_access], [code_patterns.error_handling]
   - Naming: [conventions.files] for files, [conventions.variables] for code
   - Testing: [testing.unit_framework]
   ```

4. **Architecture affects task structure**:
   - `architecture.layers: clean` → Tasks should specify which layer (use case, entity, interface)
   - `architecture.layers: vertical_slice` → Tasks organized by feature folder
   - `code_patterns.data_access: repository` → Include repository interface + implementation tasks
   - `code_patterns.error_handling: result_type` → Verification should check Result returns
   - **(v0.6+)** `architecture.layers` set (not null / `none`) → offer the boundary-lint Setup task (Section 4.2.6)

### 2. Load Design Documents

Read from FEATURE_DIR:
- **Required**: plan.md (tech stack, libraries, structure), spec.md (user stories with priorities)
- **Optional**: data-model.md (entities), contracts/ (API endpoints), research.md (decisions)

**Optional v0.6+ inputs** (read here, at generation time, so the implementer never has to — Directive 8). Each one is optional; when absent, the matching Embedded Context row degrades as described in Section 4.2.2:

| Input | Used for |
|-------|----------|
| plan.md `**UI Feature**: yes\|no` (Technical Context) | Decides whether UI tasks exist at all (`no` → no Design Slice anywhere). Absent field = legacy feature → classify UI tasks by Target Layer + file paths |
| plan.md `## Reuse Decisions` | Reuse Context rows (`Reuse` / `Extend` decisions with existing ids) |
| `FEATURE_DIR/screens.md` (columns `Screen \| Purpose \| Route \| States \| API touchpoints \| RBAC`) | Routes and screen states (default / empty / loading / error) for UI tasks (Design Slice state requirements) |
| plan.md `## Visual Direction` | Feature-level visual notes (extensions to the brief) for the Design Slice |
| `specs/_defaults/design-brief.md` (or `ui_specs.visual_direction.brief_path`) | Design Slice |
| `specs/_inventory/inventory.yaml` + `specs/_inventory/features/*.yaml` | Reuse Context. If `inventory.yaml` has `coverage: partial`, "no entry" ≠ "no code" — also grep (R16) |

### 3. Extract Requirements Inventory

From `spec.md`, create a requirements table:

| Req ID | Requirement | User Story | Priority | Acceptance Criteria |
|--------|-------------|------------|----------|---------------------|
| FR-001 | ... | US1 | P1 | Given/When/Then |
| FR-002 | ... | US1 | P1 | Given/When/Then |

### 4. Create Atomic Task Structure

**CRITICAL: Do NOT create a single tasks.md file.**

#### 4.0 Pre-flight: detect unfinished earlier work (v0.3+, per Constitution Directive 9)

Run `stamp-lifecycle status` on `$FEATURE_DIR/spec.md` AND `$FEATURE_DIR/plan.md` AND `$FEATURE_DIR/clarify-log.md` (last one only if it exists — clarify is optional). If ANY reports `state=authoring_in_progress`, abort:

> "Unfinished work detected in <phase> (artifact: <path>, started <ts> by <provider>). Finish /atomicspec.<phase> before generating tasks."

This is the lightweight cross-phase guard. Full Orientation (with the three-outcome menu) runs only in `/atomicspec.implement`.

#### 4.1 Create tasks/ Directory

```bash
mkdir -p "$FEATURE_DIR/tasks"
```

#### 4.2 Generate Individual Task Files

For EACH task, create a separate file in `tasks/`:

**File naming**: `T-XXX-[action]-[subject].md`

**Task number ranges**:
| Phase | Range | Purpose |
|-------|-------|---------|
| Setup | T-001 to T-009 | Project initialization |
| Foundation | T-010 to T-019 | Core models, base infrastructure |
| US1 (P1) | T-020 to T-036 | User Story 1 - MVP features |
| US1 Wiring | T-037 to T-039 | **Wire US1: routes, nav, stores** |
| US2 (P2) | T-040 to T-056 | User Story 2 features |
| US2 Wiring | T-057 to T-059 | **Wire US2: routes, nav, stores** |
| US3 (P3) | T-060 to T-076 | User Story 3 features |
| US3 Wiring | T-077 to T-079 | **Wire US3: routes, nav, stores** |
| Cross-cutting | T-080 to T-089 | Shared concerns (auth, error handling) |
| Final Verification | T-090 to T-099 | End-to-end integration tests |
| Review fix tasks (v0.6+) | T-100 to T-199 | Review fix tasks (appended by /atomicspec.review; shared by visual + conformance) |
| Change tasks (v0.6+) | T-200 to T-299 | Change tasks (appended by /atomicspec.change) |

**T-100–T-299 are NEVER generated by `/atomicspec.tasks`.** They are appended later, one at a time, through the script-backed path in [Append-only Task Registration (v0.6+)](#append-only-task-registration-v06). If you are about to write a file numbered T-100 or higher during this command, STOP — that is a generation error.

**⚠️ WIRING TASKS ARE MANDATORY** - Every user story MUST have wiring tasks that:
- Register backend routes in the main app file
- Add frontend routes to the app router
- Add navigation links to sidebar/nav components
- Connect frontend stores/hooks to backend endpoints

Wiring tasks keep the T-X37–T-X39 slots by convention, but from v0.6 they are identified by the field `**Task Target**: wiring`, not by their number (see 4.2.0).

#### 4.2.0 Task Target, Target Layer and TDD Phase (v0.6+)

Every task file carries three classification fields. Downstream tooling (verify-depth in 4.5, implement's TDD handling, review) reads the **fields**, never the task number.

| Field | Values | Meaning |
|-------|--------|---------|
| `**Task Target**:` | `feature` \| `wiring` \| `unit_test` \| `integration_test` \| `e2e_test` \| `setup` \| `review_fix` \| `change` | WHAT kind of task this is. `/atomicspec.tasks` only emits `feature`, `wiring`, `unit_test`, `integration_test`, `e2e_test`, `setup`. `review_fix` (T-100–T-199) and `change` (T-200–T-299) are written only via Append-only Task Registration. |
| `**Target Layer**:` (Implementation Context) | `backend` \| `frontend` \| `mobile` \| `shared` | WHERE the code lives — drives wiring checklist, wiring matrix and verification template selection. Classified by the Target Layer Classification Rules below. (Before v0.6 this value was also called "Task Target"; it is renamed so the two meanings no longer collide.) |
| `**TDD Phase**:` | `red` \| `green` \| `n/a` | Test-first pairing (Section 4.2.5). `n/a` unless `testing.approach: test_first` paired this task. |

Classification rules for `Task Target`:
- Task lives in a Wire-USn slot, or only updates existing files to register/route/navigate/connect → `wiring`
- Task's primary output is a test file → `unit_test` / `integration_test` / `e2e_test` (matches the Test Strategy layer, Step 1c)
- Task is in T-001–T-009 and only scaffolds/configures → `setup`
- Everything else → `feature`

**Legacy fallback**: task files written before v0.6 have no `**Task Target**:` header line (or use `Task Target` to mean the layer). Consumers treat a missing/layer-valued `Task Target` as unknown and fall back to the old numbering: T-037–T-039, T-057–T-059, T-077–T-079 = wiring; everything else = feature; TDD Phase = `n/a`.

**Each task file MUST contain**:

```markdown
# T-XXX-[task-name]

**Status**: Pending
**Created**: [DATE] | **Completed**: N/A
**Task Target**: [feature | wiring | unit_test | integration_test | e2e_test | setup — see 4.2.0]
**TDD Phase**: [red | green | n/a — see 4.2.5]

## Implementation Context

<!--
  This section is set during task generation from plan.md and registry.yaml.
  During /atomicspec.implement, this is the AUTHORITATIVE source for platform
  and subagent configuration. DO NOT read plan.md or registry during implementation.
-->

- **Platform**: [web/mobile/both - from plan.md Platform field]
- **Target Layer**: [backend/frontend/mobile/shared - see Target Layer Classification below]
- **Mobile Framework**: [native/react-native/flutter - if mobile, else N/A]
- **Mobile Platforms**: [ios/android/both - if mobile, else N/A]
- **Subagents Enabled**: [yes/no - from plan.md Planning Configuration]
- **Available Subagents**: [list from plan.md, filtered to task domain]

## Requirement Mapping

| Requirement | Description | Priority |
|-------------|-------------|----------|
| FR-XXX | [Exact text from spec.md] | P[N] |

**User Story**: US-X: [Story title]

## Task Objective

[Single sentence objective]

## Technical Implementation Detail

### Files to Modify/Create
- `[exact/path/to/file.ext]` - [what changes]

### Dependencies
- [T-XXX-dep](./T-XXX-dep.md) - [why needed]
<!-- (v0.6+) A `TDD Phase: green` task ALWAYS lists its paired red test task here (Section 4.2.5). -->

<!--
  Cross-Target Dependency Auto-Generation Rules:
  When generating tasks, automatically create dependency edges for these patterns:

  1. API Producer/Consumer: If a backend task produces an endpoint (e.g., T-020 creates
     POST /api/users) and a frontend task consumes it (e.g., T-030 calls POST /api/users),
     add T-020 as a dependency of T-030.

  2. Shared Type Consumer: If a shared task defines a type/interface (e.g., T-010 creates
     UserDTO in contracts/) and a backend or frontend task imports it, add T-010 as a
     dependency of the consuming task.

  3. Migration Before Seed: If a backend task creates a migration (e.g., T-011 creates
     users table) and another task seeds data into that table, add T-011 as a dependency
     of the seed task.

  Single-Platform Exception: If the project has only ONE platform (e.g., backend-only
  API with no frontend), skip API producer/consumer dependency generation since there
  is no cross-target consumption.
-->

### Implementation Steps
1. [Specific action]
2. [Next action]
3. [Final action]

### Acceptance Criteria
- [ ] [Testable criterion]

### Test Strategy Slice (v0.5+, if applicable)

<!--
  CONSTITUTION ARTICLE IX, DIRECTIVE 8 (Test Strategy Slice row, v0.5+):
  Include this block for test-writing tasks (Task Target ∈ {unit_test,
  integration_test, e2e_test}). Extracted at task-generation time by
  /atomicspec.tasks Step 1c from the matching row in plan.md's `## Test
  Strategy` table.

  The implementer respects Directive 3 Context Pinning — they never
  read plan.md. All test-strategy context they need is embedded HERE.

  Omit this section for feature tasks with no test adjacency, OR when
  plan.md `## Test Strategy` was skipped (testing.enabled: false/null).
-->

- **Layer**: [Frontend Unit | Backend Unit | Backend Integration | E2E | Cross-Cutting]
- **Test Type**: [unit | integration | e2e | a11y | perf | security]
- **Tool**: [framework name OR `MANUAL-CONFIGURE — no subagent matched X`]
- **Coverage Target**: [%]
- **Subagent Reference**: [.specify/subagents/testing/... path OR `(none — configure manually)`]
- **Rationale**: [why this layer needs this type of test — one line]

### Design Slice (from design brief) — v0.6+

<!--
  DIRECTIVE 8 (Design Slice row, v0.6+). REQUIRED for UI tasks; omit for
  non-UI tasks. Built by Section 4.2.2 step 6. Cap ~25 lines.
  No brief → the degraded block from 4.2.2 step 6 (never omit for a UI task).
-->

- **Tokens**: [token name = value, only those this component needs]
- **Do / Don't**: [from brief §12, incl. banned clichés]
- **States**: [from brief §11 + screens.md for this component/screen]
- **Visual acceptance**: [from brief §13, checkable items]

### Reuse Context (from inventory) — v0.6+

<!--
  DIRECTIVE 8 (Reuse Context row, v0.6+). Built by Section 4.2.2 step 7.
  Use / extend these — NEVER re-create them. Cap 10 entries.
  No inventory → "Reuse Context: grep-based (no inventory)" + grep hits.
-->

| Id | Kind | Path | Purpose | Decision |
|----|------|------|---------|----------|
| [inventory id] | [kind] | [path] | [one-sentence purpose] | [Reuse \| Extend] |

### Wiring Checklist (if applicable)

<!--
  CRITICAL: If this task creates a new file, it MUST specify what existing files
  need to be updated to "wire" the new file into the application.

  Include ONLY the checklist matching the Target Layer + Platform.
-->

<!--
  ### Target Layer Classification Rules

  Classify each task's Target Layer based on the files it creates/modifies.
  (Pre-v0.6 task files called this value "Task Target"; see 4.2.0.)

  **Path-Based Classification (primary - check first):**

  | Path pattern | Target Layer |
  |--------------|-------------|
  | routes/, controllers/, models/, migrations/, middleware/, server/, backend/ | backend |
  | screens/, views/, widgets/, app/ui/, lib/ui/ | mobile |
  | pages/, components/, hooks/, stores/, frontend/ | frontend |
  | contracts/, shared/, types/, interfaces/, dto/ | shared |

  **Keyword Fallback (if no path match):**

  | Task objective keywords | Target Layer |
  |-------------------------|-------------|
  | "API endpoint", "route handler", "database", "migration", "server" | backend |
  | "screen", "widget", "native view", "navigation (mobile)" | mobile |
  | "page", "component", "hook", "store", "UI (web)" | frontend |
  | "contract", "DTO", "shared type", "interface definition" | shared |

  ### Wiring Checklist Selection Rule

  Based on Target Layer + Platform from plan.md:

  | Target Layer | Platform | Checklist |
  |-------------|----------|-----------|
  | backend | ANY | Web (backend items only) |
  | frontend | ANY | Web (frontend items only) |
  | mobile | ios | iOS Native checklist |
  | mobile | android | Android Native checklist |
  | mobile | react-native | React Native checklist |
  | mobile | flutter | Flutter checklist |
  | shared | ANY | NONE - shared tasks have no wiring checklist |

  Single-Platform Override: If the project has only one platform (e.g., backend-only
  API with no frontend), the sole platform's checklist applies to all non-shared tasks
  regardless of Target Layer classification.

  NEVER include all platform checklists in a single task.
  Delete the checklists that do not match the Target Layer + Platform.
-->

**Web:** (include only if platform=web)
- [ ] Route registered in main app file (if backend route)
- [ ] Page added to app router (if frontend page)
- [ ] Navigation link added (if user-facing page)
- [ ] Store/hook connected to API endpoint (if API endpoint)
- [ ] Component rendered by parent (if new component)

**iOS Native:** (include only if platform=ios)
- [ ] View added to NavigationStack/TabView
- [ ] Deep link route in onOpenURL handler
- [ ] Entitlement added (if capability needed)
- [ ] Permission description in Info.plist

**Android Native:** (include only if platform=android)
- [ ] Activity registered in AndroidManifest.xml
- [ ] Screen in NavHost/Navigation graph
- [ ] Permission in manifest (if needed)
- [ ] ProGuard rule (if new dependency)

**React Native:** (include only if platform=react-native)
- [ ] Screen in Navigator (Stack/Tab/Drawer)
- [ ] Deep link in linking config
- [ ] Native module linked (pod install + gradle)

**Flutter:** (include only if platform=flutter)
- [ ] Route in MaterialApp/GoRouter
- [ ] Dependency in pubspec.yaml

## Inventory Entries

<!--
  (v0.6+) What this task ADDS to the project inventory. /atomicspec.implement
  §4.5 copies these rows into specs/_inventory/features/<NNN-slug>.yaml
  without reading anything else. Kind ∈ page | route | component | endpoint |
  service | store | dto | job. Purpose = ONE sentence: the job it does.
  Nothing inventory-worthy → write the single line "None".
-->

| Kind | Path | Purpose |
|------|------|---------|
| [kind] | [exact/path/or/route] | [one sentence] |

## Verification Command

**Command**: `[EXACT executable command - NO placeholders]`

<!--
  Keep the command on ONE `**Command**:` line — scripts/*/tdd-red-check and
  /atomicspec.implement read this line (backticks are stripped). A multi-step
  setup may follow in a fenced block, but the line above is what is executed.
-->

**Expected Output**:
\`\`\`
[What success looks like]
\`\`\`

## Completion Checklist
- [ ] Implementation complete
- [ ] Acceptance criteria met
- [ ] Verification passes
- [ ] Wiring checklist complete (if applicable)
- [ ] Updated traceability.md
```

#### 4.2.1 Wiring Requirements (MANDATORY)

⚠️ **CRITICAL: This section prevents the #1 cause of incomplete implementations.**

For EVERY task that creates a new artifact, you MUST either:
1. Include wiring steps in the same task, OR
2. Create a dedicated wiring task that depends on it

**Wiring Matrix - What Creates What Updates:**

### Wiring Matrix Platform Selection

Based on Target Layer, select the corresponding matrix:
- `backend` + ANY platform -> "Web Platform" matrix (backend rows only)
- `frontend` + ANY platform -> "Web Platform" matrix (frontend rows only)
- `mobile` + `ios` -> "iOS Native Platform" matrix
- `mobile` + `android` -> "Android Native Platform" matrix
- `mobile` + `react-native` -> "React Native Platform" matrix
- `mobile` + `flutter` -> "Flutter Platform" matrix
- `shared` -> SKIP (shared tasks do not have wiring matrices)

Include ONLY the relevant matrix. Do NOT include all platforms.

*Web Platform:* (include only if platform=web)
| When You Create... | You MUST Also Update... |
|-------------------|------------------------|
| Backend route file (`routes/clients.py`) | Main app file to register router (`main.py`, `app.py`) |
| Frontend page (`pages/clients/page.tsx`) | App router config, navigation component |
| API endpoint | Frontend store/hook to call it |
| New component | Parent component to render it |
| Database model | Migration file, optionally seed data |
| New service | Dependency injection / service registry |
| Environment variable usage | `.env.example`, deployment configs |

*iOS Native Platform:* (include only if platform=ios)
| When You Create... | You MUST Also Update... |
|-------------------|------------------------|
| View/ViewController (`ClientsView.swift`) | NavigationStack, TabView if top-level |
| API service (`ClientsService.swift`) | Dependency container, environment object |
| Core Data model | `.xcdatamodeld` file, generate classes |
| Push notification handler | `AppDelegate` / `UNUserNotificationCenter` setup |
| Deep link handler | `onOpenURL` modifier, URL scheme in Info.plist |
| StoreKit product | `.storekit` configuration file |
| Capability (Push, IAP, etc.) | `.entitlements` file |
| Permission usage | `NS*UsageDescription` in Info.plist |

*Android Native Platform:* (include only if platform=android)
| When You Create... | You MUST Also Update... |
|-------------------|------------------------|
| Activity/Fragment | `AndroidManifest.xml` registration |
| Composable screen (`ClientsScreen.kt`) | `NavHost` routes, BottomNavigation if top-level |
| ViewModel | Hilt/Koin module for DI |
| Room entity | `@Database` entities list, migration |
| Deep link handler | Intent filter in `AndroidManifest.xml` |
| Billing product | Play Console product IDs |
| Permission | `<uses-permission>` in manifest |
| New dependency with reflection | ProGuard/R8 keep rules |

*React Native Platform:* (include only if platform=react-native)
| When You Create... | You MUST Also Update... |
|-------------------|------------------------|
| Screen component (`ClientsScreen.tsx`) | Navigator (Stack/Tab/Drawer) |
| API hook (`useClients.ts`) | Parent component to call it |
| Native module | iOS Podfile (`pod install`), Android gradle |
| Deep link route | Linking config, iOS Info.plist, Android manifest |
| Push notifications | iOS entitlements, Android manifest |
| Environment variable | `.env`, `react-native-config` |

*Flutter Platform:* (include only if platform=flutter)
| When You Create... | You MUST Also Update... |
|-------------------|------------------------|
| Screen widget (`clients_screen.dart`) | MaterialApp routes OR GoRouter |
| Repository/Service | `GetIt`/`Provider` registration |
| Drift/Hive model | Schema version, migration |
| Deep link route | GoRouter paths, iOS/Android configs |
| Platform channel | iOS `AppDelegate`, Android `MainActivity` |
| Package dependency | `pubspec.yaml`, run `flutter pub get` |

**Wiring Task Template:**

For each User Story, the LAST task(s) in its range (T-X37 to T-X39) should be wiring tasks, each carrying `**Task Target**: wiring` in its header (v0.6+; the examples below abbreviate the header):

**Web Wiring Example:**
```markdown
# T-037-wire-us1-backend

## Task Objective
Register all US1 backend routes and verify API accessibility.

## Files to Update (NOT create)
- `backend/main.py` - Add: `app.include_router(feature_router, prefix="/api/feature")`
- `backend/app/routes/__init__.py` - Export new router

## Verification Command
curl -s http://localhost:8000/api/feature/health | jq '.status == "ok"'
```

```markdown
# T-038-wire-us1-frontend

## Task Objective
Add US1 pages to router and navigation.

## Files to Update (NOT create)
- `frontend/src/App.tsx` - Add Route for /feature
- `frontend/src/components/Sidebar.tsx` - Add "Feature" nav link
- `frontend/src/stores/featureStore.ts` - Connect to /api/feature endpoint

## Verification Command
# Start frontend, navigate to /feature, verify page loads
npm run dev & sleep 5 && curl -s http://localhost:3000/feature | grep -q "Feature Page"
```

**iOS Native Wiring Example:**
```markdown
# T-037-wire-us1-navigation

## Task Objective
Add US1 views to navigation stack and tab bar.

## Files to Update (NOT create)
- `App/Navigation/MainTabView.swift` - Add FeatureTab case and view
- `App/Navigation/AppCoordinator.swift` - Register feature navigation flow
- `App/Info.plist` - Add deep link URL scheme (if applicable)

## Verification Command
xcodebuild -scheme App -destination 'platform=iOS Simulator,name=iPhone 15' build 2>&1 | grep "BUILD SUCCEEDED"
```

**Android Native Wiring Example:**
```markdown
# T-037-wire-us1-navigation

## Task Objective
Add US1 screens to navigation graph and bottom navigation.

## Files to Update (NOT create)
- `app/src/main/java/.../navigation/NavGraph.kt` - Add composable route
- `app/src/main/java/.../ui/BottomNavBar.kt` - Add FeatureTab item
- `app/src/main/AndroidManifest.xml` - Register deep link intent filter (if applicable)

## Verification Command
./gradlew assembleDebug 2>&1 | grep "BUILD SUCCESSFUL"
```

**React Native Wiring Example:**
```markdown
# T-037-wire-us1-navigation

## Task Objective
Add US1 screens to navigator and tab bar.

## Files to Update (NOT create)
- `src/navigation/AppNavigator.tsx` - Add FeatureScreen to Stack.Navigator
- `src/navigation/TabNavigator.tsx` - Add Feature tab
- `src/navigation/linking.ts` - Add feature deep link route

## Verification Command
npx react-native bundle --entry-file index.js --platform ios --dev false --bundle-output /tmp/test.bundle 2>&1 | grep -v "^$"
```

**Flutter Wiring Example:**
```markdown
# T-037-wire-us1-navigation

## Task Objective
Add US1 routes to GoRouter and bottom navigation.

## Files to Update (NOT create)
- `lib/router/app_router.dart` - Add GoRoute for /feature
- `lib/widgets/bottom_nav.dart` - Add Feature destination
- `lib/router/deep_links.dart` - Add feature path (if applicable)

## Verification Command
flutter analyze && flutter build apk --debug 2>&1 | grep "Built"
```

**DO NOT proceed to Section 4.3 until every User Story has wiring tasks.**

#### 4.2.2 Embed Context into Task Files (MANDATORY)

⚠️ **CRITICAL: This section enables self-contained implementation (Constitution Directive 8).**

Per the Knowledge Wiring Plan, during `/atomicspec.implement`, Context Pinning prevents subagents from reading:
- `plan.md`, `spec.md`
- `.specify/knowledge/stations/*`
- `.specify/subagents/*`
- Other task files

**Therefore, ALL context must be embedded INTO each task file during generation.**

**Context Embedding Process:**

1. **Load Registry Standards** (if `specs/_defaults/registry.yaml` exists):
   ```markdown
   ### Project Standards (from registry)
   | Key | Value |
   |-----|-------|
   | `architecture.pattern` | [value from registry] |
   | `architecture.layers` | [value from registry] |
   | `code_patterns.data_access` | [value from registry] |
   | `code_patterns.error_handling` | [value from registry] |
   | `database.tenancy_model` | [value from registry] |
   | `conventions.files` | [value from registry] |
   ```

   **(v0.6+) Add these rows when relevant to the task** (skip keys that are missing/null in the registry unless the task depends on them — then embed `null — follow plan.md: <the decision plan.md / data-model.md records>`):

   | Task touches | Extra rows |
   |--------------|------------|
   | API handlers, contracts, DTOs, data-model entities, input validation, mappers | `code_patterns.dto_strategy`, `code_patterns.mapping_approach`, `code_patterns.shared_types_location`, `code_patterns.validation_boundary` |
   | Frontend/mobile state, stores, data fetching, caching | `frontend.state_architecture` (+ `frontend.state_management` / data-fetching key if set) |
   | Paired TDD task (`TDD Phase` ≠ `n/a`) | `testing.approach` |

   If registry doesn't exist: Note "No registry - using plan.md decisions"

2. **Load Domain Rules** based on task type (DYNAMIC DISCOVERY):

   **⚠️ Follow `templates/commands/_subagent-discovery.md`. DO NOT hard-code agent names here.**

   Run the shared discovery protocol to pick an agent for this task:

   1. Scan `.specify/subagents/` for `**/*.md` files (excluding `_*`) and read each agent's YAML frontmatter.
   2. Derive task keywords from the task's objective, file paths, and technical terms.
   3. Score each agent's `description` against the keywords; pick the highest scorer.
   4. **Load the matched agent** and extract:
      - Key patterns/rules (e.g., "Every query MUST filter by tenant_id")
      - Required checks (e.g., "No naked queries")
      - Gate criteria checklist
   5. **If no agent matches above the threshold**, fall back to `.specify/knowledge/stations/00-station-map.md` and extract rules from the relevant station.
   6. **If neither subagent nor station exists**: Note "No domain knowledge - using plan.md decisions" in the task and continue.

   See `templates/commands/_subagent-discovery.md` for the complete scoring rules and graceful-degradation behavior.

3. **Load API Context** (if task involves API):
   - Read `FEATURE_DIR/contracts/*.yaml` or `contracts/*.md`
   - Extract relevant endpoint signatures
   - Embed as YAML snippet in task file

4. **Load Feature Summary**:
   - Read `plan.md` (this is during /atomicspec.tasks, not /atomicspec.implement)
   - Extract one-paragraph feature summary
   - Embed in task file

5. **Load Gate Criteria**:
   - From the subagent loaded in step 2
   - Extract the "Gate Criteria" checklist
   - Embed as checkboxes in task file

6. **Build the Design Slice** (v0.6+, Directive 8 — UI tasks only):

   **Is it a UI task?** If plan.md has `**UI Feature**: no` → no task is a UI task. Otherwise a task is a UI task when its Target Layer is `frontend` or `mobile` AND it creates or modifies a page, screen, view, widget, component, layout, navigation element or style file. Backend, shared and pure test tasks are never UI tasks (e2e tasks that assert visual states may optionally carry the slice).

   **Source**: the brief at `ui_specs.visual_direction.brief_path` (default `specs/_defaults/design-brief.md`). Read it now — the implementer will not (Context Pinning). Extract ONLY what this task's component/screen needs:
   - **Tokens** — names AND values from the brief's YAML front matter (colors in use incl. dark values when dark mode is in scope, the type steps used, spacing, rounded, elevation, motion). Never embed a token name without its value.
   - **Do / Don't** — from §12 Do's and Don'ts, always including the banned clichés list.
   - **States** — from §11 Components & States for the component kinds involved, plus the screen's states from `screens.md` if present (empty / loading / error / …).
   - **Visual acceptance** — the §13 Visual Acceptance Criteria items that apply to this screen/component, written as checkable bullets.

   If plan.md has a `## Visual Direction` section that extends the brief for this feature, apply its additions (the brief's tokens still win on conflict).

   **Cap**: ~25 lines. Prefer the tokens and criteria this task actually touches over completeness.

   **No brief** → embed exactly this degraded block (≤8 rule lines, condensed from `.specify/subagents/design/visual-direction.md` IMPLEMENTER UI RULES), plus any `ui_specs.*` registry values that are set (component library, design-system approach, tokens format, dark mode, a11y target):

   ```markdown
   ### Design Slice (from design brief) — v0.6+
   No design brief — follow ui_specs + visual-direction implementer rules
   1. Semantic tokens only — no raw hex/rgb/px or Tailwind arbitrary values (`bg-[#..]`, `p-[13px]`) in components.
   2. Fixed scales: 5–7 type sizes, spacing on a 4/8px base, 1–2 font families chosen for the subject.
   3. Palette: neutrals + one primary + one accent + semantic success/warning/error; hierarchy by weight/color/spacing before size; body < ~80ch.
   4. One signature element per screen; no decorative gradients, glows or hover-on-everything.
   5. Banned clichés: purple-gradient-on-white, cream+terracotta, near-black+acid-green, tracked ALL-CAPS eyebrows, fake 01/02/03 markers, uniform gradient SaaS card grids, fade-in on every section.
   6. States: interactive = hover, focus-visible, disabled, loading; data views = empty, loading, error.
   7. A11y: WCAG AA contrast, keyboard + visible focus, prefers-reduced-motion, touch targets ≥ 44px; motion only for feedback with tokenised timing.
   8. Copy: specific verbs, errors state problem + fix, empty states invite action, sentence case; responsive from 375px, no horizontal scroll.
   ```

   If even the subagent file is missing, embed the same 8 lines — they are reproduced here so generation never depends on it.

7. **Build the Reuse Context** (v0.6+, Directive 8 — every task except `setup`; test tasks only when a match exists):

   **Sources** (read now, at generation time):
   - plan.md `## Reuse Decisions` (columns `Artifact | Kind | Decision | Existing id / path | Justification`) — every `Reuse` / `Extend` row whose artifact this task touches (carry the existing id/path + justification). `New` rows are not Reuse Context; they become this task's `## Inventory Entries`.
   - `specs/_inventory/inventory.yaml` (compiled) AND every `specs/_inventory/features/*.yaml` fragment — entries whose `path` is in this task's Files to Update, or whose `kind` + `purpose` overlap the task's objective (same screen, same endpoint, same DTO, same store). Skip `status: deprecated` entries except to say "do not use".

   Embed as a table `| Id | Kind | Path | Purpose | Decision |` (Decision = `Reuse` | `Extend`) under the heading `### Reuse Context (from inventory) — v0.6+`, preceded by the line "Use or extend these — never re-create them." **Cap: 10 entries** (prioritise Reuse Decisions rows, then exact path matches, then purpose matches).

   - Inventory present, nothing relevant → one line: `Reuse Context: no matching inventory entries (checked inventory.yaml + N fragments)`.
   - `inventory.yaml` header says `coverage: partial` → ALSO grep (below) and append up to the remaining cap.
   - **No inventory at all** → first line `Reuse Context: grep-based (no inventory)`, then up to 10 grep hits (`path:line — matched term`) from searching the codebase for the task's key nouns (component, route, endpoint, store, DTO names). No hits → `Reuse Context: grep-based (no inventory) — no existing matches found`.

**Graceful Degradation (when knowledge sources don't exist):**

| Missing Source | Action |
|----------------|--------|
| Registry | Embed: "No registry - using plan.md decisions" + extract patterns from plan.md |
| Subagent | Check for full station file, extract key rules |
| Station | Embed: "No domain knowledge available" |
| Contracts | Skip API Context section |
| Design brief (v0.6+) | UI tasks embed the degraded Design Slice block (step 6) — never omit the section for a UI task |
| Inventory (v0.6+) | Embed "Reuse Context: grep-based (no inventory)" + grep hits (step 7) |
| plan.md `## Reuse Decisions` (v0.6+, legacy plan) | Build Reuse Context from inventory / grep only |
| Everything | Embed plan.md decisions directly, note limited context |

**NEVER fail task generation due to missing knowledge. Always produce tasks with whatever context is available.**

**Example Embedded Context:**

```markdown
## 📋 Embedded Context (READ THIS FIRST)

### Project Standards (from registry)
| Key | Value |
|-----|-------|
| `architecture.layers` | clean |
| `code_patterns.data_access` | repository |
| `code_patterns.error_handling` | result_type |
| `database.tenancy_model` | shared_db_tenant_id |
| `conventions.files` | kebab-case |

### Domain Rules (from data-architecture subagent)
- **Tenancy**: Every query MUST filter by `tenant_id`
- **No naked queries**: All DB access through repository methods only
- **Audit columns**: Include `created_at`, `updated_at`, `created_by`
- **Soft delete**: Use `deleted_at` instead of hard delete

### API Context (from contracts/)
```yaml
POST /api/v1/users → createUser(data, tenantId)
GET /api/v1/users/:id → getUserById(id, tenantId)
```

### Feature Summary
This feature implements user management for the multi-tenant SaaS platform,
allowing administrators to create, update, and manage user accounts within
their organization.

### Gate Criteria (from data-architecture subagent)
- [ ] Repository interface defined with tenant-scoped methods
- [ ] No direct ORM calls outside repository
- [ ] All queries filter by tenant_id
- [ ] Audit columns handled automatically
```

**Example v0.6+ rows (UI task `T-024-create-user-list-page`, brief + inventory present):**

```markdown
### Design Slice (from design brief) — v0.6+
- **Tokens**: colors.light.surface = #FFFFFF · colors.light.text = #1A1D21 · colors.light.primary = #1F4FD1 ·
  colors.dark.surface = #121417 · type.body = 15px/1.5 "Source Sans 3" · type.title = 22px/1.3 600 ·
  space.3 = 12px · space.4 = 16px · rounded.md = 6px · motion.fast = 120ms ease-out
- **Do**: one primary action per view (top-right "Invite user"); tables use comfortable 44px rows
- **Don't**: no gradient washes on cards; no tracked ALL-CAPS column labels; no fade-in on load;
  banned clichés per brief §12 (purple-gradient-on-white, cream+terracotta, near-black+acid-green, …)
- **States**: table → loading skeleton (5 rows), empty ("No users yet — Invite user"), error (inline
  banner with Retry); row actions → hover, focus-visible, disabled
- **Visual acceptance**: no raw hex/px in components (token lint clean) · axe 0 serious/critical ·
  usable at 375px without horizontal scroll · dark theme renders from tokens only

### Reuse Context (from inventory) — v0.6+
Use or extend these — never re-create them.
| Id | Kind | Path | Purpose | Decision |
|----|------|------|---------|----------|
| cmp-data-table | component | src/components/data-table.tsx | Paginated, sortable table for list screens | Reuse |
| store-users | store | src/stores/users.ts | Client cache of user records for admin screens | Extend |
```

#### 4.2.3 Spawn Subagents for Task Generation (IF ENABLED)

**Check plan.md's "Planning Configuration" section first.**

1. **Read the user's subagent preference** from plan.md:

   ```markdown
   ## Planning Configuration
   | Setting | Value |
   |---------|-------|
   | Subagents | Enabled/Disabled |
   | Available Subagents | [list of matched agent names] |
   ```

2. **If Subagents = "Disabled"**: Skip this section, generate tasks yourself.

3. **If Subagents = "Enabled"**: Filter and spawn matched agents.

   **Step 1: Load platform from plan.md**

   Read `FEATURE_DIR/plan.md` and extract the `Platform:` field from header.

   **Step 2: Filter available subagents by platform**

   Scan `.specify/subagents/` recursively (`**/*.md`, exclude files starting with `_`).

   For each subagent, read frontmatter `platform:` field and apply these 4 rules in order:

   a) **Universal/Absent**: If `platform:` field is absent or set to `universal` -> INCLUDE
   b) **Platform Match**: If `platform:` value matches the plan.md target platform -> INCLUDE
   c) **Backend Match**: If `platform: backend` AND the project has a backend component -> INCLUDE
   d) **Otherwise**: -> EXCLUDE

   Example: Target=flutter, project has backend
   - `utils/code-quality.md` (no platform) -> INCLUDE (rule a: universal)
   - `mobile/flutter-developer.md` (platform: flutter) -> INCLUDE (rule b: platform match)
   - `backend/api-architect.md` (platform: backend) -> INCLUDE (rule c: project has backend)
   - `mobile/ios-developer.md` (platform: ios) -> EXCLUDE (rule d: no match)

   **For each task that matches a filtered subagent's domain:**

   ```
   Task(
     subagent_type: "[agent-name-from-filtered-list]",
     prompt: "Generate atomic task file for: [task objective].

       Task ID: T-XXX-[name]
       Requirement: FR-XXX

       Include in task file:
       - Task Target, Target Layer and TDD Phase fields (Section 4.2.0)
       - Embedded Context section (registry, domain rules, gates,
         plus v0.6+ Design Slice for UI tasks and Reuse Context —
         pass the extracted slice/entries to the subagent; it must
         not re-read the brief or inventory itself)
       - Implementation steps with file paths
       - Inventory Entries (what this task adds)
       - Verification command (single **Command**: line)

       Use templates/atomic-task-template.md structure.",
     description: "Generate T-XXX with [agent-name]"
   )
   ```

5. **Match tasks to agents dynamically**:

   For each task, check which agent from the "Available Subagents" list matches:
   - Task creates database/models → Agent with "data" in name/description
   - Task creates API/routes → Agent with "backend" or "api" in name/description
   - Task creates UI/components → Agent with "frontend" in name/description
   - Task involves payments → Agent with "payment" in name/description

6. **Spawn agents in parallel** for efficiency. Agent names below are placeholders from dynamic discovery — the real names come from whichever agents the consumer project has installed. Do NOT hardcode these names:

   ```
   # Multiple tasks can be generated simultaneously — subagent_type comes from
   # the match produced by _subagent-discovery.md, not from this example.
   Task(subagent_type: "<matched-agent-for-T-010>", prompt: "Generate T-010...", ...)
   Task(subagent_type: "<matched-agent-for-T-020>", prompt: "Generate T-020...", ...)
   Task(subagent_type: "<matched-agent-for-T-030>", prompt: "Generate T-030...", ...)
   ```

7. **Fallback**: If a task doesn't match any available agent (via `templates/commands/_subagent-discovery.md`), generate it yourself using the embedded context approach from Section 4.2.2.

#### 4.2.4 Platform-Aware Verification Commands (MANDATORY)

**CRITICAL: Verification commands MUST match the task's Target Layer and project platform.**

**See also**: `.specify/knowledge/_platform-resolution.md` for the canonical platform resolution algorithm.

Using `npm test` for an iOS task will cause verification failures. This section ensures every task has executable verification commands appropriate to its Target Layer and platform.

**Step 1: Load Platform from Plan and Resolve Target Layer**

Per the canonical platform resolution in `_platform-resolution.md`:
- For /atomicspec.tasks, plan.md is the **authoritative source**
- If plan.md has no platform recorded, this is an ERROR - do not proceed
- ERROR message: "Plan.md missing Platform: field. Re-run /atomicspec.plan to set platform."

Read `FEATURE_DIR/plan.md` and extract the `Platform:` field from header.

DO NOT re-detect platform from file patterns - plan.md is authoritative.

The platform value from plan.md will be one of:
- `web` - Web/Node.js application
- `ios` - iOS native application
- `android` - Android native application
- `react-native` - React Native cross-platform
- `flutter` - Flutter cross-platform

**Target Layer Resolution for Verification Template Selection:**

For each task, use its Target Layer to select the verification template:

| Target Layer | Resolution | Template Section |
|-------------|------------|------------------|
| backend | Use `backend.language` from registry (e.g., typescript -> `web_node`, python -> `python`, go -> `go`) | `[resolved_language].*` |
| frontend | Use `frontend.language` from registry; if absent, default to `web_node` | `[resolved_language].*` |
| mobile | Use plan.md Platform directly (ios -> `ios`, android -> `android`, react-native -> `react_native`, flutter -> `flutter`) | `[platform].*` |
| shared | Resolve from file extension of the files being created: `.ts`/`.js` -> `web_node`, `.dart` -> `flutter`, `.py` -> `python`, `.go` -> `go`; if ambiguous, fallback to `web_node` | `[resolved_from_extension].*` |

**Step 1b: Load Additional Details from Registry (Optional)**

If `specs/_defaults/registry.yaml` exists, read additional context:

```yaml
# Backend language detection (supplements plan.md platform)
backend.language: typescript | python | go | java | csharp | rust
backend.framework: express | fastapi | gin | spring-boot | etc.
```

This provides framework-specific details but does NOT override plan.md platform.

**Step 1c: Load Test Strategy from plan.md (v0.5+, if present)**

If `plan.md` contains a populated `## Test Strategy` section (Phase 0.85 output), parse the 7-column table into memory. Each row represents a testing layer:

```
| Layer | Test Type | Tool | Coverage | Task-Range Slot | Subagent / Source | Rationale |
```

For each task being generated, determine its **Task Target** (unit_test, integration_test, e2e_test, feature, wiring, etc.). If Task Target ∈ {unit_test, integration_test, e2e_test}, select the matching row from the Test Strategy table by Layer match — this becomes the **Test Strategy Slice** embedded into the task file's Embedded Context (per Directive 8 Test Strategy Slice row, v0.5+).

If `## Test Strategy` is absent (feature pre-dates v0.5 opt-in, or user answered No at consent gate, or Phase 0.85 was skipped): no slicing occurs; test tasks still generate but carry no strategy slice. Graceful degradation preserves v0.4.1 contract-test byte-identity.

If a task's Task Target is a test type but no matching Layer row exists in the Test Strategy (subagent gap): emit slice with `Tool: MANUAL-CONFIGURE` and `Subagent: (none — configure manually)` — visible, never silent.

**Step 2: Load Platform Verification Templates**

Read `templates/verification-commands.yaml` and select the appropriate platform section:

| Detected Platform | Template Section | Primary Tools |
|-------------------|------------------|---------------|
| iOS native | `ios.*` | `xcodebuild`, `swift test`, `swiftlint` |
| Android native | `android.*` | `./gradlew`, `adb`, `ktlint` |
| React Native | `react_native.*` | `jest`, `detox`, `npx react-native` |
| Flutter | `flutter.*` | `flutter test`, `dart analyze` |
| Node.js/TypeScript | `web_node.*` | `npm test`, `tsc`, `eslint` |
| Python | `python.*` | `pytest`, `ruff`, `mypy` |
| Go | `go.*` | `go test`, `golangci-lint` |

**Step 3: Generate Platform-Specific Commands**

For each task, select the appropriate verification type and replace placeholders:

| Task Type | Select Template | Replace Placeholders |
|-----------|-----------------|---------------------|
| Model/Entity | `[platform].unit_tests.primary` | `{{TEST_NAME}}`, `{{FILE_PATH}}`, `{{MODULE}}` |
| API Endpoint | `[platform].api_health.primary` | `{{ENDPOINT}}`, `{{PORT}}` |
| UI Component/View | `[platform].unit_tests.primary` + `lint` | `{{TEST_NAME}}`, `{{SCHEME}}` |
| Service/Logic | `[platform].unit_tests.primary` | `{{TEST_NAME}}`, `{{FILE_PATH}}` |
| Database Migration | `[platform].migration.*` | Platform-specific |
| Build/Config | `[platform].build.primary` | `{{SCHEME}}` (iOS), module (Android) |

**Step 4: Include Fallback Commands**

Always include a fallback in case the primary tool is unavailable:

```markdown
## Verification Command

**Primary** (requires swiftlint):
\`\`\`bash
swiftlint lint Sources/Auth/AuthService.swift --strict
\`\`\`

**Fallback** (if swiftlint unavailable):
\`\`\`bash
swift -typecheck Sources/Auth/AuthService.swift
\`\`\`

**Expected Output**: No errors or warnings
```

**Platform-Specific Examples:**

**iOS Task:**
```bash
xcodebuild test \
  -scheme MyApp \
  -destination 'platform=iOS Simulator,name=iPhone 15' \
  -only-testing:MyAppTests/AuthServiceTests \
  | xcpretty
# Expected: Test Succeeded
```

**Android Task:**
```bash
./gradlew test --tests "com.myapp.auth.AuthServiceTest"
# Expected: BUILD SUCCESSFUL
```

**Flutter Task:**
```bash
flutter test --name "AuthService"
# Expected: All tests passed!
```

**Python Task:**
```bash
pytest -xvs -k "test_auth_service"
# Expected: passed
```

**Go Task:**
```bash
go test -v -run "TestAuthService" ./internal/auth/...
# Expected: PASS
```

**Step 5: Embed Detected Platform in Task Context**

Include the detected platform in the task's Embedded Context section:

```markdown
### Project Standards (from registry)
| Key | Value |
|-----|-------|
| `target_platform.primary` | mobile |
| `target_platform.mobile_platforms` | ios |
| `backend.language` | python |
| **Verification Platform** | **ios** (uses xcodebuild, swift test) |
```

**Graceful Degradation:**

| Scenario | Action |
|----------|--------|
| Registry missing | Use Target Layer + plan.md Platform to resolve (NEVER silently default to web_node) |
| Platform ambiguous (multiple detected) | Ask user via AskUserQuestion |
| Primary tool unavailable | Use fallback from verification-commands.yaml |
| No fallback exists | Provide manual verification checklist with clear criteria |
| Hybrid project (web + mobile) | Generate platform-specific verification per task type |

**FORBIDDEN: Generating web/Node.js verification commands for mobile tasks.**
**FORBIDDEN: Silently defaulting to web_node without consulting Target Layer and plan.md Platform.**

#### 4.2.5 Test-First Pairing (v0.6+, only when `testing.approach: test_first`)

`testing.approach` is `test_after`, null or missing → skip this section entirely; every task gets `**TDD Phase**: n/a` (pre-v0.6 behavior).

With `test_first`, for **each `feature` task with test adjacency** (it creates or changes behavior that a unit or integration test can pin down — models, services, endpoints, stores, hooks, components with logic; NOT pure config, styling-only, wiring or migration-only tasks):

1. **Generate a red test task** that takes the slot **immediately before** its green feature task, inside the **same user-story range**. Ranges are never extended. If the slot before the feature task is taken, renumber the story's tasks within the story range so each red task directly precedes its green task (e.g. US1: T-020 red → T-021 green → T-022 red → T-023 green …). If a story range runs out of slots, merge closely related feature tasks or pair several feature tasks with one red task — never spill into the wiring slots (T-X37–T-X39) or the next story.
   - `**Task Target**: unit_test` or `integration_test` (per the Test Strategy layer, Step 1c; it gets that layer's Test Strategy Slice)
   - `**TDD Phase**: red`
   - Files to Create: the new test file(s), plus — when the unit under test does not exist yet — a **minimal stub** of it (exports/signatures only; the body throws "not implemented" or returns a placeholder). No real behavior. The stub is what lets the test reach its assertion instead of failing on an import/compile error, which `tdd-red-check` rejects as "not RED" (exit 2). The paired green task lists the stub under Files to Update.
   - `**Command**:` runs **only the new test(s)** (a single file / test-name filter), so the failure is attributable to the missing behavior. It must not run the whole suite.
   - Acceptance: "the test fails for the right reason (missing behavior), not because of a syntax/import/compile error".
2. **Mark the paired feature task green**:
   - `**TDD Phase**: green`
   - Dependencies list the red task first.
   - `**Command**:` MUST include the red task's test (e.g. the same test filter plus any extra checks) — it now has to pass.
   - Its Requirement Mapping is the same as the red task's (both rows go to traceability).
3. Tasks without test adjacency stay `**TDD Phase**: n/a`.

**How implement proves RED**: `/atomicspec.implement` does not run the normal verification for a `TDD Phase: red` task. It runs `scripts/bash/tdd-red-check.sh <task-file>` / `scripts/powershell/tdd-red-check.ps1 <task-file>`, which executes the task's `**Command**:` line and EXPECTS a non-zero exit. A genuine failure writes a `### RED evidence` block into the task's Completion Log (exit 0); a passing test means the test does not exercise the new behavior (exit 1); an inconclusive run — command not found, compile/syntax error, no failing test named — exits 2. That is why the red `**Command**:` must be a single, narrowly scoped, executable line.

#### 4.2.6 Boundary Lint Offer (v0.6+, Directive 7 — never silent)

When `architecture.layers` is set (not null / `none`) AND the stack has a supported boundary linter, ASK once per `/atomicspec.tasks` run (AskUserQuestion, or the agent's equivalent) whether to add a Setup task (`**Task Target**: setup`, slot in T-001–T-009) that encodes the registry's layer rules as boundary lint:

| Stack (from `backend.language` / `frontend.language`) | Offered tools |
|---|---|
| TypeScript / JavaScript | dependency-cruiser, or eslint-plugin-boundaries |
| Python | import-linter |
| JVM (Java / Kotlin) | ArchUnit |

Options: **Add with <tool>** (one option per offered tool) / **Skip**. The task's Objective translates the `architecture.layers` value into concrete allowed/forbidden import directions (e.g. `clean`: domain imports nothing outward; use cases import domain only; adapters import inward only), its Command runs the linter, and its Requirement Mapping uses the closest architecture NFR (or `Setup` if spec.md has none).

- **Do not ask** when a boundary-lint config already exists in the repo (`.dependency-cruiser.*`, an `eslint-plugin-boundaries` entry in the ESLint config, `.importlinter` / `[importlinter]` in `setup.cfg`/`pyproject.toml`, ArchUnit tests) — report "boundary lint already present".
- Unsupported stack or `architecture.layers` null/`none` → do not ask; report "boundary lint: not offered (<reason>)".
- **Never add the task without an explicit Yes.** The answer is a tooling choice, not a registry value — record it in the Section 6 report; no registry write.

#### 4.3 Generate index.md

Create `FEATURE_DIR/index.md` using `templates/index-template.md`:
- Feature name and branch
- Quick Navigation table with all documents
- Requirements summary table
- `**UI Feature**: yes|no` copied from plan.md Technical Context (v0.6+) — implement reads it here to decide whether Phase 8.2 Visual Review runs, because it may not read plan.md
- `**Phase**: Implementing` (v0.6+ phase values: `Implementing` | `Reviewing` | `Complete`; pre-v0.6 dashboards said "Implementation" — treat it as `Implementing`)
- Task progress (Total/Completed/In Progress)
- Task queue listing (Atomic Task List table)
- Leave the `## Appended Tasks (v0.6+)` table header-only — it is filled only by `register-task` (see [Append-only Task Registration (v0.6+)](#append-only-task-registration-v06))

#### 4.4 Generate traceability.md

Create `FEATURE_DIR/traceability.md` using `templates/traceability-template.md`:
- Map every FR-XXX to its task ID(s)
- Map every task to its requirement(s)
- Initialize all statuses to "Pending"
- Calculate coverage metrics (MUST be 100%)
- **(v0.6+)** Keep the `## Reviews`, `## Review Flags` and `## Accepted Deviations` sections from the template, empty (headers only). Do not delete them: the presence of `## Reviews` is what marks the feature as v0.6-governed for `scripts/*/check-review`.

#### 4.5 Stamp Lifecycle Markers on every generated artifact (v0.3+, per Constitution Directive 9)

For each artifact just generated, use the **closed-init** mode (`--closed` flag) which writes both start and end timestamps in ONE atomic call. Tasks generation is synchronous — the file is fully written within this command — so the start/end window is microseconds (not a meaningful resume target). Closed-init halves the script invocations (from 3 → 1 per file) and removes the partial-failure window between start and end on the same file.

Task files get the `both` lifecycle (they will carry implementation stamps too, written by `/atomicspec.implement`); `index.md` and `traceability.md` get `authoring` only.

Run with `set -e` discipline so any per-file failure aborts the whole step — partial stamp state is worse than no stamp state (the orientation procedure would mis-detect).

```bash
set -e
# Task files (both lifecycles, with author-set verify-depth):
for task_file in "$FEATURE_DIR"/tasks/T-*.md; do
  # Verify-depth heuristic (v0.6+): read the `**Task Target**:` field.
  #   wiring / review_fix / change -> deep
  #   field missing (legacy task) -> numbering fallback: T-037..T-039, T-057..T-059, T-077..T-079 -> deep
  #   tasks touching auth, payment, security, or billing domain -> deep. Else light.
  task_target=$(sed -n 's/^\*\*Task Target\*\*:[[:space:]]*\([a-z_]*\).*/\1/p' "$task_file" | head -n 1)
  case "$task_target" in
    wiring|review_fix|change) verify_depth=deep ;;
    feature|unit_test|integration_test|e2e_test|setup) verify_depth=light ;;
    *)
      case "$task_file" in
        *T-03[7-9]-*|*T-05[7-9]-*|*T-07[7-9]-*) verify_depth=deep ;;
        *) verify_depth=light ;;
      esac ;;
  esac
  case "$task_file" in
    *auth*|*payment*|*security*|*billing*) verify_depth=deep ;;
  esac
  scripts/bash/stamp-lifecycle.sh init "$task_file" --lifecycle both --closed \
    --provider {{AGENT_NAME}} --verify-depth "$verify_depth"
done

# Dashboard + ledger (authoring only):
scripts/bash/stamp-lifecycle.sh init "$FEATURE_DIR/index.md"        --lifecycle authoring --closed --provider {{AGENT_NAME}}
scripts/bash/stamp-lifecycle.sh init "$FEATURE_DIR/traceability.md" --lifecycle authoring --closed --provider {{AGENT_NAME}}
```

```powershell
$ErrorActionPreference = 'Stop'
Get-ChildItem -Path "$FEATURE_DIR\tasks" -Filter 'T-*.md' | ForEach-Object {
  # v0.6+: read the `**Task Target**:` field; numbering is the fallback for legacy tasks only.
  $hit = Select-String -Path $_.FullName -Pattern '^\*\*Task Target\*\*:\s*([a-z_]+)' -Encoding UTF8 | Select-Object -First 1
  $target = if ($hit) { $hit.Matches[0].Groups[1].Value } else { '' }
  $vd = 'light'
  if ($target -in @('wiring', 'review_fix', 'change')) { $vd = 'deep' }
  elseif ($target -notin @('feature', 'unit_test', 'integration_test', 'e2e_test', 'setup') -and
          $_.Name -match 'T-(037|038|039|057|058|059|077|078|079)-') { $vd = 'deep' }
  if ($_.Name -match '(auth|payment|security|billing)') { $vd = 'deep' }
  scripts\powershell\stamp-lifecycle.ps1 -Command init -Artifact $_.FullName -Lifecycle both -Closed `
    -Provider {{AGENT_NAME}} -VerifyDepth $vd
}
scripts\powershell\stamp-lifecycle.ps1 -Command init -Artifact "$FEATURE_DIR\index.md"        -Lifecycle authoring -Closed -Provider {{AGENT_NAME}}
scripts\powershell\stamp-lifecycle.ps1 -Command init -Artifact "$FEATURE_DIR\traceability.md" -Lifecycle authoring -Closed -Provider {{AGENT_NAME}}
```

**Why verify-depth is set here, not in /implement**: Article IX, Directive 9 says the AUTHOR decides verify-depth and the RESUMER obeys. The /atomicspec.tasks command authors the task files, so verify-depth is finalized at generation time and never re-decided downstream. This prevents the "two AIs make different verify decisions on resume" pathology.

**Recovery**: if the loop aborts mid-batch (disk full, permission, etc.), `set -e` halts immediately. Re-running this step is safe — `init` is idempotent on files where the stamp lines are already present, so partially-stamped batches resume cleanly from the next file.

### 5. Validation

Before completing, verify:

- [ ] `index.md` exists with complete navigation
- [ ] `traceability.md` exists with 100% requirement coverage
- [ ] `tasks/` directory exists with individual task files
- [ ] Each task file has all 4 required elements:
  - [ ] ID (T-XXX-name format)
  - [ ] Requirement Mapping (FR-XXX)
  - [ ] Technical Implementation Detail (file paths)
  - [ ] Verification Command (executable, no placeholders)
- [ ] No orphan tasks (all tasks map to requirements)
- [ ] No uncovered requirements (all requirements have tasks)
- [ ] All verification commands are executable
- [ ] Every task has a valid Target Layer (backend, frontend, mobile, or shared)
- [ ] Verification commands match the task's Target Layer (not just project platform)
- [ ] Cross-target dependencies are wired (API producer->consumer, shared type->consumer, migration->seed)
- [ ] No cross-platform verification commands (e.g., no `npm test` in a mobile task)

**v0.6+ checks** (each failure is a **generation error** — fix the task file, do not ship it):

- [ ] Every task has a `**Task Target**:` header line with a value from 4.2.0 (`feature | wiring | unit_test | integration_test | e2e_test | setup`) and a `**TDD Phase**:` line (`red | green | n/a`)
- [ ] Every user story has at least one `**Task Target**: wiring` task
- [ ] No task numbered T-100 or higher was generated (T-100–T-299 are append-only, via register-task)
- [ ] **UI task without a `### Design Slice (from design brief) — v0.6+` section** → error. The degraded "No design brief — …" block counts as present; a missing section never does
- [ ] Design Slice ≤ ~25 lines; every token embedded with its value
- [ ] Every non-`setup` task has a `### Reuse Context (from inventory) — v0.6+` section (matches table, the "no matching entries" line, or the grep-based line); ≤ 10 entries; no task Creates a file whose purpose duplicates a listed `Reuse` entry
- [ ] Project Standards include the `code_patterns.*` DTO keys for API/DTO/data-model/validation tasks and `frontend.state_architecture` for frontend/mobile state tasks (null values marked as such)
- [ ] Every task has a `## Inventory Entries` section (rows or "None")
- [ ] Every task has a single executable `**Command**:` line
- [ ] `testing.approach: test_first` → every `feature` task with test adjacency is `TDD Phase: green`, has a `TDD Phase: red` task in the slot immediately before it (same story range), depends on it, and its `**Command**:` includes the red test; every red `**Command**:` runs only the new test(s); no story range was extended
- [ ] Boundary lint (4.2.6) was asked or explicitly not offered — never added without a Yes
- [ ] `index.md` has `**Phase**: Implementing` and an empty `## Appended Tasks (v0.6+)` table
- [ ] `traceability.md` has `## Reviews`, `## Review Flags` and `## Accepted Deviations` (empty)

### 6. Report

Output summary:
- Path to index.md
- Total task count
- Task count per user story
- Coverage percentage (should be 100%)
- List of task files created
- **(v0.6+)** Design Slice source per UI task count: `brief` vs `degraded (no brief)`
- **(v0.6+)** Reuse Context source: `inventory` / `inventory + grep (coverage: partial)` / `grep-based (no inventory)`, and how many tasks reference existing entries
- **(v0.6+)** Test-first: `off` or the number of red/green pairs
- **(v0.6+)** Boundary lint: `added (<tool>)` / `declined` / `already present` / `not offered (<reason>)`

**FORBIDDEN outputs** (Constitution violation):
- ❌ A single tasks.md file with checkbox lists
- ❌ Tasks without verification commands
- ❌ Tasks without requirement mappings

## Append-only Task Registration (v0.6+)

`/atomicspec.tasks` generates the initial task set once. Every task added **after** that — review fix tasks from `/atomicspec.review` (Phase 8.2 Visual / 8.3 Conformance) and change tasks from `/atomicspec.change` — goes through ONE script-backed path, so numbering, lifecycle stamps, traceability and the dashboard can never drift. Hand-numbering or hand-stamping an appended task is forbidden.

| Range | `--range` | Task Target | Written by |
|-------|-----------|-------------|------------|
| T-100–T-199 | `review` | `review_fix` | `/atomicspec.review` (shared by visual + conformance fixes) |
| T-200–T-299 | `change` | `change` | `/atomicspec.change` |

**Step 1 — reserve** the next free number:

```bash
scripts/bash/register-task.sh --reserve --feature-dir <dir> --range review|change --slug <slug> [--json]
```

Prints the next free task path in that range (review fix tasks are named `T-1NN-converge-<slug>.md`). Write to exactly that path.

**Step 2 — write the task body** at the reserved path using `templates/atomic-task-template.md`, with the **full Directive 8 Embedded Context** — Project Standards (incl. the v0.6 rows), Domain Rules, Gate Criteria, Design Slice (UI fixes), Reuse Context, Test Strategy Slice where relevant — plus `**Task Target**: review_fix` or `change`, `**TDD Phase**:`, `## Inventory Entries`, and a single executable `**Command**:` line. The implementer will run it under normal Context Pinning, so nothing may be left "see report" or "see spec". The authoring context that read reports/spec under a review carve-out writes this file; it never implements it (R1).

**Step 3 — commit** the registration:

```bash
scripts/bash/register-task.sh --commit <path> --title <t> --requirement <FR-xxx|REVIEW:<report>#<row>|CH-NNN> --provider {{AGENT_NAME}} [--json]
```

`--requirement` takes exactly one of:
- `FR-xxx` — the fix restores an existing functional requirement;
- `REVIEW:<report>#<row>` — a review finding, e.g. `REVIEW:reviews/conformance-2026-12-02T10-15-00Z.md#3` (report path relative to the feature dir, `#` + the findings-table `#` column);
- `CH-NNN` — a change record in `changes/CH-NNN-<slug>.md`.

`--commit` then (one call, atomic from the caller's view):
1. runs `stamp-lifecycle init --closed --lifecycle both --verify-depth deep` on the task file;
2. appends a Requirement Coverage row and a Lifecycle Ledger row to `traceability.md`;
3. appends a row to the `## Appended Tasks (v0.6+)` table in `index.md`;
4. **reverts the index phase**: if `index.md` says `**Phase**: Complete` (or `Reviewing`), it is set back to `**Phase**: Implementing` — the feature is not complete while an appended task is open.

PowerShell: `scripts/powershell/register-task.ps1` with the same steps and the equivalent PascalCase switches (`-Reserve -FeatureDir -Range -Slug -Json`; `-Commit <path> -Title -Requirement -Provider -Json`). `--provider` / `-Provider` is the lifecycle-stamp provider (falls back to `$ATOMICSPEC_PROVIDER`, then `legacy` with a warning). Exit codes: 0 ok, 2 usage, 3 range full, 4 missing file or no Embedded Context, 5 stamp/write failure.

Script missing (older install) → STOP and tell the user to update Atomic Spec; do not emulate the script by hand (stamps must never be hand-written).

## Verification Command Requirements

**Every task MUST have an executable verification command appropriate to the project's platform.**

See Section 4.2.4 for platform detection and `templates/verification-commands.yaml` for complete templates.

### Good Examples by Platform

**Web/Node.js:**
```bash
npm test -- --grep "UserModel creates valid user"
npx tsc --noEmit src/models/user.ts
curl -s http://localhost:3000/api/users | jq '.data | length > 0'
```

**iOS (Swift/Xcode):**
```bash
xcodebuild test -scheme MyApp -destination 'platform=iOS Simulator,name=iPhone 15' -only-testing:MyAppTests/UserModelTests | xcpretty
swift test --filter UserModelTests
swiftlint lint Sources/Models/User.swift --strict
```

**Android (Kotlin/Gradle):**
```bash
./gradlew test --tests "com.myapp.models.UserModelTest"
./gradlew ktlintCheck
./gradlew lintDebug
```

**React Native:**
```bash
npx jest --testNamePattern="UserModel"
npx detox test --configuration ios.sim.debug --testNamePattern "User"
```

**Flutter:**
```bash
flutter test --name "UserModel"
dart analyze lib/models/user.dart
```

**Python:**
```bash
pytest -xvs -k "test_user_model"
ruff check src/models/user.py
mypy src/models/user.py --strict
```

**Go:**
```bash
go test -v -run "TestUserModel" ./internal/models/...
golangci-lint run ./internal/models/user.go
```

### Forbidden Patterns

```bash
# TOO VAGUE - no specific target
npm test
./gradlew test
flutter test

# WRONG PLATFORM - using npm for iOS project
npm test -- --grep "AuthService"  # WRONG for iOS!

# MANUAL - not executable
"Check the UI manually"
"Verify in Xcode that..."

# PLACEHOLDER - not complete
[TODO: add verification]
```

## Context Pinning Reminder

Per Constitution Article IX, Directive 3, the subsequent `/atomicspec.implement` command will:
- Read ONLY `index.md` for navigation
- Read ONLY the specific `T-XXX-[name].md` for the current task
- Update `traceability.md` after each completion
- **NEVER** read the full `plan.md` during implementation

Context for task generation: {ARGS}

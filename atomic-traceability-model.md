# The Atomic Traceability Model

> **Atomic Spec** is a governance framework that implements Spec-Driven Development with strict traceability guarantees. This document explains the philosophy that the framework operationalizes.

## From SDD to Atomic Traceability

Spec-Driven Development (SDD, described below) is the **philosophy**: specifications become executable, generating working implementations rather than guiding them. Atomic Spec is the **governance** that makes SDD survive contact with AI coding agents.

AI agents, left unconstrained, produce drift. They skip gates, invent file structures, read more context than needed, and quietly deviate from decisions made minutes earlier. The Atomic Traceability Model addresses this through **Nine Prime Directives** (see `memory/constitution.md` Article IX — Directive 9 added in v0.3 for cross-provider AI handoff):

1. **Directory Supremacy** — every feature has `index.md` + `traceability.md`
2. **Atomic Injunction** — `/atomicspec.tasks` produces a `tasks/` directory of individual `T-XXX-[name].md` files; a single `tasks.md` is FORBIDDEN
3. **Context Pinning** — during `/atomicspec.implement`, the AI reads only `index.md`, the current task file, and `traceability.md`
4. **Gate Compliance** — Knowledge Station gates must pass before phase transitions
5. **Knowledge Routing** — unknown decisions consult the Station Map, not random files
6. **Human-In-The-Loop** — four mandatory checkpoints during `/atomicspec.plan`
7. **Project Defaults Registry** — `specs/_defaults/registry.yaml` is the single source of truth for project-wide technical decisions
8. **Self-Contained Tasks** — each task file embeds the context it needs to execute under Context Pinning
9. **Orientation Read Surface (v0.3+)** — `/atomicspec.implement` Phase 0 detects cross-provider handoff state via `stamp-lifecycle status` on artifact Lifecycle Markers; sibling control to Directive 3, does NOT widen it

The rest of this document covers the SDD philosophy that underpins those directives.

---

# Specification-Driven Development (SDD)

## The Power Inversion

For decades, code has been king. Specifications served code—they were the scaffolding we built and then discarded once the "real work" of coding began. We wrote PRDs to guide development, created design docs to inform implementation, drew diagrams to visualize architecture. But these were always subordinate to the code itself. Code was truth. Everything else was, at best, good intentions. Code was the source of truth, and as it moved forward, specs rarely kept pace. As the asset (code) and the implementation are one, it's not easy to have a parallel implementation without trying to build from the code.

Spec-Driven Development (SDD) inverts this power structure. Specifications don't serve code—code serves specifications. The Product Requirements Document (PRD) isn't a guide for implementation; it's the source that generates implementation. Technical plans aren't documents that inform coding; they're precise definitions that produce code. This isn't an incremental improvement to how we build software. It's a fundamental rethinking of what drives development.

The gap between specification and implementation has plagued software development since its inception. We've tried to bridge it with better documentation, more detailed requirements, stricter processes. These approaches fail because they accept the gap as inevitable. They try to narrow it but never eliminate it. SDD eliminates the gap by making specifications and their concrete implementation plans born from the specification executable. When specifications and implementation plans generate code, there is no gap—only transformation.

This transformation is now possible because AI can understand and implement complex specifications, and create detailed implementation plans. But raw AI generation without structure produces chaos. SDD provides that structure through specifications and subsequent implementation plans that are precise, complete, and unambiguous enough to generate working systems. The specification becomes the primary artifact. Code becomes its expression (as an implementation from the implementation plan) in a particular language and framework.

In this new world, maintaining software means evolving specifications. The intent of the development team is expressed in natural language ("**intent-driven development**"), design assets, core principles and other guidelines. The **lingua franca** of development moves to a higher level, and code is the last-mile approach.

Debugging means fixing specifications and their implementation plans that generate incorrect code. Refactoring means restructuring for clarity. The entire development workflow reorganizes around specifications as the central source of truth, with implementation plans and code as the continuously regenerated output. Updating apps with new features or creating a new parallel implementation because we are creative beings, means revisiting the specification and creating new implementation plans. This process is therefore a 0 -> 1, (1', ..), 2, 3, N.

The development team focuses in on their creativity, experimentation, their critical thinking.

## The SDD Workflow in Practice

The workflow begins with an idea—often vague and incomplete. Through iterative dialogue with AI, this idea becomes a comprehensive PRD. The AI asks clarifying questions, identifies edge cases, and helps define precise acceptance criteria. What might take days of meetings and documentation in traditional development happens in hours of focused specification work. This transforms the traditional SDLC—requirements and design become continuous activities rather than discrete phases. This is supportive of a **team process**, where team-reviewed specifications are expressed and versioned, created in branches, and merged.

When a product manager updates acceptance criteria, implementation plans automatically flag affected technical decisions. When an architect discovers a better pattern, the PRD updates to reflect new possibilities.

Throughout this specification process, research agents gather critical context. They investigate library compatibility, performance benchmarks, and security implications. Organizational constraints are discovered and applied automatically—your company's database standards, authentication requirements, and deployment policies seamlessly integrate into every specification.

From the PRD, AI generates implementation plans that map requirements to technical decisions. Every technology choice has documented rationale. Every architectural decision traces back to specific requirements. Throughout this process, consistency validation continuously improves quality. AI analyzes specifications for ambiguity, contradictions, and gaps—not as a one-time gate, but as an ongoing refinement.

Code generation begins as soon as specifications and their implementation plans are stable enough, but they do not have to be "complete." Early generations might be exploratory—testing whether the specification makes sense in practice. Domain concepts become data models. User stories become API endpoints. Acceptance scenarios become tests. This merges development and testing through specification—test scenarios aren't written after code, they're part of the specification that generates both implementation and tests.

The feedback loop extends beyond initial development. Production metrics and incidents don't just trigger hotfixes—they update specifications for the next regeneration. Performance bottlenecks become new non-functional requirements. Security vulnerabilities become constraints that affect all future generations. This iterative dance between specification, implementation, and operational reality is where true understanding emerges and where the traditional SDLC transforms into a continuous evolution.

## Why SDD Matters Now

Three trends make SDD not just possible but necessary:

First, AI capabilities have reached a threshold where natural language specifications can reliably generate working code. This isn't about replacing developers—it's about amplifying their effectiveness by automating the mechanical translation from specification to implementation. It can amplify exploration and creativity, support "start-over" easily, and support addition, subtraction, and critical thinking.

Second, software complexity continues to grow exponentially. Modern systems integrate dozens of services, frameworks, and dependencies. Keeping all these pieces aligned with original intent through manual processes becomes increasingly difficult. SDD provides systematic alignment through specification-driven generation. Frameworks may evolve to provide AI-first support, not human-first support, or architect around reusable components.

Third, the pace of change accelerates. Requirements change far more rapidly today than ever before. Pivoting is no longer exceptional—it's expected. Modern product development demands rapid iteration based on user feedback, market conditions, and competitive pressures. Traditional development treats these changes as disruptions. Each pivot requires manually propagating changes through documentation, design, and code. The result is either slow, careful updates that limit velocity, or fast, reckless changes that accumulate technical debt.

SDD can support what-if/simulation experiments: "If we need to re-implement or change the application to promote a business need to sell more T-shirts, how would we implement and experiment for that?"

SDD transforms requirement changes from obstacles into normal workflow. When specifications drive implementation, pivots become systematic regenerations rather than manual rewrites. Change a core requirement in the PRD, and affected implementation plans update automatically. Modify a user story, and corresponding API endpoints regenerate. This isn't just about initial development—it's about maintaining engineering velocity through inevitable changes.

## Core Principles

**Specifications as the Lingua Franca**: The specification becomes the primary artifact. Code becomes its expression in a particular language and framework. Maintaining software means evolving specifications.

**Executable Specifications**: Specifications must be precise, complete, and unambiguous enough to generate working systems. This eliminates the gap between intent and implementation.

**Continuous Refinement**: Consistency validation happens continuously, not as a one-time gate. AI analyzes specifications for ambiguity, contradictions, and gaps as an ongoing process.

**Research-Driven Context**: Research agents gather critical context throughout the specification process, investigating technical options, performance implications, and organizational constraints.

**Bidirectional Feedback**: Production reality informs specification evolution. Metrics, incidents, and operational learnings become inputs for specification refinement.

**Branching for Exploration**: Generate multiple implementation approaches from the same specification to explore different optimization targets—performance, maintainability, user experience, cost.

## Implementation Approaches

Today, practicing SDD requires assembling existing tools and maintaining discipline throughout the process. The methodology can be practiced with:

- AI assistants for iterative specification development
- Research agents for gathering technical context
- Code generation tools for translating specifications to implementation
- Version control systems adapted for specification-first workflows
- Consistency checking through AI analysis of specification documents

The key is treating specifications as the source of truth, with code as the generated output that serves the specification rather than the other way around.

## Streamlining SDD with Commands

The SDD methodology is significantly enhanced through commands that automate the specification → planning → tasking → implementation → review workflow:

### The `/atomicspec.specify` Command

This command transforms a simple feature description (the user-prompt) into a complete, structured specification with automatic repository management:

1. **Automatic Feature Numbering**: Scans existing specs to determine the next feature number (e.g., 001, 002, 003)
2. **Branch Creation**: Generates a semantic branch name from your description and creates it automatically
3. **Template-Based Generation**: Copies and customizes the feature specification template with your requirements
4. **Directory Structure**: Creates the proper `specs/[branch-name]/` structure for all related documents

### The `/atomicspec.plan` Command

Once a feature specification exists, this command creates a comprehensive implementation plan:

1. **Specification Analysis**: Reads and understands the feature requirements, user stories, and acceptance criteria
2. **Constitutional Compliance**: Ensures alignment with project constitution and architectural principles
3. **Technical Translation**: Converts business requirements into technical architecture and implementation details
4. **Detailed Documentation**: Generates supporting documents for data models, API contracts, and test scenarios
5. **Quickstart Validation**: Produces a quickstart guide capturing key validation scenarios

### The `/atomicspec.tasks` Command

After a plan is created, this command analyzes the plan and related design documents to generate an executable task list:

1. **Inputs**: Reads `plan.md` (required) and, if present, `data-model.md`, `contracts/`, and `research.md`
2. **Task Derivation**: Converts contracts, entities, and scenarios into specific tasks
3. **Parallelization**: Marks independent tasks `[P]` and outlines safe parallel groups
4. **Output**: Writes a `tasks/` directory of individual `T-XXX-[name].md` task files in the feature directory, alongside `index.md` and `traceability.md`, ready for execution under Context Pinning (see Constitution Article IX, Directive 2: Atomic Injunction)

### The `/atomicspec.implement` and `/atomicspec.review` Commands (v0.6+)

`/atomicspec.implement` executes the task files one at a time under Context Pinning, then checks the finished feature:

1. **Visual Review** (features with a UI only — `/atomicspec.specify` records `**UI Surface**: yes|no` per feature): screenshots every screen, runs axe and a design-token lint, critiques against the design brief in a separate context, and asks you to sign off
2. **Conformance Review**: checks the feature against the spec's requirements, the registry, the plan and the design brief. Every finding becomes a fix task, a recorded accepted deviation, a registry update, or a dismissal
3. **Completion gate**: `check-review` blocks completion while a CRITICAL finding is open

Run `/atomicspec.review` in a fresh session to re-review a built feature at any time.

### Supporting Commands (v0.6+)

- **`/atomicspec.inventory`** builds or refreshes the project inventory (what every page, route, component and service is *for*), so new features reuse instead of duplicating. Run it once when adopting Atomic Spec on an existing codebase.
- **`/atomicspec.change`** handles a bug fix or behaviour change inside an existing feature: a change record (current / expected / unchanged behaviour), a reproduce-first test proven to fail, and a scoped review — without a full spec.

### Example: Building a Chat Feature

Here's how these commands transform the traditional development workflow:

**Traditional Approach:**

```text
1. Write a PRD in a document (2-3 hours)
2. Create design documents (2-3 hours)
3. Set up project structure manually (30 minutes)
4. Write technical specifications (3-4 hours)
5. Create test plans (2 hours)
Total: ~12 hours of documentation work
```

**SDD with Commands Approach:**

```bash
# Step 1: Create the feature specification (5 minutes)
/atomicspec.specify Real-time chat system with message history and user presence

# This automatically:
# - Creates branch "003-chat-system"
# - Generates specs/003-chat-system/spec.md
# - Populates it with structured requirements

# Step 2: Generate implementation plan (5 minutes)
/atomicspec.plan WebSocket for real-time messaging, PostgreSQL for history, Redis for presence

# Step 3: Generate executable tasks (5 minutes)
/atomicspec.tasks

# This automatically creates:
# - specs/003-chat-system/plan.md
# - specs/003-chat-system/research.md (WebSocket library comparisons)
# - specs/003-chat-system/data-model.md (Message and User schemas)
# - specs/003-chat-system/contracts/ (WebSocket events, REST endpoints)
# - specs/003-chat-system/quickstart.md (Key validation scenarios)
# - specs/003-chat-system/index.md (feature dashboard)
# - specs/003-chat-system/traceability.md (requirement → task matrix)
# - specs/003-chat-system/tasks/T-001-*.md through T-NNN-*.md (atomic task files)
```

In 15 minutes, you have:

- A complete feature specification with user stories and acceptance criteria
- A detailed implementation plan with technology choices and rationale
- API contracts and data models ready for code generation
- Comprehensive test scenarios for both automated and manual testing
- All documents properly versioned in a feature branch

### The Power of Structured Automation

These commands don't just save time—they enforce consistency and completeness:

1. **No Forgotten Details**: Templates ensure every aspect is considered, from non-functional requirements to error handling
2. **Traceable Decisions**: Every technical choice links back to specific requirements
3. **Living Documentation**: Specifications stay in sync with code because they generate it
4. **Rapid Iteration**: Change requirements and regenerate plans in minutes, not days

The commands embody SDD principles by treating specifications as executable artifacts rather than static documents. They transform the specification process from a necessary evil into the driving force of development.

### Template-Driven Quality: How Structure Constrains LLMs for Better Outcomes

The true power of these commands lies not just in automation, but in how the templates guide LLM behavior toward higher-quality specifications. The templates act as sophisticated prompts that constrain the LLM's output in productive ways:

#### 1. **Preventing Premature Implementation Details**

The feature specification template explicitly instructs:

```text
- ✅ Focus on WHAT users need and WHY
- ❌ Avoid HOW to implement (no tech stack, APIs, code structure)
```

This constraint forces the LLM to maintain proper abstraction levels. When an LLM might naturally jump to "implement using React with Redux," the template keeps it focused on "users need real-time updates of their data." This separation ensures specifications remain stable even as implementation technologies change.

#### 2. **Forcing Explicit Uncertainty Markers**

Both templates mandate the use of `[NEEDS CLARIFICATION]` markers:

```text
When creating this spec from a user prompt:
1. **Mark all ambiguities**: Use [NEEDS CLARIFICATION: specific question]
2. **Don't guess**: If the prompt doesn't specify something, mark it
```

This prevents the common LLM behavior of making plausible but potentially incorrect assumptions. Instead of guessing that a "login system" uses email/password authentication, the LLM must mark it as `[NEEDS CLARIFICATION: auth method not specified - email/password, SSO, OAuth?]`.

#### 3. **Structured Thinking Through Checklists**

The templates include comprehensive checklists that act as "unit tests" for the specification:

```markdown
### Requirement Completeness

- [ ] No [NEEDS CLARIFICATION] markers remain
- [ ] Requirements are testable and unambiguous
- [ ] Success criteria are measurable
```

These checklists force the LLM to self-review its output systematically, catching gaps that might otherwise slip through. It's like giving the LLM a quality assurance framework.

#### 4. **Constitutional Compliance Through Gates**

The implementation plan template enforces architectural principles through phase gates:

```markdown
### Phase -1: Pre-Implementation Gates

#### Simplicity Gate (Article VII)

- [ ] Using ≤3 projects?
- [ ] No future-proofing?

#### Anti-Abstraction Gate (Article VIII)

- [ ] Using framework directly?
- [ ] Single model representation?
```

These gates prevent over-engineering by making the LLM explicitly justify any complexity. If a gate fails, the LLM must document why in the "Complexity Tracking" section, creating accountability for architectural decisions.

#### 5. **Hierarchical Detail Management**

The templates enforce proper information architecture:

```text
**IMPORTANT**: This implementation plan should remain high-level and readable.
Any code samples, detailed algorithms, or extensive technical specifications
must be placed in the appropriate `implementation-details/` file
```

This prevents the common problem of specifications becoming unreadable code dumps. The LLM learns to maintain appropriate detail levels, extracting complexity to separate files while keeping the main document navigable.

#### 6. **Testability, With Opt-In Test-First**

Every atomic task carries a verification command, and since v0.5 the plan can derive a per-layer Test Strategy (with your consent) whose slice is embedded in each test-writing task. By default tests are verify-after: the task's command must pass once the code is written.

Since v0.6, `registry.testing.approach: test_first` turns on real test-first ordering:

```text
T-021-test-save-rsvp.md     TDD Phase: red    → scripts/*/tdd-red-check proves the test FAILS before any code exists
T-022-save-rsvp.md          TDD Phase: green  → the same test must now pass
```

The RED step is enforced by a script, not just requested in a prompt: if the new test already passes, or fails for an unrelated reason (missing command, compile error), the red task is not closed. Earlier versions of this document claimed the templates "enforce test-first development"; that was not true before v0.6, and is now true only when you opt in.

#### 7. **Preventing Speculative Features**

Templates explicitly discourage speculation:

```text
- [ ] No speculative or "might need" features
- [ ] All phases have clear prerequisites and deliverables
```

This stops the LLM from adding "nice to have" features that complicate implementation. Every feature must trace back to a concrete user story with clear acceptance criteria.

### The Compound Effect

These constraints work together to produce specifications that are:

- **Complete**: Checklists ensure nothing is forgotten
- **Unambiguous**: Forced clarification markers highlight uncertainties
- **Testable**: Every task has a verification command; test-first ordering is available as an opt-in (v0.6+)
- **Maintainable**: Proper abstraction levels and information hierarchy
- **Implementable**: Clear phases with concrete deliverables

The templates transform the LLM from a creative writer into a disciplined specification engineer, channeling its capabilities toward producing consistently high-quality, executable specifications that truly drive development.

## The Constitutional Foundation: Enforcing Architectural Discipline

At the heart of Atomic Spec lies a constitution — a set of principles that govern how specifications become code. The constitution (`memory/constitution.md`) acts as the architectural DNA of the system, ensuring that every generated implementation maintains consistency, simplicity, and traceability.

### How the Constitution Is Structured

Atomic Spec's constitution has **ten articles**:

- **Articles I–VIII** are **project-authored placeholders**. Every project instantiates them via `/atomicspec.constitution`, filling in principles appropriate to its domain (library-first design, CLI mandates, TDD, observability, versioning, simplicity, anti-abstraction, or anything else the team chooses to enshrine).
- **Article IX** is **framework-hardcoded and invariant**: it defines the Nine Prime Directives that make the Atomic Traceability Model work (Directive 9 added in v0.3 for cross-provider AI handoff; Directives 1–8 are stable since v0.1). This is the load-bearing article — every command template, every script, and every knowledge station references Article IX.
- **Article X** is the **Assembly Line Manual** — a pointer to `.specify/knowledge/stations/`, the 18 procedural guides that codify the pipeline.

This split keeps the governance framework stable across projects while letting each project encode its own engineering philosophy in I–VIII.

### Articles I–VIII: Project-Authored Principles

These articles are intentionally blank in the shipped constitution template. Projects fill them in during `/atomicspec.constitution` to capture their specific engineering culture. Common patterns include:

- Library-first design (every feature begins as a reusable library)
- CLI mandate (every capability is exposed as a text-in/text-out interface)
- Test-first discipline (no implementation before failing tests)
- Observability through structured logs and traces
- Versioning and backwards-compatibility rules
- Simplicity and anti-abstraction gates

These are examples, not mandates. A project can have different Articles I–VIII and still be fully compliant with Atomic Spec — because the governance that makes the framework work lives in Article IX.

### Article IX: The Nine Prime Directives (Hardcoded)

Article IX is the non-negotiable core. Every command in this framework reads and enforces these directives:

1. **Directory Supremacy** — every feature has `index.md` + `traceability.md`
2. **Atomic Injunction** — `/atomicspec.tasks` generates a `tasks/` directory with individual `T-XXX-[name].md` files; a single `tasks.md` is FORBIDDEN
3. **Context Pinning** — during `/atomicspec.implement`, the AI may ONLY read `index.md` (for navigation), the specific `T-XXX-[name].md` task file, and `traceability.md` (to update status after completion); reading `plan.md` or `spec.md` during implementation is forbidden
4. **Gate Compliance** — Knowledge Station gate criteria must pass before phase transitions
5. **Knowledge Routing** — unknown decisions consult the Station Map first, then the specific station
6. **Human-In-The-Loop** — `/atomicspec.plan` pauses at Phase 0.5 (Tech Stack Review) as the constitutionally required checkpoint; `plan-template.md` additionally enforces template-driven pauses at Phase 0.7 (Validation), Phase 0.8 (UI), and Phase 0.9 (Registry Sync)
7. **Project Defaults Registry** — all commands read `specs/_defaults/registry.yaml` and enforce project-wide standards
8. **Self-Contained Tasks** — task files embed all context (registry values, domain rules, gate criteria) needed for execution under Context Pinning
9. **Orientation Read Surface (v0.3+)** — `/atomicspec.implement` Phase 0 detects cross-provider handoff via the `stamp-lifecycle status` script on artifact Lifecycle Markers blocks; reads `index.md` + `traceability.md` (already allowed) plus stamp blocks only — direct body reads of `plan.md` / `spec.md` / `clarify-log.md` remain forbidden even during orientation. Outcomes: clean / stale / conflict. Evidence persisted as per-run files at `specs/<feature>/orientation-runs/<ts>-<provider>.md`. Sibling control to Directive 3 — Directive 3 stays verbatim since v0.1.

The full normative text of each directive lives in `memory/constitution.md` Article IX. Command templates quote it; scripts validate against it; knowledge stations hook into it.

### Article X: The Assembly Line Manual

Article X points projects to `.specify/knowledge/stations/`, the 18-station procedural backbone of the framework (Introduction → Roles → Discovery → PRD → User Flows → API Contracts → Data Architecture → Auth & RBAC → Billing → Metering → Observability → CI/CD → Security → Data Lifecycle → Performance → Analytics → Admin Tooling → Documentation). Each station defines gate criteria that Article IX's Directive 4 (Gate Compliance) enforces during phase transitions.

### Constitutional Enforcement Through Templates

Command templates operationalize Article IX through concrete checkpoints. For example, `/atomicspec.implement` refuses to read `plan.md` (enforcing Directive 3: Context Pinning); `/atomicspec.tasks` generates atomic task files instead of a monolithic `tasks.md` (enforcing Directive 2: Atomic Injunction); `check-prerequisites` refuses to advance if Technical Context fields still contain `[placeholders]` (supporting Directive 4: Gate Compliance). These aren't suggestions — they are structural guarantees.

### Quality Principles (Non-Normative Guidance)

Beyond the hardcoded directives, Atomic Spec inherits valuable quality principles from SDD tradition. These are **recommendations**, not enforced rules — projects that want them enforced should encode them into their Articles I–VIII:

- **Integration-first testing** — prefer real databases, real service instances, and contract tests over mocks
- **Simplicity and anti-abstraction** — justify every layer of complexity before adding it
- **Observability through text I/O** — stdin/stdout, JSON for structured data, logs as first-class interfaces
- **Library-first design** — features begin as standalone libraries with clear boundaries
- **Modularity over monoliths** — every feature has an explicit surface area

These principles combine well with Article IX's structural directives: Context Pinning (Directive 3) plus integration-first testing produces code that works in real environments because the AI is forced to reason about real contracts embedded in each task file, not inferred from a sprawling plan doc.

### The Power of Stable Governance

Article IX's invariance is the entire value proposition. Across time, across projects, across AI models, the nine directives stay constant — so a task file generated by one agent on Tuesday can be implemented by a different agent on Friday and still produce compatible, traceable work. Articles I–VIII can evolve per project; Article IX is invariant within a major version. (Note: Directive 9 was added in the v0.3 minor bump as a sibling control to Directive 3, not as an expansion of it — so the "verbatim since v0.1" guarantee for Directives 1–8 holds.)

## The Transformation

This isn't about replacing developers or automating creativity. It's about amplifying human capability by automating mechanical translation. It's about creating a tight feedback loop where specifications, research, and code evolve together, each iteration bringing deeper understanding and better alignment between intent and implementation.

Software development needs better tools for maintaining alignment between intent and implementation. SDD provides the methodology for achieving this alignment through executable specifications that generate code rather than merely guiding it.

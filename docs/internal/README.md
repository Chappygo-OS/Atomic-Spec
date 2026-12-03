# Internal Documentation

These are historical and internal planning documents kept in the repository for contributor archaeology and architectural context. **They are not published to the public site at [chappygo-os.github.io/Atomic-Spec](https://chappygo-os.github.io/Atomic-Spec/).**

User-facing docs live in `site/src/content/docs/` and are rendered by Astro on every push to `main` via `.github/workflows/site.yml`.

## What's in here

- **`KNOWLEDGE-WIRING-PLAN.md`** — Knowledge Station design decisions and the Plan→Tasks gate ordering rationale (post-implementation, 2026-02).
- **`mobile-extension-audit.md`** — 31-issue gap analysis between the v0.1.0 framework and shipping mobile coverage (2026-03).
- **`mobile-extension-plan.md`** — feature-planning predecessor to the audit; superseded by the shipped implementation but useful for design-decision context.
- **`mobile-subagents-report.md`** — inventory of the mobile-specific subagents organized by lifecycle phase (v0.1.0 shipped with 146; current tree has 157).
- **`v0.6-design-consistency-plan.md`** — the v0.6 design & consistency plan: workstreams W0–W6, competitor survey, and revisions R1–R22 (2026-12).
- **`known-gaps.md`** — living list of known gaps (open and closed) with dated updates; keep it current when behaviour changes.

## When to add a doc here

Use `docs/internal/` for:

- Historical plans and audits that explain *why* a shipped change is the way it is.
- Triage and gap analyses that aren't useful to end users.
- Notes for contributors that don't belong on the polished public docs site.

If a document is something a user installing or running Atomic Spec would benefit from, it belongs in `site/src/content/docs/` instead.

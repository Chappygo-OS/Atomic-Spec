---
# ============================================================================
# DESIGN BRIEF — project-level visual direction (Atomic Spec v0.6+)
#
# Written by /atomicspec.plan Phase 0.8 Step 3.5 (Visual Direction) to
#   specs/_defaults/design-brief.md
# DESIGN.md-compatible (Google Stitch DESIGN.md spec, alpha):
#   - The YAML front matter tokens below are BINDING. Implementers and
#     reviewers treat them as the source of truth.
#   - The prose sections are RATIONALE. They explain the tokens; they never
#     override them. If prose and tokens disagree, the tokens win and the
#     disagreement is a bug in this file (fix it via /atomicspec.plan).
#   - Tokens may reference other tokens with `{path}`, e.g. "{colors.light.primary}".
#
# Companion file: specs/_defaults/design-tokens.json carries the SAME tokens
# in W3C DTCG 2025.10 format (see "Companion: design-tokens.json" below).
# Keep both in sync; registry `ui_specs.visual_direction.*` points at both.
#
# Under Context Pinning (Directive 3) the implementer never reads this file:
# /atomicspec.tasks embeds the relevant slice into each UI task as the
# "Design Slice (v0.6+)" Embedded Context row (Directive 8).
# ============================================================================
version: 1
name: "[PROJECT NAME] design brief"
source: "[design_system_import | user_samples | competitor_research | theme_description | mixed]"
impression: ["[adjective]", "[adjective]", "[adjective]"]        # 3-5 from the fixed list
anti_impression: ["[must NOT feel like ...]"]                       # 1-2

colors:
  light:
    background: "#[hex]"
    surface: "#[hex]"
    text: "#[hex]"
    text-muted: "#[hex]"
    primary: "#[hex]"
    primary-contrast: "#[hex]"     # text/icon color on primary; must meet WCAG AA vs primary
    accent: "#[hex]"
    border: "#[hex]"
    success: "#[hex]"
    warning: "#[hex]"
    danger: "#[hex]"
  dark:                             # omit the whole block only if dark mode is out of scope
    background: "#[hex]"
    surface: "#[hex]"
    text: "#[hex]"
    text-muted: "#[hex]"
    primary: "#[hex]"
    primary-contrast: "#[hex]"
    accent: "#[hex]"
    border: "#[hex]"
    success: "#[hex]"
    warning: "#[hex]"
    danger: "#[hex]"

typography:
  families:
    display: "[Family], [fallback stack]"   # chosen for the subject — not a default
    body: "[Family], [fallback stack]"
    mono: "[Family], monospace"             # optional
  scale:                                    # 5-7 steps; nothing off-scale is allowed
    display: { size: "[px|rem]", line-height: "[ratio]", weight: [number], family: "{typography.families.display}" }
    h1:      { size: "[px|rem]", line-height: "[ratio]", weight: [number], family: "{typography.families.display}" }
    h2:      { size: "[px|rem]", line-height: "[ratio]", weight: [number], family: "{typography.families.body}" }
    body:    { size: "[px|rem]", line-height: "[ratio]", weight: [number], family: "{typography.families.body}" }
    small:   { size: "[px|rem]", line-height: "[ratio]", weight: [number], family: "{typography.families.body}" }
    caption: { size: "[px|rem]", line-height: "[ratio]", weight: [number], family: "{typography.families.body}" }

spacing:
  base: 4                                   # 4 or 8 (px)
  scale: { "0": 0, "1": 4, "2": 8, "3": 12, "4": 16, "6": 24, "8": 32, "12": 48, "16": 64 }

rounded:
  none: 0
  sm: "[px]"
  md: "[px]"
  lg: "[px]"
  full: 9999

elevation:
  "0": "none"
  "1": "[box-shadow]"
  "2": "[box-shadow]"
  "3": "[box-shadow]"                       # overlays / dialogs only

motion:
  duration:
    instant: "[ms]"                         # e.g. 100ms — press/toggle feedback
    fast: "[ms]"                            # e.g. 150-200ms — hover, small reveals
    base: "[ms]"                            # e.g. 250ms — panels, drawers
  easing:
    standard: "cubic-bezier([x1], [y1], [x2], [y2])"
    enter: "cubic-bezier([x1], [y1], [x2], [y2])"
    exit: "cubic-bezier([x1], [y1], [x2], [y2])"
  reduced_motion: "disable non-essential transitions"   # prefers-reduced-motion behavior
---

# Design Brief: [PROJECT NAME]

**Created**: [DATE]
**Last revised**: [DATE] by [feature branch / provider]
**Source**: [design_system_import | user_samples | competitor_research | theme_description | mixed]
**Tokens (DTCG)**: `specs/_defaults/design-tokens.json`

## Lifecycle Markers

<!--
  Script-managed. Do NOT hand-edit. (v0.3+ convention, applied to this artifact in v0.6)
  Populated by scripts/{bash,powershell}/stamp-lifecycle.{sh,ps1} when
  /atomicspec.plan Phase 0.8 Step 3.5 writes or revises this brief.
  AUTHORING lifecycle only — the brief is never "implemented".
  This is a project-level artifact (specs/_defaults/), so per-feature
  orientation does not scan it; the stamps are an audit trail of revisions.
  Empty section = legacy / pre-v0.6 artifact, treated as `legacy_closed`.
-->

<!--
  ============================================================================
  HOW THIS FILE IS USED
  - /atomicspec.plan Phase 0.8 Step 3.5 writes it (interview → 2-3 directions →
    HITL pick → write). See .specify/subagents/design/visual-direction.md.
  - /atomicspec.tasks copies the relevant tokens, Do's/Don'ts, state rules and
    acceptance criteria into each UI task's "Design Slice (v0.6+)".
  - /atomicspec.implement Phase 8.2 Visual Review critiques screenshots against
    it. See .specify/subagents/design/visual-reviewer.md.
  - Revisions go through /atomicspec.plan ("Use existing / Extend / Revise") and
    are logged in the Change log at the bottom. Never edit silently mid-implement.
  ============================================================================
-->

---

## §1 Product & Audience

- **Product**: [one sentence — what it is]
- **Primary audience**: [who, expertise level]
- **Primary job of the main screen**: [the ONE thing the user must accomplish there]
- **Usage context**: [dense daily tool | occasional visit | glanceable dashboard | on-the-go mobile | ...]
- **Platforms**: [web | mobile | desktop] — breakpoints in §7
- **Locales / direction**: [en only | multi-locale | RTL required]

## §2 Impression

| Should feel | Must NOT feel |
|-------------|---------------|
| [adjective] | [anti-adjective / "like a generic SaaS template"] |
| [adjective] | [anti-adjective] |
| [adjective] | |

_Fixed adjective list (pick 3–5): calm, confident, precise, playful, warm, editorial, technical,
premium, utilitarian, friendly, bold, minimal, dense, airy, trustworthy, energetic, crafted, serious._

## §3 References & Benchmark

| Source | Type (screenshot / URL / competitor) | What to borrow (pattern) | What to avoid | Screenshot path |
|--------|--------------------------------------|--------------------------|---------------|-----------------|
| [name] | [screenshot] | [e.g. left rail nav + command palette] | [their brand palette] | `specs/_defaults/design-refs/[file].png` |
| [name] | [competitor] | [e.g. inline empty-state CTA] | [illustration style] | [path or —] |

_If `/atomicspec.AnalyzeCompetitors` produced a `## UI Patterns Summary`, cite its rows here
instead of re-researching._

## §4 Chosen Direction & Rationale

**Direction**: [name, e.g. "Quiet Ledger"]

- **Palette**: [4–6 named colors, e.g. Ink, Paper, Signal Blue, Moss, Clay]
- **Type pairing**: [display + body, and why they fit the subject]
- **Density / radius / elevation**: [e.g. compact, 6px radius, flat with one overlay elevation]
- **Signature element**: [the ONE memorable element, e.g. "oversized tabular numerals on the summary row"]
- **Why it fits §1 and §2**: [2–3 sentences]

```text
ASCII wireframe of the main screen
+--------------------------------------------------+
| [logo]   [nav]                       [user]      |
+----------+---------------------------------------+
| [rail]   |  [page title]          [primary CTA]  |
|          |  [signature element]                  |
|          |  [data view]                          |
+----------+---------------------------------------+
```

### Rejected directions

| Direction | Summary | Why rejected |
|-----------|---------|--------------|
| [name] | [palette / type / feel] | [reason recorded at HITL] |
| [name] | [...] | [...] |

## §5 Colors

Semantic tokens only (`colors.light.*`, `colors.dark.*` in front matter). Components never use raw
hex. Notes:

- **Dominant**: [neutral family] — **Primary**: [role] — **Accent**: [sparing use, where]
- **Contrast checks**: text/background [ratio], text-muted/background [ratio], primary-contrast/primary [ratio] — all ≥ WCAG AA (4.5:1 body, 3:1 large text & UI).
- **Semantic usage**: success / warning / danger used only for status, never decoration.

## §6 Typography

- **Families**: [display] for [headings / numerals]; [body] for everything else.
- **Scale**: the 5–7 steps in front matter — nothing off-scale.
- **Hierarchy rule**: weight → color → spacing before size.
- **Line length**: body copy ≤ ~80ch (target 60–75ch).
- **Numerals**: [tabular for data tables? yes/no]

## §7 Layout & Spacing

- **Grid**: [e.g. 12-col, 24px gutters, max content width 1200px]
- **Spacing base**: [4 | 8]px — only `spacing.scale` values.
- **Density**: [compact | comfortable] — [row height, control height]
- **Breakpoints**: 375 (mobile min) / 768 / 1024 / 1280 [+ any extra]
- **Responsive rules**: no horizontal scroll from 375px; [what collapses, what stacks].

## §8 Elevation & Shapes

- **Radius**: [which `rounded.*` for controls, cards, dialogs]
- **Elevation**: [which `elevation.*` for menus, dialogs, toasts]; [borders vs shadows preference]

## §9 Motion

- Motion only for **feedback** (state change, confirmation, spatial continuity).
- Durations/easing only from `motion.*` tokens.
- `prefers-reduced-motion`: [behavior].
- No fade-in-on-scroll for every section; no looping decorative animation.

## §10 Voice & Microcopy

- **Tone**: [e.g. plain, direct, calm]
- **Buttons**: specific verbs ("Save changes", "Invite teammate") — never "Submit" / "OK".
- **Consistent action names**: [e.g. always "Delete", never mix with "Remove"]
- **Errors**: state the problem + how to fix it.
- **Empty states**: explain and invite the next action.
- **Case**: sentence case everywhere.

## §11 Components & States

Every interactive component defines: **default, hover, focus-visible, disabled, loading**.
Every data view defines: **empty, loading, error** (and populated).

| Component | Variants | Required states | Token notes |
|-----------|----------|-----------------|-------------|
| Button | primary / secondary / ghost / danger | default, hover, focus-visible, disabled, loading | `{colors.light.primary}`, `{rounded.md}` |
| Input | text / select / textarea | default, hover, focus-visible, disabled, error | `{colors.light.border}` |
| Data table / list | — | empty, loading (skeleton), error, populated | `{typography.scale.small}` |
| [component] | [...] | [...] | [...] |

## §12 Do's and Don'ts

**Do**
- Use semantic tokens only; one primary + one accent over neutrals.
- Give each screen one signature element; keep the rest quiet.
- Build hierarchy with weight, color and spacing before size.
- [project-specific do]

**Don't — banned clichés** (reviewer flags these as HIGH unless this brief explicitly opts in)
- Purple-gradient-on-white hero/backgrounds.
- Cream + terracotta "warm minimal" palette.
- Near-black + acid-green "hacker" palette.
- Tracked ALL-CAPS eyebrow labels above every heading.
- Fake 01 / 02 / 03 markers on things that are not a sequence.
- Uniform SaaS card grids with gradient washes.
- Fade-in animation on every section.
- Decorative gradients, glows, or hover effects on everything by default.
- Defaulting to Inter / Roboto / system font without a reason recorded in §6.
- [project-specific don't]

## §13 Visual Acceptance Criteria

Consumed by `/atomicspec.implement` Phase 8.2 Visual Review (registry `ui_specs.visual_review.*`).

| Criterion | Value |
|-----------|-------|
| Viewports | [375, 768, 1280] |
| Themes | [light, dark] |
| States captured | default + empty + loading + error for every new data view |
| Accessibility gate | `@axe-core/playwright` tags `wcag2a, wcag2aa, wcag21a, wcag21aa` — zero serious/critical |
| Token lint | no raw hex, no raw px outside tokens, no Tailwind arbitrary values (`bg-[#…]`, `p-[13px]`) in changed components |
| Console | zero errors on every captured route |
| Rubric threshold | no CRITICAL/HIGH findings and average score ≥ 4 / 5 |
| Max fix iterations | [2] before escalating to the human |
| Human sign-off | required (screenshots attached to the review file) |

## §14 Legal guard

References inform **patterns and structure** only. Never copy:

- logos, wordmarks, icon sets or illustrations;
- marketing or UI copy;
- an exact palette + type pairing from a single source;
- pixel-close layouts of a specific product.

Screenshots in `specs/_defaults/design-refs/` are internal research artifacts; do not ship them.
Respect site Terms of Service — no scraping behind logins.

---

## Companion: `design-tokens.json` (W3C DTCG 2025.10)

`specs/_defaults/design-tokens.json` holds the same tokens as the front matter above in the W3C Design
Tokens Community Group format (first stable version, 2025.10): every token has a `$value` and a
`$type`; groups may set `$type` for their children; references use `{group.token}`. Build tools
(Style Dictionary, Tokens Studio, Figma variables import) generate CSS variables / Tailwind theme /
native constants from it. Tiny example:

```json
{
  "color": {
    "$type": "color",
    "light": {
      "primary": { "$value": "#1F4FD1" },
      "primary-contrast": { "$value": "#FFFFFF" }
    }
  },
  "spacing": {
    "$type": "dimension",
    "4": { "$value": { "value": 16, "unit": "px" } }
  },
  "motion": {
    "fast": { "$type": "duration", "$value": { "value": 150, "unit": "ms" } }
  },
  "button": {
    "background": { "$type": "color", "$value": "{color.light.primary}" }
  }
}
```

If the two files disagree, regenerate `design-tokens.json` from the front matter (or vice versa, when
the source is an imported design system) via `/atomicspec.plan` — never patch one by hand mid-implement.

---

## Change log

| Date | Feature / branch | Change | Approved by |
|------|------------------|--------|-------------|
| [DATE] | [###-feature] | Initial brief (source: [...]) | [user] |

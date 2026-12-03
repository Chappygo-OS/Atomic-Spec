# Competitor Analysis: [COMPETITOR_NAME]

**Category**: [Direct / Adjacent / Substitute]
**Website**: [URL]
**Analyzed**: [DATE]

<!--
  This template follows Station 03 (Discovery) Section 3.4.3 Step 3.

  PURPOSE: Capture system-level comparison, not just features.
  Focus on: workflow, packaging, time-to-value, trust posture.

  EXTRACTION PROMPTS (from Station 03):
  - What is the first action after signup?
  - What is paywalled, and why?
  - What forces upgrades?
  - What do users complain about repeatedly?
  - What is their collaboration and permission model?
  - Do they expose API/webhooks/import/export?
-->

## Positioning (What They Promise)

- **Headline**: [their main claim from homepage]
- **Subheadline**: [supporting claim]
- **Proof points used**:
  1. [number claim - e.g., "10,000+ teams"]
  2. [compliance claim - e.g., "SOC2 certified"]
  3. [integration claim - e.g., "Integrates with Slack, Jira"]

## Time-to-Value (TTV) Path

> TTV = time from signup to the first moment the user receives tangible value.

- **First 3 actions after signup**:
  1. [action 1 - e.g., "Create workspace"]
  2. [action 2 - e.g., "Invite team member"]
  3. [action 3 - e.g., "Create first project"]

- **Aha moment they push toward**: [what's the first value delivery - e.g., "First report shared with client"]

- **Estimated TTV**: [e.g., "~10 minutes to first report"]

- **Onboarding friction notes**: [any barriers, required fields, verification steps]

## Packaging & Paywalls

### Pricing Model

- **Model type**: [Per seat / Per org / Per usage / Per project / Hybrid]
- **Billing frequency**: [Monthly / Annual / Both]
- **Free tier**: [Yes/No, details]
- **Trial**: [Length, credit card required?]

### Tier Comparison

| Feature | Free | Pro | Business | Enterprise |
|---------|------|-----|----------|------------|
| Seats | [limit] | [limit] | [limit] | [limit] |
| Projects | [limit] | [limit] | [limit] | [limit] |
| Storage | [limit] | [limit] | [limit] | [limit] |
| API access | [yes/no] | [yes/no] | [yes/no] | [yes/no] |
| SSO | [no] | [no] | [yes/no] | [yes] |
| [Key feature] | | | | |

### Upgrade Triggers

_What forces users to upgrade:_

| Trigger | Tier Threshold | User Impact |
|---------|----------------|-------------|
| [Seat limit hit] | [3 users on Free] | [Can't add team members] |
| [Feature gate] | [Reports on Pro+] | [Can't export data] |
| [Usage cap] | [100 API calls/day] | [Integration breaks] |

### Paywalled Features

_Features explicitly gated by plan:_

- **Free**: [what's included]
- **Pro adds**: [list]
- **Business adds**: [list]
- **Enterprise adds**: [list]

## Workflow & Roles

### Team Structure

- **Team/org support**: [Yes/No]
- **Workspace concept**: [How they organize - single workspace, multi-workspace, hierarchy]
- **User roles available**: [Admin, Member, Viewer, Custom, etc.]

### Permissions & RBAC

| Role | Create | Edit | Delete | Admin | Billing |
|------|--------|------|--------|-------|---------|
| Owner | Yes | Yes | Yes | Yes | Yes |
| Admin | Yes | Yes | Yes | Yes | No |
| Member | Yes | Yes | No | No | No |
| Viewer | No | No | No | No | No |

### Collaboration Features

- **Approvals/workflows**: [Yes/No, details]
- **Comments/mentions**: [Yes/No]
- **Real-time collaboration**: [Yes/No]
- **Notifications**: [Email, in-app, Slack, etc.]

### Audit & Compliance

- **Audit logs**: [Yes/No, retention period]
- **Activity history**: [Yes/No]
- **Data export for compliance**: [Yes/No]

## Integrations & Lock-in

### Data Portability

| Direction | Format | Ease |
|-----------|--------|------|
| Import | [CSV, API, etc.] | [Easy / Medium / Hard] |
| Export | [CSV, PDF, etc.] | [Easy / Medium / Hard] |
| Bulk export | [Yes/No] | [notes] |

### API & Connectivity

- **Public API**: [Yes/No]
- **API type**: [REST / GraphQL / Both]
- **API documentation**: [Link or quality assessment]
- **Rate limits**: [if known]
- **Webhooks**: [Yes/No, events supported]

### Lock-in Mechanisms

_How they create switching costs:_

- **Data structure**: [Proprietary format? Hard to migrate?]
- **Integrations**: [Deep integrations that are hard to replicate?]
- **Network effects**: [Team collaboration, shared templates, etc.]
- **Workflow dependencies**: [Automations, custom fields, etc.]

## Trust Posture (B2B Reality)

### Security Page

- **Exists**: [Yes/No]
- **URL**: [link]
- **Quality**: [Detailed / Basic / Missing]

### Compliance Claims

| Certification | Claimed | Verified |
|---------------|---------|----------|
| SOC2 Type I | [Yes/No] | [link if available] |
| SOC2 Type II | [Yes/No] | [link if available] |
| ISO 27001 | [Yes/No] | [link if available] |
| GDPR | [Yes/No] | [link if available] |
| HIPAA | [Yes/No] | [link if available] |
| [Other] | | |

### Data Hosting

- **Cloud provider**: [AWS / GCP / Azure / Other]
- **Regions available**: [US, EU, etc.]
- **Data residency options**: [Yes/No]

### Privacy

- **Privacy policy**: [Link]
- **Data processing agreement**: [Available?]
- **Sub-processors list**: [Published?]

## Weak Points (from Reviews)

_Source: G2, Capterra, Trustpilot, Reddit, forums, support docs_

| Source | Complaint (Verbatim) | Underlying Pain | Severity | Frequency |
|--------|---------------------|-----------------|----------|-----------|
| [G2] | "[exact quote]" | [what actually hurts] | [High/Med/Low] | [High/Med/Low] |
| [Capterra] | "[exact quote]" | [pain] | [severity] | [frequency] |
| [Reddit] | "[exact quote]" | [pain] | [severity] | [frequency] |
| [Support docs] | "[known issue]" | [pain] | [severity] | [frequency] |

### Pain Categories Coverage

_Station 03 requires at least one pain in each category:_

- [ ] **Onboarding friction**: [pain or "none found"]
- [ ] **Collaboration/permissions**: [pain or "none found"]
- [ ] **Reporting/exporting**: [pain or "none found"]
- [ ] **Reliability/support**: [pain or "none found"]

## Summary Assessment

### Strengths

1. [Strength 1]
2. [Strength 2]
3. [Strength 3]

### Weaknesses

1. [Weakness 1 - opportunity for us]
2. [Weakness 2]
3. [Weakness 3]

### Opportunity for Differentiation

[1-2 sentences on where we could beat this competitor]

## UI Benchmark (optional — v0.6+)

<!--
  Include only when the user opted into UI benchmarking in /atomicspec.AnalyzeCompetitors.
  Delete this section otherwise. Feeds summary.md "UI Patterns Summary", which
  /atomicspec.plan Phase 0.8 Step 3.5 (Visual Direction) route (b) consumes.
  Legal guard: describe PATTERNS and STRUCTURE only. Never copy logos, icon sets,
  illustrations, copy, an exact palette + type pairing, or pixel-close layouts.
  Public sources only (Mobbin / Refero MCP, public pages, app-store screenshots,
  public demos); respect Terms of Service, no scraping behind logins.
-->

| Field | Observation |
|-------|-------------|
| Layout pattern | [shell: top bar / left rail / split view; content width] |
| Navigation model | [tabs / rail / command palette / breadcrumbs] |
| Density | [compact / comfortable; row & control heights] |
| Type / color character | [serif/sans/mono, contrast, dominant vs accent — described, not copied] |
| Onboarding | [first-run flow, checklist, sample data] |
| Empty / loading / error states | [how each is handled; skeleton vs spinner] |
| Primary CTA placement | [where the main action lives on key screens] |
| Forms | [inline validation, layout, error copy style] |
| Responsive behavior | [what collapses at 375 / 768] |
| Accessibility notes | [focus visibility, contrast, keyboard support observed] |

- **Borrow (pattern)**: [structural idea worth adopting]
- **Avoid (brand-specific)**: [their identity elements, or patterns that hurt users]
- **Screenshots**: [`competitive-analysis/ui-screenshots/[name]-[screen].png`]

## Notes

[Additional observations, screenshots referenced, demo notes, etc.]

---

_Analysis conducted as part of /atomicspec.AnalyzeCompetitors_

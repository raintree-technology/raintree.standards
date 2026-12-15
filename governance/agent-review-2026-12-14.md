---
type: Review Record
title: Agent profile review, December 14, 2026
description: Review that renewed eight overdue task profiles, with the routes and evidence citations corrected, the external facts checked, and the items left for human review.
tags: [governance, review, agent, evidence, profiles]
generated: { by: claude/opus-5.5, at: "2026-12-15T00:00:14Z" }
---

# Agent profile review, December 14, 2026

## Outcome

Eight profiles had passed `review_by`. Each was compared with the standards it requires and routes to. Seven had missing routes or inaccurate completion evidence and were corrected. `PROFILE-LEGAL-DOCUMENT` matched its standard and only its dates changed. All eight were renewed with their previous three-month interval, so the next review is due March 14, 2027.

This record is review evidence, not independent `verified` provenance and not qualified legal, privacy, security, accessibility, or platform approval. The author and reviewer are the same actor, `claude/opus-5.5`. No document status, `depends_on` list, or `verified` field was changed.

## Scope

Reviewed profiles: `PROFILE-APPLE-INTERFACE`, `PROFILE-CODE-REMOVAL`, `PROFILE-COMMERCIAL-EVIDENCE-REVIEW`, `PROFILE-LEGAL-DOCUMENT`, `PROFILE-MARKETING-LIFECYCLE`, `PROFILE-REDIS-CHANGE`, `PROFILE-SECRETS-MANAGEMENT`, `PROFILE-SPECIALIST-MARKETING`.

The rule text of the required standards was read. These conditional targets were read only as scope statements and rule titles: `DATA-DATABASE`, `DATA-QUALITY`, `GROWTH-EXPERIMENTS`, `ENGINEERING-TESTING`, `ENGINEERING-JS-QUALITY`, `OPERATIONS-LOGGING`, `PRODUCT-DELIVERY`, `CONTENT-ERRORS`, and `WEB-QUALITY`. `INTEGRATIONS-VENDOR` and `PLAYBOOK-GSC` were read in part. Routed profiles were checked mainly for their conditional routes. The standards themselves were not re-reviewed.

## Checks performed

- Compared every rule ID cited as completion evidence with the rule it names.
- Compared each conditional route with the current scope of its target, and looked for standards and profiles added since the last review.
- Checked these external facts against first-party sources on December 14, 2026:

| Subject | Result |
|---|---|
| Infisical | Service tokens are still documented as deprecated. Telemetry is on by default in the command-line tool and in self-hosted instances, and both have an off switch. |
| Redis | Pub/Sub is still at-most-once. `WAIT` still does not give strong consistency. |
| Knip, deptry, Vulture | Knip production and strict modes, deptry `DEP001` through `DEP005`, and Vulture 2.16 match the standard. |
| Apple Human Interface Guidelines | The platform pages cited by `APPLE-PLATFORM-INTERACTION` are still published. Their content was not compared. |
| Federal Trade Commission negative option rule | The February 12, 2026 final rule and the March 13, 2026 proposal were the latest rulemaking found in the Federal Register. Both are consistent with `LEGAL-PUBLISHED-TERMS`. |

- Ran the full validator and test list from `CONTRIBUTING.md` after the changes.

Ruff documentation, Google Play data safety, Resend webhook, and Google Analytics 4 pages were confirmed reachable only. Their content was not compared.

## Findings and resolutions

| Profile | Finding | Resolution |
|---|---|---|
| All except `PROFILE-LEGAL-DOCUMENT` | No route to `ENGINEERING-TOOL-TELEMETRY`, added November 29, 2026. | Added a route with a condition specific to each profile. |
| `PROFILE-APPLE-INTERFACE` | Required `CONTENT-INTERFACE` had no completion evidence, and release rules `DESIGN-INTERACTION-009` through `-012` and `-018` were absent. One route joined analytics and experiments with "or". No routes for code changes, user-facing failures, or legal interactions. | Added the evidence, split the route, and added the three routes. Widened the accessibility evidence to `FND-ACCESSIBILITY-001` through `-007`. |
| `PROFILE-CODE-REMOVAL` | No route to `PROFILE-SOFTWARE-CHANGE`. | Added the route. |
| `PROFILE-COMMERCIAL-EVIDENCE-REVIEW` | No evidence for `WRITING-FUNCTIONAL-013` when a memo governs a high-impact decision. | Added conditional evidence. |
| `PROFILE-LEGAL-DOCUMENT` | None. Routes and evidence match `LEGAL-PUBLISHED-TERMS`. | Renewed dates only. |
| `PROFILE-MARKETING-LIFECYCLE` | No routes for legal documents, project showcase pages, or platforms without a playbook. | Added the three routes. |
| `PROFILE-REDIS-CHANGE` | Secret work routed to the standard and skipped its profile. Overload evidence omitted `OPERATIONS-RELIABILITY-010`. No routes for code changes or managed providers. | Routed to `PROFILE-SECRETS-MANAGEMENT`, added the citation, and added the two routes. |
| `PROFILE-SECRETS-MANAGEMENT` | Recovery exercises cited `OPERATIONS-RELIABILITY-005`, which covers incident command. Integrated verification omitted `SECURITY-APPLICATION-015`. No routes for code changes, Redis access, or platforms without a playbook. | Cited `OPERATIONS-RELIABILITY-003` and `-006`, added `SECURITY-APPLICATION-015`, and added the three routes. |
| `PROFILE-SPECIALIST-MARKETING` | `SALES-REVENUE-OPERATIONS` was routed without completion evidence. App store and media rules were missing from the task-contract evidence, and outreach rules `-006` and `-007` from launch evidence. Two conditional citations read as unconditional. No routes for core lifecycle work, legal documents, Google Analytics 4, Resend, or other platforms. | Added the evidence, the "as activated" qualifiers, and the routes. |

## Outside this batch

`ENGINEERING-TOOL-TELEMETRY`, `INTEGRATIONS-VENDOR`, and several other route targets are drafts. A route makes them apply to matching work. It does not change their status.

Apple's App Review Guidelines were last updated October 16, 2026. `DISCOVERY-APP-STORES` was renewed on December 3, 2026, and this review did not compare that update with it.

## Human review still required

- `PROFILE-LEGAL-DOCUMENT`: a legal owner should decide whether service-level, support, and security commitments route to `OPERATIONS-RELIABILITY` and `SECURITY-APPLICATION`.
- `PROFILE-LEGAL-DOCUMENT`: renewal confirms that the profile matches its standard, not that its legal substance is sufficient.
- `PROFILE-SECRETS-MANAGEMENT`: a security reviewer should confirm the corrected recovery and verification citations.
- `PROFILE-APPLE-INTERFACE`: the design owner should confirm that the full set of release design rules applies to small native changes.
- A non-author reviewer must inspect the committed revision before any `verified` provenance is recorded.

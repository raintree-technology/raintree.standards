---
type: Review Record
title: Agent source review, December 3, 2026
description: Source freshness review that renewed 30 expired source-register entries and 7 integration source sets, with the link check, the corrections made, and the items left for human review.
tags: [governance, review, agent, evidence, sources]
generated: { by: claude/opus-5.5, at: "2026-12-03T06:45:00Z" }
---

# Agent source review, December 3, 2026

## Outcome

Thirty source-register entries had passed `next_review`, which failed `ruby scripts/validate_catalog.rb` on `main` from November 29, 2026. All seven integration bundles had also passed their official-source review dates, which failed `ruby scripts/validate_integrations.rb`. Each entry's cited sources were reread against current first-party pages on December 3, 2026. Text that no longer matched its source was corrected, and every entry was renewed with its previous review interval.

This record is review evidence, not independent `verified` provenance and not qualified legal, privacy, security, accessibility, or platform approval. The author and reviewer are the same actor, `claude/opus-5.5`. No document status or `verified` field was changed.

## Scope

Renewed entries: `FND-ACCESSIBILITY`, `AI-AGENTS`, `DATA-REDIS`, `ENGINEERING-CODE-REMOVAL`, `ENGINEERING-JS-QUALITY`, `MARKETING-LIFECYCLE`, `MARKETING-PAID-MEDIA`, `MARKETING-DIRECT-OUTREACH`, `MARKETING-PUBLIC-ENGAGEMENT`, `MARKETING-DISTRIBUTION`, `DISCOVERY-APP-STORES`, `MEDIA-PRODUCTION-RIGHTS`, `OPERATIONS-LOGGING`, `SEO-FOUNDATIONS`, `WEB-QUALITY`, `WEB-WEBMCP`, `PLAYBOOK-AGENT-DESIGN-GUIDANCE`, `LEGAL-PUBLISHED-TERMS`, `SECURITY-SECRETS`, `PLAYBOOK-STRIPE`, `PLAYBOOK-PLAID`, `PLAYBOOK-VERCEL`, `PLAYBOOK-RESEND`, `PLAYBOOK-NEON`, `PLAYBOOK-CLOUDFLARE`, `PATTERN-VERIFIED-AGENT-WORKFLOW`, `PLAYBOOK-APPLE-HIG`, `APPLE-PLATFORM-INTERACTION`, `PLAYBOOK-GA4`, `PLAYBOOK-GSC`.

For each entry, `reviewed_on` is now 2026-12-03, `next_review` keeps the prior interval, and `source_version` names what was read. Document front matter (`last_reviewed`, `review_by`, `stale_after`) matches the register.

Renewed integration bundles: `cloudflare`, `google-search-console`, `neon`, `plaid`, `resend`, `stripe`, `vercel`. Each `sources.yaml` now has `reviewed_on: 2026-12-03` and `next_review` set by its `cadence_days`.

## Checks performed

- Requested 279 distinct URLs cited by the renewed documents. 261 returned `200` and 3 returned `202`.
- Requested the 102 distinct URLs in the integration `sources.yaml` files after the corrections below. All 102 returned `200`.
- 15 of the document URLs returned `404`. One was a broken US Code link, now replaced. One is the `example.com` placeholder in an example. The other 13 are FTC pages that refuse automated clients. Their access status confirms nothing about content, so those claims keep an access limitation.
- Compared each cited claim with the current source and with the vendor changelog since the last review.
- Ran the full validator and test list from `CONTRIBUTING.md` after the changes.

## Findings and resolutions

| Document | Finding | Resolution |
|---|---|---|
| `playbooks/plaid.md` | Plaid retired its Development environment on June 20, 2024. | Rule now names Sandbox and Production only. |
| `playbooks/vercel.md` | Vercel replaced sensitive variables with Config and Secret types. | Rule and source title now use the Secret type. |
| `playbooks/neon.md`, `integrations/neon/sources.yaml` | Branch restore docs moved. | Updated the URL in three places. |
| `playbooks/cloudflare.md`, `integrations/cloudflare/sources.yaml` | Workers best-practices page moved. | Updated the URL. |
| `legal/published-terms-and-notices.md` | US Code link returned `404`. | Updated to the current OLRC URL in two places. |
| `marketing/direct-outreach.md` | FCC 26-67 amended the consent-revocation rules, effective November 25, 2026. | Added the order as a source and noted what it changes. |
| `ai/agentic-systems.md` | Anthropic engineering posts moved to `/research/`; the OpenAI agent safety page is gone after Agent Builder shut down on November 30, 2026. | Updated six URLs and replaced the OpenAI source with its guardrails and human review guide. |
| `playbooks/agent-design-guidance.md` | Same Anthropic move; the latest-model page no longer covers evaluation. | Updated two URLs and cited the evaluation best-practices guide. |
| `seo/foundations.md` | OpenAI moved its crawler documentation; llms.txt is now version 2.1. | Updated the source and version note. |
| `web/webmcp.md` | The draft renamed `RegisteredTool` to `Tool`, fixed the registration race, removed the declarative API on October 8, 2026, and added `outputSchema`. | Rewrote the affected text and dates. |
| `engineering/javascript-quality.md` | Trellis 0.3.2 ships Biome 2.5.14 and uses a string `extends`; Biome docs moved. | Updated the version, commit, config example, and six URLs. |
| `operations/logging.md` | Pino 10.4.0 applies `redact` in the browser. | Scoped the browser caveat to earlier releases. |
| `playbooks/apple-hig-audit.md` | Audit tool is at 2.1.0. | Updated the review note. |
| 13 FTC pages | Automated requests return `404`. | Access limitation recorded; content not rechecked. |

## Outside this batch

`foundations/user-trust.md` (`FND-TRUST`) and `security/application.md` (`SECURITY-APPLICATION`) still cite the retired OpenAI agent safety page. They were not due for review and were not changed in this batch. A follow-up change on December 3, 2026 replaced that citation in both with the guardrails and human review guide.

## Human review still required

- `SECURITY-SECRETS`: a security reviewer should confirm the Infisical approval enforcement mode and point-in-time recovery scope.
- `APPLE-PLATFORM-INTERACTION`: the design owner should decide whether to add scenarios for foldable iPhone and Mac touch input.
- `ENGINEERING-JS-QUALITY`: the upstream anti-slop guidance now recommends `cloudflare/oxlint-config`; an engineering owner should decide whether to follow.
- `MARKETING-DIRECT-OUTREACH`: whether to adopt the exclusive revocation method FCC 26-67 permits is a legal decision.
- A non-author reviewer must inspect the committed revision before any `verified` provenance is recorded.

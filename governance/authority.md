---
type: Governance
title: Authority and requirement levels
description: Defines requirement strength, precedence, conflict handling, and freshness semantics.
tags: [governance, authority, requirements]
generated: { by: claude-code/claude-opus-5-5, at: "2026-12-14T00:00:00Z" }
---

# Authority and requirement levels

Standards are binding according to their rule-level labels, not according to how strongly the prose happens to be worded.

## Requirement levels

| Level | Meaning | Agent behavior |
|---|---|---|
| `required` | A release or decision gate | Block completion or record an approved exception |
| `recommended` | The default approach | Follow it or state a concrete, context-specific reason for deviating |
| `contextual` | Binding when its stated condition is true | Determine and record whether the condition applies |
| `optional` | A useful enhancement | Consider it without implying it is required |
| `avoid` | Usually harmful | Do not use without a documented justification |
| `prohibited` | Unacceptable | Do not proceed; an ordinary exception cannot authorize it |

The RFC-style words MUST, SHOULD, and MAY may appear in source material, but library documents use the levels above.

## Rule construction

An enforceable rule contains:

- A stable ID
- One independently testable requirement
- The conditions under which it applies
- A reason tied to user, business, security, or operational risk
- Verification evidence an agent can inspect
- Exceptions or escalation instructions where appropriate

Broad advice belongs in explanatory guidance, not in a `required` rule.

## Profile composition

A profile's front-matter `depends_on` list is the authoritative machine-readable set of standards that always apply. Its **Required standards** section must contain the same IDs and explains why they apply.

When more than one profile applies, combine their required standards. Conditional routes are additive: activate every route whose condition is true. The task is complete only when it satisfies the completion evidence from every active profile and standard. If two active rules conflict, use the conflict process below.

A conditional route must name a governed ID. If this library has no applicable standard, the route must state the gap, name the role that must decide, and require the governing external policy or decision to be recorded.

## Conflicts

Use the precedence in `AGENTS.md`. When two repository rules at the same level conflict, prefer the more specific rule and report the conflict to the library owner. Do not quietly choose the easier rule.

## Freshness

The `last_reviewed` date means the content was intentionally assessed on that date; it does not guarantee that a volatile external fact remains current. Revalidate claims involving laws, platform behavior, vendor limits, browser support, search engines, or active threats before relying on them.

A passed review deadline (`next_review` in `source-register.yaml` or an integration's `sources.yaml`, or a document's `review_by` and `stale_after`) does not make the library malformed. Ordinary validation prints it as a warning and passes. `ruby scripts/validate_catalog.rb --release` fails on it, and `ruby scripts/check_freshness.rb` lists every passed deadline and those due within 21 days. A review is current through its due date. A missing, invalid, or inconsistent date is always a validation error.

## Verification and document maturity

`generated` identifies who created or materially changed an artifact. It is not approval. `verified` records an independent reviewer who checked the exact artifact and its material evidence. High-impact security, legal, privacy, financial, accessibility, or regulatory content requires a qualified human reviewer before it is treated as approved for that domain.

The library version identifies the public contract for its structure and stable IDs. It does not certify every document. Draft status, review metadata, and unresolved evidence remain visible after a library release. The `--release` check confirms that the catalog is marked ready, the README is a release entry point, and no review deadline has passed.

## Changes to governed IDs

`ruby scripts/check_rule_changes.rb --base REF` compares the working tree with its merge base. A pull request fails when it removes a rule or governed document, lowers or redirects a rule level, retitles a rule, restores a removed ID, moves `governance_status` other than one step forward (`draft`, `active`, `deprecated`, `retired`), or adds or changes a `verified` event, unless it adds or edits an entry under `## Unreleased` in `CHANGELOG.md` that names each affected ID (or the path of a document without one). Explained changes are still printed for review. Reusing a retired rule ID for a different rule always fails.

The check reads text. It cannot prove who recorded a `verified` event, whether a changelog entry is accurate, or whether reworded rule text under an unchanged title and level keeps its meaning. A person must review those.

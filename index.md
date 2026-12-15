---
okf_version: "0.2"
---

# raintree.standards

Use this index to find the task profile, standard, pattern, or playbook that matches
your work. If you are new to the library, read the [library overview](README.md), then
choose a profile under **Task profiles**.

## Browse by area

* [Agents](agents/) - Standards for agent verification and handoff.
* [AI](ai/) - Agent architecture, context, tools, evaluation, safety, and operation standards.
* [Analytics](analytics/) - Measurement and instrumentation standards.
* [API](api/) - Programmatic interface design, compatibility, errors, bounds, runtime behavior, and evolution.
* [Content](content/) - Interface content and state communication standards.
* [Data](data/) - Database and data-system standards.
* [Design](design/) - Interaction and design-system standards.
* [Discovery](discovery/) - App-store discovery, submission, and platform-listing standards.
* [Engineering](engineering/) - Architecture, testing, dependencies, and release standards.
* [Foundations](foundations/) - Cross-cutting evidence, trust, and safe-change requirements.
* [Governance](governance/) - Authority, contribution, and exception rules.
* [Growth](growth/) - Experimentation and durable growth standards.
* [Integration capability maps](integrations/) - Validated vendor surfaces, authority boundaries, workflows, and offline evaluations that support governed playbooks.
* [Knowledge](knowledge/) - Organizational source authority, provenance, access, lifecycle, retrieval, and answer standards.
* [Legal](legal/) - Published terms, notices, policies, assent, and legal-document change control.
* [Marketing](marketing/) - Core lifecycle marketing standards and coverage maps.
* [Media](media/) - Media production, accessibility, provenance, and rights standards.
* [Operations](operations/) - Reliability, incidents, recovery, support, and vendor standards.
* [Patterns](patterns/) - Preferred implementation approaches with explicit scope and tradeoffs.
* [Playbooks](playbooks/) - Versioned vendor and platform operating procedures.
* [Privacy](privacy/) - Personal-data purpose, choice, rights, retention, and sharing standards.
* [Product](product/) - Discovery, requirements, launch, onboarding, and outcome standards.
* [Sales](sales/) - Sales enablement, revenue operations, and pipeline-governance standards.
* [Search](seo/) - Search discovery and indexing standards.
* [Security](security/) - Application security design, implementation, and verification standards.
* [Task profiles](profiles/) - Progressive entry points for common work types.
* [Templates](templates/) - OKF-compatible authoring templates.
* [Testing reference](testing/) - Fast test selection, recipes, records, worked examples, and machine-readable routes.
* [Web](web/) - Public web quality standards.
* [Writing](writing/) - Standards for functional writing and change summaries.

## Start here

* [Library overview](README.md) - How the standards system is structured and used.
* [Agent instructions](AGENTS.md) - Read-only behavior, precedence, and maintenance rules for agents.
* [Authority and requirement levels](governance/authority.md) - Meaning of required, recommended, contextual, optional, avoid, and prohibited.
* [Coverage roadmap](roadmap.md) - Authored v1 domains, approval state, and post-v1 extensions.
* [Version 1 coverage matrix](coverage.md) - Bounded task coverage and approval status.
* [Testing field guide](testing/field-guide.md) - Rapid test-type, stage, smoke, synthetic, shadow, canary, and anti-pattern decisions.

## Task profiles

* [Apple interface](profiles/apple-interface.md) - Universal and Apple-specific interface requirements.
* [Agentic system](profiles/agentic-system.md) - Standards activated by model workflows, tool use, memory, delegation, and autonomous action.
* [Commercial evidence review](profiles/commercial-evidence-review.md) - Scope, provenance, claims, writing, trust, and handoff requirements for project and supplier evidence reviews.
* [Company brain](profiles/company-brain.md) - Source authority, access, lifecycle, retrieval, evaluation, and audit requirements for organizational knowledge systems.
* [Code removal](profiles/code-removal.md) - Reachability analysis, safe deletion, and final verification for unused code and dependencies.
* [Database change](profiles/database-change.md) - Standards activated by schema, migration, query, indexing, and recovery work.
* [Functional writing](profiles/functional-writing.md) - Clarity, evidence, trust, and review requirements for functional writing.
* [Product feature](profiles/product-feature.md) - Cross-domain completion requirements for user-facing features.
* [Growth experiment](profiles/growth-experiment.md) - Evidence, measurement, trust, and rollout requirements for experiments.
* [Public legal document](profiles/legal-document.md) - Scope, accuracy, presentation, assent, change control, and qualified review for public legal documents.
* [Marketing lifecycle](profiles/marketing-lifecycle.md) - Positioning, acquisition, conversion, onboarding, retention, and communication requirements.
* [Public web page](profiles/public-web-page.md) - Web, SEO, accessibility, privacy, performance, and verification requirements.
* [Reliability and incident](profiles/reliability-incident.md) - Service operation, incident response, recovery, and learning requirements.
* [Redis change](profiles/redis-change.md) - Redis workload, memory, client, security, availability, recovery, and messaging requirements.
* [Secrets and Infisical change](profiles/secrets-management.md) - Infisical adoption, access, delivery, precedence, rotation, exposure, operation, recovery, and migration requirements.
* [Software change](profiles/software-change.md) - Engineering, testing, safe-change, evidence, and verification requirements for ordinary software work.
* [Programmatic interface and service change](profiles/service-api-change.md) - Contract, security, reliability, and release requirements for APIs, libraries, SDKs, and services.
* [Specialist marketing](profiles/specialist-marketing.md) - Paid media, outreach, public engagement, revenue operations, app-store, media, and distribution requirements.
* [User interface feature](profiles/ui-feature.md) - Cross-platform interaction, accessibility, content, and product requirements.

## Foundations

* [Accessibility and inclusive interaction](foundations/accessibility.md) - Cross-platform accessibility targets and evidence.
* [Evidence and claims](foundations/evidence.md) - Evidence quality and honest reporting.
* [Safe and reversible change](foundations/safe-change.md) - Blast radius, recovery, and observability.
* [User trust](foundations/user-trust.md) - Informed choice and protection against manipulative behavior.

## Domain standards

* [API design and contracts](api/contracts.md) - Usable, compatible, bounded, observable, and recoverable programmatic interfaces.
* [Agentic systems](ai/agentic-systems.md) - Architecture, context, tools, autonomy, evaluation, safety, and operation for model-driven systems.
* [Agent verification and handoff](agents/verification.md) - Required verification and reproducible completion reporting.
* [Product and growth measurement](analytics/measurement.md) - Event contracts, metric definitions, validation, and minimization.
* [Database changes](data/database-changes.md) - Integrity, migration safety, query performance, and recovery.
* [Data quality and lifecycle](data/quality.md) - Meaning, ownership, lineage, validation, reconciliation, and lifecycle.
* [Redis design and operation](data/redis.md) - Workload contracts, memory, data models, clients, security, availability, recovery, and messaging.
* [Engineering quality](engineering/quality.md) - Architecture, canonical ownership, generated projections, testing, dependencies, review, provenance, and release readiness.
* [Software testing and verification](engineering/testing.md) - Risk-based test layers, bounded smoke tests, deterministic execution, failure coverage, fixtures, flakes, and release evidence.
* [Safe code removal](engineering/code-removal.md) - Knip, Ruff, deptry, contextual Vulture, analyzer canaries, bounded deletion, and final graph verification.
* [External tool telemetry](engineering/tool-telemetry.md) - Vendor telemetry, analytics, and crash reporting off by default for tools, CI, agents, and shipped SDKs.
* [JavaScript and TypeScript quality with Biome, Trellis, and anti-slop](engineering/javascript-quality.md) - Shared Biome, Trellis, Oxlint, and anti-slop policy for repository scope, type evidence, continuous integration, suppressions, and agent handoffs.
* [Error messages](error-messages.md) - User-facing failure content and review criteria.
* [Functional writing](writing/functional.md) - Clear, consistent, actionable documentation, explanations, summaries, interface text, reports, and messages.
* [Growth experiments](growth/experiments.md) - Hypotheses, assignment, guardrails, stopping, and learning.
* [Apple platform interaction](design/apple-platforms.md) - Platform-specific navigation, input, presentation, system integration, adaptation, and verification across Apple platforms.
* [Interface and interaction design](design/interaction.md) - Product-specific visual quality, complete flows, responsive behavior, design systems, and anti-slop review.
* [Interface content](content/interface.md) - Labels, guidance, states, confirmations, inclusive language, and localization.
* [Organizational knowledge systems](knowledge/organizational-knowledge.md) - Source authority, provenance, authorization, lifecycle, retrieval, answers, evaluation, and operation for company-brain systems.
* [Published legal terms and notices](legal/published-terms-and-notices.md) - Scope, accuracy, presentation, assent, versioning, change control, and operation of public legal documents.
* [Marketing lifecycle](marketing/lifecycle.md) - Positioning, research, acquisition, conversion, onboarding, retention, and communication.
* [Paid media and advertising operations](marketing/paid-media.md) - Campaign contracts, disclosures, targeting, account authority, spend, measurement, and closure.
* [Direct outreach and prospecting](marketing/direct-outreach.md) - Contact sourcing, channel authority, identity, suppression, vendors, and measurement.
* [Public, community, and partner engagement](marketing/public-engagement.md) - Public relations, social publishing, communities, creators, influencers, and partnerships.
* [Distribution, referral, and acquisition assets](marketing/distribution.md) - Listings, lead assets, referrals, incentives, contests, data movement, and retirement.
* [Public project showcase](marketing/project-showcase.md) - Truthful, useful project records across portfolios, repositories, and public profiles.
* [Sales enablement and revenue operations](sales/revenue-operations.md) - Claims, competitive intelligence, lead lifecycle, systems of record, forecasts, and handoffs.
* [App-store discovery and submission](discovery/app-stores.md) - Store metadata, policy, privacy declarations, review readiness, localization, and release monitoring.
* [Media production, accessibility, and rights](media/production-rights.md) - Source rights, releases, synthetic media, accessible alternatives, derivatives, and retention.
* [Operations and reliability](operations/reliability.md) - Objectives, observability, runbooks, incidents, recovery, support, and vendors.
* [TypeScript logging with Pino](operations/logging.md) - Pino-based structured logging, context, client observations, data protection, lifecycle, and delivery for TypeScript.
* [Personal data handling](privacy/data-handling.md) - Purpose, minimization, choice, rights, retention, sharing, and privacy risk.
* [Product delivery](product/delivery.md) - Discovery, requirements, prioritization, launch, onboarding, and outcome review.
* [Search foundations](seo/foundations.md) - Indexability, canonicalization, structured data, and migrations.
* [Application security](security/application.md) - Threat modeling, access control, input handling, secrets, dependencies, detection, and verification.
* [Secrets management with Infisical](security/secrets-management.md) - Infisical authority, hierarchy, identity, delivery, rotation, detection, control-plane operation, recovery, and migration.
* [External platform integrations](integrations/vendor-platforms.md) - Shared design, release, operation, recovery, and exit requirements for material providers.
* [Public web quality](web/quality.md) - Accessibility, performance, resilience, security, and agent readiness.
* [WebMCP tools for agent-accessible web applications](web/webmcp.md) - Progressive enhancement, tool contracts, authority, user control, origin exposure, and lifecycle verification for WebMCP.

## Patterns

* [Federated organizational knowledge](patterns/federated-knowledge.md) - Keep native sources authoritative while adapters produce governed evidence for shared retrieval.
* [Cross-layer policy conformance](patterns/cross-layer-policy-conformance.md) - Preserve policy obligations across policy-bearing transitions and distinguish first failure, containment, and release.
* [Verified agent workflow](patterns/verified-agent-workflow.md) - Separate model proposals from independent validation, bounded execution, and release decisions.

## Vendor and platform playbooks

* [Apple HIG interface audit](playbooks/apple-hig-audit.md) - Current Apple guidance with optional versioned HIG Doctor evidence.
* [Google Analytics 4 implementation](playbooks/google-analytics-4.md) - GA4 events, ecommerce, consent, identity, validation, and reconciliation.
* [Google Search Console operations](playbooks/google-search-console.md) - Ownership, discovery, inspection, monitoring, controlled action, and release evidence backed by a validated [capability map](integrations/google-search-console/).
* [Stripe](playbooks/stripe.md), [Plaid](playbooks/plaid.md), [Vercel](playbooks/vercel.md), [Resend](playbooks/resend.md), [Neon](playbooks/neon.md), and [Cloudflare](playbooks/cloudflare.md) - Separate provider procedures backed by discoverable manifests, official sources, workflows, evaluations, and optional agent-skill routes.
* [Standards conformance audit](playbooks/standards-audit.md) - Source-neutral profile routing, evidence inspection, rule findings, exceptions, and scoped conformance reporting.
* [Test strategy and suite design](playbooks/test-strategy.md) - Procedure for mapping behavior and risk to test layers and designing bounded smoke, CI, release, and production checks.
* [Agent design guidance and evaluation](playbooks/agent-design-guidance.md) - Procedure for maintaining repository design guidance, bounded primitives, matched evaluations, and production-feedback correction loops.

## Testing reference

* [Field guide](testing/field-guide.md) - Thirty-second routing, comparison tables, stage placement, and anti-pattern lookup.
* [Situation recipes](testing/recipes.md) - Minimum evidence for common changes, investigations, exercises, and releases.
* [Testing records](templates/testing-records.md) - Copyable evidence and decision records.
* [Worked examples and pilot findings](testing/worked-examples.md) - Applied website, service, and data-pipeline strategies.
* [Machine-readable routes](testing/routes.yaml) - Test-type, situation, rule, stage, recipe, and template mappings.

## Maintenance

* [Changelog](CHANGELOG.md) - Material requirement, profile, schema, lifecycle, and compatibility changes.
* [Code of Conduct](CODE_OF_CONDUCT.md) - Expected behavior and enforcement in project spaces.
* [Contributing](CONTRIBUTING.md) - Process for proposing and validating changes.
* [Contributing standards](governance/contributing.md) - Acceptance and review requirements.
* [Documentation accessibility and reader review](governance/documentation-quality.md) - Accessibility target, supported environments, and evidence for public documentation.
* [Exceptions](governance/exceptions.md) - Scoped deviation records and approval boundaries.
* [Version 1.0 readiness](governance/v1-readiness.md) - Release gates, reviewer roles, walkthroughs, and unresolved blockers.
* [Profile review, December 2026](governance/agent-review-2026-12-14.md) - Task profile renewal, route corrections, and open human review items.
* [Source review, December 2026](governance/agent-review-2026-12-03.md) - Source freshness renewal, corrections, and open human review items.
* [Full-catalog agent review](governance/agent-review-2026-08-13.md) - Source, structure, routing, policy-scope findings, and review limitations.
* [License](LICENSE.md) - Reuse terms for standards content and repository software.
* [Standard template](templates/standard.md) - Starting point for a governed standard.
* [Profile template](templates/profile.md) - Starting point for a task-oriented bundle.
* [Pattern template](templates/pattern.md) - Starting point for an optional architecture pattern.
* [Comprehension review template](templates/comprehension-review.md) - Evidence for representative-reader understanding.
* [Independent review template](templates/independent-review.md) - Evidence for qualified review independent of authorship.
* [Security response exercise template](templates/security-response-exercise.md) - Evidence for vulnerability and incident response exercises.
* [Testing records](templates/testing-records.md) - Evidence maps, suite contracts, quarantine, compatibility, exercise, canary, and retirement records.
* [Security policy](SECURITY.md) - Private and public reporting paths for security concerns.
* [Source register](source-register.yaml) - Review owners, source-set versions, volatility, and next review dates.
* [Third-party notices](THIRD_PARTY_NOTICES.md) - Attribution and license notices for upstream sources.

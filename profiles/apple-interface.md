---
id: PROFILE-APPLE-INTERFACE
title: Apple interface profile
description: Routes Apple-platform interfaces to universal quality requirements and a current Apple HIG audit.
type: profile
status: draft
governance_status: draft
owners: [apple-platforms, design, engineering, accessibility]
last_reviewed: 2026-12-14
review_by: 2027-03-14
stale_after: 2027-03-14
applies_to: [apple-interface, ios, ipados, macos, watchos, tvos, visionos]
tags: [profile, apple, hig]
depends_on: [DESIGN-INTERACTION, APPLE-PLATFORM-INTERACTION, FND-ACCESSIBILITY, CONTENT-INTERFACE, PLAYBOOK-APPLE-HIG, AGENT-VERIFICATION]
generated: { by: claude/opus-5.5, at: "2026-12-14T16:00:00-08:00" }
---

# Apple interface profile

Use for interfaces shipped on iOS, iPadOS, macOS, watchOS, tvOS, or visionOS.

## Required standards

The front-matter `depends_on` list is the authoritative machine-readable route. This section explains why each dependency applies and must match that list.

- `DESIGN-INTERACTION` — universal task, component, state, adaptation, and recovery behavior
- `APPLE-PLATFORM-INTERACTION` — Apple-specific platform scope, adaptation, input, system integration, and final-build evidence
- `FND-ACCESSIBILITY` — cross-platform accessibility target and evidence
- `CONTENT-INTERFACE` — clear and localizable interface language
- `PLAYBOOK-APPLE-HIG` — current Apple-platform guidance and audit procedure
- `AGENT-VERIFICATION` — final build inspection and reproducible handoff

## Conditional standards

- Software implementation, bug fix, refactor, or test-suite change → `PROFILE-SOFTWARE-CHANGE`
- New product behavior → `PRODUCT-DELIVERY`
- Personal or protected Apple-framework data → `PRIVACY-DATA`
- Authentication, authorization, secrets, files, networking, or payments → `SECURITY-APPLICATION`
- Public web content inside or linked from the app → `PROFILE-PUBLIC-WEB-PAGE`
- Analytics events or metrics → `ANALYTICS-MEASUREMENT`
- Experiment or controlled comparison → `PROFILE-GROWTH-EXPERIMENT`
- Third-party SDK, library, or embedded component added, upgraded, or reconfigured → `ENGINEERING-TOOL-TELEMETRY`
- User-facing failure → `CONTENT-ERRORS`
- Contract assent, privacy choice, recurring enrollment or cancellation, age assurance, or another legal-document interaction → `PROFILE-LEGAL-DOCUMENT`
- Model-generated or agentic behavior → `PROFILE-AGENTIC-SYSTEM`
- App Store metadata, submission, review, or discovery work → `DISCOVERY-APP-STORES` through `PROFILE-SPECIALIST-MARKETING`

## Completion evidence

- `APPLE-PLATFORM-INTERACTION-001` — The supported operating-system, device, display, window, input, accessibility, locale, and technology matrix is approved.
- `APPLE-PLATFORM-INTERACTION-002`, `APPLE-PLATFORM-INTERACTION-005`, and `APPLE-PLATFORM-INTERACTION-006` — Task adaptation, platform inputs, focus, navigation, windows, and multitasking are inspected on representative Apple environments.
- `APPLE-PLATFORM-INTERACTION-003` and `APPLE-PLATFORM-INTERACTION-004` — Native semantics, adaptive system resources, accessibility settings, appearance, language, and layout changes are verified.
- `APPLE-PLATFORM-INTERACTION-007` and `APPLE-PLATFORM-INTERACTION-008` — System-experience lifecycle states, current Apple sources, deployment targets, availability, and fallbacks are recorded.
- `APPLE-PLATFORM-INTERACTION-009` and `APPLE-PLATFORM-INTERACTION-010` — Final-build and shared-framework evidence identifies representative devices, inputs, assistive technologies, limitations, and platform overrides.
- `DESIGN-INTERACTION-001`, `DESIGN-INTERACTION-003`, and `DESIGN-INTERACTION-005` — Complete tasks, controls, and adaptive layouts satisfy the universal interaction contract.
- `DESIGN-INTERACTION-009` through `DESIGN-INTERACTION-012` and `DESIGN-INTERACTION-018` — The design rationale, representative content, visual system, independent anti-slop review, and fidelity of the running build are recorded.
- When motion exists, `DESIGN-INTERACTION-013` — Its purpose, frequency, timing, interruption, and reduced-motion behavior are verified.
- `CONTENT-INTERFACE-001` through `CONTENT-INTERFACE-008` — Rendered interface content matches behavior, consequence, accessibility, and locale conditions.
- `PLAYBOOK-APPLE-HIG` — Current Apple HIG pages, optional tool versions, manual review, findings, suppressions, gaps, and final retest are recorded.
- `FND-ACCESSIBILITY-001` through `FND-ACCESSIBILITY-007` — The declared accessibility target is met, and automated output is combined with manual and assistive-technology evidence.
- `AGENT-VERIFICATION-002` and `AGENT-VERIFICATION-005` — The final build and handoff identify exact environments, checks, limitations, and owners.

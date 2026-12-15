---
name: standards-navigator
description: Route a task through Raintree Standards when the user asks which Raintree standard or task profile applies, requests a governed checklist, or needs requirement IDs, verification evidence, exceptions, maturity, or review status. Select a profile only when the task maps clearly. When two or more profiles are plausible, present the closest profiles and ask the user to choose.
---

# Standards navigator

Use the installed library as the source of truth. Do not rely on remembered rule
text and do not claim certification.

## Select a route

1. Identify the task, intended outcome, affected system, and material risk.
2. Resolve the library root: `../../..` from the directory that contains this
   `SKILL.md` file, after following symlinks. If
   `<library-root>/scripts/route_profile.rb` does not exist there, this skill was
   copied out of the library. Stop and ask for the path to a raintree.standards
   checkout.
3. Run `ruby <library-root>/scripts/route_profile.rb --list --format json`.
4. Select a profile only when the task maps clearly to one profile's stated
   purpose. Otherwise, show the closest profile IDs, titles, and descriptions,
   then ask the user to choose.
5. Run `ruby <library-root>/scripts/route_profile.rb --profile PROFILE-ID --format json`.
6. Evaluate every entry in `conditionalRoutes` against the task. The
   standards it names are usually missing from `documents`.
   - When `condition` holds, follow `resolution`, which can limit when each ID
     applies. Route each activated `profile` once with step 5. Read the document at
     `path` for any other type; for a `rule`, apply that rule.
   - When `gap` is true, the library names no document for the condition. Report
     the gap and do what `resolution` says.
   - Report which conditions hold, and name any you cannot determine.
7. Read the dependency-ordered documents from the route before applying their
   rules. Preserve each document's source path, maturity, governance status,
   review dates, exceptions, warnings, and unresolved references.

## Apply the route

- Determine each rule's applicability from its stated condition.
- Treat every returned verification requirement as unverified until the task
  produces direct evidence.
- Record missing evidence as missing or unknown. Do not infer approval.
- Keep draft status visible. A released library can contain draft documents.
- Use the exception process when a required rule cannot be met; do not weaken or
  omit the rule.
- If routing returns `invalid-library`, stop governed work and report the exact
  validation findings.

## Output

Lead with the selected profile or the choice the user must make. Then report the
conditional routes that apply, applicable rule IDs, required evidence, draft or stale warnings, approved
exceptions, and unresolved gaps. Never describe the result as certified unless
an external certification authority supplied that exact claim.

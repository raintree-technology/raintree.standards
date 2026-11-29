---
id: ENGINEERING-TOOL-TELEMETRY
title: External tool telemetry
description: Requires external tools, CLIs, frameworks, editors, agents, and SDKs to run with vendor telemetry, analytics, and crash reporting off by default, set durably and verified.
type: standard
status: draft
governance_status: draft
release_target: post-v1
owners: [engineering, privacy, security]
last_reviewed: 2026-11-29
review_by: 2027-02-28
stale_after: 2027-02-28
applies_to: [software-change, dependency-change, vendor-change, ci-change, workstation-setup, agentic-system, standards-audit]
tags: [engineering, telemetry, privacy, tooling, dependencies, ci, agents]
depends_on: [FND-EVIDENCE, PRIVACY-DATA, SECURITY-SECRETS, INTEGRATIONS-VENDOR, ENGINEERING-QUALITY]
generated: { by: claude-code/claude-opus-5-5, at: "2026-11-29T00:30:00-08:00" }
sources:
  - id: nextjs-telemetry
    resource: https://nextjs.org/telemetry
    title: Next.js Telemetry
    author: organization:vercel
  - id: turborepo-telemetry
    resource: https://turborepo.dev/docs/telemetry
    title: Turborepo Telemetry
    author: organization:vercel
  - id: vercel-cli-telemetry
    resource: https://vercel.com/docs/cli/telemetry
    title: vercel telemetry
    author: organization:vercel
  - id: storybook-telemetry
    resource: https://storybook.js.org/docs/configure/telemetry
    title: Storybook Telemetry
    author: organization:storybook
  - id: prisma-cli-telemetry
    resource: https://www.prisma.io/docs/cli/telemetry
    title: Prisma CLI telemetry
    author: organization:prisma
  - id: astro-telemetry
    resource: https://astro.build/telemetry/
    title: Astro Telemetry
    author: organization:astro
  - id: claude-code-env-vars
    resource: https://code.claude.com/docs/en/env-vars
    title: Claude Code environment variables
    author: organization:anthropic
---

# External tool telemetry

External tools must not report on us by default. Every third-party CLI, framework,
build tool, package manager, editor, coding agent, CI action, and shipped SDK runs
with vendor usage telemetry, analytics, crash reporting, and feedback prompts turned
off, set in a durable place, and checked after setup and upgrades. Turning one on is
a recorded decision, not a default.

This standard covers data an external tool sends to its own vendor for the vendor's
use: usage telemetry, crash reports, update pings, and AI-tool use of our content.
Data we choose to send to a provider for our own use, such as error events to Sentry
or logs to a log store, is our observability. Its content is governed by
`ANALYTICS-MEASUREMENT`, `OPERATIONS-LOGGING`, `PRIVACY-DATA`, and
`INTEGRATIONS-VENDOR-007`. The SDK's own collection on top of that data, such as
default PII capture, client reports, or build-plugin telemetry, stays under rule 004.

This draft requires engineering, privacy, and security review before becoming stable.

## Rules

### ENGINEERING-TOOL-TELEMETRY-001 — Turn vendor telemetry off by default

**Level:** required  
**Applies when:** Installing, adding, upgrading, or running an external tool or dependency on a workstation, in CI, in a build, or in a deployed runtime.

Disable every vendor-bound usage telemetry, analytics, crash or error reporting,
feedback survey, and experiment or feature-flag beacon that the tool offers to turn
off. Decline opt-in prompts. Treat "anonymous" collection as telemetry. Update checks
that only announce a new version or feature count as telemetry and are turned off
(for example `NO_UPDATE_NOTIFIER=1`). Do not disable updates that deliver security
fixes (operating systems, browsers, coding agents, editors), license checks, or
functions the tool cannot work without; record those as accepted residual traffic
under rule 005. Delete stored anonymous IDs after turning collection off.

**Why:** Vendor telemetry can expose project names, account and team IDs, commands,
repository size, machine details, and error text to third parties without a purpose
we approved, and it adds outbound traffic that is hard to audit.

**Verify:**

- For each tool in the inventory, show the setting that disables each telemetry channel it documents.
- Run the tool's status or debug command where one exists (for example `next telemetry status`, `turbo telemetry status`, `vercel telemetry status`, `prisma telemetry status`) and record the result.

**Exceptions:** See rule 005.

### ENGINEERING-TOOL-TELEMETRY-002 — Set the opt-out where it cannot be forgotten

**Level:** required  
**Applies when:** A tool is used by more than one person, machine, CI job, or deployment.

Set opt-outs in a shared, versioned place rather than relying on each person's local
choice: committed project configuration where the tool reads it, the CI workflow or
runner environment, the build and runtime environment, and the managed workstation
shell or dotfiles. Set `DO_NOT_TRACK=1` as well, but never as the only control,
because many tools ignore it. Prefer the tool's environment variable over a config
file when the tool can send events before it reads its config.

**Why:** Per-user `telemetry disable` commands are lost on new machines, fresh CI
runners, containers, and reinstalls, and some tools send a first event before loading
project configuration.

**Verify:**

- Show the opt-out in the repository, CI configuration, deployment environment, and workstation setup that apply.
- Run the tool once on a fresh runner or clean environment and confirm it reports telemetry disabled.

**Exceptions:** A one-off tool used once by one person on one machine may use the local opt-out command if the run is recorded.

### ENGINEERING-TOOL-TELEMETRY-003 — Check telemetry before adopting a tool

**Level:** required  
**Applies when:** Proposing a new external tool, dependency, SDK, editor extension, agent, or CI action.

Before adoption, read the vendor's current telemetry and privacy documentation and
record what it collects, whether it is on by default, every off switch, and whether
any collection cannot be turned off. Prefer an equivalent tool without telemetry or
with telemetry off by default. A tool whose telemetry cannot be disabled needs an
exception under rule 005 before it is adopted.

**Why:** Telemetry is cheapest to control at selection time and expensive to remove
once a tool is embedded in builds and habits.

**Verify:**

- The dependency or vendor record names the telemetry source reviewed, its review date, and the chosen off switches.

**Exceptions:** None.

### ENGINEERING-TOOL-TELEMETRY-004 — Ship SDKs with vendor collection off

**Level:** required  
**Applies when:** Shipping a third-party SDK, library, or embedded component in an application, service, extension, or mobile app.

Configure shipped third-party code so it sends no usage telemetry to its vendor and
sends no user personal data by default. Turn off SDK self-reporting, default PII
capture, session replay, and automatic event collection unless an approved product
purpose under `PRIVACY-DATA` requires them. Data we deliberately send to a provider
as part of the integration is governed by `INTEGRATIONS-VENDOR`, not this rule.

**Why:** A library's defaults become our product's behavior toward users, and users
did not agree to share data with our vendors' product teams.

**Verify:**

- Inspect SDK initialization for each collection option and record its value.
- Capture network traffic from a production build and confirm no unapproved vendor endpoints receive requests.

**Exceptions:** See rule 005.

### ENGINEERING-TOOL-TELEMETRY-005 — Record any telemetry that stays on

**Level:** required  
**Applies when:** Telemetry is enabled on purpose, cannot be disabled, or must stay on because disabling it breaks required function such as updates.

Record the tool, the data sent, the recipient, the reason, the narrowest setting that
meets the need, the owner, and a review date. Enable only the specific channel that is
needed, not the tool's full telemetry. Follow the exception process in
`governance/exceptions.md`.

**Why:** An unrecorded exception becomes the new default and is never revisited.

**Verify:**

- Every enabled or unavoidable telemetry channel in the inventory links to an exception record with an owner and an unexpired review date.

**Exceptions:** None.

### ENGINEERING-TOOL-TELEMETRY-006 — Keep agents and automation from opting in

**Level:** required  
**Applies when:** An AI agent, script, bootstrap, or CI job installs, configures, or runs external tools.

Agents and automation must not enable telemetry, accept telemetry or feedback
prompts, or remove existing opt-outs. When a tool asks interactively, answer no or
use the non-interactive opt-out flag or variable. Agents set the documented opt-out
when they add a tool, and report any telemetry they could not disable.

**Why:** Agents and scripts answer prompts at scale and without the reader noticing,
so a single wrong default spreads across every machine and repository they touch.

**Verify:**

- Review agent instructions, bootstrap scripts, and CI setup for opt-out variables and the absence of opt-in commands.
- Inspect the agent's handoff for telemetry settings added and any that remain on.

**Exceptions:** None.

### ENGINEERING-TOOL-TELEMETRY-007 — Recheck after upgrades

**Level:** recommended  
**Applies when:** Upgrading a major or minor version of a tool, or at each review date.

Re-read the telemetry section of the release notes or docs after upgrades. Vendors
add channels, rename variables, and reset local choices. Update the opt-out and the
inventory when they do.

**Why:** An opt-out that was correct last year can silently stop working.

**Verify:**

- The upgrade record notes the telemetry check, and the tool's status command still reports disabled.

**Exceptions:** Patch upgrades may skip the check unless the release notes mention telemetry, analytics, or privacy.

### ENGINEERING-TOOL-TELEMETRY-008 — Keep our content out of AI vendor training

**Level:** required  
**Applies when:** Using an AI chat app, coding agent, editor assistant, or model API with company code, documents, or business data.

Turn off every account and workspace setting that lets the vendor use our prompts,
files, code, or outputs to train or improve its models, and turn on the vendor's
privacy or no-retention mode where one exists. Set it on each account that is used,
not only the admin account. When personal data can reach the model, `PRIVACY-DATA-016`
also applies.

**Why:** Content used for training can leave our control permanently, and these
settings are per account, default on in many consumer plans, and reset when plans
change.

**Verify:**

- For each AI tool and account in use, record the training and retention setting and the date checked.
- Recheck after a plan, workspace, or account change.

**Exceptions:** See rule 005.

## Guidance

### Known switches

Rows for Next.js, Turborepo, Vercel CLI, Prisma, Storybook, Astro, and Claude Code were
checked against the cited vendor documentation on 2026-11-28; Expo, fastlane, and
neonctl were checked against vendor docs or installed code on 2026-11-29. The other rows come from
community opt-out lists. Verify every row against current vendor docs before relying on
it; vendors rename these.

| Tool | Environment variable | Other switch |
| --- | --- | --- |
| Any tool that honors it | `DO_NOT_TRACK=1` | Not widely honored; never the only control |
| Next.js | `NEXT_TELEMETRY_DISABLED=1` | `next telemetry disable` |
| Turborepo | `TURBO_TELEMETRY_DISABLED=1` | `turbo telemetry disable` |
| Vercel CLI | `VERCEL_TELEMETRY_DISABLED=1` | `vercel telemetry disable` (local only) |
| Prisma CLI | `PRISMA_DISABLE_TELEMETRY=1` | `prisma telemetry disable` |
| Storybook | `STORYBOOK_DISABLE_TELEMETRY=1` | `core.disableTelemetry: true`; the variable also stops the boot event |
| Astro | `ASTRO_TELEMETRY_DISABLED=1` | `astro telemetry disable` |
| Nuxt | `NUXT_TELEMETRY_DISABLED=1` | `telemetry: false` in `nuxt.config` |
| Expo | `EXPO_NO_TELEMETRY=1` | `EXPO_OFFLINE=1` also stops it |
| fastlane | `FASTLANE_OPT_OUT_USAGE=YES` | `opt_out_usage` in the Fastfile |
| neonctl | None | `--no-analytics` on every run |
| GitHub CLI | `GH_TELEMETRY=0` | `gh config set telemetry disabled` |
| npm update notices | `NO_UPDATE_NOTIFIER=1` | None |
| Wrangler | `WRANGLER_SEND_METRICS=false` | `wrangler telemetry disable` |
| Yarn 2+ | `YARN_ENABLE_TELEMETRY=0` | `enableTelemetry: false` in `.yarnrc.yml` |
| Homebrew | `HOMEBREW_NO_ANALYTICS=1` | `brew analytics off` |
| Stripe CLI | `STRIPE_CLI_TELEMETRY_OPTOUT=1` | None |
| Google Cloud CLI | `CLOUDSDK_CORE_DISABLE_USAGE_REPORTING=true` | `gcloud config set disable_usage_reporting true` |
| .NET CLI | `DOTNET_CLI_TELEMETRY_OPTOUT=1` | None |
| Claude Code | `DISABLE_TELEMETRY=1`, `DISABLE_ERROR_REPORTING=1` | `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1` also blocks auto-update; record it under rule 005 if used |
| VS Code | None | `"telemetry.telemetryLevel": "off"` |

### Where to put them

- **Repository:** committed tool config (`.yarnrc.yml`, `.storybook/main.ts`, `nuxt.config`) and a documented `.env.example` entry for variables.
- **CI:** a workflow-level `env:` block so every job inherits it.
- **Build and runtime:** the deployment platform's environment for build steps that invoke these tools.
- **Workstations:** the shared dotfiles shell profile, and the launchd user environment so GUI apps and background jobs get the same switches.
- **Network:** a hosts-file block for hosts that only receive telemetry, as a backstop. Never block a host that also serves an API the tool needs.

Opt-out variables are not secrets. Keep them out of secret stores so they stay visible
in review.

### Common failures

- Running `telemetry disable` once on a laptop and assuming CI is covered.
- Setting only `DO_NOT_TRACK=1`.
- Setting a config option that loads after the first event is sent.
- An agent accepting a "help improve this tool" prompt during setup.
- Leaving a shipped SDK's default PII capture or session replay on.
- Setting opt-outs in the shell profile only, so GUI apps and launchd jobs never see them.
- Setting opt-outs in CI but not in the deployment platform's build environment.

## Examples

Compliant: A Next.js monorepo sets `NEXT_TELEMETRY_DISABLED=1`,
`TURBO_TELEMETRY_DISABLED=1`, `VERCEL_TELEMETRY_DISABLED=1`, and `DO_NOT_TRACK=1` in
the CI workflow `env:` block and the shared shell profile. A fresh runner prints
"disabled" for `next telemetry status` and `turbo telemetry status`.

Non-compliant: A developer ran `next telemetry disable` locally. CI, previews, and a
new teammate's machine still send build telemetry, and nothing records it.

## Sources

- Vercel, [Next.js Telemetry](https://nextjs.org/telemetry). Reviewed November 28, 2026.
- Vercel, [Turborepo Telemetry](https://turborepo.dev/docs/telemetry). Reviewed November 28, 2026.
- Vercel, [vercel telemetry](https://vercel.com/docs/cli/telemetry). Reviewed November 28, 2026.
- Storybook, [Telemetry](https://storybook.js.org/docs/configure/telemetry). Reviewed November 28, 2026.
- Prisma, [telemetry](https://www.prisma.io/docs/cli/telemetry). Reviewed November 28, 2026.
- Astro, [Telemetry](https://astro.build/telemetry/). Reviewed November 28, 2026.
- Anthropic, [Claude Code environment variables](https://code.claude.com/docs/en/env-vars). Reviewed November 28, 2026.

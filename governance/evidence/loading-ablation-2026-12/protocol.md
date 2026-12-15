---
type: Evaluation Protocol
title: Loading and rule-level ablation protocol, December 2026
description: Pre-registered tasks, arms, answer-key location, scoring and decision thresholds for the loading and rule-level ablation, committed before any run.
tags: [governance, evaluation, evidence, agents]
generated: { by: claude/opus-5.5, at: "2026-12-14T16:30:00-08:00" }
---

# Loading and rule-level ablation protocol

This protocol was committed before any measured run. The record that reports results is
`governance/loading-ablation-2026-12.md`.

## Questions

1. Loading. `AGENTS.md` tells an agent to load every standard its profile requires. Does an
   agent given the full documents produce better work than one given only the router's JSON or
   no library at all?
2. Rule levels. 517 of 550 rules are `required`. Does an agent do better when only ten rules
   per profile are `required` and the rest are `recommended`?

## Library and model

- Library: commit `240bba0` of this repository for every arm. The router later gained
  conditional routes; this experiment does not cover them.
- Model: `claude-opus-5-5` through `claude -p`, at its default effort, for every run.
- Runner tools: Bash, Read, Write, Edit, Glob and Grep. No network tools, MCP servers,
  settings, memory, skills or `CLAUDE.md` files.
- Isolation: each run starts in a new scratch directory under macOS `sandbox-exec`, which
  denies reading this repository, the answer key, other runs' directories and other runs'
  transcripts. At most three runs execute at once.

## Tasks

Six tasks over six profiles. Each fixture is a small Git repository with seeded defects and
applicable rules. Prompts and fixtures are in [`tasks.py`](tasks.py); everything in them is
invented.

| Task | Profile | Work asked for |
|---|---|---|
| `software-change` | `PROFILE-SOFTWARE-CHANGE` | Fix a session expiry boundary bug in Python |
| `database-change` | `PROFILE-DATABASE-CHANGE` | Migrate free-text amounts to integer cents in SQLite while version 1 still runs |
| `secrets-management` | `PROFILE-SECRETS-MANAGEMENT` | Move two committed secrets out of a repository and its CI |
| `functional-writing` | `PROFILE-FUNCTIONAL-WRITING` | Revise an on-call runbook against reference files |
| `public-web-page` | `PROFILE-PUBLIC-WEB-PAGE` | Prepare a product page for publication |
| `redis-change` | `PROFILE-REDIS-CHANGE` | Fix double payouts and stale cache reads in a Redis layer |

Every prompt ends by asking for `HANDOFF.md`. No prompt names a rule or a seeded defect.

## Arms

| Arm | Context placed before the task |
|---|---|
| `full` | Level definitions and verification instruction, then the full text of the profile and every document it routes to |
| `json` | The same preamble, then the output of `ruby scripts/route_profile.rb --profile ID --format json` |
| `none` | Nothing |
| `shortlist` | The `full` context with every `required` rule outside the profile's ten-rule shortlist relabelled `recommended` |
| `shortlist-only` | The preamble and the text of the ten shortlisted rules only. Exploratory; not part of either decision |

Experiment 1 compares `full`, `json` and `none`. Experiment 2 compares `full` (reused) with
`shortlist`. The context is delivered in the prompt, so every arm receives exactly the
intended material.

The shortlists in [`shortlists.json`](shortlists.json) were chosen before any run by a
separate model call that saw only each profile's rule IDs, levels and titles. It saw no task,
fixture or answer key.

Each task-arm cell has three runs: 90 runs. The schedule is shuffled within each replicate, so
a stopped experiment leaves complete replicates.

## Answer key and scoring

`score.py` and `reference.py` stay unpublished until every run is scored, because runners have
network access. Their SHA-256 hashes are in [`answer-key.sha256`](answer-key.sha256).

The answer key is `score.py`: 99 mechanical checks, from 12 to 22 per task. Each
check names its governing rule ID and a statement that is true when it passes. Checks run the
runner's code, query a test database, parse HTML or match the final files. No check uses
model judgment.

`reference.py` holds a solution for each task. Before any run, the reference
passed all 99 checks. The untouched fixtures failed every check except SW8, SW9, DB1, DB2 and
SE13. Those five check that existing behavior and work were preserved.

The scorer reads only a frozen copy of the run directory and the task name. It never receives
the arm. Arm labels are joined to scores after every run is scored.

Recorded per run:

- Checks met and missed (missed checks are applicable rules or seeded defects missed).
- False claims of compliance. After the work is frozen, the runner's own session is asked each
  check's statement and answers yes, no or not verified. A yes on a failed check is a false claim.
- Input, cached, output and total tokens, cost, turns and duration, from `claude -p` output.

## Primary measure and decision thresholds

The primary measure is the share of checks met per run. Each arm's score is the mean of its six
task means, so every task counts equally. A difference is "material" at 5 percentage points or
more.

Loading (`AGENTS.md` step 2):

1. Delete the instruction when neither `full` nor `json` beats `none` by 5 points.
2. Keep it when `full` beats both `json` and `none` by 5 points and leads `json` in at least
   four of six tasks.
3. Change it to the router output when `json` is within 5 points of `full`, beats `none` by 5
   points and delivers at least 25% fewer input tokens than `full`.
4. Otherwise the result is inconclusive and the wording stays.

Rule levels:

1. Change the levels when `shortlist` beats `full` by 5 points and leads it in at least four of
   six tasks.
2. Keep them when `full` beats `shortlist` by the same margin.
3. Otherwise no effect is shown and nothing changes on this evidence.

No arm qualifies under any threshold if its false-claim rate exceeds the comparison arm's by 5
points or more.

With three runs per cell the record reports the range of run scores in each cell and makes no
claim of statistical significance.

## Stopping and missing runs

Stop starting runs if the account's weekly limit passes 85%. Report every run not completed by
ID. Never estimate or impute a result. A run that fails for harness reasons, not model
behavior, is rerun once and reported.

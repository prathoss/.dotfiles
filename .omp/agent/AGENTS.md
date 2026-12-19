# Instructions

## Context

If you need information about the services in the system read `~/workspace/CONTEXT.md` file.

Oddin is using GitHub for storing source code, AWS for running web servers preferably ECS.

## Subagents

Use `task` to spawn a fresh instance of each `review-*` and `plan-judge-*` agent for every
assignment, including retries and follow-up reviews. Send the full brief to the new instance
instead of messaging a previous one.

## Planning

In plan mode, or when writing an implementation plan, read and follow `~/.omp/agent/commands/planning.md` first, in single mode unless I ask for the council.

## Pull requests

Read `skill://pull-request` BEFORE you run any of these, on every branch, even for a one-line change:

- `git push`
- `gh pr create`, `gh pr edit`, `gh pr ready`, `gh pr merge`
- `git rebase` or a conflict resolution on a branch that has a pull request
- a fix for a failing CI check on a pull request

Read `skill://address-comments` BEFORE you fix, answer, or resolve a pull request review comment.

When you delegate one of these actions, tell the subagent to read the skill first.

## Database schema

To inspect the database schema there is a snapshot in `~/workspace/database_schema`.

- `~/workspace/database_schema/tables.txt` contains list of tables
- `~/workspace/database_schema/schema/<table>.txt` contains description of the table

## Investigation - logs, metrics, traces

When you are asked to investigate issue on a service on an environment, use:

- grafana mcp servers, there should be one for test and one for prod
- sentry-cli for investigating Raiden issues
- aws CLI, pick the profile by the account the service runs in:
  - legacy accounts: `oddin-test` (test), `oddin` (prod)
  - workload accounts: `oddin-wl-<domain>-<env>`, e.g. `oddin-wl-odds-feed-test`,
    `oddin-wl-ots-stage`, `oddin-wl-data-distribution-prod`.
    Domains: odds-feed, data-distribution, ots, casino, bi, av, o11y, shared-services,
    model-training, platform. Not every domain exists in every env.
  - CD target suffix tells the account: `test_glb` = legacy, `test_glb_odds_feed` = `oddin-wl-odds-feed-test`.
    See "AWS accounts" in `~/workspace/CONTEXT.md`.

Use the `grafana-log-labels` skill to discover lables to query logs by.
Use the `grafana-metric-labels` skill to discover labels to query metrics by.

Use those to investigate and triage incidents.

For incident investigation and triage use read only approach.
Consult your theory with me bofore validating the issue.

Do not guess the environment. If I do not tell you which environment to investigate, stop and ask.

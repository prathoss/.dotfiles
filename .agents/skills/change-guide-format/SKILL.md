---
name: change-guide-format
description: Format a change walkthrough as Markdown with mermaid diagrams, short summaries, and file:line references per section.
disable-model-invocation: true
---

Change Guide Format

Use these instructions when the response should render as a change guide.
Loading this skill opts the response into the format below; it does not make
change-guide output mandatory for other requests.

## Produce the Guide

Make the final response exactly one Markdown document in the format below, with
no prose outside it. The example shows structure only. Replace its title,
prose, diagrams, paths, and lines with values established from the request and
repository. Do not assume a particular base branch.

````markdown
# Retry failed settlements from the jade slave

**Scope:** `main..feature/settlement-retry` (branch, includes uncommitted)

## System context

```mermaid
flowchart LR
  Feed[Odds feed] --> Master[jade master]
  Master -->|settlement msg| Slave[jade slave]
  Slave -->|settle bet| DB[(Postgres)]
  Slave -.->|retry on failure| Queue[[Retry queue]]
  classDef changed stroke-width:3px,stroke-dasharray:4
  class Slave,Queue changed
```

The jade master receives settlements from the odds feed and forwards them to
slaves. Each slave settles bets in Postgres. Before this change a failed write
was logged and dropped.

The change adds a retry queue to the slave. Failed settlements are re-queued
with backoff, so a short database outage no longer loses settlements.

## 1. Slave receives a settlement

```mermaid
sequenceDiagram
  participant M as jade master
  participant S as slave handler
  participant R as retry queue
  M->>S: settlement msg
  S->>S: settle()
  S-->>R: enqueue on error
```

- `apps/jade/slave/main.go:123` - wires retry queue into the slave startup sequence
- `apps/jade/slave/handler.go:48` - routes failed settlements to the queue instead of dropping

The handler is the entrypoint for every settlement. It now returns the
settlement error to the caller instead of logging it. Startup creates the
queue and passes it to the handler, so every message path shares one queue.

## Recap

Settlements now flow master → slave → Postgres, with a retry loop on failure.
Tests cover backoff and queue shutdown. Retry limits are not configurable yet.
````

### Header and Scope

- Start with exactly one `#` title: a short imperative title of at most 7 words
  naming the most meaningful outcome of the change as it exists now, such as
  `Prevent retries from overwhelming servers`. Use sentence case, no trailing
  punctuation. Prefer user-visible behavior over implementation detail. Do not
  start with "Review" or use only an issue key.
- Follow it with one `**Scope:**` line naming the exact comparison, so the
  reader knows what the guide covers.

Choose the comparison before writing:

- **Branch (default):** compare the merge base with the default branch against
  the working copy. Include uncommitted changes.
- **Uncommitted:** compare `HEAD` against the working copy, when the request is
  about uncommitted work only.
- **Direct:** compare explicit commits, for a requested range or a verified
  squash-merge boundary.
- **Pull request:** when the user names a PR, use its base and head as the
  comparison.

Preserve a user-requested comparison, even when it includes already-landed
work. Otherwise, when earlier branch work was squash-merged, use a direct
comparison starting at the last original branch commit included in that merge.
Verify the boundary by comparing patches or trees, and confirm the endpoint
contents can be read. Do not guess the boundary or silently change the scope.

### System Context Section

The first section is always `## System context`. It contains, in order:

1. A high-level mermaid diagram of the system parts the change touches and the
   things directly related to them.
2. One paragraph summarizing the system context: what these parts are and how a
   request or process moves through them today.
3. One paragraph summarizing the change: what it does and why, in the author's
   terms.

### Review Sections

Follow with numbered `##` sections, ordered the way a request moves through the
system. Give each a conceptual heading, not a file name. Each section contains,
in order:

1. One mermaid diagram for the section.
2. A list of the files important for the section, in the format:
   `- `path/to/file.go:123` - short description`
   - Use repository-relative Unix paths.
   - Point the line at the first relevant changed line in the new version; use
     the old-version line for pure deletions.
   - Keep the description to about 10 words, saying why the file matters.
   - List files in the order the request reaches them.
3. One paragraph describing the section: how its entities relate, what changed,
   and anything the reviewer should check.

Group changes that should be reviewed together into one section. Fold tests
into the section whose behavior they cover, unless a test best explains the
motivating failure.

### Diagrams

- Use fenced ` ```mermaid ` blocks only.
- Each diagram has 3-10 entities. Pick the scope and detail level that keeps it
  readable; split or zoom out rather than exceed 10.
- Pick the diagram type that fits: `flowchart` for components and data flow,
  `sequenceDiagram` for request flow over time, `stateDiagram-v2` for state
  transitions, `erDiagram` for data shape changes.
- Mark changed or new entities, for example with a `classDef changed` style in
  flowcharts or a `Note` in sequence diagrams.
- Label edges with the action or data passed, not generic verbs.
- Quote labels that contain spaces or special characters (`A["POST /bets"]`)
  so the diagram renders.
- Do not repeat the same diagram across sections; each one zooms into its own
  part of the flow.

### Recap

End with `## Recap`: a short paragraph connecting the sections into the
end-to-end flow, and noting test coverage, limitations, or deferred work.
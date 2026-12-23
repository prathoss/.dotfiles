---
description: Write an implementation plan with the planning council: competing drafters, blind judges, and your synthesis.
argument-hint: "<what to plan>"
---
# Council planning

## Workflow

1. **Ground.** Read the code the change touches, its callers, its consumers, its tests, and its documentation. You SHOULD delegate the exploration; you own the conclusions. Done when you can state current behavior, desired behavior, and which boundaries (interfaces, services, data stores) change.
2. **Discuss** with the user, per [Discussion](#discussion). Done when every unresolved question about observable behavior, interfaces, integration, ownership, compatibility, or rollout has the user's agreement, or an earlier decision from this conversation. Those earlier decisions count; do not reopen them. Decide internals yourself.
3. **Design.** Answer the `skill://plan-document` Design questions. Done when each has an answer.
4. **Draft** the plan in the `skill://plan-document` layout. Run council round 1. Done when you hold one candidate plan.
5. **Walkthrough** per `skill://plan-walkthrough`. Done when every question has an answer and every gap and mismatch is confirmed or rejected.
6. **Revise.** Run council round 2. Done when section 3 carries each walkthrough answer at the step it affects, and each confirmed gap and mismatch is fixed.
7. **Critic review** per `skill://plan-critic-review`. Done when both critics approve the same version, or the review halts.
8. **Save** the full plan to `.omp/PLAN.md` at the repository root (`git rev-parse --show-toplevel`; outside a repository, the working directory), or to a path the user gives. Create `.omp` if it is missing. If a plan file from earlier work exists there, ask before overwriting. A plan the critics did not approve is labeled unapproved at the top of the file. Done when the file holds the same version you present.
9. **Present** the plan to the user, with the file path. When the plan changes after this, update the file too.

### Shared brief

Council members get this brief; so does any delegate. One place defines it: the goal, scope, out of scope, decisions agreed with the user, constraints, key code locations, and the 3-section layout from `skill://plan-document`. It also holds the scouted Context section.

## Council

Read `skill://planning-council` and follow it. Round 1 is the Draft step; round 2 is the Revise step.

## Discussion

Talk only about interfaces and integration:

- New or changed APIs, endpoints, messages, events, and their contracts.
- Which services call which, sync or async, and failure handling between them.
- Data stores: which ones, what is read or written, schema changes, ownership.
- Compatibility, migration, and rollout effects on other services.

Do not ask the user about implementation details. Decide them yourself.

Ask short, concrete questions. Offer options with tradeoffs and a recommendation. Get the user to agree on the big picture before you write sections 2 and 3.

When you discuss integrations (service calls, data flow, data stores), show them in a mermaid diagram. Each diagram MUST have at most 10 nodes. Split larger flows into several diagrams.

# Task

Plan the following:

$@

---
description: Write an implementation plan, drafted by a single planner or by the planning council.
argument-hint: "[council|single] <what to plan>"
---
{% set mode = args[0] if args[0] == "council" or args[0] == "single" else "" %}
# Planning
{% if not mode %}
## Mode

Ask the user first which **mode** to run, with a recommendation. Both modes run the same workflow; they differ only in who drafts and revises.

- **single**: you draft the plan and fold in the walkthrough feedback yourself.
- **council**: competing drafters and blind judges draft and revise it, per [Council](#council).

Recommend `council` when the change spans multiple modules, or changes an interface or data store. Follow only the steps of the chosen mode.
{% endif %}
## Workflow

1. **Ground.** Read the code the change touches, its callers, its consumers, its tests, and its documentation. You SHOULD delegate the exploration; you own the conclusions. Done when you can state current behavior, desired behavior, and which boundaries (interfaces, services, data stores) change.
2. **Discuss** with the user, per [Discussion](#discussion). Done when every unresolved question about observable behavior, interfaces, integration, ownership, compatibility, or rollout has the user's agreement, or an earlier decision from this conversation. Those earlier decisions count; do not reopen them. Decide internals yourself.
3. **Design.** Answer the `skill://plan-document` Design questions. Done when each has an answer.
4. **Draft** the plan in the `skill://plan-document` layout.{% if mode != "council" %} {% if not mode %}single: {% endif %}Draft it yourself.{% endif %}{% if mode != "single" %} {% if not mode %}council: {% endif %}Run council round 1.{% endif %} Done when you hold one candidate plan.
5. **Walkthrough** per `skill://plan-walkthrough`. Done when every question has an answer and every gap and mismatch is confirmed or rejected.
6. **Revise.**{% if mode != "council" %} {% if not mode %}single: {% endif %}Fold the walkthrough answers and confirmed gaps and mismatches into the plan yourself.{% endif %}{% if mode != "single" %} {% if not mode %}council: {% endif %}Run council round 2.{% endif %} Done when section 3 carries each walkthrough answer at the step it affects, and each confirmed gap and mismatch is fixed.
7. **Critic review** per `skill://plan-critic-review`. Done when both critics approve the same version, or the review halts.
8. **Present** the approved plan to the user.

### Shared brief

{% if mode != "single" %}Council members get this brief; so does any delegate.{% else %}Any delegate gets this brief.{% endif %} One place defines it: the goal, scope, out of scope, decisions agreed with the user, constraints, key code locations, and the 3-section layout from `skill://plan-document`.{% if mode != "single" %} In council mode it also holds the scouted Context section.{% endif %}

{% if mode != "single" %}
## Council

Read `skill://planning-council` and follow it. Round 1 is the Draft step; round 2 is the Revise step.
{% endif %}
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

{% if mode %}$@[2:]{% else %}$@{% endif %}

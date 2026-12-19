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
3. **Design.** Answer the [Design](#design) questions. Done when each has an answer.
4. **Draft** the plan in the [Plan document](#plan-document) layout.{% if mode != "council" %} {% if not mode %}single: {% endif %}Draft it yourself.{% endif %}{% if mode != "single" %} {% if not mode %}council: {% endif %}Run [Council](#council) steps 1–5.{% endif %} Done when you hold one candidate plan.
5. **Walkthrough** per [Walkthrough](#walkthrough). Done when every question has an answer and every gap and mismatch is confirmed or rejected.
6. **Revise.**{% if mode != "council" %} {% if not mode %}single: {% endif %}Fold the walkthrough answers and confirmed gaps and mismatches into the plan yourself.{% endif %}{% if mode != "single" %} {% if not mode %}council: {% endif %}Run [Council](#council) step 6.{% endif %} Done when section 3 carries each walkthrough answer at the step it affects, and each confirmed gap and mismatch is fixed.
7. **Critic review** per [Critic review](#critic-review). Done when both critics approve the same version, or the review halts.
8. **Present** the approved plan to the user.

### Shared brief

{% if mode != "single" %}Council members get this brief; so does any delegate.{% else %}Any delegate gets this brief.{% endif %} One place defines it: the goal, scope, out of scope, decisions agreed with the user, constraints, key code locations, and the 3-section layout from [Plan document](#plan-document).{% if mode != "single" %} In council mode it also holds the scouted Context section.{% endif %}

## Walkthrough

Runs once, on the first candidate plan. Dispatch one `worker` agent with the brief{% if mode != "single" %} (and Context in council mode){% endif %} and the candidate plan. The walkthrough is read-only: tell the worker to edit no file and run no command that changes state. Ask it to walk through section 3 step by step as the implementer who must deliver it: open every file and function the plan names, and trace each step against the code. It returns feedback:

- **Questions** it needs answered to deliver the plan, each with the step it blocks and the `path:line` that raised it.
- **Gaps**: a missing step, file, check, rollback, or edge case.
- **Mismatches**: where the plan contradicts the code.

Answer each question from the repository or the agreed decisions. A question only the user can answer: ask the user, then continue. Check each gap and mismatch against the code; keep the confirmed ones.
{% if mode != "single" %}
## Council

Scouts gather context. Three drafters write competing plans from it. Three judges score them blind. You synthesize a candidate plan from the result. After the Walkthrough, a second round folds the worker's feedback into the plan. When a user decision is missing and no draft can proceed without it, return to Discussion.

### 1. Scout

Dispatch `scout` agents in ONE parallel task call, one per boundary the change touches: each module, service, interface, and data store you named in Ground. Scouts start blank: give each the goal and its boundary. Ask each for facts with `path:line`:

- current behavior,
- callers and consumers,
- tests,
- patterns the code already uses there.

Assemble the reports into a **Context** section of the brief. Keep facts only; a scout's recommendation or design opinion stays out. Where a report contradicts your Ground reading, read the code and keep what the code shows.

Done when every boundary has all four items in Context, each with a location or an explicit "none exists".

### 2. Draft

Dispatch `plan-drafter-anthropic`, `plan-drafter-openai`, and `plan-drafter-oddin` in ONE parallel task call with the same neutral brief, Context included. Drafters start blank: add no draft, hint, or preference of your own. Independence is the point.

A drafter returns `cannot_draft`:

1. Answer each `blocking_questions` item from the repository or the agreed decisions. An item only the user can answer: return to Discussion.
2. Re-dispatch that drafter once with the answers added to its brief as facts, never as preferences.
3. Still `cannot_draft`, or the dispatch fails: drop that drafter.

Done when you hold two or three drafts. Fewer than two: draft the plan yourself from the brief and go to Walkthrough. In the Second round, fold the feedback into the round-1 candidate yourself instead.

### 3. Blind

Label the drafts A, B, C in random order. Strip model names and any self-identifying text. Keep each draft's `assumptions` and `rejected_alternative` with it.

### 4. Judge

Dispatch `plan-judge-anthropic`, `plan-judge-openai`, and `plan-judge-oddin` in ONE parallel task call. Give each the brief with Context and the blinded drafts, in rotated order: ABC, BCA, CAB. Two drafts: AB, BA, AB.

A judge returns `cannot_judge`: resolve it as under Draft, re-dispatching that judge once.

A ballot is valid when it covers every draft, each criterion score is an integer 1-5, and each `total` equals the sum of its seven criteria. Exclude every invalid ballot from the tally.

Done when you hold valid ballots. Fewer than two: skip the tally and synthesize on your own judgment of the drafts; a lone valid ballot is evidence, not a verdict.

### 5. Synthesize

1. **Tally.** Sum each draft's `total` across valid ballots. The top draft is the base. A tie goes to the higher summed `correctness_and_risk`, then the higher summed `simplicity`.
2. **Merge.** Add the `strongest_ideas` that fit the base and the agreed decisions.
3. **Remove.** Fix every `blocking` and `significant` flaw judges flag. Verify a flag against the code before you act on it.
4. **Hold the decisions.** Every agreed decision stays as agreed, whichever draft or judge argues otherwise.
5. **Dispute.** A `disputed_decisions` entry, or an open question a draft raised, is a tradeoff for the user: list it under open questions in section 1 with each position. One that blocks the plan: return to Discussion.

You own the result. Done when the candidate has the three sections, follows every agreed decision, and carries no unresolved `blocking` or `significant` flaw.

### 6. Second round

Runs after the Walkthrough. Run Draft, Blind, Judge, and Synthesize again. Add to the brief, as facts: the round-1 candidate plan, the walkthrough feedback, and your answers. Drafters build on the round-1 candidate. There is no second walkthrough. The result is the candidate for Critic review.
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

## Design

Before you fix the approach, answer two questions:

- **Preparatory refactoring**: would reshaping existing code first make this change simpler or safer?
- **Design pattern**: does a known pattern fit the problem, or does the code already use one here?

Use a refactoring or pattern only when you can name how it makes this change simpler or safer. Otherwise make the direct change.

## Plan document

The plan MUST have exactly these 3 sections, in this order.

### 1. Overview (for the user)

The big picture. Keep it short and easy to scan.

- Goal and scope, plus what is out of scope.
- Interfaces and APIs: signatures, request/response shapes, events.
- Service calls and data flow between components. Use a diagram when it helps.
- Data stores: which ones, how they are used, schema changes.
- Design: each refactoring or design pattern the plan uses, by name, with the reason. Write "direct change" with one line of reason when the plan uses none.
- Integration risks and open questions.

Design choices appear by name and reason only. The how belongs in section 3.

### 2. Verification

How to prove the change works.

- A scenario for every user-visible requirement.
- Tests to add or update, and at which seams. Existing tests stay green after each refactoring step.
- Smoke runs: commands, requests, or scenarios to execute, with expected results.
- Checks for data stores (queries, migrations) and integrations (calls between services).
- Done criteria.

### 3. Implementation notes

For the implementer.

- Files, modules, and functions to add or change.
- Order of steps and dependencies between them. Refactoring steps come first, as their own steps.
- **PR split:** Group the steps into proposed PRs in merge order. Prefer several small PRs over one large PR. Estimate each PR's size in lines changed (additions plus deletions). Aim for 1,000 lines or fewer per PR. For each larger PR, explain why keeping the changes together is better than splitting them.
- A check and its expected outcome for every step.
- A rollback for every migration, irreversible operation, and deployment-order dependency.
- Key algorithms, edge cases, error handling, config.
- Reuse of existing code and patterns.
- Each walkthrough question with its answer, at the step it affects.

## Critic review

1. Dispatch `plan-critic-anthropic` and `plan-critic-openai` in parallel. Critics start blank: give each the full plan, the goal, and the decisions the user agreed to.
2. Resolve every `blocking` and `significant` finding: change the plan, or answer that critic with your reason. A critic that returns `cannot_assess`: supply the missing context and ask again. Send each changed plan to both critics.
3. Done when both critics return `approve_as_is` on the same version of the plan.

Review runs at most two rounds. Agreed decisions stay fixed:

- **Tradeoff.** A critic disputes an agreed decision, or a finding is a real tradeoff: ask the user, giving each position and your recommendation. Fold the answer into the plan and repeat the review.
- **Blocked.** After two rounds a `blocking` finding is open, or a critic still returns `cannot_assess`: halt and report the blocker, the evidence missing, and what you tried.

Present a plan as approved only after step 3. A plan shown without approval is labeled unapproved.

# Task

Plan the following:

{% if mode %}$@[2:]{% else %}$@{% endif %}

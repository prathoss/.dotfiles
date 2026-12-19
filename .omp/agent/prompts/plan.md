---
description: Write an implementation plan, drafted by a single planner or by the planning council.
argument-hint: "[council|single] <what to plan>"
---

# Planning

## Mode

The **mode** is the first word of the task: `council` or `single`. Both modes run the same workflow; they differ only in who drafts and revises.

- **single**: you draft the plan and fold in the walkthrough feedback yourself.
- **council**: competing drafters and blind judges draft and revise it, per `~/.omp/agent/planning/COUNCIL.md`.

No mode given: ask the user which one, with a recommendation. Recommend `council` when the change spans multiple modules, or changes an interface or data store.

## Workflow

1. **Ground.** Read the code the change touches, its callers, its consumers, its tests, and its documentation. You SHOULD delegate the exploration; you own the conclusions. Done when you can state current behavior, desired behavior, and which boundaries (interfaces, services, data stores) change.
2. **Discuss** with the user, per [Discussion](#discussion). Done when every unresolved question about observable behavior, interfaces, integration, ownership, compatibility, or rollout has the user's agreement, or an earlier decision from this conversation. Those earlier decisions count; do not reopen them. Decide internals yourself.
3. **Design.** Answer the [Design](#design) questions. Done when each has an answer.
4. **Draft** the plan in the [Plan document](#plan-document) layout. single: draft it yourself. council: run COUNCIL.md steps 1–5. Done when you hold one candidate plan.
5. **Walkthrough** per [Walkthrough](#walkthrough). Done when every question has an answer and every gap and mismatch is confirmed or rejected.
6. **Revise.** single: fold the walkthrough answers and confirmed gaps and mismatches into the plan yourself. council: run COUNCIL.md step 6. Done when section 3 carries each walkthrough answer at the step it affects, and each confirmed gap and mismatch is fixed.
7. **Critic review** per [Critic review](#critic-review). Done when both critics approve the same version, or the review halts.
8. **Present** the approved plan to the user.

### Shared brief

Council members get this brief; so does any delegate. One place defines it: the goal, scope, out of scope, decisions agreed with the user, constraints, key code locations, and the 3-section layout from [Plan document](#plan-document). In council mode it also holds the scouted Context section.

## Walkthrough

Runs once, on the first candidate plan, in both modes. Dispatch one `worker` agent with the brief (and Context in council mode) and the candidate plan. The walkthrough is read-only: tell the worker to edit no file and run no command that changes state. Ask it to walk through section 3 step by step as the implementer who must deliver it: open every file and function the plan names, and trace each step against the code. It returns feedback:

- **Questions** it needs answered to deliver the plan, each with the step it blocks and the `path:line` that raised it.
- **Gaps**: a missing step, file, check, rollback, or edge case.
- **Mismatches**: where the plan contradicts the code.

Answer each question from the repository or the agreed decisions. A question only the user can answer: ask the user, then continue. Check each gap and mismatch against the code; keep the confirmed ones.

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

$@

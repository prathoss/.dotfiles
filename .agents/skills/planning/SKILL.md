---
name: planning
description: Use in plan mode or whenever writing an implementation plan. Defines how to discuss the design with the user, the required 3-section plan layout, the council of drafters and judges that produces the plan, and the critic review that gates presenting it.
---

# Planning

## Discussion

Discuss with the user before you write the plan. Talk only about interfaces and integration:

- New or changed APIs, endpoints, messages, events, and their contracts.
- Which services call which, sync or async, and failure handling between them.
- Data stores: which ones, what is read or written, schema changes, ownership.
- Compatibility, migration, and rollout effects on other services.

Do not ask the user about implementation details. Decide them yourself.

Ask short, concrete questions. Offer options with tradeoffs and a recommendation. Get the user to agree on the big picture before you write sections 2 and 3.

When you discuss integrations (service calls, data flow, data stores), show them in a mermaid diagram. Each diagram MUST have at most 10 nodes. Split larger flows into several diagrams.

## Plan document

The plan MUST have exactly these 3 sections, in this order.

### 1. Overview (for the user)

The big picture. Keep it short and easy to scan.

- Goal and scope, plus what is out of scope.
- Interfaces and APIs: signatures, request/response shapes, events.
- Service calls and data flow between components. Use a diagram when it helps.
- Data stores: which ones, how they are used, schema changes.
- Integration risks and open questions.

No implementation details here.

### 2. Implementation notes

For the implementer.

- Files, modules, and functions to add or change.
- Order of steps and dependencies between them.
- Key algorithms, edge cases, error handling, config.
- Reuse of existing code and patterns.

### 3. Verification

How to prove the change works.

- Tests to add or update, and at which seams.
- Smoke runs: commands, requests, or scenarios to execute, with expected results.
- Checks for data stores (queries, migrations) and integrations (calls between services).
- Done criteria.

## Council

Run the council after the user agrees on the big picture. Skip it for a small change (one module, no interface or data-store change) or when the user says to skip; then write the plan alone.

1. **Draft.** Dispatch `plan-drafter-anthropic`, `plan-drafter-openai`, and `plan-drafter-oddin` in ONE parallel task call with the same brief: goal, scope, out of scope, decisions agreed with the user, constraints, key code locations, and the 3-section layout from Plan document. Drafters start blank. Share no draft or preference of your own: independence is the point.
2. **Blind.** Label the drafts A, B, C in random order. Strip model names and self-identifying text. One drafter fails: continue with two drafts. Fewer than two drafts: write the plan alone.
3. **Judge.** Dispatch `plan-judge-anthropic`, `plan-judge-openai`, and `plan-judge-oddin` in ONE parallel task call. Give each the brief and the blinded drafts, in a different order per judge (position bias).
4. **Synthesize.** Tally the judges' scores: sum each draft's `total` from `scores` across judges. The top draft is the base. Merge in the `strongest_ideas` the judges flag from the other drafts when they fit. Drop the `flaws` the judges flag. You own the result. When drafts or judges disagree on a user-facing tradeoff (`disputed_decisions`), list it under open questions in section 1 with both positions.
5. Run the critic review on the synthesized plan.

## Critic review

Present the plan to the user only after both critics approve it.

1. Dispatch `plan-critic-anthropic` and `plan-critic-openai` in parallel. Critics start blank: give each the full plan, the goal, and the decisions the user agreed to in the discussion.
2. Resolve every `blocking` and `significant` finding: change the plan, or answer that critic with your reason. Send each changed plan to both critics.
3. Done when both critics return the verdict `approve_as_is` on the same version of the plan.

The user's decisions are fixed. A critic that disputes one, or a finding still open after two rounds, is a tradeoff for the user: list it under open questions in section 1 with both positions, then present the plan.
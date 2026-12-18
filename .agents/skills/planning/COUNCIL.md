# Council

Scouts gather context. Three drafters write competing plans from it. Three judges score them blind. You synthesize a candidate plan from the result. A worker then walks through that plan as its implementer and returns the questions delivery depends on. A second round of drafting, judging, and synthesis folds the answers into the plan.

Input: the Shared brief from SKILL.md.

Output: one candidate plan in the three Plan document sections for the critic gate in SKILL.md. Or a return to Discussion, when a user decision is missing and no draft can proceed without it.

## 1. Scout

Dispatch `scout` agents in ONE parallel task call, one per boundary the change touches: each module, service, interface, and data store you named in Ground. Scouts start blank: give each the goal and its boundary. Ask each for facts with `path:line`:

- current behavior,
- callers and consumers,
- tests,
- patterns the code already uses there.

Assemble the reports into a **Context** section of the brief. Keep facts only; a scout's recommendation or design opinion stays out. Where a report contradicts your Ground reading, read the code and keep what the code shows.

Done when every boundary has all four items in Context, each with a location or an explicit "none exists".

## 2. Draft

Dispatch `plan-drafter-anthropic`, `plan-drafter-openai`, and `plan-drafter-oddin` in ONE parallel task call with the same neutral brief, Context included. Drafters start blank: add no draft, hint, or preference of your own. Independence is the point.

A drafter returns `cannot_draft`:

1. Answer each `blocking_questions` item from the repository or the agreed decisions. An item only the user can answer: return to Discussion.
2. Re-dispatch that drafter once with the answers added to its brief as facts, never as preferences.
3. Still `cannot_draft`, or the dispatch fails: drop that drafter.

Done when you hold two or three drafts. Fewer than two: draft the plan yourself from the brief and go to Walkthrough. In the second round, fold the feedback into the round-1 candidate yourself instead.

## 3. Blind

Label the drafts A, B, C in random order. Strip model names and any self-identifying text. Keep each draft's `assumptions` and `rejected_alternative` with it.

## 4. Judge

Dispatch `plan-judge-anthropic`, `plan-judge-openai`, and `plan-judge-oddin` in ONE parallel task call. Give each the brief with Context and the blinded drafts, in rotated order: ABC, BCA, CAB. Two drafts: AB, BA, AB.

A judge returns `cannot_judge`: resolve it as under Draft, re-dispatching that judge once.

A ballot is valid when it covers every draft, each criterion score is an integer 1-5, and each `total` equals the sum of its seven criteria. Exclude every invalid ballot from the tally.

Done when you hold valid ballots. Fewer than two: skip the tally and synthesize on your own judgment of the drafts; a lone valid ballot is evidence, not a verdict.

## 5. Synthesize

1. **Tally.** Sum each draft's `total` across valid ballots. The top draft is the base. A tie goes to the higher summed `correctness_and_risk`, then the higher summed `simplicity`.
2. **Merge.** Add the `strongest_ideas` that fit the base and the agreed decisions.
3. **Remove.** Fix every `blocking` and `significant` flaw judges flag. Verify a flag against the code before you act on it.
4. **Hold the decisions.** Every agreed decision stays as agreed, whichever draft or judge argues otherwise.
5. **Dispute.** A `disputed_decisions` entry, or an open question a draft raised, is a tradeoff for the user: list it under open questions in section 1 with each position. One that blocks the plan: return to Discussion.

You own the result. Done when the candidate has the three sections, follows every agreed decision, and carries no unresolved `blocking` or `significant` flaw.

## 6. Walkthrough

Runs once, after the first round. Dispatch one `worker` agent with the brief, Context, and the round-1 candidate plan. The walkthrough is read-only: tell the worker to edit no file and run no command that changes state. Ask it to walk through section 2 step by step as the implementer who must deliver it: open every file and function the plan names, and trace each step against the code. It returns feedback:

- **Questions** it needs answered to deliver the plan, each with the step it blocks and the `path:line` that raised it.
- **Gaps**: a missing step, file, check, rollback, or edge case.
- **Mismatches**: where the plan contradicts the code.

Answer each question from the repository or the agreed decisions. A question only the user can answer: ask the user, then continue. Check each gap and mismatch against the code; keep the confirmed ones.

Done when every question has an answer and every gap and mismatch is confirmed or rejected.

## 7. Second round

Run Draft, Blind, Judge, and Synthesize again. Add to the brief, as facts: the round-1 candidate plan, the walkthrough feedback, and your answers. Drafters build on the round-1 candidate. There is no second walkthrough.

Section 2 of the result MUST reflect the walkthrough: each answer sits at the step it affects, and each confirmed gap and mismatch is fixed.

Done when the second-round candidate meets the Synthesize criterion and carries every walkthrough answer in section 2. It is the council's output.

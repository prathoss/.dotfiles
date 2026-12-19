---
name: planning-council
description: Council of the /council-planning command; competing drafters, blind judges, and your synthesis produce one candidate plan.
hide: true
---

# Planning council

The council turns one brief into one candidate plan through **independent** drafts and **blind** scoring. Independence gives you different approaches to choose from. Blindness keeps the score on the content, not on the model that wrote it. You are the **chair**: you write the brief, run each round, tally the votes, and own the plan that comes out.

Input: the Shared brief from the `/council-planning` command, and the agreed decisions from its Discussion step.

Output, round 1: one candidate plan in the 3-section layout, for the Walkthrough. Output, round 2: the final candidate, for Critic review.

## Roles

| Role | Agents | Gets | Returns |
|---|---|---|---|
| Scout | `scout`, one per boundary | goal and one boundary | facts with `path:line` |
| Drafter | `plan-drafter-anthropic`, `plan-drafter-openai`, `plan-drafter-oddin` | brief with Context | one full plan |
| Judge | `plan-judge-anthropic`, `plan-judge-openai`, `plan-judge-oddin` | brief with Context, blinded drafts | one ballot |
| Chair | you | every result | the candidate plan |

Each agent starts blank and knows only its brief. Spawn a fresh instance for every dispatch, retries included.

## Contracts

**Draft** (drafter `yield`): `status` is `drafted` or `cannot_draft`.

- `overview`, `verification`, `implementation_notes`: plan sections 1, 2, 3.
- `assumptions`: each `text` with `verified` true only when the drafter read the code behind it.
- `rejected_alternative`: the main approach it rejected, and why.
- `blocking_questions`: only with `cannot_draft`.

**Ballot** (judge `yield`): `status` is `judged` or `cannot_judge`.

- `scores`: one item per draft. Seven criteria, each an integer 1–5: `problem_fit`, `correctness_and_risk`, `simplicity`, `design`, `completeness`, `fit`, `verification`. `total` is their sum, out of 35. The rubric for each criterion lives in the judge agent file.
- `ranking`, `strongest_ideas` (`draft`, `idea`, `why_better`), `flaws` (`draft`, `flaw`, `severity`, `evidence`, `fix`), `disputed_decisions` (`question`, `positions`), `blocking_questions`.
- Severity: `blocking` means the plan fails, loses data, or misses the goal. `significant` means a real risk or a clearly better option. `minor` means polish.

## Round 1

### 1. Scout

Dispatch `scout` agents in ONE parallel task call, one per boundary the change touches: each module, service, interface, and data store you named in Ground. Give each the goal and its boundary. Ask each for facts with `path:line`:

- current behavior,
- callers and consumers,
- tests,
- patterns the code already uses there.

Assemble the reports into a **Context** section of the brief. Keep facts only; a scout's recommendation or design opinion stays out. Where a report contradicts your Ground reading, read the code and keep what the code shows.

Done when every boundary has all four items in Context, each with a location or an explicit "none exists".

### 2. Draft

Dispatch the three drafters in ONE parallel task call with the same neutral brief, Context included. Add no draft, hint, or preference of your own.

A drafter returns `cannot_draft`:

1. Answer each `blocking_questions` item from the repository or the agreed decisions. An item only the user can answer: return to Discussion.
2. Re-dispatch that drafter once with the answers added to its brief as facts, never as preferences.
3. Still `cannot_draft`, or the dispatch fails: drop that drafter.

Done when you hold two or three drafts. Fewer than two: draft the plan yourself from the brief and skip to the Walkthrough.

### 3. Blind

Label the drafts A, B, C in random order. Strip model names and any self-identifying text. Keep each draft's `assumptions` and `rejected_alternative` with it.

### 4. Judge

Dispatch the three judges in ONE parallel task call. Give each the brief with Context and the blinded drafts, in rotated order: ABC, BCA, CAB. Two drafts: AB, BA, AB. Rotation spreads the bias toward the first draft read.

A judge returns `cannot_judge`: resolve it as under Draft, re-dispatching that judge once.

A ballot is valid when it covers every draft, each criterion score is an integer 1–5, and each `total` equals the sum of its seven criteria. Exclude every invalid ballot from the tally.

Done when you hold valid ballots. Fewer than two: skip the tally and synthesize on your own judgment of the drafts; a lone valid ballot is evidence, not a verdict.

### 5. Synthesize

1. **Tally.** Sum each draft's `total` across valid ballots. The top draft is the base. A tie goes to the higher summed `correctness_and_risk`, then the higher summed `simplicity`.
2. **Merge.** Add the `strongest_ideas` that fit the base and the agreed decisions.
3. **Remove.** Fix every `blocking` and `significant` flaw the judges flag. Verify each flag against the code before you act on it.
4. **Hold the decisions.** Every agreed decision stays as agreed, whichever draft or judge argues otherwise.
5. **Dispute.** A `disputed_decisions` entry, or an open question a draft raised, is a tradeoff for the user: list it under open questions in section 1 with each position. One that blocks the plan: return to Discussion.

Done when the candidate has the three sections, follows every agreed decision, and carries no unresolved `blocking` or `significant` flaw. Hand it to the Walkthrough.

## Round 2

Runs once, after the Walkthrough. Add to the brief, as facts: the round-1 candidate, the walkthrough feedback, and your answers. Run Draft, Blind, Judge, and Synthesize again; drafters build on the round-1 candidate. Fewer than two drafts: fold the feedback into the round-1 candidate yourself. There is no second walkthrough.

Done when the candidate meets the Synthesize criterion, carries each walkthrough answer in section 3 at the step it affects, and fixes each confirmed gap and mismatch. Hand it to Critic review.

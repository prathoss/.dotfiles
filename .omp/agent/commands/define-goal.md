---
description: Define a goal (end result and acceptance criteria) with the user before planning.
argument-hint: "<what the goal is about>"
---

# Goal Definition

Define a goal together with the user. The goal is the input for later planning.

The goal says **what** must be true at the end and **how we know**. It does not say **how** to get there.

Success = the user and the agent describe the goal the same way. Reach it through discussion, not guessing.

## Rules

- Do not plan or implement. No steps, tasks, designs, or estimates. If the user drifts into "how", note it under Constraints or Notes for planning and return to "what".
- Do not ask what tools can answer. Read the code, docs, tickets, or data first. Ask only about intent, priorities, and trade-offs.
- Most important question first. Offer concrete options and a suggested default.
- Never invent requirements. Anything the agent assumes goes under Assumptions until the user confirms it.
- Do not finish until the user explicitly approves the final goal.

## Fact-check the user

Treat what the user says as a **claim**, in every step, including answers to your probes. Check it against the code, docs, tickets, or data before you build on it.

- **Factual claim** (how something works, what exists, what a limit is): check that it is true.
- **Proposal or requirement**: check that it fits the conventions and patterns already established in the codebase and its docs.

Raise a **conflict** at the start of your next reply, before any new question: what the user said, what you found with its location (`path:line`, doc, or ticket), and why it matters for the goal. Then ask how to resolve it. The user may knowingly break a convention; record that decision under Constraints.

If you cannot check a claim, say so and list it under Assumptions as (unconfirmed).

Intent and priorities are the user's to decide; take them as given.

## Process

### 1. Capture intent

- Restate the user's request in your own words, in 1–3 sentences.
- Ask the user to correct it.
- Find the **why**: what problem does this solve, for whom, and what happens if we do nothing?

### 2. Gather context

- Explore relevant code, docs, and tickets so questions are informed.
- Share key findings briefly (facts that shape the goal, e.g. existing behaviour, limits).

### 3. Clarify through discussion

Resolve, in roughly this order:

1. **End result** — what exists or is true when done? Who sees or uses it?
2. **Scope** — what is in, and what is explicitly out (non-goals)?
3. **Acceptance criteria** — how do we check it is done?
4. **Constraints** — fixed limits: tech, time, compatibility, performance, security, budget.
5. **Edge cases** — failure modes, unusual inputs, migration, rollback.

### 4. Check shared understanding

Before drafting, actively test the alignment. Do not just ask "looks good?".

Ask **one probe per turn**. Wait for the answer. Update your understanding before the next probe.

Ask each probe **neutrally**: keep your expected answer to yourself, so the user answers from their own view. With each probe, state the reason you ask it: the finding, gap, or ambiguity that raised it (for example, "the code only handles new users at `signup.ts:40`").

- **Playback**: summarise the goal in plain words, as you would explain it to a new teammate. Ask the user to correct it.
- **Scenario probes**: give one concrete scenario and ask "is the goal met?". Use 2–4 scenarios in total, one by one. Include at least one borderline case. Example: "Feature works, but only for new users. Done or not?"
- **Out-of-scope probes**: name one tempting extra and ask whether it is in or out. Repeat for 1–2 extras.
- **Unresolved items**: go through open questions and assumptions one by one; ask the user to confirm, change, or defer each.

Run the full sequence above at least once. A **surprise** is any answer that differs from what you expected or changes the goal. After a surprise, update your understanding and add a new probe for the changed part. Stop only when the full sequence is done and the last round of probes brought no surprises.

### 5. Draft the goal

Start the draft when every claim the goal rests on is verified, resolved with the user, or listed as (unconfirmed). Write it using the template below. Show it to the user. If the user changes it, go back to step 4 for the changed parts.

### 6. Finalize

- Get explicit approval ("approved", "yes, final", etc.).
- Save the goal to `.omp/GOAL.md` at the repository root (`git rev-parse --show-toplevel`; outside a repository, the working directory), or to a path the user gives. Create `.omp` if it is missing. If a goal file from earlier work exists there, ask before overwriting.
- Tell the user the path, so planning can use it.

## Acceptance criteria quality bar

Each criterion must be:

- **Observable** — checked by a person or a command, not by opinion.
- **Binary** — clearly pass or fail.
- **About the result** — describes behaviour or state, not implementation steps.
- **Specific** — concrete numbers, inputs, outputs, environments where relevant.
- **Independent** — one check per criterion.

Prefer the form: _Given <context>, when <action>, then <observable result>._ Plain statements are fine when clearer.

Bad: "The API is fast." → Good: "p95 latency of `GET /orders` is under 200 ms at 100 rps in staging."

Bad: "Refactor the auth module." → Good: "All existing auth tests pass and login behaviour is unchanged for users with SSO and password accounts."

## Template

```markdown
# Goal: <short title>

## Why
<Problem being solved, for whom, and the cost of not doing it.>

## End result
<What is true or exists when done. Describe the final state, not the steps.>

## Acceptance criteria
- [ ] AC1: <observable, binary check>
- [ ] AC2: ...

## Non-goals
- <Explicitly out of scope.>

## Constraints
- <Fixed limits the plan must respect.>

## Assumptions
- <Agreed assumptions. Mark unconfirmed ones as (unconfirmed).>

## Open questions
- <Deferred questions, with owner if known. Empty when final.>

## Notes for planning
- <Context or "how" ideas raised during discussion. Not binding.>
```

# Task

Define the goal for:

$@

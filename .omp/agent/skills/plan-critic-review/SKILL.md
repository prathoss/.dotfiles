---
name: plan-critic-review
description: Critic review gate of the /planning and /council-planning commands; two critics approve the plan before it is presented.
hide: true
---

# Plan critic review

1. Dispatch `plan-critic-anthropic` and `plan-critic-openai` in parallel. Critics start blank: give each the full plan, the goal, and the decisions the user agreed to.
2. Resolve every `blocking` and `significant` finding: change the plan, or answer that critic with your reason. A critic that returns `cannot_assess`: supply the missing context and ask again. Send each changed plan to both critics.
3. Done when both critics return `approve_as_is` on the same version of the plan.

Review runs at most two rounds. Agreed decisions stay fixed:

- **Tradeoff.** A critic disputes an agreed decision, or a finding is a real tradeoff: ask the user, giving each position and your recommendation. Fold the answer into the plan and repeat the review.
- **Blocked.** After two rounds a `blocking` finding is open, or a critic still returns `cannot_assess`: halt and report the blocker, the evidence missing, and what you tried.

Present a plan as approved only after step 3. A plan shown without approval is labeled unapproved.


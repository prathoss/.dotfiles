---
name: plan-walkthrough
description: Use when an implementation plan needs a read-only dry run by an implementer before it is final.
---

# Plan walkthrough

A worker walks through a candidate plan as the implementer who must deliver it, and returns what delivery depends on.

Dispatch one `worker` agent with the plan's brief (goal, scope, agreed decisions, constraints, key code locations, and any gathered Context) and the candidate plan. The walkthrough is read-only: tell the worker to edit no file and run no command that changes state. Ask it to walk through the implementation notes step by step: open every file and function the plan names, and trace each step against the code. It returns feedback:

- **Questions** it needs answered to deliver the plan, each with the step it blocks and the `path:line` that raised it.
- **Gaps**: a missing step, file, check, rollback, or edge case.
- **Mismatches**: where the plan contradicts the code.

Answer each question from the repository or the agreed decisions. A question only the user can answer: ask the user, then continue. Check each gap and mismatch against the code; keep the confirmed ones.

Done when every question has an answer and every gap and mismatch is confirmed or rejected.

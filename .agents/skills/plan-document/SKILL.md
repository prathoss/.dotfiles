---
name: plan-document
description: Use when writing, drafting, judging, or reviewing an implementation plan: the design questions and the 3-section plan layout.
---

# Plan document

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


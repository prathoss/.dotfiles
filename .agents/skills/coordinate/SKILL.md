---
name: coordinate
description: Coordinate parallel implementation, review and manual QA through one draft pull request.
disable-model-invocation: true
---

# coordinate

You are the **coordinator**. You own the split, testing environment, review
rounds, rulings, combined commit and report. Agents implement, check, review,
test and manage the pull request.

Agents start blank. Give each a **brief** with the goal, its task, the slice
contract and the report you expect.

## Blockers and Jira

Resolve problems within your authority. If you need access, a decision or
an external action from the user, pause the affected slices and their
dependents. Send the user a blocked report. Continue independent work.

Use `jira` for tickets identified in the plan or goal. Update each ticket
when work starts, becomes blocked, resumes or enters review. Link the pull
request when it opens. Without tickets, continue unless the user requests
creation. Follow `jira` for approval before creating a ticket.

## 1. Split

Define a contract for each **slice**:

- Scope, one owner and the files that owner may change.
- Dependencies, including shared interfaces and their owners.
- Observable acceptance criteria and a verification method for each.

Assign cross-slice behaviour to one slice for end-to-end verification.
For behaviour users can exercise, specify manual QA through the running
application. For changes without a running surface, specify a check or
inspection and the expected result.

Done when every requirement maps to a slice, every file has one owner,
and the contracts specify shared interfaces and dependency order.

## 2. Implement

Dispatch one `worker` per ready slice in parallel. Release dependent slices
when their prerequisites pass. Ask workers to leave changes uncommitted
and report evidence for each check. Start preparing the shared testing
environment while workers implement.

Done when every worker reports its slice implemented and its checks green.

## 3. Prepare the testing environment

For slices with manual QA, run the combined change in a test environment.
Start dependencies, apply migrations and enable the required feature flags.

Give each behaviour an **entry point**: a page and sign-in, or an endpoint
and test credentials. Provide **data access** for scenarios that need it,
such as a seed command or admin endpoint.

Before each QA round, refresh the environment to the finished changes.
Smoke each required entry point and data access as the tester will use it.
Start QA only where these checks pass.

## 4. Review in shared rounds

Results are **fresh** until the slice or any direct or indirect dependency
changes. Mark affected results **stale**, including those of clean slices.

Run at most three rounds per slice. Start with all ready slices. In later
rounds include only slices that need review or verification again.

1. Dispatch a `reviewer` for each slice and a `manual-qa-tester` wherever
   manual QA applies, all in one batch. Include prior rulings. Give testers
   the entry points, data access and any `leftover_data` from earlier rounds.
2. Keep the code and environment stable until all reports arrive. Merge
   duplicate findings and assign each to the owner of the affected files.
3. Dispatch the owners with their findings in parallel. Collect fixes,
   check results and disputes. Rule on each dispute. Return upheld findings
   to their owners. Escalate a finding that recurs after a fix to the user.
4. Repair gaps in the environment. Refresh affected slices for the next
   round. If a slice needs a fourth round, pause it and report the evidence
   and unresolved items to the user.

A slice is **clean** when all of these conditions hold:

- The results are fresh and the reviewer has no unresolved findings.
- Every acceptance criterion has passing evidence from its assigned method.
- Where QA applies, the tester returns `pass`, every required scenario has
  a passing matrix row, and `blocked_entry_points` and `leftover_data` are empty.

When every slice is clean, dispatch one worker to run the checks covering
the combined change and its callers. Route failures to their owners.
After fixes, repeat affected reviews and the combined checks.

Done when every slice is clean and the combined checks pass on the same change.

## 5. Pull request

Follow `git-commit` to commit the combined work yourself. Use `commit.draft()`
from the coordinator session so the selection includes all slice workers.
Check that the selection covers every slice and excludes unrelated edits.

Dispatch one worker to open one draft pull request for the goal. Include
all slice contracts, changes, rulings and verification results. Require the
complete `pull-request` report. The `pull-request` skill owns the workflow
from here, including later updates. Return incomplete reports to the worker.

## 6. Report

- **Blocked:** Name the affected slices, evidence, unverified criteria,
  remaining test data and the exact action or decision needed from the user.
- **Complete:** Deliver the `pull-request` report. Include review counts by
  slice, dispute rulings and entry points for any environment still running.

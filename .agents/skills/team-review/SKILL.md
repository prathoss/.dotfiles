---
name: team-review
description: Use when the user asks for a team review, specialist review, or multi-lens review of a change, branch, or paths. Runs five read-only reviewers in parallel (UX, simplicity, edge cases, security, documentation), merges and verifies their findings, then fixes the real ones.
---

# Team review

Five reviewers, one lens each, find more defects than one generic checklist. Each is read-only, has no memory of your work, and starts blank.

## Steps

1. **Scope.** Settle what to review: a diff against a base ref, a branch, or paths. Default: the current branch against its base. Write down the goal of the change (ask the user if the code does not tell you) and the project's checks (build, tests, lint).
   Done when you can state target, base ref, goal, and checks in four lines.

2. **Dispatch.** Send `review-ux`, `review-simplicity`, `review-edge-cases`, `review-security`, and `review-docs` in ONE parallel task call. Give all five the same brief: target, base ref, goal, project checks.
   Done when five reports are back. Re-dispatch a reviewer with `verdict: cannot_assess`, and answer its `questions` in the new brief.

3. **Merge.** Dedupe findings that overlap across lenses (keep the highest severity, note every lens). Verify each finding against the code yourself. Mark it **Real**, **False positive**, or **Out of scope**. Triage each `unverified` item and each `notes` entry the same way.
   Done when every `findings` entry and `unverified` item carries a mark and a reason.

4. **Fix.** Fix every Real `blocking` and `significant` finding. Fix `minor` findings only when trivial. Report only, with no edits, when the user asked for a report only. Then run the project's checks and tests that cover the fixes.
   Done when each fixed finding is covered by a passing check, or you have said which check could not run and why.

5. **Report.** Give one table: lens, severity, location, outcome (Fixed / Left open / False positive / Out of scope). Add the checks you ran and their results.
   Commit only when the user asks.

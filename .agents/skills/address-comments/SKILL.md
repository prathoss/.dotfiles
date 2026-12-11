---
name: address-comments
description: "Use when handling pull request review comments: triaging, fixing, replying."
---

# address-comments

This skill handles one batch of **findings** and returns. The `pull-request`
skill owns the rest of the process (CI, reviews, rounds, report).

A **finding** is one item to handle:

- an unresolved, not outdated GitHub review thread or PR comment, or
- one item from ragnar-cr output (it has no GitHub thread).

The skill runs in one of two **modes**:

- **Loop:** the `pull-request` review loop called it.
- **Direct:** the user called it.

## 1. Collect findings

- **Loop:** take the findings the round passed in.
- **Direct:** fetch all unresolved, not outdated review threads and PR comments.

## 2. Decide

For each finding, check:

- **Valid?** Is it correct?
- **In scope?** Does it stay within the goal of the PR?

Accept a finding when it is valid and in scope. Also accept a valid,
out-of-scope finding when, without the change, the code would cause an issue
in normal use. Reject the rest as invalid or out of scope.

- **Loop:** decide on your own and go straight to fixing.
- **Direct:** if the user asks for a summary first, list each finding with its
  verdict and wait. If you are unsure about a finding, ask the user before
  changing code.

## 3. Fix

Fix the accepted findings, commit, and push.
Note whether you added commits.

## 4. Reply

For a GitHub finding, reply in its thread:

- **Fixed:** say briefly what changed, link the commit, and resolve the thread.
- **Invalid:** say briefly why. Leave the thread open for the reviewer.
- **Out of scope:** say briefly why and suggest a follow-up (separate PR or
  ticket). Leave the thread open for the reviewer.

For a ragnar-cr finding, record the same outcome for the `pull-request` report.

If the comment is from `oddin-pr-review[bot]` then react to the comment with thumbs up or thumbs down depending wether the comment was on point, correct and if it did not extend the scope of the pull request.

## 5. Request a re-review

Request a re-review from the human reviewers who left findings:

```sh
gh pr edit <pr> --add-reviewer <login>
```

The next loop round triggers the bots again.

## 6. Hand back

This skill is done when every finding has a reply or a recorded outcome,
and you know whether you added commits.

- **Loop:** return the outcomes and whether you added commits to the round.
- **Direct:** if you added commits, run the `pull-request` review loop
  (its section 2). Otherwise report the outcomes to the user.

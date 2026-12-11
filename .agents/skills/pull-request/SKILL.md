---
name: pull-request
description: "Use when creating or updating a pull request: pushing commits, rebasing, resolving conflicts, changing scope."
---

# pull-request

This skill owns the pull request process: CI, reviews, rounds, and the report.
It is the only skill that runs the review loop. `address-comments` handles
the findings of one round and returns here.

Leave merging to the user. Enable auto-merge only when the user asks.

## Fresh and stale

A CI result or review verdict belongs to one commit. It is **fresh** while
that commit is the PR head, and **stale** once the head moves.

Every push moves the head: a new commit, a rebase, a force-push, a conflict
fix, a rename. Each one makes every CI result and verdict stale, however small
the change looks. A stale verdict proves nothing about the current head; only
a new round makes it fresh.

## 1. Create or update

- **New PR:** create it as a **draft**, with a description from the
  `pull-request-description` skill. Keep it a draft; the user marks it ready.
- **Existing PR:** push. If the description no longer matches the PR, rewrite
  it with `pull-request-description` and apply it:
  `gh pr edit <pr> --body-file <file>`.

After every push, run the review loop.

## 2. Review loop

Run at most **3 rounds**. Each round:

1. Babysit CI (section 3) until it is **green**.
2. Start both reviews **in parallel** (section 4).
3. Pass all new findings to the `address-comments` skill.
   It fixes, commits, pushes, replies, and tells you if it added commits.
4. If the round pushed nothing, the loop is done.
   Otherwise start the next round.

If round 3 still pushes, stop. The open findings go into the report.

The loop is done only when CI and the ragnar-cr verdict are both fresh.

## 3. Babysit CI

Watch the checks of the head commit: `gh pr checks <pr> --watch`.

When a job fails:

- **Caused by our changes:** fix it, commit, push, and watch again.
- **Not caused by us:** re-run the failed jobs **once**:
  `gh run rerun <run-id> --failed`. If it fails again, stop the loop.

Record every re-run job for the report, including jobs that passed after it.

## 4. Reviews

### ragnar-cr

Before running the ragnar-cr review run `ragnar-cr doctor` to check if the tool is ready to reivew.

Review the whole PR (all branch commits, including the head):

```sh
ragnar-cr --yes --no-tui --output md <pr> <path-to-repo>
```

If the council pauses after a provider error, finish the same run with
`ragnar-cr --resume --yes --no-tui --output md <pr> <path-to-repo>`.

- **Request changes:** pass the findings to `address-comments`.
  List them in the report.

- **Approve:** post the completed run to the PR:

  ```sh
  ragnar-cr --resume --yes --output github <pr> <path-to-repo>
  ```

If ragnar-cr requires to log in to Claude run:

```sh
claude -p "Hi"
```

If that does not fix the issue prompt me to log in.

If ragnar-cr requires to log in to Codex run:

```sh
codex e "Hi"
```

If that does not fix the issue prompt me to log in.

### Codex

Record the time, then trigger a review:

```sh
date -u +%Y-%m-%dT%H:%M:%SZ
gh pr comment <pr> --body "@codex review"
```

Check once a minute, for up to **10 minutes**, for a Codex review or comment
newer than the recorded time:

```sh
gh pr view <pr> --json comments,reviews --jq '[.comments[], .reviews[]]
  | map(select(.author.login | test("codex"))
  | select((.createdAt // .submittedAt) > "<time>"))'
```

If none arrives, note it for the report and continue without it.

## 5. Report

Before reporting, check the ragnar-cr verdict is fresh. The commit in the
latest run must equal the PR head:

```sh
run=$(ls -d .ragnar-cr/<pr>/run-* | sort -V | tail -1)
grep -o 'ragnar-cr-gate.*commit=[0-9a-f]*' "$run/output/review-body.md"
gh pr view <pr> --json headRefOid --jq .headRefOid
```

If they differ, run a new round instead of reporting.

The process is done when the loop ends: no new push, round 3 reached,
or CI stopped it. Report to the user:

- PR link, head commit, final CI state, ragnar-cr verdict, Codex result.
- Every re-run job: name, run link, failure reason, final result.
- ragnar-cr findings from rounds where it requested changes, each with its
  outcome (fixed with commit link, invalid, or out of scope, with the reason).
- Open items: findings left after round 3, CI failures that stopped the loop.

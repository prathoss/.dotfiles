---
name: pull-request
description: "Read before `git push` or any `gh pr` command. Use when creating or updating a pull request: pushing commits, rebasing, resolving conflicts, fixing CI, changing scope."
---

# pull-request

This skill owns the pull request process: CI, reviews, rounds, and the report.
It is the only skill that runs the review loop. `address-comments` handles
the findings of one round and returns here.

Leave merging to the user, unless the user runs the `merge-it-for-me` skill.
Enable auto-merge only when the user asks.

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
2. Run the ragnar-cr review (section 4).
3. Pass all new findings to the `address-comments` skill.
   It fixes, commits, pushes, replies, and tells you if it added commits.
4. Append the round to the journal (below).
5. If the round pushed nothing, check freshness (section 5) and end the loop.
   If it pushed and the round was 1 or 2, start the next round.
   If it pushed in round 3, end the loop as **blocked**.

The loop ends in one of two states:

- **Complete:** the last round pushed nothing, CI is green, and the ragnar-cr
  verdict is fresh on the PR head.
- **Blocked:** anything else that ends the loop: round 3 pushed, CI stopped
  the loop, a limit in section 3 was reached, or ragnar-cr cannot run.

### Journal

Keep the journal in `local://pr-<number>.md`. After each round append one
section with:

- round number
- head SHA the round started on
- CI result
- every re-run job (name, run link, failure reason, final result)
- ragnar-cr verdict
- each finding with its outcome (fixed with commit link, invalid, or out of
  scope, with the reason)
- remaining work

On resume (for example after your context was compacted), read the journal
first and continue from the last recorded round.

## 3. Babysit CI

Watch the checks of the head commit. Send all output to a log file in
`/tmp/pr-<pr>/`, never to the conversation:

```sh
mkdir -p /tmp/pr-<pr>
timeout 3600 gh pr checks <pr> --watch > /tmp/pr-<pr>/round-<n>-ci.log 2>&1
```

Then list only the checks that did not pass:

```sh
gh pr checks <pr> --json name,state,link \
  --jq '.[] | select(.state != "SUCCESS" and .state != "SKIPPED") | "\(.name) \(.state) \(.link)"'
```

Read a log file only for a failed job, and only the failing part, for example
`gh run view <run-id> --log-failed | tail -n 100`.

When a job fails:

- **Caused by our changes:** fix it, commit, push, and watch again.
  Make at most **3** such fix-and-push attempts per round. After the third,
  end the loop as **blocked**.
- **Not caused by us:** re-run the failed jobs **once**:
  `gh run rerun <run-id> --failed`. If it fails again, end the loop as
  **blocked**.

If the watch passes 60 minutes (`timeout` exits with 124), end the loop as
**blocked**.

Record every re-run job in the journal, including jobs that passed after it.

## 4. Reviews

### ragnar-cr

Before running the ragnar-cr review run `ragnar-cr doctor` to check if the tool is ready to reivew.

Review the whole PR (all branch commits, including the head). Send all output
to a log file, never to the conversation:

```sh
ragnar-cr --yes --no-tui --output md <pr> <path-to-repo> > /tmp/pr-<pr>/round-<n>-ragnar.log 2>&1
```

Then read the verdict and the findings from the log file. If the file is long
(check with `wc -l`), find the verdict and findings headings with
`grep -n '^#'` and read only those parts.

If the council pauses after a provider error, finish the same run with
`ragnar-cr --resume --yes --no-tui --output md <pr> <path-to-repo> > /tmp/pr-<pr>/round-<n>-ragnar.log 2>&1`.

- **Request changes:** pass the findings to `address-comments`.
  Record them in the journal.

- **Approve:** post the completed run to the PR:

  ```sh
  ragnar-cr --resume --yes --output github <pr> <path-to-repo> > /tmp/pr-<pr>/round-<n>-post.log 2>&1
  ```

  If the command fails, read the end of the log file.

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

## 5. Report

Before reporting, check the ragnar-cr verdict is fresh. The commit in the
latest run must equal the PR head:

```sh
run=$(ls -d .ragnar-cr/<pr>/run-* | sort -V | tail -1)
grep -o 'ragnar-cr-gate.*commit=[0-9a-f]*' "$run/output/review-body.md"
gh pr view <pr> --json headRefOid --jq .headRefOid
```

If they differ and rounds remain, run a new round. If no rounds remain, the
report is **blocked**.

Build the report from the journal. Report to the user:

- State: **complete** or **blocked**. A blocked report names the head SHA,
  the stale or missing verdict, and the next action.
- PR link, head commit, final CI state, ragnar-cr verdict.
- The commits the loop added after the PR was opened
  (`git log --oneline <head SHA of round 1>..<PR head>`), so the caller can
  see whether code changed.
- Every re-run job: name, run link, failure reason, final result.
- ragnar-cr findings from rounds where it requested changes, each with its
  outcome (fixed with commit link, invalid, or out of scope, with the reason).
- Open items: findings left after round 3, CI failures that stopped the loop.

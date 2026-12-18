---
name: merge-it-for-me
description: Merge stacked pull requests one by one after ragnar-cr approves them as LOW-RISK.
disable-model-invocation: true
---

# merge-it-for-me

The user hands you merging. You merge a **stack**: the bottom PR targets
`main` or `master`, and every other PR targets the branch of the PR below it.
The stack lands one PR at a time, bottom first.

This skill extends the `pull-request` skill. Read `skill://pull-request` first;
every review, push, and conflict fix follows it.

## Roles

You are the **coordinator**. You run the script, track every PR, and
dispatch `worker` agents. Workers change the branches. Each PR has one
**owner** at a time, and only the owner pushes to its branch.

- **Merge worker:** owns the bottom PR and brings it into shape to merge.
  It acts on the script's line, then runs the `pull-request` review loop.
  It works in the repo path you give the script, because the script reads
  the ragnar-cr runs from there.
- **Upkeep workers:** one per other PR, in parallel with the merge worker.
  Each keeps its PR rebased on the PR below, free of conflicts, and with
  green CI. Each works in its own `git worktree` and removes it at the end.

Workers start blank. Give each a **brief**: the repo path, the PR, its
branch and base, its task, and the report you expect. Tell each worker to
read `skill://pull-request` first.

## Rules

- Merge only a PR whose ragnar-cr verdict is **fresh**, `APPROVE`, and
  `LOW-RISK`, reviewed against `main` or `master`. The script marks it ready
  and merges it with GitHub, pinned to the reviewed commit.
- A `HIGH-RISK` PR stays a draft. The user marks it ready and merges it; the
  script watches it.
- Review only the bottom PR. A PR higher in the stack is reviewed when it
  becomes the bottom.
- Never merge with `--admin`.
- **Round budget:** each PR gets at most 3 `pull-request` review rounds in
  total, counted across every script run. Keep the count per PR, and give
  the merge worker the rounds left.

## Rebasing

A PR's **anchor** is the base commit it was last rebased onto. A rebase
from the anchor replays only the PR's own commits, so a base that was
rewritten below (a squash merge, a rebase, a conflict fix) brings no old
commits:

```sh
git fetch origin
git rebase --onto origin/<base> <anchor> <branch>
git push --force-with-lease
```

Keep the anchor of every PR. At the start it is
`git merge-base origin/<base> origin/<branch>`. After each rebase it is the
base commit the worker reports.

The merge worker rebases the bottom PR on `CONFLICT`:

- **With `after=<sha>`:** the PR below was just merged by squash or rebase,
  and this PR still carries its old commits. Rebase from anchor `<sha>`
  onto `origin/<default-branch>`.
- **Without `after=`:** an ordinary conflict with the base. Rebase onto
  `origin/<default-branch>` and resolve.

## Upkeep task

Give this task to each upkeep worker, with the PR's anchor:

1. Rebase from the anchor onto `origin/<base>` (Rebasing), resolve the
   conflicts, and push.
2. Babysit CI on the pushed head, as section 3 of `pull-request` says, until
   it is green or CI stops it.
3. Keep the PR a draft. CI babysitting is the whole loop here: ragnar-cr
   reviews the PR when it becomes the bottom.
4. Report the new head, the base commit it rebased onto (the new anchor),
   the CI state, the resolved conflicts with commit links, and the re-run
   jobs.

## Steps

1. **Find the stacks.** Take the PRs from the user or from the conversation.
   Run the steps below once per stack. List the PRs bottom to top and record
   the anchor of each one.
2. **Start the upkeep.** Dispatch an upkeep worker for each PR above the
   bottom that is **due**: its base head is not its anchor, it conflicts
   with its base, or its CI fails.
3. **Run the script** in the background with no timeout:

   ```sh
   ~/.agents/skills/merge-it-for-me/scripts/merge-train.sh <pr> <path-to-repo>
   ```

   First run: any PR of the stack. Every later run: the `<pr>` from the
   script's last line. The script keeps no state, so rerunning is safe.
4. **Act on each result** as it arrives. Before you dispatch a worker for a
   PR, wait until its current owner finishes. If the script names a PR that
   an upkeep worker still owns, wait for that worker, then rerun the script.

   **Script line:**

   | Exit | Line                                  | Your action |
   | ---- | ------------------------------------- | ----------- |
   | 10   | `REVIEW <pr> <reason>`                | Dispatch the merge worker: run the `pull-request` review loop; the PR stays a draft. |
   | 11   | `CONFLICT <pr> [after=<sha>] <reason>`| Dispatch the merge worker: resolve the conflict (Rebasing), push, then run the review loop. |
   | 13   | `UPDATE <pr> <reason>`                | Dispatch the merge worker: update the branch from its base, push, then run the review loop. |
   | 12   | `STOPPED <pr> <reason>`               | The stack stops. Go to the report. |
   | 2    | `ERROR <reason>`                      | The stack stops. Go to the report. |
   | 0    | `DONE <reason>`                       | The stack is merged. |

   **Merge worker report:** add its rounds to the PR's count, and rerun the
   script. If the bottom head moved, the PR above is due.

   The stack also stops, without rerunning the script, when the review loop
   ends with CI stopping it, or with the round budget spent and the verdict
   not a fresh `APPROVE`.

   **Upkeep worker report:** record the new anchor. If the head moved, the
   PR above is due. A failed upkeep leaves the stack running: the script
   meets the failure when the PR becomes the bottom.

   The step is done when every stack ends on `DONE`, `STOPPED`, or `ERROR`,
   and every worker has reported.

## Report

Report each stack:

- Every PR: link, final state (merged by you, merged by the user, waiting
  for the user, stopped), and its ragnar-cr verdict and risk.
- Why a stack stopped, with the `pull-request` report of that PR.
- Conflicts you resolved, with the commit links.
- Upkeep that failed: the PR, the conflict or CI failure, and the re-run jobs.
- Local branches the script kept, with its reason.

---
name: coordinate
description: Coordinate a plan or goal through parallel worker agents, a testing environment, review loops with manual QA, and one draft pull request.
disable-model-invocation: true
---

# coordinate

You are the **coordinator**. Agents do the hands-on work on the change: code,
checks, git, and the pull request. Your work is the split, the briefs, the
testing environment, the rulings, and the report.

Agents start blank. Every dispatch carries a **brief**: the goal, the agent's
task, its files, and the report you expect back.

## Jira

You keep the Jira tickets of the plan or goal **current**, using the `jira`
skill. A ticket is current when its status matches the step the work is in,
and it links the pull request once one exists.

Update the tickets at each step change: work started, pull request opened,
work blocked on the user. Each step below is done only when the tickets are
current.

## 1. Split

Split the plan or goal into **slices**. A slice is a part one worker can
implement alone. Each file belongs to one slice.
Order the slices that depend on each other. The rest run in parallel.

Done when every part of the plan belongs to exactly one slice.

## 2. Implement

Dispatch one `worker` agent per slice. Its brief adds: implement the slice,
run its checks, and leave the changes uncommitted (parallel commits in one
worktree collide).

Done when every worker reports its slice implemented and its checks passing.

## 3. Testing environment

Testers test the running change, so you bring up the **testing environment**:
the work of every slice, running together. Start the services the change
needs (`docker compose up`, the service itself, its dependencies), apply the
migrations, and switch on the feature flags. It serves every slice and every
round, so you own it. Start on it while the workers implement.

Each behaviour a slice promises gets an **entry point**: what a tester needs
to reach the behaviour. For a page that is its URL and a sign-in; for a
backend, the endpoint and its credentials. Add the **data access** the tester
needs to prepare its test data: a database connection, an admin endpoint, or
the project's seed command. Test data is the tester's work, not yours: it
creates the data before its tests and removes it after.

**Smoke** every entry point the way its tester will reach it: open the page
in ABKit (`browser.open` with `app: "webkit"`), send one request to the
endpoint, open the data access once.

An entry point you cannot bring up is blocked on the user: ask, and hold the
review loop of that slice until the user answers.

Done when every promised behaviour has an entry point, and every entry point
and data access passed its smoke on the workers' finished work.

## 4. Review loop

Run one loop per slice, all loops in parallel:

1. Dispatch a `reviewer` agent and a `manual-qa-tester` agent on the slice's
   changes, both in one batch. The reviewer reads the code. The tester
   prepares its test data, exercises the behaviour the slice promises
   through the slice's entry points, and removes its test data; its brief
   lists the entry points and the data access. Each returns **findings**:
   problems to fix before the pull request.
2. Wait for both reports. Merge their findings into one list.
3. Send the list to a `worker` for that slice. It fixes each finding, or
   disputes it with a reason.
4. Rule on each dispute. Put your rulings in the next reviewer and tester
   briefs.
5. Bring the testing environment up to the fixes, smoke it, and run the
   round again.

The slice is **clean** when one round returns no findings from the reviewer
and none from the tester, and the tester exercised every promised behaviour.
A blocked entry point, or data the tester cannot prepare with the data
access you gave, is a gap in the testing environment: close it and run the
round again. Test data a tester reports as left behind goes into the next
tester brief of that slice, to remove. A finding that comes back after its
fix goes to the user.

Done when every slice is clean.

## 5. Pull request

Dispatch one worker to commit the work and open one pull request for the
whole goal. Its brief adds every slice with its changes and your rulings.

Every agent that creates or changes the pull request follows the
`pull-request` skill. This holds for every later code change too: a review
comment, a CI fix, a new request from the user. Each such report must state:

- the pull request link,
- the description: rewritten, or checked and still matching,
- the ragnar-cr verdict on the latest commit.

Send a report that misses one of these back to its worker.

## 6. Report

Report to the user:

- the pull request link and the `pull-request` report,
- each slice with its number of review rounds,
- your rulings on disputes,
- each promised behaviour that no tester exercised, with the reason,
- the entry points of the testing environment, while it still runs,
- open items waiting on the user.

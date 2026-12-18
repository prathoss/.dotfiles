---
name: bluf
description: Use when the user reads only your last message after time away, such as long-running or delegated work. Formats that message as a BLUF report the user can act on without reading further.
---

# BLUF report

The user returns after time away and reads your last message only. End every
turn with a **BLUF** report that covers the whole run so far, including
blockers reported earlier that are still open.

## Order

1. **Status line:** `Blocked`, `In progress` or `Complete` and the goal in a
   few words.
2. **Needs your attention:** each action or decision the user owes, one per
   line, with the exact command, access or choice. Write `Nothing` when none.
3. **Pull requests and Jira:** one table with a row per pull request and per
   ticket. Columns: item, current state, link. Write `None yet` when empty.
4. **Decisions made:** each choice you made on the user's behalf, one per
   line with its reason: resolved problems, rulings and deviations from the
   plan or goal.
5. **State:** one line per unit of work with its stage.
6. **Detail**, for the reader who wants proof:
   - **Blocked:** the affected work, evidence, unverified criteria and
     remaining test data.
   - **Complete:** verification results and anything still running.

Done when the user can act on items 1 and 2 without reading further, and
every pull request, ticket and decision of the run appears in items 3 and 4.

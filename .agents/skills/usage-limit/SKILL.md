---
name: usage-limit
description: "Use when a Claude or Codex model call or subagent fails on a usage limit (capped, quota, rate limit, 429): wait for the reset, then retry."
---

# usage-limit

A **capped** provider rejects every call until its usage window resets. Wait for the reset, then retry the failed work unchanged.

Provider ids: Claude is `anthropic`, Codex is `openai-codex`.

## Steps

1. Get the wait in seconds for the capped provider:

   ```bash
   omp usage invalidate >/dev/null; omp usage -j -p <provider> | jq '
     [.reports[] | [.limits[] | select(.status != "ok" and .scope.tier != "credits") | .window.resetsAt] | max // 0]
     | min | if . == 0 then 0 else ([(. / 1000 - now | ceil), 0] | max) + 60 end'
   ```

   Each report is one account. The result is the wait until the first account has every window open. Limits with tier `credits` are the extra-spend cap; they stay exhausted and do not block plan usage.

2. Act on the result:
   - `0`: the provider is available. Go to step 3.
   - Up to 21600 (6 hours): run `sleep <seconds>` in one bash call with `timeout: 0`. The call returns a background job after 60 seconds; call `wait` until that job ends, then repeat step 1.
   - Above 21600: stop and tell the user which provider is capped and when it resets.

3. Retry the exact call or subagent that failed. Done when it succeeds; if it fails on the limit again, return to step 1.

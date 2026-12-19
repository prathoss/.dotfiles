#!/usr/bin/env bash
set -euo pipefail

# Drives a stack of PRs until it needs the agent or the stack is merged.
# Exit codes: 0 DONE, 10 REVIEW, 11 CONFLICT, 12 STOPPED, 13 UPDATE, 2 error.

POLL_SECONDS="${MERGE_TRAIN_POLL_SECONDS:-180}"

REPO=""
DEFAULT_BRANCH=""
MERGE_METHOD_FLAG=""
CHECKOUT_SLUG=""
REPO_SLUG=""
GH_REPO=""

LIST_JSON="[]"
LIST_COUNT=0

PARSED_PR=""
PARSED_HOST=""
PARSED_SLUG=""

BOTTOM_PR=""
SUCCESSOR_PR=""
SUCCESSOR_HEAD_REF=""
NEXT_PR=""
MERGED_HEAD_REF=""
MERGED_HEAD_SHA=""
MERGED_IS_CROSS=false
CI_STATUS=""
VERDICT=""
VERDICT_RISK=""
VERDICT_COMMIT=""
LAST_WAIT_MSG=""

die() {
  printf 'merge-train: ERROR %s\n' "$*"
  exit 2
}

usage() {
  printf 'usage: %s <pr-number-or-url> [<path-to-repo>]\n' "${0##*/}" >&2
}

log() {
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >&2
}

# Logs a waiting state once; repeats of the same state stay silent.
log_wait() {
  [[ $* == "$LAST_WAIT_MSG" ]] && return 0
  LAST_WAIT_MSG=$*
  log "$*"
}

finish_done() {
  printf 'merge-train: DONE %s\n' "$*"
  exit 0
}

finish_review() {
  local pr=$1
  shift
  printf 'merge-train: REVIEW %s %s\n' "$pr" "$*"
  exit 10
}

finish_conflict() {
  local pr=$1 after=$2 reason=$3
  if [[ -n $after ]]; then
    printf 'merge-train: CONFLICT %s after=%s %s\n' "$pr" "$after" "$reason"
  else
    printf 'merge-train: CONFLICT %s %s\n' "$pr" "$reason"
  fi
  exit 11
}

finish_stopped() {
  local pr=$1
  shift
  printf 'merge-train: STOPPED %s %s\n' "$pr" "$*"
  exit 12
}

finish_update() {
  local pr=$1
  shift
  printf 'merge-train: UPDATE %s %s\n' "$pr" "$*"
  exit 13
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "required command not found: $1"
}

parse_pr_arg() {
  local arg=$1
  PARSED_PR=""
  PARSED_HOST=""
  PARSED_SLUG=""
  if [[ $arg =~ ^[0-9]+$ ]]; then
    PARSED_PR=$arg
    return 0
  fi
  if [[ $arg =~ ^https?://([^/]+)/([^/]+)/([^/]+)/pull/([0-9]+) ]]; then
    PARSED_HOST=${BASH_REMATCH[1]}
    PARSED_SLUG="${BASH_REMATCH[2]}/${BASH_REMATCH[3]}"
    PARSED_PR=${BASH_REMATCH[4]}
    return 0
  fi
  return 1
}

sleep_poll() {
  if (( POLL_SECONDS > 0 )); then
    sleep "$POLL_SECONDS"
  fi
}

sleep_short() {
  local short_wait=$(( POLL_SECONDS < 10 ? POLL_SECONDS : 10 ))
  if (( short_wait > 0 )); then
    sleep "$short_wait"
  fi
}

load_repo_config() {
  local info
  if ! info=$(gh repo view --json nameWithOwner,defaultBranchRef,squashMergeAllowed,mergeCommitAllowed,rebaseMergeAllowed 2>/dev/null); then
    die "gh repo view failed"
  fi
  if ! jq -e 'type == "object"' >/dev/null 2>&1 <<<"$info"; then
    die "gh repo view returned unexpected output"
  fi

  CHECKOUT_SLUG=$(jq -r '.nameWithOwner // empty' <<<"$info")
  [[ -n $CHECKOUT_SLUG ]] || die "could not determine repository name"
  DEFAULT_BRANCH=$(jq -r '.defaultBranchRef.name // empty' <<<"$info")
  [[ -n $DEFAULT_BRANCH ]] || die "could not determine repository default branch"

  if jq -e '.squashMergeAllowed == true' >/dev/null <<<"$info"; then
    MERGE_METHOD_FLAG=--squash
  elif jq -e '.mergeCommitAllowed == true' >/dev/null <<<"$info"; then
    MERGE_METHOD_FLAG=--merge
  elif jq -e '.rebaseMergeAllowed == true' >/dev/null <<<"$info"; then
    MERGE_METHOD_FLAG=--rebase
  else
    MERGE_METHOD_FLAG=""
  fi
}

list_query() {
  local state=$1 filter=$2 branch=$3 out
  if ! out=$(gh pr list -R "$GH_REPO" --state "$state" "$filter" "$branch" --json number,headRefName,baseRefName 2>/dev/null); then
    die "gh pr list failed ($state $filter $branch)"
  fi
  if ! jq -e 'type == "array"' >/dev/null 2>&1 <<<"$out"; then
    die "gh pr list returned unexpected output ($state $filter $branch)"
  fi
  LIST_JSON=$out
  LIST_COUNT=$(jq 'length' <<<"$out")
}

base_is_merged_branch() {
  list_query merged --head "$1"
  (( LIST_COUNT > 0 ))
}

resolve_bottom() {
  local given=$1 given_info state head base current
  if ! given_info=$(gh pr view "$given" -R "$GH_REPO" --json number,state,headRefName,baseRefName 2>/dev/null); then
    die "could not read PR #$given"
  fi
  if ! jq -e 'type == "object"' >/dev/null 2>&1 <<<"$given_info"; then
    die "gh pr view returned unexpected output for PR #$given"
  fi
  state=$(jq -r '.state // empty' <<<"$given_info")
  head=$(jq -r '.headRefName // empty' <<<"$given_info")
  base=$(jq -r '.baseRefName // empty' <<<"$given_info")
  current=$given

  while [[ -n $base && $base != "$DEFAULT_BRANCH" ]]; do
    list_query open --head "$base"
    if (( LIST_COUNT == 0 )); then
      break
    fi
    if (( LIST_COUNT > 1 )); then
      finish_stopped "$given" "ambiguous stack: multiple open PRs have head $base"
    fi
    current=$(jq -r '.[0].number' <<<"$LIST_JSON")
    state=OPEN
    head=$(jq -r '.[0].headRefName // empty' <<<"$LIST_JSON")
    base=$(jq -r '.[0].baseRefName // empty' <<<"$LIST_JSON")
  done

  if [[ $state == CLOSED ]]; then
    finish_stopped "$current" "PR closed without merging"
  fi
  if [[ $state == MERGED ]]; then
    list_query open --base "$head"
    if (( LIST_COUNT > 1 )); then
      finish_stopped "$current" "ambiguous stack: multiple open PRs target $head"
    fi
    if (( LIST_COUNT == 0 )); then
      finish_done "no open PRs remain in the stack"
    fi
    current=$(jq -r '.[0].number' <<<"$LIST_JSON")
  fi
  BOTTOM_PR=$current
}

retarget_pr() {
  local pr=$1 base=$2 err
  log "retargeting PR #$pr from $base to $DEFAULT_BRANCH"
  if ! err=$(gh pr edit "$pr" -R "$GH_REPO" --base "$DEFAULT_BRANCH" 2>&1); then
    finish_stopped "$pr" "failed to retarget: ${err//$'\n'/ }"
  fi
}

latest_run_dir() {
  local dir n max=-1
  for dir in "$REPO/.ragnar-cr/$1"/run-*/; do
    n=${dir%/}
    n=${n##*/run-}
    [[ $n =~ ^[0-9]+$ ]] || continue
    (( 10#$n > max )) && max=$((10#$n))
  done
  (( max >= 0 )) || return 1
  printf '%s\n' "$REPO/.ragnar-cr/$1/run-$max"
}

check_verdict() {
  local pr=$1 head_sha=$2 run_dir body marker marker_re pr_meta
  local run_base run_number run_url url_slug
  if ! run_dir=$(latest_run_dir "$pr"); then
    finish_review "$pr" "no ragnar-cr run"
  fi
  if [[ ! -f $run_dir/pr.json ]]; then
    finish_review "$pr" "missing pr.json in ${run_dir##*/}"
  fi
  if ! pr_meta=$(jq -r '[.baseRefName // "", ((.number // "") | tostring), (.url // "")] | @tsv' "$run_dir/pr.json" 2>/dev/null); then
    finish_review "$pr" "invalid pr.json in ${run_dir##*/}"
  fi
  IFS=$'\t' read -r run_base run_number run_url <<<"$pr_meta"
  if [[ $run_base != "$DEFAULT_BRANCH" ]]; then
    finish_review "$pr" "pr.json base $run_base does not match $DEFAULT_BRANCH"
  fi
  if [[ $run_number != "$pr" ]]; then
    finish_review "$pr" "pr.json number $run_number does not match PR #$pr"
  fi
  if [[ ! $run_url =~ ^https?://([^/]+)/([^/]+)/([^/]+)/pull/ ]]; then
    finish_review "$pr" "pr.json url is not a PR url"
  fi
  url_slug="${BASH_REMATCH[2]}/${BASH_REMATCH[3]}"
  if [[ $(printf '%s' "$url_slug" | tr 'A-Z' 'a-z') != $(printf '%s' "$REPO_SLUG" | tr 'A-Z' 'a-z') ]]; then
    finish_review "$pr" "pr.json url repository $url_slug does not match $REPO_SLUG"
  fi

  body="$run_dir/output/review-body.md"
  if [[ ! -f $body ]]; then
    finish_review "$pr" "missing review-body.md in ${run_dir##*/}"
  fi
  marker=$(awk 'NF { line = $0 } END { print line }' "$body" | tr -d '\r')
  marker="${marker#"${marker%%[![:space:]]*}"}"
  marker="${marker%"${marker##*[![:space:]]}"}"
  marker_re='^<!-- ragnar-cr-gate v1 verdict=([^[:space:]]+) risk=([^[:space:]]+) commit=([^[:space:]]+) version=([^[:space:]]+) -->$'
  if [[ ! $marker =~ $marker_re ]]; then
    finish_review "$pr" "missing or invalid ragnar-cr-gate marker"
  fi
  VERDICT=${BASH_REMATCH[1]}
  VERDICT_RISK=${BASH_REMATCH[2]}
  VERDICT_COMMIT=${BASH_REMATCH[3]}
  local version=${BASH_REMATCH[4]}

  if [[ $VERDICT == unknown || $VERDICT_RISK == unknown || $VERDICT_COMMIT == unknown || $version == unknown ]]; then
    finish_review "$pr" "ragnar-cr verdict has unknown fields"
  fi
  if [[ $VERDICT != APPROVE && $VERDICT != CHANGES_REQUESTED ]]; then
    finish_review "$pr" "unsupported verdict: $VERDICT"
  fi
  if [[ $VERDICT_RISK != LOW-RISK && $VERDICT_RISK != HIGH-RISK ]]; then
    finish_review "$pr" "unsupported risk: $VERDICT_RISK"
  fi
  if [[ $VERDICT_COMMIT != "$head_sha" ]]; then
    finish_review "$pr" "stale verdict: commit $VERDICT_COMMIT does not match head $head_sha"
  fi
}

check_ci() {
  local pr=$1 out rc err_file err
  err_file=$(mktemp)
  if out=$(gh pr checks "$pr" -R "$GH_REPO" --json bucket 2>"$err_file"); then
    rc=0
  else
    rc=$?
  fi
  err=$(<"$err_file")
  rm -f "$err_file"

  if [[ -z $out ]]; then
    if [[ $err == *"no checks reported"* ]] || (( rc == 0 )); then
      CI_STATUS=pass
      return 0
    fi
    die "gh pr checks failed for PR #$pr: $err"
  fi
  if ! jq -e 'type == "array"' >/dev/null 2>&1 <<<"$out"; then
    die "gh pr checks returned unexpected output for PR #$pr"
  fi
  if jq -e 'any(.[]; .bucket == "fail" or .bucket == "cancel")' >/dev/null <<<"$out"; then
    CI_STATUS=fail
  elif jq -e 'any(.[]; .bucket == "pending")' >/dev/null <<<"$out"; then
    CI_STATUS=pending
  else
    CI_STATUS=pass
  fi
}

notify_high_risk() {
  local pr=$1 msg
  msg="PR #$pr is HIGH-RISK: mark it ready and merge it yourself"
  log "$msg"
  case $(uname -s 2>/dev/null || true) in
    Darwin)
      if command -v osascript >/dev/null 2>&1; then
        osascript -e "display notification \"$msg\" with title \"merge-train\"" >/dev/null 2>&1 || true
      fi
      ;;
    *)
      if command -v notify-send >/dev/null 2>&1; then
        notify-send "merge-train" "$msg" >/dev/null 2>&1 || true
      fi
      ;;
  esac
}

undo_ready() {
  local pr=$1 marked=$2 err
  if (( marked == 1 )); then
    log "head moved after marking PR #$pr ready; marking it draft again"
    if ! err=$(gh pr ready "$pr" -R "$GH_REPO" --undo 2>&1); then
      log "warning: gh pr ready --undo failed: ${err//$'\n'/ }"
    fi
  fi
}

cleanup_local_branch() {
  local branch=$1 merged_sha=$2 is_cross=$3 worktrees
  if ! git -C "$REPO" show-ref --verify --quiet "refs/heads/$branch"; then
    log "local branch $branch not present; nothing to delete"
    return 0
  fi
  if [[ $is_cross == true ]]; then
    log "keeping local branch $branch: PR is from a fork"
    return 0
  fi
  worktrees=$(git -C "$REPO" worktree list --porcelain 2>/dev/null || true)
  if grep -Fxq "branch refs/heads/$branch" <<<"$worktrees"; then
    log "keeping local branch $branch: checked out in a worktree"
    return 0
  fi
  if [[ -z $merged_sha ]] || ! git -C "$REPO" merge-base --is-ancestor "refs/heads/$branch" "$merged_sha" >/dev/null 2>&1; then
    log "keeping local branch $branch: tip is not an ancestor of merged head $merged_sha"
    return 0
  fi
  if git -C "$REPO" branch -D "$branch" >/dev/null 2>&1; then
    log "deleted local branch $branch"
  else
    log "keeping local branch $branch: git branch -D failed"
  fi
}

record_successor() {
  local pr=$1 head_ref=$2 numbers out rows cnum chead
  list_query open --base "$head_ref"
  if (( LIST_COUNT > 1 )); then
    numbers=$(jq -r 'map("#" + (.number | tostring)) | join(", ")' <<<"$LIST_JSON")
    finish_stopped "$pr" "ambiguous stack: multiple open PRs ($numbers) target $head_ref"
  elif (( LIST_COUNT == 1 )); then
    SUCCESSOR_PR=$(jq -r '.[0].number' <<<"$LIST_JSON")
    SUCCESSOR_HEAD_REF=$(jq -r '.[0].headRefName // empty' <<<"$LIST_JSON")
    return 0
  fi
  if [[ -n $SUCCESSOR_PR ]]; then
    return 0
  fi

  # A closed PR can still sit between this PR and an open PR stacked on it.
  if out=$(gh pr list -R "$GH_REPO" --state closed --base "$head_ref" --json number,headRefName,baseRefName 2>/dev/null) \
    && jq -e 'type == "array"' >/dev/null 2>&1 <<<"$out"; then
    rows=$(jq -r '.[] | [(.number | tostring), (.headRefName // "")] | @tsv' <<<"$out")
    while IFS=$'\t' read -r cnum chead; do
      [[ -n $cnum && -n $chead ]] || continue
      list_query open --base "$chead"
      if (( LIST_COUNT > 0 )); then
        SUCCESSOR_PR=$cnum
        SUCCESSOR_HEAD_REF=$chead
        return 0
      fi
    done <<<"$rows"
  fi
  SUCCESSOR_HEAD_REF=""
}

handle_pr() {
  local pr=$1 after_sha=${2:-}
  local pr_json state draft head_sha head_ref base_ref mergeable merge_state is_cross
  local merge_requested=0 high_risk_notified=0 marked_ready=0 waiting_sha="" err lower live_head

  SUCCESSOR_PR=""
  SUCCESSOR_HEAD_REF=""

  while true; do
    if ! pr_json=$(gh pr view "$pr" -R "$GH_REPO" --json state,isDraft,headRefOid,headRefName,baseRefName,mergeable,mergeStateStatus,isCrossRepository 2>/dev/null); then
      die "gh pr view failed for PR #$pr"
    fi
    if ! jq -e 'type == "object"' >/dev/null 2>&1 <<<"$pr_json"; then
      die "gh pr view returned unexpected output for PR #$pr"
    fi
    state=$(jq -r '.state // empty' <<<"$pr_json")
    draft=$(jq -r '.isDraft // false' <<<"$pr_json")
    head_sha=$(jq -r '.headRefOid // empty' <<<"$pr_json")
    head_ref=$(jq -r '.headRefName // empty' <<<"$pr_json")
    base_ref=$(jq -r '.baseRefName // empty' <<<"$pr_json")
    mergeable=$(jq -r '.mergeable // empty' <<<"$pr_json")
    merge_state=$(jq -r '.mergeStateStatus // empty' <<<"$pr_json")
    is_cross=$(jq -r '.isCrossRepository // false' <<<"$pr_json")

    if [[ $state == MERGED ]]; then
      if [[ -z $SUCCESSOR_PR ]]; then
        record_successor "$pr" "$head_ref"
      fi
      MERGED_HEAD_REF=$head_ref
      MERGED_HEAD_SHA=$head_sha
      MERGED_IS_CROSS=$is_cross
      log "PR #$pr is merged"
      return 0
    fi
    if [[ $state == CLOSED ]]; then
      finish_stopped "$pr" "PR closed without merging"
    fi
    if [[ -n $waiting_sha && $head_sha != "$waiting_sha" ]]; then
      undo_ready "$pr" "$marked_ready"
      finish_review "$pr" "head changed from $waiting_sha to $head_sha"
    fi
    if [[ $base_ref != "$DEFAULT_BRANCH" ]]; then
      if base_is_merged_branch "$base_ref"; then
        retarget_pr "$pr" "$base_ref"
        continue
      fi
      finish_stopped "$pr" "base $base_ref is neither $DEFAULT_BRANCH nor a merged PR branch"
    fi
    if [[ $mergeable == CONFLICTING || $merge_state == DIRTY ]]; then
      finish_conflict "$pr" "$after_sha" "conflicts with base $base_ref"
    fi
    if [[ $mergeable == UNKNOWN ]]; then
      log_wait "mergeability for PR #$pr is UNKNOWN; re-reading"
      sleep_short
      continue
    fi

    check_verdict "$pr" "$head_sha"
    if [[ $VERDICT == CHANGES_REQUESTED ]]; then
      finish_stopped "$pr" "ragnar-cr verdict CHANGES_REQUESTED"
    fi

    if [[ $VERDICT_RISK == HIGH-RISK ]]; then
      if (( high_risk_notified == 0 )); then
        notify_high_risk "$pr"
        high_risk_notified=1
        waiting_sha=$head_sha
      fi
      record_successor "$pr" "$head_ref"
    fi

    check_ci "$pr"
    case $CI_STATUS in
      fail)
        finish_stopped "$pr" "CI checks failing"
        ;;
      pending)
        log_wait "CI checks pending for PR #$pr; waiting"
        sleep_poll
        continue
        ;;
    esac

    if [[ $VERDICT_RISK == HIGH-RISK ]]; then
      log_wait "PR #$pr is HIGH-RISK; waiting for the user to merge it"
      sleep_poll
      continue
    fi

    if (( merge_requested == 0 )) && [[ $merge_state == BEHIND ]]; then
      finish_update "$pr" "PR is behind base $DEFAULT_BRANCH"
    fi

    if [[ $draft == true ]]; then
      log "marking PR #$pr ready for review"
      if ! err=$(gh pr ready "$pr" -R "$GH_REPO" 2>&1); then
        finish_stopped "$pr" "could not mark ready: ${err//$'\n'/ }"
      fi
      marked_ready=1
      waiting_sha=$head_sha
      continue
    fi

    if (( merge_requested == 1 )); then
      log_wait "waiting for PR #$pr to merge"
      sleep_poll
      continue
    fi

    if [[ -z $MERGE_METHOD_FLAG ]]; then
      finish_stopped "$pr" "no merge method is allowed for this repository"
    fi

    case $merge_state in
      BEHIND)
        finish_update "$pr" "PR is behind base $DEFAULT_BRANCH"
        ;;
      CLEAN|UNSTABLE|HAS_HOOKS)
        record_successor "$pr" "$head_ref"
        log "merging PR #$pr ($MERGE_METHOD_FLAG, head $head_sha)"
        if ! err=$(gh pr merge "$pr" -R "$GH_REPO" "$MERGE_METHOD_FLAG" --match-head-commit "$head_sha" 2>&1); then
          lower=$(printf '%s' "$err" | tr 'A-Z' 'a-z')
          if [[ $lower == *"head branch was modified"* || $lower == *"head branch has changed"* || $lower == *"match-head-commit"* || $lower == *"requested commit"* || $lower == *"head commit"* || $lower == *"commit does not match"* ]]; then
            undo_ready "$pr" "$marked_ready"
            finish_review "$pr" "head moved during merge: ${err//$'\n'/ }"
          fi
          if live_head=$(gh pr view "$pr" -R "$GH_REPO" --json headRefOid 2>/dev/null); then
            live_head=$(jq -r '.headRefOid // empty' <<<"$live_head" 2>/dev/null || true)
            if [[ -n $live_head && $live_head != "$head_sha" ]]; then
              undo_ready "$pr" "$marked_ready"
              finish_review "$pr" "head changed from $head_sha to $live_head during merge"
            fi
          fi
          finish_stopped "$pr" "merge command failed: ${err//$'\n'/ }"
        fi
        merge_requested=1
        waiting_sha=$head_sha
        continue
        ;;
      BLOCKED)
        log_wait "PR #$pr is BLOCKED; waiting"
        sleep_poll
        continue
        ;;
      *)
        log_wait "PR #$pr merge state is $merge_state; waiting"
        sleep_poll
        continue
        ;;
    esac
  done
}

advance_after_merge() {
  local merged_pr=$1 head_ref=$2 head_sha=$3 is_cross=$4
  local next=$SUCCESSOR_PR succ_json succ_state succ_base succ_head
  if ! git -C "$REPO" fetch --prune >/dev/null 2>&1; then
    log "warning: git fetch --prune failed"
  fi
  cleanup_local_branch "$head_ref" "$head_sha" "$is_cross"

  if [[ -n $next ]]; then
    if succ_json=$(gh pr view "$next" -R "$GH_REPO" --json number,state,headRefName,baseRefName 2>/dev/null) && jq -e 'type == "object"' >/dev/null 2>&1 <<<"$succ_json"; then
      succ_state=$(jq -r '.state // empty' <<<"$succ_json")
      succ_base=$(jq -r '.baseRefName // empty' <<<"$succ_json")
      succ_head=$(jq -r '.headRefName // empty' <<<"$succ_json")
      if [[ $succ_state == OPEN ]]; then
        if [[ $succ_base != "$DEFAULT_BRANCH" ]]; then
          if [[ $succ_base == "$head_ref" ]] || base_is_merged_branch "$succ_base"; then
            retarget_pr "$next" "$succ_base"
          else
            finish_stopped "$next" "base $succ_base is neither $DEFAULT_BRANCH nor a merged PR branch"
          fi
        fi
        NEXT_PR=$next
        return 0
      fi
      succ_head=${succ_head:-$SUCCESSOR_HEAD_REF}
      if [[ -n $succ_head ]]; then
        list_query open --base "$succ_head"
        if (( LIST_COUNT > 0 )); then
          finish_stopped "$next" "successor PR is $succ_state but open PRs stack on it"
        fi
      fi
      finish_done "successor PR #$next is $succ_state and no open PRs stack on it"
    fi

    # Successor is no longer readable: treat it as gone.
    succ_head=$SUCCESSOR_HEAD_REF
    if [[ -n $succ_head ]]; then
      list_query open --base "$succ_head"
      if (( LIST_COUNT > 0 )); then
        finish_stopped "$next" "successor PR is gone but open PRs stack on it"
      fi
    fi
    finish_done "successor PR #$next is gone and no open PRs stack on it"
  fi

  # No successor was recorded before the merge; check whether one exists now.
  list_query open --base "$head_ref"
  if (( LIST_COUNT > 1 )); then
    finish_stopped "$merged_pr" "ambiguous stack: multiple open PRs target $head_ref"
  elif (( LIST_COUNT == 1 )); then
    next=$(jq -r '.[0].number' <<<"$LIST_JSON")
    succ_base=$(jq -r '.[0].baseRefName // empty' <<<"$LIST_JSON")
    if [[ $succ_base != "$DEFAULT_BRANCH" ]]; then
      if [[ $succ_base == "$head_ref" ]] || base_is_merged_branch "$succ_base"; then
        retarget_pr "$next" "$succ_base"
      else
        finish_stopped "$next" "base $succ_base is neither $DEFAULT_BRANCH nor a merged PR branch"
      fi
    fi
    NEXT_PR=$next
    return 0
  fi
  finish_done "no open PRs remain in the stack"
}

main() {
  if (( $# < 1 || $# > 2 )); then
    usage
    die "expected <pr-number-or-url> [<path-to-repo>]"
  fi

  require_cmd gh
  require_cmd jq
  require_cmd git

  if [[ ! $POLL_SECONDS =~ ^[0-9]+$ ]]; then
    die "MERGE_TRAIN_POLL_SECONDS must be a non-negative integer"
  fi
  POLL_SECONDS=$((10#$POLL_SECONDS))

  local repo_arg repo_root given_pr bottom bottom_info bottom_base current after_sha=""
  if ! parse_pr_arg "$1"; then
    die "invalid PR argument: $1"
  fi
  given_pr=$PARSED_PR
  repo_arg=${2:-$PWD}
  if ! repo_root=$(git -C "$repo_arg" rev-parse --show-toplevel 2>/dev/null); then
    die "not a git repository: $repo_arg"
  fi
  REPO=$repo_root
  cd "$REPO"

  load_repo_config

  if [[ -n $PARSED_SLUG ]]; then
    if [[ $(printf '%s' "$PARSED_SLUG" | tr 'A-Z' 'a-z') != $(printf '%s' "$CHECKOUT_SLUG" | tr 'A-Z' 'a-z') ]]; then
      die "PR URL repository $PARSED_SLUG does not match checkout repository $CHECKOUT_SLUG"
    fi
  fi
  REPO_SLUG=$CHECKOUT_SLUG
  if [[ -n $PARSED_HOST && $(printf '%s' "$PARSED_HOST" | tr 'A-Z' 'a-z') != github.com ]]; then
    GH_REPO="$PARSED_HOST/$CHECKOUT_SLUG"
  else
    GH_REPO="$CHECKOUT_SLUG"
  fi

  resolve_bottom "$given_pr"
  bottom=$BOTTOM_PR
  if ! bottom_info=$(gh pr view "$bottom" -R "$GH_REPO" --json baseRefName 2>/dev/null); then
    die "gh pr view failed for PR #$bottom"
  fi
  bottom_base=$(jq -r '.baseRefName // empty' <<<"$bottom_info")
  if [[ $bottom_base != "$DEFAULT_BRANCH" ]]; then
    if base_is_merged_branch "$bottom_base"; then
      retarget_pr "$bottom" "$bottom_base"
    else
      finish_stopped "$bottom" "base $bottom_base is neither $DEFAULT_BRANCH nor a merged PR branch"
    fi
  fi

  current=$bottom
  while true; do
    handle_pr "$current" "$after_sha"
    advance_after_merge "$current" "$MERGED_HEAD_REF" "$MERGED_HEAD_SHA" "$MERGED_IS_CROSS"
    after_sha=$MERGED_HEAD_SHA
    current=$NEXT_PR
  done
}

main "$@"

#!/usr/bin/env bash
# Commit generated files to main without bypassing branch protection.
#
# main requires the "pytest" check, so a bot commit pushed straight to main is
# rejected (GH006). This pushes the commit to a temporary branch, runs the test
# workflow on it, and fast-forwards main to that same commit once it passes.
# (Pushes made with GITHUB_TOKEN don't start workflows; workflow_dispatch does.)
#
# Usage: commit_and_push.sh "<message>" <pathspec>...
# Needs: GH_TOKEN, and permissions contents:write, actions:write, checks:read.
set -euo pipefail

message=$1
shift
poll=${POLL_SECONDS:-10}
tries=${POLL_TRIES:-60}

for spec in "$@"; do
  # A pathspec that matches nothing is normal (no new data), not an error.
  if [ -n "$(git ls-files --cached --others --exclude-standard -- "$spec")" ]; then
    git add -A -- "$spec"
  fi
done
if git diff --cached --quiet; then
  echo "Nothing to commit."
  exit 0
fi

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git commit -m "$message"

branch="bot/data-${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT:-1}-${GITHUB_JOB:-job}"
trap 'git push -q origin --delete "$branch" || true' EXIT

for attempt in 1 2 3; do
  git fetch -q origin main
  git rebase --autostash FETCH_HEAD
  sha=$(git rev-parse HEAD)
  git push -q --force origin "HEAD:refs/heads/$branch"
  gh workflow run test.yml --ref "$branch"

  result=""
  for _ in $(seq "$tries"); do
    result=$(gh api "repos/$GITHUB_REPOSITORY/commits/$sha/check-runs?check_name=pytest" \
      --jq '.check_runs[0].conclusion // ""')
    [ -n "$result" ] && break
    sleep "$poll"
  done
  if [ "$result" != "success" ]; then
    echo "::error::pytest on $sha: ${result:-no result in time}; main was not updated."
    exit 1
  fi

  if git push origin "HEAD:refs/heads/main"; then
    exit 0
  fi
  echo "Push to main was rejected (attempt $attempt); rebasing and testing again."
done
echo "::error::Could not update main after 3 attempts."
exit 1

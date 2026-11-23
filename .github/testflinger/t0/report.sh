#!/bin/bash
# Set the resolute-t0 commit status from <dir>/summary.json and add <dir>/report.md to the job summary; for a /test-t0
# comment, also post the report on the PR, or update the earlier one. Fails unless the state is success.
# usage: report.sh <dir>, with CTX from resolve.sh.
set -uo pipefail
dir=$1
ref=$(jq -r .ref <<< "$CTX")
pr=$(jq -r .pr <<< "$CTX")
state=error
desc="resolute-t0 did not finish (cancelled or timed out)"
report=$desc
if [ -f "$dir/summary.json" ]; then
    state=$(jq -r .state "$dir/summary.json")
    desc=$(jq -r .description "$dir/summary.json")
fi
if [ -f "$dir/report.md" ]; then
    report=$(cat "$dir/report.md")
    printf '%s\n' "$report" >> "$GITHUB_STEP_SUMMARY"
fi
gh api -X POST "repos/$REPO/statuses/$ref" -f state="$state" -f context=resolute-t0 \
    -f target_url="$RUN_URL" -f description="${desc:0:140}" >/dev/null
if [ -n "$pr" ]; then
    body="<!-- resolute-t0 -->"$'\n'"$report"$'\n\n'"[Workflow run]($RUN_URL)"
    cid=$(gh api "repos/$REPO/issues/$pr/comments" --paginate \
        --jq '.[] | select(.user.login == "github-actions[bot]" and (.body | startswith("<!-- resolute-t0 -->"))) | .id' | tail -1)
    if [ -n "$cid" ]; then
        gh api -X PATCH "repos/$REPO/issues/comments/$cid" -f body="${body:0:65000}" >/dev/null
    else
        gh api -X POST "repos/$REPO/issues/$pr/comments" -f body="${body:0:65000}" >/dev/null
    fi
fi
if [ "$state" != success ]; then
    exit 1
fi

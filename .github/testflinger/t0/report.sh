#!/bin/bash
# Set the resolute-t0 commit status from <dir>/summary.json and add <dir>/report.md to the job summary; for a /test-t0
# comment, also post the report on the PR, or update the earlier one. Fails unless the state is success.
# usage: report.sh <dir>, with CTX from resolve.sh.
set -euo pipefail
dir=$1
ref=$(jq -r .ref <<< "$CTX")
pr=$(jq -r .pr <<< "$CTX")
STATUS_CONTEXT=$(jq -er .context <<< "$CTX")
state=error
desc=$(jq -r .error <<< "$CTX")
desc=${desc:-"$STATUS_CONTEXT did not finish or returned an invalid result"}
report=$desc
if [ -f "$dir/summary.json" ] && jq -e --argjson t "$CTX" --arg job "$TEST_RESULT" '
    (.description | type == "string") and (.state == "failure" or .state == "error" or
    (.state == "success" and $job == "success" and $t.error == "" and .meta.arch == $t.arch and
     .meta.scope == $t.scope and .meta.artifact_id == $t.art))' "$dir/summary.json" >/dev/null; then
    state=$(jq -r .state "$dir/summary.json")
    desc=$(jq -r .description "$dir/summary.json")
    report=$(cat "$dir/report.md" 2>/dev/null || echo "$desc")
fi
printf '%s\n' "$report" >> "$GITHUB_STEP_SUMMARY"
gh api -X POST "repos/$REPO/statuses/$ref" -f state="$state" -f context="$STATUS_CONTEXT" \
    -f target_url="$RUN_URL" -f description="${desc:0:140}" >/dev/null
if [ -n "$pr" ]; then
    marker="<!-- $STATUS_CONTEXT -->"
    body="$marker"$'\n'"### $STATUS_CONTEXT"$'\n'"$report"$'\n\n'"[Workflow run]($RUN_URL)"
    cid=$(gh api "repos/$REPO/issues/$pr/comments" --paginate \
        | jq -r --arg marker "$marker" '.[] | select(.user.login == "github-actions[bot]" and (.body | startswith($marker))) | .id' | tail -1)
    if [ -n "$cid" ]; then
        gh api -X PATCH "repos/$REPO/issues/comments/$cid" -f body="${body:0:65000}" >/dev/null
    else
        gh api -X POST "repos/$REPO/issues/$pr/comments" -f body="${body:0:65000}" >/dev/null
    fi
fi
if [ "$state" != success ]; then
    exit 1
fi

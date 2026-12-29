#!/bin/bash
# Pick the resolute-build run to test from the triggering event and mark its commit pending.
# Step outputs: sha12, and ctx, a JSON object with run_id, sha, sha12, ref, scope, pr, art and art_digest.
# ref is the commit that gets the status and supplies known-failures.yaml. No outputs when there is nothing to test.
set -euo pipefail
pr="" ref="" scope=full run_id=""

event() {
    jq -r "$1 // empty" "$GITHUB_EVENT_PATH"
}

latest_push_build() {
    gh api "repos/$REPO/actions/workflows/resolute-build.yml/runs?branch=202605_resolute&event=push&status=success&per_page=1" \
        --jq '.workflow_runs[0].id // empty'
}

nothing_to_test() {
    if [ -n "$pr" ]; then
        gh api -X POST "repos/$REPO/issues/$pr/comments" -f body="resolute-t0: $1" >/dev/null
    fi
    echo "$1"
    exit 0
}

case "$GITHUB_EVENT_NAME" in
    workflow_run)
        built=$(jq -r '.workflow_run | .conclusion == "success" and .event == "push"
            and (.head_branch == "202605_resolute" or (.head_branch | startswith("v")))' "$GITHUB_EVENT_PATH")
        if [ "$built" != true ]; then
            nothing_to_test "not a successful push or tag build; nothing to test"
        fi
        run_id=$(event .workflow_run.id) ;;
    schedule)
        run_id=$(latest_push_build) ;;
    workflow_dispatch)
        run_id=$(event .inputs.run_id)
        if [ -z "$run_id" ]; then
            run_id=$(latest_push_build)
        fi
        scope=$(jq -r '.inputs.scope // "full"' "$GITHUB_EVENT_PATH") ;;
    push)
        ref=$GITHUB_SHA
        case "$GITHUB_REF_NAME" in
            ci-workflow/t0-full-*) scope=full ;;
            *) scope=smoke ;;
        esac
        case "$GITHUB_REF_NAME" in
            *-run[0-9]*) run_id=${GITHUB_REF_NAME##*-run} ;;
            *) run_id=$(latest_push_build) ;;
        esac ;;
    issue_comment)
        if [ -z "$(event .issue.pull_request.url)" ]; then
            nothing_to_test "a comment on an issue, not a pull request; nothing to test"
        fi
        commenter=$(event .comment.user.login)
        if ! perm=$(gh api "repos/$REPO/collaborators/$commenter/permission" --jq .permission 2>/dev/null); then
            perm=none
        fi
        case "$perm" in
            admin|maintain|write) ;;
            *) nothing_to_test "$commenter has $perm permission; ignoring the comment" ;;
        esac
        gh api -X POST "repos/$REPO/issues/comments/$(event .comment.id)/reactions" -f content=eyes >/dev/null
        pr=$(event .issue.number)
        case "$(jq -r '.comment.body | split("\n")[0]' "$GITHUB_EVENT_PATH")" in
            *smoke*) scope=smoke ;;
        esac
        head=$(gh api "repos/$REPO/pulls/$pr" --jq .head.sha)
        for pin in .github/testflinger/t0/config/amd64/{docker-sonic-mgmt,docker-ptf}.ref; do
            candidate=$(gh api "repos/$REPO/contents/$pin?ref=$head" --jq .sha)
            trusted=$(git hash-object "$pin")
            if [ "$candidate" != "$trusted" ]; then
                msg="The PR's $pin differs from the trusted harness. Validate the image change separately; t0 was not started."
                gh api -X POST "repos/$REPO/issues/$pr/comments" -f body="resolute-t0: $msg" >/dev/null
                echo "::error::$msg"
                exit 1
            fi
        done
        run_id=$(gh api "repos/$REPO/actions/workflows/resolute-build.yml/runs?head_sha=$head&status=success&per_page=1" \
            --jq '.workflow_runs[0].id // empty')
        if [ -z "$run_id" ]; then
            nothing_to_test "no successful resolute-build run for \`${head:0:12}\` yet; nothing to test."
        fi ;;
esac
if [ -z "$run_id" ]; then
    nothing_to_test "no build to test"
fi

sha=$(gh api "repos/$REPO/actions/runs/$run_id" --jq .head_sha)
artifact=$(gh api "repos/$REPO/actions/runs/$run_id/artifacts" \
    --jq '[.artifacts[] | select(.name == "sonic-vs-img" and (.expired | not))][0] // empty | "\(.id) \(.digest)"')
if [ -z "$artifact" ]; then
    nothing_to_test "build run $run_id has no unexpired sonic-vs-img artifact; nothing to test."
fi
read -r art art_digest <<< "$artifact"
ref=${ref:-$sha}
ctx=$(jq -cn --arg run_id "$run_id" --arg sha "$sha" --arg sha12 "${sha:0:12}" --arg ref "$ref" --arg scope "$scope" \
    --arg pr "$pr" --arg art "$art" --arg art_digest "$art_digest" '$ARGS.named')
{
    echo "sha12=${sha:0:12}"
    echo "ctx=$ctx"
} >> "$GITHUB_OUTPUT"
gh api -X POST "repos/$REPO/statuses/$ref" -f state=pending -f context=resolute-t0 \
    -f target_url="$RUN_URL" -f description="t0 ($scope) on Testflinger: running" >/dev/null

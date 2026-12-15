#!/bin/bash
# Pick the resolute-build run to test from the triggering event and mark its commit pending.
# Step outputs: sha12, matrix, and arm64_run_id/arm64_sha/arm64_mgmt_tag/arm64_ptf_tag when GHCR misses.
# ref is the commit that gets the status and supplies known-failures.yaml. No outputs when there is nothing to test.
set -euo pipefail
T0=$(dirname "$(readlink -f "$0")")
pr="" ref="" scope=full arch=all run_id=""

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
        scope=$(jq -r '.inputs.scope // "full"' "$GITHUB_EVENT_PATH")
        arch=$(jq -r '.inputs.arch // "all"' "$GITHUB_EVENT_PATH") ;;
    push)
        ref=$GITHUB_SHA
        case "$GITHUB_REF_NAME" in
            ci-workflow/t0-full-*) scope=full ;;
            *) scope=smoke ;;
        esac
        case "$GITHUB_REF_NAME" in
            *arm64*) arch=arm64 ;;
            *amd64*) arch=amd64 ;;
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
        first_line=$(jq -r '.comment.body | split("\n")[0]' "$GITHUB_EVENT_PATH")
        case "$first_line" in
            *smoke*) scope=smoke ;;
        esac
        case "$first_line" in
            *arm64*) arch=arm64 ;;
            *amd64*) arch=amd64 ;;
        esac
        head=$(gh api "repos/$REPO/pulls/$pr" --jq .head.sha)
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
ref=${ref:-$sha}
artifacts_json=$(gh api "repos/$REPO/actions/runs/$run_id/artifacts")
arches=(amd64 arm64)
if [ "$arch" != all ]; then
    arches=("$arch")
fi
targets="[]"
arm64_run_id="" arm64_sha="" arm64_mgmt_tag="" arm64_ptf_tag=""
for a in "${arches[@]}"; do
    case "$a" in
        amd64) art_name=sonic-vs-img; ctx_name=resolute-t0 ;;
        arm64) art_name=sonic-vs-arm64-bin; ctx_name=resolute-t0-arm64 ;;
        *) nothing_to_test "unknown arch: $a" ;;
    esac
    artifact=$(jq -r --arg n "$art_name" '[.artifacts[] | select(.name == $n and (.expired | not))][0] // empty | "\(.id) \(.digest)"' <<< "$artifacts_json")
    if [ -z "$artifact" ]; then
        continue
    fi
    read -r art art_digest <<< "$artifact"
    mgmt_tag="" ptf_tag=""
    if [ "$a" = arm64 ]; then
        tags=$(bash "$T0/build-arm64-images.sh" tags "$REPO" "$sha")
        read -r mgmt_tag ptf_tag <<< "$tags"
        missing=$(bash "$T0/build-arm64-images.sh" missing "$REPO" "$mgmt_tag" "$ptf_tag")
        read -r need_mgmt need_ptf <<< "$missing"
        if [ "$need_mgmt" = true ]; then
            deps=$(jq -r '[.artifacts[] | select(.name == "sonic-t0-arm64-deps" and (.expired | not))][0].id // empty' <<< "$artifacts_json")
            if [ -z "$deps" ]; then
                continue
            fi
            arm64_mgmt_tag=$mgmt_tag
        fi
        if [ "$need_ptf" = true ]; then
            arm64_ptf_tag=$ptf_tag
        fi
        if [ "$need_mgmt" = true ] || [ "$need_ptf" = true ]; then
            arm64_run_id=$run_id
            arm64_sha=$sha
        fi
    fi
    entry=$(jq -cn --arg arch "$a" --arg run_id "$run_id" --arg sha "$sha" --arg sha12 "${sha:0:12}" --arg ref "$ref" \
        --arg scope "$scope" --arg pr "$pr" --arg art "$art" --arg art_digest "$art_digest" \
        --arg mgmt_tag "$mgmt_tag" --arg ptf_tag "$ptf_tag" '$ARGS.named')
    targets=$(jq -cn --argjson arr "$targets" --argjson e "$entry" '$arr + [$e]')
    gh api -X POST "repos/$REPO/statuses/$ref" -f state=pending -f context="$ctx_name" \
        -f target_url="$RUN_URL" -f description="t0 ($a, $scope) on Testflinger: running" >/dev/null
done
if [ "$targets" = "[]" ]; then
    nothing_to_test "build run $run_id has no unexpired sonic-vs artifact for arch=$arch; nothing to test."
fi
{
    echo "sha12=${sha:0:12}"
    echo "matrix=$targets"
    echo "arm64_run_id=$arm64_run_id"
    echo "arm64_sha=$arm64_sha"
    echo "arm64_mgmt_tag=$arm64_mgmt_tag"
    echo "arm64_ptf_tag=$arm64_ptf_tag"
} >> "$GITHUB_OUTPUT"

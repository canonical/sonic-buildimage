#!/bin/bash
# Resolve the triggering event once, so both architectures test the same build.
set -euo pipefail
pr="" ref="" scope=full run_id="" arch=amd64
if [[ ${ARM64_T0:-} == true ]]; then arch=both; fi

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
    exit "${2:-0}"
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
        arch=$(jq -r '.inputs.arch // "amd64"' "$GITHUB_EVENT_PATH")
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
        read -r command first second extra < <(jq -r '.comment.body | split("\n")[0] | rtrimstr("\r")' "$GITHUB_EVENT_PATH")
        if [[ $command != /test-t0 || -n $extra ]]; then
            nothing_to_test "invalid t0 command"
        fi
        for word in "$first" "$second"; do
            case $word in
                '') ;;
                full|smoke) scope=$word ;;
                amd64|arm64|both) arch=$word ;;
                *) nothing_to_test "usage: /test-t0 [full|smoke] [amd64|arm64|both]" ;;
            esac
        done
        head=$(gh api "repos/$REPO/pulls/$pr" --jq .head.sha) || nothing_to_test "cannot read PR #$pr head" 1
        run_id=$(gh api "repos/$REPO/actions/workflows/resolute-build.yml/runs?event=pull_request&head_sha=$head&status=success&per_page=1" \
            --jq '.workflow_runs[0].id // empty') || nothing_to_test "cannot list PR builds" 1
        if [ -z "$run_id" ]; then
            nothing_to_test "no successful resolute-build PR run for \`${head:0:12}\` yet; nothing to test."
        fi ;;
esac
if [ -z "$run_id" ]; then
    nothing_to_test "no build to test"
fi

if [[ ! $run_id =~ ^[0-9]+$ || ! $scope =~ ^(smoke|full)$ || ! $arch =~ ^(amd64|arm64|both)$ ]]; then
    nothing_to_test "invalid build run ID, scope or architecture" 1
fi
run=$(gh api "repos/$REPO/actions/runs/$run_id") || nothing_to_test "cannot read build run $run_id" 1
sha=$(jq -er 'select(.path == ".github/workflows/resolute-build.yml" and .conclusion == "success") | .head_sha' <<< "$run") ||
    nothing_to_test "run $run_id is not a successful resolute-build run" 1
event_name=$(jq -er .event <<< "$run")
if [[ -n $pr && ( $event_name != pull_request || $sha != "$head" ) ]]; then
    nothing_to_test "run $run_id is not a PR build for \`${head:0:12}\`" 1
fi
artifacts=$(gh api "repos/$REPO/actions/runs/$run_id/artifacts?per_page=100" --jq '[.artifacts[] | select(.expired == false)]') ||
    nothing_to_test "cannot list artifacts for build $run_id" 1
if [[ $event_name == workflow_dispatch ]]; then
    sha=$(jq -er '[.[].name | capture("^sonic-vs-revision-(?<sha>[0-9a-f]{40})$").sha]
        | select(length == 1) | .[0]' <<< "$artifacts") ||
        nothing_to_test "manual build $run_id needs exactly one unexpired VS revision marker" 1
fi
if [[ ! $sha =~ ^[0-9a-f]{40}$ ]]; then
    nothing_to_test "cannot identify a unique VS revision for build $run_id" 1
fi
ref=${ref:-$sha}

check_pins() {
    local name pin candidate
    for name in "$@"; do
        pin="$T0/config/$arch/$name.ref"
        if [[ ! -s $pin || ! $(cat "$pin") =~ ^[a-zA-Z0-9./:_-]+/${name/ceos/sonic-ceos}@sha256:[0-9a-f]{64}$ ]]; then
            return 1
        fi
        if [[ -n $pr || $event_name == pull_request ]]; then
            if ! candidate=$(gh api "repos/$REPO/contents/$pin?ref=$sha" --jq .sha); then
                return 1
            fi
            if [[ $candidate != "$(git hash-object "$pin")" ]]; then
                return 1
            fi
        fi
    done
}

arches=${arch/both/amd64 arm64}
for arch in $arches; do
    status_context=resolute-t0 image=sonic-vs-img
    pins=(docker-sonic-mgmt docker-ptf)
    if [[ $arch == arm64 ]]; then
        status_context+=-arm64 image=sonic-vs-arm64-img
        pins+=(ceos)
    fi
    error= art= art_digest=
    if ! check_pins "${pins[@]}"; then
        error="$arch: missing, invalid or changed tool pins; t0 was not started"
    elif ! read -r art art_digest < <(jq -r --arg image "$image" '
        map(select(.name == $image)) | select(length == 1) | .[0] | "\(.id) \(.digest)"' <<< "$artifacts"); then
        error="Build $run_id needs exactly one unexpired $image artifact"
    elif [[ ! $art =~ ^[0-9]+$ || ! $art_digest =~ ^sha256:[0-9a-f]{64}$ ]]; then
        error="Build $run_id has an invalid $image artifact ID or digest"
    elif ! gh api -X POST "repos/$REPO/statuses/$ref" -f state=pending -f context="$status_context" \
        -f target_url="$RUN_URL" -f description="t0 ($arch, $scope) on Testflinger: running" >/dev/null; then
        error="Could not mark $status_context pending"
    fi
    ctx=$(jq -cn --arg run_id "$run_id" --arg sha "$sha" --arg sha12 "${sha:0:12}" --arg ref "$ref" --arg scope "$scope" \
        --arg arch "$arch" --arg context "$status_context" --arg group "$status_context-${sha:0:12}" --arg event "$event_name" \
        --arg pr "$pr" --arg error "$error" --arg art "$art" --arg art_digest "$art_digest" '$ARGS.named')
    echo "$arch=$ctx" >> "$GITHUB_OUTPUT"
done

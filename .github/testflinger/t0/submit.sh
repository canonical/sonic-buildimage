#!/bin/bash
# Submit the job and return once its test phase starts; setup or provisioning that fails or overruns is retried.
# The job id goes to GITHUB_ENV as JOB_ID.
set -u
job=$1 limit=$((${PROVISION_LIMIT:-25} * 60)) retries=${RETRIES:-2} poll=${POLL:-30}
id=""
on_signal() {
    if [ -n "$id" ]; then
        testflinger cancel "$id"
    fi
    exit 130
}
trap on_signal INT TERM
for attempt in $(seq 0 "$retries"); do
    if ! id=$(testflinger submit --quiet "$job"); then
        exit 1
    fi
    echo "JOB_ID=$id" > "$GITHUB_ENV"
    echo "::notice::Testflinger job $id (attempt $((attempt + 1)) of $((retries + 1)))"
    since=""
    while :; do
        if ! state=$(testflinger status "$id"); then
            state=""
        fi
        case "$state" in
            provision)
                since=${since:-$SECONDS}
                if [ $((SECONDS - since)) -ge "$limit" ]; then
                    echo "::warning::$id has been provisioning for over $((limit / 60)) minutes; cancelling it"
                    break
                fi ;;
            test|allocate|allocated|reserve|cleanup|complete|completed|cancelled) break ;;
            # Anything else is still on its way to provisioning, e.g. "running": an agent has taken the job.
            *) ;;
        esac
        sleep "$poll"
    done
    if [ "$state" = test ]; then
        exit 0
    fi
    if testflinger results "$id" | jq -e '.setup_status == 0 and .provision_status == 0' >/dev/null; then
        exit 0
    fi
    echo "::error::$id did not get through setup and provisioning ($state)"
    testflinger cancel "$id" >/dev/null 2>&1 || true
done
exit 1

#!/bin/bash
# Cancel the Testflinger job unless it has finished, and remove this run's token from Testflinger.
set -u
if [ -n "${JOB_ID:-}" ]; then
    case "$(testflinger status "$JOB_ID" 2>/dev/null)" in
        complete|completed|cancelled) ;;
        *) testflinger cancel "$JOB_ID" ;;
    esac
fi
testflinger secret delete "$SECRET" || true

# Baseline on vs

| path | collect | runtime check |
|---|---|---|
| hostcmds | ok | all checks passed |
| restart | ok | all checks passed |
| reload | ok | all checks passed |
| cold | ok | all checks passed |
| warm | ok | 4 check(s) FAILED |

Notes (2026-11-30): warm FAIL at baseline, same as batch 1 (swss/orchagent, snmp, sflow not running after warm-reboot); no 2A image changed yet. Excluded from acceptance; the four 2A containers' own warm traces are kept. Recovered by a cold reboot.

# Baseline on dut2

| path | collect | runtime check |
|---|---|---|
| hostcmds | ok | all checks passed |
| restart | ok | no result |
| reload | ok | no result |
| cold | ok | all checks passed |
| warm | ok | no result |

Notes (2026-11-30):
- restart, reload, warm "no result": the runtime-check ssh session was dropped by the switch (no output came back); restart/reload were rechecked by the later cold check (all checks passed).
- warm: FAIL at baseline. After `warm-reboot -v` (with NAT, sFlow and a MACsec profile enabled) orchagent aborts on "Failed to notify syncd INIT_VIEW", swss hits start-limit, sflow and snmp stay down. No 2A image was changed yet. Excluded from 2A acceptance like the VS warm path in batch 1; recovered with `config reload -y`.
- reload: the dut2 trace caught almost nothing for teamd, macsec and sflow (0 lines); the VS reload trace and both cold traces cover the same start-up path.
- After the warm failure, `config reload -y` did not bring swss back (start-limit); a cold `reboot` did.

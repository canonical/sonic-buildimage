# Asterfusion CX204Y-48GT-M-S (SONiC Ubuntu 26.04 Rock) 50-Port IPv4 L3 Hardware Snake Test Report

- **Test dates:** 2026-12-24 to 2026-12-26
- **Device Under Test (DUT):** Asterfusion CX204Y-48GT-M-S (`arm64-asterfusion_cx204y_48gt_d-r0`, HwSKU `CX204Y-48GT-M-S`, Marvell Prestera AC5X `98DX3510` ASIC, 48× 1G RJ45 + 4× 25G SFP28, model `GESP1U-M2-4Y48GT-HPW0-F1AC100`, S/N `F02466BC397`)
- **DUT Software:** `SONiC.feat_resolute-cx204y-24gt.0-15c16b6d8` (Ubuntu 26.04 Resolute Rock variant, Linux `7.0.0-1002-sonic`, official Marvell SAI `1.17.1-13`, signed board ASK XML with hardware queue drop/watermark counters enabled, `x204y_cpld` platform driver exposing `hwmon1/temp1_input`)
- **Traffic Generator:** Novarq Tactical 1000 v3 (Microchip LAN9696 ASIC, Ubuntu 24.04 Noble, Linux `7.4.0-rc6-next-20261209-tac1-afi`, hardware AFI fast-injection engine `mchp_afi`, static aarch64 `afi` tool)
- **Figures & Chart Generator:** [data/2026-12-26-cx204y-l3-snake-test/](data/2026-12-26-cx204y-l3-snake-test/)
- **Companion L2 Test Report:** [2026-12-16-cx204y-52port-snake-test-report-en.md](2026-12-16-cx204y-52port-snake-test-report-en.md)
- **Chinese Version:** [2026-12-26-cx204y-50port-l3-snake-test-report-zh.md](2026-12-26-cx204y-50port-l3-snake-test-report-zh.md)

---

## 0. Executive Summary

Reusing the exact physical cabling of the 50-port L2 snake (24× 1G RJ45 patch loops covering all 48 copper ports + 2× 10G SFP+ DACs on `Ethernet51`/`Ethernet50`), the Asterfusion CX204Y-48GT-M-S running Ubuntu 26.04 Resolute SONiC Rock was configured via a runtime-only overlay with **25 isolated VRFs (`VrfSn00`–`VrfSn24`), 50 `/31` routed interfaces (RIFs, MTU 9216), 50 permanent static neighbors, and 50 ASIC static IPv4 routes**. Driven by the Novarq Tactical 1000 v3 hardware AFI generator, the switch completed wire-level 25-hop IPv4 L3 verification, a 6-trial multi-frame-size hardware line-rate sweep, and a continuous **26-hour 36-minute 13-second** 64 B IPv4 L3 soak with clean post-drain exact single-frame reconciliation across all 50 active ports.

| Test Suite | Covered Ports & Hops | Frame Sizes | Measured Rate (L1 / Dir) | Aggregate L2 Volume | Frames / L3 Hops Verified | Loss / Errors / 50p Mismatches | Peak Q0 Watermark | Verdict |
|---|---|---|---|---:|---:|---:|---:|---|
| **Wire-Level 25-Hop IPv4 Verification** | 50 ports (25 VRFs / 25 hops) | 64 B (IPv4/UDP) | 10.0 Mbps burst + capture | 132.5 KB | 2,070 frames (TTL `64→39`) | **0 / 0 / 0** | 0 B | **PASS** |
| **Full 50-Port Multi-Frame-Size L3 Sweep (AFI)** | `Eth1–48`, `Eth50`, `Eth51` (50 ports / 25 hops) | 64–9,000 B (10 s) + 64 B (60 s) | 999.0 Mbps | **1.150 TB** | **223,767,174 frames** (5.594B hops) | **0 / 0 / 0** | **0–384 B** | **PASS** |
| **Full 50-Port 64 B Continuous L3 Soak (AFI)** | `Eth1–48`, `Eth50`, `Eth51` (50 ports / 25 hops) | 64 B (**26:36:13** continuous) | **999.31 Mbps** | **911.5025 TB** | **284,844,503,663 frames** (**7.121T hops**) | **0 / 0 / 0** | **384 B** | **PASS** |

Key takeaways:

- **Zero IPv4 L3 forwarding penalty (exact parity with L2 line rate):** With all 50 ports active simultaneously at **99.90 Gbps aggregate L1**, 25-hop IPv4 hardware routing matched the 50-port L2 VLAN baseline identically across every frame size — sustaining **74.34 Mpps** AC5X ASIC IPv4 routing decisions at 64 B × 60 s (**148.67 Mpps** 50-port RX+TX / **76.12 Gbps** L2 goodput vs. L2 baseline `74.33 Mpps` / `76.12 Gbps`) and **99.35 Gbps** L2 goodput with native 9,000 B jumbo hardware routing (vs. L2 baseline `99.35 Gbps`).
- **26.6-hour continuous 64 B IPv4 L3 soak passed full post-drain reconciliation:** Stopped cleanly via user `Ctrl-C` after `26:36:13` (`95,773.7 s`, 320 five-minute checkpoints) and drained across all 50 ports, the soak verified **284,844,503,663 frames** (`142,422,252,901` CW + `142,422,250,762` CCW), **7,121,112,591,575 (7.121 trillion)** ASIC IPv4 routing hops, and **911.5025 TB** of 50-port aggregate L2 volume with **0 dropped frames**, **0 per-port unicast mismatches (`exact_mismatches = 0`)** across all 50 ports (including both 88E1780 clock-cascade copper groups `Ethernet9–16` and `Ethernet41–48`), **0 error ports**, **0 Q0 queue drops**, and **0 new CX204Y kernel log lines**.
- **Sub-0.1% shared buffer occupancy with zero tail drops:** With `queue-pass-drop-counter` and `queue-watermark-counter` enabled in the signed board XML, every multi-frame-size sweep trial and the entire 26.6-hour soak recorded **0 Q0 tail drops** and a peak shared buffer watermark of at most **`384 B`** (3 × 128 B cells, `< 0.1%` of the 559 KB per-queue tail-drop threshold, equal to or lower than the L2 baseline's `512 B`).
- **Prestera AC5X alternating router-MAC requirement:** In a single-chassis multi-VRF looped L3 snake, sharing the base switch MAC (`:d7`) across adjacent routed hops produces `SMAC == DMAC == :d7` after egress L3 rewrite, causing Prestera AC5X to drop on hop 2 (`Ethernet2`). Assigning `:d8` (`60:eb:5a:01:92:d8`) to even copper RIFs ensures every RJ45 jumper carries alternating `:d7 ↔ :d8` addresses, cleanly passing all 25 hardware L3 hops with per-hop TTL decrement (`64 → 39`) and IPv4/UDP checksum rewrite.

---

## 1. Test Setup and 50-Port IPv4 L3 Snake Topology

![50-Port IPv4 L3 Snake Topology, 25-VRF Chain, and Alternating RIF MAC Mechanism](data/2026-12-26-cx204y-l3-snake-test/fig1-l3-vrf-topology.svg)

### 1.1 DUT and Traffic Generator Configuration

| Item | DUT (Asterfusion CX204Y-48GT-M-S) | Traffic Generator (Novarq Tactical 1000 v3) |
|---|---|---|
| **ASIC / Platform** | Marvell Prestera AC5X (`98DX3510`, ARM64) | Microchip LAN9696 (single-core Cortex-A53 1 GHz, 2 GB RAM) |
| **OS & Kernel** | SONiC Ubuntu 26.04 Resolute Rock (`15c16b6d8`), Linux `7.0.0-1002-sonic` | Ubuntu 24.04 Noble, Linux `7.4.0-rc6-next-20261209-tac1-afi` |
| **Forwarding & Driver Stack** | Official Marvell SAI `1.17.1-13`; signed board ASK XML (Q0 drop/watermark enabled); `x204y_cpld` driver (`hwmon1/temp1_input`) | `mchp_afi` kernel driver + static `/usr/local/bin/afi` (with 9,000 B jumbo netlink buffer fix) |
| **Active Data Ports** | 48× 1G RJ45 (`Ethernet1–48`) + 2× 10G SFP28 (`Ethernet50`, `Ethernet51`), `MTU 9216`; `Ethernet49`/`52` unused | `sfp1` (`f6:cc:72:66:ba:25`) ↔ `Eth51`, `sfp4` (`e6:08:8d:87:7e:76`) ↔ `Eth50`; standalone (`nomaster`), `10000Mb/s Full`, `autoneg off`, `MTU 9216` |
| **Management Access** | Serial / `Ethernet49` wrapper (`sb.sh`) | Persistent IPv6 on `mgmt` (`valid_lft forever`), key-based SSH + `[::]:18995` control plane |

### 1.2 Runtime 25-VRF / 50-RIF IPv4 Overlay Design

The L3 test preserves the exact physical cabling of the 50-port L2 snake (24× RJ45 copper loops `Eth1↔2`, `Eth3↔4`, …, `Eth47↔48` plus 2× 10G SFP+ DACs `sfp1↔Eth51` and `sfp4↔Eth50`). Running `setup.py apply 25` replaces the 25 two-port isolated VLANs in runtime `CONFIG_DB` with 25 isolated IPv4 routing domains while **leaving the saved L2 `/etc/sonic/config_db.json` untouched on disk** (clean rollback via `setup.py restore`):

- **Ordered port chain:** `front = [51, 1, 2, 3, …, 47, 48, 50]` (`i = 0..49`).
- **25 isolated VRFs:** `VrfSn00` = `{Ethernet51, Ethernet1}`, `VrfSn01` = `{Ethernet2, Ethernet3}`, …, `VrfSn23` = `{Ethernet46, Ethernet47}`, `VrfSn24` = `{Ethernet48, Ethernet50}`.
- **50 `/31` routed interfaces (RIFs):** Interface `i` receives `198.18.0.(i+1)/31` with peer `198.18.0.((i+1)^1)`. IPv6 is disabled on all 50 data ports (`disable_ipv6=1`), and both kernel and ASIC RIF MTUs are configured (`9216` / `9100+`) to route 9,000 B jumbo frames natively in hardware.
- **50 permanent static neighbors (`ip neigh replace ... nud permanent`):** Internal copper ports resolve to their peer port's RIF MAC; edge exit `Ethernet51` resolves `198.18.0.0 → 02:aa:00:00:00:01` (CCW exit → Novarq `sfp1`), and edge exit `Ethernet50` resolves `198.18.0.51 → 02:bb:00:00:00:02` (CW exit → Novarq `sfp4`).
- **50 hardware static IPv4 routes (2 per VRF, `advertise=false`):**
  - **Clockwise (CW) `198.19.1.0/24`:** `sfp1 → Eth51 → [VrfSn00] → Eth1 ⇄ Eth2 → [VrfSn01] → … → Eth48 → [VrfSn24] → Eth50 → sfp4` (25 AC5X hardware IPv4 LPM lookups and MAC/TTL rewrites).
  - **Counter-Clockwise (CCW) `198.19.0.0/24`:** `sfp4 → Eth50 → [VrfSn24] → Eth48 ⇄ Eth47 → … → Eth1 → [VrfSn00] → Eth51 → sfp1` (exact 25-hop mirror).

Pre-flight `ASIC_DB` inspection confirmed zero residual L2 VLAN memberships and 100% hardware L3 programming:

```text
Pre-flight CX204Y L3: down=0 [], VLAN_MEMBER=0, VR=26, RIF=51, NEIGH=50, NH=50, IPv4_snake_routes=50/50
```

(Note: `VR=26` includes the default VRF plus `VrfSn00–24`; `RIF=51` includes the default system RIF plus all 50 front-panel routed interfaces.)

### 1.3 Prestera AC5X Alternating Router-MAC Requirement and TTL Boundary Probes

Bring-up probes (`probe-*.json`) confirmed two key Prestera AC5X forwarding properties:

1. **Alternating RIF MACs across adjacent hops:** If all 50 routed interfaces share the switch base MAC `60:eb:5a:01:92:d7`, egress L3 header rewrite on hop 1 yields `SMAC == DMAC == :d7`, causing Prestera AC5X to drop the frame upon ingress at hop 2 (`Ethernet2`). Setting `INTERFACE.<port>.mac_addr = 60:eb:5a:01:92:d8` on all even copper ports (`Ethernet2, 4, …, 48`, i.e., `i > 0` and `i % 2 == 0`) while keeping `:d7` on odd copper ports and `Ethernet51`/`50` guarantees `SMAC ≠ DMAC` (`:d7 ↔ :d8`) across all 24 RJ45 jumpers and eliminates hop-2 drops completely.
2. **Hardware TTL decrement boundary verification:**
   - **Host-injected (24 ASIC hops) vs. external Novarq-injected (25 ASIC hops):** Packets injected locally from the CX204Y CPU out of `Ethernet1` (CW) or `Ethernet48` (CCW) traverse **24** hardware ASIC hops; probe runs with `TTL = 24` vs. `TTL = 25` (`probe-1798125503808458782.json`, `probe-1798125512286959066.json`) confirmed that `TTL = 25` traverses all 50 ports cleanly in both directions and exits `Eth50`/`Eth51`.
   - **External Novarq AFI injection:** Frames entering `Ethernet51` (`VrfSn00`) and exiting `Ethernet50` (`VrfSn24`) traverse **25** hardware IPv4 routing hops, decrementing an initial `TTL = 64` to exactly **`TTL = 39`**.

---

## 2. Wire-Level L3 Verification and Hardware RX Accounting

### 2.1 Frame Specification and Wire-Capture Proof

Both `novarq_afi_l3_runner.py` and `novarq_afi_l3_soak.py` construct standards-compliant IPv4/UDP unicast frames (`60–8,996 B` without FCS, `64–9,000 B` wire length, DF flag `0x4000`, initial `TTL = 64`, self-checked for valid IPv4 header and UDP pseudo-header checksums before injection):

- **CW (`sfp1` TX):** `DMAC = 60:eb:5a:01:92:d7`, `SMAC = 02:aa:00:00:00:01`, `EtherType = 0x0800`, `198.19.0.1:17771 → 198.19.1.1:17772`, payload prefix `L3SNAKE-`.
- **CCW (`sfp4` TX):** `DMAC = 60:eb:5a:01:92:d7`, `SMAC = 02:bb:00:00:00:02`, `EtherType = 0x0800`, `198.19.1.1:17771 → 198.19.0.1:17772`, payload prefix `L3SNAKE-`.

Two wire-level checks were executed prior to full-rate sweeps:

1. **Non-promiscuous burst (`10 Mbps`, `seq = 1,035`):** Exact `1,035 / 1,035` TX/RX in both directions (`0` loss), `0/50` CX204Y per-port mismatches, `0/0` Novarq CPU punts, `fdma_irq_delta = 3`.
2. **Temporary edge-MAC raw-socket capture:** Because Novarq's `sparx5` switchdev driver never punts unknown-DMAC unicast frames to CPU (even with `promisc on`), the CX204Y edge neighbors on `Ethernet51`/`Ethernet50` were briefly pointed to `sfp1`/`sfp4`'s local MACs (`f6:cc:72:66:ba:25` / `e6:08:8d:87:7e:76`), captured via a Python `AF_PACKET` socket on Novarq, and restored to `02:aa:00:00:00:01` / `02:bb:00:00:00:02`. Decoded frames exiting both ends confirmed:
   - `len = 60` (`64 B` wire incl. FCS), `EtherType = 0x0800`
   - Source MAC rewritten by AC5X to router MAC `60:eb:5a:01:92:d7`
   - IPv4 `TTL = 39` (exact `64 - 25 = 39` across 25 hardware L3 hops)
   - `ip_len = 46`, `ip_csum_ok = true` (IPv4 header checksum recomputed in silicon per hop)
   - `udp_len = 26`, `udp_csum_ok = true`, payload prefix `L3SNAKE-0123` intact

### 2.2 Hardware RX Sink and LLDP Multicast Accounting

With edge neighbors set to the non-local unicast MACs (`02:aa:00:00:00:01` / `02:bb:00:00:00:02`), frames exiting the CX204Y snake are counted in LAN9696 hardware MAC counters (`ethtool -S --groups eth-mac`: `FramesReceivedOK` minus multicast/broadcast) and dropped in silicon with zero CPU overhead.

During sweeps, `rx_fwd_green_p0` (CPU-forwarded RX counter on Novarq) incremented by ~1 frame every 30 s per 10G port. A 33-second raw-socket capture on `sfp1`/`sfp4` confirmed every increment was CX204Y `lldpd`'s periodic **279 B LLDP multicast frame** (`DMAC = 01:80:c2:00:00:0e`, `SMAC = 60:eb:5a:01:92:d7`, `EtherType = 0x88cc`, with `rx_fwd_cpu == rx_mc == 1`):

- The initial sweep script retained a raw `rx_fwd_cpu == 0` check, causing `l3-afi-snake-50p.json` to emit `"all_pass": false` solely on LLDP multicast counts while all six trials achieved **0 unicast loss, 0 errors, 0 Q0 drops, and 0/50 port mismatches**.
- The soak orchestrator (`run_afi_l3_soak_50p.py`) gates on unicast CPU punts (`sfp_uc_cpu = max(0, sfp_cpu - sfp_mc_bc) == 0`), recording **`nv_sfp_uc_cpu = 0`** across all `284.84B` frames over 26.6 hours (with `5,852` periodic LLDP multicast frames, ~1 frame / 32.7 s per port).

---

## 3. Full 50-Port Multi-Frame-Size IPv4 L3 Sweep vs. L2 Baseline

With all 50 ports active simultaneously (`48× 1G + 2× 10G`, `99.90 Gbps` aggregate L1), the switch ran the exact same 6-trial finite-sequence matrix as the 50-port L2 baseline (`r4-afi-snake-50p.json`): 64, 256, 512, 1,518, and 9,000 B for 10 s each plus 64 B for 60 s at `999.0 Mbps/dir` L1 (0.1% crystal-offset margin), with exact single-frame reconciliation across Novarq and all 50 CX204Y ports in `COUNTERS_DB`.

![50-Port IPv4 L3 vs. L2 Hardware Line-Rate Parity and Peak Q0 Shared Watermark](data/2026-12-26-cx204y-l3-snake-test/fig2-l3-vs-l2-framesizes.svg)

Source: `l3-afi-snake-50p.json` (`2026-12-25 01:17:53 UTC`, total `223,767,174` frames injected, `5,594,179,350` AC5X L3 routing hops, `1,149,819,469,450 B` / `1.150 TB` aggregate L2 volume) compared against L2 baseline `r4-afi-snake-50p.json`:

| Frame Size × Duration | Elapsed | Measured L1 Rate (/dir) | Exact Frames (/dir) | CW / CCW Loss | AC5X L3 Rate (vs. L2) | 50-Port RX+TX Rate | Aggregate L2 Volume / Goodput | Q0 Drops | Peak Q0 WM L3 (vs. L2) | 50p Mismatches / Errors | AC5X Temp | FDMA IRQs |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **64 B × 10 s** | 10.030 s | 998.998 Mbps | 14,866,050 | **0 / 0** | **74.108 Mpps** (74.108) | 148.22 Mpps | 95.14 GB / 75.89 Gbps | **0** | **0 B** (0 B) | **0 / 0** | 39.0 °C | 15 |
| **256 B × 10 s** | 10.031 s | 999.000 Mbps | 4,524,000 | **0 / 0** | **22.550 Mpps** (22.550) | 45.10 Mpps | 115.81 GB / 92.37 Gbps | **0** | **0 B** (0 B) | **0 / 0** | 39.0 °C | 13 |
| **512 B × 10 s** | 10.031 s | 999.000 Mbps | 2,347,039 | **0 / 0** | **11.699 Mpps** (11.699) | 23.40 Mpps | 120.17 GB / 95.84 Gbps | **0** | **384 B** (512 B) | **0 / 0** | 39.0 °C | 11 |
| **1,518 B × 10 s** | 10.030 s | 999.000 Mbps | 812,032 | **0 / 0** | **4.048 Mpps** (4.048) | 8.10 Mpps | 123.27 GB / 98.32 Gbps | **0** | **384 B** (512 B) | **0 / 0** | 39.0 °C | 15 |
| **9,000 B × 10 s** | 10.031 s | 999.000 Mbps | 138,414 | **0 / 0** | **0.690 Mpps** (0.690) | 1.38 Mpps | 124.57 GB / **99.35 Gbps** | **0** | **384 B** (512 B) | **0 / 0** | 39.5 °C | 14 |
| **64 B × 60 s** | 59.994 s | 998.998 Mbps | 89,196,052 | **0 / 0** | **74.337 Mpps** (74.335) | **148.67 Mpps** | 570.85 GB / **76.12 Gbps** | **0** | **384 B** (384 B) | **0 / 0** | 39.5 °C | 71 |

Key comparison takeaways:

1. **Exact L3/L2 hardware forwarding parity:** Across all sizes from 64 B to 9,000 B, Prestera AC5X executes 25-hop IPv4 LPM lookups, MAC rewrites, and TTL/checksum updates with zero line-rate penalty — matching L2 per-direction frame counts identically and sustaining **74.337 Mpps** L3 at 64 B × 60 s (L2 baseline `74.335 Mpps`).
2. **Native 9,000 B jumbo hardware IPv4 routing:** All 50 RIFs (`MTU 9216`) routed 9,000 B jumbo frames at **99.35 Gbps** aggregate L2 goodput with zero fragmentation, zero errors, and zero loss.
3. **Equal or lower Q0 shared buffer occupancy:** Peak Q0 shared buffer watermarks at 512 B, 1,518 B, and 9,000 B were **384 B** (3 × 128 B cells), one cell lower than the L2 baseline's 512 B (4 cells), with **0 Q0 tail drops** across every trial and only 11–71 Novarq FDMA IRQs (~1.1–1.5/s).

---

## 4. Continuous 26.6-Hour 50-Port 64 B IPv4 L3 Soak

![26.6-Hour Continuous 50-Port 64 B IPv4 L3 Soak Telemetry](data/2026-12-26-cx204y-l3-snake-test/fig3-l3-soak-26h-telemetry.svg)

To validate long-duration small-packet L3 stability across the Prestera AC5X routing pipeline, all six octal 88E1780 copper PHYs (including both clock-cascade groups `Ethernet9–16` and `Ethernet41–48`), the Ubuntu 26.04 SONiC Rock control plane, and the `x204y_cpld` platform driver, the 50-port snake ran continuously at 64 B bidirectional `999.0 Mbps/dir` L1 (`--seq 0`) with 30 s live monitoring and 300 s JSON checkpoints, followed by a clean `Ctrl-C` stop, full pipeline drain, and exact 50-port post-drain reconciliation.

### 4.1 Post-Drain Final Reconciliation (`VERDICT = PASS`)

Source: `l3-afi-soak-50p-status.json` and `l3-afi-soak-50p.log`:

| Final Reconciliation Metric | Measured Value | Pass Criterion | Result |
|---|---|---|---:|
| **Run Window (UTC)** | `2026-12-25 01:24:30Z` → `2026-12-26 04:00:57Z` | — | — |
| **Elapsed Duration / Checkpoints** | **`26:36:13`** (`95,773.74 s` / `26.6038 h`), 320 five-min CPs, 26 hourly CPs | Clean `user_ctrl_c` stop & drain | **PASS** |
| **CW (`sfp1 → Eth51..Eth50 → sfp4`)** | TX `142,422,252,901` → RX `142,422,252,901` frames | Loss = 0, `sfp4_err = {}` | **0 loss** |
| **CCW (`sfp4 → Eth50..Eth51 → sfp1`)** | TX `142,422,250,762` → RX `142,422,250,762` frames | Loss = 0, `sfp1_err = {}` | **0 loss** |
| **Total Verified Frames / ASIC L3 Hops** | **`284,844,503,663` frames** / **`7,121,112,591,575` (7.121T) L3 hops** | Exact bidirectional 1:1 match | **PASS** |
| **CX204Y 50-Port Aggregate L2 Volume** | **`911,502,492,798,638 B` (`911.5025 TB`)** | — | — |
| **Average Rate (L1 / L3 / Port RX+TX)** | **`999.311 / 999.311 Mbps`** / **`74.353 Mpps`** L3 / **`148.71 Mpps`** port | Zero steady-state drift | **PASS** |
| **CX204Y 50-Port Exact Unicast Audit** | 50 / 50 ports exact match (**`cx_50p_mismatch_count = 0`**) | 0 mismatches | **PASS** |
| **CX204Y Errors / Q0 Drops / Down Ports** | `cx_err_ports = 0`, `cx_q0_drops = 0`, `cx_down_ports = []` | All 0 | **PASS** |
| **Peak Q0 Shared Buffer Watermark** | **`384 B`** (3 × 128 B cells) | `< 0.1%` of 559 KB threshold | **PASS** |
| **Novarq UC CPU Punts / FDMA IRQs** | `nv_sfp_uc_cpu = 0` (`sfp_cpu = 5,852` LLDP MC); `FDMA_IRQs = 150,501` (~1.57/s) | `nv_sfp_uc_cpu == 0` | **PASS** |
| **Kernel Alerts / Final AFI State** | `cx_dmesg_delta = 0`, `nv_dmesg_alerts = []`, `alerts = []`, `afi list = "no flows configured"` | 0 alerts, flows stopped | **PASS** |

### 4.2 Representative Hourly Checkpoint Progression

| Elapsed | Timestamp (UTC) | CW Cumulative TX | CCW Cumulative TX | Interval Rate (CW / CCW) | 50p Agg. L2 | AC5X / Novarq Temp | CX204Y / Novarq Avail Mem | Q0 WM | Cum. FDMA IRQs |
|---:|---|---:|---:|---|---:|---|---|---:|---:|
| **Baseline** | `12-25 01:24:29` | 0 | 0 | — | 0 TB | 39.0 / 56.0 °C | 1,848.5 / 1,835.2 MB | 0 B | 0 |
| **1 h** | `12-25 02:24:30` | 5,353,503,708 | 5,353,517,650 | 999.34 / 999.32 Mbps | 34.297 TB | 40.0 / 55.9 °C | 1,863.2 / 1,831.2 MB | 384 B | 5,744 |
| **2 h** | `12-25 03:24:30` | 10,706,954,802 | 10,706,968,148 | 999.34 / 999.31 Mbps | 68.552 TB | 40.0 / 55.7 °C | 1,862.3 / 1,831.4 MB | 384 B | 11,272 |
| **4 h** | `12-25 05:24:30` | 21,413,857,934 | 21,413,871,101 | 999.33 / 999.31 Mbps | 137.080 TB | 40.0 / 55.7 °C | 1,857.8 / 1,831.8 MB | 384 B | 22,171 |
| **8 h** | `12-25 09:24:30` | 42,827,661,468 | 42,827,675,319 | 999.31 / 999.33 Mbps | 274.140 TB | 39.5 / 55.5 °C | 1,681.4 / 1,821.9 MB | 384 B | 44,279 |
| **12 h** | `12-25 13:24:30` | 64,241,467,583 | 64,241,481,798 | 999.30 / 999.31 Mbps | 411.175 TB | 39.5 / 55.3 °C | 1,843.7 / 1,822.4 MB | 384 B | 66,505 |
| **16 h** | `12-25 17:24:30` | 85,655,273,041 | 85,655,286,965 | 999.31 / 999.31 Mbps | 548.255 TB | 39.0 / 55.4 °C | 1,668.7 / 1,822.5 MB | 384 B | 88,698 |
| **20 h** | `12-25 21:24:30` | 107,069,086,516 | 107,069,100,347 | 999.31 / 999.30 Mbps | 685.280 TB | 38.5 / 55.7 °C | 1,848.4 / 1,823.0 MB | 384 B | 112,476 |
| **24 h** | `12-26 01:24:30` | 128,482,891,404 | 128,482,905,261 | 999.33 / 999.32 Mbps | 822.340 TB | 38.0 / 56.0 °C | 1,674.4 / 1,823.4 MB | 384 B | 135,093 |
| **26 h** | `12-26 03:24:30` | 139,189,795,988 | 139,189,810,068 | 999.30 / 999.29 Mbps | 890.857 TB | 39.0 / 56.5 °C | 1,857.5 / 1,823.5 MB | 384 B | 146,966 |
| **Final 26.60 h** | `12-26 04:00:57` | **142,422,252,901** | **142,422,250,762** | **999.31 / 999.31 Mbps** | **911.5025 TB** | **38.5 / 58.4 °C** | **1,706.6 / 1,821.8 MB** | **384 B** | **150,501** |

### 4.3 Rate, Thermal, and Memory Stability Analysis

- **Zero throughput drift:** Across all 319 steady-state 5-minute intervals (excluding the initial 10 s startup sanity sample), CW intervals stayed within **`999.22–999.42 Mbps`** (mean `999.312 Mbps`) and CCW within **`999.21–999.42 Mbps`** (mean `999.314 Mbps`) — within `±0.01%` across 26.6 hours.
- **Thermal headroom:**
  - **CX204Y AC5X:** Held **`38.0–40.5 °C`** across the entire run (baseline `39.0 °C`, mean `39.28 °C`, final `38.5 °C`; PHY sensor `23.0 °C`; chassis fans `3,720 / 3,480 / 3,780 RPM`), maintaining >34 °C headroom below the 75 °C High / 95 °C Critical thresholds.
  - **Novarq LAN9696:** Ranged **`55.0–59.9 °C`** across all 320 checkpoints (live 30 s peak `60.1 °C`, mean `56.25 °C`, final `58.4 °C`), exhibiting a ~7-minute periodic `55–60 °C` thermal cycle from hour 12.5 onward with zero effect on hardware AFI pacing.
- **Zero host memory leak:**
  - **CX204Y:** `MemAvailable` stayed bounded inside a steady periodic band of **`1,622.1–1,917.7 MB`** (baseline `1,848.5 MB`, mean `1,818.3 MB`, post-drain `1,706.6 MB`), reflecting normal SONiC periodic telemetry/page-cache cycling with no downward drift.
  - **Novarq:** `MemAvailable` remained flat at **`1,821.5–1,831.8 MB`** (mean `1,824.2 MB`, final `1,821.8 MB`).
- **Zero copper PHY errors across both clock-cascade groups:** All 48 copper ports — including both 88E1780 clock-cascade groups (`Ethernet9–16` and `Ethernet41–48`) — remained link-UP with strictly **0** RX/TX or CRC errors over 26.6 hours (contrasting with the incomplete 50-port L2 soak's single `Ethernet48` receive error).

---

## 5. Reproduction and Rollback Commands

### 5.1 Deploying and Rolling Back the Runtime 25-VRF L3 Overlay

Always confirm no AFI flows are active (`afi list` prints `no flows configured`) before applying or rolling back topology changes:

```bash
# Convert runtime 50-port L2 VLAN snake to 25-VRF / 50-RIF IPv4 L3 snake (leaves /etc/sonic/config_db.json untouched)
python3 /home/sheldon-qi/scratch/cx204/l3-snake-20261224/setup.py apply 25

# Verify ASIC_DB programming and 50/50 port UP state (VLAN_MEMBER=0, VR=26, RIF=51, NEIGH=50, NH=50, routes=50/50)
python3 /home/sheldon-qi/scratch/cx204/l3-snake-20261224/setup.py check

# Roll back cleanly to the 50-port isolated L2 VLAN topology (restores original IPv6 sysctl state)
python3 /home/sheldon-qi/scratch/cx204/l3-snake-20261224/setup.py restore
```

### 5.2 Multi-Frame-Size L3 Sweep and Continuous 64 B L3 Soak

```bash
# 6-trial exact multi-frame-size sweep (64/256/512/1518/9000 B × 10 s + 64 B × 60 s at 999 Mbps/dir L1)
python3 /home/sheldon-qi/scratch/cx204/l3-snake-20261224/run_afi_l3_snake_50p.py

# Continuous 64 B L3 soak (--duration 0 runs until Ctrl-C, then stops AFI, drains, and audits all 50 ports)
python3 /home/sheldon-qi/scratch/cx204/l3-snake-20261224/run_afi_l3_soak_50p.py --duration 0

# Safety rule: always halt active AFI flows before link-down or cable changes
ssh -6 root@2a0b:4340:d4:c1:440a:e1ff:fea9:4ddc "afi stop sfp1; afi stop sfp4; afi list"
```

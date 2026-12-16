# Asterfusion CX204Y-48GT-M-S (SONiC Ubuntu 26.04 Rock) 52-Port Hardware Snake Test Report

- **Date:** 2026-12-16
- **Device Under Test (DUT):** Asterfusion CX204Y-48GT-M-S (`arm64-asterfusion_cx204y_48gt_d-r0`, Marvell Prestera AC5X ASIC, 48× 1G RJ45 + 4× 25G SFP28)
- **DUT Software:** `SONiC.feat_resolute-cx204y-24gt.0-15c16b6d8` (Ubuntu 26.04 Resolute Rock variant, Linux `7.0.0-1002-sonic`, official Marvell SAI `1.17.1-13`, signed board ASK XML)
- **Traffic Generator:** Novarq Tactical 1000 v3 (Microchip LAN9696 ASIC, Linux `7.4.0-rc6-next-20261209-tac1-afi`, hardware AFI fast-injection engine `mchp_afi`, static aarch64 `afi` tool)
- **Figures & Chart Generator:** [data/2026-12-16-cx204y-snake-test/](data/2026-12-16-cx204y-snake-test/)
- **Chinese Version:** [2026-12-16-cx204y-52port-snake-test-report-zh.md](2026-12-16-cx204y-52port-snake-test-report-zh.md)

---

## 0. Executive Summary

All **52 front-panel ports** of the Asterfusion CX204Y-48GT-M-S (48× 1G RJ45 copper ports, including both 88E1780 clock-cascade groups `Ethernet9–16` and `Ethernet41–48`, plus all 4× SFP28 uplinks `Ethernet49–52`) were validated at hardware line rate under the Ubuntu 26.04 Resolute SONiC Rock image using a two-round L2 VLAN snake topology driven by a Novarq Tactical 1000 v3 hardware frame generator.

| Test Suite | Covered Ports | Frame Sizes | Rate (L1 / Dir) | Aggregate L2 Volume | Frames Verified | Loss / Errors / Mismatches | Verdict |
|---|---|---|---|---:|---:|---:|---|
| **Round 1 RFC 2544 + Jumbo (Ring)** | `Eth1–24`, `Eth49`, `Eth52` (26) | 64 B – 9,000 B (8 sizes) | 1,000.0 Mbps | 1.53 TB | ~235.4 M | 0 / 0 / N/A | **PASS** |
| **Round 1 AFI Quick Sweep** | `Eth1–24`, `Eth49`, `Eth52` (26) | 64, 256, 512, 1518, 9000 B | 999.0 Mbps | 301.06 GB | 45,374,070 | **0 / 0 / 0** | **PASS** |
| **Round 1 10G Full-Duplex (Ring)** | `Eth49`, `Eth52` (2× 10G) | 64, 1518, 9000 B (60 s ea) | 10,000.0 Mbps | 823.63 GB | 1,898,940,352 | **0 / 0 / 0** | **PASS** |
| **Round 1 8-Hour 64 B Soak (AFI)** | `Eth1–24`, `Eth49`, `Eth52` (26) | 64 B (8.00 h continuous) | 999.31 Mbps | **142.55 TB** | **85,667,400,331** | **0 / 0 / 0** | **PASS** |
| **Round 2 AFI Quick Sweep** | `Eth25–48`, `Eth50`, `Eth51` (26) | 64, 256, 512, 1518, 9000 B | 999.0 Mbps | 301.06 GB | 45,374,070 | **0 / 0 / 0** | **PASS** |
| **Round 2 10G Full-Duplex (AFI)** | `Eth50`, `Eth51` (2× 10G) | 64, 1518, 9000 B (60 s ea) | 9,990.0 Mbps | 823.16 GB | 1,897,962,120 | **0 / 0 / 0** | **PASS** |
| **Round 2 30-Min 64 B Soak (AFI)** | `Eth25–48`, `Eth50`, `Eth51` (26) | 64 B (30 min continuous) | 999.32 Mbps | **8.93 TB** | **5,367,195,519** | **0 / 0 / 0** | **PASS** |

Key takeaways:

- **100% port coverage with zero packet loss:** Every copper and SFP28 port forwarded bidirectional traffic from minimum 64 B frames (77.3 Mpps aggregate across 26 ports; 29.7 Mpps across 2× 10G ports) through 9,000 B jumbo frames with zero CRC errors, zero drops, and exact single-frame counter agreement on every port.
- **Sustained small-packet stability on both banks:** Over 8.00 hours in Round 1 (**85,667,400,331 frames / 142.55 TB L2**) and 30 minutes in Round 2 (**5,367,195,519 frames / 8.93 TB L2**), all 52 ports ran at continuous 64 B bidirectional line rate with **zero dropped frames, zero mismatched port counters, steady ASIC temperature (36.0–39.0 °C, well below the 75 °C high threshold), stable available memory (no leak), and zero kernel log warnings**.
- **True zero-CPU hardware traffic generator:** The ported Microchip LAN9696 AFI kernel driver turned the Novarq switch into a deterministic 2-port hardware traffic generator (up to 9.99 Gbps / 14.87 Mpps per port at 64 B and 9,000 B jumbo frames) while keeping host CPU load at `0.00` and FDMA interrupts at ~2/s (background control traffic only).

---

## 1. Testbed Architecture and Cabling Topology

### 1.1 Hardware and Software Configuration

| Component | Role | Hardware / Silicon | Software / Configuration |
|---|---|---|---|
| **Asterfusion CX204Y-48GT-M-S** | DUT (Switch) | Marvell Prestera AC5X (ARM64), 48× 1G RJ45 + 4× 25G SFP28 | `SONiC.feat_resolute-cx204y-24gt.0-15c16b6d8` (Ubuntu 26.04 Rock), Linux `7.0.0-1002-sonic`, official Marvell SAI `1.17.1-13`, MTU `9216`, SFP28 forced `10G / autoneg off / fec none` |
| **Novarq Tactical 1000 v3** | Hardware Traffic Generator & Sink | Microchip LAN9696 (single-core Cortex-A53 1 GHz, 2 GB RAM), 24× 1G + 4× 10G SFP+ | Ubuntu 24.04 Noble (`noble-lan969x`), Linux `7.4.0-rc6-next-20261209-tac1-afi`, standalone `sfp1`/`sfp4` (`10000Mb/s Full`, `autoneg off`, MTU `9000`), `/usr/local/bin/afi` (`be0de70-dirty`) |
| **Interconnects** | Physical Media | 12× Cat5e/Cat6 RJ45 short patch cables + 2× 10G SFP+ passive DAC cables | Divided into two 26-port rounds (24× 1G + 2× 10G per round) to cover all 52 DUT ports |
| **Control Plane** | Orchestration & Telemetry | Lab host connected via SSH (CX204Y `eth0`) and USB serial + IPv6 HTTP (Novarq `mgmt`) | Non-persistent in-memory SONiC VLAN config (`/etc/sonic/config_db.json` untouched); Redis pipeline `COUNTERS_DB` polling on DUT; `ethtool -S --groups eth-mac` on Novarq |

### 1.2 Physical Front-Panel Cabling and Snake Schematic

With 12 RJ45 patch cables and 2 SFP+ DAC cables, the 52 front-panel ports are partitioned into two symmetric 26-port rounds. In each round, every external RJ45 patch cable connects an odd/even front-panel pair (`1↔2`, `3↔4`, …), while isolated untagged VLANs inside the AC5X ASIC connect each even port to the next odd port (`2↔3`, `4↔5`, …). This alternating external-cable / internal-VLAN chain forces every injected packet through all 26 active ports in sequence without forming an L2 broadcast loop.

![Physical Cabling and L2 VLAN Snake Topology](data/2026-12-16-cx204y-snake-test/fig1-cabling-topology.svg)

### 1.3 Logical Forwarding Chain (Per Round)

```mermaid
flowchart LR
    S1["Novarq sfp1<br/>10G AFI TX/RX"] <==>|"10G DAC"| U1["DUT Uplink A<br/>R1: Eth49 · R2: Eth51"]
    U1 -.->|"Vlan1000 (R1)<br/>Vlan1001 (R2)"| P1["Copper Port A<br/>R1: Eth1 · R2: Eth48"]
    P1 <==>|"RJ45 #1"| P2["Copper Port B<br/>R1: Eth2 · R2: Eth47"]
    P2 -.->|"Vlan101 (R1)<br/>Vlan111 (R2)"| P3["Copper Port C<br/>R1: Eth3 · R2: Eth46"]
    P3 <==>|"RJ45 #2..#11<br/>+ Vlan102..110"| P4["Copper Port Y<br/>R1: Eth23 · R2: Eth26"]
    P4 <==>|"RJ45 #12"| P5["Copper Port Z<br/>R1: Eth24 · R2: Eth25"]
    P5 -.->|"Vlan1001 (R1)<br/>Vlan1000 (R2)"| U2["DUT Uplink B<br/>R1: Eth52 · R2: Eth50"]
    U2 <==>|"10G DAC"| S4["Novarq sfp4<br/>10G AFI TX/RX"]
```

### 1.4 Exact Port, Cable, and VLAN Mapping Table

| Hop Type | Round 1 (`Eth1–24` + `Eth49/52`) | Round 2 (`Eth25–48` + `Eth50/51`) | Notes |
|---|---|---|---|
| **10G DAC #1** | `Novarq sfp1` ↔ `CX204Y Ethernet49` | `Novarq sfp1` ↔ `CX204Y Ethernet51` | 10G, `autoneg off`, `fec none`, MTU 9216/9000 |
| **10G DAC #2** | `Novarq sfp4` ↔ `CX204Y Ethernet52` | `Novarq sfp4` ↔ `CX204Y Ethernet50` | 10G, `autoneg off`, `fec none`, MTU 9216/9000 |
| **Entry/Exit VLANs** | `Vlan1000`: `{Eth49, Eth1}`<br/>`Vlan1001`: `{Eth24, Eth52}` | `Vlan1000`: `{Eth50, Eth25}`<br/>`Vlan1001`: `{Eth48, Eth51}` | Untagged isolated VLANs (`ASIC_VLAN=14`, `ASIC_VLAN_MEMBER=26`) |
| **Internal VLANs (`101–111`)** | `Vlan101` `{2,3}`, `Vlan102` `{4,5}`, …, `Vlan111` `{22,23}` | `Vlan101` `{26,27}`, `Vlan102` `{28,29}`, …, `Vlan111` `{46,47}` | 11 untagged 2-port VLANs per round |
| **External RJ45 Loops (#1–#12)** | `1↔2`, `3↔4`, `5↔6`, `7↔8`, `9↔10`, `11↔12`, `13↔14`, `15↔16`, `17↔18`, `19↔20`, `21↔22`, `23↔24` | `25↔26`, `27↔28`, `29↔30`, `31↔32`, `33↔34`, `35↔36`, `37↔38`, `39↔40`, `41↔42`, `43↔44`, `45↔46`, `47↔48` | `9–16` (R1) and `41–48` (R2) cover both 88E1780 clock-cascade PHY groups |
| **10G Direct Test VLAN** | `Vlan2000`: `{Eth49, Eth52}` (temporary) | `Vlan2000`: `{Eth50, Eth51}` (temporary) | Restored to `Vlan1000`/`Vlan1001` after 10G run |

---

## 2. Traffic Generation Methodology

Two hardware-assisted traffic generation methods on the Novarq Tactical 1000 v3 (LAN9696 ASIC) were used during validation:

### 2.1 Primary Method: Microchip LAN9696 AFI Hardware Frame Generator

The Novarq runs a custom Linux `7.4` kernel with the Microchip Automatic Frame Injector (`mchp_afi` Generic Netlink) driver ported from Microchip's BSP. AFI hijacks a single injected template frame into LAN9696 switch memory and replays it directly in hardware via up to 16 Delay-Triggered Injection (DTI) engines at deterministic Layer-1 bit rates up to 10 Gbps:

- **Zero-CPU hardware RX sink:** Both `sfp1` and `sfp4` operate as standalone (`nomaster`) interfaces. `sfp1` transmits custom unicast frames (`SMAC=02:aa:00:00:00:01`, `DMAC=02:bb:00:00:00:02`, EtherType `0x88b5`), and `sfp4` simultaneously transmits the exact reverse pair. When frames exit the CX204Y snake and arrive at the peer standalone port on Novarq, the unmatched unicast DMAC is counted by LAN9696 hardware MAC counters (`ethtool -S --groups eth-mac`: `FramesReceivedOK` minus multicast/broadcast) and discarded inside the ASIC without hitting the CPU (`sparx5-fdma` IRQ rate remains ~2/s for background LLDP/control frames; CPU load stays `0.00`).
- **Exact single-frame accounting:** For finite sweeps, `--seq N` instructs the DTI hardware counter (`AFI_DTI_CNT`, 31-bit) to emit an exact sequence multiple (`seq_actual`). After `afi wait-done` and `afi stop`, every port's `SAI_PORT_STAT_IF_IN_UCAST_PKTS` and `SAI_PORT_STAT_IF_OUT_UCAST_PKTS` on CX204Y is compared against `seq_actual` and Novarq's `eth-mac` unicast deltas to verify **0-frame discrepancy across all 26 ports**.
- **Clock-drift margin (`99.9%` L1):** Because `sfp1`/`sfp4` drive 10G links into the CX204Y's 1G copper snake (or 10G→10G peer links across independent crystal oscillators rated ±100 ppm), AFI flows are paced at **`999.0 Mbps` L1** for 1G snake runs and **`9,990.0 Mbps` L1** for 10G full-duplex runs. This eliminates crystal frequency-offset overruns while stressing >99.9% of wire speed.
- **Jumbo frame netlink fix:** Standard libnl `nlmsg_alloc()` defaults to a 4 KB page buffer, causing frames larger than ~4 KB to fail in userspace (`building message failed`) despite the kernel `AFI_NL_FRAME_MAX = 10240` limit. Updating `afi.c` to `nlmsg_alloc_size(AFI_FRAME_MAX + 1024)` unlocked full 9,000 B jumbo generation at both 1G and 10G line rates.
- **Operational safety constraint:** The `sparx5_phylink_mac_link_down()` callback does not automatically halt active DTI flows on link down; all test runners and watchdogs enforce `afi stop` (via `finally` blocks, signal traps, and link-state polling) before any link teardown or cable move.

### 2.2 Secondary Method: Hardware Bridge Self-Circulating Ring (Round 1 Baseline)

Prior to installing the AFI kernel, Round 1's 8-size RFC 2544 sweep and `Ethernet49`/`Ethernet52` 10G full-duplex test were executed by bridging `sfp1` and `sfp4` in LAN9696 hardware (`flood/mcast_flood/bcast_flood off`, static FDB entries) and seeding a fixed batch of raw frames to self-circulate at 100.0% wire speed (1,000.0 Mbps / 10,000.0 Mbps). Teardown detaches the ports from `br0`, producing a small (~20–90 frame) port-to-port drain spread during stop. Comparing both methods confirms identical 0-error wire-speed forwarding while demonstrating AFI's advantage of deterministic single-frame verification.

---

## 3. Multi-Frame-Size 1G Snake Results (All 52 Ports)

Across all tested Ethernet frame sizes from 64 B minimum frames to 9,000 B jumbo frames, the CX204Y-48GT-M-S sustained full bidirectional 1G line rate across all 26 active ports per round (52 Gbps L1 aggregate per round) with zero drops and zero errors. At 64 B, aggregate packet forwarding reaches **77.38 Mpps** (107× higher packet rate than 9,000 B jumbo), while aggregate L2 goodput scales from **39.60 Gbps** (64 B, where 20 B preamble/SFD/IFG consumes 23.8% of L1 bandwidth) to **51.79 Gbps** (9,000 B, 99.6% L2 efficiency).

![26-Port 1G Snake Forwarding Rate and L2 Goodput by Frame Size](data/2026-12-16-cx204y-snake-test/fig2-1g-snake-framesizes.svg)

### 3.1 Round 1 Full RFC 2544 + 9,000 B Jumbo Wire-Speed Sweep (Hardware Ring)

Tested on `Ethernet1–24`, `Ethernet49`, `Ethernet52` at 100.0% 1G full-duplex wire speed (source: `r1-rfc2544.log`, total **1.53 TB L2**):

| Wire Size (L2 incl. FCS) | Duration | Measured L1 Rate (CW / CCW) | Per-Dir Rate (fps) | CX204Y 26-Port Aggregate Rate | CX204Y Per-Port UCAST Range (min..max) | Aggregate L2 Volume | Error / Drop Ports | Result |
|---:|---:|---|---:|---:|---|---:|---:|---|
| **64 B** | 60 s | 1,000.0 / 1,000.0 Mbps | 1,488,100 | **77.38 Mpps** / 39.60 Gbps | 89,241,411 .. 89,241,434 | 297.00 GB | 0 | **PASS** |
| **128 B** | 15 s | 1,000.0 / 1,000.0 Mbps | 844,600 | 43.92 Mpps / 44.89 Gbps | 12,644,580 .. 12,644,630 | 84.16 GB | 0 | **PASS** |
| **256 B** | 15 s | 1,000.0 / 1,000.0 Mbps | 452,900 | 23.55 Mpps / 48.13 Gbps | 6,779,230 .. 6,779,289 | 90.25 GB | 0 | **PASS** |
| **512 B** | 15 s | 1,000.0 / 1,000.0 Mbps | 235,000 | 12.22 Mpps / 49.93 Gbps | 3,516,232 .. 3,516,310 | 93.62 GB | 0 | **PASS** |
| **1024 B** | 15 s | 1,000.0 / 1,000.0 Mbps | 119,700 | 6.23 Mpps / 50.87 Gbps | 1,791,436 .. 1,791,518 | 95.39 GB | 0 | **PASS** |
| **1280 B** | 15 s | 1,000.0 / 1,000.0 Mbps | 96,200 | 5.00 Mpps / 51.06 Gbps | 1,438,293 .. 1,438,378 | 95.74 GB | 0 | **PASS** |
| **1518 B** | 60 s | 1,000.0 / 1,000.0 Mbps | 81,275 | 4.23 Mpps / 51.29 Gbps | 4,872,926 .. 4,873,013 | 384.65 GB | 0 | **PASS** |
| **9000 B** | 60 s | 1,000.0 / 1,000.0 Mbps | 13,859 | 0.72 Mpps / **51.79 Gbps** | 829,897 .. 829,989 | 388.41 GB | 0 | **PASS** |

### 3.2 Round 1 and Round 2 Exact Single-Frame Bidirectional AFI Sweeps

Both 26-port banks were independently validated with LAN9696 AFI at **999.0 Mbps L1 / direction** (~10.03 s per size, exact finite `--seq`). Across all 10 trials (5 frame sizes × 2 rounds = 52 distinct ports), **every single CX204Y port counter matched `seq_actual` down to 1 frame (`exact_mismatches = 0`)**:

| Wire Size | Rate (L1 / Dir) | Exact Frames / Dir (`seq_actual`) | R1 End-to-End Loss (CW / CCW) | R1 CX204Y 26p Mismatch / Err | R2 End-to-End Loss (CW / CCW) | R2 CX204Y 26p Mismatch / Err | Agg. L2 (per Round) | Novarq `FDMA_IRQ` (R1 / R2) | Result |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---|
| **64 B** | 999.00 Mbps | 14,866,050 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 49.47 GB | 18 / 51 | **PASS** |
| **256 B** | 999.00 Mbps | 4,524,000 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 60.22 GB | 14 / 21 | **PASS** |
| **512 B** | 999.00 Mbps | 2,347,039 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 62.49 GB | 51 / 13 | **PASS** |
| **1518 B** | 999.00 Mbps | 812,032 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 64.10 GB | 22 / 16 | **PASS** |
| **9000 B** | 999.00 Mbps | 138,414 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 64.78 GB | 18 / 19 | **PASS** |

---

## 4. 10G Full-Duplex SFP28 Uplink Verification (All 4 Uplinks)

Because the 1G copper snake limits each uplink to 1 Gbps, all four 25G SFP28 cages (`Ethernet49–52`, configured at `10G / autoneg off / fec none`) were additionally tested directly at **10G full-duplex wire speed** by placing each uplink pair into a temporary isolated `Vlan2000` for 60 seconds per frame size (`64 B`, `1518 B`, `9000 B`).

![10G SFP28 Uplinks Full-Duplex Verification](data/2026-12-16-cx204y-snake-test/fig3-10g-fullduplex.svg)

| Uplink Pair & Method | Wire Size | Duration | Measured L1 Rate (CW / CCW) | Bidir PPS (2 Ports) | CW Frames | CCW Frames | Loss / Mismatches / Errs | 2-Port L2 Volume | Novarq `FDMA_IRQ` | Result |
|---|---:|---:|---|---:|---:|---:|---:|---:|---:|---|
| **R1 `Eth49 / Eth52`** (Ring) | **64 B** | 60.01 s | 10,000.5 / 10,000.8 Mbps | 29.76 Mpps | 892,415,357 | 892,414,412 | 0 / 0 / 0 | 228.46 GB | — | **PASS** |
| **R1 `Eth49 / Eth52`** (Ring) | **1518 B** | 60.01 s | 10,000.0 / 10,000.2 Mbps | 1.63 Mpps | 48,745,301 | 48,744,447 | 0 / 0 / 0 | 295.98 GB | — | **PASS** |
| **R1 `Eth49 / Eth52`** (Ring) | **9000 B** | 60.01 s | 9,999.3 / 9,999.5 Mbps | 0.28 Mpps | 8,311,377 | 8,310,458 | 0 / 0 / 0 | 299.19 GB | — | **PASS** |
| **R2 `Eth50 / Eth51`** (AFI) | **64 B** | 60.00 s | 9,990.3 / 9,990.3 Mbps | 29.73 Mpps | 891,960,008 | 891,960,008 | **0 / 0 / 0** | 228.34 GB | 97 | **PASS** |
| **R2 `Eth50 / Eth51`** (AFI) | **1518 B** | 59.99 s | 9,990.7 / 9,990.7 Mbps | 1.62 Mpps | 48,715,012 | 48,715,012 | **0 / 0 / 0** | 295.80 GB | 88 | **PASS** |
| **R2 `Eth50 / Eth51`** (AFI) | **9000 B** | 60.00 s | 9,989.6 / 9,989.6 Mbps | 0.28 Mpps | 8,306,040 | 8,306,040 | **0 / 0 / 0** | 299.02 GB | 156 | **PASS** |

Notably, the LAN9696 AFI hardware generator sustained **9,990.29 Mbps L1 per direction (14.866 Mpps/dir, 29.73 Mpps bidirectional)** even at 64 B minimum frame size over 60 seconds — delivering **1,783,920,016 frames** through `Ethernet50`/`Ethernet51` with **0 loss, 0 errors, and only 97 FDMA interrupts** on the generator host.

---

## 5. Long-Duration 64 B Stability Soak Tests

Small-packet (64 B) soak tests maximize packet-per-second stress on the AC5X forwarding pipeline (~77.3 Mpps aggregate across 26 ports), copper PHY links, thermal envelope, and SONiC control-plane daemons (`syncd`, `swss`, `pmon`, Redis counters polling).

### 5.1 Round 1 — 8-Hour Continuous 64 B Bidirectional Soak (Completed: PASS)

- **Window:** `2026-12-15 14:22:22 UTC` → `22:22:34 UTC` (actual active injection: `28,804.09 s` / `8.0011 h`)
- **Sampling:** 97 checkpoints at 5-minute intervals + quiescent post-drain exact verification across all 26 CX204Y ports and both Novarq 10G ports.

![8-Hour 64 B Stability Soak Telemetry](data/2026-12-16-cx204y-snake-test/fig4-soak-8h-telemetry.svg)

#### Hourly Telemetry Milestones

| Elapsed | Interval L1 Rate (CW / CCW) | Cumulative CW Frames | Cumulative CCW Frames | CX204Y 26p Agg. L2 | Errors / Down Ports | Novarq `FDMA_IRQ` | AC5X / Novarq Temp | CX204Y / Novarq MemAvail |
|---:|---|---:|---:|---:|---|---:|---|---|
| **1.00 h** | 999.31 / 999.31 Mbps | 5,353,502,973 | 5,353,511,619 | 17.83 TB | 0 / 0 | 7,289 | 37.0 °C / 56.1 °C | 1,835 / 1,850 MB |
| **2.00 h** | 999.31 / 999.31 Mbps | 10,706,951,396 | 10,706,961,271 | 35.65 TB | 0 / 0 | 17,076 | 36.5 °C / 55.9 °C | 1,833 / 1,850 MB |
| **3.00 h** | 999.31 / 999.31 Mbps | 16,060,402,303 | 16,060,411,636 | 53.47 TB | 0 / 0 | 25,866 | 36.5 °C / 55.8 °C | 1,747 / 1,851 MB |
| **4.00 h** | 999.31 / 999.31 Mbps | 21,413,853,903 | 21,413,863,139 | 71.28 TB | 0 / 0 | 33,991 | 36.5 °C / 55.9 °C | 1,831 / 1,847 MB |
| **5.00 h** | 999.31 / 999.32 Mbps | 26,767,311,076 | 26,767,320,416 | 89.10 TB | 0 / 0 | 41,937 | 36.0 °C / 55.6 °C | 1,844 / 1,848 MB |
| **6.00 h** | 999.31 / 999.31 Mbps | 32,120,764,510 | 32,120,773,102 | 106.93 TB | 0 / 0 | 50,047 | 36.0 °C / 55.5 °C | 1,654 / 1,848 MB |
| **7.00 h** | 999.31 / 999.31 Mbps | 37,474,216,969 | 37,474,226,854 | 124.74 TB | 0 / 0 | 58,163 | 36.0 °C / 55.4 °C | 1,706 / 1,848 MB |
| **8.00 h** | 999.31 / 999.31 Mbps | 42,827,669,964 | 42,827,679,331 | 142.54 TB | 0 / 0 | 66,286 | 36.0 °C / 55.6 °C | 1,828 / 1,849 MB |
| **Final (Quiescent)** | **999.311 / 999.311 Mbps** | **42,833,701,020** | **42,833,699,311** | **142.5507 TB** | **0 / 0 (0 mismatch)** | **66,310** | **36.0 °C / 55.5 °C** (max 37.0 / 56.3) | **1,841 / 1,849 MB** |

#### Final Quiescent Verification Summary

- **CW (`sfp1 → Eth49 → Eth1..24 → Eth52 → sfp4`):** `42,833,701,020` TX → `42,833,701,020` RX (**loss = 0**)
- **CCW (`sfp4 → Eth52 → Eth24..1 → Eth49 → sfp1`):** `42,833,699,311` TX → `42,833,699,311` RX (**loss = 0**)
- **CX204Y 26-port check:** Every port's `IF_IN_UCAST_PKTS` and `IF_OUT_UCAST_PKTS` matched the exact CW/CCW totals (**`exact_mismatches = 0`**), `err_ports = 0`, `down_ports = []`, `dmesg` delta = `0` lines.
- **Health & stability:** AC5X temperature stayed tightly bounded at `36.0–37.0 °C` (against `75 °C` high / `95 °C` critical thresholds); host `MemAvailable` started at `1,856.7 MB` and finished at `1,841.2 MB` (periodic ~150 MB dips reflect routine SONiC telemetry/Redis polling buffers with immediate recovery and zero secular downward drift).

### 5.2 Round 2 — 30-Minute Continuous 64 B Bidirectional Soak (Completed: PASS)

- **Scope:** `Ethernet25–48` (including 88E1780 clock-cascade group `Ethernet41–48`) + `Ethernet50`/`Ethernet51`
- **Window:** `2026-12-16 00:18:17 UTC` → `00:48:29 UTC` (actual active injection: `1,804.61 s` / `0.5013 h`, 7 checkpoints + quiescent post-drain exact verification)

| Elapsed | Interval L1 Rate (CW / CCW) | Cumulative CW Frames | Cumulative CCW Frames | CX204Y 26p Agg. L2 | Errors / Down Ports | Novarq `FDMA_IRQ` | AC5X / Novarq Temp | CX204Y / Novarq MemAvail |
|---:|---|---:|---:|---:|---|---:|---|---|
| **5 min** | 999.31 / 999.31 Mbps | 446,170,513 | 446,184,283 | 1.50 TB | 0 / 0 | 552 | 39.0 °C / 55.9 °C | 1,759 / 1,845 MB |
| **10 min** | 999.31 / 999.31 Mbps | 892,290,703 | 892,303,269 | 2.98 TB | 0 / 0 | 1,117 | 39.0 °C / 55.9 °C | 1,831 / 1,845 MB |
| **15 min** | 999.31 / 999.32 Mbps | 1,338,413,899 | 1,338,427,571 | 4.48 TB | 0 / 0 | 1,704 | 39.0 °C / 55.9 °C | 1,702 / 1,845 MB |
| **20 min** | 999.31 / 999.31 Mbps | 1,784,534,226 | 1,784,547,593 | 5.96 TB | 0 / 0 | 2,248 | 39.0 °C / 55.9 °C | 1,835 / 1,845 MB |
| **25 min** | 999.31 / 999.31 Mbps | 2,230,655,264 | 2,230,667,895 | 7.44 TB | 0 / 0 | 2,807 | 39.0 °C / 56.0 °C | 1,820 / 1,837 MB |
| **30 min** | 999.31 / 999.31 Mbps | 2,676,775,816 | 2,676,788,409 | 8.93 TB | 0 / 0 | 3,331 | 39.0 °C / 56.0 °C | 1,823 / 1,837 MB |
| **Final (Quiescent)** | **999.318 / 999.317 Mbps** | **2,683,598,942** | **2,683,596,577** | **8.9310 TB** | **0 / 0 (0 mismatch)** | **3,352** | **39.0 °C / 55.9 °C** (max 39.0 / 56.0) | **1,818 / 1,837 MB** |

- **CW (`sfp1 → Eth51 → Eth48..25 → Eth50 → sfp4`):** `2,683,598,942` TX → `2,683,598,942` RX (**loss = 0**)
- **CCW (`sfp4 → Eth50 → Eth25..48 → Eth51 → sfp1`):** `2,683,596,577` TX → `2,683,596,577` RX (**loss = 0**)
- **CX204Y 26-port check:** All 26 ports matched exact CW/CCW totals (**`exact_mismatches = 0`**), `err_ports = 0`, `down_ports = []`, `dmesg` delta = `0` lines, `afi list = "no flows configured"`.

---

## 6. Reproducibility Reference

### 6.1 CX204Y Runtime VLAN Setup (Non-Persistent)

All test VLAN and SFP28 speed modifications are applied strictly in runtime `CONFIG_DB` (without `config save`), leaving `/etc/sonic/config_db.json` intact (with a pre-test backup at `/etc/sonic/config_db.json.orig-before-snake`).

```bash
# Example: Round 2 setup (Ethernet25-48 + Ethernet50/51)
sudo config vlan add 1000
sudo config vlan member add -u 1000 Ethernet50
sudo config vlan member add -u 1000 Ethernet25
for i in $(seq 1 11); do
  vid=$((100 + i))
  sudo config vlan add "$vid"
  sudo config vlan member add -u "$vid" "Ethernet$((24 + 2*i))"
  sudo config vlan member add -u "$vid" "Ethernet$((24 + 2*i + 1))"
done
sudo config vlan add 1001
sudo config vlan member add -u 1001 Ethernet48
sudo config vlan member add -u 1001 Ethernet51

sudo config interface speed Ethernet50 10000
sudo config interface speed Ethernet51 10000
```

### 6.2 Novarq AFI Port & Flow Commands

```bash
# Configure standalone 10G ports (no bridge)
ip link set sfp1 nomaster 2>/dev/null || true
ip link set sfp4 nomaster 2>/dev/null || true
ip link set sfp1 mtu 9000 up
ip link set sfp4 mtu 9000 up
ethtool -s sfp1 speed 10000 duplex full autoneg off
ethtool -s sfp4 speed 10000 duplex full autoneg off

# Example: exact finite bidirectional 64 B (60 B no-FCS) sweep at 999 Mbps L1
afi start sfp1 --frame-file /tmp/afi_f1_60.bin --bps 999000000 --seq 14866000
afi start sfp4 --frame-file /tmp/afi_f4_60.bin --bps 999000000 --seq 14866000
afi wait-done sfp1 --id 0 --timeout 30 --poll 0.1
afi wait-done sfp4 --id 1 --timeout 30 --poll 0.1

# Always stop AFI flows before bringing down ports or unplugging cables
afi stop sfp1 --id 0
afi stop sfp4 --id 1
afi list   # Expect: "no flows configured"
```

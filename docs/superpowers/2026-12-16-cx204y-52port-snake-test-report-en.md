# Asterfusion CX204Y-48GT-M-S (SONiC Ubuntu 26.04 Rock) 52-Port Hardware Snake Test Report

- **Test dates:** 2026-12-15 to 2026-12-19
- **Device Under Test (DUT):** Asterfusion CX204Y-48GT-M-S (`arm64-asterfusion_cx204y_48gt_d-r0`, Marvell Prestera AC5X ASIC, 48× 1G RJ45 + 4× 25G SFP28)
- **DUT Software:** `SONiC.feat_resolute-cx204y-24gt.0-15c16b6d8` (Ubuntu 26.04 Resolute Rock variant, set as default ESP GRUB boot entry and verified via unattended reboot; Linux `7.0.0-1002-sonic`, official Marvell SAI `1.17.1-13`, signed board ASK XML with hardware queue drop/watermark counters enabled)
- **Traffic Generator:** Novarq Tactical 1000 v3 (Microchip LAN9696 ASIC, Linux `7.4.0-rc6-next-20261209-tac1-afi`, hardware AFI fast-injection engine `mchp_afi`, static aarch64 `afi` tool)
- **Figures & Chart Generator:** [data/2026-12-16-cx204y-snake-test/](data/2026-12-16-cx204y-snake-test/)
- **Chinese Version:** [2026-12-16-cx204y-52port-snake-test-report-zh.md](2026-12-16-cx204y-52port-snake-test-report-zh.md)

---

## 0. Executive Summary

All **52 front-panel ports** of the Asterfusion CX204Y-48GT-M-S (48× 1G RJ45 copper ports, including both 88E1780 clock-cascade groups `Ethernet9–16` and `Ethernet41–48`, plus all 4× SFP28 uplinks `Ethernet49–52`) were validated at hardware line rate under the Ubuntu 26.04 Resolute SONiC Rock image using a Novarq Tactical 1000 v3 hardware frame generator across both symmetric two-round 26-port snakes and a **full 50-port simultaneous snake (all 48× 1G copper ports + 2× 10G SFP28 active together)**.

| Test Suite | Covered Ports | Frame Sizes | Rate (L1 / Dir) | Aggregate L2 Volume | Frames Verified | Loss / Errors / Mismatches | Peak Q0 Watermark | Verdict |
|---|---|---|---|---:|---:|---:|---:|---|
| **Round 1 RFC 2544 + Jumbo (Ring)** | `Eth1–24`, `Eth49`, `Eth52` (26) | 64 B – 9,000 B (8 sizes) | 1,000.0 Mbps | 1.53 TB | ~235.4 M | 0 / 0 / N/A | — | **PASS** |
| **Round 1 AFI Quick Sweep** | `Eth1–24`, `Eth49`, `Eth52` (26) | 64, 256, 512, 1518, 9000 B | 999.0 Mbps | 301.06 GB | 45,375,070 | **0 / 0 / 0** | — | **PASS** |
| **Round 1 10G Full-Duplex (Ring)** | `Eth49`, `Eth52` (2× 10G) | 64, 1518, 9000 B (60 s ea) | 10,000.0 Mbps | 823.63 GB | 1,898,940,352 | **0 / 0 / 0** | — | **PASS** |
| **Round 1 8-Hour 64 B Soak (AFI)** | `Eth1–24`, `Eth49`, `Eth52` (26) | 64 B (8.00 h continuous) | 999.31 Mbps | **142.55 TB** | **85,667,400,331** | **0 / 0 / 0** | — | **PASS** |
| **Round 2 AFI Quick Sweep** | `Eth25–48`, `Eth50`, `Eth51` (26) | 64, 256, 512, 1518, 9000 B | 999.0 Mbps | 301.06 GB | 45,375,070 | **0 / 0 / 0** | — | **PASS** |
| **Round 2 10G Full-Duplex (AFI + Q0 WM)** | `Eth50`, `Eth51` (2× 10G) | 64, 1518, 9000 B (60 s ea) | 9,990.1–9,990.5 Mbps | 823.16 GB | 1,897,962,120 | **0 / 0 / 0** | 384–1,536 B | **PASS** |
| **Round 2 30-Min 64 B Soak (AFI)** | `Eth25–48`, `Eth50`, `Eth51` (26) | 64 B (30 min continuous) | 999.32 Mbps | **8.93 TB** | **5,367,195,519** | **0 / 0 / 0** | — | **PASS** |
| **Full 50-Port Simultaneous Snake (AFI + Q0 WM)** | `Eth1–48`, `Eth50`, `Eth51` (**50 active**) | 64–9,000 B (10 s) + 64 B (60 s) | 999.0 Mbps | **1.15 TB** | **223,767,174** (5.59B hops) | **0 / 0 / 0** | **0–512 B** | **PASS** |

**The 50-port 64 B soak ended without final reconciliation.** The generator stopped after 63 h 29 min when both 10G links went down. The last sample showed one receive error on `Ethernet48` (see §5.3). The table lists completed tests only.

Key takeaways:

- **100% port coverage plus full 50-port simultaneous line-rate verification:** Two 26-port rounds cover all 52 front-panel ports, and with all 24 RJ45 loops populated, **all 48 copper ports (all six octal 88E1780 PHYs) + 2× 10G SFP28 uplinks (50 ports simultaneously)** ran at **99.90 Gbps aggregate L1** with zero drops, zero CRC errors, and 100% exact single-frame counter agreement on all 50 ports (64 B × 60 s sustained **74.33 Mpps** AC5X ASIC L2 forwarding decisions / **148.67 Mpps** aggregate port RX+TX / **76.12 Gbps** L2 goodput; 9,000 B reached **99.35 Gbps** L2 goodput).
- **Zero hardware queue drops and sub-0.1% shared buffer occupancy:** With `queue-pass-drop-counter` and `queue-watermark-counter` enabled in the signed board XML, every 50-port full-snake trial recorded **0 Q0 tail drops** and a peak shared buffer watermark of only **`0–512 B`** (≤ 4 × 128 B cells vs. the 559 KB per-queue tail-drop threshold); 10G full-duplex 60 s runs recorded 0 Q0 drops and **`384–1,536 B`** peak watermark.
- **Sustained small-packet stability on both banks:** Over 8.00 hours in Round 1 (**85,667,400,331 frames / 142.55 TB L2**) and 30 minutes in Round 2 (**5,367,195,519 frames / 8.93 TB L2**), all 52 ports ran at continuous 64 B bidirectional line rate with **zero dropped frames, zero mismatched port counters, steady ASIC temperature (36.0–39.0 °C, well below the 75 °C high threshold), stable available memory (no leak), and zero kernel log warnings**.
- **Default Rock boot and zero-CPU hardware traffic generation:** The Ubuntu 26.04 Resolute Rock image is persisted as the default ESP GRUB boot entry and verified via hands-off reboot. The ported Microchip LAN9696 AFI kernel driver drives deterministic 2-port hardware traffic up to 9.99 Gbps / 14.87 Mpps per port at 64 B and 9,000 B while keeping Novarq host CPU load at `0.00` and FDMA interrupts at ~0.8–2/s.

---

## 1. Testbed Architecture and Cabling Topology

### 1.1 Hardware and Software Configuration

| Component | Role | Hardware / Silicon | Software / Configuration |
|---|---|---|---|
| **Asterfusion CX204Y-48GT-M-S** | DUT (Switch) | Marvell Prestera AC5X (ARM64), 48× 1G RJ45 + 4× 25G SFP28 | `SONiC.feat_resolute-cx204y-24gt.0-15c16b6d8` (Ubuntu 26.04 Rock, default ESP GRUB entry), Linux `7.0.0-1002-sonic`, official Marvell SAI `1.17.1-13`, signed board XML with queue/watermark counters enabled, MTU `9216`, SFP28 forced `10G / autoneg off / fec none` |
| **Novarq Tactical 1000 v3** | Hardware Traffic Generator & Sink | Microchip LAN9696 (single-core Cortex-A53 1 GHz, 2 GB RAM), 24× 1G + 4× 10G SFP+ | Ubuntu 24.04 Noble (`noble-lan969x`), Linux `7.4.0-rc6-next-20261209-tac1-afi`, standalone `sfp1`/`sfp4` (`10000Mb/s Full`, `autoneg off`, MTU `9216`/`9000`), `/usr/local/bin/afi` (`be0de70-dirty`) |
| **Interconnects** | Physical Media | 12× (two-round) or 24× (full 50-port) RJ45 short patch cables + 2× 10G SFP+ passive DAC cables | Two 26-port rounds cover all 52 ports; 24× RJ45 loops link all 48× 1G + 2× 10G simultaneously |
| **Control Plane** | Orchestration & Telemetry | Lab host connected via SSH (CX204Y `eth0`) and USB serial + IPv6 HTTP (Novarq `mgmt`) | Full 50-port snake persisted in `/etc/sonic/config_db.json` (original backed up to `.bak-orig`) with IPv6 disabled on front-panel ports; Redis pipeline `COUNTERS_DB` polling (port + Q0 queue counters) on DUT; `ethtool -S --groups eth-mac` on Novarq |

### 1.2 Physical Front-Panel Cabling and Snake Schematic

Every external RJ45 patch cable connects an odd/even front-panel pair (`1↔2`, `3↔4`, …), while isolated untagged 2-port VLANs inside the AC5X ASIC connect each even port to the next odd port (`2↔3`, `4↔5`, …). This alternating external-cable / internal-VLAN chain forces every injected packet through all active ports in sequence without forming an L2 broadcast loop. With 12 RJ45 cables, two symmetric rounds cover the left bank (`Eth1–24` + `Eth49/52`) and right bank (`Eth25–48` + `Eth50/51`); with all 24 RJ45 cables populated, a single 25-hop snake traverses all 48 copper ports plus `Eth50/51` simultaneously.

![Physical Cabling and L2 VLAN Snake Topology](data/2026-12-16-cx204y-snake-test/fig1-cabling-topology.svg)

### 1.3 Logical Forwarding Chain

```mermaid
flowchart LR
    S1["Novarq sfp1<br/>10G AFI TX/RX"] <==>|"10G DAC"| U1["DUT Uplink A<br/>R1: Eth49 · R2/50p: Eth51"]
    U1 -.->|"R1: Vlan1000 · R2: Vlan1001<br/>50p: Vlan100"| P1["Start Copper Port<br/>R1/50p: Eth1 · R2: Eth48"]
    P1 <==>|"RJ45 #1"| P2["Paired Copper Port<br/>R1/50p: Eth2 · R2: Eth47"]
    P2 -.->|"Isolated Internal VLANs<br/>R1/R2: Vlan101..111<br/>50p: Vlan101..123"| P3["Chained Copper Ports +<br/>RJ45 Patch Loops"]
    P3 <==>|"Final RJ45<br/>R1/R2: #12 · 50p: #24"| P5["End Copper Port<br/>R1: Eth24 · R2: Eth25 · 50p: Eth48"]
    P5 -.->|"R1: Vlan1001 · R2: Vlan1000<br/>50p: Vlan124"| U2["DUT Uplink B<br/>R1: Eth52 · R2/50p: Eth50"]
    U2 <==>|"10G DAC"| S4["Novarq sfp4<br/>10G AFI TX/RX"]
```

### 1.4 Exact Port, Cable, and VLAN Mapping Table

| Hop Type | Round 1 (26 Ports) | Round 2 (26 Ports) | Full 50-Port Simultaneous (50 Ports) | Notes |
|---|---|---|---|---|
| **10G DAC #1** | `sfp1` ↔ `Ethernet49` | `sfp1` ↔ `Ethernet51` | `sfp1` ↔ `Ethernet51` | 10G, `autoneg off`, `fec none`, MTU 9216 |
| **10G DAC #2** | `sfp4` ↔ `Ethernet52` | `sfp4` ↔ `Ethernet50` | `sfp4` ↔ `Ethernet50` | 10G, `autoneg off`, `fec none`, MTU 9216 |
| **Entry/Exit VLANs** | `Vlan1000` `{49,1}`<br/>`Vlan1001` `{24,52}` | `Vlan1000` `{50,25}`<br/>`Vlan1001` `{48,51}` | `Vlan100` `{51,1}`<br/>`Vlan124` `{48,50}` | Untagged isolated VLANs (50p: `ASIC_VLAN=26`, `ASIC_VLAN_MEMBER=50`) |
| **Internal VLANs** | `Vlan101–111`: `{2,3}`..`{22,23}` (11) | `Vlan101–111`: `{26,27}`..`{46,47}` (11) | `Vlan101–123`: `{2,3}`..`{46,47}` (23) | All untagged 2-port isolated VLANs |
| **External RJ45 Loops** | `1↔2` .. `23↔24` (12 cables) | `25↔26` .. `47↔48` (12 cables) | `1↔2` .. `47↔48` (**24 cables**) | Covers both `9–16` and `41–48` 88E1780 clock-cascade PHY groups |
| **10G Direct Test VLAN** | `Vlan2000`: `{Eth49, Eth52}` | `Vlan2000`: `{Eth50, Eth51}` | `Vlan2000`: `{Eth50, Eth51}` | Restored to snake VLANs after 10G run |

---

## 2. Traffic Generation and Telemetry Methodology

Two hardware-assisted traffic generation methods on the Novarq Tactical 1000 v3 (LAN9696 ASIC) were used alongside hardware queue/watermark telemetry on CX204Y:

### 2.1 Primary Method: Microchip LAN9696 AFI Hardware Frame Generator

The Novarq runs a custom Linux `7.4` kernel with the Microchip Automatic Frame Injector (`mchp_afi` Generic Netlink) driver ported from Microchip's BSP. AFI hijacks a single injected template frame into LAN9696 switch memory and replays it directly in hardware via up to 16 Delay-Triggered Injection (DTI) engines at deterministic Layer-1 bit rates up to 10 Gbps:

- **Zero-CPU hardware RX sink:** Both `sfp1` and `sfp4` operate as standalone (`nomaster`) interfaces. `sfp1` transmits custom unicast frames (`SMAC=02:aa:00:00:00:01`, `DMAC=02:bb:00:00:00:02`, EtherType `0x88b5`), and `sfp4` simultaneously transmits the exact reverse pair. When frames exit the CX204Y snake and arrive at the peer standalone port on Novarq, the unmatched unicast DMAC is counted by LAN9696 hardware MAC counters (`ethtool -S --groups eth-mac`: `FramesReceivedOK` minus multicast/broadcast) and discarded inside the ASIC without hitting the CPU (`sparx5-fdma` IRQ rate remains ~0.8–2/s for background control frames; CPU load stays `0.00`).
- **Exact single-frame accounting:** For finite sweeps, `--seq N` instructs the DTI hardware counter (`AFI_DTI_CNT`, 31-bit) to emit an exact sequence multiple (`seq_actual`). After `afi wait-done` and `afi stop`, every active CX204Y port's `SAI_PORT_STAT_IF_IN_UCAST_PKTS` and `SAI_PORT_STAT_IF_OUT_UCAST_PKTS` (all 26 or all 50 ports) is compared against `seq_actual` and Novarq's `eth-mac` unicast deltas to verify **0-frame discrepancy**.
- **Clock-drift margin (`99.9%` L1):** Because `sfp1`/`sfp4` drive 10G links into the CX204Y's 1G copper snake (or 10G→10G peer links across independent ±100 ppm crystal oscillators), AFI flows are paced at **`999.0 Mbps` L1** for 1G snake runs and **`9,990.0 Mbps` L1** for 10G full-duplex runs. This prevents oscillator-offset queue buildup while stressing >99.9% of wire speed.
- **Jumbo frame netlink fix:** Updating userspace `afi.c` from `nlmsg_alloc()` (4 KB default page buffer) to `nlmsg_alloc_size(AFI_FRAME_MAX + 1024)` unlocked full 9,000 B jumbo generation at both 1G and 10G line rates.
- **Operational safety constraint:** The `sparx5_phylink_mac_link_down()` callback does not automatically halt active DTI flows on link down; all test runners and watchdogs enforce `afi stop` (via `finally` blocks, signal traps, and link-state polling) before any link teardown or cable move.

### 2.2 Secondary Method: Hardware Bridge Self-Circulating Ring (Round 1 Baseline)

Round 1's 8-size RFC 2544 sweep and `Ethernet49`/`Ethernet52` 10G full-duplex test used a LAN9696 hardware bridge (`flood/mcast_flood/bcast_flood off`, static FDB entries) seeded with raw frames to self-circulate at 100.0% wire speed (1,000.0 Mbps / 10,000.0 Mbps). Teardown detaches the ports from `br0`, producing a small (~20–90 frame) port-to-port drain spread during stop. Both methods confirm identical 0-error wire-speed forwarding, while AFI eliminates stop-time drain spread for exact 1:1 per-frame reconciliation.

### 2.3 CX204Y Hardware Queue Drop and Shared Watermark Telemetry

Setting `queue-pass-drop-counter` and `queue-watermark-counter` to `Enabled` in the signed board XML (`/usr/share/sonic/device/arm64-asterfusion_cx204y_48gt_d-r0/CX204Y-48GT-M-S/SAI-AC5X-CX204Y-48x1G-4x25G.xml`, lines 494–495, re-signed `.md5`), together with `FLEX_COUNTER_TABLE` (`QUEUE` / `QUEUE_WATERMARK` enabled), exposes per-port `Q0` hardware tail drops (`SAI_QUEUE_STAT_DROPPED_PACKETS`) and 128 B-granularity shared buffer watermarks (`SAI_QUEUE_STAT_SHARED_WATERMARK_BYTES`) directly in `COUNTERS_DB`.

---

## 3. Multi-Frame-Size 1G Snake Results (Two-Round 52-Port and Full 50-Port Simultaneous)

Across all tested Ethernet frame sizes from 64 B minimum frames to 9,000 B jumbo frames, the CX204Y-48GT-M-S sustained full bidirectional 1G line rate with zero drops and zero errors in both the two 26-port rounds (52 Gbps L1 aggregate; 77.38 Mpps port RX+TX / 38.69 Mpps ASIC L2 forwarding at 64 B) and the **full 50-port simultaneous snake** (**99.90 Gbps L1 aggregate**; **74.33 Mpps** AC5X ASIC L2 forwarding / **148.67 Mpps** port RX+TX at 64 B, scaling L2 goodput from **76.12 Gbps** at 64 B to **99.35 Gbps** at 9,000 B).

![26-Port 1G Snake Forwarding Rate and L2 Goodput by Frame Size](data/2026-12-16-cx204y-snake-test/fig2-1g-snake-framesizes.svg)

### 3.1 Round 1 Full RFC 2544 + 9,000 B Jumbo Wire-Speed Sweep (Hardware Ring, 26 Ports)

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

### 3.2 Round 1 and Round 2 Exact Single-Frame Bidirectional AFI Sweeps (All 52 Ports)

Both 26-port banks were independently validated with LAN9696 AFI at **999.0 Mbps L1 / direction** (~10.03 s per size, exact finite `--seq`). Across all 10 trials (5 frame sizes × 2 rounds = 52 distinct ports), **every single CX204Y port counter matched `seq_actual` down to 1 frame (`exact_mismatches = 0`)**:

| Wire Size | Rate (L1 / Dir) | Exact Frames / Dir (`seq_actual`) | R1 End-to-End Loss (CW / CCW) | R1 CX204Y 26p Mismatch / Err | R2 End-to-End Loss (CW / CCW) | R2 CX204Y 26p Mismatch / Err | Agg. L2 (per Round) | Novarq `FDMA_IRQ` (R1 / R2) | Result |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---|
| **64 B** | 999.00 Mbps | 14,866,050 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 49.47 GB | 18 / 51 | **PASS** |
| **256 B** | 999.00 Mbps | 4,524,000 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 60.22 GB | 14 / 21 | **PASS** |
| **512 B** | 999.00 Mbps | 2,347,039 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 62.49 GB | 51 / 13 | **PASS** |
| **1518 B** | 999.00 Mbps | 812,032 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 64.10 GB | 22 / 16 | **PASS** |
| **9000 B** | 999.00 Mbps | 138,414 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 64.78 GB | 18 / 19 | **PASS** |

### 3.3 Full 50-Port Simultaneous Snake (48× 1G + 2× 10G, Hardware Q0 Watermarks)

With all 24 RJ45 short patch cables (`Eth1↔2` .. `Eth47↔48`) and 2× 10G DACs (`sfp1↔Eth51`, `sfp4↔Eth50`) connected across 25 isolated untagged VLANs (`Vlan100–124`), all **50 ports (including all six 88E1780 octal PHYs)** were exercised simultaneously at **999.00 Mbps L1 / direction** (source: `r4-afi-snake-50p.log` / `r4-afi-snake-50p.json`):

![Full 50-Port Simultaneous Snake vs. 26-Port Half-Bank](data/2026-12-16-cx204y-snake-test/fig5-50port-full-snake.svg)

| Trial | Elapsed | Rate (CW / CCW L1) | Exact Frames / Dir (`seq_actual`) | End-to-End Loss | 50p Mismatch / Err / Q0 Drop | Peak Q0 Watermark | AC5X L2 Fwd Rate (ASIC Hops/s) | 50p Agg. L2 Volume (Goodput) | Novarq `FDMA_IRQ` | Result |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---|
| **64 B × 10 s** | 10.03 s | 999.00 / 999.00 Mbps | 14,866,050 | 0 / 0 | **0 / 0 / 0** | 0 B | 74.11 Mpps | 95.14 GB (75.89 Gbps) | 7 | **PASS** |
| **256 B × 10 s** | 10.03 s | 999.00 / 999.00 Mbps | 4,524,000 | 0 / 0 | **0 / 0 / 0** | 0 B | 22.55 Mpps | 115.81 GB (92.37 Gbps) | 11 | **PASS** |
| **512 B × 10 s** | 10.03 s | 999.00 / 999.00 Mbps | 2,347,039 | 0 / 0 | **0 / 0 / 0** | 512 B | 11.70 Mpps | 120.17 GB (95.84 Gbps) | 11 | **PASS** |
| **1518 B × 10 s** | 10.03 s | 999.00 / 999.00 Mbps | 812,032 | 0 / 0 | **0 / 0 / 0** | 512 B | 4.05 Mpps | 123.27 GB (98.32 Gbps) | 6 | **PASS** |
| **9000 B × 10 s** | 10.03 s | 999.00 / 999.00 Mbps | 138,414 | 0 / 0 | **0 / 0 / 0** | 512 B | 0.69 Mpps | 124.57 GB (**99.35 Gbps**) | 11 | **PASS** |
| **64 B × 60 s** | 60.00 s | 999.00 / 999.00 Mbps | 89,196,052 | 0 / 0 | **0 / 0 / 0** | **384 B** | **74.33 Mpps** | **570.86 GB (76.12 Gbps)** | 56 | **PASS** |

- **6-trial cumulative load:** **`223,767,174` frames** injected bidirectionally across 25 VLAN hops = **`5,594,179,350` AC5X L2 forwarding decisions** and **`1,149.82 GB` (1.150 TB)** 50-port aggregate L2 volume, with exact 1:1 per-frame agreement across all 100 port-direction counters (`50 RX + 50 TX`).
- **Queue headroom:** Under simultaneous **99.90 Gbps L1** full-switch bidirectional load, peak AC5X `Q0` shared buffer occupancy never exceeded **`512 B`** (`384 B` steady-state during 64 B × 60 s), confirming non-blocking fabric switching across all 48 copper ports with virtually zero queueing.

---

## 4. 10G Full-Duplex SFP28 Uplink Verification (All 4 Uplinks)

Because the 1G copper snake limits each uplink to 1 Gbps, all four 25G SFP28 cages (`Ethernet49–52`, configured at `10G / autoneg off / fec none`) were additionally tested directly at **10G full-duplex wire speed** by placing each uplink pair into a temporary isolated `Vlan2000` for 60 seconds per frame size (`64 B`, `1518 B`, `9000 B`).

![10G SFP28 Uplinks Full-Duplex Verification](data/2026-12-16-cx204y-snake-test/fig3-10g-fullduplex.svg)

| Uplink Pair & Method | Wire Size | Duration | Measured L1 Rate (CW / CCW) | Bidir PPS (2 Ports) | CW Frames | CCW Frames | Loss / Mismatch / Err / Q0 Drop | Peak Q0 Watermark | 2-Port L2 Volume | Novarq `FDMA_IRQ` | Result |
|---|---:|---:|---|---:|---:|---:|---:|---:|---:|---:|---|
| **R1 `Eth49 / Eth52`** (Ring) | **64 B** | 60.01 s | 10,000.5 / 10,000.8 Mbps | 29.76 Mpps | 892,415,357 | 892,414,412 | 0 / 0 / 0 / — | — | 228.46 GB | — | **PASS** |
| **R1 `Eth49 / Eth52`** (Ring) | **1518 B** | 60.01 s | 10,000.0 / 10,000.2 Mbps | 1.63 Mpps | 48,745,301 | 48,744,447 | 0 / 0 / 0 / — | — | 295.98 GB | — | **PASS** |
| **R1 `Eth49 / Eth52`** (Ring) | **9000 B** | 60.01 s | 9,999.3 / 9,999.5 Mbps | 0.28 Mpps | 8,311,377 | 8,310,458 | 0 / 0 / 0 / — | — | 299.19 GB | — | **PASS** |
| **`Eth50 / Eth51`** (AFI + Q0 WM) | **64 B** | 60.00 s | 9,990.5 / 9,990.5 Mbps | 29.73 Mpps | 891,960,008 | 891,960,008 | **0 / 0 / 0 / 0** | 512 B | 228.34 GB | 47 | **PASS** |
| **`Eth50 / Eth51`** (AFI + Q0 WM) | **1518 B** | 60.00 s | 9,990.2 / 9,990.2 Mbps | 1.62 Mpps | 48,715,012 | 48,715,012 | **0 / 0 / 0 / 0** | 1,536 B (`Eth51`) / 512 B (`Eth50`) | 295.80 GB | 47 | **PASS** |
| **`Eth50 / Eth51`** (AFI + Q0 WM) | **9000 B** | 60.00 s | 9,990.1 / 9,990.1 Mbps | 0.28 Mpps | 8,306,040 | 8,306,040 | **0 / 0 / 0 / 0** | 384 B | 299.02 GB | 48 | **PASS** |

The LAN9696 AFI hardware generator sustained **9,990.45 Mbps L1 per direction (14.867 Mpps/dir, 29.73 Mpps bidirectional)** at 64 B minimum frame size over 60 seconds — delivering **1,783,920,016 frames** through `Ethernet50`/`Ethernet51` (**`1,897,962,120` frames / `823.16 GB` L2** across the three 60 s trials, source `r3-10g-afi-fullduplex.json`) with **0 loss, 0 errors, 0 Q0 drops, peak Q0 watermark `384–1,536 B`, and only 47–48 FDMA interrupts per 60 s** (~0.8/s) on the generator host.

---

## 5. Long-Duration 64 B Stability Soak Tests

Small-packet (64 B) soak tests maximize packet-per-second stress on the AC5X forwarding pipeline, copper PHY links, thermal envelope, and SONiC control-plane daemons (`syncd`, `swss`, `pmon`, Redis counters polling).

### 5.1 Round 1 — 8-Hour Continuous 64 B Bidirectional Soak (Completed: PASS)

- **Window:** `2026-12-15 14:22:22 UTC` → `22:22:34 UTC` (actual active injection: `28,804.09 s` / `8.0011 h`)
- **Sampling:** Automated 5-minute checkpoints (97 checkpoints total), followed by clean stop, pipeline drain, and quiescent exact single-frame reconciliation across all 26 CX204Y ports and both Novarq 10G ports.

![8-Hour 64 B Stability Soak Telemetry](data/2026-12-16-cx204y-snake-test/fig4-soak-8h-telemetry.svg)

#### Hourly Telemetry Summary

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

#### Post-Drain Verification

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

### 5.3 Full 50-port L2 soak — 64 B bidirectional AFI (link loss, no final reconciliation)

**The generator recorded `63:29:26.4` of runtime. The last joint sample was at `43:57:30`.** The test used the 25 two-port VLANs and 24 RJ45 patch cables in §3.3, targeting 999 Mbps per direction. AFI sent non-IP unicast frames with EtherType `0x88B5`. This exercised L2 switching, not IP routing or TTL decrement.

| Time (UTC) | Elapsed | Observation |
|---|---:|---|
| Dec 16 10:14:50 | 00:00:00 | Both AFI flows started with all 50 CX204Y ports up. |
| Dec 16 13:47:56 | 03:33:00 | First observation of an increase of one in `IF_IN_ERRORS` on `Ethernet48`. |
| Dec 17 05:43:20 | 19:28:30 | Last sample before loss of IPv6 management connectivity: 667.307 TB. |
| Dec 18 02:01:30 | 39:46:30 | Polling resumed at 1,362.919 TB. Counter deltas give an average rate across the gap but cannot rule out short interruptions. |
| Dec 18 06:12:20 | 43:57:30 | Last valid host sample. No joint telemetry is available after this point. |
| Dec 19 ~01:44 | 63:29:26 | The Novarq watchdog detected both `sfp1` and `sfp4` down and stopped injection. |

At the last sample, cumulative TX was `235,328,851,059` frames CW and `235,328,864,061` CCW, with interval rates of `999.32` and `999.31 Mbps` respectively. All 50 CX204Y ports were up and aggregate RX+TX reached **1,506.156 TB**. Through that sample, Q0 drops had not increased, the highest observed shared watermark was 384 B, and the highest sampled AC5X and Novarq temperatures were 42.5 °C and 58.2 °C respectively.

**Verdict: incomplete, not a zero-loss pass.** Repeated alerts reported the same cumulative increment on `Ethernet48`, which stayed at one through the last sample. This counter alone cannot distinguish CRC, symbol or other receive errors. Novarq recorded no new port errors in the sampled interval, but there was no post-drain end-to-end or per-port reconciliation. The `470,657,715,120` frames represent combined TX at the last sample, not verified RX. The six finite trials in §3.3 have separate verdicts.

Sources: `r4-afi-soak-50p.log`, `r4-afi-soak-50p-status.json` (`final = null`) and Novarq `/status` (`elapsed_s = 228566.4`, `auto_stopped_reason = link_down(sfp1=down,sfp4=down)`).

---

## 6. Reproducibility Reference

### 6.1 CX204Y Full 50-Port Snake VLAN Setup

The 50-port snake topology is persisted in `/etc/sonic/config_db.json` (with the original default config backed up at `/etc/sonic/config_db.json.bak-orig`), with IPv6 disabled on front-panel ports at runtime to eliminate background MLD/RS traffic:

```bash
# Full 50-port snake VLANs (Vlan100–Vlan124, 25 two-port untagged isolated VLANs)
sudo config vlan add 100
sudo config vlan member add -u 100 Ethernet51
sudo config vlan member add -u 100 Ethernet1
for i in $(seq 1 23); do
  vid=$((100 + i))
  sudo config vlan add "$vid"
  sudo config vlan member add -u "$vid" "Ethernet$((2*i))"
  sudo config vlan member add -u "$vid" "Ethernet$((2*i + 1))"
done
sudo config vlan add 124
sudo config vlan member add -u 124 Ethernet48
sudo config vlan member add -u 124 Ethernet50

sudo config interface speed Ethernet50 10000
sudo config interface speed Ethernet51 10000
for i in $(seq 1 52); do
  sudo sysctl -qw "net.ipv6.conf.Ethernet${i}.disable_ipv6=1"
done
```

### 6.2 Novarq AFI Port & Flow Commands

```bash
# Configure standalone 10G ports (no bridge, IPv6 disabled)
ip link set sfp1 nomaster 2>/dev/null || true
ip link set sfp4 nomaster 2>/dev/null || true
sysctl -qw net.ipv6.conf.sfp1.disable_ipv6=1 net.ipv6.conf.sfp4.disable_ipv6=1
ip link set sfp1 mtu 9216 up
ip link set sfp4 mtu 9216 up
ethtool -s sfp1 speed 10000 duplex full autoneg off
ethtool -s sfp4 speed 10000 duplex full autoneg off

# Finite exact sweep: 999 Mbps L1 bidirectional 64 B (60 B no-FCS)
afi start sfp1 --frame-file /tmp/afi_f1_60.bin --bps 999000000 --seq 14866000
afi start sfp4 --frame-file /tmp/afi_f4_60.bin --bps 999000000 --seq 14866000
afi wait-done sfp1 --id 0 --timeout 30 --poll 0.1
afi wait-done sfp4 --id 1 --timeout 30 --poll 0.1

# Continuous soak (--seq 0 indefinite injection; always stop AFI before link changes)
afi start sfp1 --frame-file /tmp/afi_soak_f1.bin --bps 999000000 --seq 0
afi start sfp4 --frame-file /tmp/afi_soak_f4.bin --bps 999000000 --seq 0

# Always stop AFI flows before bringing down ports or unplugging cables
afi stop sfp1 --id 0
afi stop sfp4 --id 1
afi list   # Expect: "no flows configured"
```

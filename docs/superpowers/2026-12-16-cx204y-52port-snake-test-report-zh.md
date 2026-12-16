# Asterfusion CX204Y-48GT-M-S（SONiC Ubuntu 26.04 Rock）52 口硬件蛇形转发测试报告

- **日期：** 2026-12-16
- **被测设备（DUT）：** Asterfusion CX204Y-48GT-M-S（`arm64-asterfusion_cx204y_48gt_d-r0`，Marvell Prestera AC5X ASIC，48× 1G RJ45 + 4× 25G SFP28）
- **DUT 软件版本：** `SONiC.feat_resolute-cx204y-24gt.0-15c16b6d8`（Ubuntu 26.04 Resolute Rock 变体，Linux `7.0.0-1002-sonic`，官方 Marvell SAI `1.17.1-13`，已签名板级 ASK XML）
- **硬件发包仪：** Novarq Tactical 1000 v3（Microchip LAN9696 ASIC，Linux `7.4.0-rc6-next-20261209-tac1-afi`，硬件 AFI 快速注入引擎 `mchp_afi`，静态链接 aarch64 `afi` 工具）
- **图表与生成脚本：** [data/2026-12-16-cx204y-snake-test/](data/2026-12-16-cx204y-snake-test/)
- **英文版本：** [2026-12-16-cx204y-52port-snake-test-report-en.md](2026-12-16-cx204y-52port-snake-test-report-en.md)

---

## 0. 核心结论

Asterfusion CX204Y-48GT-M-S 的全部 **52 个前面板业务口**（48 个 1G RJ45 电口——包含两组 88E1780 时钟级联口 `Ethernet9–16` 与 `Ethernet41–48`——以及全部 4 个 SFP28 上行口 `Ethernet49–52`），已在 Ubuntu 26.04 Resolute SONiC Rock 镜像下，通过 Novarq Tactical 1000 v3 硬件发包仪配合两轮 L2 隔离 VLAN 蛇形（Snake）拓扑完成硬件线速验证。

| 测试项 | 覆盖端口 | 帧长 | 实测速率（L1 / 方向） | 聚合 L2 流量 | 校验帧数 | 丢包 / 错包 / 计数偏差 | 结果 |
|---|---|---|---|---:|---:|---:|---|
| **Round 1 RFC 2544 + 巨帧（桥环）** | `Eth1–24`、`Eth49`、`Eth52`（26 口） | 64 B – 9,000 B（8 档） | 1,000.0 Mbps | 1.53 TB | ~2.354 亿 | 0 / 0 / — | **PASS** |
| **Round 1 AFI 快速全帧长** | `Eth1–24`、`Eth49`、`Eth52`（26 口） | 64、256、512、1518、9000 B | 999.0 Mbps | 301.06 GB | 45,374,070 | **0 / 0 / 0** | **PASS** |
| **Round 1 10G 全双工（桥环）** | `Eth49`、`Eth52`（2× 10G） | 64、1518、9000 B（各 60 s） | 10,000.0 Mbps | 823.63 GB | 1,898,940,352 | **0 / 0 / 0** | **PASS** |
| **Round 1 8 小时 64 B 稳定性烤机（AFI）** | `Eth1–24`、`Eth49`、`Eth52`（26 口） | 64 B（连续 8.00 小时） | 999.31 Mbps | **142.55 TB** | **85,667,400,331** | **0 / 0 / 0** | **PASS** |
| **Round 2 AFI 快速全帧长** | `Eth25–48`、`Eth50`、`Eth51`（26 口） | 64、256、512、1518、9000 B | 999.0 Mbps | 301.06 GB | 45,374,070 | **0 / 0 / 0** | **PASS** |
| **Round 2 10G 全双工（AFI）** | `Eth50`、`Eth51`（2× 10G） | 64、1518、9000 B（各 60 s） | 9,990.0 Mbps | 823.16 GB | 1,897,962,120 | **0 / 0 / 0** | **PASS** |
| **Round 2 30 分钟 64 B 小包压测（AFI）** | `Eth25–48`、`Eth50`、`Eth51`（26 口） | 64 B（连续 30 分钟） | 999.32 Mbps | **8.93 TB** | **5,367,195,519** | **0 / 0 / 0** | **PASS** |

主要发现：

- **全 52 口零丢包覆盖：** 所有电口与 SFP28 上行口均在 64 B 最小帧（26 口聚合 77.3 Mpps；双 10G 口双向 29.7 Mpps）至 9,000 B 巨帧范围内全双工线速转发，零 CRC 错包、零丢包，且每口收发计数逐帧一致。
- **双组 64 B 持续压测稳定无衰减：** Round 1 连续 8.00 小时（**85,667,400,331 帧 / 142.55 TB L2**）与 Round 2 连续 30 分钟（**5,367,195,519 帧 / 8.93 TB L2**）满压测试中，全 52 个端口均做到 **0 丢包、0 错包、0 计数偏差**；AC5X 芯片温度稳定在 `36.0–39.0 °C`（远低于 `75 °C` 高温告警阈值），宿主可用内存无泄漏趋势，内核日志零新增告警。
- **零 CPU 硬件发包仪落地：** 移植 Microchip LAN9696 AFI 驱动后，Novarq 交换机可直接作为确定性双口硬件发包仪工作（64 B 与 9,000 B 均可稳定输出 9.99 Gbps / 14.87 Mpps 每口），同时宿主 CPU 负载维持 `0.00`，`sparx5-fdma` 中断仅约 2 次/秒（背景控制帧）。

---

## 1. 测试平台架构与接线拓扑

### 1.1 软硬件配置

| 组件 | 角色 | 硬件 / 芯片规格 | 软件与关键配置 |
|---|---|---|---|
| **Asterfusion CX204Y-48GT-M-S** | 被测交换机（DUT） | Marvell Prestera AC5X（ARM64），48× 1G RJ45 + 4× 25G SFP28 | `SONiC.feat_resolute-cx204y-24gt.0-15c16b6d8`（Ubuntu 26.04 Rock），Linux `7.0.0-1002-sonic`，官方 Marvell SAI `1.17.1-13`，MTU `9216`，SFP28 强制 `10G / autoneg off / fec none` |
| **Novarq Tactical 1000 v3** | 硬件发包仪与接收端 | Microchip LAN9696（单核 Cortex-A53 1 GHz，2 GB 内存），24× 1G + 4× 10G SFP+ | Ubuntu 24.04 Noble（`noble-lan969x`），Linux `7.4.0-rc6-next-20261209-tac1-afi`，`sfp1`/`sfp4` 独立模式（`10000Mb/s Full`、`autoneg off`、MTU `9000`），`/usr/local/bin/afi`（`be0de70-dirty`） |
| **线缆** | 物理互连 | 12 根 RJ45 短网线 + 2 根 10G SFP+ 无源 DAC | 分两轮（每轮 24× 1G + 2× 10G = 26 口）覆盖全部 52 个业务口 |
| **控制与采集面** | 编排与遥测 | 测试主机经 SSH（CX204Y `eth0`）与 USB 串口 + IPv6 HTTP（Novarq `mgmt`）接入 | CX204Y VLAN 仅修改运行态内存配置（`/etc/sonic/config_db.json` 保持未改）；DUT 经 Redis 管道采集 `COUNTERS_DB`，Novarq 采集 `ethtool -S --groups eth-mac` |

### 1.2 前面板物理接线与蛇形拓扑示意图

借助 12 根 RJ45 短网线与 2 根 10G SFP+ DAC，将 CX204Y 全部 52 个前面板口拆分为对称的两轮（每轮 26 口）。每轮中，外部 RJ45 短网线将前面板上下相邻的奇偶口成对直连（`1↔2`、`3↔4`…），而 AC5X ASIC 内部通过隔离的 untagged 2 口 VLAN 将每个偶口与下一个奇口相连（`2↔3`、`4↔5`…）。外部跳线与内部 VLAN 交替串联，迫使每个报文依次穿越全部 26 个活跃口，同时绝不构成 L2 广播环路。

![前面板物理接线与 L2 VLAN 蛇形拓扑示意图](data/2026-12-16-cx204y-snake-test/fig1-cabling-topology.svg)

### 1.3 单轮逻辑转发链

```mermaid
flowchart LR
    S1["Novarq sfp1<br/>10G AFI 收发"] <==>|"10G DAC"| U1["DUT 上行口 A<br/>R1: Eth49 · R2: Eth51"]
    U1 -.->|"Vlan1000 (R1)<br/>Vlan1001 (R2)"| P1["电口 A<br/>R1: Eth1 · R2: Eth48"]
    P1 <==>|"RJ45 #1"| P2["电口 B<br/>R1: Eth2 · R2: Eth47"]
    P2 -.->|"Vlan101 (R1)<br/>Vlan111 (R2)"| P3["电口 C<br/>R1: Eth3 · R2: Eth46"]
    P3 <==>|"RJ45 #2..#11<br/>+ Vlan102..110"| P4["电口 Y<br/>R1: Eth23 · R2: Eth26"]
    P4 <==>|"RJ45 #12"| P5["电口 Z<br/>R1: Eth24 · R2: Eth25"]
    P5 -.->|"Vlan1001 (R1)<br/>Vlan1000 (R2)"| U2["DUT 上行口 B<br/>R1: Eth52 · R2: Eth50"]
    U2 <==>|"10G DAC"| S4["Novarq sfp4<br/>10G AFI 收发"]
```

### 1.4 端口、跳线与隔离 VLAN 映射表

| 连接类型 | Round 1（`Eth1–24` + `Eth49/52`） | Round 2（`Eth25–48` + `Eth50/51`） | 说明 |
|---|---|---|---|
| **10G DAC #1** | `Novarq sfp1` ↔ `CX204Y Ethernet49` | `Novarq sfp1` ↔ `CX204Y Ethernet51` | 10G、`autoneg off`、`fec none`、MTU 9216/9000 |
| **10G DAC #2** | `Novarq sfp4` ↔ `CX204Y Ethernet52` | `Novarq sfp4` ↔ `CX204Y Ethernet50` | 10G、`autoneg off`、`fec none`、MTU 9216/9000 |
| **出入口隔离 VLAN** | `Vlan1000`：`{Eth49, Eth1}`<br/>`Vlan1001`：`{Eth24, Eth52}` | `Vlan1000`：`{Eth50, Eth25}`<br/>`Vlan1001`：`{Eth48, Eth51}` | untagged 隔离 VLAN（`ASIC_VLAN=14`、`ASIC_VLAN_MEMBER=26`） |
| **中间串联 VLAN（`101–111`）** | `Vlan101` `{2,3}`、`Vlan102` `{4,5}` … `Vlan111` `{22,23}` | `Vlan101` `{26,27}`、`Vlan102` `{28,29}` … `Vlan111` `{46,47}` | 每轮 11 个 untagged 2 口隔离 VLAN |
| **外部 RJ45 短网线（#1–#12）** | `1↔2`、`3↔4`、`5↔6`、`7↔8`、`9↔10`、`11↔12`、`13↔14`、`15↔16`、`17↔18`、`19↔20`、`21↔22`、`23↔24` | `25↔26`、`27↔28`、`29↔30`、`31↔32`、`33↔34`、`35↔36`、`37↔38`、`39↔40`、`41↔42`、`43↔44`、`45↔46`、`47↔48` | `9–16`（R1）与 `41–48`（R2）分别覆盖两组 88E1780 时钟级联口 |
| **10G 直通测试 VLAN** | `Vlan2000`：`{Eth49, Eth52}`（临时） | `Vlan2000`：`{Eth50, Eth51}`（临时） | 10G 测完即恢复回 `Vlan1000`/`Vlan1001` |

---

## 2. 硬件发包方案

本次验证在 Novarq Tactical 1000 v3（LAN9696 ASIC）上先后使用了两种纯硬件转发/发包机制：

### 2.1 主方案：Microchip LAN9696 AFI 硬件包生成器

Novarq 运行自编译移植的 Linux `7.4` 内核，启用 Microchip AFI（Automatic Frame Injector，`mchp_afi` Generic Netlink）驱动。AFI 劫持 CPU 注入的单帧模板至 LAN9696 片上缓存，由最多 16 条硬件延迟触发注入（DTI）引擎直接以最高 10 Gbps 的精确 Layer-1 速率在 ASIC 内重复发包：

- **零 CPU 硬件接收丢弃（Hardware RX Sink）：** `sfp1` 与 `sfp4` 均脱离网桥独立运行（`nomaster`）。`sfp1` 发送自定义单播帧（`SMAC=02:aa:00:00:00:01`、`DMAC=02:bb:00:00:00:02`、`EtherType=0x88b5`），`sfp4` 同时反向发包。穿过 CX204Y 蛇形链路到达对端独立口后，因目的 MAC 非本口 MAC，LAN9696 在 MAC 硬件计数（`ethtool -S --groups eth-mac`：`FramesReceivedOK` 扣除组播/广播）后直接在 ASIC 内丢弃、不上送 CPU（`sparx5-fdma` 中断保持约 2 次/秒，仅含背景 LLDP/控制帧，CPU 负载 `0.00`）。
- **逐帧精确核对：** 有限帧长测试通过 `--seq N` 让 31 位硬件计数器（`AFI_DTI_CNT`）发送精确序列倍数（`seq_actual`）。经 `afi wait-done` 与 `afi stop` 后，将 CX204Y 全部 26 口的 `SAI_PORT_STAT_IF_IN_UCAST_PKTS` / `OUT_UCAST_PKTS` 与 `seq_actual` 及 Novarq 硬件单播计数逐口比对，实现 **1 帧不差的零丢包校验**。
- **晶振频偏裕量（`99.9%` L1）：** 面对 10G→1G 电口收敛或跨设备独立晶振（±100 ppm），AFI 分别按 **`999.0 Mbps` L1**（1G 蛇形）和 **`9,990.0 Mbps` L1**（10G 全双工）限速，既压满 >99.9% 线速，又避免晶振微小频差引发队列缓积。
- **巨帧 Netlink 缓冲区修复：** 用户态 `afi.c` 原调用 `nlmsg_alloc()` 仅分配默认 4 KB 页缓冲，导致超过 4 KB 的巨帧在构造消息阶段报错（尽管内核 `AFI_NL_FRAME_MAX = 10240` 已放开）。修改为 `nlmsg_alloc_size(AFI_FRAME_MAX + 1024)` 重编静态 `afi` 后，1G 与 10G 均顺利解锁 9,000 B 巨帧。
- **安全约束：** 驱动 `sparx5_phylink_mac_link_down()` 不会在端口 down 时自动停掉运行中的 DTI 流；所有脚本的 `finally` 块、信号处理及看门狗均强制在停口或拔线前执行 `afi stop`。

### 2.2 对比基线：LAN9696 硬件网桥自循环环（Round 1 早期基线）

在装入 AFI 内核之前，Round 1 的 8 档完整 RFC 2544 扫描和 `Ethernet49`/`Ethernet52` 10G 全双工测试采用 Novarq 硬件网桥（关闭泛洪 + 静态 FDB）注入种子帧实现 100.0% 硬件线速自循环（1,000.0 Mbps / 10,000.0 Mbps）。停止时通过拆桥清空环路，会产生约 20–90 帧的端口排空微差。两套方案测得的线速转发能力完全吻合，而 AFI 方案消除了拆环误差，可做到全链路逐帧 1:1 校验。

---

## 3. 全帧长 1G 蛇形测试结果（覆盖全 52 口）

从 64 B 最小帧到 9,000 B 巨帧，CX204Y-48GT-M-S 在两轮测试中均以 26 口全双工 1G 线速（单轮聚合 52 Gbps L1）零丢包转发。64 B 帧下 26 口聚合包转发率达 **77.38 Mpps**（包转发压力是 9,000 B 巨帧的 **107 倍**）；L2 有效吞吐随 20 B 物理层开销占比下降，从 64 B 时的 **39.60 Gbps** 平滑升至 9,000 B 时的 **51.79 Gbps**（99.6% L2 效率）。

![26 口 1G 蛇形链路各帧长转发率与 L2 有效吞吐量](data/2026-12-16-cx204y-snake-test/fig2-1g-snake-framesizes.svg)

### 3.1 Round 1 完整 RFC 2544 + 9,000 B 巨帧线速扫描（硬件桥环）

测试对象：`Ethernet1–24`、`Ethernet49`、`Ethernet52`，100.0% 1G 全双工线速（日志 `r1-rfc2544.log`，累计 **1.53 TB L2**）：

| 线速帧长（L2 含 FCS） | 时长 | 实测 L1 速率（CW / CCW） | 单向帧率（fps） | CX204Y 26 口聚合速率 | CX204Y 单口单播范围（min..max） | 26 口聚合 L2 流量 | 错包 / 丢包口数 | 结果 |
|---:|---:|---|---:|---:|---|---:|---:|---|
| **64 B** | 60 s | 1,000.0 / 1,000.0 Mbps | 1,488,100 | **77.38 Mpps** / 39.60 Gbps | 89,241,411 .. 89,241,434 | 297.00 GB | 0 | **PASS** |
| **128 B** | 15 s | 1,000.0 / 1,000.0 Mbps | 844,600 | 43.92 Mpps / 44.89 Gbps | 12,644,580 .. 12,644,630 | 84.16 GB | 0 | **PASS** |
| **256 B** | 15 s | 1,000.0 / 1,000.0 Mbps | 452,900 | 23.55 Mpps / 48.13 Gbps | 6,779,230 .. 6,779,289 | 90.25 GB | 0 | **PASS** |
| **512 B** | 15 s | 1,000.0 / 1,000.0 Mbps | 235,000 | 12.22 Mpps / 49.93 Gbps | 3,516,232 .. 3,516,310 | 93.62 GB | 0 | **PASS** |
| **1024 B** | 15 s | 1,000.0 / 1,000.0 Mbps | 119,700 | 6.23 Mpps / 50.87 Gbps | 1,791,436 .. 1,791,518 | 95.39 GB | 0 | **PASS** |
| **1280 B** | 15 s | 1,000.0 / 1,000.0 Mbps | 96,200 | 5.00 Mpps / 51.06 Gbps | 1,438,293 .. 1,438,378 | 95.74 GB | 0 | **PASS** |
| **1518 B** | 60 s | 1,000.0 / 1,000.0 Mbps | 81,275 | 4.23 Mpps / 51.29 Gbps | 4,872,926 .. 4,873,013 | 384.65 GB | 0 | **PASS** |
| **9000 B** | 60 s | 1,000.0 / 1,000.0 Mbps | 13,859 | 0.72 Mpps / **51.79 Gbps** | 829,897 .. 829,989 | 388.41 GB | 0 | **PASS** |

### 3.2 Round 1 与 Round 2 逐帧精确双向 AFI 扫描

两轮 26 口均使用 LAN9696 AFI 在 **999.0 Mbps L1 / 方向**（每档 ~10.03 s，精确 `--seq`）独立完成验证。全部 10 组测试（5 档帧长 × 2 轮 = 52 个独立端口）中，**CX204Y 每个端口的收发单播计数均与 `seq_actual` 一帧不差（`exact_mismatches = 0`）**：

| 线速帧长 | L1 速率（每向） | 单向精确帧数（`seq_actual`） | R1 端到端丢包（CW / CCW） | R1 CX204Y 26 口偏差 / 错包 | R2 端到端丢包（CW / CCW） | R2 CX204Y 26 口偏差 / 错包 | 单轮聚合 L2 | Novarq `FDMA_IRQ`（R1 / R2） | 结果 |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---|
| **64 B** | 999.00 Mbps | 14,866,050 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 49.47 GB | 18 / 51 | **PASS** |
| **256 B** | 999.00 Mbps | 4,524,000 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 60.22 GB | 14 / 21 | **PASS** |
| **512 B** | 999.00 Mbps | 2,347,039 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 62.49 GB | 51 / 13 | **PASS** |
| **1518 B** | 999.00 Mbps | 812,032 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 64.10 GB | 22 / 16 | **PASS** |
| **9000 B** | 999.00 Mbps | 138,414 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 64.78 GB | 18 / 19 | **PASS** |

---

## 4. 全四口 SFP28 上行口 10G 全双工线速验证

由于 1G 电口蛇形链路会将上行口吞吐限制在 1 Gbps，额外将全部四个 25G SFP28 口（`Ethernet49–52`，配置 `10G / autoneg off / fec none`）分两组临时切入隔离 `Vlan2000`，逐一进行 **64 B / 1518 B / 9000 B 各 60 秒的 10G 全双工线速压测**。

![全四口 10G SFP28 上行口全双工验证对比](data/2026-12-16-cx204y-snake-test/fig3-10g-fullduplex.svg)

| 上行口组与方案 | 线速帧长 | 时长 | 实测 L1 速率（CW / CCW） | 双向帧率（双口合计） | CW 帧数 | CCW 帧数 | 丢包 / 偏差 / 错包 | 双口聚合 L2 | Novarq `FDMA_IRQ` | 结果 |
|---|---:|---:|---|---:|---:|---:|---:|---:|---:|---|
| **R1 `Eth49 / Eth52`**（桥环） | **64 B** | 60.01 s | 10,000.5 / 10,000.8 Mbps | 29.76 Mpps | 892,415,357 | 892,414,412 | 0 / 0 / 0 | 228.46 GB | — | **PASS** |
| **R1 `Eth49 / Eth52`**（桥环） | **1518 B** | 60.01 s | 10,000.0 / 10,000.2 Mbps | 1.63 Mpps | 48,745,301 | 48,744,447 | 0 / 0 / 0 | 295.98 GB | — | **PASS** |
| **R1 `Eth49 / Eth52`**（桥环） | **9000 B** | 60.01 s | 9,999.3 / 9,999.5 Mbps | 0.28 Mpps | 8,311,377 | 8,310,458 | 0 / 0 / 0 | 299.19 GB | — | **PASS** |
| **R2 `Eth50 / Eth51`**（AFI） | **64 B** | 60.00 s | 9,990.3 / 9,990.3 Mbps | 29.73 Mpps | 891,960,008 | 891,960,008 | **0 / 0 / 0** | 228.34 GB | 97 | **PASS** |
| **R2 `Eth50 / Eth51`**（AFI） | **1518 B** | 59.99 s | 9,990.7 / 9,990.7 Mbps | 1.62 Mpps | 48,715,012 | 48,715,012 | **0 / 0 / 0** | 295.80 GB | 88 | **PASS** |
| **R2 `Eth50 / Eth51`**（AFI） | **9000 B** | 60.00 s | 9,989.6 / 9,989.6 Mbps | 0.28 Mpps | 8,306,040 | 8,306,040 | **0 / 0 / 0** | 299.02 GB | 156 | **PASS** |

值得注意的是，LAN9696 AFI 在 64 B 最小包下也能直接打满 **9,990.29 Mbps L1 / 方向（14.866 Mpps/向，双向 29.73 Mpps）**，60 秒内让 **1,783,920,016 帧** 零丢包、零错包穿越 `Ethernet50`/`Ethernet51`，发包侧仅触发 **97 次** FDMA 中断。

---

## 5. 长时 64 B 小包稳定性烤机测试

64 B 最小包长时满载可持续最大化 AC5X 转发流水线（26 口聚合 ~77.3 Mpps）、电口 PHY 链路、整机热稳态及 SONiC 控制面进程（`syncd`、`swss`、`pmon`、Redis 计数轮询）的长期压力。

### 5.1 Round 1 — 8 小时 64 B 双向持续烤机（已完成：PASS）

- **测试窗口：** `2026-12-15 14:22:22 UTC` → `22:22:34 UTC`（实际持续发流 `28,804.09 s` / `8.0011 h`）
- **采集粒度：** 每 5 分钟自动采样（共 97 个检查点），结束后优雅停流并静默排空，对 CX204Y 全 26 口与 Novarq 双 10G 口执行逐帧精确核对。

![Round 1 8 小时 64 B 稳定性烤机时序曲线](data/2026-12-16-cx204y-snake-test/fig4-soak-8h-telemetry.svg)

#### 逐小时关键节点数据

| 已运行时长 | 区间 L1 速率（CW / CCW） | 累计 CW 帧数 | 累计 CCW 帧数 | CX204Y 26 口聚合 L2 | 错包 / Down 口 | Novarq `FDMA_IRQ` | AC5X / Novarq 温度 | CX204Y / Novarq 可用内存 |
|---:|---|---:|---:|---:|---|---:|---|---|
| **1.00 h** | 999.31 / 999.31 Mbps | 5,353,502,973 | 5,353,511,619 | 17.83 TB | 0 / 0 | 7,289 | 37.0 °C / 56.1 °C | 1,835 / 1,850 MB |
| **2.00 h** | 999.31 / 999.31 Mbps | 10,706,951,396 | 10,706,961,271 | 35.65 TB | 0 / 0 | 17,076 | 36.5 °C / 55.9 °C | 1,833 / 1,850 MB |
| **3.00 h** | 999.31 / 999.31 Mbps | 16,060,402,303 | 16,060,411,636 | 53.47 TB | 0 / 0 | 25,866 | 36.5 °C / 55.8 °C | 1,747 / 1,851 MB |
| **4.00 h** | 999.31 / 999.31 Mbps | 21,413,853,903 | 21,413,863,139 | 71.28 TB | 0 / 0 | 33,991 | 36.5 °C / 55.9 °C | 1,831 / 1,847 MB |
| **5.00 h** | 999.31 / 999.32 Mbps | 26,767,311,076 | 26,767,320,416 | 89.10 TB | 0 / 0 | 41,937 | 36.0 °C / 55.6 °C | 1,844 / 1,848 MB |
| **6.00 h** | 999.31 / 999.31 Mbps | 32,120,764,510 | 32,120,773,102 | 106.93 TB | 0 / 0 | 50,047 | 36.0 °C / 55.5 °C | 1,654 / 1,848 MB |
| **7.00 h** | 999.31 / 999.31 Mbps | 37,474,216,969 | 37,474,226,854 | 124.74 TB | 0 / 0 | 58,163 | 36.0 °C / 55.4 °C | 1,706 / 1,848 MB |
| **8.00 h** | 999.31 / 999.31 Mbps | 42,827,669,964 | 42,827,679,331 | 142.54 TB | 0 / 0 | 66,286 | 36.0 °C / 55.6 °C | 1,828 / 1,849 MB |
| **终检（停流排空）** | **999.311 / 999.311 Mbps** | **42,833,701,020** | **42,833,699,311** | **142.5507 TB** | **0 / 0（0 偏差）** | **66,310** | **36.0 °C / 55.5 °C**（峰值 37.0 / 56.3） | **1,841 / 1,849 MB** |

#### 停流终检核对

- **CW 方向（`sfp1 → Eth49 → Eth1..24 → Eth52 → sfp4`）：** 发 `42,833,701,020` 帧 → 收 `42,833,701,020` 帧（**丢包 0**）
- **CCW 方向（`sfp4 → Eth52 → Eth24..1 → Eth49 → sfp1`）：** 发 `42,833,699,311` 帧 → 收 `42,833,699,311` 帧（**丢包 0**）
- **CX204Y 全 26 口逐帧校验：** 全部 26 个端口的 `IF_IN_UCAST_PKTS` / `IF_OUT_UCAST_PKTS` 与 CW/CCW 精确总数完全吻合（**`exact_mismatches = 0`**），`err_ports = 0`，`down_ports = []`，`dmesg` 新增 0 行。
- **热稳态与内存健康：** AC5X 温度全程稳定在 `36.0–37.0 °C`（高温告警阈值 `75 °C`、临界阈值 `95 °C`）；CX204Y 可用内存从起跑 `1,856.7 MB` 到结束 `1,841.2 MB`（约 150 MB 的周期性波动为 SONiC 遥测与 Redis 轮询缓冲的正常回收，8 小时无持续下降趋势）。

### 5.2 Round 2 — 30 分钟 64 B 双向持续压测（已完成：PASS）

- **测试范围：** `Ethernet25–48`（含 88E1780 时钟级联组 `Ethernet41–48`）+ `Ethernet50`/`Ethernet51`
- **测试窗口：** `2026-12-16 00:18:17 UTC` → `00:48:29 UTC`（实际持续发流 `1,804.61 s` / `0.5013 h`，共 7 个检查点 + 停流静默排空逐帧核对）

| 已运行时长 | 区间 L1 速率（CW / CCW） | 累计 CW 帧数 | 累计 CCW 帧数 | CX204Y 26 口聚合 L2 | 错包 / Down 口 | Novarq `FDMA_IRQ` | AC5X / Novarq 温度 | CX204Y / Novarq 可用内存 |
|---:|---|---:|---:|---:|---|---:|---|---|
| **5 min** | 999.31 / 999.31 Mbps | 446,170,513 | 446,184,283 | 1.50 TB | 0 / 0 | 552 | 39.0 °C / 55.9 °C | 1,759 / 1,845 MB |
| **10 min** | 999.31 / 999.31 Mbps | 892,290,703 | 892,303,269 | 2.98 TB | 0 / 0 | 1,117 | 39.0 °C / 55.9 °C | 1,831 / 1,845 MB |
| **15 min** | 999.31 / 999.32 Mbps | 1,338,413,899 | 1,338,427,571 | 4.48 TB | 0 / 0 | 1,704 | 39.0 °C / 55.9 °C | 1,702 / 1,845 MB |
| **20 min** | 999.31 / 999.31 Mbps | 1,784,534,226 | 1,784,547,593 | 5.96 TB | 0 / 0 | 2,248 | 39.0 °C / 55.9 °C | 1,835 / 1,845 MB |
| **25 min** | 999.31 / 999.31 Mbps | 2,230,655,264 | 2,230,667,895 | 7.44 TB | 0 / 0 | 2,807 | 39.0 °C / 56.0 °C | 1,820 / 1,837 MB |
| **30 min** | 999.31 / 999.31 Mbps | 2,676,775,816 | 2,676,788,409 | 8.93 TB | 0 / 0 | 3,331 | 39.0 °C / 56.0 °C | 1,823 / 1,837 MB |
| **终检（停流排空）** | **999.318 / 999.317 Mbps** | **2,683,598,942** | **2,683,596,577** | **8.9310 TB** | **0 / 0（0 偏差）** | **3,352** | **39.0 °C / 55.9 °C**（峰值 39.0 / 56.0） | **1,818 / 1,837 MB** |

- **CW 方向（`sfp1 → Eth51 → Eth48..25 → Eth50 → sfp4`）：** 发 `2,683,598,942` 帧 → 收 `2,683,598,942` 帧（**丢包 0**）
- **CCW 方向（`sfp4 → Eth50 → Eth25..48 → Eth51 → sfp1`）：** 发 `2,683,596,577` 帧 → 收 `2,683,596,577` 帧（**丢包 0**）
- **CX204Y 全 26 口逐帧校验：** 全部 26 个端口精确吻合（**`exact_mismatches = 0`**），`err_ports = 0`，`down_ports = []`，`dmesg` 新增 0 行，`afi list` 返回 `no flows configured`。

---

## 6. 复现参考命令

### 6.1 CX204Y 运行态隔离 VLAN 配置（不落盘）

所有测试 VLAN 与 SFP28 速率变更均只在运行态 `CONFIG_DB` 中生效（不执行 `config save`），保留原始 `/etc/sonic/config_db.json` 不变（测试前已备份至 `/etc/sonic/config_db.json.orig-before-snake`）。

```bash
# 示例：Round 2 蛇形 VLAN 配置（Ethernet25-48 + Ethernet50/51）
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

### 6.2 Novarq AFI 独立口与发包命令

```bash
# 配置独立 10G 口（脱离网桥）
ip link set sfp1 nomaster 2>/dev/null || true
ip link set sfp4 nomaster 2>/dev/null || true
ip link set sfp1 mtu 9000 up
ip link set sfp4 mtu 9000 up
ethtool -s sfp1 speed 10000 duplex full autoneg off
ethtool -s sfp4 speed 10000 duplex full autoneg off

# 示例：999 Mbps L1 双向 64 B（不含 FCS 60 B）精确有限帧测试
afi start sfp1 --frame-file /tmp/afi_f1_60.bin --bps 999000000 --seq 14866000
afi start sfp4 --frame-file /tmp/afi_f4_60.bin --bps 999000000 --seq 14866000
afi wait-done sfp1 --id 0 --timeout 30 --poll 0.1
afi wait-done sfp4 --id 1 --timeout 30 --poll 0.1

# 停口或拔线前务必先停 AFI 流
afi stop sfp1 --id 0
afi stop sfp4 --id 1
afi list   # 确认返回 "no flows configured"
```

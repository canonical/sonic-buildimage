# 2A 五个容器的真实依赖（sonic-gnmi / teamd / macsec / nat / sflow）

**采集日期**：2026-11-30
**对应设计**：`docs/superpowers/specs/2026-11-30-chiselled-rocks-batch2-design-zh.md`
**对应计划**：`docs/superpowers/plans/2026-11-30-chiselled-rocks-batch2a-plan-zh.md` Task 3–4

## 1 · 采集

| 项 | 内容 |
|---|---|
| broadcom | dut2（Dell S5232F），镜像 `HEAD.0-8b4c9d5b9`，只采 trace |
| VS | 本机 KVM 虚拟机，镜像 `202605_resolute.0-7a081af43`；rootfs 从这里导出 |
| 功能 | 采集前用 `tools/features.sh enable` 打开 NAT、sFlow，并在 dut2 的 Ethernet8 上挂了 MACsec profile（端口 oper down，wpa_supplicant 没有被拉起，只做静态分析） |
| 路径 | hostcmds、restart、reload、cold、warm，外加 `mgmt`（`tools/mgmt-replay.sh` 回放 sonic-mgmt 在这些容器里执行的命令） |
| 基线 | 见 `traces/{dut2,vs}/baseline.md`。两台的 warm 在改动前就失败（swss、snmp、sflow 起不来），不参与验收 |
| 静态 | `analyze.py` 在**去掉了不保留的自建 deb 文件**的 rootfs 上求 ELF 闭包（`keep-debs.txt`），`pick-slices.py` 取有证据的包对应的 slice，`analyze.py minimise` 去掉 essential 已带进的 slice；再按第一批的约定，把自建 ELF 直接链接的库的 slice 显式列出（`tools/direct-libs.py`） |
| 校验 | 每份 slice 清单在“`sonic-26.04` + 设计 6.1 的九个 PR + conntrack、dmidecode”上 `chisel cut` 成功；cut 出的 rootfs 加上保留的自建 deb，用 `tools/closure-check.sh` 确认每个 ELF 的 `DT_NEEDED` 都能找到（被过滤的程序除外） |

## 2 · 结论

| | sonic-gnmi | teamd | macsec | nat | sflow |
|---|---|---|---|---|---|
| slice 数（配方里的 cut 列表） | 43 | 51 | 48 | 45 | 47 |
| 新写的 slice | — | — | — | conntrack（#1536，26.10 #1537） | dmidecode（#1538，26.10 #1539） |
| 用到的待合并 PR | #1104、#1525 | #1104、#1525 | #1104、#1525 | #1104、#1525、#1536 | #1104、#1525、#1538 |
| Python | 五个都保留 install-python（config-engine 的 wheel）和 python3-libyang、python3-swsscommon：gnmi 的 `start.sh` 要 `sonic-cfggen`；其余四个运行期只用 `sonic_py_common` 与 swsscommon，但 `config syslog rate-limit-feature enable` 会在容器里启动 containercfgd（它运行 `sonic-cfggen`），见第 3 节 | | | | |
| prime 过滤 | — | `usr/bin/orchagent` | `orchagent`、`teamsyncd`、`tlm_teamd` | 同 macsec | 同 macsec |

slice 清单：`reports/<容器>.slices.txt`；每个包的证据：`reports/<容器>.md`。删除项见 `REMOVALS-zh.md`。

## 3 · 值得注意的发现

- **swss deb 里不运行的程序**：除了设计 6.2 的 orchagent，macsec、nat、sflow 里的 `teamsyncd`、`tlm_teamd` 也只是随 swss deb 解包进来，链接 libteam/libteamdctl，这三个容器既不运行它们，也不需要 libteam。按同样的理由在 prime 里过滤，不再解包 libteam5、libteamdctl0。
- **libsairedis、libsaimetadata、libnexthopgroup**：只有 orchagent 链接前两个，libnexthopgroup 没有任何消费者；随 orchagent 一起去掉。
- **swss 的命令执行走 `/bin/sh`**（swss-common `exec()` 用 `popen`）：teamd、nat、sflow 的 trace 里有 `/bin/sh`；macsec 的 macsecmgrd 用它拉起 `wpa_supplicant`/`wpa_cli`，trace 没覆盖到（端口没 up），静态补 `dash_bins`。
- **sflow 的 hsflowd 由 `service hsflowd restart` 启动**（sflowmgrd 里写死），init 脚本用到 awk、egrep、head、tr、run-parts、blkid、start-stop-daemon、basename、env、dmidecode。`init-system-helpers_service` 的 essential 带进了 `systemd_standard`，sflow 因此比其他几个大；其中 `libsystemd-core-259.so` 缺 `libsystemd-shared-259.so`，但没人加载它（上游 SDF 的问题，不影响本容器）。
- **sflowtool**：运行期不用，但 sonic-mgmt 的 sflow 测试在容器里执行 `/usr/bin/sflowtool`，按设计 4.4 保留。`psample` 没有消费者，删除。
- **审查补上的（2026-11-30 终审）**，trace 与 ELF 闭包都看不到：
  - **containercfgd**：`config syslog rate-limit-feature enable` 会 `docker cp` 一个 pebble layer 进容器并 `pebble start containercfgd`（`host-callers.txt` 里 `config/syslog.py:606-608`）；五个 manifest 都声明 `"support-rate-limit": true`，sonic-mgmt 的 `syslog/test_syslog_rate_limit.py` 会测它。最初 teamd、macsec、nat、sflow 只留了最小 Python，containercfgd 和 `sonic-cfggen` 都没了；恢复了与 radv 相同的 install-python。**第一批的 eventd 有同样的缺口**（镜像里没有 `/usr/bin/containercfgd`，manifest 同样声明支持），本批未改。
  - **nsenter**（gnmi）：telemetry 用 `nsenter --target 1` 在 host 上执行命令（`src/sonic-gnmi/pkg/exec/command.go`、`show_client/show_common.go`，gNOI SetPackage、Debug、部分 SHOW）；补 `util-linux_namespace`。Go 程序调用的命令名不出现在 `DT_NEEDED` 里。
  - **macsec 的 `/etc/wpa_supplicant.conf` 与 `/cli/` 插件**：原配方 `source: .` 原样带进镜像（Dockerfile.j2 也 COPY 它们），新配方的 stage 白名单漏了。macsecmgrd 用这个 conf 调 `wpa_cli interface_add`；sonic-package-manager 安装时按 manifest 从镜像里取 CLI 插件。已加进白名单。
  - **sflow 的 `/usr/bin/awk`**：hsflowd 的 init 脚本用 awk 解析 dmidecode、blkid 的输出；`mawk_bins` 不带 `awk` 这个名字（原镜像靠 alternatives），换成带 `/usr/bin/awk` 的 `gawk_bins`。
  - **libjansson4**：macsec、nat、sflow 里只有被过滤的 tlm_teamd 用它，删掉。
- **jq**：五个容器都保留 `jq_bins`，消费者是 `readiness_probe.sh`（与第一批相同的理由）。
- **socat、sonic-eventd**：五个容器都没有消费者，删除（与第一批一致）。

## 4 · 自建同名包的补丁复核（设计第 2 节）

| 包 | SONiC 补丁 | resolute archive 版是否包含 | 结论 |
|---|---|---|---|
| libteam（libteam5、libteamdctl0、libteam-utils） | `src/libteam/patch/` 下的 SONiC 补丁（去掉冗余日志、LACP 立即更新、单成员 fallback 等） | 否（SONiC 专有） | 保留自建 |
| wpasupplicant | `src/wpasupplicant/sonic-wpa-supplicant` 是 SONiC 的 MACsec 分支 | 否 | 保留自建 |

## 5 · 已知覆盖缺口

- `/etc/gnutls/config` 没有 slice 覆盖，同第一批（可选配置，缺省时 gnutls 用内建默认值）。
- macsec 的 wpa_supplicant 没有动态证据（dut2 没有对端，VS 不跑 MACsec），只做了静态闭包。
- dut2 的 reload trace 对 teamd、macsec、sflow 几乎是空的；VS 的 reload 与两台的 cold 覆盖了同样的启动路径。

## 6 · `_daemon_`

五个容器都只建过 syslog 用户（rsyslog 不降权，日志属主 `root:adm`），按设计 6.5 换成 `_daemon_`（584792）。验证结果见第 7 节。

## 7 · 验证结果

| | sonic-gnmi | teamd | macsec | nat | sflow |
|---|---|---|---|---|---|
| `target/*.gz`（Dockerfile 镜像 → rock） | 148 MB → 103 MB | 110 MB → 57 MB | 112 MB → 57 MB | 111 MB → 57 MB | 111 MB → 63 MB |
| 导出 rootfs（VS 上的旧 rock → 新 rock） | 390 MB → 285 MB | 285 MB → 160 MB | 288 MB → 161 MB | 277 MB → 161 MB | 275 MB → 178 MB |
| 本机镜像检查（`tools/image-check.sh`） | PASS | PASS | PASS | PASS | PASS |
| dut2：替换后、restart、reload、cold 各跑一次 `tools/validate.sh` | 0 FAIL | 0 FAIL | 0 FAIL | 0 FAIL | 0 FAIL |
| VS：同上 | 0 FAIL | 0 FAIL | 0 FAIL | 0 FAIL | 0 FAIL |
| `vs_rock_runtime_check.sh`（全部 rock） | restart、reload、cold 之后，dut2、VS 都是 all checks passed | | | | |

`validate.sh` 检查：
- pebble 服务都 active；
- host 侧命令（`hostcmds.sh`）和 sonic-mgmt 用到的命令能执行；
- `logger` 与 `sonic_py_common.logger` 的日志到达 host 的 `/var/log/syslog`；
- readiness probe；
- `config syslog rate-limit-feature enable` + `rate-limit-container` 之后，containercfgd 起来并改写了容器的 `rsyslog.conf`（teamd、macsec 是 per-ASIC 功能，单 ASIC 上 CLI 不作用于它们，记 SKIP；另外确认了它们的 containercfgd 能 import、`sonic-cfggen` 能运行）；
- 每个容器的功能：gnmi 的 telemetry 在监听、teamdctl state、wpa_supplicant/wpa_cli 能加载、`iptables -t nat -L` 与 `conntrack -C`、hsflowd 与 sflowtool；
- 日志里没有加载器或 import 错误、没有新增 Traceback。

原镜像上先跑过一遍（不含 rate-limit 项），dut2、VS 都是 0 FAIL。采集与验证时 NAT、sFlow 打开（`tools/features.sh`），结束后已恢复两台的配置。

验证与审查中发现、已经补上的：

- 脚本的 `#!/usr/bin/env bash` 由内核加载 `env`，不经过 `execve`，trace 看不到。gnmi 在 dut2 上第一次替换时 `start.sh` 起不来，补了 `coreutils_env`（gnmi、teamd、macsec、nat），并在 `image-check.sh` 里加了 shebang 检查。
- `generate_dump` 会 `docker exec <容器> mkdir`，macsec、sflow 的 trace 没记到，补了 `coreutils_mkdir`。
- 终审发现的 containercfgd、nsenter、macsec 的 conf 与 CLI 插件、sflow 的 awk、多余的 libjansson4，见第 3 节；`image-check.sh` 已加对应检查。

`_daemon_`：五个 rock 都换成了 `_daemon_`，没有回退。镜像里没有 uid 999 / gid 1001 的文件，rsyslog 日志照常到达 host。

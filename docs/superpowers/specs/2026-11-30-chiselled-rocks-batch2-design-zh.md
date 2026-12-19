# 剩余 rocks 的 chisel 批次设计：按“最少新 slice、最多 fully chiselled rock”排序

**日期**：2026-11-30
**代码分支**：`canonical/sonic-buildimage` 的 `202605_resolute`（截至 `845504102`，含第一批 PR #31）
**slice 仓库**：`canonical/chisel-releases` 的 `ubuntu-26.04`（截至 `b986b24`），集成分支 `jy5275/chisel-releases:sonic-26.04`（截至 `279f09f`）
**上游文档**：`docs/superpowers/specs/2026-11-11-chiselled-rocks-batch1-design-zh.md`（以下简称“第一批设计”）。本文只写与第一批不同或新增的部分；口径、过渡接入写法、验证步骤沿用第一批设计
**状态**：已批准（2026-11-30）

---

## 1 · 为什么做

- 第一批（database、radv、eventd、mgmt-framework）已经交付（PR #31 已合并）。剩下 15 个 rock（`build_rocks.sh` 里的 13 个、syncd-brcm、dhcp-server）仍是 `base: ubuntu@26.04` 加整包 `stage-packages`；dhcp-server、iccpd 不在本轮范围（第 2 节），本文覆盖其余 13 个。
- 目标是**用最少的新 slice 编写量，尽快让最多的 rock 变成 fully chiselled**。新写 slice（含 spread 测试、26.04 与 26.10 两个 PR、上游评审）是这条线上最慢、最不受我们控制的一环，所以按它排序。
- 每个 rock 的依赖识别与验证（trace、dut2、VS）工作量与 slice 数无关、按 rock 计，因此分批时还要控制每批的 rock 数。

## 2 · 目标、非目标、反目标

**目标**

1. 给出剩余 rock 的批次顺序与每批需要新写的 slice 包清单，依据是第 4 节的校准数据。
2. 每个 rock 达到第一批设计第 2 节目标 1–3 的同一标准：`base: bare`；Ubuntu archive 依赖全部来自 slice；每个保留的包有运行期消费者证据。
3. 沿用第一批的方法与产物（trace 脚本、`slices-interim`、验证清单），不重新发明。
4. **deb 自建用户尽量换成 `_daemon_`**（用户决定，2026-11-30）：配方里为 deb 包建的用户（syslog、Debian-snmp、frr、_lldpd 等）尽可能都换成 `_daemon_`（uid/gid 584792，与 rockcraft 的 `run-user: _daemon_` 一致），容器本身仍以 root 运行。第一批四个 rock 里的自建用户（例如 eventd 的 syslog）先不动（用户决定，2026-11-30）。某个用户换不了（见 6.5 的已知障碍）时，回退为原 deb maintainer script 建的同名用户，并在 yaml 注释里写明原因。

**非目标**

- `run-user: _daemon_`：第一批已搁置（遇到障碍），本批容器继续以 root 运行，不处理。这与目标 4 不同：目标 4 只换 deb 自建的服务用户，不改容器的运行身份。
- 推动 chisel-releases 待合并 PR 合入：不管合并状态，rock 一律从集成分支构建（第一批设计 5、6.1）。
- dhcp-server、stp：`build_rocks.sh` 里是注释掉的，不在本轮范围。
- iccpd：不在任何默认镜像里，CI 也不打包，不在本轮范围（用户决定，2026-11-30）；配方暂时不动，也不为它写 ebtables 的 slice。
- 非参考平台的依赖：pmon、syncd-brcm 的平台插件依赖只以 dut2（Dell S5232F）与 VS 为准，“不回退”指这两台不回退；其他 vendor 平台的插件不做专门审查（用户决定，2026-11-30）。
- 自建 deb 是否改用 archive 版（第一批设计第 3 节第 1、2 类）：本批涉及的同名自建包（lldpd、frr、libteam、isc-dhcp-relay、wpasupplicant、lm-sensors）都带 SONiC 补丁，默认按第 3 类保留 `dpkg -x`；每批开工时按口径逐个补丁复核一次，结论写进该批 PR。

**反目标**

- 同第一批设计第 2 节，另加一条：为了让某个 rock “0 个新 slice”而删掉它真正会运行的程序或库。第 6.2 节的过滤只针对**有证据证明该容器从不运行**的文件。

## 3 · 现状

| rock | 自建 deb 里的 swss / libdashapi | `overlay-script` 现在建的用户 → 目标 | 在哪个镜像里 |
|---|---|---|---|
| sonic-gnmi | 否 / 否 | syslog → `_daemon_` | broadcom、VS |
| teamd、macsec、nat、sflow | 是 / 是 | syslog → `_daemon_` | broadcom、VS |
| fpm-frr | 是 / 是 | frr（uid/gid 300）、frrvty、syslog → `_daemon_`；frr 有已知障碍，见 6.5 | broadcom、VS |
| orchagent | 是 / 是 | syslog → `_daemon_` | broadcom、VS |
| iccpd | 是 / 是 | （不在本轮范围） | **都不在**（`rules/config` 里 `INCLUDE_ICCPD ?= n`；`build_rocks.sh` 在 `target/docker-iccpd.gz` 不存在时跳过，所以 CI 也不打包它） |
| sysmgr、dhcp-relay、platform-monitor | 否 / 否 | syslog → `_daemon_` | broadcom、VS |
| snmp | 否 / 否 | syslog、Debian-snmp → `_daemon_` | broadcom、VS |
| lldp | 否 / 否 | syslog、_lldpd → `_daemon_`；_lldpd 有已知障碍，见 6.5 | broadcom、VS |
| syncd-brcm | 否 / 否 | syslog → `_daemon_` | 只在 broadcom |

所有 rock 都用 `overlay-script` 建用户，改 `base: bare` 时都要换成第一批的写法：在 `override-prime` 里 `groupadd/useradd -R ${CRAFT_PRIME}`，钉 uid/gid，删 `etc/passwd-` 等，见 `dockers/docker-eventd/rockcraft.yaml`。建的用户按目标 4 换成 `_daemon_`，见 6.5。

## 4 · 校准：每个 rock 真正需要哪些 archive 包

### 4.1 方法

第一次估算只看 `rockcraft.yaml` 的 `stage-packages` 沿 Depends 往下走，偏高（第一批的经验是声明的包有一大半没有消费者）。所以做了一次不碰 dut2 的校准：

**静态**（`data/2026-11-30-batch2-deps/tools/static-deps.py`）

1. 从本地 VS 虚拟机（CI 镜像 `202605_resolute.0-7a081af43`；这些 rock 的配方从该 commit 到 `845504102` 只改了两个 j2 的文案）`docker create` + `docker export` 每个 rock 镜像的 rootfs。
2. 用 resolute、resolute-updates、resolute-security 的 `Contents-amd64.gz` 把每个文件对到 archive 包；只接受“候选包”：base 的 `/var/lib/dpkg/status` ∪ `stage-packages` 的 Depends 闭包（Packages 索引）。stage-packages 只被解包、不进 dpkg 数据库，这里不依赖它。
3. 对不到候选包的文件 = 不在 archive 中的文件：自建 deb、wheel、rock 自带文件、maintainer script 生成物。
4. 起点：non-archive 的 ELF，且名字出现在 non-archive 文本（脚本、模板、配置、`.py`、`/rockcraft.yaml` 的 services）里，或是被 import 的 Python 扩展模块。
5. 对起点求 `DT_NEEDED` 闭包（按 RUNPATH 与默认库目录在 rootfs 里解析），库所属的包记为“有证据”；archive 可执行文件被 non-archive 文本提到、archive Python 模块被 import，也记为有证据。
6. 对有证据的包查 slice：上游 `ubuntu-26.04`、集成分支 `sonic-26.04`、各待合并 PR 的 head（`chisel_refs`）。没有的，沿 Depends 继续找（跳过 adduser、debconf、udev 这类 maintainer script 依赖）。

**动态**（`tools/vs-maps.sh`）：VS 上每个容器所有进程的 `/proc/<pid>/exe` 与 `/proc/<pid>/maps`（稳态快照），结果在 `vs-maps.txt`。

**sonic-mgmt 测试**（`tools/mgmt-execs.py`，用户要求，2026-11-30）：测试在容器里执行的命令也算消费者，即使线上运行时不用（第一批设计 6.2“测试框架依赖”）。粗扫 `canonical/sonic-mgmt` 的 `202605_resolute`（`36c29fc4c`）里所有 `docker exec <容器> <命令>`（含 `bash -c '...'` 里管道、`&&` 后的命令），结果在 `sonic-mgmt-execs.tsv`（容器、命令、文件:行）。容器名是变量的（如 `docker exec {}`）只在同一行能认出容器名时归类，其余记为 `?`。这一步不求详尽：漏掉的包等跑测试失败时再加回配方。

**已核对的方法风险**：自建 deb 与 archive 包同名（libteam5、lldpd、frr、wpasupplicant、lm-sensors、libsensors5、isc-dhcp-relay、libyang3、socat）时，文件可能被误判为 archive 文件而漏掉起点。核对结果：这些同名 archive 包都不在候选集合里，`wpa_supplicant`、`lldpd`、`vtysh`、`dhcrelay`、`teamd`、`sensors` 都被当作起点分析了。

**已知盲区**（每批开工时由 trace 补齐，第 6.4 节）：dlopen 或配置加载的插件（rsyslog 的 `omrelp`、frr 的 snmp 模块、pmon 运行期挂载的 vendor 插件）；maintainer script 生成的文件；“文件名出现在文本里”会把从不运行的程序也当成起点（例如 `orchagent`）；Python 用 `ctypes.util.find_library("<短名>")` 查找的库：静态分析只看 `DT_NEEDED`，库在不在 rootfs 里也不决定成败，没有 `ld.so.cache` 和 `/sbin/ldconfig` 就找不到（蓝图 7.2）。这一类 trace 也补不齐：只在特定拓扑运行的代码（如 DualToR 的 `tunnel_packet_handler`）在 VS 和 dut2 上根本不跑。

### 4.2 关键发现：libprotobuf32t64

第一次估算里它挡住了 9 个 rock。校准后：

- teamd、macsec、nat、sflow、fpm-frr 里，直接链接 `libprotobuf.so.32` 的只有 `/usr/bin/orchagent`（来自 swss deb）、`/usr/lib/libdashapi.so` 与 `dash_api/_utils.so`（来自 libdashapi deb）；链接 `libdashapi.so` 的只有 `orchagent`。
- 这些容器在 VS 上运行的进程里没有 orchagent，也没有任何进程映射 libprotobuf；VS 上映射它的只有 swss（orchagent）与 sysmgr（`rebootbackend`）。
- iccpd 同样解包 swss 与 libdashapi，推断相同，但没有镜像可验证（第 3 节）。

所以 libprotobuf32t64 只在 orchagent、sysmgr 两个 rock 里是真依赖。

### 4.3 各 rock 的新 slice 需求（校准后）

“已有 PR”指已写好、未合并的 PR：`jy5275` 的 #1163–#1171，Meulengracht 的 #881（ethtool）。按 1 节，这些不计成本，但要 merge 进集成分支（第 6.1 节）。

| rock | 需要新写的包 | 用到的已有 PR | 证据（摘要） |
|---|---|---|---|
| sonic-gnmi | — | — | |
| teamd | — | — | 依赖 6.2 的过滤 |
| macsec | — | — | 同上；`wpa_supplicant` 的闭包已覆盖 |
| nat | conntrack | — | natmgrd、natsyncd、`restore_nat_entries.py` 调用 |
| sflow | dmidecode | — | `hsflowd` 调用 |
| iccpd | （不在本轮范围） | — | |
| sysmgr | libprotobuf32t64、libdbus-c++-1-0v5 | — | `rebootbackend` 链接，VS 上已映射 |
| lldp | libsnmp40t64、libsnmp-base | #1164 pciutils（libpci3、pci.ids） | `lldpd` 链接，VS 上已映射 |
| snmp | lldp 之外加 snmp、snmpd | #1168 ipmitool、#1164 | `snmpd` 运行中 |
| syncd-brcm | kmod、lz4；libprotobuf 是否需要待查（只来自配方，未校准） | #881 ethtool | 需要 dut2 |
| orchagent | libprotobuf32t64、conntrack 之外加 ndisc6、ndppd、python3-netifaces；python3-typing-extensions 待 trace 确认 | #1163、#1166、#1167、#1170 | |
| dhcp-relay | libexplain51t64、libjsoncpp26；lsof、liblsof0 只是 libexplain51t64 的 Depends，slice 是否需要由编写时决定 | #1166（libpcap、libibverbs） | `dhcpmon` 链接；VS 未配 VLAN，dhcpmon 没运行 |
| fpm-frr | libgoogle-perftools4t64、libtcmalloc-minimal4t64、libpcre2-posix3、logrotate、libpopt0；libsnmp 复用 lldp 的；python3-async-timeout 待 trace 确认 | — | `vtysh`、bgpd 映射 tcmalloc、pcre2-posix、netsnmp |
| platform-monitor | 约 10 个：dmidecode（复用）、nvme-cli、libnvme1t64、uuid-runtime、rrdtool、librrd8t64、libdbi1t64、psmisc、xxd、udevadm（udev）等 | #1164、#1165、#1168、#1171、#881 | vendor 插件只在运行期挂载，静态看不到，误差最大 |

各 rock 的完整报告：`data/2026-11-30-batch2-deps/reports/<rock>.txt`。和第一批一样，大部分 rock 的 libdaemon0、libjansson4、redis-tools、python3-venv 等没有找到消费者，由每批的 trace 确认后删除。

### 4.4 sonic-mgmt 测试用到的工具

| 范围 | 命令 | 所属包（slice 情况） |
|---|---|---|
| 所有 rock（通用测试：`container_hardening`、`syslog/test_syslog_rate_limit.py`、`show_techsupport/test_auto_techsupport.py`） | `bash`、`[`/`test`、`ls`、`cat`、`mount`、`grep`、`pidof`、`logger`、`sleep`、`kill`、`ps`、`pgrep`、`python3`（`log_generator.py`，只要 `sonic_py_common.logger`） | coreutils、mount、grep、sysvinit-utils、util-linux（`logger` 在集成分支）、procps、python3.14：都已有 slice |
| snmp | `snmpget`、`snmpwalk` | snmp（已在 2B 清单里） |
| orchagent | `redis-cli`、`ping`、`arping`、`rm`、`cp`、`echo` | redis-tools、iputils-ping（已有）；arping（#1167） |
| dhcp-relay | `ss`、`sed`、`ps`、`pgrep` | iproute2、sed、procps（已有） |
| sflow | `cut`、`echo`、`sh` | coreutils、dash（已有） |
| lldp | `sed` | sed（已有） |
| fpm-frr | `cp`、`touch`、`tail`、`chmod`、`rm`、`pkill` | coreutils、procps（已有） |
| teamd | `pkill` | procps（已有） |
| platform-monitor | `find`、`mv`、`sort`、`stat`、`rm` | findutils、coreutils（已有） |
| syncd-brcm | `ip`、`wc`、`sync`、`chmod`、`rm` | iproute2、coreutils（已有） |

- 自建 deb 里的命令（`vtysh`、`lldpcli`、`teamdctl`、`sflowtool`、`swssconfig`、`saidump` 等）跟着自建 deb 走，不涉及 slice。
- `supervisorctl`：rock 镜像里本来就没有，测试侧由 sonic-mgmt 的 rock 兼容改动处理，不是包的问题。
- `docker exec syncd python ...`（`packets_aging.py`）与 `docker exec swss python ...` 只在 Mellanox 或 ixia/snappi 测试里出现，broadcom 与 VS 不跑，不加 `python-is-python3`。
- 结论：测试工具**不新增要写的 slice 包**，只是在已有包里多选几个 slice，所以 6.3 的批次不变。

## 5 · 方案

### 5.1 排序方式

| | 做法 | 优点 | 代价 |
|---|---|---|---|
| **A（选定）** | 贪心：按“该 rock 还缺的新 slice 数”从少到多，已写过的 slice 计 0 | 直接对准目标；前面几批几乎不等上游 | 同一批里的 rock 不一定同类 |
| B | 按容器族（swss 系、snmp 系、平台类）分批 | 同族的 recipe 改法相似 | 第一批交付会被族里最难的那个拖住 |
| C | 按体积或重要性 | 体积收益大 | 和“尽快多交付”的目标无关 |

用户要求按“最少新 slice、最多 rock”，选 A。

### 5.2 swss 系 rock 里不运行的 orchagent

| | 做法 | 结论 |
|---|---|---|
| **1（选定）** | 不再解包 libdashapi deb；swss deb 照常 `dpkg -x`，在 `prime` 里过滤掉 `usr/bin/orchagent`，yaml 注释写明原因 | 用户选定 |
| 2 | 保留 orchagent，它缺 libprotobuf，但从来不会被运行 | 不选：镜像里留一个跑不起来的程序 |

## 6 · 设计

### 6.1 集成分支

- 沿用第一批设计 6.1：rock 用 `source-branch: sonic-26.04` 跟 `jy5275/chisel-releases:sonic-26.04` 构建；集成分支只追加不重建，不 force-push。
- 本批开始前，把用得到的已有 PR 一起 merge 进来：#1163、#1164、#1165、#1166、#1167、#1168、#1170、#1171、#881。#881 不是我们的 PR，作者改动后要同步。
- 本批新写的 slice，沿用第一批 6.3 的写法：用 chisel-slicer skill，带 spread 测试，同时提 26.04 与 26.10 的 PR，再 merge 进集成分支。
- 每次追加后，把所有已切换的 rock（含第一批四个）重新打包一遍，确认没有被影响。

### 6.2 swss 系 rock 的过滤（teamd、macsec、nat、sflow、fpm-frr）

- 删除 `dpkg -x debs/libdashapi_*.deb`。这个 deb 里只有 `libdashapi.so`、`dash_api` Python 包、`dash_api_utils` 和头文件，这些容器都不用；`dash_api_utils` 随之消失。
- swss deb 照常解包，在解包它的 part 里加 `prime: [-usr/bin/orchagent]`（如果 part 已有正向 `prime:` 列表，就改成从列表里排除），注释（英文）：

  ```yaml
      # orchagent comes with the swss deb but only runs in docker-orchagent; it is the
      # sole consumer of libdashapi/libprotobuf here, so it is filtered out instead of
      # pulling in libprotobuf32t64. Evidence: docs/superpowers/data/2026-11-30-batch2-deps
  ```

- 去掉 `stage-packages` 里的 libprotobuf32t64。
- docker-orchagent 不做这一步。

### 6.3 批次

| 批次 | rock | 本批新写 slice | 累计新写 |
|---|---|---|--:|
| **2A** | sonic-gnmi、teamd、macsec、nat、sflow | conntrack、dmidecode | 2 |
| **2B** | sysmgr、lldp、snmp、syncd-brcm | libprotobuf32t64、libdbus-c++-1-0v5、libsnmp40t64、libsnmp-base、snmp、snmpd、kmod、lz4 | 10 |
| **2C** | orchagent、dhcp-relay、fpm-frr | ndisc6、ndppd、python3-netifaces、libexplain51t64、libjsoncpp26、libgoogle-perftools4t64、libtcmalloc-minimal4t64、libpcre2-posix3、logrotate、libpopt0，加上 trace 新发现的 | 约 20 |
| **2D** | platform-monitor | 约 10 个 | 约 30 |

- 每批一个 PR，形式同 PR #31。
- 批内顺序：先做 0 个新 slice 的 rock（2A 里是 sonic-gnmi、teamd、macsec），新 slice 的上游 PR 并行推进。
- 某个 rock 的 trace 结果让它的新 slice 数明显变化（例如 2C 的 typing-extensions、async-timeout 确认为真依赖，或 2B 的 syncd-brcm 也要 libprotobuf），就在开工时按第 5.1 节的规则重排，并在该批 PR 里说明。
- 某个真依赖写不出上游会接受的 slice（例如 udev/udevadm，或依赖 maintainer script 副作用的包）：停下来，带着证据与可选做法交给用户逐个决定（用户决定，2026-11-30），不自行留整包、也不自行把 rock 移出批次。

### 6.4 每个 rock 的流程

和第一批完全一样，第一批设计 6.2–6.7 的步骤逐条适用：

1. 基线先行：dut2 与 VS 上冷启动、`config reload`、warm reboot、容器重启四条路径。
2. 依赖识别：静态 ∪ dut2 trace ∪ VS trace。第 4 节的校准报告是起点，不是结论。trace 脚本在第一批 commit `76157abbb` 的 `scripts/rock-deps/`，后来从仓库删掉了。这个 commit 只在本机分支 `backup/chiselled-rocks-pre-rewrite` 上，远端没有；需要时从本机取回（`git show 76157abbb:scripts/rock-deps/<file>`）。
3. 测试框架依赖：sonic-mgmt 测试在这些容器里 `docker exec` 执行的命令也算消费者（第一批设计 6.2 “测试框架依赖”），开工时按容器 grep 一遍 sonic-mgmt。
4. `find_library` 检查：在 rock 的 Python 代码（自建 wheel、PyPI 包、容器脚本）里 grep `find_library(`。命中按短名查库、且代码路径在该容器里会运行的，就在配方里加 `libc-bin_ldconfig`，并在 `override-prime` 里执行 `ldconfig -X -r ${CRAFT_PRIME}`；判定方法和修复写法见蓝图 7.2。
5. 配方：`base: bare`，`slices-interim` 加注释掉的 `ubuntu-slices`，建用户改成 `-R ${CRAFT_PRIME}` 的写法，删掉 python3-venv。
   - **`slices-interim` 与 `ubuntu-slices` 的 `stage:` 差异（非错误）**：`slices-interim` 的 `stage:` 必须排除 `- -usr/lib/python3.14/sitecustomize.py`，而注释掉的 `ubuntu-slices` 不加这一行。原因是 `slices-interim` 在 `override-build` 中手动调用 `chisel cut`，绕过了 craft-parts 的包规范化，会原样保留 `libpython3.14-minimal_libs` 里的 `usr/lib/python3.14/sitecustomize.py`，不排除会在 stage 阶段与 `install-python`（`plugin: python` v2 生成的 `sitecustomize.py`）发生文件冲突；而 `ubuntu-slices` 使用 `stage-slices`，craft-parts 在 `_unpack_stage_slices()` 后会自动执行 `normalize()` → `_remove_useless_files()`（`craft_parts/packages/normalize.py`）删除所有 `usr/lib/python*/sitecustomize.py`，因此无需在 `stage:` 中手动排除。
6. 验证：第一批设计 6.7 的 1–8 步。syncd-brcm 只在 broadcom 上验证。

### 6.5 deb 自建用户换成 `_daemon_`

- 写法：`override-prime` 里建 `_daemon_` 用户与组（`groupadd -R ${CRAFT_PRIME} -g 584792 _daemon_`、`useradd -R ${CRAFT_PRIME} -M -r -u 584792 -g 584792 _daemon_`），把原来引用旧用户的地方都改成 `_daemon_`：pebble service 的命令行参数、`chown`、配置里的用户名。
- 每个 rock 改完后，确认 rootfs 里没有文件还属于旧 uid（`find ... -uid`），也没有脚本、配置还写着旧用户名。
- 已知的消费者与障碍：

| 用户 | 谁在用 | 换成 `_daemon_` 的做法 | 已知障碍 |
|---|---|---|---|
| syslog | rsyslog 的 maintainer script 建的；`rsyslog.conf`（`build_rocks.sh` 从 `dockers/docker-base-resolute/etc/rsyslog.conf` 拷进来）没有 `$PrivDropToUser`，日志文件是 `$FileOwner root`、`$FileGroup adm`，不用 syslog 用户 | 直接换 | 无 |
| Debian-snmp | snmpd 的 `-u Debian-snmp -g Debian-snmp`（pebble service 命令） | 改成 `-u _daemon_ -g _daemon_` | 无已知 |
| frr、frrvty | frr 各守护进程以 frr 身份运行；`start.sh`、`docker_init.sh` 里 `chown frr:frr` | frr 支持运行期 `-u`/`-g` 参数；frrvty 组按 frr 的 vty 组配置一起改 | host 侧 `sonic_debian_extension.j2` 把 `/etc/sonic/frr` chown 给 `FRR_USER_UID`/`GID`（300，`rules/config`），再 bind mount 进 bgp 容器；改用户要么连带改 host，要么回退 |
| _lldpd | lldpd 的 privsep 用户，编译期定的（Debian 打包默认 `_lldpd`） | lldpd 是自建 deb，可以用构建参数改 privsep 用户 | 要改自建 deb 的构建，影响 Dockerfile 镜像 |

- 回退规则：某个用户换不了时，回退为原 deb maintainer script 建的同名用户（uid/gid 照旧钉死），yaml 注释写明原因，PR 描述里列出。

## 7 · 风险

| 风险 | 应对 |
|---|---|
| 静态校准低估（dlopen 插件、vendor 插件），某批开工后新 slice 变多 | 开工时以 trace 为准重排（6.3）；2D 预计误差最大，放最后 |
| 6.2 的过滤删了某个容器其实会运行的程序 | 只过滤 orchagent；每个 swss 系 rock 的 trace 覆盖四条路径，确认没有 orchagent 进程；sonic-mgmt 的 `docker exec` 清单里也不能有它 |
| 集成分支 merge 了很多 PR，PR 之间可能冲突（例如 #1166、#1167 都改了 libpcap0.8t64、libibverbs1） | 按 PR 编号顺序 merge，冲突在集成分支上解决并记录；上游合并其中一个后，另一个要 rebase |
| 集成分支只追加不重建，历史越来越乱；上游 PR 评审中 slice 改名或改了内容，集成分支上的旧版本和新版本会冲突 | merge 上游时以上游为准解决冲突；每次追加后重新打包所有已切换的 rock |
| 只以 dut2 + VS 为准，其他 vendor 平台上 pmon、syncd 可能缺工具 | 用户接受；PR 描述里写明只在参考平台上验证过 |
| dut2 需要 VPN，现在连不上 | 需要 dut2 时请用户开 VPN |
| 依赖他人的 #881 | 作者若长期不更新，由我们另提 ethtool PR 替代 |
| 手工建的 `_daemon_`（584792）以后和 `run-user: _daemon_` 冲突 | 以后启用 `run-user` 时先确认 rockcraft 是否接受已存在的同名同 uid 用户；不行就删掉手工建的那一步 |

## 8 · 留给实施者

- 每个 slice 包具体切哪些 slice、粒度怎么定（按 trace 结果）。
- 6.2 的 `prime` 过滤具体写在哪个 part、用哪种写法，只要效果是 primed rootfs 里没有 `usr/bin/orchagent`。
- 批内 rock 的先后、新 slice 上游 PR 的提交顺序。
- 第 4 节标为“待 trace 确认”的包的最终结论。
- 6.5 里每个用户是换成 `_daemon_` 还是回退，按回退规则在实施时决定。

## 9 · 用户决定（2026-11-30）

| 问题 | 决定 | 写在哪里 |
|---|---|---|
| 排序方式 | 最少新 slice、最多 rock（5.1 的 A） | 5.1 |
| swss 系 rock 里的 orchagent | 在 prime 里过滤，yaml 注释写明原因 | 5.2、6.2 |
| 集成分支怎么更新 | 只追加，不重建，不 force-push | 6.1 |
| 依赖覆盖哪些平台 | 只以 dut2 + VS 不回退为准 | 2 |
| 写不出 slice 时 | 逐个交给用户决定 | 6.3 |
| iccpd | 移出本轮范围 | 2 |
| deb 自建用户 | 尽量换成 `_daemon_`，换不了回退原用户 | 2、3、6.5 |
| 第一批四个 rock 的自建用户 | 先不动，目标 4 只管本批 | 2 |
| sonic-mgmt 测试用到的包 | 算真依赖，粗扫即可 | 4.1、4.4 |

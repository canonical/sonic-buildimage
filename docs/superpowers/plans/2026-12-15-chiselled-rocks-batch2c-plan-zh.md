# 第二批 2C：dhcp-relay / orchagent / fpm-frr 的 chisel 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把 2C 的三个 rock 改成 `base: bare`，Ubuntu archive 依赖全部来自 slice，依赖逐项有证据；新写设计 6.3 列出的十个包（ndisc6、ndppd、python3-netifaces、libexplain51t64、libjsoncpp26、libgoogle-perftools4t64、libtcmalloc-minimal4t64、libpcre2-posix3、logrotate、libpopt0）以及 trace 新确认的包的 slice。

**Architecture:** 与 2B 相同：复用 `data/2026-11-30-batch2-deps/tools/` 与 `~/.cache/rockdeps/tools/rock-deps/` 的工具，把容器列表换成 2C 的三个；VS + dut2 的 trace ∪ 已入库的静态校准 ∪ sonic-mgmt 命令，得到每个 rock 的最小 slice 清单。新 slice 写好后追加进集成分支 `sonic-26.04`，逐个 rock 重写配方并在两套环境上验证。

**Tech Stack:** rockcraft 1.22（自带 chisel）、chisel-releases `ubuntu-26.04`（v3 格式）、bpftrace、Python 3、bash、qemu/KVM、SONiC `make`。

**Spec:** `docs/superpowers/specs/2026-11-30-chiselled-rocks-batch2-design-zh.md`（下称“设计”）。2A 计划（`plans/2026-11-30-chiselled-rocks-batch2a-plan-zh.md`）与 2B 计划（`plans/2026-12-07-chiselled-rocks-batch2b-plan-zh.md`）的步骤本计划直接引用，只写不同之处；两者有出入时以 2B 为准。

**三个仓库：** 同 2A 计划。代码仓库开发分支 `feat/chiselled-rocks-batch2c`（基于最新 `origin/202605_resolute`）。

## Global Constraints

- 2A、2B 计划的 Global Constraints 全部适用；授权范围相同（用户 2026-12-15 确认沿用）：推 `fork` 分支、开 draft PR、只追加 merge `fork/sonic-26.04`（禁止 force-push）、最后推 `feat/chiselled-rocks-batch2c` 并开 PR、文档推 `202605_resolute_doc`。draft 转 ready 先问用户。
- 用户（2026-12-15）：写完本计划直接执行，不等审阅；遇到设计 6.3 的“写不出 slice”或清单明显超出设计时照常停下。
- 用户：服务用户沿用 2B 的做法。syslog 没人用，三个 rock 都删掉，不建 `_daemon_`。fpm-frr 保留 `frr`（300:300，与 host 的 `FRR_USER_UID/GID` 及 bind mount 的 `/etc/sonic/frr` 属主一致）和 `frrvty` 组（gid 299，现 rock 的值，`frr` 是其成员），钉死 uid/gid，yaml 注释写原因。orchagent、dhcp-relay 不建任何用户。
- 用户：2B 在 dut2 上的遗留（SNMP community、restart 重跑、最终镜像确认）不处理。dut2 上已有 `/etc/sonic/config_db.json.rockdeps-bak`（2B 之前的配置），`features.sh enable` 不覆盖它；2C 收尾 `restore` 会一起回到 2B 之前的配置，这是预期行为。
- 用户：本机内存紧（30G，可用约 4G），`make` 期间停掉 VS 虚拟机，做完再启动。
- 设计 6.2 的 orchagent 过滤只用于 swss 系的 2A rock 与 fpm-frr；docker-orchagent 保留 orchagent 和 libdashapi（设计 6.2 末行）。
- 配方的 `platforms` 保持 `amd64` 与 `arm64`（2B 已是这样，CI 两种架构都打包）。实机只验证 amd64；每个 slice 清单另外用 `chisel cut --arch arm64` 确认能切出来。
- 容器名与 rock 目录：`dhcp_relay`→`docker-dhcp-relay`、`swss`→`docker-orchagent`、`bgp`→`docker-fpm-frr`。

## Review Focus

1. **平时不运行的服务**：dhcp-relay 的 `dhcrelay`/`dhcp4relay`/`dhcp6relay`/`dhcpmon` 只在有 VLAN 且配了 DHCP helper 时由 `start.sh` 渲染进 pebble；orchagent 的 `ndppd` 只在 VLAN 开了 proxy_arp 时运行。VS 和 dut2 默认都没有 VLAN。→ Task 1 的 `features.sh` 加 `dhcp` 与 `ndppd`，Task 3 trace 期间打开，Task 7 验证时再打开一次，最后恢复。
2. **frr 的 dlopen 模块**：zebra 带 `-M dplane_fpm_sonic -M snmp`，bgpd/ospfd 带 `-M snmp`（bgpd 还可能 `-M bmp`），模块在 `/usr/lib/x86_64-linux-gnu/frr/modules/`，ELF 闭包看不到它们的依赖（libsnmp40t64、libnetsnmpagent）。→ Task 4 把 `frr/modules/*.so` 全部加为 roots；Task 7（fpm-frr）Step 5 确认 zebra、bgpd 日志里没有 `module ... not found`/`cannot open shared object`，并用 snmp 容器 `snmpwalk` BGP4-MIB（`1.3.6.1.2.1.15`）与基线对比。
3. **swss 重启的连锁影响**：`systemctl restart swss` 会连带 syncd、teamd、bgp 等；2B 在 dut2 上撞过 systemd 的 `StartLimitBurst`。→ 每条 restart 路径前 `sudo systemctl reset-failed`，两次 swss 重启间隔 ≥ 5 分钟；验收比对 `show interfaces status`、`show ip route summary`、`show ip bgp summary` 与替换前一致。
4. **orchagent 的 Python 工具**：`tunnel_packet_handler.py`、`restore_neighbors.py`（warm 路径）、`enable_counters.py`、`arp_update` 用到 scapy、pyroute2（0.5.14 要 setuptools 提供 distutils）、netifaces、python3-protobuf、redis；pyroute2/scapy 只在 warm、dual-ToR 路径 import。→ Task 4 对这些脚本逐个 `python3 -c 'import ...'` 静态核对 import 链，trace 之外的保留写 `static-only`；Task 7（orchagent）Step 4 在镜像里 import 一遍。
5. **fpm-frr 的 host 侧命令**：`show ip bgp ...`、`show runningconfiguration bgp`、`TSA/TSB/TSC`、`vtysh` 经 `docker exec bgp` 调用；`TSA`/`TSB` 改状态。→ Task 1 的 `hostcmds.sh` 加只读命令与 `TSC`；`TSA` 后立即 `TSB` 只在 validate 里跑一次，确认 `TSC` 回到 normal。

---

## 文件结构

| 路径 | 职责 |
|---|---|
| `dockers/docker-{dhcp-relay,orchagent,fpm-frr}/rockcraft.yaml` | 按设计重写 |
| 文档仓库 `data/2026-11-30-batch2-deps/traces/{dut2,vs}/<ctr>/` | 2C 的 trace 与 baseline（`baseline-2c.md`） |
| 文档仓库 `.../reports/<ctr>.md`、`<ctr>.slices.txt` | 2C 每个 rock 的最小清单与证据 |
| 文档仓库 `.../keep-debs.txt` | 追加 2C 三行 |
| 文档仓库 `.../REMOVALS-zh.md` | 追加“2C”一节 |
| 文档仓库 `.../SUMMARY-2c-zh.md` | 2C 总览 |
| 文档仓库 `.../host-callers-2c.txt` | `host-callers.sh 'swss|bgp|dhcp_relay'` |
| 文档仓库 `.../tools/*` | 参数化与 2C 的命令、功能开关；2A/2B 默认值不变；`analyze-2b.sh`/`finalize-2b.sh` 不改名，按容器名工作 |
| chisel-releases `feat-26.04-<pkg>`、`feat-26.10-<pkg>` | 新 SDF 与 spread 测试（分支划分见 Task 5） |

---

### Task 0: 执行环境就绪

同 2A 计划 Task 0。VS 的 `docker ps` 要有 swss、bgp、dhcp_relay；dut2 不通时先做 Task 1、2、Task 3 的 VS 部分与 Task 5，需要 dut2 时请用户开 VPN。

### Task 1: 工具参数化

**Files:** Modify `tools/{hostcmds.sh,mgmt-replay.sh,validate.sh,features.sh,image-check.sh,recipe-check.py,collect.sh,test_2b.sh}`（文档仓库与 `~/.cache/rockdeps/tools/rock-deps/` 两份保持一致）。

- [ ] **Step 1:** `hostcmds.sh` 对 2C 容器加 host 侧命令（失败不中断）：swss：`show interfaces status`、`show arp`、`show ndp`、`show ip route summary`、`swssloglevel -p`、`show vlan brief`；bgp：`show ip bgp summary`、`show ipv6 bgp summary`、`show runningconfiguration bgp`、`show ip route`、`TSC`、`vtysh -c 'show version'`；dhcp_relay：`show dhcp_relay ipv4 helper`、`show dhcp_relay ipv6 destination`、`show dhcp_relay ipv4 counter`（不存在就跳过）。
- [ ] **Step 2:** `mgmt-replay.sh` 加 `sonic-mgmt-execs.tsv` 里 swss、bgp、dhcp_relay 的只读命令（设计 4.4：swss 的 `redis-cli`、`ping -c1 127.0.0.1`、`arping` 只核对存在；dhcp_relay 的 `ss`、`ps`、`pgrep`；bgp 的 `tail`，`cp`/`touch`/`chmod`/`rm`/`pkill` 只核对存在）。
- [ ] **Step 3:** `features.sh` 加两个 FEATURES 值（默认值不变）：`dhcp`：建 `Vlan1000`（成员取 `DHCP_PORT`，默认第一个 admin up 的、不属于 PortChannel 的端口；没有就记 SKIP），IP `192.168.200.1/24` 与 `fc02:2000::1/64`，`config vlan dhcp_relay add 1000 192.0.0.1` 与 IPv6 `fc02:3000::1`；`ndppd`：`config vlan proxy_arp 1000 enabled`（依赖 `dhcp` 建的 VLAN）。
- [ ] **Step 4:** `validate.sh` 加功能检查：swss：`orchagent` 进程在、`show interfaces status` 与 `/var/tmp/rockdeps-pre-<ctr>.txt`（swap 前保存）一致、APPL_DB 有 `ROUTE_TABLE:*`；开了 ndppd 时 ndppd 进程在；bgp：zebra、bgpd、fpmsyncd、bgpcfgd 进程在，`vtysh -c 'show version'` 有输出，`show ip bgp summary` 的邻居数与 swap 前一致，日志无 `module .* not found`；dhcp_relay：开了 dhcp 时 dhcrelay 或 dhcp4relay 与 dhcpmon 进程在。
- [ ] **Step 5:** `collect.sh` 的 `r()` 给 ssh 加 `-o ConnectTimeout=15 -o ServerAliveInterval=15 -o ServerAliveCountMax=4`（2B SUMMARY 第 5 节遗留）。
- [ ] **Step 6:** `image-check.sh` 支持 `--users frr` 时同时核对 `frrvty` 组：新增 `--groups <name,...>`，断言 `etc/group` 只含 base-passwd 的组加列出的组（`frr`、`frrvty`），`frrvty` 成员含 `frr`。`recipe-check.py` 加同名参数。
- [ ] **Step 7:** `host-callers.sh 'swss|bgp|dhcp_relay' > host-callers-2c.txt`。

Expected: `bash -n` 全部通过；`bash test_2b.sh` 与 `bash test_params.sh` PASS（加上 Step 1、3、6 的用例）；`ROCKDEPS_DRYRUN=1 ROCKDEPS_CTRS=swss,bgp,dhcp_relay bash hostcmds.sh` 列出新命令；2A/2B 默认值下输出不变。

### Task 2: 构建 2C 的 target 产物

- [ ] **Step 1:** 停 VS（`vs-vm.sh stop`），`make target/docker-dhcp-relay.gz target/docker-orchagent.gz target/docker-fpm-frr.gz 2>&1 | tee ~/.cache/rockdeps/batch2/make-2c.log`；结束后把三个 gz 复制到 `~/.cache/rockdeps/batch2/dockerfile-gz-2c/`，再启动 VS。
- [ ] **Step 2:** `./build_rocks.sh --list docker-dhcp-relay docker-orchagent docker-fpm-frr` 输出三个。

Expected: 三个 gz 生成；内存或 sudo 步骤失败时停下请用户。

### Task 3: 基线与 trace

同 2A 计划 Task 3，`ROCKDEPS_CTRS=swss,bgp,dhcp_relay`。不同处：

- [ ] **Step 1:** 两台都 `FEATURES="dhcp ndppd" features.sh enable`，确认 `show vlan brief` 有 Vlan1000、DHCP helper、proxy ARP enabled，`docker exec dhcp_relay pebble services` 里有 relay 与 dhcpmon，`docker exec swss pebble services` 里 ndppd active。记下现 rock 里 `frr`、`frrvty` 的 uid/gid 与 `docker exec bgp find / -xdev -user frr` 的路径。
- [ ] **Step 2:** 基线路径 hostcmds、mgmt、restart、reload、cold、warm（VS warm 在 2A/2B 就失败，照记）。restart 路径前 `systemctl reset-failed`。
- [ ] **Step 3:** 数据放 `traces/{vs,dut2}/<ctr>/`，日志名带 `-2c`；`baseline-2c.md`。

### Task 4: 最小依赖清单

同 2B 计划 Task 4（`analyze-2b.sh` → `finalize-2b.sh`），另外必须给出结论：

- 三个都有的 socat、sonic-eventd、sonic-db-cli、`swss_vars.j2`、`container_startup.py`、jinjanator、click、libdashapi（orchagent 除外）：按 2A/2B 结论处理（删，除非 trace 或脚本推翻），在 REMOVALS 里写一行。
- orchagent：libprotobuf32t64、libjemalloc2 是 orchagent 的真依赖；ndisc6（`ndisc6`、`name2addr` 的调用点）、ndppd、conntrack、arping、tcpdump、bridge-utils、ifupdown、pciutils、net-tools 逐个找调用点；Python 的 scapy、pyroute2、setuptools、netifaces、protobuf、typing-extensions 按 Review Focus 4。
- dhcp-relay：libexplain51t64 的 slice 是否需要 lsof/liblsof0（只看 `libexplain.so.51` 的 `DT_NEEDED`；`lsof` 只是包的 Depends 时不切）；libjsoncpp26；isc-dhcp-relay、sonic-dhcp4relay/6relay、dhcpmon 的保留；psutil（pip）是否被 `dhcprelayd` import，决定 `python3-dev`、`build-essential` 是否还要。
- fpm-frr：`EXTRA_bgp` 加 `frr/modules/*.so`；libsnmp40t64 由 frr-snmp 模块消费（复用 2B 的 slice）；libcares2、libunwind8、libgoogle-perftools4t64/libtcmalloc-minimal4t64、libpcre2-posix3、libjson-c5、libyang 的消费者；logrotate（+libpopt0）是否有调用点（frr 的 logrotate 配置、`start.sh`）；python3-async-timeout 是否被 import；swss deb 里 fpmsyncd 等保留、orchagent 过滤（设计 6.2）。
- 自建同名包补丁复核：frr（`src/sonic-frr/patch/`）、isc-dhcp-relay（`src/isc-dhcp/patch/`）。
- Python：每个 rock 的保留范围与 `install-python` 的 wheel 列表。

如果新 slice 清单多出设计 6.3 之外的包，或其中有写不出上游会接受的 slice 的，停下交用户决定；只是变少就照常进行，在 `SUMMARY-2c-zh.md` 里记一笔。

### Task 5: 新写 slice

同 2A 计划 Task 5（chisel-slicer skill、spread、26.04 + 26.10 两个 draft PR、PR 标题 `feat(26.04): add <pkg> slices`）。可以在 Task 4 之前先做消费者已确定的（设计 4.3 的证据：dhcpmon→libexplain51t64、libjsoncpp26；vtysh/libfrr→gperftools、libpcre2-posix3），在 `~/.cache/rockdeps/cr-2c/` 下各用独立 worktree。分支划分：

| 分支 | 包 | 至少要有的 slice |
|---|---|---|
| `feat-26.04-libexplain51t64` | libexplain51t64 | `libs` |
| `feat-26.04-libjsoncpp26` | libjsoncpp26 | `libs` |
| `feat-26.04-gperftools` | libgoogle-perftools4t64、libtcmalloc-minimal4t64 | 各 `libs` |
| `feat-26.04-libpcre2-posix3` | libpcre2-posix3 | `libs` |
| `feat-26.04-ndisc6` | ndisc6 | `bins`（按 Task 4 的调用点） |
| `feat-26.04-ndppd` | ndppd | `bins` |
| `feat-26.04-python3-netifaces` | python3-netifaces | `libs`（`core` 视上游惯例） |
| `feat-26.04-logrotate` | logrotate、libpopt0 | `logrotate_bins`、`libpopt0_libs`；Task 4 判定 logrotate 不需要就都不写 |
| 视 Task 4 | python3-typing-extensions、python3-async-timeout | 只在确认是真依赖时写 |

依赖里没有 slice 的库停下报告。上游已有的包（例如本计划开始后合并的）不重写，直接用。

### Task 6: 追加集成分支

同 2B 计划 Task 6：`git merge --no-ff origin/ubuntu-26.04`，再按顺序 merge Task 5 的 26.04 分支。cut 校验覆盖第一批四个、2A 五个、2B 四个、2C 三个的 `slices.txt`；2C 三个另外 `--arch arm64` 各 cut 一次。回归打包第一批、2A、2B 的十三个 rock，`rock_image_check.sh` 全部 PASS。

### Task 7: 逐个改造 rock

顺序：**dhcp-relay → orchagent → fpm-frr**（按 5.1 的规则：新 slice 少的先做）。每个 rock 的 Step 1–7 同 2A 计划 Task 7–11，差异：

- Step 1 配方：
  - dhcp-relay：不做 orchagent 过滤；`critical_processes` organize 到 `etc/supervisor/`；`envs` 照旧拷进 templates。
  - orchagent：不过滤，保留 libdashapi；原配方 `prime:` 里排除的 Docker 路径文件（`docker-init.j2`、`supervisord.conf.j2`、`vlan_vars.j2`、`arp_update.conf`、`ndppd.conf`、`tunnel_packet_handler.conf`）改成白名单后不出现。
  - fpm-frr：`sonic-debs` 的 `prime:` 写 `- -usr/bin/orchagent`，注释照搬 `docker-teamd/rockcraft.yaml` 的写法（libsairedis 是否也只有 orchagent 用，按 Task 4 改注释）；`frr/` 目录拷进 templates 的步骤保留；`snmp.conf` → `etc/snmp/frr.conf` 保留；用户在 setup part 的 `override-prime` 里：
    ```
    groupadd -R ${CRAFT_PRIME} -g 300 frr
    groupadd -R ${CRAFT_PRIME} -g 299 frrvty
    useradd -R ${CRAFT_PRIME} -M -r -u 300 -g 300 -G frrvty -d /nonexistent -s /usr/sbin/nologin frr
    rm -f etc/passwd- etc/group- etc/shadow- etc/gshadow- etc/.pwd.lock
    ```
    注释（英文）写明：frr deb 的 maintainer script 本来建它们；frr 守护进程真的降权到 frr；uid/gid 300 与 host 的 `FRR_USER_UID/GID`（`rules/config`）一致，host 把 `/etc/sonic/frr` chown 给它再 bind mount 进来；不换成 `_daemon_` 的原因同 2B。`start.sh` 的 `chown frr:frr` 不改。home 与 shell 取 Task 3 Step 1 记下的值能用就用，不能用（`/bin/false` 不在镜像里）就用上面的写法并在注释里写明。
- Step 4 镜像自检：`image-check.sh <rock>`，fpm-frr 加 `--users frr --groups frr,frrvty --swss`；orchagent 不加 `--swss`（它要保留 orchagent）。
- Step 5 实机验证：三个都在 dut2 与 VS；swap 前保存 `show interfaces status`、`show ip bgp summary` 到 `/var/tmp/rockdeps-pre-<ctr>.txt`；开 `FEATURES="dhcp ndppd"`；fpm-frr 额外 `TSA; TSB; TSC`（TSC 回到 normal）与 BGP4-MIB `snmpwalk`。

### Task 8: 汇总与 PR

同 2A 计划 Task 12，差异：总览写进 `SUMMARY-2c-zh.md`（含 frr/frrvty 保留的理由、两台的 `features.sh restore` 结果）；分支 `feat/chiselled-rocks-batch2c`，提交信息 `build: chisel rocks: dhcp-relay, orchagent, fpm-frr`；只暂存三个 `rockcraft.yaml`。两台都 `features.sh restore`（dut2 会回到 2B 之前的配置，见 Global Constraints）。

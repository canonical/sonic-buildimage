# 第二批 2B：sysmgr / lldp / snmp / syncd-brcm 的 chisel 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把 2B 的四个 rock 改成 `base: bare`，Ubuntu archive 依赖全部来自 slice，依赖逐项有证据；新写 libprotobuf32t64、libdbus-c++-1-0v5、libsnmp40t64、libsnmp-base、snmp、snmpd、kmod、lz4 八个包的 slice。

**Architecture:** 与 2A 相同：复用 `data/2026-11-30-batch2-deps/tools/` 与 `~/.cache/rockdeps/tools/rock-deps/` 的 trace 工具，把容器列表换成 2B 的四个；dut2 + VS 的 trace ∪ 已入库的静态校准 ∪ sonic-mgmt 命令，得到每个 rock 的最小 slice 清单。新 slice 写好后追加进集成分支 `sonic-26.04`，逐个 rock 重写配方并在两套环境上验证（syncd-brcm 只在 dut2）。

**Tech Stack:** rockcraft 1.22（自带 chisel）、chisel-releases `ubuntu-26.04`（v3 格式）、bpftrace、Python 3、bash、qemu/KVM、SONiC `make`。

**Spec:** `docs/superpowers/specs/2026-11-30-chiselled-rocks-batch2-design-zh.md`（下称“设计”）。2A 计划 `docs/superpowers/plans/2026-11-30-chiselled-rocks-batch2a-plan-zh.md`（下称“2A 计划”）的步骤本计划直接引用，只写不同之处。

**三个仓库：** 同 2A 计划。代码仓库开发分支 `feat/chiselled-rocks-batch2b`（基于 `origin/202605_resolute` `26715f080`）。

## Global Constraints

- 2A 计划的 Global Constraints 全部适用；授权范围相同（用户 2026-12-07 确认沿用）：推 `fork` 分支、开 draft PR、只追加 merge `fork/sonic-26.04`（禁止 force-push）、最后推 `feat/chiselled-rocks-batch2b` 并开 PR、文档推 `202605_resolute_doc`。draft 转 ready 先问用户。
- 用户：**沿用 2A 的最终做法**（commit `36c733fb8`）：没人用的 syslog 用户直接删掉，不建 `_daemon_`（手工建的 `_daemon_` 会让将来的 `run-user: _daemon_` 打包冲突）。真正降权运行的两个用户按设计 6.5 回退规则保留原名、钉死 uid/gid、yaml 注释写原因（用户决定，2026-12-07）：
  - snmp：`Debian-snmp`（snmpd `-u Debian-snmp -g Debian-snmp`）；
  - lldp：`_lldpd`（lldpd 编译期定的 privsep 用户），不改 `src/lldpd`。
  uid/gid 取 Dockerfile 镜像里的值（Task 3 Step 1 记下），写法同第一批 `-R ${CRAFT_PRIME}`。
- 2B 不涉及 swss deb，不做设计 6.2 的 orchagent 过滤。
- syncd-brcm 只在 broadcom（dut2）上采集与验证；VS 上没有这个容器。
- dut2 需要 VPN：不需要 dut2 的步骤（Task 0–2、VS trace、Task 5 的 slice 编写）先做，需要时请用户开。

## Review Focus

1. **snmpd 降权后的文件访问**：`Debian-snmp` 要能读 `/etc/snmp/snmpd.conf`、写 `/var/lib/snmp`，pass 脚本 `sysDescr_pass.py` 由它执行。→ Task 7（snmp）Step 4 断言这些路径的属主/权限与 Dockerfile 镜像一致；Step 5 `snmpget sysDescr` 与 `snmpwalk` 有输出。
2. **snmpd 的 dlopen 与嵌入 perl**：snmpd 链接 `libperl.so.5.40`、`libsensors`、`libpci`，MIB 文件（`libsnmp-base`）在运行期按目录读取，ELF 闭包看不到。→ Task 4 对 snmp 明确 MIB 是否需要（SONiC 用数字 OID，`snmpd.conf` 里有无 `mibs`）；Task 7 Step 5 查容器日志里没有 `Cannot find module`/`Unknown Object Identifier` 之外的新错误（与基线对比）。
3. **lldpd 的 privsep chroot**：lldpd 以 `_lldpd` 身份 chroot 到 `/run/lldpd`（编译期定），镜像里要有该用户与目录。→ Task 7（lldp）Step 4 断言 `etc/passwd` 有 `_lldpd`；Step 5 `show lldp neighbors`、`lldpcli show chassis` 有输出。
4. **syncd 的运行期工具**：`syncd_start.sh` 与 bcm SDK 运行期调用 `modprobe`/`lsmod`（kmod）、`ethtool`、`lz4`（libsaibcm 的 Depends，可能用于 dump 压缩），trace 只覆盖正常启动。→ Task 4 对 syncd 逐个 grep `syncd_start.sh`、`bcmsh`、libsaibcm 字符串里的命令名；Task 7（syncd）Step 5 跑 `show techsupport` 子集里的 `bcmcmd`、`saidump`。
5. **sysmgr 的 rebootbackend 路径**：rebootbackend 只在 gNOI reboot 时被调用（dbus 到 host），正常启动只映射库。→ Task 7（sysmgr）Step 5 确认 rebootbackend active、`ldd` 无缺失；不真发 reboot。

---

## 文件结构

| 路径 | 职责 |
|---|---|
| `dockers/docker-{sysmgr,lldp,snmp}/rockcraft.yaml`、`platform/broadcom/docker-syncd-brcm/rockcraft.yaml` | 按设计重写 |
| 文档仓库 `data/2026-11-30-batch2-deps/traces/{dut2,vs}/<ctr>/` | 2B 的 trace 与 baseline（与 2A 同目录，按容器分子目录） |
| 文档仓库 `.../reports/<ctr>.md`、`<ctr>.slices.txt` | 2B 每个 rock 的最小清单与证据 |
| 文档仓库 `.../keep-debs.txt` | 追加 2B 四行 |
| 文档仓库 `.../REMOVALS-zh.md` | 追加“2B”一节 |
| 文档仓库 `.../SUMMARY-2b-zh.md` | 2B 总览（2A 的 `SUMMARY-zh.md` 不动） |
| 文档仓库 `.../tools/*` | 只做参数化（容器列表、2B 的 host 命令与功能检查），2A 默认值不变 |
| chisel-releases `feat-26.04-<pkg>`、`feat-26.10-<pkg>` | 新 SDF 与 spread 测试（snmp 系四个包可合为一个分支，见 Task 5） |

容器名与 rock 目录：`sysmgr`→`docker-sysmgr`、`lldp`→`docker-lldp`、`snmp`→`docker-snmp`、`syncd`→`docker-syncd-brcm`。

---

### Task 0: 执行环境就绪

同 2A 计划 Task 0。另外：VS 的 `docker ps` 要有 sysmgr、lldp、snmp；dut2 上要有 syncd。dut2 不通时先做 Task 1、2、Task 3 的 VS 部分与 Task 5。

### Task 1: 工具参数化

**Files:** Modify `tools/{hostcmds.sh,mgmt-replay.sh,validate.sh,image-check.sh,recipe-check.py,features.sh}`（文档仓库）与 `~/.cache/rockdeps/tools/rock-deps/` 下的同名副本。

- [ ] **Step 1:** `hostcmds.sh` 对 2B 容器加 host 侧命令：`show lldp table`、`show lldp neighbors`、`show snmpagentaddress`、`show runningconfiguration snmp`（不存在就跳过）、`snmpget -v2c -c <community> 127.0.0.1 1.3.6.1.2.1.1.1.0`（community 从 `SNMP_COMMUNITY` 表读，没有就 `public`）、`bcmcmd 'ps'`、`show platform syseeprom` 不碰。
- [ ] **Step 2:** `mgmt-replay.sh` 加 `sonic-mgmt-execs.tsv` 里 snmp、lldp、syncd、sysmgr 的只读命令（设计 4.4：snmp 的 `snmpget`/`snmpwalk`，lldp 的 `sed`，syncd 的 `ip`、`wc`）。
- [ ] **Step 3:** `validate.sh` 加功能检查：sysmgr `rebootbackend` active；lldp `lldpcli show chassis` 有输出；snmp `snmpwalk ... 1.3.6.1.2.1.1` 有输出；syncd `bcmcmd ps` 有输出、`syncd` 进程在。
- [ ] **Step 4:** `image-check.sh`、`recipe-check.py` 加 `--users <name,...>` 参数：断言 `etc/passwd` 只含 base-passwd 的用户加列出的用户，且没有 `syslog`、`_daemon_`。
- [ ] **Step 5:** `host-callers.sh 'sysmgr|lldp|snmp|syncd' > host-callers-2b.txt`。

Expected: `bash -n` 全部通过；`ROCKDEPS_DRYRUN=1 ROCKDEPS_CTRS=sysmgr,lldp,snmp,syncd bash hostcmds.sh` 列出新命令；2A 默认值下输出不变。

### Task 2: 构建 2B 的 target 产物

- [ ] **Step 1:** `make target/docker-sysmgr.gz target/docker-lldp.gz target/docker-snmp.gz target/docker-syncd-brcm.gz 2>&1 | tee ~/.cache/rockdeps/batch2/make-2b.log`
- [ ] **Step 2:** `./build_rocks.sh --list docker-sysmgr docker-lldp docker-snmp docker-syncd-brcm` 输出四个。

### Task 3: 基线与 trace

同 2A 计划 Task 3，`ROCKDEPS_CTRS=sysmgr,lldp,snmp,syncd`（VS 去掉 syncd）。不同处：

- [ ] **Step 1:** 不需要打开额外功能。记下 Dockerfile 镜像与现 rock 里 `Debian-snmp`、`_lldpd` 的 uid/gid，以及 `/var/lib/snmp`、`/run/lldpd` 等属于它们的路径（`docker exec <c> find / -xdev -user <u>`）。
- [ ] **Step 2:** 基线路径 hostcmds、restart、reload、cold、warm（warm 在 2A 时两台都失败，照记）。
- [ ] **Step 3:** 回放 sonic-mgmt 命令（Task 1 Step 2）。

### Task 4: 最小依赖清单

同 2A 计划 Task 4（`analyze.py` → `pick-slices.py` → `minimise` → `direct-libs.py` → `closure-check.sh`），另外必须给出结论：

- snmp：`snmp`（`snmpget`/`snmpwalk` 只给测试与 host 命令用，还是 snmpd 也要）；`libsnmp-base` 的 MIB 文件是否需要（Review Focus 2）；`libperl5.40` 的 perl 模块目录是否需要（snmpd.conf 有无 `perl` 指令）；ipmitool（#1168）的消费者（`sonic_ax_impl` 是否调用）。
- lldp：`libsnmp40t64` 的消费者是 lldpd 的 AgentX（`lldpd -x`？服务命令行没有 `-x`，确认是否只是 `DT_NEEDED`）；pciutils（#1164）的消费者。
- sysmgr：libprotobuf32t64、libdbus-c++-1-0v5 只有 rebootbackend 链接。
- syncd-brcm：libprotobuf 是否真需要（设计 6.3 的重排条件）；kmod、lz4、ethtool 的调用点；`libsaibcm` 的 `DT_NEEDED`。
- 四个都有的 socat、sonic-eventd、`swss_vars.j2`、`container_startup.py`、jinjanator、click：按 2A 结论处理（删，除非 trace 推翻），在 REMOVALS 里写一行。
- 自建同名包补丁复核：lldpd（`src/lldpd/patch/`）。
- Python：每个 rock 的保留范围；`install-python` 的 wheel 列表（snmp 的 `hiredis`、`pyyaml`、`smbus`，lldp 的 `sonic_d`）。

如果新 slice 清单多出设计 6.3 之外的包，或其中有写不出上游会接受的 slice 的，停下交用户决定；只是变少就照常进行，在 `SUMMARY-2b-zh.md` 里记一笔。

### Task 5: 新写八个包的 slice

同 2A 计划 Task 5（chisel-slicer skill、spread、26.04 + 26.10 两个 draft PR、PR 标题 `feat(26.04): add <pkg> slices`）。分支划分：

| 分支 | 包 | 至少要有的 slice |
|---|---|---|
| `feat-26.04-libprotobuf32t64` | libprotobuf32t64 | `libs` |
| `feat-26.04-libdbus-c++-1-0v5` | libdbus-c++-1-0v5 | `libs` |
| `feat-26.04-net-snmp` | libsnmp-base、libsnmp40t64、snmp、snmpd | 按 Task 4：`libsnmp40t64_libs`，`snmpd_bins`、`snmp_bins`；`libsnmp-base` 只在 Task 4 确认需要 MIB 时写 |
| `feat-26.04-kmod` | kmod | `bins`（`modprobe`、`lsmod` 等按 Task 4） |
| `feat-26.04-lz4` | lz4 | `bins` |

依赖里没有 slice 的库（例如 snmpd 的 `libwrap0` 之外的）停下报告。Task 4 判定不需要的包不写。

### Task 6: 追加集成分支

同 2A 计划 Task 6：先 `git merge --no-ff origin/ubuntu-26.04`，再按顺序 merge Task 5 的 26.04 分支。cut 校验覆盖第一批四个、2A 五个、2B 四个的 `slices.txt`；回归打包第一批与 2A 的九个 rock。

### Task 7: 逐个改造 rock

顺序：**sysmgr → lldp → snmp → syncd-brcm**（syncd 需要 dut2，放最后）。每个 rock 的 Step 1–7 同 2A 计划 Task 7–11，差异：

- Step 1 配方：
  - 不做 orchagent 过滤；没有 swss deb。
  - 用户：sysmgr、syncd-brcm 不建任何用户。lldp 建 `_lldpd`、snmp 建 `Debian-snmp`，在 setup part 的 `override-prime` 里：
    ```
    groupadd -R ${CRAFT_PRIME} -g <gid> <user>
    useradd -R ${CRAFT_PRIME} -M -r -u <uid> -g <gid> -d <home> -s /usr/sbin/nologin <user>
    rm -f etc/passwd- etc/group- etc/shadow- etc/gshadow- etc/.pwd.lock
    ```
    `<uid>/<gid>/<home>` 用 Task 3 Step 1 记下的值，属于它们的目录在这里 `install -d -o -g`。注释（英文）写明：该 deb 的 maintainer script 本来建这个用户；snmpd/lldpd 真的降权到它；不换成 `_daemon_` 是因为手工建的 `_daemon_` 会与将来的 `run-user: _daemon_` 冲突（lldp 另加：privsep 用户是 lldpd 编译期定的）。
  - snmp 的 `unzip sysDescr_pass.py` 那一步保留（放进 `sonic-debs` 之外的 part 或 setup part 的 `override-build`）。
  - syncd-brcm 保留 `rdb-cli` 的 `chmod +x`；platforms 只有 amd64。
- Step 4 镜像自检：`image-check.sh <rock> --users <...>`（lldp `_lldpd`，snmp `Debian-snmp`，另两个空）；snmp 额外核对 Review Focus 1 的路径属主。
- Step 5 实机验证：sysmgr、lldp、snmp 在 dut2 与 VS；syncd-brcm 只在 dut2，`sudo systemctl restart syncd` 会连带 swss，验证完确认 `show interfaces status` 与替换前一致。

### Task 8: 汇总与 PR

同 2A 计划 Task 12，差异：总览写进 `SUMMARY-2b-zh.md`（含两个保留用户的理由、syncd 只在 dut2 验证）；分支 `feat/chiselled-rocks-batch2b`，提交信息 `build: chisel rocks: sysmgr, lldp, snmp, syncd-brcm`；只暂存四个 `rockcraft.yaml`。

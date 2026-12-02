# 第二批 2A：sonic-gnmi / teamd / macsec / nat / sflow 的 chisel 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把 2A 的五个 rock 改成 `base: bare`，Ubuntu archive 依赖全部来自 slice，依赖逐项有证据；deb 自建用户换成 `_daemon_`；swss 系 rock 去掉不运行的 orchagent 与 libdashapi；新写 conntrack、dmidecode 两个包的 slice。

**Architecture:** 取回第一批的 trace 工具并把容器列表参数化，在 dut2 与 VS 上采集五个容器的真实依赖，与已入库的静态校准、sonic-mgmt 测试命令取并集，得到每个 rock 的最小 slice 清单。新 slice 写好后追加进集成分支 `sonic-26.04`。逐个 rock 按 `docker-router-advertiser/rockcraft.yaml` 的结构重写配方，在两套环境上验证。

**Tech Stack:** rockcraft（`latest/stable`，自带 chisel）、chisel-releases `ubuntu-26.04`（v3 格式）、bpftrace、Python 3、bash、qemu/KVM、SONiC `make`。

**Spec:** `docs/superpowers/specs/2026-11-30-chiselled-rocks-batch2-design-zh.md`（下称“设计”）。它引用的 `2026-11-11-chiselled-rocks-batch1-design-zh.md` 称“第一批设计”。节号指相应文档的节号。

**三个仓库：**
- 文档：`~/repos/sonic-buildimage-doc`（`202605_resolute_doc`），本计划与证据数据在这里。
- 代码：`~/repos/sonic-buildimage`（`202605_resolute`），下文“仓库”指它，路径都相对它的根目录。
- slice：`~/repos/chisel-releases`，remote `origin` = `canonical/chisel-releases`，`fork` = `jy5275/chisel-releases`。

## Global Constraints

- 代码仓库：Task 12 在开发分支 `feat/chiselled-rocks-batch2a` 上提交、推送到 `origin`（`canonical/sonic-buildimage`），并向 `202605_resolute` 开 PR，不用问用户（已获批准）；在那之前改动留在工作区。文档仓库：证据数据随 Task 12 提交、推送到 `202605_resolute_doc`。chisel-releases（已获用户批准）：向 `fork/sonic-26.04` 推送 merge 提交（设计 6.1，只追加，**禁止 force-push**）；新 SDF 开发分支推送到 `fork`，并向 `canonical/chisel-releases` 开 **draft** PR。把 draft 转为 ready for review，要先问用户。
- 集成分支引用写法固定：`source: https://github.com/jy5275/chisel-releases.git`、`source-type: git`、`source-branch: sonic-26.04`、`source-depth: 1`，不用 `source-commit`。
- 过渡写法照搬 `dockers/docker-router-advertiser/rockcraft.yaml`：`slices-interim` part 加注释掉、列表逐项相同的 `ubuntu-slices` part；注释列出依赖的 PR 号与合并后的三步操作；yaml 注释用英文。
- 口径：自建 deb 保留 `dpkg -x`（第一批设计第 3 节第 3、4 类）；PyPI wheel 不处理；只为 broadcom 镜像依赖的包写 slice；VS 上的真实依赖也要保留。
- 依赖覆盖标准：dut2（Dell S5232F）与 VS 不回退，其他 vendor 平台不专门审查（设计第 2 节）。
- sonic-mgmt（`canonical/sonic-mgmt@202605_resolute`）测试在容器里执行的命令算消费者（设计 4.4）。
- 容器以 root 运行，不设 `run-user`。deb 自建用户换成 `_daemon_`（uid/gid 584792）；换不了就回退原用户，并写注释说明（设计 6.5）。第一批四个 rock 不动。
- 写不出上游会接受的 slice 时，停下交用户决定（设计 6.3）。
- 不登录或修改 `et3-dh3-f-sw1`。dut2 需要公司 VPN，连不上时停下请用户开。
- VS 只用本机虚拟机 `~/.cache/rockdeps/vs/sonic-vs.img`（CI 镜像 `202605_resolute.0-7a081af43`），不在本地构建 VS 镜像。
- 只做 amd64，不改 CI，不改 `slave.mk`。
- 体积基线（VS 上的 Dockerfile/现 rock 镜像）：sonic-gnmi 390M、teamd 285M、macsec 288M、nat 277M、sflow 275M（`du -sh` 导出的 rootfs）。

## Review Focus

1. **功能平时没打开，trace 采不到**：nat（`NAT_GLOBAL` 的 admin_mode）、sflow（`SFLOW` global 的 admin_state）、macsec（没有 profile 时 wpa_supplicant 不启动）。期望打开后照常工作。→ Task 3 采集时临时打开这些功能，跑完恢复；Task 7–11 验证里也打开一次。
2. **swss deb 里引用 orchagent 的工具**：`orchagent_restart_check`、`swssloglevel` 等在这些容器里被调用。期望不报找不到文件。→ Task 7–11 Step 2 的静态检查：primed rootfs 里，除 swss deb 自带的工具外，没有脚本或配置执行 `orchagent`。另外核对 `host-callers.txt` 与 sonic-mgmt 清单，没有对这五个容器执行 `orchagent` 或 `dash_api_utils`。
3. **host 侧 `docker exec` 进这些容器**：`show interfaces portchannel`（teamdctl）、`show nat ...`、`show sflow`、`show macsec`、techsupport。期望照常输出。→ Task 1 生成 `host-callers.txt`，Task 7–11 Step 5 逐条执行。
4. **syslog 换成 `_daemon_` 后的属主**：镜像里不能再有文件属于 uid 999 或叫 syslog 的用户，rsyslog 写日志不受影响。→ Task 7–11 Step 2 断言 `find <rootfs> -user 999 -o -group 1001` 为空、`grep syslog etc/passwd` 为空，Step 5 确认 host 的 `/var/log/syslog` 能收到该容器的日志。
5. **Python 运行时的取舍**：除 sflow（`port_index_mapper.py`）外，VS 上这些容器都没有 Python 进程常驻。但 sonic-mgmt 的 syslog 限速测试会在每个容器里跑 `python3` 加 `sonic_py_common.logger`，所以不能像 eventd 那样把 Python 整个删掉。→ Task 4 对每个 rock 给出 Python 需要哪些部分；Task 7–11 Step 5 回放 `log_generator.py`。

---

## 文件结构

| 路径 | 职责 |
|---|---|
| `~/.cache/rockdeps/tools/rock-deps/`（不入库） | 从 `76157abbb` 取回的 trace 工具，容器列表改为参数 |
| `dockers/docker-{sonic-gnmi,teamd,macsec,nat,sflow}/rockcraft.yaml` | 按设计重写 |
| 文档仓库 `docs/superpowers/data/2026-11-30-batch2-deps/traces/{dut2,vs}/<ctr>/` | trace 原始数据与 baseline |
| 文档仓库 `.../2026-11-30-batch2-deps/reports/<rock>.md`、`<rock>.slices.txt` | 每个 rock 的最小清单与证据 |
| 文档仓库 `.../2026-11-30-batch2-deps/REMOVALS-zh.md`、`SUMMARY-zh.md` | 删除项（证据、症状、恢复方式）与总览 |
| chisel-releases 分支 `feat-26.04-conntrack`、`feat-26.10-conntrack`、`feat-26.04-dmidecode`、`feat-26.10-dmidecode` | 新 SDF 与 spread 测试 |

容器名与 rock 目录对应：`gnmi`→`docker-sonic-gnmi`、`teamd`→`docker-teamd`、`macsec`→`docker-macsec`、`nat`→`docker-nat`、`sflow`→`docker-sflow`。

---

### Task 0: 执行环境就绪

- [ ] **Step 1: 本机资源与工具**

Run: `nproc; free -g | awk '/Mem/{print $7}'; df -h --output=avail ~ | tail -1; rockcraft --version; lxc list >/dev/null && echo lxd-ok; sudo -n true && echo sudo-ok; cat .platform`
Expected: 可用内存 ≥ 10 GB（VS 虚拟机占 8 GB，`make` 也要内存），磁盘 ≥ 100 GB，`lxd-ok`、`sudo-ok`，平台为 `broadcom`。内存不够就停下告诉用户，由用户决定关掉哪些进程。

- [ ] **Step 2: 两套参考环境**

Run: `ssh -o ConnectTimeout=15 dut2 'sudo -n true && show version | head -2'`；`sshpass -p YourPaSsWoRd ssh -F ~/.cache/rockdeps/vs/ssh_config sonic-vs 'docker ps --format {{.Names}}'`（VS 没起来时用 `~/.cache/rockdeps/tools/vs-vm.sh start`）
Expected: dut2 可登录（不通就停下请用户开 VPN）；VS 的 `docker ps` 包含 gnmi、teamd、macsec、nat、sflow。

---

### Task 1: 取回 trace 工具并参数化

**Files:**
- Create: `~/.cache/rockdeps/tools/rock-deps/{trace.bt,collect.sh,run-paths.sh,hostcmds.sh,host-callers.sh,analyze.py,test_analyze.py}`，内容取自 `git show 76157abbb:scripts/rock-deps/<file>`（只在本机分支 `backup/chiselled-rocks-pre-rewrite` 上）

**Interfaces:**
- Produces:
  - `run-paths.sh <host-label> <outdir> [path...]`：容器列表取环境变量 `ROCKDEPS_CTRS`，缺省仍为 `database,radv,eventd,mgmt-framework`。
  - `hostcmds.sh`：容器列表取 `ROCKDEPS_CTRS`（逗号分隔），并对 2A 容器执行它们各自的 host 侧命令（见 Step 2）。
  - `host-callers.sh <container-regex>`：第一批已支持，不改。
  - `analyze.py`：不改，参数同 `analyze-batch1.sh`。

- [ ] **Step 1: 取回文件，跑原有测试**

Run: `cd ~/.cache/rockdeps/tools/rock-deps && python3 -m pytest test_analyze.py -q`
Expected: PASS。

- [ ] **Step 2: 参数化容器列表，补 2A 的 host 侧命令**

`run-paths.sh` 里 `ctrs=` 与 `hostcmds.sh` 里 `ctrs=(...)` 改成读 `ROCKDEPS_CTRS`。`hostcmds.sh` 另外对 2A 容器执行这些命令（每条 `>/dev/null 2>&1`，失败不中断）：`show interfaces portchannel`、`teamshow`、`show nat config`、`show nat translations`、`show sflow`、`show sflow interface`、`show macsec`。每个容器执行 `docker exec -i <c> ps aux`。

- [ ] **Step 3: 生成 host 侧调用清单**

Run: `~/.cache/rockdeps/tools/rock-deps/host-callers.sh 'gnmi|teamd|macsec|nat|sflow' > <doc>/docs/superpowers/data/2026-11-30-batch2-deps/host-callers.txt`
（脚本用 `cd "$(dirname "$0")/../.."` 定位仓库：先在仓库根目录建临时符号链接 `scripts/rock-deps -> ~/.cache/rockdeps/tools/rock-deps`，跑完删掉。）
Expected: 文件非空；`bash -n` 检查 `run-paths.sh`、`hostcmds.sh` 通过。

---

### Task 2: 构建 2A 所需的 target 产物

- [ ] **Step 1: 构建五个 Dockerfile 镜像与它们的 deb**

`build_rocks.sh` 需要 `target/<rock>.gz`（读取标签）和 `target/debs/resolute/` 里的 deb：swss、libsairedis、libsaimetadata、libteam5、libteamdctl0、libteam-utils、libnexthopgroup、wpasupplicant、sonic-gnmi、sonic-mgmt-common 等，现在都还没有。
Run: `make target/docker-sonic-gnmi.gz target/docker-teamd.gz target/docker-macsec.gz target/docker-nat.gz target/docker-sflow.gz 2>&1 | tee ~/.cache/rockdeps/batch2/make-2a.log`
Expected: 五个 `.gz` 生成。中途 sudo 步骤失败，或内存、磁盘不够，就停下请用户。

- [ ] **Step 2: 确认没动 rock 的打包流程**

Run: `./build_rocks.sh --list | grep -cE 'docker-(sonic-gnmi|teamd|macsec|nat|sflow)$'`
Expected: `5`。

---

### Task 3: 基线与 trace（dut2、VS）

**Interfaces:**
- Consumes: Task 1 的 `run-paths.sh`、`hostcmds.sh`
- Produces: `<doc>/docs/superpowers/data/2026-11-30-batch2-deps/traces/{dut2,vs}/<ctr>/trace-<path>.txt`、`plan.yaml`、`baseline.md`；rootfs 导出放 `~/.cache/rockdeps/batch2/traces/`，不入库。

- [ ] **Step 1: 临时打开平时不开的功能（两台都做，记下原状态）**

Run（在交换机上）：`sudo config nat feature enable; sudo config sflow enable; sudo config sflow interface enable all`。macsec：dut2 上若有连着对端的端口，按 `config macsec profile add` 配一个测试 profile 并绑到一个端口；没有对端就记 SKIP，wpa_supplicant 只走静态分析。
Expected: `show nat config` 显示 enabled；`show sflow` 显示 up；`docker exec sflow pebble services` 里 hsflowd active。

- [ ] **Step 2: 基线**

Run: `ROCKDEPS_CTRS=gnmi,teamd,macsec,nat,sflow run-paths.sh dut2 <outdir>`，VS 同样跑一次，加上 `ROCKDEPS_SSH`/`ROCKDEPS_SCP`（`vs-vm.sh ssh-prefix`、`scp-prefix`）。路径：hostcmds、restart、reload、cold、warm。
Expected: `baseline.md` 每条路径 PASS/FAIL/SKIP。第一批时 VS warm 就失败（swss、snmp、sflow 起不来），这次照记；FAIL 的路径不参与验收（第一批设计 6.2 “基线先行”）。

- [ ] **Step 3: 回放 sonic-mgmt 测试命令（trace 中）**

从 `sonic-mgmt-execs.tsv` 取这五个容器的行，加上设计 4.4 的通用命令，在 trace 期间各执行一次。只回放只读命令和无副作用的命令（`ls`、`mount | grep /etc/hosts`、`pidof rsyslogd`、`echo test | logger -t rate-limit-test`、`python3 -c 'from sonic_py_common import logger'`、`teamdctl <pc> state`、`cat ...`）；`pkill`、`rm` 之类只核对命令在不在。结果存成 `trace-mgmt.txt`。
Expected: 文件非空。

- [ ] **Step 4: 恢复 Step 1 改过的配置**，确认 `show nat config`、`show sflow` 回到原状态。

---

### Task 4: 最小依赖清单

**Interfaces:**
- Consumes: Task 3 的 trace；已入库的 `reports/<rock>.txt`（静态校准）、`sonic-mgmt-execs.tsv`、`host-callers.txt`
- Produces: `reports/<rock>.md`、`reports/<rock>.slices.txt`（每行一个 slice，已用 `analyze.py minimise` 去掉 essential 已带进的 slice）、`REMOVALS-zh.md`、`SUMMARY-zh.md`

- [ ] **Step 1: 分析**

对每个容器运行 `analyze.py --rootfs <rootfs.tar> --trace <dut2 与 vs 的 trace-*.txt> --contents ~/.cache/rockdeps/contents/*.gz --chisel-release ~/repos/chisel-releases --recipe dockers/<dir>/rockcraft.yaml --out reports/<rock>.md`。chisel-release 要先 checkout 到“`fork/sonic-26.04` + 设计 6.1 的九个 PR”的本地预览分支，这样已有 PR 的 slice 能匹配上。不提交、不推送。macsec 加 `--extra-roots /usr/sbin/wpa_supplicant`。
Expected: 每个 archive 包都有至少一条证据。

- [ ] **Step 2: 人工合并三路证据**

- 把静态校准里有、trace 里没有的包，逐个看消费者后决定是否保留，标 `static-only`。
- sonic-mgmt 命令对应的 slice，标 `mgmt-test`。
- 自建 deb 逐个过准入标准，至少给出这三个的结论：socat（第一批四个都删了）、libdashapi（按设计 6.2 删）、sonic-eventd。
- Python：给出每个 rock 要保留的范围（install-python 的 wheel、`python3.14_core` 等 slice、`python3-swsscommon`），依据是 trace 与 `log_generator.py`。
- 同名自建包（libteam5、wpasupplicant）的补丁复核结论（设计第 2 节）：补丁是否都已在 resolute archive 版里。

- [ ] **Step 3: 写 `REMOVALS-zh.md` 与 `SUMMARY-zh.md`**

格式同 `data/2026-11-11-batch1-deps/` 下的同名文件：每个删除项一行，写动态证据、静态证据、判断错时的症状、恢复方式。

- [ ] **Step 4: 记录并继续**（用户 2026-11-30 决定：只记录，不用等审阅）

Expected: 删除项、Python 取舍、新 slice 清单都已写进 `SUMMARY-zh.md` 和 `REMOVALS-zh.md`，然后进入 Task 5。新 slice 清单预期只有 conntrack、dmidecode。如果多出其他包，并且其中有写不出上游会接受的 slice 的，按设计 6.3 停下来交给用户决定；其余的照常写，在 `SUMMARY-zh.md` 里记一笔。

---

### Task 5: 新写 conntrack、dmidecode 的 slice

**Interfaces:**
- Consumes: Task 4 里这两个包要切的文件（nat：`/usr/sbin/conntrack`；sflow：`/usr/sbin/dmidecode`，及 trace 到的其他文件）
- Produces: 本地分支 `feat-26.04-<pkg>`、`feat-26.10-<pkg>`，基于最新的 `origin/ubuntu-26.04` / `origin/ubuntu-26.10`

- [ ] **Step 1: 用 chisel-slicer skill 写 SDF 和 spread 测试**（chisel-releases 的 `AGENTS.md` 要求）。slice 至少有 `bins`，库依赖用已有 slice（conntrack 依赖的 libnetfilter-conntrack3、libmnl0 等，没有 slice 的停下报告）。
- [ ] **Step 2: 本地验证**

Run: `chisel cut --release ./ --root /tmp/opencode/cut-<pkg> <pkg>_bins`，然后在 cut 出的 rootfs 里用 `chroot` 运行 `conntrack --version` / `dmidecode --version`；再按 skill 跑 spread。
Expected: cut 成功，命令能运行，spread 通过。

- [ ] **Step 3: forward port 到 26.10**，验证方法同 Step 2。
- [ ] **Step 4: 推送并开 draft PR**（不用问用户）

Run: `git push fork feat-26.04-<pkg> feat-26.10-<pkg>`，再执行 `gh pr create --draft --repo canonical/chisel-releases --base ubuntu-26.04 --head jy5275:feat-26.04-<pkg>`；26.10 的 PR 同样开，描述里注明是哪个 PR 的 forward port。标题格式与已有 PR 一致：`feat(26.04): add <pkg> slices`。
Expected: 每个包两个 draft PR，把 PR 链接记进 `SUMMARY-zh.md`。

---

### Task 6: 追加集成分支 `sonic-26.04`

**Interfaces:**
- Consumes: 设计 6.1 的九个 PR（#1163、#1164、#1165、#1166、#1167、#1168、#1170、#1171、#881）、Task 5 的两个 26.04 分支
- Produces: `fork/sonic-26.04` 新的 head

- [ ] **Step 1: 追加 merge**

```bash
cd ~/repos/chisel-releases && git fetch origin fork
for n in 1163 1164 1165 1166 1167 1168 1170 1171 881; do git fetch origin pull/$n/head:refs/pr/$n; done
git checkout sonic-26.04 && git merge --ff-only fork/sonic-26.04
git merge --no-ff origin/ubuntu-26.04
git merge --no-ff refs/pr/1163 ... refs/pr/881 fork/feat-26.04-conntrack fork/feat-26.04-dmidecode   # 按编号顺序，一次一个
```
有冲突就停下报告（#1166、#1167 都改了 libpcap0.8t64、libibverbs1）。不擅自解决 SDF 语义冲突。

- [ ] **Step 2: 验证所有 slice 清单都能 cut 出来**

Run: 对 2A 五个 `reports/<rock>.slices.txt`，以及第一批四个 `data/2026-11-11-batch1-deps/reports/*.slices.txt`，各执行 `chisel cut --release ./ --root /tmp/opencode/cut-<name> $(cat <file>)`
Expected: 九个都成功。

- [ ] **Step 3: 推送（不 force）**

Run: `git push fork sonic-26.04`
Expected: fast-forward 推送成功；被拒说明远端前进了，`git merge fork/sonic-26.04` 后重跑 Step 2。

- [ ] **Step 4: 第一批回归**

Run: `./build_rocks.sh docker-database docker-router-advertiser docker-eventd docker-sonic-mgmt-framework && scripts/rock_image_check.sh`
Expected: 四个都 pack 成功、检查 PASS。

---

### Task 7–11: 逐个改造 rock

顺序：**Task 7 sonic-gnmi → 8 teamd → 9 macsec → 10 nat → 11 sflow**。nat 和 sflow 要等 Task 6 合入新 slice。前一个通过后再做下一个。

**Files:**
- Modify: `dockers/<dir>/rockcraft.yaml`

**Interfaces:**
- Consumes: Task 4 的 `reports/<rock>.slices.txt` 与 `<rock>.md`；Task 6 的集成分支

- [ ] **Step 1: 重写 `rockcraft.yaml`**（以 `docker-router-advertiser/rockcraft.yaml` 为模板）
  - `base: bare`、`build-base: ubuntu@26.04`，`description` 改为 `A Chiselled rock for ...`。services 不变。
  - `slices-interim`：cut 列表 = `<rock>.slices.txt`，必含 `base-files_base`、`base-files_chisel`、`base-passwd_data`。注释列出这个 rock 实际用到的待合并 PR：#1104、#1525，nat 加 conntrack 的 PR，sflow 加 dmidecode 的 PR。`stage:` 排除 `usr/lib/python3.14/sitecustomize.py` 与 `etc/rsyslog.d/50-default.conf`。下方是逐项相同的注释掉的 `ubuntu-slices`。
  - `sonic-debs`：`source: debs`，只 `dpkg -x` Task 4 确认有消费者的 deb。不再解包 libdashapi，第一批的结论是 socat 也不解包。`organize: var/run/redis: run/redis`；`stage` 排除 `var/run`、`usr/share/doc`、`usr/share/man`。
  - swss 系（teamd、macsec、nat、sflow）：在 `sonic-debs` 的 `prime:` 里写 `- -usr/bin/orchagent`，上面加设计 6.2 的英文注释（三行，指向 `docs/superpowers/data/2026-11-30-batch2-deps`）。
  - `setup-<name>`：`plugin: dump`、`source: .`、`after: [slices-interim, sonic-debs]`，`organize` 照搬原配方。原配方 `prime:` 里排除 `source: .` 杂项的逻辑，改成 radv 那样的 `stage: [etc/supervisor/, usr/]` 白名单（原配方 organize 到别处的路径要一起列进去）。`override-prime` 里拷 `rsyslog.conf`、`manifest.json`、`envs`（原配方有才拷），然后建用户：
    ```
    groupadd -R ${CRAFT_PRIME} -g 584792 _daemon_
    useradd -R ${CRAFT_PRIME} -M -r -u 584792 -g 584792 _daemon_
    rm -f etc/passwd- etc/group- etc/shadow- etc/gshadow- etc/.pwd.lock
    ```
    注释写明它替代了原来的 syslog 用户（rsyslog 不降权，日志属主 root:adm，见设计 6.5）。
  - Python：按 Task 4 的结论。需要 wheel 时照搬 radv 的 `pip-interpreter` 加 `install-python` 两个 part，去掉 `python3-venv`，wheel 列表只留 Task 4 确认的。
    - 后续更正（2026-12-02）：2A 和 eventd 的 slices-interim 含 `python3-yaml_libs`，它依赖 `python3_standard`，已带入 pip 需要的完整标准库；`pip-interpreter` 不增加任何文件，已从这些配方删除（重建后镜像文件树不变）。没有任何 slice 带入完整标准库的配方仍需要它。
  - 删掉 `add-user` part（`overlay-script`）和所有 `stage-packages`。
  - 配方顶部加注释：`# Removed dependencies and why: see sonic-buildimage 202605_resolute_doc docs/superpowers/data/2026-11-30-batch2-deps/REMOVALS-zh.md`。

- [ ] **Step 2: 配方静态检查**

Run: 一个 Python 片段解析 yaml，断言：
- `base == "bare"`；
- 没有 part 含 `overlay-script` 或 `stage-packages`；
- `slices-interim` 的 cut 列表集合等于注释里 `ubuntu-slices` 的列表集合；
- 没有 `libdashapi`、`socat`；
- swss 系的 `sonic-debs.prime` 含 `-usr/bin/orchagent`；
- 配方里没有 `syslog` 用户。

Expected: 全部通过。

- [ ] **Step 3: 构建**

Run: `./build_rocks.sh <dir> && scripts/rock_image_check.sh`
Expected: pack 成功；该 rock `PASS ... entrypoint '/usr/bin/pebble enter'`。

- [ ] **Step 4: 镜像自检（本机 docker）**

Run: `docker load -i target/<dir>.gz`，然后：
- 对每个 service 的可执行文件执行 `docker run --rm --entrypoint <exe> <img> --help`（或 `--version`），输出里不能有 `cannot open shared object file`、`not found`；
- `docker create` 后 `docker export`，确认：
  - `var/lib/chisel/manifest.wall` 存在；
  - `usr/bin/orchagent`、`usr/lib/libdashapi.so` 不存在；
  - `etc/passwd` 里有 `_daemon_:x:584792:584792`、没有 `syslog`；
  - `find` 不到属主为 999 或属组为 1001 的文件；
- 用 `du -sh` 记录导出 rootfs 的体积，写进 `<rock>.md`。

Expected: 全部通过。

- [ ] **Step 5: dut2 与 VS 实机验证**

在每台机器上用 `docker load` 覆盖 `<dir>:latest`，然后 `sudo systemctl restart <feature>`。逐项执行：
- `baseline.md` 里 PASS 的路径；
- `scripts/vs_rock_runtime_check.sh <dir>`，broadcom 上 `ALLOWED_ERRORS` / `OPTIONAL_FEATURES` 不适用的地方在输出里说明；
- 功能自检：

  | rock | 检查 |
  |---|---|
  | gnmi | `gnmi-native` 进程在运行，127.0.0.1 上的 gnmi 端口在监听 |
  | teamd | 有 PortChannel 时 `show interfaces portchannel` 状态正常，`docker exec teamd teamdctl <pc> state` 有输出 |
  | macsec | 按 Task 3 Step 1 的方式（能配时）配 profile，`show macsec` 有输出 |
  | nat | 打开 nat 功能后，natmgrd、natsyncd 都在运行，`show nat config` 正常 |
  | sflow | 打开 sflow 后 hsflowd 在运行，`show sflow` 正常 |

- `host-callers.txt` 里针对这个容器的每条命令；
- 设计 4.4 里这个 rock 的命令和通用命令都执行一遍。`echo test | logger -t rate-limit-test` 和 `log_generator.py` 打的日志要能在 host 的 `/var/log/syslog` 里看到。

改过的 nat、sflow、macsec 配置验证完要恢复。
Expected: 全部 PASS；该容器日志里没有 `ImportError|Traceback|cannot open shared object file|undefined symbol`。

- [ ] **Step 6: 删除项核对**

`git diff dockers/<dir>/rockcraft.yaml` 里删掉的每个包和每行 `dpkg -x`，在 `REMOVALS-zh.md` 里都要有对应的一行。验证中发现删错了，就加回去，并在 REMOVALS 那一行注明“已恢复”和原因。

- [ ] **Step 7: 留在工作区，不提交**；在 `<rock>.md` 里记下 `git diff --stat` 与体积对比。

用户回退规则：如果把 syslog 换成 `_daemon_` 导致 Step 5 有失败（比如有脚本按名字找 syslog），就回退为原来的 syslog 用户（`groupadd -g 1001 syslog`、`useradd -u 999 -g adm syslog`），在配方里注释原因，在 `SUMMARY-zh.md` 里记录。

---

### Task 12: 汇总与 PR 草稿

- [ ] **Step 1:** 把体积对比、`_daemon_` 替换的结果（哪些 rock 回退了、为什么）、未覆盖的场景（chassis、multi-ASIC、非参考平台）写进 `SUMMARY-zh.md`。
- [ ] **Step 2:** 起草 PR 描述，格式同 PR #31：英文；不写行数和测试用例数；列出用到的待合并 slice PR。
- [ ] **Step 3: 提交并开 PR**（不用问用户）

在仓库建分支 `feat/chiselled-rocks-batch2a`（基于最新的 `origin/202605_resolute`），只暂存五个 `rockcraft.yaml`，提交信息用 `build: chisel rocks: sonic-gnmi, teamd, macsec, nat, sflow`。推送后执行 `gh pr create --repo canonical/sonic-buildimage --base 202605_resolute`，用 Step 2 的描述。文档仓库的 `data/2026-11-30-batch2-deps/` 与本计划用 `docs:` 前缀提交，推送到 `202605_resolute_doc`。
Expected: PR 链接；PR 的 CI（含 `test-vs`）不能取消，失败时读日志修复，再追加提交。

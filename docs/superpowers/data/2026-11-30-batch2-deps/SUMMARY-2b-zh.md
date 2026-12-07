# 2B 四个容器的真实依赖（sysmgr / lldp / snmp / syncd-brcm）

**采集日期**：2026-12-07
**对应设计**：`docs/superpowers/specs/2026-11-30-chiselled-rocks-batch2-design-zh.md`
**对应计划**：`docs/superpowers/plans/2026-12-07-chiselled-rocks-batch2b-plan-zh.md`
**删除项**：`REMOVALS-zh.md` 的“2B”一节
**代码 PR**：canonical/sonic-buildimage#46

## 1 · 采集

| 项 | 内容 |
|---|---|
| VS | 本机 KVM 虚拟机，镜像 `202605_resolute.0-7a081af43`（2A 的五个 rock 已替换进去）；sysmgr、lldp、snmp 的 rootfs 从这里导出 |
| broadcom | dut2（Dell S5232F），镜像 `HEAD.0-8b4c9d5b9`，只采 trace（`ROCKDEPS_ROOTFS=0`）；同样临时加了 SNMP community（dut2 的 snmpd 只监听 `agentAddress` 里的管理口与 loopback 地址，探测命令改为取第一个 `agentAddress`） |
| syncd-brcm | VS 上没有这个容器；rootfs 来自本机用 HEAD 配方打的旧 rock（不入库），trace 来自 dut2 |
| 功能 | VS 原本没有 SNMP community，snmpd 不应答：`tools/features.sh`（`FEATURES=snmp`）临时加 `public` RO，snmp 补采 `hostcmds`、`mgmt`、`restart`（`trace-*-comm.txt`）。验证完要恢复（第 6 节） |
| 路径 | hostcmds、mgmt、restart、reload、cold、warm。VS 的 warm 在改动前就失败（swss、snmp、sflow 起不来，和 2A 一样），不参与验收（`traces/vs/baseline-2b.md`）；dut2 六条路径的基线都通过（`traces/dut2/baseline-2b.md`） |
| 工具 | `tools/analyze-2b.sh`（剪掉不保留的自建 deb → `analyze.py` → `pick-slices.py` → `minimise` → `direct-libs.py`）、`tools/finalize-2b.sh`（coreutils 映射、各 rock 共有的非 trace 消费者、cut、`closure-check.sh`）。保留的自建 deb：`keep-debs.txt` |
| 工具修正 | `run-paths.sh` 的 hostcmds 路径没有把 `ROCKDEPS_CTRS` 传到交换机上（2A 的 hostcmds trace 实际跑的是第一批的命令；2A 的 `validate.sh` 是按容器跑的，不受影响），已修并加了 `mgmt` 路径；`image-check.sh` 的属主检查读的是非 root 解包后的文件（所有文件都变成解包人的 uid，2A 的 999/1001 检查不可能报错），改为读 `docker export` 流里的属主；2A 之后删了 `_daemon_`，`image-check.sh`、`recipe-check.py` 还在要求它，改为 `--users` 精确匹配。测试：`tools/test_2b.sh` |

## 2 · 结论

| | sysmgr | lldp | snmp | syncd-brcm |
|---|---|---|---|---|
| slice 数（配方里的 cut 列表） | 44 | 51 | 45 | 70 |
| 新写的 slice | libprotobuf32t64（#1544，26.10 #1545）、libdbus-c++-1-0v5（#1546 / #1547） | libsnmp40t64、libsnmp-base（#1548 / #1549） | 同 lldp，加 snmp、snmpd | libprotobuf32t64、kmod（#1552 / #1553）、lz4（#1550 / #1551） |
| 用到的其他待合并 PR | #1104、#1525 | #1104、#1525、#1164 | #1104、#1525、#1164 | #1104、#1525、#881 |
| 保留的自建 deb | libswsscommon、sonic-supervisord-utilities-rs、libyang3、python3-libyang、python3-swsscommon、sysmgr | 同 sysmgr 去掉 sysmgr，加 lldpd | 同 sysmgr 去掉 sysmgr | 加 sonic-db-cli、socat、libsairedis、libsaimetadata、libsaibcm、syncd、sswsyncd |
| Python | 四个都保留 install-python（config-engine 的 wheel）与 python3-libyang、python3-swsscommon：四个 manifest 都声明 `support-rate-limit`，containercfgd 要 `sonic-cfggen`；lldp 加 `sonic_d`，snmp 加 asyncsnmp | | | |
| 服务用户 | 无 | `_lldpd`（998:1002） | `Debian-snmp`（998:1002） | 无 |

slice 清单：`reports/<容器>.slices.txt`；每个包的证据：`reports/<容器>.md`。

新 slice 的设计取舍（PR 描述里有完整说明）：

- `libsnmp-base` 只切 `config`（`/etc/snmp/snmp.conf`，内容是 `mibs :`，关掉 MIB 加载）；`libsnmp40t64_libs` 依赖它，否则 `snmpget`、`snmpd` 都会刷 `Cannot find module (SNMPv2-MIB)`。MIB 文本没切：它们依赖 Ubuntu 不提供的 `SNMPv2-SMI`，装了也加载不了。
- `snmp_bins` 只有 ELF 工具，Perl 脚本不切；`snmpd_bins` 不带 `snmp_perl.pl`（只有配置里有 `perl` 指令才用，SONiC 没有）。
- #1548 的分支底下带着 #1164 的两个提交（`libnetsnmpmibs` 链接 `libpci.so.3`，#1164 还没合并），PR 描述里写明了；#1164 合并后 rebase 即可消失。
- 26.10 上 `libsnmp40t64` 改名为 `libsnmp45`（soname `.so.45`），#1549 按新名字切。
- spread 不接受目录名里的 `+`，`libdbus-c++-1-0v5` 的测试放在 `tests/spread/integration/libdbus-cxx-1-0v5/`。

## 3 · 值得注意的发现

- **libprotobuf32t64 在 syncd-brcm 也是真依赖**：`libsai.so` 直接链接 `libprotobuf.so.32`。设计 6.3 写的是“待查”，结论是需要，slice 已经为 sysmgr 写了，不增加新 slice 数，批次不用重排。
- **libsai 的运行期命令**：`libsai.so` 里有 `system()` 调用的 `/sbin/insmod <bde 模块>`、`ethtool -s %s speed %d`、`tar -I lz4 -C / -cf ...`（warm boot 状态）。所以 syncd 保留 kmod、ethtool、lz4，并加 `tar_tar`；`tar -I` 和 `system()` 都经 `/bin/sh`，要 `dash_bins`（本机镜像里 `tar -I lz4` 往返测试先失败、加上后通过）。`/sbin` 由 base-files 的 usrmerge 符号链接提供。
- **dut2 trace 的补充**：sysmgr、lldp 没有新增；snmp 只多出一个 `sed`，来自探测工具自己的 `docker exec snmp sed`（已改为在 host 侧解析），不加；syncd 的 warm 路径实际执行了 `tar`、`lz4`（证实上一条的静态结论），另有 `gzip`、`mv`，补了 `gzip_bins`、`coreutils_mv-bin`。其余 syncd 的静态结论（`/bin/sh`、`ethtool`、`mknod`、`find`、`jq`、`sync`、`wc`、`test`、`ip`、`dsserve`、`bcmcmd`、`saidump`）都在 trace 里出现。
- **syncd 的脚本工具**：`syncd_init_common.sh` 的 broadcom 路径用 `find`、`xargs`、`expr`、`sed`、`sync`、`mknod`、`cp`、`jq`、`sonic-cfggen`（渲染 `swss_vars.j2`，所以 syncd 保留这个模板）、fast reboot 时用 `sonic-db-cli`；`sai_failure_dump.sh` 用 `ls`、`tail`、`xargs`；`generate_dump` 在路由表大时跑 `saidump.sh`（`redis-cli --rdb`、`rdb-cli`、`tee`、`dirname`、`logger`、`python3`）；`bcmsh` 用 socat。`saidump.sh`、`sai_failure_dump.sh`、`bcmsh` 在采集期间没有运行，保留依据是静态证据。
- **snmp**：snmpd 的 `pass` 脚本 `sysDescr_pass.py` 由 snmpd 直接 exec（不经 shell），trace 已覆盖。snmpd 运行时打开 `/usr/share/snmp/mibs` 目录，但 `mibs :` 下不加载任何模块，新镜像日志里没有 MIB 相关报错。
- **snmp 的 Python 依赖**：`sonic_platform_common` wheel 与 pip 的 hiredis、pyyaml、smbus 都没有消费者（trace 与 asyncsnmp 源码），删除；它们是原配方需要 `python3-dev`、`gcc`、`make` 的唯一原因，这些 build-packages 一起删掉。
- **lldp**：`/etc/default/lldpd` 只有 init 脚本读，pebble 直接带参数启动 lldpd，删掉。lldpd 链接了 libcap，monitor 进程 setuid 到 `_lldpd` 后保留 capability，所以两个 lldpd 进程的 uid 都是 998；dut2 上的旧镜像也是这样。
- **container_startup.py**：lldp、snmp 的 `start.sh` 会调用它（trace 里有），保留；sysmgr、syncd-brcm 不调用，删除。
- **sysmgr 不在 `config syslog rate-limit-feature` 的可选服务里**（CLI 直接报 `Invalid service name`），`validate.sh` 对它记 SKIP，改为确认 containercfgd 能 import、`sonic-cfggen` 能运行。
- **镜像里的属主**：本机解包导出的 rootfs 时所有文件都显示为解包人的 uid，见第 1 节“工具修正”；按 export 流核对，四个镜像里每个文件的属主都在镜像的 passwd/group 里，`Debian-snmp` 只拥有 `/var/lib/snmp`，`_lldpd` 不拥有任何文件。

## 4 · 自建同名包的补丁复核（设计第 2 节）

| 包 | SONiC 补丁 | resolute archive 版是否包含 | 结论 |
|---|---|---|---|
| lldpd 1.0.19 | `src/lldpd/patch/`：`0001-return-error-when-port-does-not-exist`、`0002-use-a-different-socket-for-changes-and-queries`（`waitfor_lldp_ready.sh` 依赖的独立 socket） | 否（archive 是 `1.0.19-1ubuntu0.1`，没有这两个 SONiC 补丁） | 保留自建 |

## 5 · 未完成

- dut2 的 restart 路径要重跑：第一次跑时 snmp 起不来，原因是 `snmp.service` 的 `StartLimitBurst=3`/`StartLimitIntervalSec=1200`（替换 snmp、替换 syncd 时 swss 连带重启 snmp、restart 路径本身又重启两次，20 分钟内超过 3 次），容器每次都是正常退出（code 0），属于验证流程问题；reload 后恢复，reload、cold 都是 0 FAIL。重跑时 VPN 断了。
- 终审后修改了 sysmgr（去掉 `librebootgnoi.a`/`.la`）与 syncd（不再 pip 安装 pyangbind，旧配方也没有）并重新打包；lldp、snmp 重建后文件树与验证过的镜像相同。新的 sysmgr 在 VS 上 `validate.sh` 0 FAIL；新的 sysmgr、syncd 已经部署到 dut2，但 VPN 断开前没能确认，也没有重新验证。
- dut2 上的临时 SNMP community（`public`）还没恢复：备份在 `/etc/sonic/config_db.json.rockdeps-bak`，用 `sudo bash /var/tmp/features.sh restore` 恢复。
- `collect.sh` 的 ssh 没有超时：warm 路径里交换机重启时一个 `ssh dut2 true` 挂了两个小时，手工 kill 后才继续。以后应给 `r()` 加 `ConnectTimeout`/`ServerAliveInterval`。

已知、与本改动无关的现象：单独重启 syncd（替换容器或 `systemctl restart syncd`）时，第一次启动 SAI 报 `_brcm_sai_port_pfc_mac_addr_set: get local MAC address failed`、`failed to create switch`，systemd 再拉起后正常。换回旧镜像（`docker-syncd-brcm:pre2a`）用同样方式重启也一样，所以是改动前就有的；reload、cold 没出现。

## 6 · 验证结果

| | sysmgr | lldp | snmp | syncd-brcm |
|---|---|---|---|---|
| `target/*.gz`（Dockerfile 镜像 → rock） | 106 MB → 55 MB | 108 MB → 58 MB | 112 MB → 58 MB | 226 MB → 180 MB |
| 导出 rootfs（旧 rock → 新 rock） | 254 MB → 150 MB | 306 MB → 158 MB | 330 MB → 157 MB | 811 MB → 722 MB |
| 本机镜像检查（`tools/image-check.sh`） | PASS | PASS | PASS | PASS |
| VS：替换后、restart、reload、cold 各跑一次 `tools/validate.sh` | 0 FAIL | 0 FAIL | 0 FAIL | — |
| dut2：替换后 `validate.sh` | 0 FAIL | 0 FAIL | 0 FAIL | 0 FAIL（`show interfaces status` 与替换前相同） |
| dut2：restart | 0 FAIL | 0 FAIL | 起不来（StartLimit，见第 5 节） | 0 FAIL |
| dut2：reload、cold | 0 FAIL | 0 FAIL | 0 FAIL | 0 FAIL |
| `vs_rock_runtime_check.sh`（全部 rock） | VS 三条路径、dut2 的 reload 与 cold 都是 all checks passed；dut2 restart 只报 snmp 没起来 | | | |

VS 上临时加的 SNMP community 已用 `features.sh restore` 恢复；dut2 上的见第 5 节。

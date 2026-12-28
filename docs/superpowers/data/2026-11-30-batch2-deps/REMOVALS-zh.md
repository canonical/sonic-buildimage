# 2A 五个容器的删除记录（排障参考）

**用途**：2A rock 改造时删掉的每一项都记在这里。它们都是“在已测场景里没有发现消费者”而删的，**不等于确认不需要**。线上或新场景出了问题，先按“判断错时的症状”比对，再按“恢复方式”加回。
**依据**：`SUMMARY-zh.md`（2026-11-30 采集）；证据原文在 `reports/<容器>.md`、`traces/`、`host-callers.txt`、`sonic-mgmt-execs.tsv`。
**决定**：按用户 2026-11-30 的决定，只记录，不等审阅。

## 证据口径

- **动态**：dut2（broadcom）与 VS 上，bpftrace 记录的 `execve`/`openat`。场景：`hostcmds`、`restart`（重启五个容器）、`reload`、`cold`（`systemctl restart database`）、`warm`、`mgmt`（sonic-mgmt 命令回放）。采集时 NAT、sFlow 已打开。“0 次”指所有场景、两个平台都没有进程执行或打开过该包的文件。
- **静态**：对保留的文件求 ELF `DT_NEEDED` 闭包（`tools/closure-check.sh`）；在容器脚本、pebble layer、`host-callers.txt`、`sonic-mgmt-execs.tsv` 里 grep 命令名或模块名。
- **未覆盖的场景**：chassis、multi-ASIC、DPU / smart switch、KubeSonic；真正建立了 MACsec 会话的 macsec；配了 NAT 规则的 nat；broadcom 以外的平台。

## 删除的 archive 包（原 `stage-packages`）

| 包 | 从哪些 rock 删 | 动态 | 静态 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|---|
| iproute2 | gnmi、macsec、nat、sflow | 0 次 | 这些容器的程序都不调用 `ip`/`tc`/`bridge`（teamd 的 teammgrd 调 `/sbin/ip`，teamd 保留） | `ip: command not found` | 加 `iproute2_ip-bin` |
| iputils-ping | teamd、macsec、nat、sflow | 0 次 | sonic-mgmt 只在 swss 容器里 ping | `ping: not found` | 加 `iputils-ping_bins` |
| net-tools | 全部 | 0 次 | 无调用 | `ifconfig`/`netstat` 找不到 | 加 `net-tools_bins` |
| redis-tools | 全部 | 0 次 | 无调用（DB 访问走 libswsscommon / sonic-db-cli） | `redis-cli: not found` | 加 `redis-tools_bins` |
| python3-redis | 全部 | 0 次 | 无 import（containercfgd、sonic-cfggen 也不用） | `ModuleNotFoundError: redis` | 加 `python3-redis_libs` |
| python3-venv | 全部 | — | 26.04 的 python 插件 v2 不建 venv | — | — |
| libwrap0 | 全部 | 0 次 | 只有 socat 链接（socat 已删） | — | 随 socat 恢复 |
| libprotobuf32t64 | teamd、macsec、nat、sflow | 0 次 | 只有 orchagent、libdashapi 链接（都已去掉，设计 6.2） | — | 随 orchagent 恢复 |
| libdaemon0 | gnmi、macsec、nat、sflow | 0 次 | 只有 teamd 链接（teamd 保留） | `libdaemon.so.0: cannot open shared object file` | 加 `libdaemon0_libs` |
| libdbus-1-3 | gnmi、nat、sflow | 0 次 | teamd（libteam）、macsec（wpa_supplicant）保留 | `libdbus-1.so.3: cannot open ...` | 加 `libdbus-1-3_libs` |
| libjansson4 | gnmi、macsec、nat、sflow | 0 次 | gnmi 无链接；macsec、nat、sflow 里只有被过滤的 tlm_teamd 链接（teamd 保留） | `libjansson.so.4: cannot open ...` | 加 `libjansson4_libs` |
| libnl-cli-3-200 | gnmi、macsec、nat、sflow | 0 次 | 只有 libteam 链接（teamd 保留） | `libnl-cli-3.so.200: cannot open ...` | 加 `libnl-cli-3-200_cls`、`_qdisc` |
| bridge-utils | nat | 0 次 | natmgrd、natsyncd、`restore_nat_entries.py` 不调用 `brctl` | `brctl: not found` | 加 bridge-utils 的 slice（#1163） |

`python3` 整包换成了 slice（`python3.14_core`、`python3-minimal_python3` 与各库的 slice），config-engine 的 wheel 照常由 install-python 安装（containercfgd 要用，见 SUMMARY 第 3 节）。

## 删除的自建 deb（`dpkg -x`）

| deb | 从哪些 rock 删 | 动态 | 静态 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|---|
| socat | 全部 | 0 次 | host 侧、sonic-mgmt 都不在这些容器里调用 socat | `socat: not found` | 加回 `dpkg -x socat_*.deb`，并加 `libwrap0_libs`、`libreadline8t64_libs` |
| sonic-eventd | 全部 | 0 次 | 只有 eventd 容器用它 | — | 加回 `dpkg -x` |
| libdashapi | teamd、macsec、nat、sflow | 0 次 | 只有 orchagent 链接 | — | 随 orchagent 恢复（还要加 libprotobuf） |
| libsairedis、libsaimetadata | teamd、macsec、nat、sflow | 0 次 | 只有 orchagent（与 libsaimeta）链接 | — | 随 orchagent 恢复 |
| libnexthopgroup | teamd、macsec、nat、sflow | 0 次 | 没有任何 ELF 链接它 | — | 加回 `dpkg -x` |
| libteam5、libteamdctl0 | macsec、nat、sflow | 0 次 | 只有 swss deb 里的 teamsyncd、tlm_teamd 链接，这三个容器不运行它们（已在 prime 过滤） | — | 加回 deb，去掉 prime 过滤 |
| sonic-db-cli | teamd、macsec、nat、sflow | 0 次 | 这些容器的脚本和 host 侧调用都不用 | `sonic-db-cli: not found` | 加回 `dpkg -x` |
| psample | sflow | 0 次 | hsflowd 不链接它，脚本、sonic-mgmt 都不调用 | `psample: not found` | 加回 `dpkg -x` |

## prime 过滤掉的文件

| 文件 | rock | 依据 | 恢复方式 |
|---|---|---|---|
| `usr/bin/orchagent` | teamd、macsec、nat、sflow | 只在 docker-orchagent 运行；它是 libdashapi/libprotobuf/libsairedis 的唯一消费者（设计 6.2） | 去掉过滤，加回 libdashapi、libsairedis、libsaimetadata 和 `libprotobuf32t64` slice（还没写） |
| `usr/bin/teamsyncd`、`usr/bin/tlm_teamd` | macsec、nat、sflow | 只在 docker-teamd 运行；是 libteam、libteamdctl 的唯一消费者 | 去掉过滤，加回 libteam5、libteamdctl0 |

## 不再放入的配置文件

| 文件 | rock | 依据 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|
| `usr/share/sonic/scripts/container_startup.py`、`usr/share/sonic/templates/swss_vars.j2` | teamd、macsec、nat、sflow | 原 Dockerfile 镜像只是继承自 docker-config-engine 才带着；这四个容器的 `start.sh`、pebble layer、host 侧脚本都不调用它们，trace 里只有 gnmi 用到（gnmi 保留）。删掉后 dut2、VS 的 restart/reload/cold 验证 0 FAIL | 容器启动脚本报找不到 `/usr/share/sonic/scripts/container_startup.py`（例如将来接入 KubeSonic 时） | 在配方 `setup-<容器>` 的 `organize` 里加回 `files/container_startup.py`、`files/swss_vars.j2` |

---

# 2B 四个容器的删除记录（sysmgr / lldp / snmp / syncd-brcm）

**依据**：`SUMMARY-2b-zh.md`（2026-12-07 采集）；证据原文在 `reports/{sysmgr,lldp,snmp,syncd}.md`、`traces/vs/{sysmgr,lldp,snmp}/`、`host-callers-2b.txt`、`sonic-mgmt-execs.tsv`。口径同上文“证据口径”，差异：

- **动态**：VS 上 `hostcmds`、`mgmt`、`restart`、`reload`、`cold`、`warm`。VS 原本没有 SNMP community，snmpd 不应答；用 `tools/features.sh`（`FEATURES=snmp`）加了 `public` RO 后，snmp 另补采了 `hostcmds`、`mgmt`、`restart`（`trace-*-comm.txt`）。dut2（broadcom）上四个容器都采了同样六条路径（snmp 也临时加了 community）；syncd-brcm 只在 dut2 上有动态证据。
- **未覆盖的场景**：同上，另加：有 LLDP 邻居的 lldp（VS 没有邻居）、SNMP trap、gNOI reboot 触发的 rebootbackend 路径。

## 删除的 archive 包（原 `stage-packages`）

| 包 | 从哪些 rock 删 | 动态 | 静态 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|---|
| iproute2 | sysmgr、lldp、snmp | 0 次 | 这三个容器的程序与脚本不调用 `ip`/`tc`/`bridge`（syncd 保留：sonic-mgmt 在 syncd 里执行 `ip -j macsec show`） | `ip: command not found` | 加 `iproute2_ip-bin`、`iproute2_config` |
| net-tools | 全部 | 0 次 | 无调用 | `ifconfig`/`netstat` 找不到 | 加 `net-tools_bins` |
| redis-tools | sysmgr、lldp、snmp | 0 次 | 无调用（syncd 保留：`saidump.sh` 用 `redis-cli --rdb`，`generate_dump` 在路由表大时调用它） | `redis-cli: not found` | 加 `redis-tools_bins` |
| python3-redis | 全部 | 0 次 | 无 import | `ModuleNotFoundError: redis` | 加 `python3-redis_libs` |
| python3-venv | 全部 | — | 26.04 的 python 插件 v2 不建 venv | — | — |
| libdaemon0、libjansson4、libnl-cli-3-200 | 全部 | 0 次 | 没有保留的 ELF 链接它们（只有 libteam/teamd 用） | `cannot open shared object file` | 加对应 `_libs` slice |
| libdbus-1-3 | lldp、snmp、syncd-brcm | 0 次 | 没有保留的 ELF 链接（sysmgr 的 rebootbackend 经 libdbus-c++ 保留） | `libdbus-1.so.3: cannot open ...` | 加 `libdbus-1-3_libs` |
| libwrap0 | sysmgr | 0 次 | 只有 socat 链接（sysmgr 删了 socat）；lldp、snmp 经 libsnmp40t64、syncd 经 socat 保留 | — | 随 socat 恢复 |
| ipmitool | snmp | 0 次 | `sonic_ax_impl`（asyncsnmp wheel）、`snmp_yml_to_configdb.py` 都不调用；sonic-mgmt、host 侧也不在 snmp 容器里调用 | `ipmitool: not found` | 加 `ipmitool_bins`（#1168） |

## 删除的自建 deb（`dpkg -x`）

| deb | 从哪些 rock 删 | 动态 | 静态 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|---|
| socat | sysmgr、lldp、snmp | 0 次 | 无调用（syncd 保留：`bcmsh` 用 socat 连 SDK shell） | `socat: not found` | 加回 `dpkg -x socat_*.deb`，并加 `libwrap0_libs`、`libreadline8t64_libs` |
| sonic-eventd | 全部 | 0 次 | 只有 eventd 容器用它 | — | 加回 `dpkg -x` |
| sonic-db-cli | sysmgr、lldp、snmp | 0 次 | 脚本与 host 侧调用都不用（syncd 保留：`syncd_init_common.sh` 在 fast reboot 时读 STATE_DB） | `sonic-db-cli: not found` | 加回 `dpkg -x` |

## 删除的 Python 包（install-python）

| 包 | rock | 依据 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|
| jinjanator、click | 全部 | 同 2A（commit `3266d0edb`）：容器里不渲染 j2 模板以外的东西、不 import click；sonic-cfggen 需要的 jinja2 由 sonic-config-engine 带入 | `ModuleNotFoundError` | 加回 `python-packages` |
| sonic_platform_common wheel、hiredis、pyyaml（pip）、smbus | snmp | trace 中 snmp 的 Python 只 import `ax_interface`、`sonic_ax_impl`、`sonic_py_common`、`psutil`、`python_arptable`、`natsort`、`netaddr`、`jinja2`、`lxml`、`swsscommon`、`yaml`（archive 的 python3-yaml）、`libyang`；asyncsnmp 源码里没有 `sonic_platform`/`smbus`/`hiredis` 的 import | snmp-subagent 启动报 `ModuleNotFoundError` | 加回 `python-packages`（hiredis、smbus 需要再加 `python3-dev`、`gcc`、`make`） |

## 不再放入的文件

| 文件 | rock | 依据 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|
| `usr/share/sonic/templates/swss_vars.j2` | sysmgr、lldp、snmp | trace 里没有打开；这三个容器的脚本不引用（syncd 保留：`syncd_init_common.sh` 用它） | 某脚本报找不到该模板 | `organize` 里加回 `files/swss_vars.j2` |
| `usr/share/sonic/scripts/container_startup.py` | sysmgr、syncd-brcm | 这两个容器的 `start.sh` 不调用（lldp、snmp 的 `start.sh` 调用，保留） | — | `organize` 里加回 |
| `var/sonic/config_status` | sysmgr | 只有写入方（各容器 `start.sh`），全仓库与 sonic-mgmt 都没有读取方 | — | 恢复原配方 `override-build` 里的两行 |
| `etc/default/lldpd`（配方自带与 lldpd deb 里的）、lldpd deb 的 `etc/init.d/lldpd`、systemd unit | lldp | pebble 直接用命令行参数启动 lldpd；只有 init 脚本读 `/etc/default/lldpd`，trace 里没有打开 | — | `organize` 里加回 `lldpd: etc/default/lldpd`，去掉 `sonic-debs` 的 stage 排除 |
| net-snmp 的 Perl 工具（`snmpcheck`、`fixproc`、`snmpconf`、`snmp-bridge-mib`）、MIB 文本、`snmp_perl.pl`、`net-snmp-create-v3-user`、snmpd 的 init 脚本 | snmp、lldp | slice 只切 ELF 工具与库（#1548）；`/etc/snmp/snmp.conf` 的 `mibs :` 关掉了 MIB 加载；SONiC 的 `snmpd.conf` 没有 `perl` 指令 | snmpd 日志出现 `Cannot find module` 或 perl 初始化错误 | 在 #1548 里加 slice |

## 用户

| 用户 | rock | 处理 | 依据 |
|---|---|---|---|
| syslog | 全部 | 删除，不建 `_daemon_` | 同 2A（commit `36c733fb8`）：rsyslogd 以 root 运行、没有 `$PrivDropToUser`，日志属主 `root:adm` |
| Debian-snmp（998:1002） | snmp | 保留原名，钉死 uid/gid，`/var/lib/snmp` 归它 | snmpd 以 `-u Debian-snmp -g Debian-snmp` 降权运行；手工建 `_daemon_` 会与将来的 `run-user: _daemon_` 冲突（用户决定，2026-12-07） |
| _lldpd（998:1002） | lldp | 保留原名，钉死 uid/gid | lldpd 编译期定的 privsep 用户；换名要重建 lldpd（用户决定，2026-12-07） |

---

# 2C 三个容器的删除记录（dhcp-relay / orchagent / fpm-frr）

**依据**：`SUMMARY-2c-zh.md`（2026-12-15 采集）；证据原文在 `reports/{dhcp_relay,swss,bgp}.md`、`traces/vs/{dhcp_relay,swss,bgp}/`、`host-callers-2c.txt`、`sonic-mgmt-execs.tsv`。口径同上文“证据口径”，差异：

- **动态**：VS 上 `hostcmds`、`mgmt`、`restart`、`reload`、`cold`、`warm`。采集前用 `tools/features.sh`（`FEATURES="dhcp ndppd"`）建了 `Vlan1000`（成员 Ethernet124）、DHCP helper（IPv4 与 IPv6）并打开 proxy ARP，所以 dhcrelay、dhcpmon、dhcp6relay、ndppd、arp_update 都在运行。
- **未覆盖的场景**：同上，另加：dual-ToR（`tunnel_packet_handler.py`、`dhcp4relay -u Loopback0`）、`has_sonic_dhcpv4_relay`（dhcp4relay）、VXLAN（vxlanmgrd 的 `brctl`）、warm reboot 下 `restore_neighbors.py` 真正恢复邻居、有真实 DHCP 服务器与客户端的流量、BMP 与 OSPF/BFD/PIM 等默认不启动的 frr 守护进程。

## 删除的 archive 包（原 `stage-packages`）

| 包 | 从哪些 rock 删 | 动态 | 静态 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|---|
| net-tools | 全部 | 0 次 | 无调用（`arp_update` 用 `ip neigh`） | `ifconfig`/`netstat`/`arp` 找不到 | 加 `net-tools_bins` |
| redis-tools | dhcp-relay、fpm-frr | 0 次 | 无调用（orchagent 保留：sonic-mgmt 在 swss 里执行 `redis-cli`，trace 里也有） | `redis-cli: not found` | 加 `redis-tools_bins` |
| python3-redis | 全部 | 0 次 import（trace 只扫到 `redis-6.4.0.dist-info` 元数据） | 容器里 import `redis` 的只有 `redis-dump`/`redis-load`（config-engine 的依赖，不在这些容器里运行）；pip 装的 redis 8.1.0 仍在 site-packages | `ModuleNotFoundError: redis` | 加 `python3-redis_libs` |
| python3-venv | 全部 | — | 26.04 的 python 插件 v2 不建 venv | — | — |
| libdaemon0、libjansson4 | 全部 | 0 次 | 没有保留的 ELF 链接它们（libjansson 只有 tlm_teamd 用，已过滤） | `cannot open shared object file` | 加对应 `_libs` slice |
| libnl-cli-3-200、libdbus-1-3 | 全部 | 0 次 | 只有 libteam/libteamdctl（teamsyncd、tlm_teamd）链接，这些容器不带它们 | `cannot open shared object file` | 随 libteam 一起恢复 |
| libwrap0 | dhcp-relay、orchagent | 0 次 | 只有 socat 链接（fpm-frr 经 libsnmp40t64 保留） | — | 随 socat 恢复 |
| ifupdown、tcpdump、conntrack、pciutils | orchagent | 0 次 | swss 容器的脚本与程序都不调用 `ifup`/`tcpdump`/`conntrack`/`lspci`；`conntrack` 的调用方 natmgrd 只在 nat 容器运行；sonic-mgmt 不在 swss 里执行它们 | 对应命令 `not found` | 加 `tcpdump_bins`（#1166）、`conntrack_bins`（#1536）、`pciutils_bins`（#1164）；ifupdown 没有 slice |
| python3-setuptools | orchagent | — | 换成 PyPI 的 `setuptools==78.1.1`（与 archive 同版本），见下文“Python” | — | — |
| iputils-ping | fpm-frr | 0 次 | bgp 容器的脚本与 sonic-mgmt 都不 ping | `ping: not found` | 加 `iputils-ping_bins` |
| libprotobuf32t64 | fpm-frr | 0 次 | 只有 orchagent 与 libdashapi 链接（设计 6.2，已过滤） | — | — |
| logrotate | fpm-frr | 0 次 | 唯一的调用方是 `/etc/cron.daily/logrotate`，rock 里没有 cron；`start.sh`、bgpcfgd、frrcfgd 都不调用；frr 日志经 rsyslog 的 `45-frr.conf` 处理 | 容器内日志不轮转（目前没有写日志文件到容器内） | 加 logrotate、libpopt0 的 slice（都还没有上游 slice） |

## 删除的自建 deb（`dpkg -x`）

| deb | 从哪些 rock 删 | 动态 | 静态 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|---|
| socat | 全部 | 0 次 | 无调用 | `socat: not found` | 加回 `dpkg -x socat_*.deb`，并加 `libwrap0_libs`、`libreadline8t64_libs` |
| sonic-eventd | 全部 | 0 次 | 只有 eventd 容器用它 | — | 加回 `dpkg -x` |
| sonic-db-cli | fpm-frr | 0 次 | bgp 容器的 `start.sh`、`TS*`、bgpcfgd 都不调用（dhcp-relay、orchagent 保留：`start.sh`、`orchagent.sh`、`arp_update` 调用） | `sonic-db-cli: not found` | 加回 `dpkg -x` |
| libteam5、libteamdctl0 | orchagent、fpm-frr | 0 次 | 只有 teamsyncd、tlm_teamd 链接，两者只在 teamd 容器运行，已在 prime 过滤 | — | 加回 `dpkg -x`，并去掉 prime 过滤 |
| libnexthopgroup | orchagent、fpm-frr | 0 次 | 两个容器里没有任何 ELF 链接 `libnexthopgroup.so.0`（frr 构建只用它的 -dev 头文件） | `libnexthopgroup.so.0: cannot open ...` | 加回 `dpkg -x` |
| libsairedis、libsaimetadata、libdashapi | fpm-frr | 0 次 | 只有 orchagent 链接（设计 6.2，已过滤） | — | — |

## prime 过滤掉的文件

| 文件 | rock | 依据 |
|---|---|---|
| `usr/bin/teamsyncd`、`usr/bin/tlm_teamd` | orchagent、fpm-frr | 同 2A：只在 teamd 容器运行；swss、bgp 的 pebble layer 与 trace 里都没有 |
| `usr/bin/orchagent` | fpm-frr | 设计 6.2 |

## 删除的 Python 包（install-python）

| 包 | rock | 依据 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|
| jinjanator、click | dhcp-relay、fpm-frr | 同 2A/2B：只有 `j2`/`jinjanate` 入口用 click，没人调用；trace 里没有 import | `ModuleNotFoundError` | 加回 `python-packages` |

## 不再放入的文件

| 文件 | rock | 依据 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|
| `usr/share/sonic/templates/swss_vars.j2` | dhcp-relay、fpm-frr | trace 里没有打开；脚本不引用（orchagent 保留：`orchagent.sh` 用它） | 某脚本报找不到该模板 | `organize` 里加回 `files/swss_vars.j2` |
| `usr/share/sonic/scripts/container_startup.py` | orchagent、fpm-frr | 这两个容器的 `start.sh` 不调用（dhcp-relay 的 `start.sh` 调用，保留） | — | `organize` 里加回 |
| isc-dhcp-relay 的 `etc/init.d/isc-dhcp-relay` | dhcp-relay | pebble 直接按模板启动 dhcrelay | — | 去掉 `sonic-debs` 的 stage 排除 |
| frr 的 `etc/init.d/frr`、systemd unit、`usr/lib/tmpfiles.d/frr.conf`、`etc/logrotate.d/frr` | fpm-frr | pebble 直接启动各守护进程；没有 cron | — | 去掉 `sonic-debs` 的 stage 排除 |

## 用户

| 用户 | rock | 处理 | 依据 |
|---|---|---|---|
| syslog | 全部 | 删除，不建 `_daemon_` | 同 2A/2B |
| frr（300:300）、frrvty（299） | fpm-frr | 保留原名，钉死 uid/gid，frr 是 frrvty 的成员；home 改为 `/nonexistent`、shell 改为 `/usr/sbin/nologin`（原来的 `/home/frr` 不存在，`/bin/false` 不在镜像里） | frr 各守护进程降权到 frr；`start.sh` 把 `/etc/frr`、`/var/log/frr` chown 给 frr；uid/gid 300 与 host 的 `FRR_USER_UID/GID`（`rules/config`）一致，host 把 `/etc/sonic/frr` chown 给它再 bind mount 进来；手工建 `_daemon_` 会与将来的 `run-user: _daemon_` 冲突（用户决定，2026-12-15） |

---

# 2D 容器的删除记录（platform-monitor / pmon）

**依据**：`SUMMARY-2d-zh.md`（2026-12-28 采集）；证据原文在 `reports/pmon.md`、`traces/{vs,dut2}/pmon/`、`host-callers-2d.txt`、`sonic-mgmt-execs.tsv`。口径同上文“证据口径”，差异：

- **动态**：VS 与 dut2（Dell S5232F）上 `hostcmds`、`mgmt`、`restart`、`reload`、`cold`。dut2 上 `psud`、`stormond`、`syseepromd`、`thermalctld`、`xcvrd` 正常运行，`ipmitool`、`smartctl`、`iSmart`、`sensors`、`sonic-db-cli`、`mknod` 均在 trace 中观测到。
- **未覆盖的场景**：chassis、multi-ASIC、DPU / smart switch（如 Cisco SmartSwitch）、KubeSonic、dual-ToR（`ycabled`）、带 `sensors.conf`/`fancontrol`/`pcie.yaml` 的平台、Dell S5232F 以外的其他 broadcom 平台。

## 删除的 archive 包（原 `stage-packages`）

| 包 | 动态 | 静态 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|
| rrdtool | 0 次 | 无真实调用（静态校准仅命中 setuptools SPDX 许可名；`librrd8t64` 仅由已删除的 `sensord` 链接） | `rrdtool: not found` | 为 `rrdtool`/`librrd8t64`/`libdbi1t64` 写 slice 后加入 |
| nvme-cli | 0 次 | 无调用（`ssd.py`/`storage_devices.py` 只检查 `"nvme" in dev` 后调用 `smartctl`；`blkinfo` 只调 `lsblk`） | `nvme: not found` | 为 `nvme-cli`/`libnvme1t64` 写 slice 后加入 |
| psmisc | 0 次 | 无调用（静态校准仅命中 `psutil` METADATA 文档） | `killall`/`pstree: not found` | 为 `psmisc` 写 slice 后加入 |
| xxd | 0 次 | 无调用 | `xxd: not found` | 为 `xxd` 写 slice 后加入 |
| libyaml-cpp0.8 | 0 次 | 仅 Cisco SmartSwitch 平台模块用（commit `9e00158a0`），不在参考平台范围（dut2/VS） | Cisco 平台插件报 `libyaml-cpp.so.0.8: cannot open shared object file` | 为 `libyaml-cpp0.8` 写 slice 后加入 |
| ethtool | 0 次 | pmon 守护进程、S5232F、VS、sonic-mgmt 均无调用 | `ethtool: not found` | 加 `ethtool_bins`（#881） |
| python3-smbus | 0 次 | 无 `import smbus`（pip 已装 `smbus2`） | `ModuleNotFoundError: smbus` | 加 `python3-smbus_libs`（#1171） |
| python3-netifaces | 0 次 | 仅 Barefoot 平台用（`Dockerfile.j2` 注释），dut2/VS 无 import | `ModuleNotFoundError: netifaces` | 加 `python3-netifaces_libs`（#1567） |
| python3-bottle | 0 次 | 无 `import bottle` | `ModuleNotFoundError: bottle` | 为 `python3-bottle` 写 slice 后加入 |
| net-tools | 0 次 | 无调用 | `ifconfig`/`netstat`/`arp: not found` | 加 `net-tools_bins` |
| python3-redis | 0 次 import（trace 仅扫到 dist-info） | pip 已在 site-packages 安装 `redis` wheel | `ModuleNotFoundError: redis` | 加 `python3-redis_libs` |
| python3-venv | — | 26.04 的 python 插件 v2 不建 venv | — | — |
| libdaemon0、libdbus-1-3、libjansson4、libnl-cli-3-200、libwrap0 | 0 次 | 没有保留的 ELF 链接它们（`socat` 已删） | `cannot open shared object file` | 加对应 `_libs` slice |

## 删除或替换的自建 deb（`dpkg -x`）

| deb | 处理 | 动态 | 静态 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|---|---|
| socat | 删除 | 0 次 | 无调用 | `socat: not found` | 加回 `dpkg -x socat_*.deb` 及 `libwrap0_libs`、`libreadline8t64_libs` |
| sonic-eventd | 删除 | 0 次 | 只有 eventd 容器用它 | — | 加回 `dpkg -x` |
| sensord、fancontrol | 删除 | 0 次 | 仅在存在 `/usr/share/sonic/platform/sensors.conf` 或 `fancontrol` 时启动；S5232F 与 VS 均不存在 | 带 `sensors.conf`/`fancontrol` 的平台 `lm-sensors.sh` 调 `service sensord start` 或 `fancontrol` 失败 | 加回 `dpkg -x`，并补 `librrd8t64`/`libdbi1t64`/sysvinit 依赖 |
| libsensors5、lm-sensors | 改为 archive slice | `sensors` 在 dut2/VS 运行正常 | 与 resolute archive `1:3.6.2-2build1` 同源码零补丁（第一批设计第 3 节第 2 类） | — | 已由上游 `libsensors5_libs` 与 `lm-sensors_bins`（#1572）替代 |

## 删除的 Python 包（install-python）

| 包 | 依据 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|
| jinjanator、click | 同 2A/2B/2C：容器内不调用 `j2`/`jinjanate`、不 import `click` | `ModuleNotFoundError` | 加回 `python-packages` |

## 不再放入的文件

| 文件 | 依据 | 判断错时的症状 | 恢复方式 |
|---|---|---|---|
| `usr/share/sonic/templates/swss_vars.j2` | 同 2A/2B/2C，无脚本引用 | 某脚本报找不到该模板 | `organize` 里加回 `files/swss_vars.j2` |
| `usr/share/sonic/templates/docker-pmon.supervisord.conf.j2` | 仅 supervisord/Dockerfile 路径使用，rock 用 `pebble-layer.j2` | — | `organize` 里加回 |

## 用户

| 用户 | 处理 | 依据 |
|---|---|---|
| syslog | 删除，不建 `_daemon_` | 同 2A/2B/2C：rsyslogd 以 root 运行、无 `$PrivDropToUser`，日志属主 `root:adm` |

# 2C 三个容器的真实依赖（dhcp-relay / orchagent / fpm-frr）

**采集日期**：2026-12-15
**对应设计**：`docs/superpowers/specs/2026-11-30-chiselled-rocks-batch2-design-zh.md`
**对应计划**：`docs/superpowers/plans/2026-12-15-chiselled-rocks-batch2c-plan-zh.md`
**删除项**：`REMOVALS-zh.md` 的“2C”一节
**代码 PR**：canonical/sonic-buildimage#60

容器名与 rock：`dhcp_relay` → docker-dhcp-relay，`swss` → docker-orchagent，`bgp` → docker-fpm-frr。

## 1 · 采集

| 项 | 内容 |
|---|---|
| VS | 本机 KVM 虚拟机，镜像 `202605_resolute.0-7a081af43`（2A、2B 的 rock 已替换进去）；三个容器的 rootfs 从这里导出 |
| broadcom | dut2（Dell S5232F），镜像 `HEAD.0-8b4c9d5b9`，只采 trace（`ROCKDEPS_ROOTFS=0`） |
| 功能 | 两台都没有 VLAN，dhcp-relay 的 relay 与 dhcpmon、orchagent 的 ndppd 平时不运行。`tools/features.sh`（`FEATURES="dhcp ndppd"`）建 `Vlan1000`（VS 成员 Ethernet124，原来的 routed IP 先删掉；dut2 成员 Ethernet129）、IPv4/IPv6 地址、DHCP helper（IPv4 用 `config vlan dhcp_relay add`，IPv6 用 `config dhcp_relay ipv6 destination add`：前者的 v6 形式写进 `VLAN` 表，模板不读）并打开 proxy ARP。打开后 dhcrelay、dhcpmon、dhcp6relay、ndppd 都在运行 |
| 路径 | hostcmds、mgmt、restart、reload、cold、warm。VS 的 warm 在改动前就失败（swss、snmp、sflow 起不来，同 2A/2B），不参与验收（`traces/vs/baseline-2c.md`）；dut2 六条路径的基线都通过（`traces/dut2/baseline-2c.md`）。restart 路径前先 `systemctl reset-failed`（2B 撞过 `StartLimitBurst`） |
| 工具 | `tools/analyze-2b.sh`（`T=traces-2c`，`TSV` 换成含 frr、dhcp、swss 系 deb 的文件表）→ `tools/finalize-2b.sh`；`tools/coreutils-map.py`（trace 里执行过的命令 → `coreutils_<slice>`，26.04 的 `/usr/bin/<cmd>` 解析到 rust-coreutils，analyze.py 报 NO-SDF）；`tools/slices-block.py`（生成 `slices-interim` 与注释掉的 `ubuntu-slices`，列表必然一致）；`tools/exec-check.sh`（trace 里执行过的每个路径在新镜像里都存在） |
| 工具修正 | `analyze-2b.sh` 原来按工作区里的配方算要剪掉的 deb，配方重写后什么都不剪（静态证据里冒出 libteam 系）；改为读 `git show HEAD:` 的原配方。`collect.sh` 的 ssh 加了超时（2B 遗留）。`validate.sh` 的 BGP4-MIB 检查原来查 127.0.0.1，dut2 的 snmpd 只听 agentAddress，改成与 snmp 检查同样取地址。测试：`tools/test_2c.sh` |

## 2 · 结论

| | dhcp-relay | orchagent | fpm-frr |
|---|---|---|---|
| slice 数（配方里的 cut 列表） | 52 | 68 | 63 |
| 新写的 slice | libexplain51t64（#1556，26.10 #1557）、libjsoncpp26（#1558 / #1559） | ndisc6（#1565 / #1566）、ndppd（#1564，26.10 没有该包）、python3-netifaces（#1567 / #1568）；复用 2B 的 libprotobuf32t64（#1544） | libgoogle-perftools4t64（#1560 / #1561）、libpcre2-posix3（#1562 / #1563）；复用 2B 的 libsnmp40t64（#1548） |
| 用到的其他待合并 PR | #1104、#1525、#1166 | #1104、#1525、#1163、#1167、#1170 | #1104、#1525、#1164 |
| 保留的自建 deb | libswsscommon、sonic-supervisord-utilities-rs、libyang3、python3-libyang、python3-swsscommon、sonic-db-cli、isc-dhcp-relay、sonic-dhcp4relay、sonic-dhcp6relay、sonic-dhcpmon | 同前六个，加 libsairedis、libsaimetadata、libdashapi、swss（过滤 teamsyncd、tlm_teamd） | 同前五个，加 swss（过滤 orchagent、teamsyncd、tlm_teamd）、frr、frr-snmp |
| Python | config-engine 的 wheel、sonic_dhcp_utilities、pyangbind、lxml、psutil | config-engine 的 wheel、scapy、pyroute2==0.5.14、setuptools==78.1.1（PyPI，见第 3 节） | config-engine 的 wheel、bgpcfgd、frr_mgmt_framework、pyangbind、lxml |
| 服务用户 | 无 | 无 | `frr`（300:300）、`frrvty`（299） |

和设计 6.3 的清单相比少写了四个：

- **libtcmalloc-minimal4t64**：libgoogle-perftools4t64 的库都不链接 `libtcmalloc_minimal.so.4`，Depends 只是同源包锁版本。
- **logrotate、libpopt0**：唯一的调用方是 `/etc/cron.daily/logrotate`，rock 里没有 cron。
- **python3-typing-extensions、python3-async-timeout**（设计里“待 trace 确认”）：trace 里只扫到 dist-info 元数据，没有 import。

slice 清单：`reports/<容器>.slices.txt`；每个包的证据：`reports/<容器>.md`。新 slice 的设计取舍见各 PR 描述，要点：

- `libexplain51t64_libs` 不依赖 lsof：libexplain 只在给 EBUSY/ETXTBSY 生成说明时 `popen("lsof ...")`，stderr 丢弃、失败忽略。
- `libgoogle-perftools4t64_libs` 只在 amd64 上依赖 `libunwind8_libs`（arm64 的库不链接它）。
- `ndisc6_bins` 只含 ELF 工具，不含要 perl/sh 的包装脚本；ndppd 在 26.10 已被删出 archive（LP: #2153886），只有 26.04 的 PR。

## 3 · 值得注意的发现

- **python3-setuptools 的 slice 不能用**（用户决定，2026-12-15：改用 PyPI 同版本）：orchagent 的 `start.sh` 每次启动都跑 `restore_neighbors.py`，它 import 的 pyroute2 0.5.14 要 `from distutils.version import LooseVersion`，只能靠 setuptools 的 distutils shim。Ubuntu 的 setuptools 去掉了自带的 jaraco.text、packaging，改为依赖 archive 包，但上游 `python3-setuptools_libs` 没声明这些依赖，也不带 `distutils-precedence.pth`，切出来 `import setuptools` 直接 `ModuleNotFoundError`（本机复现）。配方里 pip 装 `setuptools==78.1.1`，与 resolute archive 的版本相同；这一项值得以后给上游提修复。
- **postinst 建的符号链接**：`/usr/bin/awk`（mawk 的 alternatives）在 orchagent（`arp_update`、`orchagent.sh`）与 fpm-frr（`start.sh`、`zsocket.sh`）里都要，`/usr/bin/ping6`（iputils-ping deb 里的符号链接，`iputils-ping_bins` 不带）在 `arp_update` 里要。第一次打包后 VS 上 `arp_update` 刷 `awk: command not found`，`validate.sh` 没抓到（它只看 loader/import 错误）。配方的 `override-prime` 里 `ln -sf` 补上（nat 的 iptables 是先例），并新加 `tools/exec-check.sh` 防同类问题；2A/2B 的 lldp、snmp、sysmgr、teamd 用它复查都通过。
- **frr 的 dlopen 模块**：zebra `-M dplane_fpm_sonic -M snmp`、bgpd `-M snmp`。把 `frr/modules/*.so` 加为 roots 后，`libfrrsnmp` → libsnmp40t64、`bgpd_bmp` → `libfrrcares` → libcares2 都进了清单。新镜像里 `vtysh -c 'show modules'` 有 snmp 与 dplane_fpm_sonic；snmp 容器 walk BGP4-MIB 的 `bgpPeerState` 有输出（VS 31 行、dut2 1 行，对应邻居数）。
- **libnexthopgroup 没有消费者**：orchagent、fpm-frr 里都没有 ELF 链接 `libnexthopgroup.so.0`（frr 构建只用它的头文件），删除。
- **python3-protobuf 留在 orchagent**：唯一的消费者是 libdashapi 带的 `dash_api` Python 包（`dash_api_utils`、sonic-utilities 的 dump 插件），trace 里没有 import；按设计 6.2 orchagent 不过滤 libdashapi，就连同它的 Python 依赖一起保留。
- **sonic-mgmt 用到的命令**：swss 的 `arping`、`ping -6`、`redis-cli`、`swssconfig`、`bash -c 'time wc -l ...'`，dhcp_relay 的 `ss -nlp | grep`、`ps -fp | sed`，bgp 的 `vtysh`、`pkill`、`/usr/lib/frr/ospfd`、`bfdd`，都在镜像里。`ss -nlp` 在新旧镜像里都多打一行 `RTNETLINK answers: Invalid argument`，与本改动无关。
- **arp_update 的 ping6 警告**（`source address might be selected on device other than: Vlan1000`）新旧镜像一样。

## 4 · 自建同名包的补丁复核（设计第 2 节）

| 包 | SONiC 补丁 | resolute archive 版是否包含 | 结论 |
|---|---|---|---|
| frr 10.5.4 | `src/sonic-frr/patch/`（86 个，含 EVPN MH、`dplane_fpm_sonic` 模块） | 否 | 保留自建 |
| isc-dhcp-relay 4.4.3-P1 | `src/isc-dhcp/patch/`（含 `--name-alias-map-file`、`-dt`、`-si`、`-pg`，pebble layer 的命令行就在用） | 否 | 保留自建 |

## 5 · 验证结果

| | dhcp-relay | orchagent | fpm-frr |
|---|---|---|---|
| `target/*.gz`（Dockerfile 镜像 → rock） | 120 MB → 57 MB | 120 MB → 77 MB | 128 MB → 70 MB |
| 本机镜像检查（`image-check.sh`、`exec-check.sh`） | PASS | PASS | PASS |
| VS：替换后、restart、reload、cold 各跑一次 `validate.sh` | 0 FAIL | 0 FAIL | 0 FAIL |
| dut2：替换后 `validate.sh` | 0 FAIL | 0 FAIL（端口与 BGP 邻居数与替换前相同） | 0 FAIL |
| dut2：restart、reload、cold 各跑一次 `validate.sh` | 0 FAIL | 0 FAIL | 0 FAIL |
| `vs_rock_runtime_check.sh`（全部 rock） | VS、dut2 的三条路径都是 all checks passed | | |
| 回归 | 第一批、2A、2B 的 13 个 rock 用新的 `sonic-26.04`（`1e7a3a6`）重新打包，文件树与之前完全相同（`image-diff.sh`），`rock_image_check.sh` 全部 PASS | | |

各 rock 的 cut 列表都另外 `chisel cut --arch arm64` 过。

## 6 · 收尾

- 两台都已 `features.sh restore`：VS 回到采集前的配置（Ethernet124 的 `10.0.0.62/31` 恢复，没有 VLAN、没有 SNMP community）；dut2 回到 2B 之前的配置（没有 VLAN；2B 临时加的 SNMP community `public` 也一并去掉）。
- dut2 上第一次跑 restart/reload/cold 时 VPN 断开，没有结果；重连后重新部署最终版 orchagent（加了 `coreutils_test`）再跑，结果即第 5 节。验证记录：`traces/{vs,dut2}/validate-2c.log`。
- 交换机上替换下来的旧镜像保留为 `<rock>:pre2a`，新镜像标签 `<rock>:b2a`，`:latest` 指向新镜像。

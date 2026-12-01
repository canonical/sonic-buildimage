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

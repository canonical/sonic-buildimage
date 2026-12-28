# 2D 容器的真实依赖（platform-monitor / pmon）

**采集日期**：2026-12-28
**对应设计**：`docs/superpowers/specs/2026-11-30-chiselled-rocks-batch2-design-zh.md`
**删除项**：`REMOVALS-zh.md` 的“2D”一节
**代码 PR**：canonical/sonic-buildimage#64

容器名与 rock：`pmon` → `docker-platform-monitor`。

## 1 · 采集

| 项 | 内容 |
|---|---|
| VS | 本机 KVM 虚拟机，镜像 `202605_resolute.0-7a081af43`（第一批与 2A/2B/2C 的 rock 已替换进去）；`pmon` 的 rootfs 从这里导出 |
| broadcom | dut2（Dell S5232F），镜像 `SONiC.26.04.1rc0`，只采 trace（`ROCKDEPS_ROOTFS=0`） |
| 路径 | `hostcmds`、`mgmt`、`restart`、`reload`、`cold`（VS `warm` 基线沿用 2A/2B/2C 跳过）。两台五条路径的基线全部 PASS（`traces/{vs,dut2}/baseline-2d.md`） |
| 工具 | 复用 `tools/analyze-2b.sh` + `tools/slices-block.py` + `tools/image-check.sh` + `tools/exec-check.sh` + `tools/validate.sh`，按 `pmon` 参数化（保留 2A/2B/2C 默认行为不变） |

## 2 · 结论

| 项 | platform-monitor (`pmon`) |
|---|---|
| slice 数（配方 cut 列表） | 48（沿用 PR #61 统一使用 `coreutils_bins`） |
| 新写的 slice | `i2c-tools` + `libi2c0`（#1570，26.10 #1571）、`lm-sensors`（#1572，26.10 #1573） |
| 复用的待合并 PR | #1104（rsyslog / rsyslog-relp）、#1164（pciutils / libpci3 / pci.ids）、#1165（smartmontools）、#1168（ipmitool / libfreeipmi17 / freeipmi-common）、#1525（util-linux_logger）、#1538（dmidecode） |
| 保留的自建 deb | `libswsscommon`、`sonic-supervisord-utilities-rs`、`libyang3`、`python3-libyang`、`python3-swsscommon`、`sonic-db-cli`（`xcvrd` 调用） |
| 改为 archive slice 的原自建 deb | `libsensors5`（上游 `libsensors5_libs`）、`lm-sensors`（#1572，见第 4 节补丁复核） |
| Python | 保留 config-engine 与全部 pmon 守护进程 wheel 及除 `jinjanator`/`click` 外的 PyPI 包；在 `install-python` 的 `override-build` 中对 `grpc*/*.so` 执行 `strip --strip-unneeded`（对齐 `Dockerfile.j2` 第 56 行）；运行期 `pip3` 走上游 `python3-pip_scripts` slice |
| 服务用户 | 无（删除无消费者的 `syslog`，不建 `_daemon_`） |

和设计 6.3 最初“约 10 个新 slice”的估算相比，实际只新写了 **2 个源包**（`i2c-tools` + `lm-sensors`），主要因为静态校准存在大量误报：

- **rrdtool / librrd8t64 / libdbi1t64**：静态校准命中 `rrdtool` 仅来自 `setuptools/_vendor/packaging/licenses/_spdx.py` 的 SPDX 许可名；`librrd8t64`/`libdbi1t64` 仅被自建 `sensord` 链接，而 Dell S5232F 与 VS 均无 `sensors.conf`，不运行 `sensord`。删除 `sensord`、`fancontrol` 与 `rrdtool` 同时避免了拖入 25+ Cairo/Pango/X11 库及 sysvinit `service`（用户确认）。
- **nvme-cli / libnvme1t64 / uuid-runtime**：`sonic_storage/ssd.py` 与 `storage_devices.py` 只用 `"nvme" in dev` 判断设备名并统一调用 `smartctl`；`blkinfo` 只调用 `lsblk`（已由上游 `util-linux_block-devices` 提供）；全仓无 `nvme` CLI 调用。
- **psmisc**：静态命中仅来自 `psutil` 的 METADATA 文档与 `/usr/sbin/service`，无真实调用。
- **xxd**：全仓无调用。
- **udev (`udevadm`)**：静态命中仅来自交互式 Perl 脚本 `sensors-detect` 与 `i2c-stub-from-dump`；`pmon-dev-bridge.sh` 在 host 侧运行 `udevadm`，向 `pmon` 容器内只 pipe `sh`、`mknod`、`rm`。
- **i2c-tools（静态校准漏报、本次补齐）**：Dell S5232F 的 `sonic_platform` 插件运行期挂载，原静态校准在 VS 上看不到；审查 S5232F 源码发现 `hwaccess.py`（`component.py`）与 `watchdog.py` 直接调用 `/usr/sbin/i2cget`、`/usr/sbin/i2cset`，因此新写 `i2c-tools`（含 `libi2c0`）slice。

## 3 · 值得注意的发现

- **`grpcio` / `grpcio-tools` 调试符号**：未 strip 时 `cygrpc.so`（339 MB）与 `_protoc_compiler.so`（185 MB）占了 524 MB，导致初版 rock `.gz` 高达 280 MB。在 `install-python` 的 `override-build` 中补上与 `Dockerfile.j2` 第 56 行一致的 `strip --strip-unneeded` 后，rock `.gz` 降至 **84 MB**（Dockerfile 镜像 147 MB），镜像大小由旧 rock 的 489 MB 降至 **88 MB**（rootfs 241 MB）。
- **`setup-pmon` 的 `prime:` 与 `stage:` 冲突**：同时使用 `stage:` 白名单和 `prime: [to amd64: [], else: [-usr/bin/SmartCmd, -usr/bin/iSmart]]` 时，craft-parts 在 `amd64` 上会因空 `prime` 列表回退扫描未经过滤的 `install/` 导致找不到 `/root/stage/base_image_files`。改为在 `override-prime` 中按 `${CRAFT_ARCH_BUILD_FOR}` 删除非 amd64 下的 `SmartCmd`/`iSmart`。
- **`/usr/bin/awk` 符号链接**：`start.sh`、`readiness_probe.sh` 及 Dell S5232F 的 `platform_sensors.py`/`psuutil.py` 均调用 `awk`，在 `override-prime` 中 `ln -sf mawk usr/bin/awk` 补齐。
- **`find_library` 核查**：全 rootfs 扫描仅命中 `ijson` 的可选 `yajl` 探测（有纯 Python fallback）；`libpci` 与 S5232F `watchdog.py` 均按完整 SONAME（`libpci.so.3`、`librt.so.1`）加载，不需要 `ldconfig` / `ld.so.cache`。
- **S5232F `platform_sensors.py` 既有问题**：`sensors` 包装脚本里 `platform_sensors.py` 用 `if ret_status:` 检查 `getstatusoutput_noshell_pipe()` 返回的列表 `[0, 0]`（在 Python 中恒为真），属于平台脚本既有问题，非本改动引入；容器内直接执行 `ipmitool raw 0x04 0x2d 0x31 | awk ...` 及 `getstatusoutput_noshell_pipe` 均返回 `([0, 0], '1')`。

## 4 · 自建同名包的补丁复核（设计第 2 节）

| 包 | SONiC 补丁 | resolute archive 版是否包含 | 结论 |
|---|---|---|---|
| `lm-sensors` 源码包（`1:3.6.2-2build1`） | `src/lm-sensors/patch/` 仅 2 个打包补丁（`0001`/`0002`），用于额外编出 `sensord` 二进制包；`libsensors5`、`lm-sensors`（`/usr/bin/sensors`）、`fancontrol` 零代码补丁 | `libsensors5` 与 `lm-sensors` 与 resolute archive 同版本且无代码差异；`sensord` 在 archive 中不存在且 dut2/VS 均不使用 | 删自建 `sensord`/`fancontrol`，`libsensors5` 与 `lm-sensors` 按第一批设计第 3 节第 2 类改为 archive slice（`libsensors5_libs` + #1572） |

## 5 · 验证结果

| 项 | 结果 |
|---|---|
| `target/docker-platform-monitor.gz`（Dockerfile 镜像 → chiselled rock） | 147 MB → 84 MB |
| 镜像体积（旧 rock → chiselled rock） | 489 MB → 88 MB（rootfs 241 MB） |
| 本机检查（`recipe-check.py`、`rock_image_check.sh`、`image-check.sh`、`exec-check.sh`） | 全部 PASS |
| `arm64` slice cut 校验（`chisel cut --arch arm64`） | PASS |
| VS：替换后 + `restart` / `reload` / `cold` 的 `validate.sh` 与 `vs_rock_runtime_check.sh` | 全部 0 FAIL / all checks passed |
| dut2（Dell S5232F）：替换后 + `restart` / `reload` / `cold` 的 `validate.sh` 与 `vs_rock_runtime_check.sh` | 全部 0 FAIL / all checks passed |
| dut2 硬件功能检查（`show platform summary/fan/psustatus/temperature/ssdhealth`、`sensors`、`ipmitool`、`sonic_platform` BIOS/FPGA/BMC/CPLD 版本） | 全部正常返回硬件数据 |
| 回归（`sonic-26.04` `0d79214`） | 其余 16 个已切换 rock 全部 cut 通过；其中唯一引用上游更新 `systemd` slice 的 `docker-sflow` 重新打包后 `image-diff.sh` `IDENTICAL`、`rock_image_check.sh` 与 `image-check.sh` PASS |

# Novarq Tactical 1000 v3 硬件发包（AFI）部署与使用指南

- **适用硬件：** Novarq Tactical 1000 v3（Microchip LAN9696 ASIC，24× 1G RJ45 `lan1`–`lan24` + 4× 10G SFP+ `sfp1`–`sfp4` + 1× 1G `mgmt`，单核 Cortex-A53 1 GHz / 2 GB DDR4 / 16 GB eMMC）
- **目标系统：** Ubuntu 24.04 Noble（`arm64`，glibc 2.39）
- **内核基线：** `novarq/linux` 分支 `tactical-1000-20261209`（`bbcd087c4`，Linux 7.4）+ LAN9696 AFI 补丁（移植自 `microchip-ung/linux` `release-bsp-6.18-2026` `3365db1`）
- **用户态工具：** `afi`（`microchip-ung/qos-utils` `be0de70` + 巨帧缓冲修复）、`ef`（`microchip-ung/easyframes` `61235b6`，可选）
- **配套补丁：** [data/2026-12-16-novarq-afi-packet-gen/](data/2026-12-16-novarq-afi-packet-gen/)（内核 AFI 移植补丁 + `qos-utils` 巨帧补丁）
- **英文版本：** [2026-12-16-novarq-afi-packet-gen-en.md](2026-12-16-novarq-afi-packet-gen-en.md)

---

## 1. 工作原理与核心规格

Microchip LAN9696 内置 **AFI（Automatic Frame Injection，自动帧注入）** 硬件引擎，其中 **DTI（Delay-Triggered Injection，延迟触发注入）** 子引擎可直接在交换芯片内循环发送任意自定义以太网帧，完全不占用 CPU。

注入生命周期如下：

1. 用户态 `afi` 通过 Generic Netlink（family 名称 `mchp_afi`）向内核提交一条模板帧与发送参数。
2. 内核驱动将模板帧打上 `IFH_FWD_AFI` 标记，经 FDMA 注入交换芯片；AFI 引擎劫持该帧并驻留在 LAN9696 共享 QSYS 包缓冲（`1.5 MiB`，`8,548 × 184 B` cell）中。
3. DTI 硬件按核心时钟周期（`328.125 MHz`，`3.047 ns`/拍）将模板帧反复复制到目标端口的出向队列发往线缆，宿主 CPU 负载维持 `0.00`。
4. 调用 `afi stop` 时，驱动停用 DTI 引擎并触发一次硬件移除注入（removal injection），将模板帧从出向端口排空以回收 QSYS 缓冲槽位。

| 指标 | 当前驱动实测能力 | 说明 |
|---|---|---|
| 并发快速流（DTI）数 | 最多 **16 条**（整机共享，ID `0–15`） | 可分配给单口或多口；直驱最多 16 口同时发流 |
| 速率范围（L1 线缆速率） | `1 Kbps` – `10 Gbps`，或 `--bps 0` 满线速 | 单口 10G 下 64 B 实测可达 `9.99 Gbps` / `14.87 Mpps` |
| 帧长范围（不含 4 B FCS） | `60 B` – `10,240 B`（线上 `64 B` – `10,244 B`） | 低于 60 B 自动补零至 60 B；硬件自动计算并附加 FCS |
| 发送模式 | 连续（`--seq 0`）或精确有限帧（`--seq N`） | 硬件 31 位序列计数器 `AFI_DTI_CNT`（上限约 21.47 亿序列） |
| 出向队列优先级（`--prio`） | `0–7`（常规队列），`8`（Super 队列） | 默认 `0` |
| 宿主 CPU 占用 | 几乎为 `0` | 发包全程由 ASIC 独立完成 |

---

## 2. 内核准备

Novarq 官方主线内核尚未合入 AFI 驱动，需要在 `novarq/linux` 上合入 Microchip AFI 补丁、重新编译内核与模块，并打包为 U-Boot FIT 镜像（`Image.itb`）刷入 eMMC 的 `Boot` 分区。

### 2.1 源码基线与补丁构成

- **基础内核仓：** `https://github.com/novarq/linux.git`，分支 `tactical-1000-20261209`，commit `bbcd087c4`
- **AFI 参考源码：** `https://github.com/microchip-ung/linux.git`，分支 `release-bsp-6.18-2026`，commit `3365db1`
- **整套移植补丁（[novarq-20261209-afi.patch](data/2026-12-16-novarq-afi-packet-gen/novarq-20261209-afi.patch)，20 个文件，+3,672 / -2 行）：**
  1. **通用 AFI 库与 Netlink 层：** 新增 `drivers/net/ethernet/microchip/afi/`（`afi_api.{c,h}`、`afi_netlink.{c,h}`、`Kconfig`、`Makefile`），注册 `mchp_afi` Generic Netlink 族（`FAST_START`、`FAST_STOP`、`FAST_GET`），帧长上限 `AFI_NL_FRAME_MAX = 10240`。
  2. **SparX-5 / LAN969x 驱动后端：** 新增 `drivers/net/ethernet/microchip/sparx5/sparx5_afi.c`，配置 LAN969x 专属参数（`LAN969X_AFI_DTI_CNT = 16`、`LAN969X_AFI_FAST_INJ_BPS_MAX = 10 Gbps`、`SPARX5_AFI_FRM_CNT = 64`）。
  3. **寄存器与 IO 映射：** 在 `lan969x.c` 增加 `TARGET_AFI`（偏移 `0x2240000`，物理地址 `0xe2240000`），在 `sparx5_main.c` 挂载 `sparx5_afi_init()`/`deinit()`，并补齐 `lan969x_regs.c`、`sparx5_regs.{c,h}`、`sparx5_main_regs.h` 中 22 项 AFI 寄存器定义。
  4. **模板帧注入路径：** 在 `sparx5_netdev.c` 增加 `sparx5_set_port_ifh_afi()`（LAN969x 的 `IFH_FWD_AFI` 在 bit 71，SparX-5 在 bit 72）；在 `sparx5_packet.c` 增加 `sparx5_port_xmit_afi()`——注意 **skb 释放归属差异**：LAN969x 走 FDMA 发送时由 `lan969x_fdma_tx_clear_buf()` 释放 skb，仅 SparX-5 或手动注入分支才由调用方执行 `dev_consume_skb_any()`。
  5. **Kconfig 接线：** `drivers/net/ethernet/microchip/sparx5/Kconfig` 中 `CONFIG_SPARX5_SWITCH` 自动 `select AFI`，因此使用板级 `tactical-1000_defconfig` 即可默认开启 `CONFIG_AFI=y`。

### 2.2 交叉编译内核、设备树与模块

在 Ubuntu / Debian `x86_64` 构建机上安装交叉编译工具链与 FIT 打包工具：

```bash
sudo apt-get update
sudo apt-get install -y \
  gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu \
  bc bison flex libssl-dev libelf-dev device-tree-compiler u-boot-tools git make
```

拉取源码、打入补丁并编译（补丁位于本仓库 `docs/superpowers/data/2026-12-16-novarq-afi-packet-gen/novarq-20261209-afi.patch`）：

```bash
git clone --branch tactical-1000-20261209 https://github.com/novarq/linux.git novarq-linux
cd novarq-linux
git checkout bbcd087c4
git apply /path/to/docs/superpowers/data/2026-12-16-novarq-afi-packet-gen/novarq-20261209-afi.patch

export ARCH=arm64
export CROSS_COMPILE=aarch64-linux-gnu-
export LOCALVERSION="-tac1-afi"

mkdir -p ../build ../out/modules-root
make O=../build tactical-1000_defconfig

# 确认 AFI 与 LAN969x 已编入内核
grep -E 'CONFIG_(SPARX5_SWITCH|LAN969X_SWITCH|AFI)=' ../build/.config
# 预期输出：
# CONFIG_SPARX5_SWITCH=y
# CONFIG_LAN969X_SWITCH=y
# CONFIG_AFI=y

# 编译内核压缩镜像、设备树（含 PoE overlay）和内核模块
make O=../build -j"$(nproc)" \
  Image.gz \
  microchip/lan9696-tactical-1000.dtb \
  microchip/lan9696-tactical-1000-poe.dtbo \
  modules

# 导出模块包
make O=../build INSTALL_MOD_PATH=../out/modules-root modules_install
tar -czf ../out/kernel-modules.tar.gz -C ../out/modules-root lib/modules

# 收集 FIT 所需文件
cp ../build/arch/arm64/boot/Image.gz ../out/
cp ../build/arch/arm64/boot/dts/microchip/lan9696-tactical-1000.dtb ../out/
cp ../build/arch/arm64/boot/dts/microchip/lan9696-tactical-1000-poe.dtbo ../out/
```

### 2.3 打包 U-Boot FIT 镜像（`Image.itb`）

Novarq Tactical 1000 v3 搭载 U-Boot 2024.04-OpenWrt，从 eMMC 分区 5 加载 `/Image.itb`，加载与入口地址均为 `0x60000000`，默认配置为 `conf-1`（PoE 机型/配置为 `conf-poe`）。

在 `../out/` 目录创建 `kernel_fdt.its`：

```dts
/dts-v1/;

/ {
	description = "LAN969x kernel and FDT blob";
	#address-cells = <1>;

	images {
		kernel {
			description = "LAN969x Linux kernel";
			data = /incbin/("Image.gz");
			type = "kernel";
			arch = "arm64";
			os = "linux";
			compression = "gzip";
			load = <0x60000000>;
			entry = <0x60000000>;
			hash-1 { algo = "crc32"; };
			hash-2 { algo = "sha1"; };
		};
		fdt-1 {
			description = "Flattened Device Tree blob";
			data = /incbin/("lan9696-tactical-1000.dtb");
			type = "flat_dt";
			arch = "arm64";
			compression = "none";
			hash-1 { algo = "crc32"; };
			hash-2 { algo = "sha1"; };
		};
		fdt-poe {
			description = "Tactical 1000 PoE overlay";
			data = /incbin/("lan9696-tactical-1000-poe.dtbo");
			type = "flat_dt";
			arch = "arm64";
			compression = "none";
			hash-1 { algo = "crc32"; };
			hash-2 { algo = "sha1"; };
		};
	};

	configurations {
		default = "conf-1";
		conf-1 {
			description = "Boot Linux kernel with FDT blob";
			kernel = "kernel";
			fdt = "fdt-1";
		};
		conf-poe {
			description = "Boot Linux kernel with PoE overlay";
			kernel = "kernel";
			fdt = "fdt-1", "fdt-poe";
		};
	};
};
```

执行打包：

```bash
cd ../out
mkimage -f kernel_fdt.its uImage-lan969x.itb
```

### 2.4 安装到交换机与验证

Novarq eMMC（`/dev/mmcblk0`）分区布局如下：

| 分区 | 名称 | 用途 |
|---|---|---|
| `mmcblk0p1` / `p2` | `fip` / `fip.bak` | TF-A + U-Boot 固件 |
| `mmcblk0p3` / `p4` | `Env` / `Env.bak` | U-Boot 环境变量（`bootdelay=3`） |
| `mmcblk0p5` | `Boot`（ext4，115 MiB） | 默认不挂载，存放引导镜像 `/Image.itb` |
| `mmcblk0p6` | `Data`（ext4） | 根文件系统 `/` |

将 `uImage-lan969x.itb` 与 `kernel-modules.tar.gz` 传输到 Novarq 的 `/tmp/`（走 `mgmt` 口 SSH/SCP 或临时 HTTP 服务），然后在交换机上执行：

```bash
# 1. 挂载 Boot 分区并务必先备份原镜像
mkdir -p /mnt/boot
mount /dev/mmcblk0p5 /mnt/boot
cp -n /mnt/boot/Image.itb /mnt/boot/Image-orig.itb

# 2. 写入新 FIT 镜像（同时保留带版本名的副本便于识别）
cp /tmp/uImage-lan969x.itb /mnt/boot/Image-afi.itb
cp /tmp/uImage-lan969x.itb /mnt/boot/Image.itb
sync
umount /mnt/boot

# 3. 安装内核模块（不覆盖旧版 /lib/modules/<old-ver>）
tar -xzf /tmp/kernel-modules.tar.gz -C /
depmod -a "$(ls /lib/modules | grep afi | tail -n1)"
sync
reboot
```

重启后验证内核与 `mchp_afi` Netlink 族是否就绪：

```bash
uname -r
# 预期包含 -tac1-afi，例如：7.4.0-rc6-next-20261209-tac1-afi-gbbcd087c468e-dirty

genl ctrl get name mchp_afi
# 预期返回已注册的 family ID（如 0x1a）及 3 条支持命令（FAST_START / FAST_STOP / FAST_GET）

dmesg | grep -iE 'afi|sparx5|lan969'
# 确认无报错或 probe 失败
```

#### 回退方法

- **系统可启动时：** 挂载 `/dev/mmcblk0p5`，执行 `cp /mnt/boot/Image-orig.itb /mnt/boot/Image.itb && sync && reboot`。
- **新内核无法启动时：** 连接 USB 串口（`115200 8N1`，板上控制台 `ttyAT0`），在 U-Boot 3 秒倒计时内按任意键中断，手动加载备份镜像启动：

```text
ext4load mmc 0:5 0x62000000 /Image-orig.itb
bootm 0x62000000#conf-1
```

启动进系统后再将 `Image-orig.itb` 拷回 `Image.itb`。

---

## 3. 用户态工具准备

需要准备两个 Microchip 开源工具：

- **`afi`**（必需）：来自 `microchip-ung/qos-utils`（commit `be0de70`），通过 `mchp_afi` Generic Netlink 控制 AFI 引擎。
- **`ef`**（可选，推荐）：来自 `microchip-ung/easyframes`（commit `61235b6`）。当 `afi start --frame` 传入非 `0x` 开头的可读协议描述（如 `eth dmac ... ipv4 ... udp ...`）时，`afi` 会在后台调用 `ef hex <spec>` 将其转成十六进制字节流。

### 3.1 必须打入的巨帧 Netlink 缓冲修复（`qos-utils`）

上游 `qos-utils/src/afi.c` 第 199 行使用 `nlmsg_alloc()` 分配 Netlink 消息缓冲，默认大小仅 1 个内存页（4,096 B）。尽管内核已允许最大 `10,240 B` 帧长，但发送大于 ~4 KB 的巨帧（如 9,000 B）时会直接报错 `error: building message failed`。

编译前务必对 `qos-utils/src/afi.c` 应用 [qos-utils-afi-jumbo-nlmsg.patch](data/2026-12-16-novarq-afi-packet-gen/qos-utils-afi-jumbo-nlmsg.patch)：

```diff
--- a/src/afi.c
+++ b/src/afi.c
@@ -196,7 +196,7 @@ static struct nl_msg *afi_msg(struct nl_ctx *ctx, uint8_t cmd, int flags)
 {
 	struct nl_msg *msg;
 
-	msg = nlmsg_alloc();
+	msg = nlmsg_alloc_size(AFI_FRAME_MAX + 1024);
 	if (!msg)
 		return NULL;
```

### 3.2 方式 A：直接在 Novarq 交换机本机编译（最简单）

若交换机 `mgmt` 口可访问 Ubuntu apt 源，直接本机编译动态链接版即可（完全匹配板端 glibc 2.39）：

```bash
sudo apt-get update
sudo apt-get install -y git cmake build-essential pkg-config libnl-3-dev libnl-genl-3-dev

# 1. 编译安装 afi（及 napi-cfg）
git clone https://github.com/microchip-ung/qos-utils.git
cd qos-utils
git checkout be0de70
git apply /path/to/docs/superpowers/data/2026-12-16-novarq-afi-packet-gen/qos-utils-afi-jumbo-nlmsg.patch
cmake -S . -B build
cmake --build build -j"$(nproc)" --target afi napi-cfg
sudo install -m 0755 build/afi build/napi-cfg /usr/local/bin/

# 2. 编译安装 ef（可选；不需抓包功能可关闭 libpcap 依赖）
cd ..
git clone https://github.com/microchip-ung/easyframes.git
cd easyframes
git checkout 61235b6
cmake -S . -B build -DEF_USE_LIBPCAP=OFF
cmake --build build -j"$(nproc)" --target ef
sudo install -m 0755 build/ef /usr/local/bin/
```

### 3.3 方式 B：在构建机交叉编译静态二进制

若交换机无外网、或在更高版本系统（如 Ubuntu 26.04 glibc 2.43）上交叉编译，建议**静态链接**以避免运行期报 `GLIBC_2.xx not found`：

```bash
# 在安装了 aarch64 交叉工具链及 arm64 版 libnl-3-dev / libnl-genl-3-dev 的环境或 arm64 容器内执行：
# 1. 编译静态 afi
cd qos-utils
cmake -S . -B build-static \
  -DCMAKE_C_COMPILER=aarch64-linux-gnu-gcc \
  -DCMAKE_EXE_LINKER_FLAGS="-static"
cmake --build build-static -j"$(nproc)" --target afi napi-cfg

# 2. 编译静态 ef（关闭 libpcap 便于纯静态链接）
cd ../easyframes
cmake -S . -B build-static \
  -DCMAKE_C_COMPILER=aarch64-linux-gnu-gcc \
  -DEF_USE_LIBPCAP=OFF \
  -DCMAKE_EXE_LINKER_FLAGS="-static"
cmake --build build-static -j"$(nproc)" --target ef
```

> 提示：若在 `x86_64` 宿主机直接交叉编译，也可以用 `aarch64-linux-gnu-gcc -static` 配合指定 `--sysroot` 或 arm64 sysroot 的 `libnl-3.a` / `libnl-genl-3.a` 静态库（或者在 `ubuntu:24.04` arm64 容器中直接按方式 A 编译，产物可直接拷到交换机运行）。

将产出的 `afi`、`ef` 拷贝至交换机 `/usr/local/bin/` 并加执行权限后验证：

```bash
afi --version
afi list
# 预期输出：no flows configured（退出码 0）

ef hex eth dmac 02:bb:00:00:00:02 smac 02:aa:00:00:00:01 et 0x88b5 data repeat 46 0xaa
# 预期输出 120 个十六进制字符（60 字节）
```

---

## 4. 使用方法

### 4.1 测试前端口准备

在启动 AFI 发包前，务必先确保目标端口链路已 UP 且配置正确：

```bash
# 1. 若需要独立发包/收包（不参与交换机网桥转发），先将测试口脱离网桥
ip link set sfp1 nomaster 2>/dev/null || true
ip link set sfp4 nomaster 2>/dev/null || true

# 2. 拉起端口；发巨帧前必须先调大 MTU（不小于线上目标帧长）
ip link set sfp1 mtu 9000 up
ip link set sfp4 mtu 9000 up

# 3. 如有需要（例如对接固定速率 DAC/光模块），显式设置速率与双工
ethtool -s sfp1 speed 10000 duplex full autoneg off
ethtool -s sfp4 speed 10000 duplex full autoneg off

# 4. 确认链路状态为 yes（Link detected: yes）
ethtool sfp1 | grep -E 'Speed|Duplex|Link detected'
```

> **零 CPU 硬件收包计数技巧（Hardware RX Sink）：**
> 将接收侧端口设为独立口（`nomaster`），发送侧使用目的 MAC 不是接收口自身 MAC 的自定义单播帧（例如 `DMAC=02:bb:00:00:00:02`、`SMAC=02:aa:00:00:00:01`）。流量经被测设备返回 Novarq 接收口后，LAN9696 会在 MAC 层完成精确硬件计数，随后直接在 ASIC 内丢弃而不上送 CPU——即使 10G 64 B 满速（14.88 Mpps）收包，宿主 CPU 也不会过载。

### 4.2 `afi` 命令与参数详解

```text
afi start <ifname> (--frame HEX | --frame-file FILE) [--bps N] [--seq N] [--prio N] [--frm-size N]
afi list
afi get <ifname> --id N
afi wait-done <ifname> --id N [--timeout S] [--poll S]
afi stop <ifname> [--id N]
```

关键参数语义与细节：

- **`<ifname>`**：必须是 LAN9696 交换口（`lan1`–`lan24`、`sfp1`–`sfp4`）。`mgmt` 为独立管理网卡（LAN8841），不支持 AFI（会返回 `No such device`）。
- **`--frame` / `--frame-file`**（二选一，提供不含 4 B FCS 的原始以太网帧）：
  - `0x...` 开头的十六进制字符串（允许空格或冒号分隔），不依赖 `ef`。
  - 非 `0x` 开头时，调用 `ef hex <spec>` 解析。
  - `--frame-file FILE` 读取原始二进制帧文件，最适合 1514 B / 8996 B 等大帧或自动化脚本。
  - **长度与 FCS**：输入不足 `60 B` 时 `afi` 会自动末尾补零至 `60 B`；最大 `10,240 B`。硬件发包时自动计算并附加 4 B FCS，因此线上帧长 = `输入字节数 + 4`（例：输入 `60 B` → 线上 `64 B`；输入 `1514 B` → 线上 `1518 B`；输入 `8996 B` → 线上 `9000 B`）。
- **`--bps N`**（默认 `0`）：
  - 含义为 **Layer 1 线缆比特率（bps）**。
  - `0` 表示按端口满线速发送（依靠硬件 `FRM_OUT_MAX` 反压匹配端口带宽）。
  - 非零值合法范围为 `1000`（1 Kbps）到 `10000000000`（10 Gbps）。由于硬件时钟步进量化，实际生效速率会在启动输出中以 `actual rate=... bps` 给出。
- **`--frm-size N`**（默认 `frame_len + 24`）：
  - 用于计算发包间隔的单帧 L1 字节数。默认加 `24` 字节（4 B FCS + 8 B 前导码/SFD + 12 B IFG），因此常规测试直接省略即可让 `--bps` 严格对应真实线缆速率。
- **`--seq N`**（默认 `0`）：
  - `0` 表示持续发送直到手动 `afi stop`；此时 `afi list`/`get` 显示的 `seq_cnt` 为**已发送序列累计值**（向上计数）。
  - 非零值表示有限帧发送。内核会将其向上取整为硬件 DTI 序列的整数倍，并在启动时输出 **`seq=<seq_actual> frames`**；`afi list`/`get` 中的 `seq_cnt` 会**向下倒计数**至 `0`。
  - 做逐帧精确零丢包对账时，**务必以启动输出的 `seq_actual` 为准**，而非命令行请求的 `N`。
  - 有限流发完（`seq_cnt=0`）后，流表项仍处于占用状态，必须执行 `afi stop <ifname> --id <ID>` 才会释放硬件 DTI 槽位与 QSYS 模板帧。
- **`--prio N`**（默认 `0`）：
  - 目标端口的出向队列优先级（`0–7` 为常规 8 队列，`8` 为 Super 优先级队列）。
- **重要：`--id` 为整机全局编号（`0–15`）**：
  - 执行 `afi stop <ifname>` **不带 `--id`** 时，`afi` 会通过 `list` 查出整机所有端口上已配置的流并**全部停止释放**，而不仅仅停止 `<ifname>` 上的流。多口并发测试中若只想停某一条流，务必显式指定 `--id <N>`。

### 4.3 构造测试帧的三种方式

#### 方式 1：使用 `ef` 语法（可读性最好，适合手工测试）

```bash
# 64 B 自定义二层单播帧（14 B 以太网头 + 46 B 负载 = 60 B，加硬件 4 B FCS = 64 B）
afi start sfp1 --bps 1000000000 \
  --frame "eth dmac 02:bb:00:00:00:02 smac 02:aa:00:00:00:01 et 0x88b5 data repeat 46 0xaa"

# 带 802.1Q VLAN Tag（VID 100, PCP 5）与 IPv4 DSCP 46 + UDP 帧（总长 60 B → 线上 64 B）
afi start sfp1 --bps 500000000 \
  --frame "eth dmac 02:bb:00:00:00:02 smac 02:aa:00:00:00:01 ctag vid 100 pcp 5 ipv4 dscp 46 sip 10.0.0.1 dip 10.0.0.2 udp sport 1000 dport 2000 data pattern zero 14"
```

#### 方式 2：使用 `0x` 十六进制字符串（无 `ef` 依赖）

```bash
# 仅写 14 B 以太网头，afi 自动补零至 60 B（线上 64 B）
afi start lan1 --bps 100000000 --frame 0x02bb0000000202aa0000000188b5
```

#### 方式 3：使用 `--frame-file` 原始二进制文件（推荐用于 1518 B / 9000 B 巨帧及脚本）

用一行 Python 生成任意精确线长的测试帧文件（注意不含 4 B FCS）：

```bash
# 生成 64 B（60 B 文件）、1518 B（1514 B 文件）、9000 B（8996 B 文件）
python3 - <<'PY'
import struct
def make_l2_frame(dmac, smac, ethertype, wire_len, path):
    hdr = bytes.fromhex(dmac.replace(':', '')) + bytes.fromhex(smac.replace(':', '')) + struct.pack('!H', ethertype)
    payload_len = wire_len - 4 - len(hdr)
    assert payload_len >= 0
    with open(path, 'wb') as f:
        f.write(hdr + bytes([0xaa]) * payload_len)

make_l2_frame('02:bb:00:00:00:02', '02:aa:00:00:00:01', 0x88b5, 64,   '/tmp/f1_64.bin')
make_l2_frame('02:bb:00:00:00:02', '02:aa:00:00:00:01', 0x88b5, 1518, '/tmp/f1_1518.bin')
make_l2_frame('02:bb:00:00:00:02', '02:aa:00:00:00:01', 0x88b5, 9000, '/tmp/f1_9000.bin')
PY
```

### 4.4 典型测试场景示例

#### 场景 A：单口连续满速打流与查看状态

```bash
# 满线速连续发送 64 B 帧
afi start sfp1 --frame-file /tmp/f1_64.bin --bps 0
# 输出示例：started flow id=0 on sfp1, actual rate=0 bps (line rate)

# 查看当前流表与累计发送序列数
afi list
# 输出示例：id=0   port=24 prio=0 state=started seq_cnt=14880952   rate=0 bps

# 停止并释放流 0
afi stop sfp1 --id 0
```

#### 场景 B：双口双向精确有限帧（零丢包对账）

跨设备对接测试时，由于两台设备晶振存在 ±100 ppm 频偏，建议将速率设为标称线速的 **99.9%**（1G 链路设 `999000000`，10G 链路设 `9990000000`），既压满有效带宽又避免晶振微小频差引发对端队列缓慢堆积：

```bash
# 发包前记录收发硬件计数
ethtool -S --groups eth-mac sfp1
ethtool -S --groups eth-mac sfp4

# 双向各发约 10 秒 64 B 小包（999 Mbps L1 ≈ 1.4866 Mpps × 10 s）
afi start sfp1 --frame-file /tmp/f1_64.bin --bps 999000000 --seq 14866000
# 输出示例：started flow id=0 on sfp1, actual rate=999000000 bps, seq=14866000 frames

afi start sfp4 --frame-file /tmp/f4_64.bin --bps 999000000 --seq 14866000
# 输出示例：started flow id=1 on sfp4, actual rate=999000000 bps, seq=14866000 frames

# 阻塞等待硬件发送完成（seq_cnt 归零）
afi wait-done sfp1 --id 0 --timeout 30 --poll 0.1
afi wait-done sfp4 --id 1 --timeout 30 --poll 0.1

# 释放流槽位（必须执行）
afi stop sfp1 --id 0
afi stop sfp4 --id 1
afi list   # 确认返回 "no flows configured"

# 发包后再次读取 MAC 硬件计数做差值核对
ethtool -S --groups eth-mac sfp1
ethtool -S --groups eth-mac sfp4
```

#### 场景 C：10G 巨帧（9000 B）压测

```bash
# 先确认 MTU 已设为 9000
ip link set sfp1 mtu 9000 up

# 9.99 Gbps L1 发送 9000 B 巨帧（输入文件 8996 B）
afi start sfp1 --frame-file /tmp/f1_9000.bin --bps 9990000000 --seq 1384000
afi wait-done sfp1 --id 0 --timeout 30 --poll 0.2
afi stop sfp1 --id 0
```

#### 场景 D：查看硬件计数与确认零 CPU 负载

```bash
# 查看标准 IEEE 802.3 MAC 硬件收发与错包计数
ethtool -S --groups eth-mac sfp1
# 关注字段：
#   eth-mac-FramesTransmittedOK
#   eth-mac-FramesReceivedOK
#   eth-mac-FrameCheckSequenceErrors
#   eth-mac-MulticastFramesReceivedOK / eth-mac-BroadcastFramesReceivedOK
#   （单播收包数 = FramesReceivedOK - Multicast - Broadcast）

# 查看完整芯片统计（含各尺寸分布与丢包细项）
ethtool -S sfp1

# 确认 FDMA CPU 中断未随打流暴涨
grep sparx5-fdma /proc/interrupts
```

---

## 5. 操作红线、常见排障与能力边界

### 5.1 强制操作红线：停口 / 拔线前必须先 `afi stop`

当前内核驱动中 `sparx5_phylink_mac_link_down()` **不会**在端口链路断开时自动停止运行中的 AFI 流；而 `afi stop` 释放流表项时又需要通过出向端口执行一次移除注入以排空 QSYS 模板帧（参考 Microchip MESA BZ#20083 / 20189 / 20191）。

**因此必须遵守以下顺序：**

- 在执行 `ip link set <port> down`、调整 `ethtool -s` 速率/协商模式、插拔网线或光模块、重启对端设备之前，**务必先执行 `afi stop`**，并确认 `afi list` 返回 `no flows configured`。
- 在自动化测试脚本中，务必注册 `trap` / `finally` 清理钩子：

```bash
cleanup() {
  afi stop sfp1 2>/dev/null || true   # 不带 --id 可一次性清掉整机残留流
}
trap cleanup EXIT INT TERM
```

### 5.2 常见报错速查

| 现象 / 报错 | 原因 | 解决方法 |
|---|---|---|
| `error: family 'mchp_afi' not found (is the driver loaded?)` | 当前运行的不是带 `CONFIG_AFI=y` 的内核 | 检查 `uname -r` 和 `genl ctrl get name mchp_afi`，确认 `/dev/mmcblk0p5:/Image.itb` 已替换并重启 |
| 发送 > 4 KB 巨帧时报 `error: building message failed` | 使用了未打巨帧补丁的 `afi`（`nlmsg_alloc()` 仅 4 KB 缓冲） | 按 3.1 节改为 `nlmsg_alloc_size(AFI_FRAME_MAX + 1024)` 后重编 `afi` |
| `start: AFI did not report receiving the injected frame`（`ETIMEDOUT`） | 目标端口处于 `DOWN` 或链路尚未就绪，模板帧未能完成硬件劫持 | 先执行 `ip link set <port> up` 并用 `ethtool <port>` 确认 `Link detected: yes` |
| `start: Cannot allocate memory`（`ENOMEM`） | 16 条 DTI 槽位或 64 项 `FRM_TBL` 已用尽（常见原因：有限 `--seq` 流跑完未 `afi stop`） | 运行 `afi list` 查看残留流并用 `afi stop` 释放 |
| `start: No such device`（`ENODEV`） | 指定的接口不是 LAN9696 交换口（如 `mgmt` 或网桥 `br0`） | 改为物理交换口名称 `lan1`–`lan24` 或 `sfp1`–`sfp4` |
| `start: Invalid argument`（`EINVAL`） | 帧长超 `10,240 B`、`--bps` 不在 `0` 或 `[1000, 10000000000]` 范围内、或 `--prio` 越界 | 核对参数范围；巨帧文件长度须为 `线长 - 4` |
| `error: 'ef hex ...' failed` | `--frame` 未以 `0x` 开头，且 `ef` 未装在 `$PATH` 中或表达式语法有误 | 安装 `ef` 到 `/usr/local/bin/`，先单独执行 `ef hex <spec>` 验证，或改用 `0x...` / `--frame-file` |
| 巨帧发不出去或被截断 | 接口 MTU 小于帧长 | 启动前设置 `ip link set <port> mtu 9000 up` |

### 5.3 当前驱动限制与硬件能力边界

在设计测试方案时，需清楚 Novarq AFI 与商用硬件发包仪（Ixia / Spirent / Xena）之间的差异：

| 维度 | 当前现状 | 实践建议 |
|---|---|---|
| 多帧混合（IMIX） | 内核 `afi_netlink.c` 固定 `acfg.frm_cnt = 1`，单条 DTI 流仅支持单一模板帧 | 如需多帧长混合，可在同一端口上并行开启多条不同帧长与 `--bps` 占比的 DTI 流（共享整机 16 路上限） |
| 满 28 口同时发流 | 硬件仅 16 条 DTI，直驱上限 16 口（4×10G + 12×1G = 52G） | 需要压满 28 口或对端更多端口时，采用双口 AFI 驱动蛇形（Snake）VLAN 环或物理外环放大 |
| 动态字段变化 | 模板帧内容在硬件内静态循环，无自动递增 IP/MAC/Port 与实时重算校验和能力 | 单条流打不散 ECMP / LAG 哈希；需多条不同五元组的 DTI 流（最多 16 条）近似模拟 |
| 接收端逐包分析 | 仅支持端口级 MAC/RMON 硬件计数，无按流签名、序列号乱序检测、PRBS 与纳秒级延迟/抖动直方图 | 适合吞吐量、零丢包、长时间烤机和 QoS 队列带宽比例验证；延迟分布/乱序分析仍需商用仪或专用探针 |
| 错包（Bad FCS）注入 | 当前驱动强制补足 ≥64 B 并由硬件重算正确 FCS，未暴露 `UPDATE_FCS=0` | 如需测错包过滤，需另行借助支持坏 FCS 注入的设备 |
| 慢速定时引擎（TTI） | 驱动仅向 Netlink 暴露 DTI 快速引擎，未暴露 TTI 慢速引擎 | 低速发包可直接使用 DTI 的 `--bps`（最低支持到 `1000` bps） |

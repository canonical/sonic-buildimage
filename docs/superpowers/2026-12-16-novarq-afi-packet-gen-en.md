# Novarq Tactical 1000 v3 Hardware Packet Generation (AFI) Setup and Usage Guide

- **Target Hardware:** Novarq Tactical 1000 v3 (Microchip LAN9696 ASIC, 24× 1G RJ45 `lan1`–`lan24` + 4× 10G SFP+ `sfp1`–`sfp4` + 1× 1G `mgmt`, single-core Cortex-A53 1 GHz / 2 GB DDR4 / 16 GB eMMC)
- **Target OS:** Ubuntu 24.04 Noble (`arm64`, glibc 2.39)
- **Kernel Baseline:** `novarq/linux` branch `tactical-1000-20261209` (`bbcd087c4`, Linux 7.4) + LAN9696 AFI patch (ported from `microchip-ung/linux` `release-bsp-6.18-2026` `3365db1`)
- **Userspace Tools:** `afi` (`microchip-ung/qos-utils` `be0de70` + jumbo netlink buffer fix), `ef` (`microchip-ung/easyframes` `61235b6`, optional)
- **Companion Patches:** [data/2026-12-16-novarq-afi-packet-gen/](data/2026-12-16-novarq-afi-packet-gen/) (kernel AFI port + `qos-utils` jumbo-frame fix)
- **Chinese Version:** [2026-12-16-novarq-afi-packet-gen-zh.md](2026-12-16-novarq-afi-packet-gen-zh.md)

---

## 1. Architecture and Core Specifications

The Microchip LAN9696 switch ASIC includes an **AFI (Automatic Frame Injection)** hardware engine. Its **DTI (Delay-Triggered Injection)** sub-engine continuously transmits arbitrary custom Ethernet frames directly from switch packet memory at up to full line rate with zero CPU overhead.

Injection lifecycle:

1. Userspace `afi` sends a template frame and rate/count parameters to the kernel via the `mchp_afi` Generic Netlink family.
2. The kernel driver tags the template frame with `IFH_FWD_AFI` and injects it through FDMA. The AFI engine hijacks the frame and stores it in LAN9696 shared QSYS packet memory (`1.5 MiB`, `8,548 × 184 B` cells).
3. DTI hardware paces copies of the template frame out of the target port's egress queue on the switch core clock (`328.125 MHz`, `3.047 ns`/tick), keeping host CPU load at `0.00`.
4. When `afi stop` is called, the driver disables DTI and performs a hardware removal injection through the egress port to drain the template frame and reclaim its QSYS cell.

| Capability | Current Driver Support | Notes |
|---|---|---|
| Concurrent fast flows (DTI) | Up to **16 flows** (switch-wide, IDs `0–15`) | Shared across all switch ports; up to 16 ports driven directly at once |
| Rate range (L1 wire rate) | `1 Kbps` – `10 Gbps`, or `--bps 0` for line speed | Verified `9.99 Gbps` / `14.87 Mpps` at 64 B on a single 10G port |
| Frame size (excluding 4 B FCS) | `60 B` – `10,240 B` (`64 B` – `10,244 B` on wire) | Inputs < 60 B are auto-zero-padded to 60 B; hardware computes and appends FCS |
| Transmission mode | Continuous (`--seq 0`) or finite (`--seq N`) | 31-bit hardware sequence counter `AFI_DTI_CNT` (up to ~2.147 billion sequences) |
| Egress priority (`--prio`) | `0–7` (normal queues), `8` (super priority) | Defaults to `0` |
| Host CPU usage | Effectively `0` | Generation runs entirely inside the switch ASIC |

---

## 2. Kernel Preparation

The upstream Novarq kernel does not include the AFI driver yet. You need to apply the LAN9696 AFI patch on top of `novarq/linux`, build the kernel image, device trees, and modules, package them into a U-Boot FIT image (`Image.itb`), and install them onto the eMMC `Boot` partition.

### 2.1 Source Baseline and Patch Breakdown

- **Base kernel repository:** `https://github.com/novarq/linux.git`, branch `tactical-1000-20261209`, commit `bbcd087c4`
- **AFI reference source:** `https://github.com/microchip-ung/linux.git`, branch `release-bsp-6.18-2026`, commit `3365db1`
- **Ported patch summary ([novarq-20261209-afi.patch](data/2026-12-16-novarq-afi-packet-gen/novarq-20261209-afi.patch), 20 files, +3,672 / -2 lines):**
  1. **Generic AFI library & Netlink API:** Adds `drivers/net/ethernet/microchip/afi/` (`afi_api.{c,h}`, `afi_netlink.{c,h}`, `Kconfig`, `Makefile`), registering the `mchp_afi` Generic Netlink family (`FAST_START`, `FAST_STOP`, `FAST_GET`) with `AFI_NL_FRAME_MAX = 10240`.
  2. **SparX-5 / LAN969x backend:** Adds `drivers/net/ethernet/microchip/sparx5/sparx5_afi.c` with LAN969x limits (`LAN969X_AFI_DTI_CNT = 16`, `LAN969X_AFI_FAST_INJ_BPS_MAX = 10 Gbps`, `SPARX5_AFI_FRM_CNT = 64`).
  3. **Register & IO map wiring:** Adds `TARGET_AFI` (LAN969x offset `0x2240000`, physical `0xe2240000`) in `lan969x.c`, hooks `sparx5_afi_init()`/`deinit()` in `sparx5_main.c`, and adds 22 AFI register entries across `lan969x_regs.c`, `sparx5_regs.{c,h}`, and `sparx5_main_regs.h`.
  4. **Template injection path:** Adds `sparx5_set_port_ifh_afi()` (`IFH_FWD_AFI` is bit 71 on LAN969x vs. bit 72 on SparX-5) in `sparx5_netdev.c` and `sparx5_port_xmit_afi()` in `sparx5_packet.c`. Note the **skb ownership rule**: on LAN969x FDMA transmission, `lan969x_fdma_tx_clear_buf()` frees the skb; only SparX-5 or manual-injection paths call `dev_consume_skb_any()`.
  5. **Kconfig wiring:** `CONFIG_SPARX5_SWITCH` in `drivers/net/ethernet/microchip/sparx5/Kconfig` adds `select AFI`, so `tactical-1000_defconfig` automatically enables `CONFIG_AFI=y`.

### 2.2 Cross-Compiling the Kernel, DTBs, and Modules

Install the cross-toolchain and FIT image utilities on an Ubuntu / Debian `x86_64` build host:

```bash
sudo apt-get update
sudo apt-get install -y \
  gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu \
  bc bison flex libssl-dev libelf-dev device-tree-compiler u-boot-tools git make
```

Clone the kernel, apply the patch (`docs/superpowers/data/2026-12-16-novarq-afi-packet-gen/novarq-20261209-afi.patch`), and build:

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

# Verify AFI and LAN969x are built in
grep -E 'CONFIG_(SPARX5_SWITCH|LAN969X_SWITCH|AFI)=' ../build/.config
# Expected output:
# CONFIG_SPARX5_SWITCH=y
# CONFIG_LAN969X_SWITCH=y
# CONFIG_AFI=y

# Build compressed kernel image, device trees (including PoE overlay), and modules
make O=../build -j"$(nproc)" \
  Image.gz \
  microchip/lan9696-tactical-1000.dtb \
  microchip/lan9696-tactical-1000-poe.dtbo \
  modules

# Package kernel modules
make O=../build INSTALL_MOD_PATH=../out/modules-root modules_install
tar -czf ../out/kernel-modules.tar.gz -C ../out/modules-root lib/modules

# Stage FIT inputs
cp ../build/arch/arm64/boot/Image.gz ../out/
cp ../build/arch/arm64/boot/dts/microchip/lan9696-tactical-1000.dtb ../out/
cp ../build/arch/arm64/boot/dts/microchip/lan9696-tactical-1000-poe.dtbo ../out/
```

### 2.3 Packaging the U-Boot FIT Image (`Image.itb`)

Novarq Tactical 1000 v3 runs U-Boot 2024.04-OpenWrt and boots `/Image.itb` from eMMC partition 5, with load/entry address `0x60000000`, default configuration `conf-1`, and PoE overlay configuration `conf-poe`.

Create `kernel_fdt.its` inside `../out/`:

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

Build the FIT image:

```bash
cd ../out
mkimage -f kernel_fdt.its uImage-lan969x.itb
```

### 2.4 Installing on the Switch and Verifying

Novarq eMMC (`/dev/mmcblk0`) partition layout:

| Partition | Label | Purpose |
|---|---|---|
| `mmcblk0p1` / `p2` | `fip` / `fip.bak` | TF-A + U-Boot firmware |
| `mmcblk0p3` / `p4` | `Env` / `Env.bak` | U-Boot environment (`bootdelay=3`) |
| `mmcblk0p5` | `Boot` (ext4, 115 MiB) | Unmounted by default; holds `/Image.itb` |
| `mmcblk0p6` | `Data` (ext4) | Root filesystem `/` |

Copy `uImage-lan969x.itb` and `kernel-modules.tar.gz` to `/tmp/` on the Novarq switch (via SSH/SCP or temporary HTTP server over `mgmt`), then run:

```bash
# 1. Mount Boot partition and back up the original image first
mkdir -p /mnt/boot
mount /dev/mmcblk0p5 /mnt/boot
cp -n /mnt/boot/Image.itb /mnt/boot/Image-orig.itb

# 2. Install the new FIT image (keep a versioned copy alongside Image.itb)
cp /tmp/uImage-lan969x.itb /mnt/boot/Image-afi.itb
cp /tmp/uImage-lan969x.itb /mnt/boot/Image.itb
sync
umount /mnt/boot

# 3. Install kernel modules (existing /lib/modules/<old-ver> stays intact)
tar -xzf /tmp/kernel-modules.tar.gz -C /
depmod -a "$(ls /lib/modules | grep afi | tail -n1)"
sync
reboot
```

After reboot, verify the running kernel and `mchp_afi` Generic Netlink family:

```bash
uname -r
# Should include -tac1-afi, e.g. 7.4.0-rc6-next-20261209-tac1-afi-gbbcd087c468e-dirty

genl ctrl get name mchp_afi
# Should report a registered family ID (e.g. 0x1a) and 3 commands (FAST_START / FAST_STOP / FAST_GET)

dmesg | grep -iE 'afi|sparx5|lan969'
# Confirm no errors or probe failures
```

#### Rollback Procedure

- **If Linux boots:** Mount `/dev/mmcblk0p5` and run `cp /mnt/boot/Image-orig.itb /mnt/boot/Image.itb && sync && reboot`.
- **If the new kernel fails to boot:** Attach to the USB serial console (`115200 8N1`, console `ttyAT0`), interrupt the 3-second U-Boot countdown, and boot the backup FIT image manually:

```text
ext4load mmc 0:5 0x62000000 /Image-orig.itb
bootm 0x62000000#conf-1
```

Once back in Linux, restore `Image-orig.itb` over `Image.itb`.

---

## 3. Userspace Tools Preparation

Two Microchip open-source utilities are used:

- **`afi`** (required): From `microchip-ung/qos-utils` (commit `be0de70`); controls the `mchp_afi` Generic Netlink API.
- **`ef`** (optional, recommended): From `microchip-ung/easyframes` (commit `61235b6`). When `afi start --frame` is passed a human-readable frame specification instead of a `0x`-prefixed hex string, `afi` invokes `ef hex <spec>` to convert it to hex bytes.

### 3.1 Required Jumbo-Frame Netlink Buffer Fix (`qos-utils`)

Line 199 of upstream `qos-utils/src/afi.c` calls `nlmsg_alloc()`, which allocates only a single 4,096 B page. Even though the kernel accepts up to `10,240 B`, sending any jumbo frame above ~4 KB (such as 9,000 B) fails with `error: building message failed`.

Apply [qos-utils-afi-jumbo-nlmsg.patch](data/2026-12-16-novarq-afi-packet-gen/qos-utils-afi-jumbo-nlmsg.patch) to `qos-utils/src/afi.c` before compiling:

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

### 3.2 Option A: Native Build Directly on the Novarq Switch (Simplest)

If the switch has apt access via `mgmt`, build dynamically directly on the switch (automatically matching Ubuntu 24.04 glibc 2.39):

```bash
sudo apt-get update
sudo apt-get install -y git cmake build-essential pkg-config libnl-3-dev libnl-genl-3-dev

# 1. Build and install afi (and napi-cfg)
git clone https://github.com/microchip-ung/qos-utils.git
cd qos-utils
git checkout be0de70
git apply /path/to/docs/superpowers/data/2026-12-16-novarq-afi-packet-gen/qos-utils-afi-jumbo-nlmsg.patch
cmake -S . -B build
cmake --build build -j"$(nproc)" --target afi napi-cfg
sudo install -m 0755 build/afi build/napi-cfg /usr/local/bin/

# 2. Build and install ef (optional; disable libpcap if capture isn't needed)
cd ..
git clone https://github.com/microchip-ung/easyframes.git
cd easyframes
git checkout 61235b6
cmake -S . -B build -DEF_USE_LIBPCAP=OFF
cmake --build build -j"$(nproc)" --target ef
sudo install -m 0755 build/ef /usr/local/bin/
```

### 3.3 Option B: Static Cross-Build on a Build Host

If the switch is offline, or if your build environment has a newer glibc than the switch's Ubuntu 24.04 glibc 2.39 (for example, an Ubuntu 26.04 container with glibc 2.43), link **statically** so the binaries run cleanly without glibc version mismatches:

```bash
# Run in an arm64 container or cross-build sysroot with arm64 libnl-3-dev / libnl-genl-3-dev installed:
# 1. Static afi
cd qos-utils
cmake -S . -B build-static \
  -DCMAKE_C_COMPILER=aarch64-linux-gnu-gcc \
  -DCMAKE_EXE_LINKER_FLAGS="-static"
cmake --build build-static -j"$(nproc)" --target afi napi-cfg

# 2. Static ef (disable libpcap for clean static linking)
cd ../easyframes
cmake -S . -B build-static \
  -DCMAKE_C_COMPILER=aarch64-linux-gnu-gcc \
  -DEF_USE_LIBPCAP=OFF \
  -DCMAKE_EXE_LINKER_FLAGS="-static"
cmake --build build-static -j"$(nproc)" --target ef
```

> Tip: Alternatively, build inside an `ubuntu:24.04` arm64 container using Option A; the resulting dynamically linked binaries match the switch's glibc 2.39 directly.

Copy `afi` and `ef` into `/usr/local/bin/` on the switch, mark executable, and verify:

```bash
afi --version
afi list
# Expected: no flows configured (exit code 0)

ef hex eth dmac 02:bb:00:00:00:02 smac 02:aa:00:00:00:01 et 0x88b5 data repeat 46 0xaa
# Expected: 120 hex characters (60 bytes)
```

---

## 4. Usage

### 4.1 Pre-Flight Port Setup

Before starting AFI transmission, ensure the test ports are UP and properly configured:

```bash
# 1. Detach test ports from any Linux bridge when running as standalone generator / sink
ip link set sfp1 nomaster 2>/dev/null || true
ip link set sfp4 nomaster 2>/dev/null || true

# 2. Bring ports UP; set MTU >= target wire size before sending jumbo frames
ip link set sfp1 mtu 9000 up
ip link set sfp4 mtu 9000 up

# 3. Force speed/duplex if required by fixed-rate DAC/optics
ethtool -s sfp1 speed 10000 duplex full autoneg off
ethtool -s sfp4 speed 10000 duplex full autoneg off

# 4. Confirm link is UP (Link detected: yes)
ethtool sfp1 | grep -E 'Speed|Duplex|Link detected'
```

> **Zero-CPU Hardware RX Sink Tip:**
> Detach the receiving port from any bridge (`nomaster`) and send unicast frames whose DMAC is *not* the receiving port's own MAC (for example, `DMAC=02:bb:00:00:00:02`, `SMAC=02:aa:00:00:00:01`). Returning traffic is counted accurately in LAN9696 MAC hardware counters and then dropped in silicon without reaching the CPU—even at full 10G 64 B line rate (14.88 Mpps).

### 4.2 `afi` Command Reference

```text
afi start <ifname> (--frame HEX | --frame-file FILE) [--bps N] [--seq N] [--prio N] [--frm-size N]
afi list
afi get <ifname> --id N
afi wait-done <ifname> --id N [--timeout S] [--poll S]
afi stop <ifname> [--id N]
```

Key parameter semantics:

- **`<ifname>`**: Must be a LAN9696 switch port (`lan1`–`lan24`, `sfp1`–`sfp4`). `mgmt` is a separate LAN8841 management NIC and does not support AFI (returns `No such device`).
- **`--frame` / `--frame-file`** (choose one; supply raw Ethernet bytes **without** the 4-byte FCS):
  - `0x...` hex string (spaces and colons allowed); requires no `ef` binary.
  - Any non-`0x` string is evaluated via `ef hex <spec>`.
  - `--frame-file FILE` loads a raw binary frame; best for jumbo frames (1514 B / 8996 B) and scripts.
  - **Length & FCS**: Inputs shorter than `60 B` are auto-zero-padded by `afi` to `60 B`; maximum input is `10,240 B`. Hardware always calculates and appends the 4 B FCS, so on-wire length = `input_bytes + 4` (e.g., `60 B` → `64 B` wire; `1514 B` → `1518 B` wire; `8996 B` → `9000 B` wire).
- **`--bps N`** (default `0`):
  - **Layer 1 wire rate** in bits per second.
  - `0` sends at full port line rate (throttled to the port speed via `FRM_OUT_MAX`).
  - Non-zero values must fall within `1000` (1 Kbps) to `10000000000` (10 Gbps). Because hardware intervals are quantized to core clock ticks, the exact achieved rate is printed as `actual rate=... bps`.
- **`--frm-size N`** (default `frame_len + 24`):
  - Per-frame L1 byte size used for rate pacing. The default adds `24` bytes (4 B FCS + 8 B preamble/SFD + 12 B IFG), so omitting `--frm-size` makes `--bps` match true wire rate directly.
- **`--seq N`** (default `0`):
  - `0` injects continuously until `afi stop`; `seq_cnt` in `afi list`/`get` counts **up** (sequences injected so far).
  - Non-zero injects a finite burst. The kernel rounds up to an integral number of DTI sequences and reports **`seq=<seq_actual> frames`** on stdout; `seq_cnt` in `afi list`/`get` counts **down** to `0`.
  - For frame-exact zero-loss reconciliation, **always compare counters against `seq_actual`**, not the requested `N`.
  - Once a finite flow reaches `seq_cnt=0`, its hardware slot remains allocated until freed with `afi stop <ifname> --id <ID>`.
- **`--prio N`** (default `0`):
  - Egress queue priority on the target port (`0–7` for standard queues, `8` for super priority).
- **Important — Flow IDs (`--id`) are switch-wide (`0–15`):**
  - Calling `afi stop <ifname>` **without `--id`** queries `list` and stops/frees **every flow on the entire switch**, not just flows on `<ifname>`. Always pass `--id <N>` when controlling individual ports in multi-port tests.

### 4.3 Three Ways to Construct Test Frames

#### Method 1: `ef` Expression (Readable, Best for Interactive Use)

```bash
# 64 B custom L2 unicast frame (14 B Ethernet header + 46 B payload = 60 B; +4 B HW FCS = 64 B)
afi start sfp1 --bps 1000000000 \
  --frame "eth dmac 02:bb:00:00:00:02 smac 02:aa:00:00:00:01 et 0x88b5 data repeat 46 0xaa"

# 802.1Q VLAN-tagged (VID 100, PCP 5) IPv4 DSCP 46 + UDP frame (60 B raw -> 64 B wire)
afi start sfp1 --bps 500000000 \
  --frame "eth dmac 02:bb:00:00:00:02 smac 02:aa:00:00:00:01 ctag vid 100 pcp 5 ipv4 dscp 46 sip 10.0.0.1 dip 10.0.0.2 udp sport 1000 dport 2000 data pattern zero 14"
```

#### Method 2: `0x`-Prefixed Hex String (No `ef` Required)

```bash
# 14 B Ethernet header only; afi automatically zero-pads to 60 B (64 B on wire)
afi start lan1 --bps 100000000 --frame 0x02bb0000000202aa0000000188b5
```

#### Method 3: Raw Binary File via `--frame-file` (Best for 1518 B / 9000 B Jumbo Frames & Scripts)

Generate exact wire-length frame files (excluding 4 B FCS) with Python:

```bash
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

### 4.4 Practical Recipes

#### Recipe A: Single-Port Continuous Line-Rate Stream

```bash
# Start full line-rate 64 B stream
afi start sfp1 --frame-file /tmp/f1_64.bin --bps 0
# Example output: started flow id=0 on sfp1, actual rate=0 bps (line rate)

# Inspect active flows and sequence counter
afi list
# Example output: id=0   port=24 prio=0 state=started seq_cnt=14880952   rate=0 bps

# Stop and free flow 0
afi stop sfp1 --id 0
```

#### Recipe B: Bidirectional Frame-Exact Zero-Loss Test

When testing across independent switches, oscillator tolerance (±100 ppm) can cause slow queue buildup at exactly 100.0% rate. Pacing at **99.9% L1** (`999000000` for 1G links, `9990000000` for 10G links) saturates the link while preventing clock-drift drops:

```bash
# Snapshot MAC counters before injection
ethtool -S --groups eth-mac sfp1
ethtool -S --groups eth-mac sfp4

# Inject ~10 seconds of 64 B frames bidirectionally at 999 Mbps L1 (~1.4866 Mpps)
afi start sfp1 --frame-file /tmp/f1_64.bin --bps 999000000 --seq 14866000
# Example output: started flow id=0 on sfp1, actual rate=999000000 bps, seq=14866000 frames

afi start sfp4 --frame-file /tmp/f4_64.bin --bps 999000000 --seq 14866000
# Example output: started flow id=1 on sfp4, actual rate=999000000 bps, seq=14866000 frames

# Wait until hardware finishes both bursts (seq_cnt reaches 0)
afi wait-done sfp1 --id 0 --timeout 30 --poll 0.1
afi wait-done sfp4 --id 1 --timeout 30 --poll 0.1

# Free both DTI slots (required)
afi stop sfp1 --id 0
afi stop sfp4 --id 1
afi list   # Verify: no flows configured

# Snapshot counters again and verify exact frame match against seq_actual
ethtool -S --groups eth-mac sfp1
ethtool -S --groups eth-mac sfp4
```

#### Recipe C: 10G Jumbo-Frame (9000 B) Test

```bash
# Ensure MTU >= 9000
ip link set sfp1 mtu 9000 up

# 9.99 Gbps L1 with 9000 B wire frames (8996 B raw file)
afi start sfp1 --frame-file /tmp/f1_9000.bin --bps 9990000000 --seq 1384000
afi wait-done sfp1 --id 0 --timeout 30 --poll 0.2
afi stop sfp1 --id 0
```

#### Recipe D: Reading Hardware Counters and Checking CPU Overhead

```bash
# Standard IEEE 802.3 MAC hardware counters
ethtool -S --groups eth-mac sfp1
# Key fields:
#   eth-mac-FramesTransmittedOK
#   eth-mac-FramesReceivedOK
#   eth-mac-FrameCheckSequenceErrors
#   eth-mac-MulticastFramesReceivedOK / eth-mac-BroadcastFramesReceivedOK
#   (Unicast RX = FramesReceivedOK - Multicast - Broadcast)

# Full chip statistics (size buckets, drops, errors)
ethtool -S sfp1

# Verify FDMA CPU interrupts remain flat during line-rate traffic
grep sparx5-fdma /proc/interrupts
```

---

## 5. Safety Rules, Troubleshooting, and Hardware Limits

### 5.1 Mandatory Safety Rule: Always `afi stop` Before Link-Down or Unplugging

The current kernel driver's `sparx5_phylink_mac_link_down()` does **not** automatically stop active AFI flows when a port goes down. Furthermore, freeing a flow via `afi stop` relies on a hardware removal injection draining out of the egress port to release QSYS cells (Microchip MESA BZ#20083 / 20189 / 20191).

**Always follow this sequence:**

- Run `afi stop` and confirm `afi list` outputs `no flows configured` **before** executing `ip link set <port> down`, changing speed/duplex via `ethtool -s`, unplugging a cable/transceiver, or rebooting the peer switch.
- In test scripts, always register a cleanup `trap` / `finally` handler:

```bash
cleanup() {
  afi stop sfp1 2>/dev/null || true   # Omitting --id stops all remaining flows switch-wide
}
trap cleanup EXIT INT TERM
```

### 5.2 Troubleshooting Quick Reference

| Symptom / Error | Cause | Fix |
|---|---|---|
| `error: family 'mchp_afi' not found (is the driver loaded?)` | Running kernel lacks `CONFIG_AFI=y` | Check `uname -r` and `genl ctrl get name mchp_afi`; confirm `/dev/mmcblk0p5:/Image.itb` was updated and rebooted |
| `error: building message failed` on frames > 4 KB | Unpatched `afi` using 4 KB `nlmsg_alloc()` | Apply the `nlmsg_alloc_size(AFI_FRAME_MAX + 1024)` fix (Section 3.1) and rebuild `afi` |
| `start: AFI did not report receiving the injected frame` (`ETIMEDOUT`) | Target port is DOWN or link is not ready during template hijack | Bring port up (`ip link set <port> up`) and verify `Link detected: yes` with `ethtool` |
| `start: Cannot allocate memory` (`ENOMEM`) | All 16 DTI slots or 64 `FRM_TBL` entries are occupied (often leftover finished `--seq` flows) | Run `afi list` and release unused flows with `afi stop` |
| `start: No such device` (`ENODEV`) | Interface is not a LAN9696 switch port (e.g., `mgmt` or bridge `br0`) | Target a physical switch port (`lan1`–`lan24` or `sfp1`–`sfp4`) |
| `start: Invalid argument` (`EINVAL`) | Frame > 10,240 B, `--bps` outside `0` or `[1000, 10000000000]`, or invalid `--prio` | Verify parameter bounds; raw frame file size must be `wire_len - 4` |
| `error: 'ef hex ...' failed` | `--frame` does not start with `0x`, and `ef` is missing from `$PATH` or spec is invalid | Install `ef` in `/usr/local/bin/`, test `ef hex <spec>` directly, or use `0x...` / `--frame-file` |
| Jumbo frames dropped or truncated | Interface MTU is smaller than the frame | Set `ip link set <port> mtu 9000 up` before starting the flow |

### 5.3 Current Driver and Hardware Boundaries

Keep the following differences from commercial hardware traffic generators (Ixia / Spirent / Xena) in mind when planning tests:

| Area | Current Limitation | Practical Workaround |
|---|---|---|
| Multi-frame IMIX | `afi_netlink.c` hardcodes `acfg.frm_cnt = 1`, limiting each DTI flow to one template frame | Launch multiple concurrent DTI flows with different frame sizes and `--bps` shares on the same port (within the 16-flow switch limit) |
| Full 28-port simultaneous fan-out | Only 16 DTI flows exist in silicon (up to 4×10G + 12×1G = 52G directly driven) | Use 2-port AFI feeding a VLAN snake topology or external loopback chain to saturate all ports on the DUT |
| Dynamic field incrementing | Hardware replays a static template; no wire-speed incrementing IP/MAC/port fields with checksum recalculation | A single flow will not hash across ECMP/LAG paths; use multiple DTI flows with distinct 5-tuples (up to 16 flows) |
| Per-stream RX analysis | Port-level MAC/RMON hardware counters only; no per-flow signature, sequence/out-of-order check, PRBS, or ns latency/jitter histograms | Ideal for throughput, zero-loss accounting, long soak tests, and QoS bandwidth ratio verification; use dedicated analyzers for latency histograms or reordering |
| Bad-FCS injection | Driver pads to ≥64 B and hardware always generates a valid FCS (`UPDATE_FCS=0` not exposed) | Use another generator if testing bad-FCS drop handling |
| Slow timed injection (TTI) | Only the DTI fast engine is exposed over netlink; the TTI slow engine is not exposed | Use DTI with low `--bps` (down to `1000` bps) |

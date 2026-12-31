# CX204Y-48GT：备份原厂 AsterNOS 与同机恢复

[English](2026-12-30-cx204y-factory-backup-restore-en.md) · [出厂引导链](2026-12-11-cx204y-factory-boot-flow-zh.md)

**先判断能否按本手册恢复。** 2026-12-30 在一台 CX204Y-48GT-M-S（AC5X、arm64）上，用 12 月 5 日保存的本机备份重建了 NOS 分区，恢复了两份 AsterNOS V5.2R018P02，并由原厂 GRUB 2.04 默认引导。原系统里的镜像没有参与还原。这验证的是备份时的系统、配置与启动行为，不是清除用户配置的 factory reset，也不是逐字节克隆全机。

| 现场条件 | 决定 |
|---|---|
| 同一台机器；原 GPT、原厂 EFI 程序、ONIE 启动文件和 U-Boot 默认启动路径仍在 | 可按第 3–5 节恢复。只有 p3 要重建，p1 只换两个菜单文件。 |
| 已通过 ONIE 安装新版 SONiC，换过 GRUB 2.14、p3 UUID 或分区大小 | 仅换回 p1 菜单不够。第 6 节验证了本机的一种特定布局。必须先只读盘点、评审差异并取得重分区和换 EFI 的授权；不满足条件时停止。 |
| 设备身份不符、ONIE 损坏、SPI 固件不一致、缺串口或缺机外备份 | 不格式化。不能把本机的 SPI、授权、主机密钥或整套数据写到另一台机器。24GT 不在本次验证范围内。 |

## 1. 备份什么

在**可信的机外主机**上新建权限 `0700` 的目录，每次单独保存，禁止覆盖最后一份可用副本。原备份在本机 `~/scratch/cx204/firmware-V5.2R018P02-<设备标识>/`；从设备台账选择，不用通配符自动决定恢复源。备份含设备身份、配置、授权、主机密钥和厂商二进制，只存于受控位置，另留独立加密副本。不得进 Git、PR、公共文件服务或普通日志。

| 机外文件 | 来源 / 本次实测大小 | 用途 |
|---|---|---|
| `raw/spi-mtd0.bin` | `/dev/mtd0`，4 MiB | 固件和末尾 64 KiB 的 U-Boot 环境分别比对。不是常规回写项。 |
| `raw/mmcblk0-gpt.sgdisk`、`raw/mmcblk0-head-2048s.bin` | `sgdisk` 备份及前 2,048 个 512 B 扇区 | 前者是 GPT 备份；后者是盘头取证，不能代替完整 GPT。 |
| `raw/mmcblk0boot0.bin`、`raw/mmcblk0boot1.bin` | 各 4 MiB | eMMC 独立引导区，只读留底。 |
| `raw/p1-esp.img` | p1 `EFI System`，FAT，256 MiB | `EFI/SONiC-OS/grubaa64.efi`、ONIE 和备用 EFI、`grub/grub.cfg`、`grub/grubenv`。 |
| `raw/p2-onie-boot.img` | p2 `ONIE-BOOT`，ext4，128 MiB | 救援内核、initrd、DTB、工具和 GRUB。 |
| `p3-host.tar`、`p3-host.tar.log` | p3 `SONiC-OS`，ext4，57.9 GiB；本次 tar 为 4,359,710,720 B | 完整文件树，包括两套 `image-*`、容器、可写层和配置。不是厂商安装 `.bin`。 |
| `device-info.txt`、`SHA256SUMS` | 私有基线记录、九个文件的 SHA-256 | 识别设备和磁盘，验证传输及长期保存完整性。日志另存。 |

## 2. 采集与离线检查

以下为**下次采集模板**，不是对原采集命令的逐字转录。本次实测的是已有备份的还原。示例在受信任主机的 Bash 中执行；`dut` 是已核验主机公钥的 SSH 别名，远端应允许非交互只读管理命令。先在串口比对型号、EEPROM 序列号和 MAC，核对 `lsblk`、`/proc/mtd`、分区起止和挂载；设备名不同时不得照抄。把 eMMC CID、逻辑扇区大小、UUID、PARTUUID、ext4 特性、引导目标和运行中容器也留入私有记录。

```bash
set -euo pipefail
umask 077
: "${BACKUP_PARENT:?选择机外存储目录}"
out=$(mktemp -d "$BACKUP_PARENT/cx204y.XXXXXXXX")
mkdir "$out/raw"
dut() { ssh -T -o StrictHostKeyChecking=yes dut "$@"; }
dut 'set -e; uname -a; cat /etc/sonic/sonic_version.yml /proc/mtd /proc/cmdline
cat /sys/block/mmcblk0/device/cid /sys/block/mmcblk0/queue/logical_block_size
lsblk -o NAME,START,SIZE,FSTYPE,LABEL,PARTLABEL,UUID,PARTUUID,MOUNTPOINT
sudo -n sgdisk -p /dev/mmcblk0; sudo -n tune2fs -l /dev/mmcblk0p3
sudo -n decode-syseeprom; sudo -n docker ps; cat /host/machine.conf' > "$out/device-info.txt"
```

**先人工确认上一步结果。** 对变化中的分区，优先在维护窗口内干净停机后从可信救援环境只读采集。不得把在线 tar 当作一致性快照。若从运行中的 AsterNOS 采集，冻结配置变更和测试流量，记录容器状态；必要时重新离线备份。不要为了备份擅自停 `syncd`。以下模板假定 `/host` 是 p3 的根挂载点；离线时按实际挂载点调整，并使用支持完整元数据的 GNU tar。

```bash
dut 'set -e; f=$(sudo -n mktemp /run/cx-gpt.XXXXXXXX); trap '\''sudo -n rm -f "$f"'\'' EXIT
sudo -n sgdisk --backup="$f" /dev/mmcblk0 >&2; sudo -n cat "$f"' > "$out/raw/mmcblk0-gpt.sgdisk"
dut 'sudo -n dd if=/dev/mmcblk0 bs=512 count=2048' > "$out/raw/mmcblk0-head-2048s.bin"
for pair in mtd0:spi-mtd0.bin mmcblk0boot0:mmcblk0boot0.bin mmcblk0boot1:mmcblk0boot1.bin mmcblk0p1:p1-esp.img mmcblk0p2:p2-onie-boot.img; do
    dut "sudo -n dd if=/dev/${pair%:*} bs=1M" > "$out/raw/${pair#*:}"
done
dut 'test "$(findmnt -no SOURCE /host)" = /dev/mmcblk0p3 &&
sudo -n tar --format=pax --numeric-owner --xattrs --xattrs-include="*" --acls --sparse --one-file-system -C /host -cf - .' \
    > "$out/p3-host.tar" 2> "$out/p3-host.tar.log"
( cd "$out" && sha256sum raw/* p3-host.tar device-info.txt > SHA256SUMS && sha256sum -c SHA256SUMS )
```

- **二进制流不分配 TTY。** 远端提示、`sgdisk` 文本和 tar 诊断不能混入 stdout。确认 SSH、`dd`、tar 都返回 0，逐个对照设备容量和文件长度；稳定的原始区域再在设备端独立比 SHA-256。核对可信清单，不能用损坏文件重生成清单来“补验”。
- `--one-file-system` 不跨入 ESP、其他文件系统或活动 Docker 挂载；先看 `findmnt -R /host`，同文件系统的 bind mount 仍须检查。单独备份 ESP。保留数字属主、权限、硬链接、稀疏映射、设备节点、ACL 和所有 xattr；不要复制成普通目录或只备 `fs.squashfs`。
- 审阅日志。本次只有 30 个运行时 socket 被忽略，`tar-exit=0`。读失败、文件变化、截断和遗漏静态文件不能忽略。用 `tar -tf` 检查目录、`grub-fstest <ESP镜像> cat /grub/grub.cfg` 检查菜单，`debugfs -R 'ls -p /onie' <p2镜像>` 检查救援文件。不要执行归档里的脚本。检查绝对路径、`..`、重复条目和符号链接父目录。原 ESP 原始镜像有 FAT dirty bit；只读核查，不要对唯一备份运行修复。

## 3. 擦除前的放行条件

1. 明确授权目标设备、重启、删除 p3 全部内容和恢复 p1 菜单。确认无其他使用者。拔开所有前面板回环和发包仪连接；保留独立管理口 `eth0`、串口和物理电源救援。出厂配置 52 口均为 admin up，不含实验用隔离 VLAN。串口按 PL2303 的 by-id 找，115200 8N1；本机适配器不支持 BREAK。
2. 记录当前磁盘和启动状态。比对原厂 SPI 主体、环境 CRC、`bootcmd`、`bootefi`、`efi_image`、`kernel_addr_r`、`bootdelay`；本次实验变量不同，但这些启动参数一致，未写 SPI。校验 p1 的三个 EFI、p2 的内核、initrd、DTB、菜单、grubenv 和 `50_onie_grub`。文件系统挂载记录可能造成整分区哈希不同；不要因此重刷 p2。
3. **只进 Rescue。** 这台机器的原厂 ONIE GRUB 不支持 `load_env`，默认 `Install OS` 倒计时 5 秒，可能自动发现并执行安装器。不要依靠预写模式或 Ctrl-C。本次在正常 SONiC GRUB 按 `c`，确认 `$prefix` 为 `(hd0,gpt1)/grub`，根据原厂 p2 菜单手动加载下列文件；每行检查无错误，`echo $root` 必须是本机 p2。其他版本先读实际菜单，不直接复制。

```text
insmod gzio
insmod part_gpt
insmod ext2
search --no-floppy --label --set=root ONIE-BOOT
echo $root
linux /onie/vmlinuz-4.19.67-onie verbose console=tty0 console=ttyS0,115200n8 boot_reason=rescue
initrd /onie/initrd.img-4.19.67-onie
devicetree /onie/dtb-4.19.67-onie
boot
```

4. 串口查 `/proc/cmdline` 唯一的 `boot_reason=rescue`，无发现或安装进程。本机实际 `uname -r` 是 `4.19.67-g0d9d790b0`。比对 CID、GPT、容量、p3 UUID、PARTUUID、起始扇区和长度。本机 p3 起始 788480，长度 121436127 个 512 B 扇区。核对 `/proc/self/mountinfo`、swap、holders 和打开的设备描述符，确保 p3 离线。p1 挂 `/boot/efi`，p2 挂 `/mnt/onie-boot`。确认带外 SSH 的主机公钥，临时访问材料只进 RAM。ONIE 与原厂系统可能拿到不同 DHCP 地址。
5. 从已验证的归档读取主镜像的 `fs.squashfs`，用 `unsquashfs -cat` 单独取 `/bin/tar`、ARM64 loader 和 `readelf -d` 列出的递归依赖，按 SONAME 放在独立 RAM 目录。以下记 `gtar` 为使用该 loader 和 `--library-path` 运行的原厂 GNU tar 1.29。**先在 RAM 中的 ext4 loop 文件系统往返测试**多级目录、`trusted.overlay.opaque`、字符设备 `0:0`、数字属主、硬链接和带真实空洞的文件。普通 tmpfs 不支持本次所需的 trusted 属性；Ubuntu GNU tar 1.35 在此 Rescue 上能解顶层，但嵌套路径报 `Function not implemented`。

**为什么临时带 GNU tar？** 从本机出厂 ONIE initrd 核实，`/bin/tar` 链接到 BusyBox 1.25.1，内置帮助没有 `--xattrs` 或 `--sparse`。普通解包成功并不保证恢复 Docker 的 OverlayFS 语义：例如 `trusted.overlay.opaque` 决定上层目录是否遮住下层内容。完整恢复还必须保留 `trusted.overlay.origin`、`trusted.overlay.impure` 和白化节点。原厂 1.29 及其库来自同一备份，只在 Rescue 内存中运行，不替换 ONIE 的 tar，不需要发布另一个包。这是还原已展开的 NOS 文件树的要求，不是给常规 SONiC ONIE 安装器增加依赖。

## 4. 恢复、验证与切换引导

下面是分段操作，不是可连续粘贴的刷机脚本。**任一步出错，留在 Rescue 处理，不切换 GRUB，不启动未验收的 p3。**

1. 确认机外原件和工具均不依赖 p3，重查第 3 节。只有本次相同布局才在原 `/dev/mmcblk0p3` 上重建 ext4；不删除分区，不改 GPT。用 `mkfs.ext4` 指定 `-L SONiC-OS -U <备份中原文件系统UUID> -b 4096 -I 256 -E nodiscard`，对齐 `tune2fs -l` 原特性，不能用 PARTUUID 代替 UUID。核对块数 15179515，确认没有额外的 `orphan_file`、`metadata_csum_seed` 等未经旧内核验证的特性。挂载到新建空目录 `/mnt/factory`，选项 `rw,nodev,nosuid,noexec,noatime`。
2. 本次经已校验主机公钥的 SSH 将机外 tar 压缩传输，在 p3 暂存为不与归档冲突的 `.restore-30dec.tar`。确保同时容纳归档、解包数据和余量。比较原始字节数与 SHA-256 后才用 root 解包。在 Rescue 中明确指定工具目录；**不**进入或执行还原树中的程序。

```sh
d=/tmp/restore/factory
gtar() { "$d/ld-linux-aarch64.so.1" --library-path "$d" "$d/tar" "$@"; }
gtar --xattrs --xattrs-include='*' --same-owner --numeric-owner --same-permissions --sparse \
    -C /mnt/factory -xf /mnt/factory/.restore-30dec.tar
sync
gtar --xattrs --xattrs-include='*' --numeric-owner --sparse --compare \
    -C /mnt/factory -f /mnt/factory/.restore-30dec.tar
```

3. 检查退出码和 stderr。若新备份含 ACL，采集和还原两端都须验证 `--acls` 并在解包时启用。本次 Rescue 时钟从 1970 年开始，核实原因后只对时间戳提示使用 `--warning=no-timestamp`，不忽略其他警告。比较路径集合（含原有 `lost+found`，排除本次暂存文件），逐项核对引导文件、配置、容器白化节点、稀疏文件和链接。可按原归档生成 NUL 分隔的特殊路径及硬链接目标清单，用 `gtar --no-recursion --null -T` 连同 `--xattrs --xattrs-include='*' --numeric-owner --sparse` 回传这些条目，比较类型、属主、模式、内容和属性值，不能只计数。
4. 仅删除本次创建且已核实的暂存文件。`sync`，离开并卸载 p3，执行 `e2fsck -fn /dev/mmcblk0p3`；要求返回 0。用 `grub-fstest` 从机外 ESP 镜像导出 `/grub/grub.cfg` 和 `/grub/grubenv`，检查默认项、两个 `root=UUID=` 和所有 `loop=` 路径。复核 ESP 挂载源及原有目标，在同目录用新名称写入、`cmp`、再替换这两个文件，`sync` 后回读复核。不要把带 dirty bit 的 ESP 原始镜像整体写回。
5. 默认启动两次，串口只记录，不选菜单。用备份里的 SSH **公钥**验证主机，确认新 boot ID、实际根镜像、内核、容器、端口、EEPROM、风扇、电源和温度。确认临时 Rescue 访问材料不持久化。保留私有验收记录。不要把恢复成功视为刷下一镜像的授权。

## 5. 2026-12-30 验收基线

**实测通过：同机恢复与连续两次默认启动。** 两次串口都记录到原厂默认项，boot ID 不同。第二次从发起重启到登录提示约 97 秒，容器全部就绪还需等待。两轮系统和硬件检查都与下列基线一致。第二轮三只风扇分别为 3660、3480、3780 RPM，温度读数 21 °C。`STATE_DB` 没有 `PSU_INFO` 条目，电源结论来自厂商 `psushow -s`。串口和管理口 SSH 均恢复，未安装新 SONiC 镜像。

- 两份 `image-V5.2R018P02-20261117.222917`、`image-0-V5.2R018P02-20261117.222917`。默认第一份，内核 `5.10.34-103`，`mrvllibsai 1.6.3`。83,711 个路径无增减，GNU tar 全量比对、34 项引导及配置哈希、离线 `e2fsck` 均通过。2,457 个特殊及关联条目匹配，包括 2,073 个白化节点、459 个扩展属性、14 个硬链接和 2 个稀疏文件。
- 运行态要求 `systemctl is-system-running` 为 `running`，无失败单元。十个容器为 `bgp`、`database`、`dhcp_relay`、`lldp`、`pmon`、`proxy`、`slad`、`swss`、`syncd`、`teamd`。`eth0` DHCP 和 SSH 可用，设备型号、序列号和基础 MAC 与备份一致。记录串口默认引导和两个不同的 boot ID，不把尚在初始化的登录提示当成服务就绪。
- `CONFIG_DB` 和 `APPL_DB` 各 52 个前面板口，48×1G + 4×25G；ASIC 和计数器映射中 53 个口包括 CPU。`fanshow` 三只风扇、`psushow -s` 一只电源应为 OK。本次前面板断线，未测转发。其他板型、掉电冷启动、SPI 或 ONIE 损坏后的恢复均未覆盖。

## 6. 已装 GRUB 2.14、p3 缩为 32 GiB 时的同机恢复

**同一台 48GT 于 2026-12-30 实测通过。** 这是第 3–5 节的另一条路径，不是通用分区修复步骤。原厂 GRUB 从 p1 读菜单，测试版 GRUB 2.14 按内嵌 UUID 从 p3 读菜单。原厂 EFI 程序、p1 菜单和恢复后的 p3 文件系统必须配套。

1. 正常 GRUB 的 `$prefix` 此时位于 `(hd0,gpt3)/grub`。按第 3 节手动进 Rescue，机外保存当前完整 SPI、EFI 程序、p1/p2 文件清单、盘头 1 MiB、末 33 个扇区和 `sgdisk` 备份。对照同机原件，要求磁盘 GUID、MBR、p1、p2 和其余分区项不变。只有 p3 的 GUID 和末扇区不同，起点均为 788480。若还有其他差异，停止并核实。本次 p3 的旧测试系统不保留；这些记录不是旧 p3 的完整备份。
2. p2 有 262 个文件与出厂备份相同。另两个文件的已知差异是 GRUB 菜单以 EFI 控制台替代串口初始化、增加 `quiet`，以及 `grubenv` 中的 `onie_nos_mode=yes`。核对完整差异而不是忽略这两个文件；本轮恢复和重装前后 264 个文件保持一致。p1 上原有的额外测试文件未删除。
3. **先在 Rescue 内存里做两项演练。** 小型 ext4 loop 明确用 `-b 4096 -I 256`，本机默认 128 字节 inode 丢失亚秒时间戳，GNU tar 比较报 `Mod time differs`。另一张 RAM 稀疏盘按 eMMC 实际容量创建，复制当前头 34 和尾 33 个扇区。只重建第 3 项，保持类型 `8300` 和名称 `SONiC-OS`，用备份中的 PARTUUID；在这台 122224640 扇区的机器上，末扇区从 67897343 改回 122224606。要求 `sgdisk -v` 通过，主副 GPT、CRC 和预计盘头均与对应原件一致。
4. 复核 p3 离线和授权后，实盘只做同一项修改。用 GNU `/usr/sbin/partprobe` 刷新，核对主副表、首 MiB 和内核实际长度 121436127 个扇区。本机模拟中 BusyBox 版本曾因挂载的 p1/p2 返回忙；内核长度不符时不格式化，不重复写 GPT。此后按第 4 节重建 ext4，恢复的是**文件系统 UUID**，不是 PARTUUID。
5. 本次 83,711 个路径（含 21 个 FIFO）、特殊元数据、34 项哈希、全量比较和离线检查均通过。p1 原厂菜单与环境文件已经匹配，因此**不覆盖菜单**，只在核对现有程序、原厂目标与 SPI 后，以临时文件、比对、同目录替换和回读的方式恢复 `EFI/SONiC-OS/grubaa64.efi`。两次默认进入 AsterNOS，boot ID 不同；每次均有 10 个容器、0 个失败单元，端口表、设备身份、风扇、电源和 SPI 校验通过。随后从原厂 GRUB 再进 Rescue 时 `$prefix` 已回到 p1。

# CX204Y 原装固件的启动流程

以实测的 CX204Y-48GT 为例，设备出厂运行 AsterNOS V5.2R018P02，内核版本为 `5.10.34-103`。下面的路径和版本来自该机的 SPI、分区和启动配置备份。

```text
上电 → SoC BootROM → SPI NOR 中的板级固件 → 厂商 U-Boot 2018.03
     → eMMC 上的 GRUB 2.04 → Linux EFI stub → Linux 内核
     → initramfs 挂载 AsterNOS 根文件系统 → 系统服务与登录
```

## 从上电到 GRUB 菜单

1. **BootROM 从 SPI NOR 启动板级固件。** SoC 内置的 BootROM 负责启动第一段外部固件。该机的 SPI 固件包含 Marvell 的 Trusted Firmware-A、DDR 初始化代码（`mv_ddr`）和 U-Boot。初始化 DRAM 后，固件把控制权交给 U-Boot `2018.03-3.0.0`。
2. **U-Boot 找到磁盘上的 GRUB。** SPI 中保存的环境变量设定 `bootcmd=run bootefi`。这段启动脚本用 `fatload` 把 eMMC 第一个分区上的 `EFI/SONiC-OS/grubaa64.efi` 读入 RAM，再用 U-Boot 的 `bootefi` 命令运行它。第一个分区是 EFI 系统分区（ESP），存放 EFI 可执行文件和 GRUB 配置。U-Boot 在这里也充当 EFI 固件，为 GRUB 和内核的 EFI 入口提供启动服务。
3. **GRUB 选定要启动的镜像。** 原装 GRUB 2.04 读取 ESP 的 `/grub/grub.cfg`，根据菜单选择 eMMC 第三个分区上的 `image-*` 目录。配置把镜像选择放在磁盘上，安装新版本或选择已有版本时，GRUB 仍从同一个 EFI 入口启动。

原装机的 `efibootmgr` 没有列出 `BootOrder`。实际选中的 EFI 文件由 SPI 中保存的 U-Boot 环境指定。ESP 同时有标准回退路径 `/EFI/BOOT/BOOTAA64.EFI`，其实测内容与 ONIE 的 GRUB 文件相同。因此，判断默认会进 AsterNOS 还是 ONIE，要先看 `bootcmd` 指向的文件，再看该 GRUB 的菜单默认项。

## GRUB 给 Linux 准备什么

| GRUB 菜单项 | 原装镜像中的例子 | 启动时的用途 |
| --- | --- | --- |
| `devicetree` | `boot/ac5x-204.dtb` | 描述 CX204Y 的板载硬件及其连接方式，供 Linux 枚举设备并加载驱动 |
| `linux` | `boot/vmlinuz-5.10.34-103` | 加载内核，并传入 `root=UUID=…`、`loop=/image-…/fs.squashfs` 等启动参数 |
| `initrd` | `boot/initrd.img-5.10.34-103` | 提供 Linux 启动后的早期用户空间，定位 eMMC 上的镜像、挂载其中的 SquashFS 根文件系统并切换过去 |

GRUB 加载这些文件后进入 Linux 自带的 **EFI stub**。它整理交给内核的设备树，获取 EFI 内存映射以识别可用和保留的内存范围，然后调用 `ExitBootServices` 结束固件的启动服务。Linux 本体随后接管机器，运行 initramfs 中的早期用户空间。切换到 AsterNOS 的根文件系统后，系统启动服务并提供登录。

## ONIE 从哪里进入

原装 GRUB 菜单包含 `ONIE INSTALL`。选择该项时，GRUB 链式加载同一 ESP 上的 `/EFI/onie/grubaa64.efi`，进入 eMMC 第二个分区上的 ONIE 环境。ONIE 自带内核和 initramfs，负责运行网络操作系统安装器。日常启动选择 AsterNOS 菜单项，由原装 GRUB 直接加载第三个分区中的 AsterNOS 镜像。

## 原装 AsterNOS 5.2 与厂商 6.1

以上路径来自出厂的 AsterNOS 5.2 真机。另行检查的 AsterNOS V6.1R006P002 安装包也沿用 EFI/GRUB，安装器用 `grub-install --no-nvram` 写 ESP，再写 U-Boot 环境指向该文件。两个版本的 Linux EFI stub 行为有差异，6.1 的三处兼容处理见内核篇。 [PPA 内核修改说明](2026-12-11-cx204y-ppa-kernel-rationale-zh.md)

## 同一条启动链上的两处兼容问题

在 Ubuntu SONiC 上，继续沿用出厂 U-Boot 和 EFI/GRUB 的启动方式。GRUB 2.14 的兼容问题发生在 `bootefi` 启动 GRUB 后、菜单出现前。Linux 7.0 的兼容问题发生在 GRUB 读入文件后、EFI stub 交接时。CX204Y-48GT 真机已用 PPA GRUB 2.14 和 PPA Linux 7.0 的原始 PE/zboot 镜像跑通这条链，到达 SONiC 登录。 [PPA GRUB 修改说明](2026-12-11-cx204y-ppa-grub-rationale-zh.md) · [PPA 内核修改说明](2026-12-11-cx204y-ppa-kernel-rationale-zh.md)

Linux 接管后，还要通过自己的驱动读取 eMMC、探测 I²C 设备，并由 SAI 初始化交换芯片和端口。 [eMMC 与 I²C 板级适配](2026-12-11-cx204y-emmc-i2c-bringup-zh.md) · [官方 Marvell SAI 适配](2026-12-11-cx204y-official-marvell-sai-zh.md)

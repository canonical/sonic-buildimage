# CX204Y 为什么需要 PPA 内核

**已在 CX204Y-48GT 真机跑通：厂商 U-Boot 2018.03 → PPA GRUB 2.14 → PPA Linux 7.0（原始 PE/zboot 镜像）→ SONiC 登录。**

原版 Ubuntu Resolute `linux-sonic` 7.0 在接管机器时遇到三处旧固件兼容问题。我们在 Ubuntu 内核源码包里加补丁，通过 `ppa:tor-networking-team/nos` 交付，让 CX204Y 继续沿用厂商的 EFI/GRUB 启动方式。 [CX204Y 构建接入](https://github.com/canonical/sonic-buildimage/commit/7998d03a5b) · [原装启动流程](2026-12-11-cx204y-factory-boot-flow-zh.md)

## 为什么要改 EFI stub

| 固件行为 | 对 Linux 7.0 的影响 | 内核补丁 |
| --- | --- | --- |
| `CopyMem` 对重叠区域仍做正向拷贝 | stub 修改设备树时会向后移动重叠数据，固件拷贝会破坏设备树结构 | arm64 stub 的 `memcpy` 走内核自带、支持重叠的拷贝实现 |
| EFI 配置表只有两个槽位 | FDT 和内存保留表可占满槽位，注册 `LINUX_EFI_BOOT_MEMMAP_GUID` 会因资源不足中止 | arm64 跳过注册内核本体无需消费的 boot memory map 配置表，仍获取退出启动服务所需的内存映射 |
| `GetMemoryMap` 在缓冲区不足时没有回填描述符大小 | stub 算不出应预留多少空间，第二次获取内存映射仍可能返回 `EFI_BUFFER_TOO_SMALL` | 首次调用前以 `sizeof(efi_memory_desc_t)` 初始化描述符大小 |

出厂 AsterNOS 5.2 的 Linux 5.10 早于触发这些问题的上游 EFI stub 改动。厂商 AsterNOS 6.1 则已带三项对应的兼容处理，反汇编逐项吻合。CX204Y 的平台启动参数还加了 `efi=noruntime`，避免 Linux 接管后再调用指向启动期内存的固件 EFI 运行时服务。这个参数在 CX204Y 的 `installer.conf` 中配置，因此其他 arm64 平台可继续使用各自的运行时设置。 [板级改动与实测](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-zh.md)

## 为什么保留现有启动链

- **让 U-Boot 用 `booti` 直接启动 Linux。** 调试期已用 U-Boot 的 `booti` 在 48GT 上启动 A/B 镜像。U-Boot 直接把内核、设备树和 initramfs 交给 Linux，绕开 EFI stub 的固件交接，因此这条路线也能用于区分引导问题与驱动、数据面问题。这样需要为 CX204Y 改用 U-Boot 的启动配置和 SONiC 安装后端，重新验证版本切换和回退。厂商 AsterNOS 6.1 已经用三处同类补丁跑通了现有 EFI/GRUB 路径，所以我们把变更放在内核交接处。
- **用 `bootm` 启动 FIT 镜像。** FIT 可以把内核、设备树和 initramfs 放进同一个封装。检查这台 CX204Y 的 SPI 固件时，只发现旧式 U-Boot 镜像格式支持，未发现 FIT 支持。这条路径依赖先换固件。
- **更新 U-Boot，或让旧版加载新版。** 更新固件可以从源头修复 EFI 行为。直接刷写涉及包含板级 DDR 初始化的 SPI 固件，需要先具备可验证的恢复手段。链式加载可以避开刷写，但上游 RD-AC5X 支持仍需补齐并验证 CX204Y 的 eMMC、DMA 和复位行为，也会增加一个要维护的启动组件。
- **只调整内核文件格式。** 将 zboot 转成 gzip 压缩的普通 arm64 `Image`，可以让 GRUB 2.04 读入内核。启动仍经过内核的 EFI stub，固件交接还需要这三处补丁。 [GRUB 与文件格式](2026-12-11-cx204y-ppa-grub-rationale-zh.md)

## 为什么用 PPA 交付

`linux-sonic 7.0.0-1002.2+cx204y1` 以 Ubuntu kernel team 的 `7.0.0-1002.2` 源码包为基础，沿用 Debian 打包流程，由 Launchpad 构建内核、模块和头文件。`+cx204y1` 标明补丁版本，内核 ABI 仍为 `7.0.0-1002-sonic`。产物核对确认了补丁已编入 EFI stub，修补前后的 `vmlinux.symvers` 一致，CX204Y 两个外置模块的 96 个导入符号 CRC 也全部匹配。SONiC 构建固定 arm64 的包版本与 PPA 下载地址，继续消费预编译 `.deb`，可追溯到 Launchpad 的源码和构建记录。 [Launchpad 内核源码包](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+packages?field.name_filter=linux-sonic)

## 验证范围

联合验证使用的是 `linux-image-7.0.0-1002-sonic 7.0.0-1002.2+cx204y1` 包中的原始 PE/zboot `vmlinuz`，以及已安装镜像的 DTB、initramfs 和根文件系统。串口仍记录了 memreserve 配置表安装失败和 `CreateEventEx` 不受支持，随后正常进入 Linux。启动后确认管理口、SSH 和主要容器可用。单独验证内核补丁时，带三处源码补丁的内核也曾通过厂商 GRUB 2.04 两次启动到登录。当安装环境使用 GRUB 2.04 时，构建会把内核转换成 gzip 压缩的普通 arm64 `Image`；真机联合验证已确认 PPA GRUB 2.14 可以直接加载原始 PE/zboot 文件。 [内核构建记录](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+build/34092390) · [GRUB 与安装链说明](2026-12-11-cx204y-ppa-grub-rationale-zh.md)

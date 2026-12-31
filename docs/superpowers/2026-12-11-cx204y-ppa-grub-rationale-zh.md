# CX204Y 为什么需要 PPA GRUB

**已在 CX204Y-48GT 真机跑通：厂商 U-Boot 2018.03 → PPA GRUB 2.14 → PPA Linux 7.0（原始 PE/zboot 镜像）→ SONiC 登录。**

Ubuntu Resolute 原版 GRUB 2.14 的完整 EFI 镜像会在 U-Boot `bootefi` 启动时、显示菜单前崩溃。我们给 GRUB 的 EFI 网络启动探测加了两处空指针检查，通过 `ppa:tor-networking-team/nos` 交付修好的 arm64 模块。 [GRUB 构建接入](https://github.com/canonical/sonic-buildimage/commit/15c16b6d82) · [原装启动流程](2026-12-11-cx204y-factory-boot-flow-zh.md)

## 为什么要改 GRUB

`bootefi` 从内存启动 EFI 应用时，GRUB 可能无法从已加载镜像的设备句柄取得 EFI Device Path。`grub-core/net/efi/net.c` 中的 `grub_efi_net_boot_from_https()` 和 `grub_efi_net_boot_from_opa()` 都会直接读取返回的路径。路径为空时，`net.mod` 在启动期间解引用空指针，设备随即复位。两处检查都在路径缺失时返回 0，让 GRUB 跳过相应的 EFI 网络启动探测，继续从磁盘读取配置和内核。QEMU 对照中，单独加入这两处检查后，完整镜像能显示菜单，并读入内核与 initramfs。 [补丁说明](https://github.com/canonical/sonic-buildimage/commit/15c16b6d82)

厂商安装环境的 GRUB 2.04 可以启动 gzip 压缩的普通 arm64 `Image`，却会拒绝 Ubuntu 内核包提供的 EFI zboot 镜像。修补后的 GRUB 2.14 可识别 PE 格式，由 EFI 加载器启动整个 zboot 镜像，解压由 zboot 自身完成。内核随后仍要通过自己的 EFI stub 与旧 U-Boot 交接，因此同一条启动链还需要独立的内核补丁。 [PPA 内核修改说明](2026-12-11-cx204y-ppa-kernel-rationale-zh.md)

启动方式相同的 QEMU 对照还试了提前初始化 EFI 网卡。仅加这一步，完整镜像仍在 `net.mod` 的同一位置崩溃。仅加设备路径检查，完整镜像就能进入菜单。这解释了两种崩溃为什么要分开看：提前启动网卡对精简镜像的固件故障有帮助，完整镜像还需要处理缺失的设备路径。

## 为什么选择修补完整的 GRUB 2.14

- **继续用 GRUB 2.04，构建时转换内核格式。** 这是当前安装链仍可用的兼容路径。它要求先从 Ubuntu 的 zboot `vmlinuz` 解出普通 arm64 `Image`，再用 gzip 打包。若希望直接用 Ubuntu 内核包里的 PE/zboot 文件，GRUB 2.04 的加载路径无法满足这一点。
- **在 PPA 内核里关掉 `CONFIG_EFI_ZBOOT`。** 本地试编确认了这种做法能生成 GRUB 2.04 可用的 `Image.gz`。发布还需要调整 Ubuntu 内核打包规则，并让下游适配新格式。这会把旧 GRUB 的加载要求转成内核包的交付约束。真机已经用 GRUB 2.14 启动原样的 PE/zboot 内核，因此可以保留现有 PPA 内核的格式。
- **改用不带 EFI 网络初始化的精简 GRUB 镜像。** 精简镜像在真机上能到救援提示符，但随后触发了 U-Boot 的另一处故障。固件的 EFI 网络定时器尝试从尚未初始化的网卡接收数据。完整 GRUB 保留 EFI 网卡初始化，只加两处设备路径检查的完整镜像已经通过真机手动启动验证。
- **绕开 GRUB，直接用 U-Boot 启动。** 这可以省去 GRUB，但需要重新接入 SONiC 的安装、镜像选择和回退流程。 [直接引导与固件升级的取舍](2026-12-11-cx204y-ppa-kernel-rationale-zh.md#为什么保留现有启动链)

## 为什么发布 `grub2-unsigned`

Ubuntu 把 GRUB 拆成两个源码包。SONiC 用来生成 arm64 EFI 镜像的模块（包括 `net.mod`）随 `grub-efi-arm64-bin` 交付，来源是 `grub2-unsigned`。因此 PPA 从 Ubuntu 的 `grub2-unsigned 2.14-2ubuntu1` 构建 `2.14-2ubuntu1+cx204y1`，加入启动修复以及在当前 Resolute 工具链上重建所需的四个 Ubuntu C23 兼容补丁。SONiC 通过 `rules/grub2.mk` 为 arm64 固定该版本和下载地址，通用工具包和 amd64 的 GRUB 依然来自 Ubuntu 归档。 [arm64 包构建记录](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+build/34106230) · [SONiC 包选择规则](https://github.com/canonical/sonic-buildimage/blob/15c16b6d82/rules/grub2.mk)

PPA 也构建过带同一修复的 `grub2 2.14-2ubuntu2.1+cx204y1`。该源码包的 arm64 打包规则排除 `grub-efi-arm64-bin`，所以构建成功后仍没有 SONiC 需要的 `net.mod`。实际交付使用 `grub2-unsigned` 的产物。 [另一源码包的 arm64 构建](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+build/34103010)

## 真机启动验证

使用 `grub-efi-arm64-bin 2.14-2ubuntu1+cx204y1` 的模块生成完整 EFI 镜像。厂商 U-Boot 用 `fatload` 从 eMMC 的 EFI 系统分区读取测试文件，再执行 `bootefi`。GRUB 显示菜单，从 `linux-image-7.0.0-1002-sonic 7.0.0-1002.2+cx204y1` 加载原始 PE/zboot `vmlinuz`，并配合已安装镜像的 DTB、initramfs 和根文件系统启动 SONiC。登录后确认管理口、SSH 和主要容器可用。 [GRUB 构建记录](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+build/34106230) · [内核构建记录](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+build/34092390)

## 安装器接入状态

分支构建把修好的 `grub-efi-arm64-bin` 放进镜像的 `/platform/grub/`。CX204Y 的安装器仍调用安装环境里的 `grub-install` 生成 EFI 系统分区上的 `grubaa64.efi`。要让默认启动实际使用 PPA GRUB，安装器还需要使用镜像携带的模块生成并安装该 EFI 文件，再验证从安装到默认开机的完整流程。 [CX204Y 安装器实现](https://github.com/canonical/sonic-buildimage/blob/15c16b6d82/platform/marvell-prestera/platform_arm64.conf)

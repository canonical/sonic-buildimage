# CX204Y 板级适配：eMMC 读零与 I²C 热重启挂死

GRUB 把内核和 initramfs 读进内存后，Linux 仍要用自己的驱动访问 eMMC，并探测板上的 I²C 设备。CX204Y-48GT 首次运行 Resolute 时，这两步分别遇到了 eMMC 读出全零、I²C 卡住后整机无响应的问题。两项修复都落在 CX204Y 的板级设备树。 [原装启动流程](2026-12-11-cx204y-factory-boot-flow-zh.md) · [板级提交](https://github.com/canonical/sonic-buildimage/commit/935a8a6a5a)

## eMMC：为什么 GRUB 能读，Linux 却读出全零

GRUB 在固件阶段已读入启动文件。Linux 接管后则由 Xenon SDHCI 驱动重新访问 eMMC，initramfs 要靠这条路径找到并挂载 SONiC 的 SquashFS 根文件系统。Linux 下 eMMC 容量显示为 0 B，块读取也返回全零，因此追查从内核驱动和 DMA 路径开始。

1. 在 4 GB 的 CX204Y 上，AC5X 的 Xenon 驱动关闭 ADMA，改用 64 KiB 的 DMA 中转缓冲区。SWIOTLB 为这条路径提供可供设备访问的内存，读完后还要把数据拷回驱动缓冲区。
2. 建立 SWIOTLB 映射时，内核清除 `dma_skip_sync`，使后续同步能够执行回拷。驱动稍后才调用 `dma_set_mask_and_coherent()`。由于设备树里的 eMMC DMA 节点带 `dma-coherent`，这次调用重新设置了 `dma_skip_sync`。
3. 后续同步直接跳过，设备读回的数据留在中转区，驱动看到的缓冲区仍然是零。把内存限制到 2 GB 以下的对照试验中，控制器走 ADMA，保留 `dma-coherent` 也能正确读取。该对照把问题缩小到中转路径及 DMA 掩码的设置时机。 [eMMC 对照与根因](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-zh.md#45-设备树emmc-dma-节点)

真机还做了两组模块对照。保留 `dma-coherent`，只去掉驱动中滞后的 DMA 掩码调用，容量恢复到约 58.3 GiB，读取结果的 CRC 与正常基线一致。用相同流程重编但保留原调用，仍是 0 B，DMA 同步事件仍为零。这个对照直接验证了调用时机的影响。另一个 `<2 GB` 的 ADMA 对照只验证了这条路径上的读取。厂商 6.1 较早，缺少后来 arm64 DMA 窗口与 `dma_skip_sync` 这两项变化，因此即便 eMMC 设备树相同，也不会触发这里的组合故障。 [eMMC 验证记录](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-zh.md)

板级 DTS 用 `/delete-property/ dma-coherent` 让该设备保留 DMA 同步，同时保留描述设备寻址范围的 `dma-ranges`。限制内存适用于验证机制，但会损失可用内存。更通用的修复需要调整 Xenon 驱动设置 DMA 掩码与建立映射的顺序，本次交付采用了已在真机验证的板级改法。 [板级提交](https://github.com/canonical/sonic-buildimage/commit/935a8a6a5a)

## I²C：先让系统活下来，再让总线恢复

热复位可以在一笔 I²C 事务中途发生，板上的复用器和下游设备仍然带电。若通道保持接通，下游设备可能继续拉低总线，新内核发不出下一次传输。原设备树下，驱动报 `I2C bus locked` 后复位控制器，在总线桥路径上卡死。串口也失去响应，现场只能断电。绕过总线桥后，整机能继续运行，但调试又发现 `i2c-1` 的恢复时钟没能到达物理引脚。 [I²C 故障与对照](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-zh.md#48-i2c总线卡住不死机并且能恢复)

| 板级改动 | 解决什么 | 48GT 实测 |
| --- | --- | --- |
| 两个控制器使用 `marvell,mv78230-a0-i2c` | 避开驱动的 offload bridge 路径，使控制器超时后的复位可以继续 | 一轮约 1,900 秒的观察记录到 548 次总线卡住，机器仍能响应串口命令并正常重启 |
| `i2c1_gpio` 的恢复 pinmux 设为 `gpio` | 让驱动发出的恢复时钟真正到达 `i2c-1` 的引脚 | 两次事件后总线均恢复，一次发生在开机第 8 秒，系统仍启动到登录 |
| 两颗复用器加 `i2c-mux-idle-disconnect` | 空闲时断开下游通道，缩短热复位遇到从设备仍挂在总线上的窗口 | 沿用原装 AsterNOS 5.2 的行为，尚无单独的故障率对照 |

这里有两个恢复层次。GPIO 时钟能让总线重新传输，但如果故障刚好撞上 `pca954x` 的首次探测，驱动仍可能放弃这次探测。实测中机器能继续启动，不过相关子总线和光模块 EEPROM 要等复用器重新绑定后才可用。该 DTS 由 48GT 和 24GT 共用，上述对照是在 48GT 上完成的。 [板级提交](https://github.com/canonical/sonic-buildimage/commit/935a8a6a5a)

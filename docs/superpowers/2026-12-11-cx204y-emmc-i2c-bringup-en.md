# CX204Y board bring-up: eMMC zero reads and I²C hangs after warm reset

After GRUB reads the kernel and initramfs into memory, Linux must use its own drivers to access eMMC and probe the board's I²C devices. On the CX204Y-48GT running Resolute, eMMC reads returned zeros and a stuck I²C bus could hang the entire system. Both fixes are in the CX204Y board device tree. [Factory boot flow](2026-12-11-cx204y-factory-boot-flow-en.md) · [Board device tree commit](https://github.com/canonical/sonic-buildimage/commit/935a8a6a5a)

## Why GRUB could read eMMC while Linux saw zeros

GRUB had already loaded the boot files using firmware services. After the handoff, the initramfs relies on Linux's Xenon SDHCI driver to find and mount the SONiC SquashFS root filesystem. Under Linux, the eMMC reported a capacity of 0 B and block reads returned zeros, leading the investigation to the driver and its DMA path.

1. On the 4 GB CX204Y, the AC5X Xenon driver disables ADMA and uses a 64 KiB DMA bounce buffer. SWIOTLB provides memory the device can access. After a read, the data must be copied back to the driver's buffer.
2. The SWIOTLB mapping clears `dma_skip_sync` so synchronization can copy data back. The driver calls `dma_set_mask_and_coherent()` later. With `dma-coherent` on the eMMC DMA node, that call sets `dma_skip_sync` again.
3. Subsequent synchronization is skipped. The data stays in the bounce buffer and the driver's buffer still contains zeros. In a comparison run with memory limited below 2 GB, the controller used ADMA and reads succeeded with `dma-coherent` present. That isolated the failure to the bounce path and the timing of the DMA mask setup. [eMMC comparison and root cause](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-en.md)

Two module comparisons on hardware tested the timing directly. With `dma-coherent` present and the late DMA mask call removed, the device reported about 58.3 GiB and read CRCs matched the working baseline. Rebuilding the module the same way with the original call intact still yielded 0 B and zero DMA synchronization events. The separate `<2 GB` ADMA comparison covered reads on that path. The vendor's older 6.1 kernel predates both the later arm64 DMA window behavior and `dma_skip_sync`, so the same eMMC device tree does not trigger this combination of failures there. [eMMC validation record](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-en.md)

The board DTS uses `/delete-property/ dma-coherent` to keep DMA synchronization enabled and retains `dma-ranges`, which describes the device's addressing range. Limiting memory helped isolate the mechanism at the cost of usable RAM. A general fix would change the order in which the Xenon driver sets the DMA mask and creates mappings. The board change is the one validated on this hardware and used in the build. [Board device tree commit](https://github.com/canonical/sonic-buildimage/commit/935a8a6a5a)

## I²C: keeping the system alive and recovering the bus

A warm reset can interrupt an I²C transaction while the board's multiplexers and downstream devices remain powered. If a multiplexer channel stays connected, a downstream device can hold the bus low and prevent the new kernel from starting the next transfer. With the original device tree, the driver logged `I2C bus locked` and hung in the offload bridge path while resetting the controller. The serial console went silent and recovery required a power cycle. Bypassing the bridge kept the system running and exposed a second issue: `i2c-1` recovery clocks never reached the pins. [I²C failure and comparison tests](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-en.md)

| Board change | What it addresses | 48GT hardware result |
| --- | --- | --- |
| Use `marvell,mv78230-a0-i2c` for both controllers | Bypasses the offload bridge so the controller reset can complete after a timeout | In roughly 1,900 seconds, the bus locked 548 times and the system still responded on the console and could reboot |
| Mux the `i2c1_gpio` recovery state to `gpio` | Delivers recovery clock pulses to the physical `i2c-1` pins | The bus recovered after two events. One occurred eight seconds into boot, and the device reached login |
| Add `i2c-mux-idle-disconnect` to both multiplexers | Disconnects downstream channels while idle, reducing the window in which a warm reset can leave a device connected mid-transfer | Matches factory AsterNOS 5.2 behavior. The change's effect on the event rate was not measured independently |

Bus recovery and device discovery happen at different points. GPIO clock pulses can restore the bus, but a lock during the initial `pca954x` probe can still make that probe fail. In the observed case, the system booted and the affected child buses and transceiver EEPROMs needed the multiplexer driver to be rebound. Both board variants share this DTS. The comparison tests above ran on the 48GT. [Board device tree commit](https://github.com/canonical/sonic-buildimage/commit/935a8a6a5a)

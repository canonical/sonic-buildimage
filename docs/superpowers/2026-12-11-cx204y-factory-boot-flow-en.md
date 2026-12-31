# How the CX204Y boots with its factory firmware

The CX204Y-48GT we inspected shipped with AsterNOS V5.2R018P02 and Linux `5.10.34-103`. The paths and versions below come from that unit's SPI, partition and boot configuration backups.

```text
Power-on → SoC BootROM → board firmware in SPI NOR → vendor U-Boot 2018.03
         → GRUB 2.04 on eMMC → Linux EFI stub → Linux kernel
         → initramfs mounts the AsterNOS root filesystem → services and login
```

## From power-on to the GRUB menu

1. **The BootROM starts the board firmware from SPI NOR.** The SoC's built-in BootROM starts the first stage of external firmware. On this unit, the SPI firmware contains Marvell's Trusted Firmware-A, DDR initialization code (`mv_ddr`) and U-Boot. After initializing DRAM, the firmware passes control to U-Boot `2018.03-3.0.0`.
2. **U-Boot finds GRUB on disk.** The environment saved in SPI sets `bootcmd=run bootefi`. This boot script uses `fatload` to read `EFI/SONiC-OS/grubaa64.efi` from the first eMMC partition into RAM, then runs it with the U-Boot `bootefi` command. The first partition is the EFI System Partition (ESP), which holds the EFI executables and GRUB configuration. U-Boot also acts as the EFI firmware, providing boot services for GRUB and the kernel's EFI entry point.
3. **GRUB selects an image.** The factory GRUB 2.04 reads `/grub/grub.cfg` from the ESP. Its menu selects an `image-*` directory on the third eMMC partition. Keeping image selection in the configuration on disk lets GRUB use the same EFI entry point when a new version is installed or an existing one is selected.

On the factory unit, `efibootmgr` listed no `BootOrder`. The saved U-Boot environment selects the EFI executable that actually runs. The ESP also contains `/EFI/BOOT/BOOTAA64.EFI` at the standard fallback path, with contents identical to the ONIE GRUB file. To determine whether the unit defaults to AsterNOS or ONIE, start with the file selected by `bootcmd`, then check that GRUB's default menu entry.

## What GRUB prepares for Linux

| GRUB menu command | Example from the factory image | Role at boot |
| --- | --- | --- |
| `devicetree` | `boot/ac5x-204.dtb` | Describes the CX204Y hardware and its connections so Linux can enumerate devices and load drivers |
| `linux` | `boot/vmlinuz-5.10.34-103` | Loads the kernel and passes boot arguments such as `root=UUID=…` and `loop=/image-…/fs.squashfs` |
| `initrd` | `boot/initrd.img-5.10.34-103` | Supplies early userspace to find the image on eMMC, mount its SquashFS root filesystem and switch to it |

After loading those files, GRUB enters the **EFI stub** built into Linux. The stub prepares the device tree, obtains the EFI memory map to identify usable and reserved ranges, and calls `ExitBootServices` to end firmware boot services. The main kernel takes over and runs early userspace from the initramfs. Once it switches to the AsterNOS root filesystem, the system starts services and presents a login prompt.

## How the system enters ONIE

The factory GRUB menu includes `ONIE INSTALL`. Selecting it causes GRUB to chainload `/EFI/onie/grubaa64.efi` from the same ESP and start ONIE from the second eMMC partition. ONIE has its own kernel and initramfs and runs network operating system installers. A normal boot selects an AsterNOS menu entry, and the factory GRUB loads that image from the third partition.

## Factory AsterNOS 5.2 and the vendor's 6.1 release

The path above comes from the unit running factory AsterNOS 5.2. The separately inspected AsterNOS V6.1R006P002 installer also uses EFI and GRUB. It runs `grub-install --no-nvram` to write the ESP, then updates the U-Boot environment to point to that file. The releases differ in their Linux EFI stubs. The kernel article covers the three compatibility changes in 6.1. [PPA kernel rationale](2026-12-11-cx204y-ppa-kernel-rationale-en.md)

## Two compatibility problems along the same boot chain

Ubuntu SONiC keeps the factory U-Boot and EFI/GRUB boot flow. The GRUB 2.14 compatibility problem occurs after `bootefi` starts GRUB and before the menu appears. The Linux 7.0 compatibility problems occur after GRUB loads the files, during the EFI stub handoff. The CX204Y-48GT booted through this chain to the SONiC login prompt with PPA GRUB 2.14 and the original PE/zboot image from PPA Linux 7.0. [PPA GRUB rationale](2026-12-11-cx204y-ppa-grub-rationale-en.md) · [PPA kernel rationale](2026-12-11-cx204y-ppa-kernel-rationale-en.md)

After the handoff, Linux uses its own drivers to read eMMC and probe I²C devices, and SAI initializes the switch ASIC and ports. [eMMC and I²C bring-up](2026-12-11-cx204y-emmc-i2c-bringup-en.md) · [Official Marvell SAI integration](2026-12-11-cx204y-official-marvell-sai-en.md)

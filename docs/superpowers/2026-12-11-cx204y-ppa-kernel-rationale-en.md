# Why the CX204Y needs a PPA kernel

**Verified on a CX204Y-48GT: vendor U-Boot 2018.03 → PPA GRUB 2.14 → PPA Linux 7.0 (original PE/zboot image) → SONiC login.**

Stock Ubuntu Resolute `linux-sonic` 7.0 encounters three compatibility problems while taking over from the old firmware. We patch the Ubuntu kernel source package and ship it through `ppa:tor-networking-team/nos` so the CX204Y can keep the vendor's EFI/GRUB boot flow. [CX204Y build integration](https://github.com/canonical/sonic-buildimage/commit/7998d03a5b) · [Factory boot flow](2026-12-11-cx204y-factory-boot-flow-en.md)

## Why the EFI stub needs changes

| Firmware behavior | Effect on Linux 7.0 | Kernel fix |
| --- | --- | --- |
| `CopyMem` copies forward even when the source and destination overlap | Moving overlapping data while editing the device tree corrupts its structure | Use the kernel's overlap-safe copy implementation for `memcpy` in the arm64 stub |
| The EFI configuration table has two slots | The FDT and memory reservation tables can fill both slots, so registering `LINUX_EFI_BOOT_MEMMAP_GUID` fails with an out-of-resources error | On arm64, skip registering the boot memory map configuration table, which the main kernel has no need to read. Still obtain the memory map required to exit boot services |
| `GetMemoryMap` leaves the descriptor size unset when the buffer is too small | The stub cannot calculate how much extra space to reserve, and the second call can still return `EFI_BUFFER_TOO_SMALL` | Initialize the descriptor size to `sizeof(efi_memory_desc_t)` before the first call |

The factory AsterNOS 5.2 kernel, Linux 5.10, predates the upstream EFI stub changes that trigger these failures. Disassembly of the vendor's AsterNOS 6.1 kernel shows three corresponding workarounds. The CX204Y also passes `efi=noruntime` so Linux avoids firmware EFI runtime services that still point into boot-time memory after the handoff. The CX204Y sets the parameter in its platform `installer.conf`, allowing other arm64 platforms to use their own runtime settings. [On-device findings and platform changes](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-en.md)

## Why we keep the existing boot chain

- **Boot Linux directly from U-Boot with `booti`.** During bring-up, U-Boot `booti` already booted the A/B images on the 48GT. Handing the kernel, device tree and initramfs directly to Linux bypassed the EFI stub handoff and let us distinguish bootloader problems from driver and dataplane issues. This would move the CX204Y to U-Boot boot configuration and the corresponding SONiC installer backend, with image selection and rollback to validate. The vendor's AsterNOS 6.1 already demonstrates that the existing EFI/GRUB path works with three equivalent fixes, so we patch the handoff in the kernel.
- **Boot a FIT image with `bootm`.** FIT packages the kernel, device tree and initramfs together. Inspection of this CX204Y's SPI firmware found support for legacy U-Boot images and no evidence of FIT support. This path would require different firmware.
- **Update U-Boot or chainload a newer version.** A firmware update could fix the EFI behavior at its source. Flashing the SPI firmware that contains board-specific DDR initialization requires a verified recovery method. Chainloading avoids reflashing, but the upstream RD-AC5X port would still need CX204Y work and validation for eMMC, DMA and reset, along with maintenance of a second bootloader.
- **Change only the kernel file format.** Converting zboot to a gzip-compressed plain arm64 `Image` lets GRUB 2.04 load the kernel. The kernel still enters through its EFI stub and needs the three handoff fixes. [GRUB and kernel file formats](2026-12-11-cx204y-ppa-grub-rationale-en.md)

## Why we ship it through a PPA

`linux-sonic 7.0.0-1002.2+cx204y1` starts from the Ubuntu kernel team's `7.0.0-1002.2` source package. Launchpad uses its existing Debian packaging to build the kernel, modules and headers. The `+cx204y1` suffix identifies the patched package, and the kernel ABI remains `7.0.0-1002-sonic`. Checks confirmed that the fixes were present in the built stub, `vmlinux.symvers` was identical before and after patching, and all 96 imported symbol CRCs matched for the two CX204Y out-of-tree modules. The SONiC build pins the arm64 package version and PPA download URL and continues to consume prebuilt `.deb` files with traceable Launchpad source and build records. [Launchpad source packages](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+packages?field.name_filter=linux-sonic)

## Validation scope

The combined test used the original PE/zboot `vmlinuz` from `linux-image-7.0.0-1002-sonic 7.0.0-1002.2+cx204y1` with the installed image's DTB, initramfs and root filesystem. The serial log still recorded a memreserve configuration table installation failure and an unsupported `CreateEventEx` call before Linux started. Management Ethernet, SSH and core containers were available after boot. An earlier test of the three kernel patches alone also reached login twice through the vendor's GRUB 2.04. The CX204Y installer build converts the kernel to a gzip-compressed plain arm64 `Image` for compatibility with GRUB 2.04. The combined hardware test confirmed that PPA GRUB 2.14 can load the original PE/zboot file directly. [Kernel build record](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+build/34092390) · [GRUB and the installation path](2026-12-11-cx204y-ppa-grub-rationale-en.md)

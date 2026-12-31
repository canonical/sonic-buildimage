# Why the CX204Y needs PPA GRUB

**Verified on a CX204Y-48GT: vendor U-Boot 2018.03 → PPA GRUB 2.14 → PPA Linux 7.0 (original PE/zboot image) → SONiC login.**

The full stock Ubuntu Resolute GRUB 2.14 EFI image crashes before displaying a menu when started by U-Boot's `bootefi`. We add two null checks to GRUB's EFI network boot detection and ship the corrected arm64 modules through `ppa:tor-networking-team/nos`. [GRUB build integration](https://github.com/canonical/sonic-buildimage/commit/15c16b6d82) · [Factory boot flow](2026-12-11-cx204y-factory-boot-flow-en.md)

## Why GRUB needs changes

When `bootefi` starts an EFI application from memory, GRUB may find no EFI Device Path for the loaded image's device handle. In `grub-core/net/efi/net.c`, both `grub_efi_net_boot_from_https()` and `grub_efi_net_boot_from_opa()` read the returned path directly. When the path is absent, `net.mod` dereferences a null pointer during startup and the device resets. Both checks return 0 when there is no path, so GRUB skips the corresponding EFI network boot probe and continues to load its configuration and kernel from disk. In the QEMU comparison, adding only those two checks let the full image display the menu and read the kernel and initramfs. [Patch rationale](https://github.com/canonical/sonic-buildimage/commit/15c16b6d82)

The vendor installation environment's GRUB 2.04 can boot a gzip-compressed plain arm64 `Image` but rejects the EFI zboot image shipped in the Ubuntu kernel package. Patched GRUB 2.14 recognizes the PE format and uses the EFI loader to start the full image. The zboot entry point decompresses the kernel. The kernel's EFI stub still has to complete its own handoff with the old U-Boot, so the same boot chain also needs the kernel patches. [PPA kernel rationale](2026-12-11-cx204y-ppa-kernel-rationale-en.md)

The QEMU comparison also tried early EFI NIC initialization with the same boot path. Adding only early NIC initialization left the full image crashing at the same point in `net.mod`. Adding only the device-path checks let the full image reach the menu. Early NIC initialization helps with the firmware fault seen in the minimal image. The full image still needs to handle the missing device path.

## Why we patch the full GRUB 2.14 image

- **Keep GRUB 2.04 and convert the kernel during image assembly.** This remains the compatibility path for the current installer. The build extracts a plain arm64 `Image` from Ubuntu's zboot `vmlinuz` and compresses it with gzip. The GRUB 2.04 loader cannot load the original PE/zboot file directly from the Ubuntu kernel package.
- **Disable `CONFIG_EFI_ZBOOT` in the PPA kernel.** A local build showed that this can produce an `Image.gz` GRUB 2.04 can load. Shipping it also requires changes to Ubuntu's kernel packaging and to downstream consumers of the new format. That would make the older GRUB's loading requirements a constraint on the kernel package. GRUB 2.14 has booted the original PE/zboot kernel on the hardware, so the PPA kernel can retain its current format.
- **Use a minimal GRUB image without EFI network initialization.** The minimal image reached the rescue prompt on hardware, then triggered a separate U-Boot fault. The firmware's EFI network timer attempted to receive packets from a NIC that had yet to be initialized. The full GRUB image retains EFI network initialization and has booted on hardware with just the two device-path checks.
- **Boot directly from U-Boot.** This removes the GRUB dependency and requires integrating SONiC installation, image selection and rollback with U-Boot. [Direct boot and firmware upgrade trade-offs](2026-12-11-cx204y-ppa-kernel-rationale-en.md#why-we-keep-the-existing-boot-chain)

## Why we publish `grub2-unsigned`

Ubuntu splits GRUB into two source packages. The modules SONiC needs to build the arm64 EFI image, including `net.mod`, ship in `grub-efi-arm64-bin`, which is built from `grub2-unsigned`. The PPA builds `2.14-2ubuntu1+cx204y1` from Ubuntu's `grub2-unsigned 2.14-2ubuntu1` with the boot fix and four Ubuntu C23 compatibility patches needed to rebuild with the current Resolute toolchain. SONiC pins that version and download URL on arm64 in `rules/grub2.mk`. The common tools and amd64 GRUB packages still come from the Ubuntu archive. [arm64 package build](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+build/34106230) · [SONiC package selection](https://github.com/canonical/sonic-buildimage/blob/15c16b6d82/rules/grub2.mk)

The PPA also built `grub2 2.14-2ubuntu2.1+cx204y1` with the same fix. That source package excludes `grub-efi-arm64-bin` from its arm64 build, so a successful build did not produce the `net.mod` SONiC needs. The shipped module comes from `grub2-unsigned`. [arm64 build of the other source package](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+build/34103010)

## Hardware boot validation

The test used a full EFI image built from the modules in `grub-efi-arm64-bin 2.14-2ubuntu1+cx204y1`. The vendor's U-Boot used `fatload` to read the test file from the eMMC's EFI System Partition, then ran `bootefi`. GRUB displayed its menu and started SONiC with the original PE/zboot `vmlinuz` from `linux-image-7.0.0-1002-sonic 7.0.0-1002.2+cx204y1` and the installed image's DTB, initramfs and root filesystem. Management Ethernet, SSH and core containers were available after login. [GRUB build record](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+build/34106230) · [Kernel build record](https://launchpad.net/~tor-networking-team/+archive/ubuntu/nos/+build/34092390)

## Installer integration status

The branch build bundles the patched `grub-efi-arm64-bin` under `/platform/grub/`. The CX204Y installer still calls the installation environment's `grub-install` to generate `grubaa64.efi` on the EFI System Partition. Using PPA GRUB for the default boot requires the installer to generate and install that EFI file using the bundled modules, followed by validation from installation through the default boot. [CX204Y installer implementation](https://github.com/canonical/sonic-buildimage/blob/15c16b6d82/platform/marvell-prestera/platform_arm64.conf)

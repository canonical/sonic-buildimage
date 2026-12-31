# CX204Y-48GT: back up factory AsterNOS and restore it to the same switch

[中文](2026-12-30-cx204y-factory-backup-restore-zh.md) · [Factory boot chain](2026-12-11-cx204y-factory-boot-flow-en.md)

**Check whether this recovery path applies first.** On 2026-12-30 we rebuilt the NOS filesystem of one CX204Y-48GT-M-S (AC5X, arm64) from its own 5 December backup. We restored both AsterNOS V5.2R018P02 images and let factory GRUB 2.04 boot the default entry. Neither image came from the running switch. This restores the software, configuration and boot behaviour at backup time. It is neither a factory reset that erases user settings nor a byte-for-byte clone of the entire device.

| Starting point | Decision |
|---|---|
| Same device, original GPT, factory EFI executables, ONIE boot files and default U-Boot path intact | Follow sections 3–5. Rebuild only p3 and replace only two menu files on p1. |
| A later ONIE installation replaced GRUB with 2.14, changed the p3 UUID or resized the partition | Changing the p1 menu alone is insufficient. Section 6 covers one tested layout on this unit. Start with a read-only inventory, review the differences and obtain approval to change partitioning and the EFI executable. Stop if the prerequisites do not match. |
| Identity mismatch, damaged ONIE, different SPI firmware, no console or no off-device backup | Do not format. Never transplant SPI, licences, host keys or the disk contents to another unit. The 24GT was not tested. |

## 1. What to save

Create a fresh `0700` directory on a **trusted off-device host** for each capture. Never overwrite the last good copy. The original archive is under `~/scratch/cx204/firmware-V5.2R018P02-<device-id>/` on the lab host. Select it from the device inventory, not by wildcard. Backups contain device identifiers, configuration, licences, host keys and vendor binaries. Restrict access and keep an independent encrypted copy. Do not put them in Git, PRs, public file services or ordinary logs.

| Off-device file | Source / observed size | Purpose |
|---|---|---|
| `raw/spi-mtd0.bin` | `/dev/mtd0`, 4 MiB | Compare firmware and the last 64 KiB of U-Boot environment separately. Do not routinely write it back. |
| `raw/mmcblk0-gpt.sgdisk`, `raw/mmcblk0-head-2048s.bin` | `sgdisk` backup and first 2,048 sectors of 512 B | The disk header is diagnostic evidence, not a substitute for the full GPT backup. |
| `raw/mmcblk0boot0.bin`, `raw/mmcblk0boot1.bin` | 4 MiB each | Read-only copies of the separate eMMC boot areas. |
| `raw/p1-esp.img` | p1 `EFI System`, FAT, 256 MiB | `EFI/SONiC-OS/grubaa64.efi`, ONIE and fallback EFI, `grub/grub.cfg`, `grub/grubenv`. |
| `raw/p2-onie-boot.img` | p2 `ONIE-BOOT`, ext4, 128 MiB | Rescue kernel, initrd, DTB, tools and GRUB. |
| `p3-host.tar`, `p3-host.tar.log` | p3 `SONiC-OS`, ext4, 57.9 GiB; archive 4,359,710,720 B | Both `image-*` trees, containers, writable layers and configuration. Not the vendor installer `.bin`. |
| `device-info.txt`, `SHA256SUMS` | Private inventory and SHA-256 for nine files | Identify the switch and disk; check transfer and storage integrity. Keep the capture log separately. |

## 2. Capture and check the backup

The following is a **template for future captures**, not a transcript of the original commands. The existing backup was tested by restoring it. Run Bash on the trusted host. `dut` is an SSH alias with a verified host key and non-interactive access to the required administrative commands. First match the model, EEPROM serial and MAC over the console. Check `lsblk`, `/proc/mtd`, partition boundaries and mounts. Do not reuse different device names blindly. Record the eMMC CID, logical sector size, UUIDs, PARTUUIDs, ext4 features, boot targets and running containers privately.

```bash
set -euo pipefail
umask 077
: "${BACKUP_PARENT:?select off-device storage}"
out=$(mktemp -d "$BACKUP_PARENT/cx204y.XXXXXXXX")
mkdir "$out/raw"
dut() { ssh -T -o StrictHostKeyChecking=yes dut "$@"; }
dut 'set -e; uname -a; cat /etc/sonic/sonic_version.yml /proc/mtd /proc/cmdline
cat /sys/block/mmcblk0/device/cid /sys/block/mmcblk0/queue/logical_block_size
lsblk -o NAME,START,SIZE,FSTYPE,LABEL,PARTLABEL,UUID,PARTUUID,MOUNTPOINT
sudo -n sgdisk -p /dev/mmcblk0; sudo -n tune2fs -l /dev/mmcblk0p3
sudo -n decode-syseeprom; sudo -n docker ps; cat /host/machine.conf' > "$out/device-info.txt"
```

**Check the inventory manually before proceeding.** Prefer an offline read-only capture from trusted rescue media after a clean shutdown in a maintenance window. A live tar is not an atomic snapshot. If capturing from AsterNOS, freeze configuration changes and test traffic, save container state and repeat offline where necessary. Do not stop `syncd` without approval. The template assumes p3 is mounted at `/host`. For an offline capture adjust the mount point and use GNU tar with full metadata support.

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

- **No TTY on a binary stream.** Keep prompts, `sgdisk` text and tar diagnostics off stdout. Verify zero exit statuses for SSH, `dd` and tar. Check each file size against the device. Compare an independent device-side SHA-256 for stable raw regions. Check the trusted manifest; never regenerate it from suspect files to make a verification pass.
- `--one-file-system` avoids crossing into the ESP, other filesystems and active Docker mounts. Inspect `findmnt -R /host` first; check same-filesystem bind mounts separately. Save the ESP independently. Preserve numeric owners, permissions, hard links, sparse maps, device nodes, ACLs and all xattrs. Copying only ordinary files or `fs.squashfs` is insufficient.
- Review the log. The original capture ignored 30 runtime sockets and recorded `tar-exit=0`. Do not accept read failures, changed files, truncation or missing persistent files. Inspect paths with `tar -tf`, the menu with `grub-fstest <esp-image> cat /grub/grub.cfg`, and rescue files with `debugfs -R 'ls -p /onie' <p2-image>`. Do not execute archived scripts. Check for absolute paths, `..`, duplicate entries and symlink parents. The factory ESP image had its dirty bit set. Inspect read-only; do not repair the only copy.

## 3. Gates before erasing anything

1. Obtain explicit approval for this device, reboot, deletion of all p3 data and restoration of the p1 menu. Check for other users. Disconnect front-panel loops and traffic generators. Keep independent `eth0` management, a serial console and physical power recovery. Factory config enables all 52 ports without the test VLAN isolation. Identify the PL2303 by its stable by-id path, 115200 8N1. This adapter cannot send BREAK.
2. Record the current layout and boot state. Compare the SPI firmware, environment CRC, `bootcmd`, `bootefi`, `efi_image`, `kernel_addr_r` and `bootdelay`. Experimental variables differed but these settings matched; we did not write SPI. Compare all three EFI executables on p1 and the kernel, initrd, DTB, menu, grubenv and `50_onie_grub` on p2. Mount metadata can change a partition hash without changing boot files; do not reflash p2 for that reason.
3. **Rescue only.** The factory ONIE GRUB on this unit lacks `load_env`, defaults to `Install OS` after five seconds and can discover and run an installer. Do not rely on a saved mode or Ctrl-C. We pressed `c` in normal SONiC GRUB, checked that `$prefix` was `(hd0,gpt1)/grub` and manually loaded these files using the factory p2 menu as reference. Check every command for errors. `echo $root` must identify p2 on this device. Read the actual menu before using a different version.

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

4. Over serial confirm exactly one `boot_reason=rescue` in `/proc/cmdline`, with no discovery or installer processes. The actual `uname -r` here was `4.19.67-g0d9d790b0`. Compare CID, GPT, capacity, p3 UUID, PARTUUID, start and length. Here p3 starts at sector 788480 and spans 121436127 sectors of 512 B. Check `/proc/self/mountinfo`, swap, holders and open descriptors; p3 must be offline. p1 mounts at `/boot/efi`, p2 at `/mnt/onie-boot`. Confirm the SSH host key via console and keep temporary access material in RAM. ONIE and AsterNOS can receive different DHCP leases.
5. Read the primary image's `fs.squashfs` from the verified archive. Use `unsquashfs -cat` to extract `/bin/tar`, its ARM64 loader and recursive `readelf -d` dependencies individually. Place them under their SONAMEs in a dedicated RAM directory. Below, `gtar` runs factory GNU tar 1.29 via that loader and `--library-path`. **Round-trip test on a RAM-backed ext4 loop filesystem first:** nested paths, `trusted.overlay.opaque`, `0:0` character devices, numeric ownership, hard links and a real sparse file. Plain tmpfs lacked the required trusted attributes. Ubuntu GNU tar 1.35 handled top-level files but failed on nested paths with `Function not implemented` on this Rescue kernel.

**Why bring GNU tar into Rescue?** In this unit's factory ONIE initrd, `/bin/tar` links to BusyBox 1.25.1. Its built-in help lists neither `--xattrs` nor `--sparse`. Successful extraction of ordinary files does not establish that Docker's OverlayFS semantics survived. For example, `trusted.overlay.opaque` determines whether an upper directory hides lower entries. The restore must also preserve `trusted.overlay.origin`, `trusted.overlay.impure` and whiteout nodes. Factory tar 1.29 and its libraries come from the same backup and run only in Rescue RAM. They do not replace ONIE's tar or require publishing a package. This is a requirement for restoring the expanded NOS tree, not a new dependency for normal SONiC installation through ONIE.

## 4. Restore, verify and switch the boot menu

These are separate operations, not a script to paste and run. **On failure, stay in Rescue. Do not switch the menu or boot an unverified p3.**

1. Confirm the original backup and tools are independent of p3 and repeat the checks in section 3. Only for the same layout, rebuild ext4 on the existing `/dev/mmcblk0p3`. Do not delete the partition or edit the GPT. Use `mkfs.ext4` with `-L SONiC-OS -U <original-filesystem-UUID> -b 4096 -I 256 -E nodiscard` and match the factory `tune2fs -l` features. Do not substitute PARTUUID. Check 15179515 blocks and exclude any new features such as `orphan_file` or `metadata_csum_seed` that have not been validated with the old kernel. Mount on a fresh `/mnt/factory` with `rw,nodev,nosuid,noexec,noatime`.
2. We compressed the transfer over host-key-verified SSH and staged the original tar as `.restore-30dec.tar` on p3, outside the archive namespace. Allow space for both the archive and its contents plus headroom. Compare the uncompressed byte count and SHA-256 before extracting as root. Use explicit paths to RAM tools in Rescue. Do **not** enter the restored tree to run its programs.

```sh
d=/tmp/restore/factory
gtar() { "$d/ld-linux-aarch64.so.1" --library-path "$d" "$d/tar" "$@"; }
gtar --xattrs --xattrs-include='*' --same-owner --numeric-owner --same-permissions --sparse \
    -C /mnt/factory -xf /mnt/factory/.restore-30dec.tar
sync
gtar --xattrs --xattrs-include='*' --numeric-owner --sparse --compare \
    -C /mnt/factory -f /mnt/factory/.restore-30dec.tar
```

3. Check exit status and stderr. If the new backup includes ACLs, test `--acls` on both ends and enable it for extraction. The Rescue clock started in 1970. After identifying the cause we suppressed only timestamp notices with `--warning=no-timestamp`. Compare the complete path sets including the original `lost+found`, excluding only the staged archive. Check boot files, configuration, whiteouts, sparse files and links. Build a NUL-delimited list of special entries and hard-link targets from the original and stream those entries back with `gtar --no-recursion --null -T` and `--xattrs --xattrs-include='*' --numeric-owner --sparse`. Compare types, owners, modes, contents and attribute values, not just counts.
4. Remove only the verified staging file created for this run. `sync`, leave and unmount p3, then require exit 0 from `e2fsck -fn /dev/mmcblk0p3`. Export `/grub/grub.cfg` and `/grub/grubenv` from the off-device ESP image with `grub-fstest`. Check the default entry, both `root=UUID=` values and every `loop=` path. Verify the ESP mount source and current targets. Write under new names in the same directory, `cmp`, replace only these two files, `sync`, and compare again. Do not write back the entire dirty ESP image.
5. Boot the default entry twice. Capture serial output without selecting an image. Verify SSH with the backed-up **public** host key. Check distinct boot IDs, actual root image, kernel, containers, ports, EEPROM, fans, power and temperature. Ensure temporary Rescue access does not persist. Keep private acceptance evidence. A successful recovery is not approval for a subsequent installation.

## 5. Acceptance baseline, 2026-12-30

**Passed: same-device restore and two consecutive default boots.** Both serial captures showed the factory default entry, with distinct boot IDs. The second reboot reached the login prompt in about 97 seconds; containers took longer to become ready. Both rounds matched the system and hardware baseline below. Second-round fan speeds were 3660, 3480 and 3780 RPM; temperature was 21 °C. `STATE_DB` had no `PSU_INFO` entries, so the PSU result came from the vendor's `psushow -s`. Serial and management SSH access returned. No new SONiC image was installed.

- `image-V5.2R018P02-20261117.222917` is the default; `image-0-V5.2R018P02-20261117.222917` is the second copy. Kernel `5.10.34-103`, `mrvllibsai 1.6.3`. All 83,711 paths matched. Full GNU tar comparison, 34 boot/configuration hashes and offline `e2fsck` passed. All 2,457 special and related entries matched, including 2,073 whiteouts, 459 extended attributes, 14 hard links and two sparse files.
- Require `systemctl is-system-running` to report `running`, with no failed units. The ten containers are `bgp`, `database`, `dhcp_relay`, `lldp`, `pmon`, `proxy`, `slad`, `swss`, `syncd`, `teamd`. Check DHCP and SSH on `eth0`, and match model, serial and base MAC to the backup. Record the default boot path over serial and two different boot IDs. A login prompt alone is not service readiness.
- Expect 52 front-panel ports in `CONFIG_DB` and `APPL_DB`, 48×1G + 4×25G. The 53 ASIC and counter entries include the CPU port. `fanshow` should report three fans OK and `psushow -s` one PSU OK. The front panel was disconnected; forwarding was not tested. Other variants, cold power-on and recovery from SPI or ONIE damage were not covered.

## 6. Restoring the same unit after GRUB 2.14 and a 32 GiB p3

**Passed on the same 48GT on 2026-12-30.** This is an alternative to the same-layout path in sections 3–5, not a general partition repair procedure. Factory GRUB reads p1. The trial GRUB 2.14 uses an embedded UUID to find its menu on p3. The factory EFI executable, p1 menu and restored p3 filesystem must agree.

1. Normal GRUB now has `$prefix` on `(hd0,gpt3)/grub`. Enter Rescue manually as in section 3. Save off-device copies of the current NOR, EFI executable, p1/p2 file manifests, first MiB and last 33 sectors of the disk, and an `sgdisk` backup. Compare against the original for this unit. The disk GUID, MBR, p1, p2 and other partition entries must match. Only the p3 GUID and final sector differed; the start was 788480 in both layouts. Stop and investigate any other difference. The old test NOS was disposable; these records are not a backup of its p3 contents.
2. On p2, 262 files matched the factory backup. In the two remaining files, the GRUB menu used the EFI console instead of serial initialisation and added `quiet`; `grubenv` contained `onie_nos_mode=yes`. Verify the exact differences rather than excluding these files. All 264 files stayed unchanged across this restore and reinstall. Extra test files already on p1 were left alone.
3. **Rehearse twice in Rescue RAM before writing.** Format the small ext4 loop image with `-b 4096 -I 256`. The default 128-byte inodes lost subsecond timestamps and GNU tar reported `Mod time differs`. Use a separate sparse RAM image the size of the eMMC and copy the current first 34 and last 33 sectors. Recreate only entry 3 with type `8300`, name `SONiC-OS` and the original PARTUUID. On this 122224640-sector disk the last sector changed from 67897343 back to 122224606. Require a clean `sgdisk -v`, valid CRCs and exact matches for both GPTs and the predicted disk head against the original records.
4. After rechecking that p3 is offline and the operation is authorised, make the same single change on disk. Refresh with GNU `/usr/sbin/partprobe`. Check both GPTs, the first MiB and the kernel's view of the length (121436127 sectors). BusyBox reported a busy disk with p1/p2 mounted in simulation. If the kernel still sees the old length, do not format or repeat the GPT write. Recreate ext4 as in section 4 with the **filesystem UUID**, not the PARTUUID.
5. All 83,711 paths (including 21 FIFOs), special metadata, 34 hashes, full archive comparison and offline check passed. The factory menu and environment files on p1 already matched, so **do not replace them** in this case. Verify the existing executable, factory replacement and SPI. Stage, compare, rename within the same directory and read back only `EFI/SONiC-OS/grubaa64.efi`. Two default AsterNOS boots gave different boot IDs. Each passed with 10 containers, zero failed units, the expected port tables, device identity, fans, PSU and NOR. On re-entering Rescue from factory GRUB, `$prefix` was back on p1.

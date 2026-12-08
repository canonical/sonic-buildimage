# CX204Y On-Unit Fixes Written Back to the Branch — Design

- Date: 2026-12-07
- Branch: `feat/resolute-cx204y`, currently at `52d98300a0`
- Target hardware: Asterfusion CX204Y-48GT-M-S — Marvell AlleyCat5X (98DX3510-A1), arm64, 48 × 1G RJ45 + 4 × 25G SFP28, 4 GB RAM, eMMC
- Related document: [Asterfusion CX204Y-48GT on Resolute SONiC](2026-10-29-resolute-asterfusion-cx204y-design-en.md)
- This English version is the source of truth; the Chinese version (`-zh.md`) mirrors it in full

## 1. Goal and Scope

Since the branch was last pushed, the image has been brought up on a real CX204Y and repaired in place: the SAI was swapped, XML was replaced, device files were edited, a device-tree blob was patched and a platform Python file was replaced. None of that is on the branch. The goal is that a clean ONIE install of the next build boots, initialises the ASIC, links every port and runs without on-unit repair.

**In scope** — eight changes, each already validated on the unit:

1. Reduce the device directory to the one HwSKU that exists.
2. Switch to the official Marvell SAI driven by our signed ASK XML set, including the PHY clock-cascade fix.
3. Correct `port_config.ini`.
4. Correct the kernel command line in `installer.conf`.
5. Drop `dma-coherent` from the eMMC DMA node in the device tree.
6. Implement `Chassis.get_port_or_cage_type()`.
7. Skip `system-health.service` on platforms that ship no health configuration.
8. Stop a stuck I2C bus from killing the machine, and let it recover.

**Out of scope:** the three kernel EFI-stub patches that make U-Boot 2018.03 boot a 7.0 kernel — they are now published as `linux-sonic 7.0.0-1002.2+cx204y1` in `ppa:tor-networking-team/nos`, and the branch consumes them through a separate build commit from parallel work rather than through anything in this design; the management-port MAC address; the vendor-SAI "B" image; the LD_PRELOAD clock shim, superseded by the XML change; platform health/LED APIs; the missing `/var/platform` directory, which is an artefact of the side-by-side test install method and does not occur on a clean install.

## 2. Decisions

| Topic | Decision |
|---|---|
| HwSKU | Keep only `CX204Y-48GT-M-S`, delete `-M-AC`, `-HPW2-M-AC` and `-M-SWP4`; `default_sku` becomes `CX204Y-48GT-M-S l2`. Add other SKUs back as whole-directory symlinks when a real unit appears, following upstream `arm64-marvell_rd98DX35xx-r0` |
| SAI | Official `mrvllibsai` plus our four signed ASK XML files in the HwSKU directory, laid out exactly as upstream `AC5XRD32x1G6x25G` |
| PHY clock cascade | One PHY register write added to the Board XML, applied by the SAI inside `create_switch`. Not an `LD_PRELOAD` shim and not a post-boot write |
| XML provenance | Only the generated `.xml` and `.md5` files are committed. The generator and the signing tool stay outside the repository |
| `port_config.ini` | Drop the `media_type` column; 25G ports become `autoneg off`; copper ports stay `autoneg on` |
| RJ45 CLI semantics | Provided by `Chassis.get_port_or_cage_type()`, the upstream equivalent of the vendor's `media_type` column |
| eMMC | Board-level `/delete-property/ dma-coherent` on the eMMC DMA node; `dma-ranges` untouched; no `mem=` or `swiotlb=` workaround |
| Kernel command line | Add `efi=noruntime`; remove `crashkernel=0` |
| healthd | One generic `ExecCondition=` line on `system-health.service`. CX204Y ships no health configuration |
| I2C | Three board-level device-tree changes: take the I2C controllers off the bridge, make the i2c-1 recovery pinctrl state actually select GPIO, and have both multiplexers disconnect when idle. The `dtsi` is left untouched |

## 3. Established Facts

Each fact below was observed on the unit; the date is when it was last confirmed.

1. **The official SAI needs an XML set.** `hwId=alleyCat5x` selects no built-in board table, so a HwSKU without XML cannot initialise. Every one of the 19 upstream `switchProfile` entries points into `/usr/share/sonic/hwsku`. (11-25, 12-05)
2. **Copper groups 9–16 and 41–48 do not link under the official SAI unless the PHY clock cascade is configured.** On this board the PHYs on one MDIO bus clock the PHYs on the other. The vendor SAI hardcodes it; the official SAI never sets it and the ASK schema has no field for it. Adding the register write to the Board XML fixes it, verified across three `swss` restarts, a 21-minute soak and a full reboot with a live cable on Ethernet11. (12-06, 12-07)
3. **`media_type` is not a YANG field.** It exists in no upstream `port_config.ini`; upstream carries media type in APPL_DB, written by `xcvrd`. `config-setup` aborts on it. Generating the factory configuration with the column present fails YANG validation on all 52 ports; without it, it passes. (12-07)
4. **`autoneg on` on a 25G port means clause-73 auto-negotiation in the official SAI.** A 10G optical peer never completes it: the port manager stays in `802_3AP`, the SerDes stays powered down. With `autoneg off` all four ports come up at 25G with the expected transmitter settings. Copper ports are different — there the field drives the PHY's own negotiation and must stay `on`. (12-07)
5. **Changing the speed does not change FEC.** Moving a 25G port to 10G preserves `fec none` through the SAI down to the ASIC, and the link comes up. No set-then-reset workaround is needed. (12-07)
6. **The eMMC reads as zero when the DMA node is marked `dma-coherent`.** The cause is a software interaction, not a non-coherent bus: above 2 GB of RAM the controller driver disables ADMA and bounces through a 64 KiB buffer mapped via swiotlb, which clears `dma_skip_sync`; the driver's late `dma_set_mask_and_coherent()` then sets it back, after which every sync is skipped and the bounce buffer is never copied back. All four preconditions — more than 2 GB of RAM, kernel ≥ 6.12, kernel ≥ 6.10 and the `dma-coherent` property — are required, which is why the vendor's 6.1 image is unaffected. The device tree built from the board-level `/delete-property/` is byte-identical to the hand-patched blob the image has been running since bring-up.

   Measured on the unit with four device trees differing only in that one property, and a traced initramfs that never mounts or writes the eMMC. With `dma-coherent` the card comes up as 0 B and the sync tracepoints fire exactly zero times, while the map and bounce tracepoints fire once each — sync events can only be absent when the skip flag is set, and the late mask call is the only thing that can set it after the mapping. Removing just that call from the controller driver restores the card and reproduces the baseline checksums of both read-only partitions exactly; a rebuilt but unmodified driver fails the same way as stock, which rules out the rebuild itself. (12-07, 12-08)
7. **`crashkernel=0` makes `config reload` fail.** `hostcfgd` writes `memory="0"` into the KDUMP table whenever it sees `crashkernel=` on the kernel command line, and `sonic-kdump.yang` requires a unit suffix. The vendor image carries no `crashkernel` at all. (12-07)
8. **A 7.0 kernel boots through the vendor U-Boot and GRUB with `efi=noruntime`.** Without it the first EFI runtime call faults; the kernel recovers and disables runtime services, but taints and logs a firmware bug. The vendor's own 6.1 kernel is built with runtime services disabled. (12-07)
9. **`healthd` spins when its configuration file is missing.** It initialises the chassis before checking for configuration, returns, and `Restart=always` restarts it immediately — tens of times per minute on a two-core box. 99 of 286 platform directories in this tree ship no `system_health_monitoring_config.json`. The vendor image does not run `healthd` on this platform at all. (12-07)
10. **A stuck I2C bus killed the machine, and the kill happened in the bridge reset.** When a transfer cannot start, the driver times out twice, logs `I2C bus locked`, resets the controller and then attempts recovery. On the stock device tree the machine tolerated three such cycles and died on the fourth, after the log line and before recovery reported anything — that is, inside the controller reset, which pokes the bridge registers. The I2C controller and the console UART live in the same internal register window, and this SoC has only two cores, so the whole box goes silent and nothing, not even a lockup warning, is printed. Upstream has a matching case on another Marvell SoC where a stuck bus locked the machine up. Three earlier instances all needed a power cycle. (12-06, 12-07)
11. **Taking the controllers off the bridge removes the lethality.** Over a 1900-second soak the bus locked 548 times and the machine stayed fully responsive throughout: serial login, `sudo`, `dmesg`, and a clean reboot all worked. (12-07)
12. **The i2c-1 recovery was a no-op, and fixing the pinctrl state makes the bus heal.** The `dtsi` gives the recovery pinctrl state the function `i2c1` where its i2c-0 counterpart correctly says `gpio`, so the nine recovery clocks never reach the pins; every lock was followed by `SCL is stuck low, exit recovery` and the four SFP cages stayed unreadable. With the board-level override, lock events are no longer followed by that message, the populated cage reads normally, and a lock that happens 8 seconds into boot now ends in `pca954x 1-0076: probe failed` with the machine booting all the way to a login prompt. The same typo is in current mainline Linux and can be sent there separately. (12-07)
13. **The multiplexers were left connected when idle.** Without `i2c-mux-idle-disconnect` a channel selected before a reset stays connected, so a slave interrupted mid-transfer is still on the bus when the next kernel starts. The vendor's own 5.2 image deselects after every transfer; their 6.1 image does not. (12-07)
14. **`get_port_or_cage_type()` produces the RJ45 semantics the vendor got from `media_type`.** With it, `show interfaces status` reports `RJ45` on the copper ports and the SFP cage types on the optical ones, and transceiver queries on copper ports report "not applicable". (12-07)

## 4. Changes

All paths are relative to the repository root.

### 4.1 One HwSKU

`device/asterfusion/arm64-asterfusion_cx204y_48gt_d-r0/`

- Delete `CX204Y-48GT-M-AC/`, `CX204Y-48GT-HPW2-M-AC/` and `CX204Y-48GT-M-SWP4/`.
- `default_sku`: `CX204Y-48GT-M-SWP4 l2` → `CX204Y-48GT-M-S l2`.

Only `-M-S` has ever been validated, and the first-boot configuration uses `default_sku` rather than selecting by EEPROM, so the other three directories are unreachable in practice and carry a port configuration nobody has tested.

### 4.2 Official SAI and the ASK XML set

`device/asterfusion/arm64-asterfusion_cx204y_48gt_d-r0/CX204Y-48GT-M-S/`

`sai.profile`, from

```
mode=1
hwId=alleyCat5x
SAI_INIT_CONFIG_FILE=/usr/share/sonic/hwsku/profile.ini
```

to

```
mode=1
hwId=AC5XRD
switchProfile=/usr/share/sonic/hwsku/SAI-AC5X-CX204Y-48x1G-4x25G.xml
SAI_INIT_CONFIG_FILE=/usr/share/sonic/hwsku/profile.ini
```

`profile.ini` is reduced to the single line `switchMacAddress=00:01:02:03:04:05`. The three keys it loses — `portListWithCableLen`, `platformConfigFile` and `lpm_fdb_em_profile` — are vendor-SAI keys with no meaning to the official SAI. The result is identical in shape to upstream `AC5XRD32x1G6x25G/profile.ini`.

`platform.ini` is deleted. It held nothing but a column header and its only reference was the `platformConfigFile` key that `profile.ini` loses here. Upstream ships no such file.

Four XML files and their four `.md5` signatures are added:

| File | Role |
|---|---|
| `SAI-AC5X-CX204Y-48x1G-4x25G.xml` | Logical port set and SAI-level policy; names the other three |
| `ASK-Board-ac5x-cx204y-48x1G-4x25G.xml` | Board wiring, PHY addresses and buses, LED and PHY register initialisation |
| `ASK-PP-AC5X-CX204Y.xml` | Packet-processor init, including the 156.25 MHz SerDes reference clock |
| `ASK-L1-AC5X-CX204Y-48x1G-4x25G.xml` | Layer-1 modes and 25G transmitter settings |

The `.md5` file beside each XML is a keyed signature the SAI verifies, not a checksum of the file; it is exactly 32 bytes with no trailing newline. Upstream ships the same pair of files per XML for its own boards.

The Board XML is the variant that carries the clock-cascade fix: one additional PHY register initialisation entry that enables the clock output on the PHYs that feed the second MDIO bus. The SAI applies it inside `create_switch`, after the PHY reset and on the same thread, so there is no race with the port-state polling that reads PHY registers at runtime. This replaces the `LD_PRELOAD` shim that was used during bring-up, which required hardcoded symbol offsets and a SAI version lock.

Neither the generator that produces these files nor the tool that signs them is committed, and the signing key must never be committed in any form. Only the signed artefacts go into the repository. They are therefore reproducible only with tooling kept outside it, which is the same position upstream is in for its own boards.

### 4.3 `port_config.ini`

`device/asterfusion/arm64-asterfusion_cx204y_48gt_d-r0/CX204Y-48GT-M-S/port_config.ini`

Drop the `media_type` column, and change the four 25G ports from `on` to `off`:

```
#  name       alias       lanes    index               speed   autoneg  mtu    fec
Ethernet1     Ethernet1          0        0             1000    on       9216   none
...
Ethernet49    Ethernet49         48       48            25000   off      9216   none
```

Copper ports keep `autoneg on`. This matches every comparable upstream 48 + 4 platform.

An operator who fits a 10G or 1G optic must set the port speed by hand. Upstream has no mechanism for adapting automatically, and the official SAI does not do it. The vendor's 5.2 image did it through a private `xcvrd` extension that their own 6.1 image has already dropped; we do not reproduce it.

### 4.4 Kernel command line

`device/asterfusion/arm64-asterfusion_cx204y_48gt_d-r0/installer.conf`

```
ONIE_PLATFORM_EXTRA_CMDLINE_LINUX="default_hugepagesz=32M hugepagesz=32M hugepages=4 crashkernel=0"
```

becomes

```
ONIE_PLATFORM_EXTRA_CMDLINE_LINUX="default_hugepagesz=32M hugepagesz=32M hugepages=4 efi=noruntime"
```

`crashkernel=0` was inherited from the vendor's x86 settings and reserves nothing; its only effect here is to break `config reload`. `efi=noruntime` avoids calling into U-Boot's EFI runtime services, which this U-Boot leaves pointing at boot-time memory. The option is parsed by the kernel proper, not the EFI stub, so it is independent of how the kernel is loaded.

### 4.5 Device tree: eMMC DMA node

`platform/marvell-prestera/sonic-platform-asterfusion/dts/ac5-98dx35xx-asterfusion-cx204y-48gt.dts`

Insert before the existing `&sdhci` block:

```dts
&mmc_dma {
	/delete-property/ dma-coherent;
};
```

The commit message must describe the software mechanism from fact 6 and must not claim the hardware is non-coherent. What was measured is narrower and should be stated as such: with the memory capped below 2 GB the controller uses ADMA, never bounces through swiotlb, skips cache maintenance entirely — and still reads correct data with `dma-coherent` in place. The fault appears only on the path that more than 2 GB of RAM forces through a bounce buffer. That makes this a timing interaction between the DMA mapping layer and when the driver sets its mask, not a property of the bus. The write path and the bounced path above 2 GB were not tested, and do not need to be. `dma-ranges` stays, and no `mem=` or `swiotlb=` workaround is added. A proper fix belongs in the controller driver — it should set its DMA mask before mapping — and can be reported upstream separately.

### 4.6 `get_port_or_cage_type()`

`platform/marvell-prestera/sonic-platform-asterfusion/x204y-48gt/sonic_platform/chassis.py`

Add the `SfpBase` import and the method:

```python
def get_port_or_cage_type(self, index):
    if index in range(0, 48):
        return SfpBase.SFP_PORT_TYPE_BIT_RJ45
    elif index in range(48, 52):
        return (SfpBase.SFP_PORT_TYPE_BIT_SFP | SfpBase.SFP_PORT_TYPE_BIT_SFP_PLUS |
                SfpBase.SFP_PORT_TYPE_BIT_SFP28)
    else:
        raise NotImplementedError
```

Callers compare the result for equality with `SFP_PORT_TYPE_BIT_RJ45`, so copper ports must return that bit alone. The indices are the zero-based `index` column of `port_config.ini`, which matches this chassis's own SFP list. `xcvrd` does not use this interface, so transceiver monitoring is unaffected.

One visible side effect: copper ports display as `1000M` instead of `1G` in `show interfaces status`, because upstream formats RJ45 ports below 1G differently. This is upstream behaviour, not a defect.

### 4.7 `system-health.service`

`files/image_config/system-health/system-health.service`

Add one line to the existing `[Service]` section, leaving every other line untouched:

```
ExecCondition=/bin/sh -c 'test -e /usr/share/sonic/device/$(sed -n "s/^onie_platform=//p;s/^aboot_platform=//p" /host/machine.conf)/system_health_monitoring_config.json'
```

This resolves the platform exactly the way `healthd` does. `device_info.get_platform()` reads `onie_platform`, then `aboot_platform`, from `/host/machine.conf`; its other two sources — the `PLATFORM` environment variable and a CONFIG_DB lookup — apply inside containers and when `machine.conf` is missing, neither of which happens for this unit on a switch. The anchored patterns do not match `onie_build_platform`. `ExecCondition` exiting non-zero makes systemd skip the unit without marking it failed and without triggering `Restart=`. Upstream uses shell `ExecCondition` in `systemd-networkd.override.conf`, `dash-ha.service.j2` and `gbsyncd.service.j2`, and reads the platform from `machine.conf` the same way in `is-npu-or-dpu.sh`.

This is a common file, so it affects every platform. On the 187 platform directories that ship the configuration, behaviour is unchanged apart from one interpreter start at boot. On the 99 that do not, the restart loop stops — which is what they want, since `healthd` cannot do anything useful without configuration.

### 4.8 I2C: survive and recover from a stuck bus

`platform/marvell-prestera/sonic-platform-asterfusion/dts/ac5-98dx35xx-asterfusion-cx204y-48gt.dts`

Three changes, all board-level, each addressing a different layer of the same failure:

```dts
&i2c1_gpio {
	marvell,function = "gpio";
};

&i2c0 {
	compatible = "marvell,mv78230-a0-i2c";
	...
	i2c-mux@75 {
		...
		i2c-mux-idle-disconnect;
```

and the same two changes on `&i2c1` and `i2c-mux@76`.

| Change | What it buys |
|---|---|
| `marvell,mv78230-a0-i2c` on both controllers | The machine survives a stuck bus. The driver reacts to this compatible by not using the bridge, so the reset path that stalled the internal register window is never taken. `errata_delay` is kept |
| `marvell,function = "gpio"` on `i2c1_gpio` | The bus heals. Recovery can finally switch the pins to GPIO and clock the stuck slave out |
| `i2c-mux-idle-disconnect` on both multiplexers | Fewer events. Devices behind a multiplexer are only exposed during a transfer rather than permanently |

The cost of leaving the bridge off is one interrupt per byte instead of one per transfer. Transceiver reads are the only multi-byte traffic, and no CPU problem was seen across the soaks, but it has not been measured directly.

The `dtsi` is deliberately untouched so the whole set is one board-level patch. The `i2c1_gpio` typo is also in current mainline Linux, where `i2c0_gpio` directly above it is correct; that one line is worth sending upstream on its own.

## 5. Branch and Commit Structure

Eight commits on `feat/resolute-cx204y`, in this order, so that each is reviewable alone:

1. `fix(asterfusion): keep only the CX204Y-48GT-M-S hwsku`
2. `fix(asterfusion): drive CX204Y with the official SAI and signed ASK XML`
3. `fix(asterfusion): correct the CX204Y port_config columns`
4. `fix(asterfusion): boot CX204Y with efi=noruntime and no crashkernel`
5. `fix(marvell-prestera): drop dma-coherent from the CX204Y eMMC DMA node`
6. `fix(marvell-prestera): report RJ45 and SFP cage types on CX204Y`
7. `fix(marvell-prestera): keep a stuck I2C bus from killing the CX204Y`
8. `fix: skip system-health when the platform ships no health config`

Commits 5, 6 and 7 all rebuild `sonic-platform-asterfusion`, which produces the device-tree blob and the platform Python package. Commit 8 is the only change outside the CX204Y's own files.

The branch also carries a ninth commit from parallel work, `build(asterfusion): take the CX204Y kernel and modules from the nos PPA`, which moves the arm64 kernel and the two platform kernel modules to `ppa:tor-networking-team/nos`. It trims `sonic-platform-asterfusion`'s `debian/rules` down to the Python wheel and the device-tree blob, so the package still produces both artefacts that commits 5, 6 and 7 depend on.

## 6. Verification

Already done on the unit, with the changes applied by hand:

- Full reboot with the Board XML clock fix: every PHY reports the expected clock state, copper and optical links come up and pass traffic, no PHY errors.
- `get_port_or_cage_type()`: `show interfaces status` types, transceiver queries on copper and optical ports.
- Factory configuration generated the way `config-setup` generates it, validated against YANG, with and without the `media_type` column.
- 25G ports with `autoneg off`: all four reach 25G with the expected transmitter settings.
- 25G to 10G speed change preserves FEC and the link comes up.
- The device tree built from the `/delete-property/` change is byte-identical to the blob the image runs.
- `efi=noruntime` boot through U-Boot and GRUB, twice.
- The eMMC mechanism, across five runs on four device trees, including the control for the rebuilt driver.
- The I2C changes, against four device trees built for the purpose (stock, and the three changes applied cumulatively), with the fault induced by a read-only I2C load loop plus `sysrq` hard resets: the stock tree died as before, the bridge change survived 548 lock events, and the pinctrl fix healed the bus in both events seen, including one 8 seconds into boot.

Still to do, after the branch is rebuilt:

- A clean ONIE install of a build from the branch, with no manual repair, reaching a working switch: all 52 ports configured, copper and optical links up, `config reload` succeeding.
- Confirm `DEVICE_METADATA.mac` picks up the EEPROM address on a clean install.

## 7. Open Questions

1. **The clock-cascade register write also lands on the PHYs on the second MDIO bus**, where the vendor image leaves the bit clear. Those ports work either way, before and after, and a 21-minute soak and a reboot showed nothing, but no long soak has been run.
2. **The `.md5` signatures cannot be regenerated from the repository.** If Marvell changes the signing key or the schema, the committed XML must be regenerated with tooling that is not here.
3. **A multiplexer probe that fails at boot is not retried.** If the bus is stuck in the first seconds of boot, the one-shot probe fails and the eight child busses and four transceiver cages are absent for the rest of that boot. The machine runs, but the 25G ports have no transceiver information. Re-binding the driver by hand restores everything. A retry, or a re-bind in platform init, is the obvious answer; neither is designed yet.
4. **The multiplexer idle-disconnect change was not measured on its own.** It is included because it is free, matches what the vendor's 5.2 image does, and shrinks the exposure window; how much it reduces the event rate is unknown.
5. **Management MAC.** All units currently present the same U-Boot default address on `eth0`. The fix is tied to the boot path and is deferred; the switch's own system MAC is expected to come from EEPROM on a clean install, which still needs confirming.

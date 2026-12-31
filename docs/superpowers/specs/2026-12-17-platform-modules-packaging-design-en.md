# Platform Modules Source Repository & Dual-Product Packaging Architecture

## 1. Context & Goals

The Canonical ToR Networking team ships two product lines on Ubuntu 26.04 (Resolute):

- **Ubuntu NOS** (`switchdevd` + `device-data` + `ppa:tor-networking-team/nos`): standard Ubuntu hosts install all board-level drivers and initialization packages via `apt install`, without a `sonic-buildimage` build tree.
- **Ubuntu-SONiC** (`canonical/sonic-buildimage`, branch `202605_resolute`): follows the SONiC image build pipeline while sourcing selected base components (kernel, GRUB, platform kernel modules) from `ppa:tor-networking-team/nos` (the `nos` PPA).

Current platform module maintenance has three structural issues:

1. **Diverged Dell platform module copies**: `henrymao-zz/platform-modules` (published to the `nos` PPA for Ubuntu NOS) and in-tree `platform/broadcom/sonic-platform-modules-dell/` in `canonical/sonic-buildimage` (`202605_resolute`) have each accumulated fixes missing from the other (e.g., `202605_resolute` carries non-root EEPROM permissions for `s5232f` and Linux 7.0 adaptations; `henrymao-zz/platform-modules` carries the `/usr/bin/sensors` conflict removal and `n3248te` fancontrol configuration).
2. **Both products need the same Asterfusion CX204Y board support**: if the init script, DTB, `sonic_platform` and device configuration live only in `sonic-buildimage`, Ubuntu NOS cannot initialise the board by installing kernel modules alone. Both products should consume the platform and device data packages published from their respective repositories.
3. **Launchpad PPA turnaround slows daily development**: low default dispatch scores on public PPAs cause multi-hour build queues during Ubuntu archive rebuilds, compounded by 20–40 minute PPA Publisher latency.

Building on Tier 1 of [2026-12-15-nos-ppa-repo-maintenance-design-en.md](2026-12-15-nos-ppa-repo-maintenance-design-en.md) (public `canonical/` GitHub repo → Launchpad Code Import → Launchpad Recipe with `build_daily = False` and `{debversion}`), this design aims to:

1. Maintain platform modules by **vendor and ASIC family** and all device data in one separate repository. Ubuntu NOS and Ubuntu-SONiC share the sources and packages for both.
2. Preserve upstream SONiC git history for upstream-sourced vendor modules (Dell) via automated fast-forward subtree mirroring, while eliminating in-tree divergence and upstream merge conflicts in `canonical/sonic-buildimage`.
3. Structure Asterfusion AC5X with a unified CPLD kernel driver and clean multi-binary packaging that satisfies both Ubuntu NOS `apt install` and Ubuntu-SONiC `INSTALLS` / `LAZY_INSTALLS` constraints.
4. Provide a lightweight, zero-heavy-infra local development loop (seconds to minutes) so Launchpad is invoked only once at release time.
5. Record all Ubuntu NOS vs. Ubuntu-SONiC userspace conflict resolutions and trade-off rationales (leaving only two Dell-specific Ubuntu NOS packaging confirmations to Phase 2).

---

## 2. Repository Boundaries & Naming Convention

### 2.1 Repository boundaries for platform modules and device data

Each platform module repository and Debian source package covers one **vendor and ASIC family**, following `platform/<asic>/sonic-platform-modules-<vendor>` upstream. The device data repository covers the entire `device/` subtree, including every vendor, `common/` and `virtual/`.

| GitHub Repository (`canonical/`) | Debian Source Package | Target Arch | Covered Hardware | Source Provenance |
|---|---|---|---|---|
| `canonical/device-data` | `sonic-device-data` | `all` | All vendors, shared profiles and VS | Extract the full `device/` history from `sonic-net/sonic-buildimage` and integrate downstream data from `henrymao-zz/device-data` |
| `canonical/platform-modules-dell-broadcom` | `platform-modules-dell-broadcom` | `amd64` | 18 Dell Broadcom switch models | Automated subtree mirror from `sonic-net/sonic-buildimage` (replaces `henrymao-zz/platform-modules`) |
| `canonical/platform-modules-asterfusion-ac5x` | `platform-modules-asterfusion-ac5x` | `arm64` | Asterfusion CX204Y-48GT / 24GT (Marvell AC5X) | Team-maintained (renames/restructures `canonical/asterfusion-platform-modules`) |
| `canonical/platform-modules-asterfusion-teralynx` (reserved) | `platform-modules-asterfusion-teralynx` | `amd64` | Asterfusion CX864E and future Teralynx boards | Team-maintained (created on demand) |

### 2.2 Why platform modules are scoped by vendor and ASIC family

- **No multi-vendor source packages**:
  - Architectures are orthogonal (Dell is `amd64`, CX204Y is `arm64`). Merging them under one `debian/control` couples version bumps and rebuilds across unrelated vendors and locks all vendors onto a single `Build-Depends: linux-headers-<KVER>` kernel ABI timeline.
  - Licensing and provenance boundaries differ (Dell GPL/Apache mix, Marvell CPSS, Asterfusion CPLD).
  - Launchpad `git-build-recipe` expects `debian/` at the repository root; 1 repo = 1 source package = 1 recipe keeps release infrastructure minimal and reliable.
- **No cross-ASIC bundling within one vendor (e.g., AC5X + Teralynx)**:
  - Across ASIC families, kernel drivers (0% shared), device trees (x86 uses ACPI, 0% shared), and board I2C/CPLD/BMC init scripts (~0% shared) are independent. Any shared `sonic_platform` Python logic largely lives in `sonic_platform_base` already; if vendor-specific Python helpers ever emerge across ASICs, they can be extracted into a tiny `Architecture: all` package without coupling kernel modules or architectures.
- **No wholesale split of `platform/marvell-prestera/`**:
  - Upstream `platform/marvell-prestera/` embeds two external git submodules (`Marvell-switching/mrvl-prestera` and `Marvell-switching/sonic-platform-arm64`). Both Nokia and Marvell reference boards copy `../mrvl-prestera/` during build with board-specific `CONFIG_KM_*` flag sets, and those boards (spanning `amd64`/`arm64`/`armhf`) are not ported to Linux 7.0. Only Asterfusion AC5X is split out now; shared `mrvl-prestera` packaging can be revisited if a second supported Marvell Prestera platform is added.

### 2.3 End-to-End Delivery Flow

```mermaid
flowchart LR
    UP["sonic-net/sonic-buildimage<br/>branch: 202605"] -->|filter-repo<br/>fast-forward| DELL_UP["canonical/platform-modules-dell-broadcom<br/>202605 (read-only)"]
    DELL_UP -->|PR merge| DELL_UB["202605_resolute<br/>3.0 (native)"]
    DELL_UB --> LP_DELL["LP Code Import + Recipe<br/>build_daily=False, {debversion}"]

    UP -->|filter-repo device/| DATA_UP["canonical/device-data<br/>202605 (read-only)"]
    DATA_UP -->|PR merge| DATA_UB["202605_resolute<br/>Architecture: all"]
    DATA_UB --> LP_DATA["LP Code Import + Recipe"]

    AF_MAIN["canonical/platform-modules-asterfusion-ac5x<br/>main (3.0 native)<br/>unified x204y-cpld + mvcpss + dtb + userspace"] --> LP_AF["LP Code Import + Recipe<br/>build_daily=False, {debversion}"]

    LP_DELL --> PPA["ppa:tor-networking-team/nos"]
    LP_AF --> PPA
    LP_DATA --> PPA

    PPA -->|"apt install"| UNOS["Ubuntu NOS<br/>(switchdevd)"]
    PPA -->|"SONIC_ONLINE_DEBS<br/>(INSTALLS + LAZY_INSTALLS)"| SONIC["Ubuntu-SONiC<br/>(canonical/sonic-buildimage)"]
```

---

## 3. Upstream sync and packaging for Dell platform modules and device data

### 3.1 Same-name upstream branches and deterministic subtree mirrors

**Bootstrap upstream mirrors only.** Extract `platform/broadcom/sonic-platform-modules-dell/` into `canonical/platform-modules-dell-broadcom` and all of `device/` into `canonical/device-data`. Each repository has 15 branches: `master` as the default, plus `202006`, `202012`, `202106`, `202111`, `202205`, `202211`, `202305`, `202311`, `202405`, `202411`, `202505`, `202511`, `202605` and `202611`. Keep the original names for direct comparison with the superproject. Do not add an initial commit, tags, downstream branches or workflows.

**Source.** Extend the local mirror tool to reuse objects from the synchronized `canonical/sonic-buildimage` mirror. For each input branch, verify that its tip matches `sonic-net/sonic-buildimage`. Use only those verified snapshots, never the working tree or a product branch. Select subtree mirrors explicitly; do not add them to the existing timer automatically.

**Pin the filter.** Start each run in a fresh temporary bare repository containing only the complete histories of the selected branches. The baseline is Git 2.53.0 and `git-filter-repo` 2.47.0 (`5df1b13a5cfd`):

```bash
git filter-repo --subdirectory-filter "$SUBDIR" \
  --preserve-commit-hashes --preserve-commit-encoding \
  --prune-empty=auto --prune-degenerate=auto --replace-refs=delete-no-add
```

Preserve message encoding and upstream SHA references, not the filtered commits’ IDs or original signatures. Default hash translation depends on which other branches are present: the cherry-pick source `5785463b5ad1` in `88ac742b3d74` is absent from `202605` but recognized in a batch. Pin empty-commit and degenerate-merge pruning. Do not add `--no-ff`: it affects merge parents, not push protection. Reject shallow history, avoid negative ranges and never mix in earlier filtered output. Even a preview must run the filter in a temporary repository; the filter’s `--dry-run` cannot establish final SHAs.

**Acceptance and updates.** Filtering individually and in a batch must produce identical branch tips. Each target root tree must equal its source subtree. Standalone bare repositories must pass `git fsck --full`. Stop for review on a missing path, a gitlink or workflow, or source or target changes since preview. Only create missing branches or fast-forward existing ones. Push atomically per repository and read back the default branch, branch set and SHAs. Leave ahead or diverged targets untouched. Never force-push, merge or delete automatically. The two repositories do not share a transaction; retry only outstanding changes.

**Preserve fast-forwards.** Record the source branch and SHA, path, filter version and flags, filtered SHA, root tree and commit map outside the target repositories. Check both ancestry chains before updating: the previous source commit must be an ancestor of the current source commit and the remote mirror tip an ancestor of the filtered tip (equality allowed). Identical trees do not justify rewriting history. Empty commits or changes outside the subtree need not advance the mirror tip. Before changing tools or flags, replay the published baselines and compare SHAs. Stop on a mismatch rather than resetting a remote.

**Contribute back to `sonic-buildimage`.** Keep upstreamable fixes separate from Ubuntu packaging commits. Export only the fixes with `git format-patch -k --full-index --binary` and apply them to the target superproject branch with `git am -k --directory=<original-subdirectory> -3` to restore the path and retain bracketed subject prefixes. Git does not map SHA references in messages back to the superproject. Leave historical references intact. Point new `Fixes:` trailers at the corresponding superproject commit and use a full repository-qualified link for sources that exist only in the subtree repository. Check authorship, messages, references and diffs before submitting an upstream PR rather than merging filtered history. On the same base, replay must reproduce the intended subtree and leave every other path unchanged. Handle the out-of-scope parts of mixed commits separately. Resolve and test any conflicts with newer upstream changes. Once accepted, fast-forward the mirror and remove duplicate downstream changes via a packaging PR.

**Attribution.** Open migration PRs on behalf of the original contributors. Keep the original Git author name and email distinct from the committer and PR submitter. Record the source SHA for intact commits. For mixed commits, extract only the relevant paths and cite the source repository and original SHA in the message. Commit new adaptations separately rather than attributing others’ work to the PR submitter.

**Later packaging.** Branch `202605_resolute` from the `202605` mirror separately and integrate mirror updates and Ubuntu changes by PR. Protect mirror branches from downstream changes. Branch protection, scheduled writes, changes from Henry’s repositories, Launchpad and PPA publication are outside the initial sync.

### 3.2 Switching to `3.0 (native)` with Minimal Divergence

Without a separate `pristine-tar` branch, Launchpad `git-build-recipe` runs with `--allow-fallback-to-native` — applying `debian/patches/` and converting the package to `3.0 (native)` anyway. Because upstream `sonic-platform-modules-dell/` already ships its own `debian/` directory, `3.0 (quilt)` provides no `.orig.tar.xz` reuse while imposing manual `quilt refresh` and diff-of-diff PR reviews on every upstream merge. Standardizing on **`3.0 (native)`** allows clean git 3-way merges from `202605`.

Auditing the actual delta against upstream shows the real code divergence is very small:

- All 4 substantive Dell commits on `202605_resolute` total only **9 files and ~40 changed lines**:
  - Linux 7.0 kernel API fixes (`530a4fdb`): 7 files, `+27/-25` lines;
  - FPGA interrupt flag fix (`0eae6e19`): 1 file (`common/dell_fpga_ocores.c`), `+2/-1` lines;
  - `s5232f` non-root EEPROM permissions (`4c4551f3`, `510f83d9`): 1 file, `+11/-1` lines.
- The 10 per-board `dell_*_fpga_ocores.c` files patched in `henrymao-zz/platform-modules` (`0005`) are overwritten at configure time from `common/dell_fpga_ocores.c`, so only the single `common/` file needs to be modified.
- Dell keeps upstream `/usr/local/bin` paths (with `override_dh_usrlocal:`) while relocating systemd unit destinations to `/usr/lib/systemd/system/` exclusively via `debian/*.install` (see Section 6 `#3` and `#6`), keeping all 27 upstream `.service` files at **0 diff** without fragile build-time path rewriting.

Conversion checklist for `202605_resolute`:

1. Set `debian/source/format` to `3.0 (native)`, delete `debian/patches/`, and commit the Linux 7.0 and `s5232f` fixes directly (full delta remains auditable via `git diff --stat 202605..202605_resolute`).
2. Use a native version in `debian/changelog` (no `-revision`), strictly greater than the existing PPA version `2.0-8~...` (e.g., `2.0.1`, or `2.1.0` under the new source package name), targeting `resolute`.
3. Add `Vcs-Git` / `Vcs-Browser` in `debian/control`; use `KVERSION ?= 7.0.0-1002-sonic` in `debian/rules`.
4. Register a `~tor-networking-team` LP Project, Code Import (`202605_resolute`), and Recipe (`build_daily = False`, `deb-version {debversion}`).
5. Add `.github/workflows/packaging-check.yml` (`dpkg-buildpackage -S -d -uc -us`).

### 3.3 Independent PR: switch the Resolute Broadcom image to Dell platform packages

**Decision.** Open a separate PR against `canonical/sonic-buildimage:202605_resolute` to consume the 18 `amd64` binary packages published from `canonical/platform-modules-dell-broadcom` through the `nos` PPA. Change only the source of platform modules, not Dell device data or TD3 profiles. This PR does not depend on the global `sonic-device-data`, arm64 installer or CX204Y image PRs. Keep the existing package names and platform mappings so the Dell switch can be tested, merged and reverted independently.

1. **Keep the upstream sources**: once the new packages are published and validated, restore `platform/broadcom/sonic-platform-modules-dell/` to the upstream `202605` baseline already merged into buildimage. Keep the upstream `platform-modules-dell.mk`. Do not delete the directory or add a submodule. Switch the package source first, then revert Dell-only commits individually in reverse order. For mixed commits, reverse only the Dell subtree changes and cite the source SHA. Verify that the restored subtree has the same Git tree SHA as the merged upstream baseline.
2. **Switch the package source**: declare all 18 packages at a pinned version via `SONIC_ONLINE_DEBS` in `platform/broadcom/platform-modules-dell-ppa.mk`. Preserve the `DELL_*_PLATFORM_MODULE` variables and `_PLATFORM` mappings. Reuse the `_LAZY_INSTALLS` list in `one-image.mk` without appending duplicate entries.
3. **Switch the build and cache rules together**: on Resolute, have `rules.dep` load `platform-modules-dell-ppa.dep` for all 18 online packages instead of the in-tree `platform-modules-s6000.dep` and `platform-modules-dell.dep` rules. Use the matching condition in `platform/broadcom/rules.mk`:
   ```makefile
   ifeq ($(BLDENV),resolute)
   include $(PLATFORM_PATH)/platform-modules-dell-ppa.mk
   else
   include $(PLATFORM_PATH)/platform-modules-dell.mk
   endif
   ```
4. **Sync audit note**: during monthly `sonic-upstream-sync`, check if upstream added a new Dell SKU to `platform-modules-dell.mk` and mirror it into `platform-modules-dell-ppa.mk` if needed.

### 3.4 Migrate all device data alongside Dell platform modules in Phase 2

Mirror the entire `device/` subtree to `canonical/device-data` as described in Section 3.1. Advance `202605` by fast-forward only, preserving the full subtree history. Merge upstream updates into `202605_resolute` by PR. Keep the root `debian/` directory, packaging tools and downstream configurations on that branch. Preserve the vendor directories and symbolic links to `common/` in Git. Dereference links and flatten the vendor level when building the package so multiple platforms can share a single source profile.

Start from `202605` and compare against `202605_resolute`, the CX204Y support branch and `henrymao-zz/device-data` to retain valid configurations from each product. Cover all 18 Dell platforms, including S5232F and S5248F dynamic port breakout and the `l3_ecmp_levels=2` fix in eight TD3 configurations.

**Phase 2 covers all device data for both the CX204Y-48GT and the CX204Y-24GT.** Integrate the active contents of both platform directories under `device/asterfusion/` on the `202605_resolute` branch. These include HwSKU, port, buffer and QoS data, `sai.profile`, `profile.ini`, ASK/SAI XML and matching `.md5` signatures, and platform files (`default_sku`, `installer.conf`, `platform_asic`, `pmon_daemon_control.json`; omitting redundant vendor leftovers `machine.conf`, Python 2 legacy `plugins/eeprom.py`, and `platform_reboot`). Use the 42 files across both models (21 each) as a baseline to verify installed paths, contents and permissions. The three AC5X packages continue to supply the kernel modules, DTB, initialisation service and `sonic_platform` wheel. Marvell continues to supply `mrvllibsai`.

**Match the SONiC package name.** Keep the Git repository `canonical/device-data`. Set both Debian `Source` and `Package` to `sonic-device-data` and publish `sonic-device-data_<version>_all.deb` in the `nos` PPA. Ubuntu NOS preinstalls it via APT on amd64 and arm64. Ubuntu-SONiC pins the published version via `SONIC_ONLINE_DEBS` at build time. Both use `/usr/share/sonic/device/<platform>/`. Change the source of the package, not the upstream package name, install paths or consumer interfaces. Verify the following in Phase 2.

- `src/sonic-device-data/` lies outside the extracted subtree. Include the required VS HwSKU generator and validators in the packaging workflow. Preserve `lanemap.ini`, `coreportindexmap.ini`, VS profiles and the arm64 VS hard links. Check the validators’ dependencies on `platform/` and the build differences for VPP and Mellanox SIMX.
- `build_image.sh` reads `installer.conf` and `platform_asic` directly. Use the same data version for the ONIE installer and the image, and check the `docker-sonic-mgmt` package dependency.
- On Ubuntu-SONiC, verify a same-name upgrade of `sonic-device-data`. Do not declare a conflict with or replacement of itself. Ubuntu NOS must explicitly switch from the old `device-data` to `sonic-device-data`. Point `Conflicts` and `Replaces` at the old name. Renaming does not trigger an automatic APT upgrade. Before release, decide whether existing installations need a transitional package and verify migration and rollback. Once both products pass validation, keep `device/` in `202605_resolute` aligned with upstream and maintain downstream board changes in the separate repository.

**Confirm platform coverage before release.** The trial package with the TD3 fixes and both CX204Y variants has 290 directories, versus 242 in `henrymao-zz/device-data@c9a2c26`. It omits 26 of the old directories (19 downstream additions and seven older upstream platforms, 980 files in total). The first two batches do not import these directories. Decide support, redistribution, upgrade and rollback policy before rollout. Container tests with a fixture of the old files and replacement of the actual `sonic-device-data` 1.0-1 deb do not establish product readiness.

---

## 4. Asterfusion AC5X (`platform-modules-asterfusion-ac5x`): Unified Driver & Multi-Binary Packaging

The public reference repo `asterfusion/asternos_patches` is frozen at `202311`, copy-pastes full driver and userspace trees across 19 arm64 boards (including build artifacts and a binary DTB), and is not a viable continuous upstream. `canonical/platform-modules-asterfusion-ac5x` (renamed/rebuilt from `canonical/asterfusion-platform-modules`, `3.0 (native)`, branch `main`) serves as the clean team-owned upstream.

### 4.1 Unifying `x204y-48gt` and `x204y-24gt` CPLD Drivers

`x204y-48gt.c` and `x204y-24gt.c` are each 707 lines and differ only in port offset (`49` vs `25`), sysfs group prefix (`X204Y_{48,24}GT_*`), and driver identifier. Merge them into a single kernel module `x204y-cpld.ko`:

- **Board detection**: Cross-checking vendor `device.py`, a real 24GT CPLD dump, and live 48GT hardware confirms that CPLD register `0x22` (`device_type`) is a software-written PoE power class (`0` = non-PoE, `1` = 370W, `2` = 740W) — both non-PoE 48GT and 24GT read `0`, so hardware auto-detection inside the kernel driver via `device_type` is impossible. `x204y-cpld.ko` therefore takes read-only module parameter `ports` (default `48`, accepting only `48` or `24` and rejecting invalid values with `-EINVAL`). In userspace, the unified `cx204y-init` trusts `onie_platform` verified against the EEPROM and written by the installers to `/host/machine.conf` (Ubuntu-SONiC) or `/etc/machine.conf` (Ubuntu NOS), matching `24gt`/`48gt` in pure POSIX `sh` (with optional CLI and `/etc/default/cx204y` overrides, removing runtime binary EEPROM parsing and the `python3` runtime dependency) and passing `ports=48|24` to `modprobe x204y-cpld`, with zero SONiC dependencies on both Ubuntu NOS and Ubuntu-SONiC.
- **Unified sysfs layout**: Normalize attribute group prefixes to `X204Y_{SYS,Reset,Sensor,Led,SFP,FAN}` (e.g., `6-0040/X204Y_SFP`, `X204Y_Led`) and update `cx204y-init` and `sonic_platform` in the same repo.
- **Standard Linux hwmon ABI**: Replace deprecated `hwmon_device_register()` with `hwmon_device_register_with_info()` under device name `x204y_cpld`, exposing:
  - `temp1_input` (`AC5X_LM75` unsigned byte `0..255` × 500 m°C, avoiding signed overflow above 63.5°C) + `temp1_label` (`LM75B / AC5X`);
  - `fan1..N_input` (`FAN{1..3}_OUTLET_RPM` × 60 RPM) + `fan1..N_label` (`Fan 1..3`), where `N = (FAN_NUM == 2) ? 2 : 3` (register `0x24` reads `0` on 48GT → 3 fans, `2` on 24GT → 2 fans).
  - This removes the legacy `/usr/local/bin/sensors` wrapper completely and enables standard `lm-sensors` on Ubuntu NOS as well as `sensors` / `show environment` on Ubuntu-SONiC.
- **Hardware validation**: Verify CPLD sysfs attributes, module parameter validation, SFP TX control, LEDs, and standard hwmon fan/thermal readings on both CX204Y-48GT and CX204Y-24GT units.

### 4.2 Multi-Binary Package Split

One source package (`platform-modules-asterfusion-ac5x`) builds three cleanly layered binary `.deb` packages:

| Binary Package | Arch | Dependencies & Conflicts | Contents | Ubuntu-SONiC Install Stage | Manual APT Installation on Ubuntu NOS |
|---|---|---|---|---|---|
| `asterfusion-ac5x-modules-7.0.0-1002-sonic` | `arm64` | `Depends: linux-image-7.0.0-1002-sonic`; `Conflicts/Replaces` legacy `asterfusion-cx204y-modules-*` | `mvcpss.ko`, `x204y-cpld.ko`, `depmod` postinst/postrm | `INSTALLS` (image build time) | Pulled automatically via board package |
| `asterfusion-ac5x-dtb` | `arm64` | No kernel ABI dep; `Conflicts/Replaces` legacy `sonic-platform-asterfusion-dtb` | `/boot/ac5-98dx35xx-asterfusion-cx204y-48gt.dtb` | `INSTALLS` (GRUB reads DTB before boot) | Pulled automatically via board package |
| `platform-modules-asterfusion-cx204y` | `arm64` | Depends on both packages above; `Conflicts/Replaces` legacy `sonic-platform-asterfusion-x204y-48gt` and `sonic-platform-asterfusion-x204y-24gt` | Unified `/usr/sbin/cx204y-init` (pure POSIX `sh` with no `python3` runtime dependency; reads `onie_platform` from `/host/machine.conf` or `/etc/machine.conf` to select `48\|24` and symlink `/etc/fw_env.config` when present, with optional `/etc/default/cx204y` override), single `/usr/lib/systemd/system/cx204y-platform-init.service`, unified `sonic_platform` wheel (determining copper port count at runtime via `sonic_py_common.device_info.get_platform()` without `board.py.in` templating; identical copy staged under both platform dirs) | `LAZY_INSTALLS` (single package mapped to both `arm64-asterfusion_cx204y_48gt_d-r0` and `arm64-asterfusion_cx204y_24gt_c-r0`) | Single primary `apt install` target for both 48GT and 24GT |

> [!NOTE]
> - The identical ~11 KB `sonic_platform` wheel is staged under both `/usr/share/sonic/device/arm64-asterfusion_cx204y_48gt_d-r0/` and `.../arm64-asterfusion_cx204y_24gt_c-r0/` rather than cross-directory symlinks because SONiC `pmon` bind-mounts only the active `/usr/share/sonic/device/<platform>` directory to `/usr/share/sonic/platform` (cross-directory symlinks would dangle inside the container). The `nos` PPA `device-data` package contains zero `.whl` files, so there is no file collision.
> - The vendored `ac5-98dx25xx.dtsi` and `ac5-98dx35xx.dtsi` files are verbatim copies from Linux 7.0 and must be re-synced on future `linux-sonic` major kernel bumps.

**Manual installation differs from image first boot.** The APT behaviour in the table assumes matching versions are available from configured repositories. The Ubuntu NOS ARM64 image preinstalls the legacy `device-data` package and the DTB at build time and stages the kernel modules and board package with `apt-get download`. `firstboot.sh` installs staged packages with `dpkg -i`, which does not fetch missing dependencies. Both staged packages must match the preinstalled DTB version. The Ubuntu-SONiC trial image built before the rename preinstalls `device-data`, modules and the DTB, then installs the board package from a local APT repository at first boot with `Install-Recommends` disabled. Both image pipelines must check before release that all first-boot dependencies are preinstalled or shipped with the image.

### 4.3 Integration into `canonical/sonic-buildimage` & Smooth Cutover

- `platform/marvell-prestera/platform-asterfusion.mk` fetches all three packages via `SONIC_ONLINE_DEBS`, adding modules + DTB to `$(SONIC_ONE_IMAGE)_INSTALLS` and the single board package `platform-modules-asterfusion-cx204y` (with multi-value `_PLATFORM = arm64-asterfusion_cx204y_48gt_d-r0 arm64-asterfusion_cx204y_24gt_c-r0`) to `$(SONIC_ONE_IMAGE)_LAZY_INSTALLS` (`slave.mk:1669` and `sonic_debian_extension.j2:861-880` natively stage one `.deb` into `platform/common/` and symlink it into each platform directory; see `sonic-platform-arista-all` in `platform/broadcom/platform-modules-arista.mk:19`). The companion `platform-asterfusion.dep` must declare `_CACHE_MODE := GIT_CONTENT_SHA` (without `SPATH`) for each deb so `slave.mk` triggers online download rules cleanly.
- Keep `local-debs/` ignored via each developer's local `.git/info/exclude` rather than modifying tracked `sonic-buildimage/.gitignore` in the CX204Y integration PR.
- **Decision: use packages from the standalone repositories from the first CX204Y merge.** Do not import `sonic-platform-asterfusion/` or temporarily copy the 42 device files for the two boards into `sonic-buildimage`. The image and ONIE installer use the same `sonic-device-data` deb (Section 3.4) so their configurations cannot drift and there is no temporary copy to remove.
- **Merge criteria**: local debs can be used for integration before the new `sonic-device-data` release. Before merging CX204Y support, pin the three AC5X packages and the full data package built from `canonical/device-data` with both boards in the `nos` PPA. Repeat validation with the published packages. The Dell platform module migration is not a prerequisite.
- **Zero-disruption cutover**: keep existing `asterfusion-cx204y-modules` (`1.0.3`) and `sonic-dell-platform-modules` (`2.0-8~...`) published in `nos` PPA until both product lines have migrated and verified the new packages.

### 4.4 Default boot path for CX204Y

**Decision.** For Resolute arm64 on the CX204Y-48GT and 24GT, the ONIE installer builds a full `grubaa64.efi` using the patched `grub-efi-arm64-bin` modules (`2.14-2ubuntu1+cx204y1`) bundled in the image from the `nos` PPA. It installs the file at the existing default U-Boot path on the EFI System Partition. Shipping the deb alone is insufficient. The installer must not fall back to the installation environment's GRUB modules. GRUB loads the DTB from the AC5X package, the original PE/zboot `vmlinuz` from the `linux-sonic` package with the EFI stub fixes, and the initrd. Keep `efi=noruntime` and leave the VS gzip conversion unchanged and limited to VS.

**Installation constraint.** Before partitioning, verify read-only that U-Boot already loads `EFI/SONiC-OS/grubaa64.efi` from the first eMMC partition. Reuse that path, replacing the EFI executable and menu without rewriting the SPI environment. Stop before partitioning on a mismatch. Completing the menu after a failure does not qualify as an end-to-end ONIE install of a patched image.

**48GT hardware evidence.** With the factory ONIE 2023.05 configuration, BusyBox 1.25.1 reported `End of range reached` after writing the first 4 KiB block. The configuration allows one block for a 64 KiB environment. With a temporary 64 KiB logical block size in Rescue, the same tool added, read back and deleted a test variable. After deletion, all 4 MiB matched the image at Rescue entry byte for byte. In the preceding Ubuntu SONiC write test, `libubootenv` sorted the variables by name and the resulting environment matched the backup taken before the failed installation byte for byte. Both tests preserved all 55 original values. Only bytes in the first physical block of the environment changed. Neither test covered changes spanning blocks, power loss or the 24GT. The installer still checks the environment read-only.

**Rationale and acceptance.** GRUB 2.04 cannot load this zboot kernel, and unpatched 2.14 crashes in `net.mod` under the vendor's U-Boot. Manually loading the patched EFI file reached login on a 48GT, but did not test the default installation path. On each model verify that the kernel matches the file in the deb byte for byte, that the EFI file uses the patched modules and that the switch boots into SONiC after ONIE installation without manual intervention.

**Decision: installation through ONIE is mandatory.** CX204Y switches running an earlier test image or AsterNOS must boot into ONIE for a fresh installation. In-place bootloader migration from either system is unsupported. Updating the GRUB menu alone leaves the existing EFI file in place, and the old GRUB may not load the original PE/zboot kernel. The installer must reject such attempts before modifying the disk or boot configuration and direct the operator to install through ONIE.

### 4.5 CX204Y U-Boot environment: read-only installation and shared runtime layout

**Decision.** Ubuntu NOS and Ubuntu-SONiC reuse the firmware's existing EFI path and let GRUB select the OS. They share board layout data and runtime configuration logic, not GRUB menus or partitioning code. Installation, upgrades, rollback and platform initialisation must not automatically write to SPI. Changing the firmware boot target is out of scope.

- **Both installers.** When installing from ONIE, verify the CX204Y model against the EEPROM even if ONIE reports a known platform. Accept only the factory alias or a supported platform matching the EEPROM. Before the first disk change, check the target eMMC, ONIE-BOOT, `bootcmd`, `bootefi`, `kernel_addr_r` and `efi_image`, and the ESP. If ONIE already mounted the ESP at `/boot/efi`, verify the source, VFAT type, read-write mount state and EFI directory without writing or mounting it again. Otherwise, mount it read-only as VFAT and unmount it. Use those same devices for partitioning and bootloader installation. Do not select a disk again by partial label or reread the firmware when generating the menu. Stop on ambiguous identification, a read failure or a path mismatch. Do not attempt a corrective write. Factory ONIE on the 48GT reads the environment correctly with its own configuration, so installation does not require `fw_env` from the new OS. Comparing only `efi_image` after a write cannot establish success: the original value may already match and a failed operation may have modified part of the environment. Other UEFI platforms are unaffected.
- **`canonical/device-data`.** Provide `asterfusion/<platform>/fw_env` for each verified board and install it as `/usr/share/sonic/device/<platform>/fw_env`. Store only the layout, not variable values, flash dumps or executable scripts. This file is an addition to the 42 baseline files in Section 3.4. If independent checks confirm identical layouts, use a relative symlink from the 24GT to the 48GT file in the source tree. Dereference it during packaging so each platform has a regular file.
- **`canonical/platform-modules-asterfusion-ac5x`.** Trust `onie_platform` verified against the EEPROM and written by the installers to `/host/machine.conf` (SONiC) or `/etc/machine.conf` (Ubuntu NOS); `cx204y-init` does not re-verify the EEPROM, maintain a second board allowlist, or select SPI via a port-count override. When `/usr/share/sonic/device/<onie_platform>/fw_env` exists and `/etc/fw_env.config` does not yet exist, `cx204y-init` symlinks `/etc/fw_env.config` to it so administrators can use the standard commands while preserving any existing administrator configuration; missing `machine.conf`, unmapped aliases, or platforms without a `fw_env` file (currently 24GT) are skipped silently. Following other `marvell-prestera` platforms, this adds no `prerm` cleanup script, runtime state file, separate Python program, dpkg triggers, configuration copy, or SPI access at boot. Updates to the data package affect the default configuration immediately, so verify the layout against the actual MTD before release. Both read and write tools use that default. Check U-Boot fallback behaviour when the GRUB configuration is missing.

**Platform package dependencies in the trial.** Follow upstream platform packaging: do not add `Depends`, `Recommends` or `Suggests` on `sonic-device-data` or `libubootenv-tool` to the AC5X board package. Both products should include and verify the data and tools explicitly at image build time. A matching package name does not guarantee a `fw_env` file for the target board. Keep exact version dependencies among the three AC5X packages.

**Tested 48GT layout.** `/dev/mtd0 0x3f0000 0x10000 0x10000` uses a 64 KiB logical block; the physical erase size remains 4 KiB. This layout passed hardware writes on the same 48GT under both factory ONIE and Ubuntu SONiC. Do not write with the factory four-field file ending in `0x1000`: this BusyBox version fails after writing the first block. Ubuntu and BusyBox assign different meanings to `-f`; do not copy commands between them.

**End-to-end acceptance, 2026-12-30.** Entered ONIE Rescue from [restored AsterNOS](../2026-12-30-cx204y-factory-backup-restore-en.md#6-restoring-the-same-unit-after-grub-214-and-a-32-gib-p3). Image `HEAD.0-dirty-20261230.171124` used base `9ae531b7d1` and SONiC trial patches 01–03. The local host rebuilt `sonic-device-data 2.1.0` from its source package and cross-built the three AC5X `2.0.2` packages. The ARM64 server built the Dockerfile/supervisord image incrementally with local files in place of the PPA. Repackaging on the server changed only `installer/platform.conf`, not `fs.zip`. Final `.bin` SHA-256: `6e468b32357b457df7718c675a0fff88b48446e95ef24124a11e83ba5500c568`.

- The complete installer exited 0 without manual completion. GRUB 2.14 booted the original PE/zboot kernel `7.0.0-1002-sonic` by default. Two full 4 MiB NOR reads after installation and two more after first boot matched the pre-test state. The installed init script matched the tested source and the default link pointed to the 48GT device data.
- After a RAM-file rehearsal, `libubootenv-tool 0.3.5-0.2` added and removed a temporary non-boot variable through the default configuration (no `-c`). Both hardware writes returned 0 with empty stderr. The count went from 55 to 56 and back to 55. At each step the environment CRC was valid, the firmware region was unchanged and the entire chip matched the independent prediction. Removal restored the pre-test bytes exactly. A normal reboot changed the boot ID; the default link, two NOR reads, services, ports and hardware monitors passed again.

**Not covered.** Hardware installation and boot of the simplified `machine.conf` / `device_info.get_platform()` stack (`2.0.2` removing duplicate EEPROM parsing and `2.0.3` adding the `/etc/fw_env.config` symlink), the cleaned 42-file `device-data` baseline, and the tightened `platform_cx204y.conf` / `install.aarch64.sh` boot-path checks (the 2026-12-30 hardware acceptance used the pre-cleanup builds; the updated versions are currently verified only by local offline cross-builds, GitHub Actions source-package checks, `stage.py` packaging tests, and `dash`/`busybox ash`/Python simulation), live PPA upgrade and rollback, cold builds, power loss, long variable writes spanning erase blocks, the mismatch path on hardware and a full Ubuntu NOS deployment remain untested. Verify the 24GT layout and tools independently before enabling access. Both products must leave partitioning untouched on mismatch and preserve all SPI bytes while booting the intended OS on success. Hardware writes require separate authorisation. The installer fixes can ship without the runtime configuration.

---

## 5. Lightweight Dev, Integration & Launchpad Release Workflow

### 5.1 Observed Launchpad Latency & Positioning

Actual Launchpad API records for `ppa:tor-networking-team/nos` (`private: False`, `require_virtualized: True`, `relative_build_score: 0`) show where time is actually spent:

| Representative Build | Queue Wait (`WAIT`) | Build Time (`BUILD`) | Publisher Lag | Total |
|---|---:|---:|---:|---:|
| `asterfusion-cx204y-modules` 1.0 – 1.0.3 (arm64, direct `dput`) | 9s – 36s | 4m39s – 55m48s | **10m11s – 41m29s** | 23m – 66m |
| `grub2-unsigned` 2026-12-11 (amd64) | **4h 22m** | 32m | — | ~5h |
| `grub2` 2026-12-10 (arm64 / amd64) | **2h 53m / 11h 39m** | 7m / 33m | — | 3h – 12h |
| `switchdevd` 2026-12-03 (amd64) | **37h 00m** | 5m | — | 37h |

Two operational conclusions follow:

1. **Decouple daily iteration from Launchpad releases**: filing an internal ticket to raise `relative_build_score` on `ppa:tor-networking-team/nos` is strongly recommended to curb 3h–37h queue spikes while staying public, **but it does not remove the 20–40 minute PPA Publisher batch lag**. Private PPAs break public CI and anonymous `apt`/`curl`, and a self-hosted APT repo is unnecessary overhead while the rest of the team's packages live in `nos` PPA.
2. **Keep repo CI minimal**: each public platform-modules repository only runs `packaging-check.yml` (`dpkg-buildpackage -S -d -uc -us`), without PR-time binary builds or reproducible-build infrastructure.

**Why `sonic-buildimage` uses `SONIC_ONLINE_DEBS` instead of global APT sources**: Ubuntu NOS adds `ppa:tor-networking-team/nos` to APT sources directly, whereas `canonical/sonic-buildimage` consumes PPA packages via explicit `SONIC_ONLINE_DEBS` URLs for three reasons: (1) **explicit version pinning** — builds pin exact versions in git and `SONIC_DPKG_CACHE` instead of silently floating as the PPA updates; (2) **blast-radius isolation** — the same `nos` PPA also hosts `socat`, `grub-efi-*`, and `linux-sonic` (`+cx204y1`) packages that would hijack unrelated SONiC platforms (`vs`, `broadcom`, etc.) if added globally to APT; and (3) **`LAZY_INSTALLS` alignment** — platform packages are staged as raw `.deb` archives under `platform/common/` for first-boot installation rather than `apt-get install` into the shared rootfs. Because Launchpad PPA removes superseded binaries from both `Packages.gz` and `pool/`, keeping daily development isolated off `nos` PPA (via the local loops below or personal PPAs, or promoting to a dedicated `nos-stable` PPA if needed later) is what preserves build stability for both products.

### 5.2 Overriding PPA URLs via `rules/config.user`

In `sonic-buildimage`, `Makefile.work` only forwards an explicit allowlist of variables into the Docker slave container, so passing custom variables on the host `make` command line is silently ignored. The zero-boilerplate override entry point is gitignored `rules/config.user`, which `slave.mk:159` includes directly inside the container before `platform/*/rules.mk` (`slave.mk:299`).

Each `*-ppa.mk` defines overridable defaults with `?=`:

```makefile
ASTERFUSION_AC5X_PPA_URL ?= https://ppa.launchpadcontent.net/tor-networking-team/nos/ubuntu/pool/main/p/platform-modules-asterfusion-ac5x
ASTERFUSION_AC5X_VER     ?= 2.0.0~ubuntu26.04.1
```

All PPA packages set `$(deb)_SKIP_VERSION = y` so `curl` at `slave.mk:755` bypasses `buildinfo` version hooks and supports `file://` URLs directly.

### 5.3 Three Feedback Loops

- **Loop A — Local Build → Switch Verification (~5s build, <1m to switch, no Launchpad)**:
  - **Native x86_64 cross-build (preferred over QEMU emulation)**: For `arm64` packages, running `apt-get` and compilation under QEMU user-mode is too slow for daily Loop A iteration. Instead, add a standard `DEB_BUILD_ARCH != DEB_HOST_ARCH` guard in `debian/rules` (setting `ARCH=$(DEB_HOST_ARCH_CPU) CROSS_COMPILE=$(DEB_HOST_GNU_TYPE)-`, a complete no-op on native arm64 hosts and Launchpad buildd). Inside a native x86_64 Ubuntu 26.04 container with `gcc-aarch64-linux-gnu`, unpack the `nos` PPA arm64 `linux-sonic-headers-7.0.0-1002` and `linux-headers-7.0.0-1002-sonic` `.deb`s and recompile only the two host tools `scripts/basic/fixdep` and `scripts/mod/modpost` with host x86_64 `gcc` (using `-I$K/scripts/include -I$K/scripts/mod`, omitting `-I$K/include` so kernel headers do not shadow libc types under GCC 15 C23; takes <1s). A full cross-build producing all three arm64 `.deb`s completes in **~5 seconds** (`amd64` packages build natively in the container).
  - **debhelper 13 `-nc` stamp caveat**: Running `dpkg-buildpackage -b -nc` directly hits `debian/debhelper-build-stamp` and silently skips `override_dh_auto_build` (edits to Python/DTS/C will not enter the `.deb`). Always run `rm -f debian/debhelper-build-stamp` before `dpkg-buildpackage -b -nc -uc -us` (in the cross-build container, pass `-d -aarm64` as well to skip host `Build-Depends` checks against the unpacked arm64 headers; ~3s incremental rebuild for userspace while kbuild skips unchanged `.ko` objects).
  - **In-place `sonic_platform` wheel hot-swap on a live SONiC switch**: Both SONiC's `pmon` (`dockers/docker-platform-monitor/start.sh`) and `cx204y-init` reference the fixed `sonic_platform-1.0-py3-none-any.whl` filename and skip reinstall when `sonic_platform` is already installed (upstream assumes full-image upgrades and avoids a 5–7s delay on every `pmon` restart). Neither `cx204y-init` nor `pmon` needs modification; when hot-swapping Python edits live during Loop A, run `pip3 install --no-index --no-deps --force-reinstall` manually (adding `--break-system-packages` inside `pmon`).
- **Loop B — Local `.deb` → Full `sonic-buildimage` Image Test (2–3m, no Launchpad)**:
  - Drop the `.deb` files from Loop A into `<sonic-buildimage>/local-debs/` (excluded locally via `.git/info/exclude`; mounted at `/sonic/local-debs` inside the slave container).
  - Remove stale target `.deb`s in `target/debs/resolute/` and add 3 lines to `rules/config.user` (**must set `SONIC_DPKG_CACHE_METHOD = rcache` or `none`** so `LOAD_CACHE` at `slave.mk:749` does not overwrite local packages and `SAVE_CACHE` does not pollute shared cache):
    ```makefile
    ASTERFUSION_AC5X_PPA_URL = file:///sonic/local-debs
    ASTERFUSION_AC5X_VER     = 2.0.0
    SONIC_DPKG_CACHE_METHOD  = rcache
    ```
  - Rebuild the image target incrementally (only `build_debian.sh` and image packing re-run). Remove the 3 lines when done. For remote/Testflinger test runs before merge, point `*_PPA_URL` at a personal test PPA.
- **Loop C — Final Release → `nos` PPA → 1-Line Bump PR in `sonic-buildimage` (once per change)**:
  - Merge PR in `platform-modules-*` → bump `debian/changelog` (`3.0 (native)`) → push tag.
  - Run the release helper in the background: `code_import.requestImport()` → wait for import → `recipe.requestBuilds()` → poll buildd and target `.deb` URLs until **HTTP 200** → print the exact `*_VER` for `.mk`.
  - Open a 1-line version bump PR in `canonical/sonic-buildimage` for green public CI.
  - *Emergency escape hatch*: if Code Import stalls during a hotfix, `3.0 (native)` allows local `dpkg-buildpackage -S && debsign && dput ppa:tor-networking-team/nos *.changes` directly into buildd (push the matching commit/tag to GitHub and increment `debian/changelog` above it on the next Recipe build per `X~ubuntu26.04.1 < X`).

### 5.4 Helper Tooling Location: `canonical/networking-skills`

Keep all local-iteration and Launchpad-trigger scripts out of public `platform-modules-*` repos and `sonic-buildimage`. Package them as a focused skill (e.g., `nos-platform-modules`) inside internal `canonical/networking-skills` so both agents and engineers via plain Python CLI share deterministic tooling:

1. **Local dev helper**: incremental container `.deb` build → stage into `local-debs/` → toggle/restore `rules/config.user` override block (with `rcache`) and clean stale deb targets.
2. **`lp-release` helper**: `launchpadlib` driver for `requestImport()`, `requestBuilds()`, queue status logging, and HTTP 200 publication wait.
3. **Emergency `dput` guard**: verifies version monotonicity against current PPA publications (preventing `~ubuntu26.04.1` version regressions) before signing and uploading.

---

## 6. Ubuntu NOS vs. Ubuntu-SONiC Userspace Conflict Resolutions & Rationale

### 6.1 Overarching Principle: Unified Hard Baselines, Tailored Packaging Hygiene

The 9 userspace conflict items across Dell and Asterfusion CX204Y are divided into two tiers; **Dell and CX204Y are intentionally NOT forced into identical internal implementations for cosmetic symmetry**:

- **Hard cross-product baselines (enforced uniformly across all repos)**: zero `dpkg` file conflicts, zero runtime failures on Ubuntu NOS (no crash on missing SONiC tools or MPLS kernel modules), chroot-safe `postinst`, non-root Rock EEPROM read permissions, and zero SONiC packages in `Depends`.
- **Packaging hygiene & path conventions (tailored by upstream provenance)**: CX204Y is a clean team-maintained repository with no upstream merge burden, so it follows Debian Policy cleanly (`/usr/sbin`, `dh_installsystemd`, no `override_dh_usrlocal`); Dell mirrors upstream `sonic-buildimage` monthly, so where upstream paths cause zero functional conflict on Ubuntu NOS, retaining upstream layout avoids fragile path rewrites and ongoing merge debt.

### 6.2 Conflict Resolution Summary

| # | Conflict Item | Dell Resolution | CX204Y Resolution | Status |
|---|---|---|---|---|
| 1 | **`sensors` binary path collision** | Delete `/usr/bin/sensors` across all 17 boards that ship it (`s6000` never shipped one) | Delete `/usr/local/bin/sensors` and `*_sensors.py`; expose standard hwmon ABI from `x204y-cpld.ko` | Decided |
| 2 | **Unconditional `sonic-cfggen` / `pip3` in init scripts** | Guard `install_python_api_package()` in `*_platform.sh` with `command -v sonic-cfggen` | Guard wheel installation in `cx204y-init` with `command -v sonic-cfggen` | Decided |
| 3 | **`/usr/local/{bin,sbin}` vs. `/usr/{bin,sbin}`** | **Keep upstream `/usr/local/bin` + `override_dh_usrlocal:`** (no path rewriting) | Install sole script at `/usr/sbin/cx204y-init` and drop `override_dh_usrlocal:` | Direction set (confirm PPA acceptance in Phase 2) |
| 4 | **`postinst` service control & chroot safety** | Keep all 18 existing `postinst` scripts; add `[ -d /run/systemd/system ]` and kernel-version/`System.map`-guarded `depmod` | Use `dh_installsystemd`; mask `watchdog-control.service` only when systemd is active and the unit file exists | Decided |
| 5 | **MPLS modules & sysctl in `cx204y-init`** | N/A | Fault-tolerant `modprobe` (apply `sysctl \|\| true` only when both modules load) | Decided |
| 6 | **Systemd unit install path & ordering** | Move destination to `/usr/lib/systemd/system/` via `debian/*.install` only; keep original `Before=` | Install under `/usr/lib/systemd/system/`; keep `Before=config-setup.service` | Decided |
| 7 | **System conffile ownership (`/etc/fancontrol`)** | Shared package does not own `/etc/fancontrol`; ship under example/device path | N/A | Direction set (confirm Ubuntu NOS hook in Phase 2) |
| 8 | **Non-root permissions (Rock daemons)** | Retain `s5232f` EEPROM permission fix | Retain `chmod 0444` on `7-0050/eeprom` in `cx204y-init` | Decided |
| 9 | **`sonic_platform-*.whl` runtime dependencies** | Install under `/usr/share/sonic/device/<platform>/` with no SONiC `Depends` | Stage identical wheel copy under both 48GT/24GT platform dirs with no SONiC `Depends` | Decided |

### 6.3 Item-by-Item Trade-Offs & Why Alternatives Were Rejected

1. **`#1` `sensors` binary path collision (Option 1: neither repo ships `sensors`; CX204Y exports hwmon ABI)**
   - **Evidence & impact**:
     - *CX204Y*: SONiC host already ships `/usr/bin/sensors` via `rules/docker-platform-monitor.mk:75` (`cmd_wrapper` → `docker exec pmon sensors`). The old `/usr/local/bin/sensors` hijacked it via `$PATH` and failed because Ubuntu 26.04 has no `python` binary. Exporting standard `temp1_input` / `fan1..N_input` directly from `x204y-cpld.ko` was verified on live hardware: both `sensors` and `show environment` on SONiC display the MDIO PHY, AC5X temperature, and all fans, and `lm-sensors` works natively on Ubuntu NOS.
     - *Dell*: Auditing all 17 `scripts/sensors` files across the 18 Dell boards (`s6000` never shipped one) splits them into three groups: `s6100`/`z9100` (the only Dell models in `sonic-mgmt` `sku-sensors-data.yml`) already ran only `docker exec pmon sensors` (**0 behavioral change**); `e3224f`/`n3248pxe`/`n3248te`/`s3248t` have `sensors.conf` for standard hwmon and their `platform_sensors.py` had a broken `#!/usr/bin/python` shebang on 26.04 (removal restores clean standard output); the remaining 11 BMC/IPMI models (`s5212f`/`s5224f`/`s5232f`/`s5248f`/`s5296f`/`s5448f`/`z9264f`/`z9332f`/`z9432f`/`z9664f`/`z9864f`, no `sensors.conf`) drop IPMI chassis temp/fan/PSU lines from `show environment` (leaving CPU `coretemp`), while `show platform temperature`/`fan`/`psustatus` (via `sonic_platform` API), `pmon` daemons, and `sonic-mgmt` `test_sensors.py` are completely unaffected, and Ubuntu NOS operators query BMC sensors with `ipmitool sdr list`.
   - **Why Option 2 (patching SONiC's `pmon` `cmd_wrapper` or `show environment` to conditionally call `platform_sensors.py`) was rejected**: It requires carrying Resolute-specific patches in SONiC's generic `show`/`pmon` wrappers solely to duplicate IPMI text already served by `show platform *`, blurs the clean boundary where `show environment` / `sensors` covers standard `lm-sensors` hwmon, and increases upstream sync surface.

2. **`#2` Unconditional `sonic-cfggen` / `pip3` in init scripts (runtime guard)**
   - **Evidence**: `cx204y-init` runs under `set -eu` and exits 127 on Ubuntu NOS without a guard, leaving the unit `failed`; Dell's `*_platform.sh` `install_python_api_package()` lacks `set -e` but emits stderr noise and risks non-zero exit codes. Guarding both with `if command -v sonic-cfggen >/dev/null 2>&1` keeps both product lines clean.
   - **Why splitting into separate `-nos` and `-sonic` packages was rejected**: Doubling the binary package count (18 → 36 for Dell) just to isolate a few shell lines adds heavy packaging and testing matrix overhead with no functional benefit over a runtime guard.

3. **`#3` `/usr/local/{bin,sbin}` vs. `/usr/{bin,sbin}` (intentionally NOT unified: `/usr/sbin` for CX204Y, upstream `/usr/local/bin` for Dell)**
   - **Evidence**: CX204Y's sole script `cx204y-init` has zero external hardcoded callers, making `/usr/sbin/cx204y-init` (dropping `override_dh_usrlocal:`) zero-risk and Debian Policy §9.1.2 compliant. By contrast, a codebase audit for Dell revealed hardcoded `/usr/local/bin/` references far beyond the 27 `.service` files — including SONiC's `files/build_templates/docker_image_ctl.j2:398` (`PSENSOR="/usr/local/bin/platform_sensors.py"`), Dell `s3248t`/`s5448f`/`z9664f` `platform-modules-*.sh`, `s6100/sonic_platform/component.py` and `s6100_*.sh`, plus `pddf-platform-init.service` invoking SONiC's `/usr/local/bin/pddf_util.py` (not owned by the Dell package, so blind rewriting breaks PDDF).
   - **Why build-time rewriting or `henrymao-zz` patch `0004` to move Dell to `/usr/bin` was rejected**: Keeping `/usr/local/bin` + `override_dh_usrlocal:` causes zero functional conflict on Ubuntu NOS while avoiding cross-repo broken paths and monthly upstream merge debt (Phase 2 only confirms that Ubuntu NOS PPA acceptance does not hard-reject `/usr/local/`).

4. **`#4` `postinst` service control & chroot safety (unified baseline, minimal-diff implementation)**
   - **Separate installation from startup.** All 18 upstream Dell `postinst` scripts assume systemd is running, and 17 call `depmod -a` with no ABI. Check for the target kernel’s `System.map` before updating its module index. Use `dh_installsystemd` to enable just the original primary services and two selected helpers. Keep the live start order and non-blocking options in `postinst`. Avoid duplicate SysV starts and do not automatically start PDDF or SSD monitors. CX204Y masks `watchdog-control.service` only when systemd is active and the unit exists.
   - **Dell module paths and indexes:** keep upstream `INSTALL_MOD_PATH` so `modules_install` stages modules under `lib/modules/` in each package. Resolute’s `dh_installmodules` scans only this location and generates the `depmod` snippets for `postinst` and `postrm`. Add `dh-sequence-movetousr` to `Build-Depends` so `dh_movetousr` moves the modules to `/usr/lib/modules/<ABI>/extra/` after the scan. Do not maintain separate `depmod` calls in 18 scripts.
   - **Acceptance:** inspect the generated scripts and offline enablement links per board. Exercise environments with and without `sonic-cfggen` and `pip3`. Reproduce the SONiC `LAZY_INSTALLS` trial install and `dpkg -P` cycle and verify that the module index no longer references removed files. A successful offline installation does not demonstrate hardware startup.

5. **`#5` MPLS modules & sysctl in `cx204y-init` (CX204Y only: fault-tolerant loading)**
   - **Evidence**: Using `if modprobe mpls-router 2>/dev/null && modprobe mpls-iptunnel 2>/dev/null; then sysctl -w net.mpls.platform_labels=1048575 || true; fi` skips cleanly on Ubuntu NOS kernels without MPLS modules instead of aborting `set -eu` hardware init, while preserving SONiC boot behavior identically.
   - **Why splitting MPLS out into a separate SONiC-only unit/package was rejected**: Maintaining a dedicated systemd unit or extra package for 3 lines adds unnecessary operational complexity.

6. **`#6` Systemd unit install path & ordering (both repos install to `/usr/lib/systemd/system/` and keep original `Before=`)**
   - **Evidence**: systemd silently ignores missing `Before=` targets (`Before=config-setup.service` on CX204Y; `Before=pmon.service determine-reboot-cause.service` on Dell), making them harmless on Ubuntu NOS.
   - **Why Dell migrates units here even though `#3` keeps `/usr/local/bin`**: Unlike binary paths, systemd resolves unit names identically across `/etc/systemd/system` and `/usr/lib/systemd/system` (including drop-in directories `/usr/lib/systemd/system/<unit>.d/`). Changing only `debian/*.install` for all 27 `.service` units, 1 `.timer` (`s6100-ssd-monitor.timer`), and 4 `systemd-reboot.service.d/override.conf` drop-ins keeps all upstream unit files at 0 diff, carries zero hardcoded-path risk, and keeps `/etc/systemd/system` clean for local administrator overrides.

7. **`#7` `/etc/fancontrol` ownership (Dell `n3248te` only: shared package does not own `/etc/fancontrol`)**
   - **Evidence**: Audit confirmed neither upstream Dell nor `device/dell/` ships `/etc/fancontrol` (SONiC `pmon` copies it from `/usr/share/sonic/platform/fancontrol`); `henrymao-zz` commit `c4d8c8cc` added `/etc/fancontrol` specifically for Ubuntu NOS `n3248te`. Ship it under an example or device path (e.g., `/usr/share/doc/platform-modules-n3248te/examples/fancontrol` or `/usr/share/sonic/device/x86_64-dellemc_n3248te_c3338-r0/fancontrol`), finalizing the Ubuntu NOS activation hook with `henrymao-zz` in Phase 2.
   - **Why shipping `/etc/fancontrol` directly was rejected**: Owning `/etc/fancontrol` directly risks `dpkg` conffile conflicts with the system `fancontrol` package or operator customizations and introduces unexpected host state on SONiC.

   - **Validate the N3248TE driver switch separately.** The deferred-probe fix does not depend on the EMC2305 driver choice. Initially keep upstream `emc2305.c` and its build rule rather than importing all eight of Henry’s commits. If switching to the in-kernel driver later, stop building the board copy but retain its source. Address `sonic_platform` hwmon paths and fan control on both products as part of the switch. On N3248TE hardware, check the loaded driver, fan RPM and fault status on first install, reboot, upgrade and rollback, including safe fan speeds if the control service fails to start or rejects its configuration. Until verified, neither switch drivers nor replace the published Ubuntu NOS package with a trial build containing the board driver.
   - **Shipping a module does not establish which driver loads.** In a Resolute amd64 container, overlay each board package on `linux-modules-7.0.0-1002-sonic` (`7.0.0-1002.2`) and run `depmod` followed by `modprobe --show-depends emc2305`. The original SONiC N3248TE `1.1` and trial `2.1.0` N3248TE, N3248PXE, E3224F and S3248T packages all resolved to `kernel/drivers/hwmon/emc2305.ko.zst`, not `extra/emc2305.ko`. This offline check loaded no modules and does not establish runtime behavior on either product. Verify module precedence and actual binding on the target images before release. This batch does not change precedence.

8. **`#8` Non-root permissions (Rock compatibility: retained in both repos)**
   - **Evidence**: Retain both CX204Y `chmod 0444 7-0050/eeprom` and Dell `s5232f` EEPROM permission fixes; both are harmless on Ubuntu NOS.
   - **Why delegating this to SONiC container startup was rejected**: Rock daemons run non-root and cannot `chmod` host sysfs nodes from inside the container; host board init must expose read-only EEPROM access consistently.

9. **`#9` `sonic_platform-*.whl` runtime dependencies (retain wheel with no SONiC `Depends`)**
   - **Evidence**: The wheel is ~11 KB and completely inert on Ubuntu NOS at `/usr/share/sonic/device/<platform>/sonic_platform-1.0-py3-none-any.whl`, installed only inside SONiC (`pmon` or guarded init block).
   - **Why splitting the wheel into a separate `*-sonic` package was rejected**: Avoids doubling the binary package count (18 → 36 on Dell) to save ~11 KB of static disk space.

---

## 7. Migration & Rollout Sequence

Execute in four dependency-ordered phases with zero disruption to active builds or deployed switches:

1. **Phase 0 — Overall Design Alignment**
   - Review this specification and align on the overall architecture: `(Vendor, ASIC)` repository split, branch management (`202605` + `202605_resolute` / `main`), `3.0 (native)` & upstream sync strategy, local iteration / `nos` PPA release strategy, and Section 6 conflict resolutions (leaving only the two Dell-specific Ubuntu NOS confirmations `#3`/`#7` for Phase 2).
   - File an internal ticket to raise `relative_build_score` on `ppa:tor-networking-team/nos`.
2. **Phase 1 — Migrate the three AC5X platform packages for CX204Y**
   - Rename/rebuild `canonical/asterfusion-platform-modules` as `canonical/platform-modules-asterfusion-ac5x` (update LP Code Import URL and Recipe).
   - Land unified `x204y-cpld.ko` (`ports=48|24` + standard hwmon ABI), the 3-package split (single userspace package `platform-modules-asterfusion-cx204y` distinguishing 48GT/24GT at runtime from installer-written `machine.conf` and `device_info.get_platform()`), and Section 6 resolutions (`#1–#6, #8, #9`); validate on both CX204Y-48GT and CX204Y-24GT units under Ubuntu NOS and Ubuntu-SONiC.
   - Deliver the three AC5X packages in this phase. Do not merge an interim CX204Y image that depends on in-tree device data.
3. **Phase 2 — Migrate Dell platform modules and all device data in parallel and integrate the CX204Y image**
   - Bootstrap both upstream-only mirrors as described in Section 3.1. Prepare the data package under Section 3.4 and configure Launchpad Code Import and a recipe once the packaging branch is ready.
   - **Migrate all device data for the CX204Y-48GT and CX204Y-24GT** and publish it alongside data for Dell and other vendors. Verify Ubuntu NOS upgrades, Ubuntu-SONiC image builds, VS profile generation and ONIE installer inputs. Confirm that `syncd` can read the matching SAI configuration for each HwSKU.
   - **Proposed buildimage PR split**: review the global `sonic-device-data` integration (including ONIE inputs and the management container) and generic arm64 UEFI/DTB installer support in parallel. Merge CX204Y support for `marvell-prestera` once both PRs have landed and the criteria in Section 4.3 are met. Verify installation, default boot, platform initialisation and front-panel forwarding on each physical model.
   - Finalize the two remaining Dell-side Ubuntu NOS confirmations with Ubuntu NOS maintainers (`#3` PPA acceptance of `/usr/local/`, `#7` `n3248te` Ubuntu NOS `fancontrol` activation hook).
   - Configure mirror branch protection and scheduled sync separately for both repositories.
   - Create `202605_resolute` in the Dell repository (`3.0 (native)`), merge all valid fixes from `canonical/sonic-buildimage:202605_resolute` and `henrymao-zz/platform-modules` plus Section 6 resolutions (`#1–#4, #6–#9`), wire `~tor-networking-team` LP Code Import + Recipe, and publish to `nos` PPA.
   - **Fourth buildimage PR (Dell, independent)**: switch package sources as described in Section 3.3. Before merging, build the Resolute `amd64` Broadcom image with the published packages. Check the kernel ABI and lazy installation mappings for all 18 platforms, and confirm that the build no longer compiles Dell modules in-tree. Test installation, upgrade and rollback on both products. Verify fan driver binding and safe fan speeds on physical N3248TE hardware.
4. **Phase 3 — Wrap-up & Legacy Cleanup**
   - Add the `nos-platform-modules` skill and CLI helpers to `canonical/networking-skills`.
   - Update the `ppa:tor-networking-team/nos` Description index; once cutover is verified, archive `henrymao-zz/platform-modules` and supersede legacy PPA packages.

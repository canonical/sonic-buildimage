# Platform Modules Source Repository & Dual-Product Packaging Architecture

## 1. Context & Goals

The Canonical ToR Networking team ships two product lines on Ubuntu 26.04 (Resolute):

- **Ubuntu NOS** (`switchdevd` + `device-data` + `ppa:tor-networking-team/nos`): standard Ubuntu hosts install all board-level drivers and initialization packages via `apt install`, without a `sonic-buildimage` build tree.
- **Ubuntu-SONiC** (`canonical/sonic-buildimage`, branch `202605_resolute`): follows the SONiC image build pipeline while sourcing selected base components (kernel, GRUB, platform kernel modules) from `ppa:tor-networking-team/nos` (the `nos` PPA).

Current platform module maintenance has three structural issues:

1. **Diverged Dell platform module copies**: `henrymao-zz/platform-modules` (published to the `nos` PPA for Ubuntu NOS) and in-tree `platform/broadcom/sonic-platform-modules-dell/` in `canonical/sonic-buildimage` (`202605_resolute`) have each accumulated fixes missing from the other (e.g., `202605_resolute` carries non-root EEPROM permissions for `s5232f` and Linux 7.0 adaptations; `henrymao-zz/platform-modules` carries the `/usr/bin/sensors` conflict removal and `n3248te` fancontrol configuration).
2. **Split Asterfusion CX204Y kernel vs. userspace**: kernel modules live in `canonical/asterfusion-platform-modules` (`nos` PPA), while board initialization (`cx204y-init`), DTB, and `sonic_platform` userspace remain in-tree in `sonic-buildimage` PRs #49–#51; installing only the kernel modules package on Ubuntu NOS leaves the board without initialization or DTB.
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
| `canonical/device-data` (proposed) | `device-data` (proposed) | `all` | All vendors, shared profiles and VS | Extract the full `device/` history from `sonic-net/sonic-buildimage` and integrate downstream data from `henrymao-zz/device-data` |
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
    UP["sonic-net/sonic-buildimage<br/>branch: 202605"] -->|GHA filter-repo<br/>fast-forward| DELL_UP["canonical/platform-modules-dell-broadcom<br/>upstream/202605 (read-only)"]
    DELL_UP -->|PR merge| DELL_UB["ubuntu/resolute<br/>3.0 (native)"]
    DELL_UB --> LP_DELL["LP Code Import + Recipe<br/>build_daily=False, {debversion}"]

    UP -->|filter-repo device/| DATA_UP["canonical/device-data<br/>upstream/202605 (read-only)"]
    DATA_UP -->|PR merge| DATA_UB["ubuntu/resolute<br/>Architecture: all"]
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

### 3.1 Dual-Branch Model & Deterministic GHA Subtree Mirroring

The Dell platform module and device data repositories each maintain two protected long-lived branches. The script below uses Dell as the example.

- `upstream/202605`: **read-only upstream mirror branch**. Protected against manual pushes and force-pushes; advanced strictly via fast-forward by the sync workflow.
- `ubuntu/resolute`: **Ubuntu packaging branch**. Branched from `upstream/202605`, holding Ubuntu and Linux 7.0 adaptations as regular git commits; updated by merging `upstream/202605` via PR.

The GHA sync job uses a blobless partial clone (`--filter=blob:none`), batch-fetches only blobs ever referenced under the target subdirectory, and runs `git filter-repo` offline. Local verification confirms this produces byte-for-byte identical commit SHAs to a full clone while skipping hundreds of megabytes of unrelated blobs and avoiding N+1 promisor fetches during `fast-export`:

```bash
UPSTREAM_URL="https://github.com/sonic-net/sonic-buildimage.git"
BRANCH="202605"
SUBDIR="platform/broadcom/sonic-platform-modules-dell"
MIRROR_BRANCH="upstream/${BRANCH}"

# 1. Full commit/tree history, no unrelated blobs, no upstream tags
git clone --filter=blob:none --no-checkout --no-tags \
  --single-branch --branch "${BRANCH}" "${UPSTREAM_URL}" work
cd work

# 2. Batch-fetch missing blobs for the target subdir only (500 OIDs per fetch)
git rev-list --objects --missing=print "refs/heads/${BRANCH}" -- "${SUBDIR}" \
  | awk '/^\?/{print substr($1, 2)}' \
  | xargs -r -n 500 git fetch --no-tags --no-write-fetch-head origin

# 3. Deterministic offline rewrite with pinned git-filter-repo version
git filter-repo --subdirectory-filter "${SUBDIR}" --force

# 4. Strict fast-forward check (never force-push; fail and alert on path renames)
git remote add target "https://x-access-token:${GH_TOKEN}@github.com/canonical/platform-modules-dell-broadcom.git"
if git ls-remote --exit-code --heads target "${MIRROR_BRANCH}" >/dev/null; then
  git fetch --no-tags target "refs/heads/${MIRROR_BRANCH}:refs/remotes/target/${MIRROR_BRANCH}"
  git merge-base --is-ancestor "refs/remotes/target/${MIRROR_BRANCH}" "refs/heads/${BRANCH}"
fi
git push target "refs/heads/${BRANCH}:refs/heads/${MIRROR_BRANCH}"
```

The workflow must **pin the exact `git-filter-repo` version and flags** to guarantee deterministic SHAs over time.

### 3.2 Switching to `3.0 (native)` with Minimal Divergence

Without a separate `pristine-tar` branch, Launchpad `git-build-recipe` runs with `--allow-fallback-to-native` — applying `debian/patches/` and converting the package to `3.0 (native)` anyway. Because upstream `sonic-platform-modules-dell/` already ships its own `debian/` directory, `3.0 (quilt)` provides no `.orig.tar.xz` reuse while imposing manual `quilt refresh` and diff-of-diff PR reviews on every upstream merge. Standardizing on **`3.0 (native)`** allows clean git 3-way merges from `upstream/202605`.

Auditing the actual delta against upstream shows the real code divergence is very small:

- All 4 substantive Dell commits on `202605_resolute` total only **9 files and ~40 changed lines**:
  - Linux 7.0 kernel API fixes (`530a4fdb`): 7 files, `+27/-25` lines;
  - FPGA interrupt flag fix (`0eae6e19`): 1 file (`common/dell_fpga_ocores.c`), `+2/-1` lines;
  - `s5232f` non-root EEPROM permissions (`4c4551f3`, `510f83d9`): 1 file, `+11/-1` lines.
- The 10 per-board `dell_*_fpga_ocores.c` files patched in `henrymao-zz/platform-modules` (`0005`) are overwritten at configure time from `common/dell_fpga_ocores.c`, so only the single `common/` file needs to be modified.
- Dell keeps upstream `/usr/local/bin` paths (with `override_dh_usrlocal:`) while relocating systemd unit destinations to `/usr/lib/systemd/system/` exclusively via `debian/*.install` (see Section 6 `#3` and `#6`), keeping all 27 upstream `.service` files at **0 diff** without fragile build-time path rewriting.

Conversion checklist for `ubuntu/resolute`:

1. Set `debian/source/format` to `3.0 (native)`, delete `debian/patches/`, and commit the Linux 7.0 and `s5232f` fixes directly (full delta remains auditable via `git diff --stat upstream/202605..ubuntu/resolute`).
2. Use a native version in `debian/changelog` (no `-revision`), strictly greater than the existing PPA version `2.0-8~...` (e.g., `2.0.1`, or `2.1.0` under the new source package name), targeting `resolute`.
3. Add `Vcs-Git` / `Vcs-Browser` in `debian/control`; use `KVERSION ?= 7.0.0-1002-sonic` in `debian/rules`.
4. Register a `~tor-networking-team` LP Project, Code Import (`ubuntu/resolute`), and Recipe (`build_daily = False`, `deb-version {debversion}`).
5. Add `.github/workflows/packaging-check.yml` (`dpkg-buildpackage -S -d -uc -us`).

### 3.3 Zero-Conflict PPA Cutover in `canonical/sonic-buildimage`

To **reduce** `sonic-upstream-sync` merge conflicts after moving Dell to the `nos` PPA:

1. **Keep the in-tree directory at 0 diff against upstream**: once the new Dell PPA packages are published and validated, revert `platform/broadcom/sonic-platform-modules-dell/` and `platform/broadcom/platform-modules-dell.mk` in `202605_resolute` to match upstream `202605` verbatim. Future upstream Dell commits will then merge cleanly with zero conflicts.
2. **Add an isolated `platform/broadcom/platform-modules-dell-ppa.mk`**: declare the Dell `.deb` packages via `SONIC_ONLINE_DEBS` with `_PLATFORM` and `$(SONIC_ONE_IMAGE)_LAZY_INSTALLS` (verified supported in `slave.mk:1669`).
3. **Single conditional switch in `platform/broadcom/rules.mk`**:
   ```makefile
   ifeq ($(BLDENV),resolute)
   include $(PLATFORM_PATH)/platform-modules-dell-ppa.mk
   else
   include $(PLATFORM_PATH)/platform-modules-dell.mk
   endif
   ```
4. **Sync audit note**: during monthly `sonic-upstream-sync`, check if upstream added a new Dell SKU to `platform-modules-dell.mk` and mirror it into `platform-modules-dell-ppa.mk` if needed.

### 3.4 Migrate all device data alongside Dell platform modules in Phase 2

Use the workflow in Section 3.1 with `SUBDIR=device` and a separate target repository, provisionally `canonical/device-data`. Advance `upstream/202605` by fast-forward only, preserving the full subtree history. Merge upstream updates into `ubuntu/resolute` by PR. Keep the root `debian/` directory, packaging tools and downstream configurations on that branch. Preserve the vendor directories and symbolic links to `common/` in Git. Dereference links and flatten the vendor level when building the package so multiple platforms can share a single source profile.

Start from `202605` and compare against `202605_resolute`, the CX204Y support branch and `henrymao-zz/device-data` to retain valid configurations from each product. Cover all 18 Dell platforms, including S5232F and S5248F dynamic port breakout and the `l3_ecmp_levels=2` fix in eight TD3 configurations.

**Phase 2 covers all device data for both the CX204Y-48GT and the CX204Y-24GT.** Integrate the complete contents of both platform directories under `device/asterfusion/` on the `ubuntu/resolute` branch. These include HwSKU, port, buffer and QoS data, `sai.profile`, `profile.ini`, ASK/SAI XML and matching `.md5` signatures, and platform files such as `installer.conf`, `platform_asic` and the EEPROM plugin. Use the 48 existing files across both models as a baseline to verify installed paths, contents and permissions. The three AC5X packages continue to supply the kernel modules, DTB, initialisation service and `sonic_platform` wheel. Marvell continues to supply `mrvllibsai`.

The goal is one `Architecture: all` package from the `nos` PPA. Ubuntu NOS installs it via APT and Ubuntu-SONiC installs it at image build time. Both use `/usr/share/sonic/device/<platform>/`. Verify the following in Phase 2.

- `src/sonic-device-data/` lies outside the extracted subtree. Include the required VS HwSKU generator and validators in the packaging workflow. Preserve `lanemap.ini`, `coreportindexmap.ini`, VS profiles and the arm64 VS hard links. Check the validators’ dependencies on `platform/` and the build differences for VPP and Mellanox SIMX.
- `build_image.sh` reads `installer.conf` and `platform_asic` directly. Use the same data version for the ONIE installer and the image, and check the `docker-sonic-mgmt` package dependency.
- Verify upgrades of `device-data` on Ubuntu NOS and replacement of `sonic-device-data` on Ubuntu-SONiC. The packages share many paths, so each file must have a single owner after cutover. Once both products pass validation, keep `device/` in `202605_resolute` aligned with upstream and maintain downstream board changes in the separate repository.

---

## 4. Asterfusion AC5X (`platform-modules-asterfusion-ac5x`): Unified Driver & Multi-Binary Packaging

The public reference repo `asterfusion/asternos_patches` is frozen at `202311`, copy-pastes full driver and userspace trees across 19 arm64 boards (including build artifacts and a binary DTB), and is not a viable continuous upstream. `canonical/platform-modules-asterfusion-ac5x` (renamed/rebuilt from `canonical/asterfusion-platform-modules`, `3.0 (native)`, branch `main`) serves as the clean team-owned upstream.

### 4.1 Unifying `x204y-48gt` and `x204y-24gt` CPLD Drivers

`x204y-48gt.c` and `x204y-24gt.c` are each 707 lines and differ only in port offset (`49` vs `25`), sysfs group prefix (`X204Y_{48,24}GT_*`), and driver identifier. Merge them into a single kernel module `x204y-cpld.ko`:

- **Board detection**: Cross-checking vendor `device.py`, a real 24GT CPLD dump, and live 48GT hardware confirms that CPLD register `0x22` (`device_type`) is a software-written PoE power class (`0` = non-PoE, `1` = 370W, `2` = 740W) — both non-PoE 48GT and 24GT read `0`, so hardware auto-detection inside the kernel driver via `device_type` is impossible. `x204y-cpld.ko` therefore takes read-only module parameter `ports` (default `48`, accepting only `48` or `24` and rejecting invalid values with `-EINVAL`). In userspace, because `at24` binds `7-0050/eeprom` from DTB before `x204y-cpld.ko` loads, the unified `cx204y-init` parses ONIE EEPROM TLV `0x21` (`CX204Y-48GT-M-S` / `CX204Y-24GT-M-S`) or `0x28` (platform name) at runtime (with an optional `/etc/default/cx204y` override) and passes `ports=48|24` to `modprobe x204y-cpld`, with zero SONiC dependencies on both Ubuntu NOS and Ubuntu-SONiC.
- **Unified sysfs layout**: Normalize attribute group prefixes to `X204Y_{SYS,Reset,Sensor,Led,SFP,FAN}` (e.g., `6-0040/X204Y_SFP`, `X204Y_Led`) and update `cx204y-init` and `sonic_platform` in the same repo.
- **Standard Linux hwmon ABI**: Replace deprecated `hwmon_device_register()` with `hwmon_device_register_with_info()` under device name `x204y_cpld`, exposing:
  - `temp1_input` (`AC5X_LM75` unsigned byte `0..255` × 500 m°C, avoiding signed overflow above 63.5°C) + `temp1_label` (`LM75B / AC5X`);
  - `fan1..N_input` (`FAN{1..3}_OUTLET_RPM` × 60 RPM) + `fan1..N_label` (`Fan 1..3`), where `N = (FAN_NUM == 2) ? 2 : 3` (register `0x24` reads `0` on 48GT → 3 fans, `2` on 24GT → 2 fans).
  - This removes the legacy `/usr/local/bin/sensors` wrapper completely and enables standard `lm-sensors` on Ubuntu NOS as well as `sensors` / `show environment` on Ubuntu-SONiC.
- **Hardware validation**: Verify CPLD sysfs attributes, module parameter validation, SFP TX control, LEDs, and standard hwmon fan/thermal readings on both CX204Y-48GT and CX204Y-24GT units.

### 4.2 Multi-Binary Package Split

One source package (`platform-modules-asterfusion-ac5x`) builds three cleanly layered binary `.deb` packages:

| Binary Package | Arch | Dependencies & Conflicts | Contents | Ubuntu-SONiC Install Stage | Ubuntu NOS Install Path |
|---|---|---|---|---|---|
| `asterfusion-ac5x-modules-7.0.0-1002-sonic` | `arm64` | `Depends: linux-image-7.0.0-1002-sonic`; `Conflicts/Replaces` legacy `asterfusion-cx204y-modules-*` | `mvcpss.ko`, `x204y-cpld.ko`, `depmod` postinst/postrm | `INSTALLS` (image build time) | Pulled automatically via board package |
| `asterfusion-ac5x-dtb` | `arm64` | No kernel ABI dep; `Conflicts/Replaces` legacy `sonic-platform-asterfusion-dtb` | `/boot/ac5-98dx35xx-asterfusion-cx204y-48gt.dtb` | `INSTALLS` (GRUB reads DTB before boot) | Pulled automatically via board package |
| `platform-modules-asterfusion-cx204y` | `arm64` | Depends on both packages above; `Conflicts/Replaces` legacy `sonic-platform-asterfusion-x204y-48gt` and `sonic-platform-asterfusion-x204y-24gt` | Unified `/usr/sbin/cx204y-init` (auto-detecting `48\|24` at runtime from ONIE EEPROM `7-0050/eeprom` TLV `0x21`/`0x28`, optional `/etc/default/cx204y` override), single `/usr/lib/systemd/system/cx204y-platform-init.service`, unified `sonic_platform` wheel (determining copper port count at runtime from EEPROM / `/sys/module/x204y_cpld/parameters/ports` without `board.py.in` templating; identical ~11 KB copy staged under both platform dirs) | `LAZY_INSTALLS` (single package mapped to both `arm64-asterfusion_cx204y_48gt_d-r0` and `arm64-asterfusion_cx204y_24gt_c-r0`) | Single primary `apt install` target for both 48GT and 24GT |

> [!NOTE]
> - The identical ~11 KB `sonic_platform` wheel is staged under both `/usr/share/sonic/device/arm64-asterfusion_cx204y_48gt_d-r0/` and `.../arm64-asterfusion_cx204y_24gt_c-r0/` rather than cross-directory symlinks because SONiC `pmon` bind-mounts only the active `/usr/share/sonic/device/<platform>` directory to `/usr/share/sonic/platform` (cross-directory symlinks would dangle inside the container). The `nos` PPA `device-data` package contains zero `.whl` files, so there is no file collision.
> - The vendored `ac5-98dx25xx.dtsi` and `ac5-98dx35xx.dtsi` files are verbatim copies from Linux 7.0 and must be re-synced on future `linux-sonic` major kernel bumps.

### 4.3 Integration into `canonical/sonic-buildimage` & Smooth Cutover

- `platform/marvell-prestera/platform-asterfusion.mk` fetches all three packages via `SONIC_ONLINE_DEBS`, adding modules + DTB to `$(SONIC_ONE_IMAGE)_INSTALLS` and the single board package `platform-modules-asterfusion-cx204y` (with multi-value `_PLATFORM = arm64-asterfusion_cx204y_48gt_d-r0 arm64-asterfusion_cx204y_24gt_c-r0`) to `$(SONIC_ONE_IMAGE)_LAZY_INSTALLS` (`slave.mk:1669` and `sonic_debian_extension.j2:861-880` natively stage one `.deb` into `platform/common/` and symlink it into each platform directory; see `sonic-platform-arista-all` in `platform/broadcom/platform-modules-arista.mk:19`). The companion `platform-asterfusion.dep` must declare `_CACHE_MODE := GIT_CONTENT_SHA` (without `SPATH`) for each deb so `slave.mk` triggers online download rules cleanly.
- Add `local-debs/` to `sonic-buildimage/.gitignore` so Loop B override packages never dirty the working tree.
- In Phase 1, switch to the three AC5X packages and remove the duplicated `sonic-platform-asterfusion/` source tree. Both products keep their existing device data sources until Phase 2 migrates the complete CX204Y-48GT and CX204Y-24GT platform directories (Section 3.4).
- **Zero-disruption cutover**: keep existing `asterfusion-cx204y-modules` (`1.0.3`) and `sonic-dell-platform-modules` (`2.0-8~...`) published in `nos` PPA until both product lines have migrated and verified the new packages.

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
  - Drop the `.deb` files from Loop A into `<sonic-buildimage>/local-debs/` (listed in `.gitignore`; mounted at `/sonic/local-debs` inside the slave container).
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
   - **Evidence**: All 18 upstream Dell `debian/platform-modules-*.postinst` scripts lack `[ -d /run/systemd/system ]` guards and run bare `depmod -a` + `systemctl enable/start` (never caught in SONiC only because Dell installs via `LAZY_INSTALLS` on booted switches, but fails in chroot image builds). Adding the systemd guard and kernel-version/`System.map`-guarded `depmod` guarantees chroot safety. CX204Y uses `dh_installsystemd` and guards `systemctl mask watchdog-control.service` with `[ -d /run/systemd/system ] && [ -f /usr/lib/systemd/system/watchdog-control.service ]` so Ubuntu NOS is never left with a dangling `/dev/null` symlink.
   - **Why rewriting all 18 Dell `postinst` scripts into `dh_installsystemd` was rejected**: Both approaches provide identical chroot safety and runtime behavior; keeping Dell's existing `postinst` structure with minimal guard lines minimizes merge conflicts with upstream `sonic-platform-modules-dell`.

5. **`#5` MPLS modules & sysctl in `cx204y-init` (CX204Y only: fault-tolerant loading)**
   - **Evidence**: Using `if modprobe mpls-router 2>/dev/null && modprobe mpls-iptunnel 2>/dev/null; then sysctl -w net.mpls.platform_labels=1048575 || true; fi` skips cleanly on Ubuntu NOS kernels without MPLS modules instead of aborting `set -eu` hardware init, while preserving SONiC boot behavior identically.
   - **Why splitting MPLS out into a separate SONiC-only unit/package was rejected**: Maintaining a dedicated systemd unit or extra package for 3 lines adds unnecessary operational complexity.

6. **`#6` Systemd unit install path & ordering (both repos install to `/usr/lib/systemd/system/` and keep original `Before=`)**
   - **Evidence**: systemd silently ignores missing `Before=` targets (`Before=config-setup.service` on CX204Y; `Before=pmon.service determine-reboot-cause.service` on Dell), making them harmless on Ubuntu NOS.
   - **Why Dell migrates units here even though `#3` keeps `/usr/local/bin`**: Unlike binary paths, systemd resolves unit names identically across `/etc/systemd/system` and `/usr/lib/systemd/system` (including drop-in directories `/usr/lib/systemd/system/<unit>.d/`). Changing only `debian/*.install` for all 27 `.service` units, 1 `.timer` (`s6100-ssd-monitor.timer`), and 4 `systemd-reboot.service.d/override.conf` drop-ins keeps all upstream unit files at 0 diff, carries zero hardcoded-path risk, and keeps `/etc/systemd/system` clean for local administrator overrides.

7. **`#7` `/etc/fancontrol` ownership (Dell `n3248te` only: shared package does not own `/etc/fancontrol`)**
   - **Evidence**: Audit confirmed neither upstream Dell nor `device/dell/` ships `/etc/fancontrol` (SONiC `pmon` copies it from `/usr/share/sonic/platform/fancontrol`); `henrymao-zz` commit `c4d8c8cc` added `/etc/fancontrol` specifically for Ubuntu NOS `n3248te`. Ship it under an example or device path (e.g., `/usr/share/doc/platform-modules-n3248te/examples/fancontrol` or `/usr/share/sonic/device/x86_64-dellemc_n3248te_c3338-r0/fancontrol`), finalizing the Ubuntu NOS activation hook with `henrymao-zz` in Phase 2.
   - **Why shipping `/etc/fancontrol` directly was rejected**: Owning `/etc/fancontrol` directly risks `dpkg` conffile conflicts with the system `fancontrol` package or operator customizations and introduces unexpected host state on SONiC.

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
   - Review this specification and align on the overall architecture: `(Vendor, ASIC)` repository split, branch management (`upstream/202605` + `ubuntu/resolute` / `main`), `3.0 (native)` & upstream sync strategy, local iteration / `nos` PPA release strategy, and Section 6 conflict resolutions (leaving only the two Dell-specific Ubuntu NOS confirmations `#3`/`#7` for Phase 2).
   - File an internal ticket to raise `relative_build_score` on `ppa:tor-networking-team/nos`.
2. **Phase 1 — Migrate the three AC5X platform packages for CX204Y**
   - Rename/rebuild `canonical/asterfusion-platform-modules` as `canonical/platform-modules-asterfusion-ac5x` (update LP Code Import URL and Recipe).
   - Land unified `x204y-cpld.ko` (`ports=48|24` + standard hwmon ABI), the 3-package split (single userspace package `platform-modules-asterfusion-cx204y` auto-detecting 48GT/24GT at runtime from ONIE EEPROM), and Section 6 resolutions (`#1–#6, #8, #9`); validate on both CX204Y-48GT and CX204Y-24GT units under Ubuntu NOS and Ubuntu-SONiC.
   - Update the CX204Y PR stack to consume all 3 packages via `SONIC_ONLINE_DEBS` (with `platform-asterfusion.dep` and multi-value `_PLATFORM` mapping both boards to `platform-modules-asterfusion-cx204y`), add `local-debs/` to `.gitignore`, and drop the in-tree `sonic-platform-asterfusion/` source tree.
3. **Phase 2 — Migrate Dell platform modules and all device data in parallel**
   - Follow Section 3.4 to extract the entire `device/` subtree into its own repository. Configure scheduled upstream sync, Launchpad Code Import and a recipe.
   - **Migrate all device data for the CX204Y-48GT and CX204Y-24GT** and publish it alongside data for Dell and other vendors. Verify Ubuntu NOS upgrades, Ubuntu-SONiC image builds, VS profile generation and ONIE installer inputs. Confirm that `syncd` can read the matching SAI configuration for each HwSKU.
   - Finalize the two remaining Dell-side Ubuntu NOS confirmations with Ubuntu NOS maintainers (`#3` PPA acceptance of `/usr/local/`, `#7` `n3248te` Ubuntu NOS `fancontrol` activation hook).
   - Initialize `canonical/platform-modules-dell-broadcom` via Section 3.1, protect `upstream/202605`, and enable the scheduled GHA sync workflow.
   - Create `ubuntu/resolute` (`3.0 (native)`), merge all valid fixes from `202605_resolute` and `henrymao-zz/platform-modules` plus Section 6 resolutions (`#1–#4, #6–#9`), wire `~tor-networking-team` LP Code Import + Recipe, and publish to `nos` PPA.
   - Validate on Ubuntu NOS and Ubuntu-SONiC, then land the `canonical/sonic-buildimage` PR adding `platform-modules-dell-ppa.mk`, switching `rules.mk` under `BLDENV=resolute`, and reverting in-tree `sonic-platform-modules-dell/` to 0 diff against upstream.
4. **Phase 3 — Wrap-up & Legacy Cleanup**
   - Add the `nos-platform-modules` skill and CLI helpers to `canonical/networking-skills`.
   - Update the `ppa:tor-networking-team/nos` Description index; once cutover is verified, archive `henrymao-zz/platform-modules` and supersede legacy PPA packages.

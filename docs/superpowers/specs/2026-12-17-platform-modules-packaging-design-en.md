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

1. Establish team-owned repositories scoped by **(Vendor, ASIC family)** as the single source of truth for both Ubuntu NOS and Ubuntu-SONiC.
2. Preserve upstream SONiC git history for upstream-sourced vendor modules (Dell) via automated fast-forward subtree mirroring, while eliminating in-tree divergence and upstream merge conflicts in `canonical/sonic-buildimage`.
3. Structure Asterfusion AC5X with a unified CPLD kernel driver and clean multi-binary packaging that satisfies both Ubuntu NOS `apt install` and Ubuntu-SONiC `INSTALLS` / `LAZY_INSTALLS` constraints.
4. Provide a lightweight, zero-heavy-infra local development loop (seconds to minutes) so Launchpad is invoked only once at release time.
5. Enumerate all Ubuntu NOS vs. Ubuntu-SONiC userspace conflicts for joint team sign-off before implementation.

---

## 2. Repository Boundaries & Naming Convention

### 2.1 Scoping Rule: One Repository per `(Vendor, ASIC Family)`

Each GitHub repository and Debian source package maps 1:1 to a **(Vendor, ASIC family)** pair, mirroring upstream SONiC's two-dimensional `platform/<asic>/sonic-platform-modules-<vendor>` layout:

| GitHub Repository (`canonical/`) | Debian Source Package | Target Arch | Covered Hardware | Source Provenance |
|---|---|---|---|---|
| `canonical/platform-modules-dell-broadcom` | `platform-modules-dell-broadcom` | `amd64` | 18 Dell Broadcom switch models | Automated subtree mirror from `sonic-net/sonic-buildimage` (replaces `henrymao-zz/platform-modules`) |
| `canonical/platform-modules-asterfusion-ac5x` | `platform-modules-asterfusion-ac5x` | `arm64` | Asterfusion CX204Y-48GT / 24GT (Marvell AC5X) | Team-maintained (renames/restructures `canonical/asterfusion-platform-modules`) |
| `canonical/platform-modules-asterfusion-teralynx` (reserved) | `platform-modules-asterfusion-teralynx` | `amd64` | Asterfusion CX864E and future Teralynx boards | Team-maintained (created on demand) |

### 2.2 Rationale Against Multi-Vendor or Cross-ASIC Consolidation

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

    AF_MAIN["canonical/platform-modules-asterfusion-ac5x<br/>main (3.0 native)<br/>unified x204y-cpld + mvcpss + dtb + userspace"] --> LP_AF["LP Code Import + Recipe<br/>build_daily=False, {debversion}"]

    LP_DELL --> PPA["ppa:tor-networking-team/nos"]
    LP_AF --> PPA

    PPA -->|"apt install"| UNOS["Ubuntu NOS<br/>(switchdevd)"]
    PPA -->|"SONIC_ONLINE_DEBS<br/>(INSTALLS + LAZY_INSTALLS)"| SONIC["Ubuntu-SONiC<br/>(canonical/sonic-buildimage)"]
```

---

## 3. Dell (`platform-modules-dell-broadcom`): Upstream Sync & `3.0 (native)` Migration

### 3.1 Dual-Branch Model & Deterministic GHA Subtree Mirroring

The repository maintains two protected long-lived branches:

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
- If the team standardizes on `/usr/bin` over `/usr/local/bin`, rewriting `.service` paths in `override_dh_auto_install` keeps all 27 upstream `.service` files at **0 diff**.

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

---

## 4. Asterfusion AC5X (`platform-modules-asterfusion-ac5x`): Unified Driver & Multi-Binary Packaging

The public reference repo `asterfusion/asternos_patches` is frozen at `202311`, copy-pastes full driver and userspace trees across 19 arm64 boards (including build artifacts and a binary DTB), and is not a viable continuous upstream. `canonical/platform-modules-asterfusion-ac5x` (renamed/rebuilt from `canonical/asterfusion-platform-modules`, `3.0 (native)`, branch `main`) serves as the clean team-owned upstream.

### 4.1 Unifying `x204y-48gt` and `x204y-24gt` CPLD Drivers

`x204y-48gt.c` and `x204y-24gt.c` are each 707 lines and differ only in port offset (`49` vs `25`), sysfs group prefix (`X204Y_{48,24}GT_*`), and driver identifier. Merge them into a single kernel module `x204y-cpld.ko`:

- **Board detection**: verify whether the CPLD `device_type` register distinguishes 48GT vs. 24GT on hardware; if so, auto-detect in `probe()` with zero parameters, otherwise fall back to a module parameter (`ports=48` / `24`).
- **Unified sysfs layout**: normalize attribute group prefixes to `X204Y_*` (e.g., `6-0040/X204Y_SFP`, `X204Y_Led`) and update `cx204y-init` and `sonic_platform` in the same repo.
- **Hardware validation**: verify CPLD sysfs attributes, SFP TX control, LEDs, fans, and thermals on both CX204Y-48GT and CX204Y-24GT units.

### 4.2 Multi-Binary Package Split

One source package (`platform-modules-asterfusion-ac5x`) builds four cleanly layered binary `.deb` packages:

| Binary Package | Arch | Depends | Contents | Ubuntu-SONiC Install Stage | Ubuntu NOS Install Path |
|---|---|---|---|---|---|
| `asterfusion-ac5x-modules-7.0.0-1002-sonic` | `arm64` | `linux-image-7.0.0-1002-sonic` | `mvcpss.ko`, `x204y-cpld.ko`, `depmod` postinst/postrm | `INSTALLS` (image build time) | Pulled automatically via board package |
| `asterfusion-ac5x-dtb` | `arm64` | No kernel ABI dep | `/boot/ac5-98dx35xx-asterfusion-cx204y-48gt.dtb` | `INSTALLS` (GRUB reads DTB before boot) | Pulled automatically via board package |
| `platform-modules-asterfusion-cx204y-48gt` | `arm64` | Depends on both packages above | `cx204y-init`, `x204y_48gt-platform-init.service`, 48GT `sonic_platform` wheel | `LAZY_INSTALLS` (per-platform) | Primary `apt install` target |
| `platform-modules-asterfusion-cx204y-24gt` | `arm64` | Depends on both packages above | `cx204y-init`, `x204y_24gt-platform-init.service`, 24GT `sonic_platform` wheel | `LAZY_INSTALLS` (per-platform) | Primary `apt install` target |

> [!NOTE]
> The vendored `ac5-98dx25xx.dtsi` and `ac5-98dx35xx.dtsi` files are verbatim copies from Linux 7.0 and must be re-synced on future `linux-sonic` major kernel bumps.

### 4.3 Integration into `canonical/sonic-buildimage` & Smooth Cutover

- `platform/marvell-prestera/platform-asterfusion.mk` fetches all four packages via `SONIC_ONLINE_DEBS`, adding modules + DTB to `$(SONIC_ONE_IMAGE)_INSTALLS` and the two board packages (with `_PLATFORM`) to `$(SONIC_ONE_IMAGE)_LAZY_INSTALLS`.
- `canonical/sonic-buildimage` retains only `device/asterfusion/` SKU/port/SAI data in-tree and drops the duplicated `sonic-platform-asterfusion/` source tree from the CX204Y PR stack.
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

### 5.2 Overriding PPA URLs via `rules/config.user`

In `sonic-buildimage`, `Makefile.work` only forwards an explicit allowlist of variables into the Docker slave container, so passing custom variables on the host `make` command line is silently ignored. The zero-boilerplate override entry point is gitignored `rules/config.user`, which `slave.mk:159` includes directly inside the container before `platform/*/rules.mk` (`slave.mk:299`).

Each `*-ppa.mk` defines overridable defaults with `?=`:

```makefile
ASTERFUSION_AC5X_PPA_URL ?= https://ppa.launchpadcontent.net/tor-networking-team/nos/ubuntu/pool/main/p/platform-modules-asterfusion-ac5x
ASTERFUSION_AC5X_VER     ?= 2.0.0~ubuntu26.04.1
```

All PPA packages set `$(deb)_SKIP_VERSION = y` so `curl` at `slave.mk:756` bypasses `buildinfo` version hooks and supports `file://` URLs directly.

### 5.3 Three Feedback Loops

- **Loop A — Local Build → Switch Verification (30s–1m, no Launchpad)**:
  - Build in a reusable Ubuntu 26.04 container preloaded with `linux-headers-7.0.0-1002-sonic` (native amd64 locally; native arm64 on an arm64 host or via `qemu-v9.2.2`).
  - Run `dpkg-buildpackage -b -nc -uc -us` (`-nc` preserves kbuild objects so Python/script/DTS edits rebuild in seconds without custom `debian/rules` switches), then `scp` and `dpkg -i` on the switch.
- **Loop B — Local `.deb` → Full `sonic-buildimage` Image Test (2–3m, no Launchpad)**:
  - Drop the `.deb` files from Loop A into `<sonic-buildimage>/local-debs/` (gitignored; mounted at `/sonic/local-debs` inside the slave container).
  - Remove stale target `.deb`s in `target/debs/resolute/` and add 3 lines to `rules/config.user` (**must set `SONIC_DPKG_CACHE_METHOD = rcache` or `none`** so `LOAD_CACHE` at `slave.mk:751` does not overwrite local packages and `SAVE_CACHE` does not pollute shared cache):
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

### 5.4 Helper Tooling Location: `canonical/ubuntu-sonic-skills`

Keep all local-iteration and Launchpad-trigger scripts out of public `platform-modules-*` repos and `sonic-buildimage`. Package them as a focused skill (e.g., `nos-platform-modules`) inside internal `canonical/ubuntu-sonic-skills` so both agents and engineers via plain Python CLI share deterministic tooling:

1. **Local dev helper**: incremental container `.deb` build → stage into `local-debs/` → toggle/restore `rules/config.user` override block (with `rcache`) and clean stale deb targets.
2. **`lp-release` helper**: `launchpadlib` driver for `requestImport()`, `requestBuilds()`, queue status logging, and HTTP 200 publication wait.
3. **Emergency `dput` guard**: verifies version monotonicity against current PPA publications (preventing `~ubuntu26.04.1` version regressions) before signing and uploading.

---

## 6. Ubuntu NOS vs. Ubuntu-SONiC Userspace Conflict Review Checklist

The following 9 concrete conflicts/divergences across Dell and Asterfusion CX204Y **require joint team sign-off** before code migration:

| # | Conflict Item | Dell Current State | CX204Y (PR #50) Current State | Impact on Ubuntu NOS / Ubuntu-SONiC | Proposed Resolution | Status |
|---|---|---|---|---|---|---|
| 1 | **`sensors` binary path collision** | Upstream installs `/usr/bin/sensors` (`docker exec pmon`); `henrymao-zz` commit `39286797` dropped it | Installs `/usr/local/bin/sensors` (calls `sudo python .../sensors.py`) | Dell hits a hard dpkg file conflict with `lm-sensors`; CX204Y shadows `/usr/bin/sensors` via `$PATH` and calls non-existent `python` on Ubuntu 26.04 | **Stop shipping `/usr/bin/sensors` and `/usr/local/bin/sensors`**; verify whether SONiC host still needs a wrapper, and if so rename (e.g., `sonic-platform-sensors`) and switch to `python3` | Open |
| 2 | **Unconditional `sonic-cfggen` / `pip3` in init scripts** | Needs per-board audit of `*_platform.sh` for `sonic-cfggen`, `docker`, or `/host/machine.conf` | `cx204y-init` runs under `set -eu` and calls `sonic-cfggen` + `pip3 install` unconditionally at the end | **`cx204y-init` exits 127 on Ubuntu NOS, leaving the systemd unit `failed`** | Guard SONiC-only steps with `if command -v sonic-cfggen >/dev/null 2>&1; then ... fi` (and apply the same audit to Dell scripts) | Open |
| 3 | **`/usr/local/{bin,sbin}` vs. `/usr/{bin,sbin}`** | Upstream installs to `/usr/local/bin`; `henrymao-zz` patch `0004` moved to `/usr/bin` | `cx204y-init` in `/usr/local/sbin`, sensor scripts in `/usr/local/bin` | Debian Policy forbids packages installing under `/usr/local/`; moving to `/usr/` requires checking SONiC containers/CLI for hardcoded `/usr/local/` paths | Standardize on `/usr/bin` and `/usr/sbin`; rewrite Dell `.service` paths in `override_dh_auto_install` (keeping 27 upstream `.service` files at 0 diff) and verify SONiC callers | Open |
| 4 | **`postinst` service control & chroot safety** | Dell `postinst` runs bare `systemctl enable && start` with no chroot guard | CX204Y guards with `[ -d /run/systemd/system ]`, but runs `systemctl mask watchdog-control.service` | Dell fails during chroot image installs; CX204Y leaves a harmless but unnecessary `/etc/systemd/system/watchdog-control.service -> /dev/null` symlink on Ubuntu NOS | Use standard `dh_installsystemd` or `[ -d /run/systemd/system ]` guards everywhere; mask `watchdog-control.service` only if the unit exists | Open |
| 5 | **MPLS modules & sysctl in `cx204y-init`** | N/A | `cx204y-init` runs `modprobe mpls-router mpls-iptunnel` and `sysctl -w net.mpls.platform_labels=1048575` under `set -eu` | Aborts hardware init on Ubuntu NOS if run on a kernel without MPLS modules enabled | Make MPLS loading best-effort (`|| true`) or move to upper-layer NOS configuration | Open |
| 6 | **Systemd unit install path & ordering** | Dell installs units to `/etc/systemd/system` | CX204Y installs to `/usr/lib/systemd/system` with `Before=config-setup.service` | `/etc/systemd/system` violates Debian packaging policy; missing `Before=` targets are ignored cleanly by systemd | Install all packaged units under `/usr/lib/systemd/system`; keep `Before=config-setup.service` for SONiC ordering | Open |
| 7 | **System conffile ownership** | `henrymao-zz` commit `c4d8c8cc` installs `n3248te` config directly to `/etc/fancontrol` | N/A | May conflict with system `fancontrol` package or operator configuration | Confirm whether to ship as an example/template or declare clean ownership without clobbering standard packages | Open |
| 8 | **Non-root permissions (Rock daemons)** | `202605_resolute` has `s5232f` EEPROM `chmod` fixes missing from the old PPA repo | `cx204y-init` runs `chmod 0444` on `7-0050/eeprom` | Missing permissions break non-root Rock daemons (e.g., `pmon`) reading EEPROM | Carry all non-root sysfs/EEPROM permission fixes into the unified repos for both product lines | Open |
| 9 | **`sonic_platform-*.whl` runtime dependencies** | Installed under `/usr/share/sonic/device/<platform>/` with no SONiC `Depends` | Same | Adds only tens of KB on Ubuntu NOS with no conflict; adding a hard `Depends` on `sonic-platform-common` would break Ubuntu NOS installs | Keep SONiC runtime packages out of `Depends`; wheel installation remains triggered only inside SONiC (`pmon` or guarded init step) | Open |

---

## 7. Migration & Rollout Sequence

Execute in four dependency-ordered phases with zero disruption to active builds or deployed switches:

1. **Phase 0 — Alignment & PPA Build Score**
   - Review this specification and record decisions on all 9 items in Section 6.
   - File an internal ticket to raise `relative_build_score` on `ppa:tor-networking-team/nos`.
2. **Phase 1 — `canonical/platform-modules-dell-broadcom` & `202605_resolute` Cutover**
   - Initialize the repo via Section 3.1, protect `upstream/202605`, and enable the scheduled GHA sync workflow.
   - Create `ubuntu/resolute` (`3.0 (native)`), merge all valid fixes from `202605_resolute` and `henrymao-zz/platform-modules` plus Section 6 resolutions, wire `~tor-networking-team` LP Code Import + Recipe, and publish to `nos` PPA.
   - Validate on Ubuntu NOS and Ubuntu-SONiC, then land the `canonical/sonic-buildimage` PR adding `platform-modules-dell-ppa.mk`, switching `rules.mk` under `BLDENV=resolute`, and reverting in-tree `sonic-platform-modules-dell/` to 0 diff against upstream.
3. **Phase 2 — `canonical/platform-modules-asterfusion-ac5x` & CX204Y PR Stack Update**
   - Rename/rebuild `canonical/asterfusion-platform-modules` as `canonical/platform-modules-asterfusion-ac5x` (update LP Code Import URL and Recipe).
   - Land unified `x204y-cpld.ko`, the 4-package split, and Section 6 resolutions; validate on both CX204Y-48GT and CX204Y-24GT units under Ubuntu NOS and Ubuntu-SONiC.
   - Update the CX204Y PR stack to consume all 4 packages via `SONIC_ONLINE_DEBS` and drop the in-tree `sonic-platform-asterfusion/` source tree.
4. **Phase 3 — Skill Tooling & Legacy Cleanup**
   - Add the `nos-platform-modules` skill and CLI helpers to `canonical/ubuntu-sonic-skills`.
   - Update the `ppa:tor-networking-team/nos` Description index; once cutover is verified, archive `henrymao-zz/platform-modules` and supersede legacy PPA packages.

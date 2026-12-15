# Source Repository & Maintenance Workflow Design for `ppa:tor-networking-team/nos`

## 1. Context & Goals

`ppa:tor-networking-team/nos` (the `nos` PPA) is the team's public PPA for Ubuntu NOS and Ubuntu-SONiC packages. As of 2026-12-15, the PPA holds 9 published source packages for `resolute`, including 3 packages uploaded manually via local scripts and `dput` for Asterfusion CX204Y on Ubuntu Resolute:

- `asterfusion-cx204y-modules` (`1.0.3`, `3.0 (native)`, ~57 KB)
- `grub2-unsigned` (`2.14-2ubuntu1+cx204y1`, `3.0 (quilt)`)
- `linux-sonic` (`7.0.0-1002.2+cx204y1`, `1.0`)

Among the other 6 packages (`switchdevd`, `device-data`, `sonic-dell-platform-modules`, `opennsl`, `sswsyncd`, `socat`), only `switchdevd` lives under the `canonical/` GitHub org with Launchpad Code Import and a recipe owned by `~tor-networking-team`; the rest are spread across personal accounts.

Goals of this design:

1. Establish team-owned source repositories for the 3 CX204Y packages and reconstruct their full git history and tags aligned with actual PPA release timestamps.
2. Define a durable maintenance taxonomy under `canonical/` (GitHub) and `~tor-networking-team` (Launchpad) that future `nos` PPA packages can follow directly.
3. Avoid mirroring Ubuntu-maintained Launchpad source repositories onto GitHub unnecessarily, while keeping every PPA package's source location immediately discoverable via the Launchpad PPA Description and `Vcs-Git` metadata.

---

## 2. Team Maintenance Taxonomy

Packages are classified into three tiers based on **whether an official Ubuntu Launchpad upstream repository exists**. All newly created repositories, Code Imports, and recipes belong to `canonical/` (GitHub) or `~tor-networking-team` (Launchpad), never individual accounts.

```mermaid
flowchart LR
    subgraph T1["Tier 1: Team-Maintained (No Ubuntu Upstream)"]
        G1["GitHub<br/>canonical/&lt;repo&gt; (public)"]
        CI["Launchpad Code Import<br/>lp:~tor-networking-team/&lt;proj&gt;/+git/main"]
        R1["LP Recipe<br/>build_daily=False, {debversion}"]
        G1 --> CI --> R1
    end

    subgraph T2["Tier 2: Standard Ubuntu-Derived (git-ubuntu Upstream)"]
        L2["Launchpad Native Git<br/>lp:~tor-networking-team/ubuntu/+source/&lt;pkg&gt;"]
        R2["LP Recipe<br/>build_daily=False, {debversion}"]
        L2 --> R2
    end

    subgraph T3["Tier 3: Ubuntu Kernel-Derived (~canonical-kernel Upstream)"]
        L3["Launchpad Native Git<br/>lp:~tor-networking-team/ubuntu/+source/&lt;pkg&gt;/+git/&lt;series&gt;"]
        D3["Standard Kernel Source Build<br/>debian/rules clean + dpkg-buildpackage -S -sd + dput"]
        L3 --> D3
    end

    PPA["ppa:tor-networking-team/nos"]
    R1 --> PPA
    R2 --> PPA
    D3 --> PPA
```

| Tier | Characteristics | Canonical Source Repo | Delivery to `nos` PPA | Current Scope | Future Examples |
|---|---|---|---|---|---|
| **Tier 1: Team-Maintained** | No Ubuntu upstream; team is upstream | GitHub `canonical/<repo>` (`public` when open-source) | LP Code Import → LP `git-build-recipe` | `asterfusion-cx204y-modules` (repo `canonical/asterfusion-platform-modules`) | Additional vendor platform module packages, future team-owned packages (aligned with `canonical/switchdevd`) |
| **Tier 2: Standard Ubuntu-Derived** | Upstream in `lp:ubuntu/+source/<pkg>` (`3.0 (quilt)`), small patch set | Launchpad `lp:~tor-networking-team/ubuntu/+source/<pkg>` (**no GitHub mirror**) | LP `git-build-recipe` | `grub2-unsigned` | `socat` (if migrated to team ownership), other patched Ubuntu userland packages |
| **Tier 3: Ubuntu Kernel-Derived** | Upstream in `lp:~canonical-kernel/...` (`debian.sonic/` + Format `1.0`) | Launchpad `lp:~tor-networking-team/ubuntu/+source/<pkg>/+git/<series>` (**no GitHub mirror**) | Local standard kernel build + `debsign` + `dput` | `linux-sonic` (`resolute`) | Future Ubuntu kernel series derivatives |

### 2.1 Launchpad Recipe Rules (Tiers 1 & 2)

1. **Disable daily builds (`build_daily = False`)**: `sonic-buildimage` fetches `nos` PPA artifacts via pinned `.deb` URLs; daily timestamped builds would supersede and expire pinned versions. Recipes are triggered on demand via the Launchpad UI or API only when cutting a release.
2. **Pin version template to `{debversion}`**: Package versions come strictly from `debian/changelog` in git rather than `{revtime}`.
3. **Automatic `~ubuntu<YY.MM>.1` suffix**: `launchpad-buildd` always invokes `git-build-recipe` with `--append-version ~ubuntu26.04.1` (for Resolute). Because `~` sorts before the empty string in Debian version comparisons (`X~ubuntu26.04.1 < X`), the first recipe-built upload after manual `dput` uploads must bump `debian/changelog` to a strictly higher base version.
4. **`3.0 (quilt)` native fallback**: Without a matching local `pristine-tar` branch, `launchpad-buildd` runs `--allow-fallback-to-native`, applying all patches in `debian/patches/series` and rewriting the source format to `3.0 (native)`. Tier 2 branches must keep all quilt patches cleanly applicable, and `debian/rules` version parsing must tolerate the `~ubuntu26.04.1` suffix.

### 2.2 Why `linux-sonic` Does Not Use `git-build-recipe`

Ubuntu kernel packaging has three structural incompatibilities with `git-build-recipe`:

1. **No `debian/changelog` or `debian/control` in upstream git**: Both files are generated dynamically from `debian.sonic/` during `fakeroot debian/rules clean`, whereas `git-build-recipe` reads and rewrites `debian/changelog` before `debian/rules clean` ever runs.
2. **`debian/rules clean` clobbers `debian/changelog`**: `debian/rules.d/0-common-vars.mk` reads `DEB_SOURCE` and `DEB_VERSION` directly from `$(DEBIAN)/changelog` (`debian.sonic/changelog`), and `debian/rules:143` unconditionally runs `cp $(DEBIAN)/changelog debian/changelog` inside `clean`, erasing the recipe-generated version entry.
3. **Repository size and incremental uploads**: The Linux kernel git history is 3–4 GB and `orig.tar.gz` is ~255 MB. Native fallback would repack and upload a full tarball on every release, whereas Format `1.0` with `dpkg-buildpackage -S -sd` + `dput` reuses the existing `linux-sonic_7.0.0.orig.tar.gz` already in the `nos` PPA and uploads only a few MB `.diff.gz`, matching Canonical Kernel Team practice.

---

## 3. Per-Package Design

### 3.1 `canonical/asterfusion-platform-modules` (GitHub + LP Code Import + LP Recipe)

#### Naming & Visibility

- **GitHub repository**: `https://github.com/canonical/asterfusion-platform-modules`
- **Visibility**: `public`. All code is GPL-2 (`mvcpss` distributed under the GPL-2 option of `Marvell-switching/mrvl-prestera`, `x204y-48gt`/`x204y-24gt` from public `asterfusion/asternos_patches`, `debian/` under Canonical GPL-2) and already published publicly in the `nos` PPA. Public visibility allows anonymous Launchpad Code Import without embedding personal GitHub credentials.
- **Broader repo name, unchanged package name**: Naming the repository `asterfusion-platform-modules` leaves room for future Asterfusion models and a potential future Debian source package rename. The current Debian source package remains `asterfusion-cx204y-modules` (binary `asterfusion-cx204y-modules-7.0.0-1002-sonic`) so existing `sonic-buildimage` PRs (#24 / #51) remain unaffected.

#### Branch & Tree Layout

- **Default branch**: `main` (currently targeting Ubuntu Resolute; if multiple Ubuntu series are maintained concurrently later, add series branches such as `resolute` and `noble`).
- **Layout**:
  - `mvcpss/`: Marvell CPSS kernel module sources
  - `x204y-48gt/`: CX204Y-48GT CPLD I2C hwmon driver
  - `x204y-24gt/`: CX204Y-24GT CPLD I2C hwmon driver
  - `debian/`: Debian `3.0 (native)` packaging (excluding transient build artifact `debian/files`)
  - `README.md`, `LICENSE` (GPL-2), `.gitignore`, `.github/workflows/packaging-check.yml`

#### Git History Reconstruction (Aligned with PPA Releases)

Replay all 4 archived releases from `~/scratch/cx204/kmod-pkg/asterfusion-cx204y-modules-{1.0,1.0.1,1.0.2,1.0.3}` as 4 GPG-signed commits with signed annotated tags, setting `GIT_AUTHOR_DATE` and `GIT_COMMITTER_DATE` to each release's `debian/changelog` timestamp (excluding `debian/files`):

| # | Tag | Commit Timestamp (UTC) | PPA Publish Time (UTC) | Summary |
|---|---|---|---|---|
| 1 | `1.0` | `2026-12-08T04:02:01Z` | `2026-12-08T04:19:43Z` | Initial release: `mvcpss` (`mrvl-prestera@5607a8b`) and Linux 7.0 port of `x204y-48gt` |
| 2 | `1.0.1` | `2026-12-08T04:11:39Z` | `2026-12-08T04:19:43Z` | Add `postinst`/`postrm` running `depmod` for `7.0.0-1002-sonic` |
| 3 | `1.0.2` | `2026-12-08T10:10:42Z` | `2026-12-08T10:49:41Z` | Add Linux 7.0 port of `x204y-24gt` CPLD driver (`asternos_patches@105a124`) |
| 4 | `1.0.3` | `2026-12-14T10:41:00Z` | `2026-12-14T11:22:16Z` | Align `x204y-48gt`/`x204y-24gt` CPLD sysfs ABI with newer AsterNOS (raw hex `cpld_version`/`board_version`, add `fan_num`, `device_type`, `poe_percent`) |

Add 1 repository-setup commit on top of `1.0.3` (without touching `debian/changelog` or triggering a new PPA build):
- Populate `Vcs-Git` and `Vcs-Browser` in `debian/control`
- Add `README.md`, `LICENSE`, `.gitignore`
- Add `.github/workflows/packaging-check.yml` to verify `dpkg-buildpackage -S -d -uc -us` on pull requests (source-package hygiene check, no kernel headers needed)

#### Launchpad Configuration

1. Register Launchpad project `asterfusion-platform-modules` (maintainer: `~tor-networking-team`).
2. Create a Launchpad Code Import from `https://github.com/canonical/asterfusion-platform-modules` to `lp:~tor-networking-team/asterfusion-platform-modules/+git/main`.
3. Create recipe `asterfusion-cx204y-modules-resolute` under `~tor-networking-team`:
   ```text
   # git-build-recipe format 0.4 deb-version {debversion}
   lp:~tor-networking-team/asterfusion-platform-modules/+git/main main
   ```
   - `build_daily`: `False`
   - Series: `resolute`
   - Target PPA: `ppa:tor-networking-team/nos`
4. **Version transition**: `1.0.3` is already published in the `nos` PPA. On the next release, bump `debian/changelog` to `1.0.4`, producing `1.0.4~ubuntu26.04.1` (`> 1.0.3`).
5. **Kernel ABI bumps**: When `linux-sonic` changes ABI (e.g., `7.0.0-1002-sonic` → `7.0.0-1003-sonic`), open a PR updating `KVER` in `debian/rules`, package names/dependencies in `debian/control`, renaming `*.postinst`/`*.postrm`, and bumping `debian/changelog`; once merged and synced by Code Import, trigger the recipe build.

---

### 3.2 `lp:~tor-networking-team/ubuntu/+source/grub2-unsigned` (Launchpad Native Git + LP Recipe)

#### Repository & Upstream Baseline

- **Launchpad repository**: `https://git.launchpad.net/~tor-networking-team/ubuntu/+source/grub2-unsigned` (team-owned; no GitHub mirror).
- **Upstream baseline**: Mirror `ubuntu/resolute` from official `git-ubuntu` (`https://git.launchpad.net/ubuntu/+source/grub2-unsigned`, commit `5f6d2313233106c68c95bcb06672f848eb08cc08`, tag `import/2.14-2ubuntu1`, patches-unapplied), and create the team branch `nos/resolute` from it.

#### Git History Reconstruction

Aligned with published `2.14-2ubuntu1+cx204y1` (changelog timestamp `2026-12-11T01:05:00Z`, PPA publish time `2026-12-11T04:34:15Z`), split logically on `nos/resolute`:

| # | Tag | Commit Timestamp (UTC) | Content |
|---|---|---|---|
| 1 | — | `2026-12-11T01:03:00Z` | Backport the 4 glibc 2.43 / C23 const-generic fixes from `src:grub2 2.14-2ubuntu2` to `debian/patches/upstream/` and `series` (isolated so they can be dropped cleanly once Ubuntu updates `grub2-unsigned`) |
| 2 | — | `2026-12-11T01:04:00Z` | Add `debian/patches/network/efi-net-handle-missing-image-device-path.patch` and append to `series` (isolated for a direct Launchpad Merge Proposal to `lp:ubuntu/+source/grub2-unsigned`) |
| 3 | `2.14-2ubuntu1+cx204y1` | `2026-12-11T01:05:00Z` | Update `debian/changelog` to `2.14-2ubuntu1+cx204y1` — byte-for-byte match to the published `.debian.tar.xz` |
| 4 | — | Current time | Set `Vcs-Git` and `Vcs-Browser` in `debian/control` to the team Launchpad repo (no new release) |

#### Launchpad Recipe Configuration

Create recipe `grub2-unsigned-resolute-nos` under `~tor-networking-team`:

```text
# git-build-recipe format 0.4 deb-version {debversion}
lp:~tor-networking-team/ubuntu/+source/grub2-unsigned nos/resolute
```

- `build_daily`: `False`
- Series: `resolute`
- Target PPA: `ppa:tor-networking-team/nos`
- **Version transition**: On the next release, bump `debian/changelog` to `2.14-2ubuntu1+cx204y2`, producing `2.14-2ubuntu1+cx204y2~ubuntu26.04.1` (retaining `-` so `debian/rules` extracts `upstream_version = 2.14` cleanly).

---

### 3.3 `lp:~tor-networking-team/ubuntu/+source/linux-sonic/+git/resolute` (Launchpad Native Git + Standard Kernel `dput`)

#### Repository & Upstream Baseline

- **Launchpad repository**: `https://git.launchpad.net/~tor-networking-team/ubuntu/+source/linux-sonic/+git/resolute` (team-owned; no GitHub mirror).
- **Upstream baseline note**: `master-next` on `lp:~canonical-kernel/ubuntu/+source/linux-sonic/+git/resolute` currently ends at tag `Ubuntu-sonic-7.0.0-1001.1` (`e3b5b1ea3d845c570ce20acd8eaaa7fe172dfc4a`) and does not yet contain `7.0.0-1002.2` from the `bootstrap` PPA (which adds only `disable signing`, `update Vcs-Git URL`, and the changelog entry on top of `1001.1`). We therefore place 1 baseline-alignment commit on top of `Ubuntu-sonic-7.0.0-1001.1` tagged `Ubuntu-sonic-7.0.0-1002.2-bootstrap` (verified byte-for-byte against `linux-sonic_7.0.0-1002.2.dsc`) and branch `nos/resolute` from there. When `~canonical-kernel` publishes a newer official tag (e.g., `7.0.0-1003.x`), rebase the 3 EFI stub commits directly onto that tag.

#### Git History Reconstruction

Aligned with published `7.0.0-1002.2+cx204y1` (changelog timestamp `2026-12-08T02:11:07Z`, PPA publish time `2026-12-08T03:22:59Z`):

| # | Tag | Commit Timestamp | Content |
|---|---|---|---|
| 1 | `Ubuntu-sonic-7.0.0-1002.2-bootstrap` | `2026-04-29T12:40:23+0200` | Exact packaging delta from `Ubuntu-sonic-7.0.0-1001.1` to bootstrap PPA `linux-sonic 7.0.0-1002.2` |
| 2 | — | `2026-12-07T02:40:50Z` | `git am` `0001-efi-libstub-arm64-do-not-use-firmware-CopyMem-for-me.patch` |
| 3 | — | `2026-12-07T02:42:25Z` | `git am` `0002-efi-libstub-arm64-do-not-install-the-boot-memmap-con.patch` |
| 4 | — | `2026-12-07T02:42:49Z` | `git am` `0003-efi-libstub-seed-desc_size-before-sizing-the-memory-.patch` |
| 5 | `Ubuntu-sonic-7.0.0-1002.2+cx204y1` | `2026-12-08T02:11:07Z` | Update `debian.sonic/changelog` to `7.0.0-1002.2+cx204y1` (matches the published source package after `debian/rules clean`) |
| 6 | — | Current time | Update `Vcs-Git` in `debian.sonic/control.stub.in` to the team Launchpad repo (no new release) |

Commits 2–4 remain clean upstream-style patches ready for a direct Launchpad Merge Proposal to `lp:~canonical-kernel/ubuntu/+source/linux-sonic/+git/resolute`.

#### Standard Release Workflow (No Recipe)

```bash
# 1. Place the matching orig tarball in the parent directory (from nos/bootstrap PPA)
#    ../linux-sonic_7.0.0.orig.tar.gz
# 2. Update debian.sonic/changelog, commit, and tag Ubuntu-sonic-<ver>
fakeroot debian/rules clean
# 3. Use -sd within the 7.0.0 series to upload only diff.gz; switch to -sa on a new upstream tarball (e.g., 7.1.0)
dpkg-buildpackage -S -sd -d -nc -us -uc
debsign -k <GPG_KEY_ID> ../linux-sonic_<ver>_source.changes
dput ppa:tor-networking-team/nos ../linux-sonic_<ver>_source.changes
git push origin nos/resolute --tags
```

---

## 4. Discoverability: Launchpad PPA Description Index & `Vcs-Git`

Because source repositories span GitHub and Launchpad, discoverability is handled in two places:

1. **PPA landing page index (primary entry point)**: `ppa:tor-networking-team/nos` currently has an empty `description`. Populate it via Launchpad's `+edit` page with a compact plain-text source index (Launchpad auto-linkifies URLs):

```text
Ubuntu NOS / Ubuntu-SONiC packages maintained by Canonical ToR Networking Team.

Source repositories (team-maintained):
- asterfusion-cx204y-modules: https://github.com/canonical/asterfusion-platform-modules (LP Code Import + recipe)
- grub2-unsigned: https://git.launchpad.net/~tor-networking-team/ubuntu/+source/grub2-unsigned [branch: nos/resolute] (LP recipe)
- linux-sonic: https://git.launchpad.net/~tor-networking-team/ubuntu/+source/linux-sonic/+git/resolute [branch: nos/resolute] (dput)
- switchdevd: https://github.com/canonical/switchdevd (LP Code Import + recipe)

Other packages currently mirrored/built from individual repos:
- device-data: https://github.com/henrymao-zz/device-data
- opennsl: https://github.com/henrymao-zz/opennsl
- socat: https://git.launchpad.net/~henrymao/ubuntu/+source/socat
- sonic-dell-platform-modules: https://github.com/henrymao-zz/platform-modules
- sswsyncd: https://github.com/henrymao-zz/sswsyncd
```

2. **Package-level metadata**: All 3 packages set accurate `Vcs-Git` and `Vcs-Browser` headers in `debian/control` (or `debian.sonic/control.stub.in` for `linux-sonic`) so every published `.dsc` is independently traceable.

---

## 5. Permissions, Risks & Verification Criteria

### 5.1 Verified Prerequisites

- **GitHub `canonical` org**: Active member with `members_can_create_repositories: true` (including public repositories).
- **Launchpad SSH (`git.launchpad.net`)**: Key authentication verified and working.
- **Launchpad `~tor-networking-team`**: Team member with upload access to `ppa:tor-networking-team/nos`; creating the Launchpad project, Code Import, recipes, and editing the PPA description are performed via Launchpad web UI or `launchpadlib`.

### 5.2 Risk Controls

- **Zero churn on published `nos` PPA packages**: Both recipes are created with `build_daily = False` and are not triggered into `nos` during setup, preserving the currently working `1.0.3`, `2.14-2ubuntu1+cx204y1`, and `7.0.0-1002.2+cx204y1` artifacts consumed by `sonic-buildimage`.
- **Optional pre-release recipe validation**: To prove end-to-end Launchpad recipe builds before the next real release, dry-run both recipes against a personal scratch PPA (e.g., `ppa:sheldon-qi/...`) and confirm that arm64 builds produce `grub-efi-arm64-bin` and `asterfusion-cx204y-modules-7.0.0-1002-sonic` cleanly without touching `nos`.
- **Initial `linux-sonic` push size**: Cloning from `lp:~canonical-kernel/ubuntu/+source/linux-sonic/+git/resolute` and pushing to the same distribution source package target (`ubuntu/+source/linux-sonic`) minimizes object duplication on Launchpad, though the initial push still requires a stable connection.

### 5.3 Acceptance Criteria

1. **History and tree fidelity**:
   - Tags `1.0`, `1.0.1`, `1.0.2`, `1.0.3` in `canonical/asterfusion-platform-modules` match the corresponding published PPA tarballs file-for-file (excluding generated `debian/files`) with commit dates matching `debian/changelog`.
   - Tag `2.14-2ubuntu1+cx204y1` in `lp:~tor-networking-team/ubuntu/+source/grub2-unsigned` matches the published `.debian.tar.xz` byte-for-byte.
   - Tag `Ubuntu-sonic-7.0.0-1002.2+cx204y1` in `lp:~tor-networking-team/ubuntu/+source/linux-sonic/+git/resolute`, after `fakeroot debian/rules clean`, matches the published `7.0.0-1002.2+cx204y1` source tree byte-for-byte across all modified files.
2. **Launchpad wiring**:
   - Launchpad Code Import for `asterfusion-platform-modules` reaches `Reviewed` status and completes its initial import.
   - Recipes `asterfusion-cx204y-modules-resolute` and `grub2-unsigned-resolute-nos` are owned by `~tor-networking-team`, have `build_daily = False`, and target `ppa:tor-networking-team/nos`.
   - `ppa:tor-networking-team/nos` displays the source repository index in its Launchpad description.
3. **Out of scope**:
   - Migrating existing personal repos under `henrymao-zz/*` or `~henrymao` recipes into `canonical/` / `~tor-networking-team` (recorded as-is in the PPA description; migration can follow separately once coordinated with the maintainer).
   - The current `canonical/sonic-buildimage` CX204Y PR stack (#49–#51) no longer contains any `x204y-*/modules` source directories; this effort does not modify `sonic-buildimage` code branches.

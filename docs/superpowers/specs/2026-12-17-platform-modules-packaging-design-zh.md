# 平台模块源码仓与双产品线打包架构设计

## 1. 背景与目标

Canonical ToR Networking 团队在 Ubuntu 26.04（Resolute）上同时交付两条产品线：

- **Ubuntu NOS**（`switchdevd` + `device-data` + `ppa:tor-networking-team/nos`）：标准 Ubuntu 系统通过 `apt install` 安装全部板级驱动与初始化组件，没有 `sonic-buildimage` 整镜像构建树。
- **Ubuntu-SONiC**（`canonical/sonic-buildimage` 的 `202605_resolute` 分支）：沿用 SONiC 整镜像构建框架，同时部分基础组件（内核、GRUB、平台内核模块）已转向消费 `ppa:tor-networking-team/nos`（以下简称 `nos` PPA）。

当前平台模块维护存在三项结构性问题：

1. **Dell 平台模块双源分叉**：`henrymao-zz/platform-modules`（给 Ubuntu NOS 使用的 PPA 仓）与 `canonical/sonic-buildimage` 树内 `platform/broadcom/sonic-platform-modules-dell/` 各自积累了对方缺失的修复（例如 `202605_resolute` 含有 `s5232f` 非 root EEPROM 权限修复与 Linux 7.0 适配；`henrymao-zz/platform-modules` 含有 `/usr/bin/sensors` 冲突修复与 `n3248te` 风扇配置）。
2. **Asterfusion CX204Y 的板级支持需要在两条产品线间共享**：若把初始化脚本、DTB、`sonic_platform` 和设备配置留在 `sonic-buildimage`，Ubuntu NOS 只安装内核模块就无法初始化硬件。两条产品线应直接消费独立仓库发布的平台包和设备数据包。
3. **Launchpad PPA 迭代延迟制约日常联调**：公共 PPA 默认低调度分引发偶发数小时排队，叠加 PPA Publisher 批处理延迟，若开发期依赖 PPA 出包验证，单轮迭代成本过高。

本设计承接 [2026-12-15-nos-ppa-repo-maintenance-design-zh.md](2026-12-15-nos-ppa-repo-maintenance-design-zh.md) 的类别一规范（GitHub `canonical/` 公开仓 → Launchpad Code Import → Launchpad Recipe `build_daily = False`、`{debversion}`），目标如下：

1. 平台模块按**厂商 + ASIC 芯片族**分仓，所有厂商的设备数据统一由一个独立仓库维护。Ubuntu NOS 与 Ubuntu-SONiC 共享这两类源码和发布包。
2. 为有 SONiC 上游历史的平台（Dell）建立保留上游 git 历史的自动化镜像同步机制，同时消除 `canonical/sonic-buildimage` 树内分叉与上游同步冲突。
3. 为 Asterfusion AC5X 建立驱动合一、多二进制包分层的打包结构，同时满足 Ubuntu NOS 一键 `apt install` 与 Ubuntu-SONiC 的 `INSTALLS` / `LAZY_INSTALLS` 分层约束。
4. 建立零重基建的本地开发联调闭环，将日常迭代压在秒级至分钟级，仅在定版发布时触发一次 Launchpad 构建。
5. 明确 Ubuntu NOS 与 Ubuntu-SONiC 全部用户态冲突项的决议与取舍依据（仅剩两项 Dell 侧 Ubuntu NOS 打包细节留待阶段 2 确认）。

---

## 2. 仓库划分与命名规范

### 2.1 平台模块与设备数据的仓库边界

平台模块仓库及其 Debian 源码包按 **厂商 + ASIC 系列** 划分，对应上游 `platform/<asic>/sonic-platform-modules-<vendor>`。设备数据仓库覆盖完整的 `device/` 子树，包括各厂商目录、`common/` 和 `virtual/`。

| 仓库名（GitHub `canonical/`） | 源码包名 | 目标架构 | 覆盖机型 | 源码来源 |
|---|---|---|---|---|
| `canonical/device-data` | `sonic-device-data` | `all` | 全部厂商、共享配置与 VS | 从 `sonic-net/sonic-buildimage` 提取完整 `device/` 历史，整合 `henrymao-zz/device-data` 的下游配置 |
| `canonical/platform-modules-dell-broadcom` | `platform-modules-dell-broadcom` | `amd64` | Dell 18 款 Broadcom 交换机 | 从 `sonic-net/sonic-buildimage` 子树镜像同步（取代 `henrymao-zz/platform-modules`） |
| `canonical/platform-modules-asterfusion-ac5x` | `platform-modules-asterfusion-ac5x` | `arm64` | Asterfusion CX204Y-48GT / 24GT（Marvell AC5X） | 团队自维护（重命名/重整现有 `canonical/asterfusion-platform-modules`） |
| `canonical/platform-modules-asterfusion-teralynx`（预留） | `platform-modules-asterfusion-teralynx` | `amd64` | Asterfusion CX864E 等 Teralynx 机型 | 团队自维护（按需新建） |

### 2.2 平台模块按厂商与 ASIC 分仓的原因

- **不跨厂商合进同一个源码包**：
  - 架构正交（Dell 全 `amd64`、CX204Y 全 `arm64`），合在一个 `debian/control` 会导致任一厂商改动触发全架构重编与版本号联动，`Build-Depends: linux-headers-<KVER>` 也会锁死所有厂商的内核升级节奏。
  - 不同厂商驱动（Dell GPL/Apache 混合、Marvell CPSS、Asterfusion CPLD）许可与审计边界不同，混仓会增加合规复杂度。
  - Launchpad `git-build-recipe` 原生要求仓库根目录即 `debian/`，1 仓 = 1 源码包 = 1 Recipe 工具链最简且稳定。
- **不在单厂商内跨 ASIC 合并（如 AC5X 与 Teralynx）**：
  - 跨 ASIC 的内核驱动（0% 共享）、设备树（x86 无 DTS，0% 共享）、板级 I2C/CPLD/BMC 初始化脚本（~0% 共享）几乎完全独立；唯一可能少量重叠的 `sonic_platform` Python 工具代码大多已下沉到 `sonic_platform_base`（若未来确有跨系列公共 Python 辅助代码，可单独抽 `Architecture: all` 小库包，无需绑死底层源码包）。
- **不整体拆分 `platform/marvell-prestera/`**：
  - 上游 `platform/marvell-prestera/` 内嵌两个外部 git submodule（`Marvell-switching/mrvl-prestera` 与 `Marvell-switching/sonic-platform-arm64`），Nokia 与 Marvell 参考板均跨目录读取 `../mrvl-prestera/` 且各板编译 `mvcpss.ko` 使用不同的 `CONFIG_KM_*` 宏组合；同时 Marvell 参考板与 Nokia 7215（跨 `amd64`/`arm64`/`armhf`）均尚未适配 Linux 7.0。仅拆分 Asterfusion AC5X，待出现第二款团队支持的 Marvell Prestera 硬件时再评估共享 `mrvl-prestera` 源码。

### 2.3 端到端交付架构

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

## 3. Dell 平台模块与设备数据的上游同步和打包

### 3.1 同名上游分支与确定性子树同步

**首批只建上游镜像。** `canonical/platform-modules-dell-broadcom` 提取 `platform/broadcom/sonic-platform-modules-dell/`，`canonical/device-data` 提取完整 `device/`。两仓均以 `master` 为默认分支，另建 `202006`、`202012`、`202106`、`202111`、`202205`、`202211`、`202305`、`202311`、`202405`、`202411`、`202505`、`202511`、`202605`、`202611`，每仓共 15 条分支。保留原名，方便与主仓逐支核对。不得额外创建初始化提交、标签、下游分支或工作流。

**同步来源。** 扩展本地镜像工具，复用已同步的 `canonical/sonic-buildimage` 对象。按分支核对 `sonic-net/sonic-buildimage` 与 Canonical 主仓的 SHA，只有一致的上游快照才能作为输入。不要使用当前工作树或产品分支。子树同步是独立选项，不自动加入已有定时任务。

**固定过滤规则。** 每次在全新的临时裸仓中只放入选定分支的完整历史。基线为 Git 2.53.0 和 `git-filter-repo` 2.47.0（`5df1b13a5cfd`）：

```bash
git filter-repo --subdirectory-filter "$SUBDIR" \
  --preserve-commit-hashes --preserve-commit-encoding \
  --prune-empty=auto --prune-degenerate=auto --replace-refs=delete-no-add
```

保留提交说明的原始编码和上游 SHA 引用，不保留子树提交自身的 SHA 或原签名。默认的哈希替换会随其他分支是否在场而改变：例如 `88ac742b3d74` 的 cherry-pick 来源 `5785463b5ad1` 不在 `202605` 中，批量提取时却能被识别。固定空提交和退化合并的裁剪规则；不加 `--no-ff`，它控制合并父节点的保留，并不保护推送。拒绝浅历史，不使用负范围或混入旧过滤结果。预演也必须实际过滤到临时仓，不能用过滤器的 `--dry-run` 判断最终 SHA。

**验收与更新。** 逐支和批量提取必须产生相同的分支头；每个目标根树必须等于对应源子树。独立裸仓须通过 `git fsck --full`。路径缺失、出现 gitlink 或工作流、源或目标在预演后变化时停止并复核。只创建缺失分支或快进，按仓原子推送并回读默认分支、分支集合和 SHA。目标领先或分叉时保留原状，不强推、不自动合并或删除。两仓不是同一事务，重试时仅补齐缺失项。

**保持快进。** 在目标仓之外记录每次同步的源分支、源 SHA、路径、过滤器版本和参数、过滤后 SHA、根树及提交映射。更新前检查两条祖先关系：上次源提交必须是本次源提交的祖先，远端镜像头必须是新过滤结果的祖先（均允许相等）。即使源树相同也不接受改写历史。空提交或仅修改子树外的提交不要求目标头一定变化。升级工具或变更参数前，重放所有已发布的基线并核对 SHA；不一致就停下，不重置远端。

**向 `sonic-buildimage` 回送改动。** 将可上游化的功能修复与 Ubuntu 打包分成独立提交。用 `git format-patch -k --full-index --binary` 仅导出功能补丁，在主仓目标分支上用 `git am -k --directory=<上游子目录> -3` 恢复路径并保留方括号标题。提交说明中的 SHA 不会自动映射回主仓。历史引用保留原文；新写的 `Fixes:` 应指向主仓中对应的提交，仅在子仓存在的来源用带仓名的完整链接注明。检查作者、说明、引用和差异后走上游 PR。禁止直接合并整棵镜像历史。按同一基线试回放时，目标子树必须与子仓的功能改动结果一致，其他路径不得变化。混合提交的树外部分需另行处理；如上游已改动同一处，先解决冲突并验证。上游采纳后随镜像快进，在打包分支通过 PR 消除重复差异。

**迁移提交归属。** 由我们代开 PR，保留原提交的 Git 作者姓名和邮箱，区分原作者、移植提交者和 PR 提交人。整笔迁移保留来源 SHA；跨目录提交只提取目标路径，在提交说明中注明来源仓库和原始 SHA。将移植后新增的适配另作提交，不把其他人的工作归到代开人名下。

**后续打包。** 另行从镜像 `202605` 切出 `202605_resolute`，通过 PR 合入镜像更新及 Ubuntu 改动。镜像分支应受保护，不接受下游提交。分支保护、定时写入、Henry 仓库改动、Launchpad 和 PPA 发布不属于首次镜像同步。

### 3.2 采用 `3.0 (native)` 并收口相对上游的最小差量

在缺少独立 `pristine-tar` 分支时，Launchpad `git-build-recipe` 会通过 `--allow-fallback-to-native` 自动应用 `debian/patches/` 后转为 `3.0 (native)` 构建。由于上游 `sonic-platform-modules-dell/` 自身已携带完整 `debian/` 目录，强行套用 `3.0 (quilt)` 既无法复用 `.orig.tar.xz`，又会让每次 `git merge 202605` 额外承担手工 `quilt refresh` 和 diff-of-diff 评审成本。因此统一采用 **`3.0 (native)`**。

实测统计表明，Dell 模块相对上游的实际业务代码分叉极小：

- `202605_resolute` 全部 4 个 Dell 实质提交合计仅 **9 个文件、约 40 行代码**：
  - Linux 7.0 内核 API 适配（`530a4fdb`）：7 个文件，`+27/-25` 行；
  - FPGA 驱动修复（`0eae6e19`）：1 个文件（`common/dell_fpga_ocores.c`），`+2/-1` 行；
  - `s5232f` 非 root EEPROM 权限（`4c4551f3`、`510f83d9`）：1 个文件，`+11/-1` 行。
- 此前 `henrymao-zz/platform-modules` 中 `0005` 补丁触碰的 10 个子板 `dell_*_fpga_ocores.c` 实为构建期由 `common/dell_fpga_ocores.c` 拷贝生成的副本，只需修改 `common/dell_fpga_ocores.c` 一处。
- Dell 保留上游 `/usr/local/bin` 安装路径（配 `override_dh_usrlocal:`），而仅在 `debian/*.install` 中将 systemd unit 安装目标改为 `/usr/lib/systemd/system/`（详见第 6 节 `#3` 与 `#6`），从而保持上游 27 个 `.service` 源文件 **0 diff**，且无需脆弱的构建期路径替换。

建仓与迁入改造清单：

1. `debian/source/format` 设为 `3.0 (native)`，移除 `debian/patches/`，将 Linux 7.0 适配与 `s5232f` EEPROM 权限等改动合并为清晰的 git commit（可通过 `git diff --stat 202605..202605_resolute` 随时审计全部差量）。
2. `debian/changelog` 采用 native 版本号（无 `-revision`），起始版本高于现 PPA 中 `2.0-8~...`（例如 `2.0.1` 或直接采用新源码包名从 `2.1.0` 起步），发行版为 `resolute`。
3. `debian/control` 补全 `Vcs-Git` 与 `Vcs-Browser`；`debian/rules` 中 `KVERSION ?= 7.0.0-1002-sonic` 便于本地覆盖验证。
4. 在 `~tor-networking-team` 下配置 LP Project、Code Import（指向 `202605_resolute`）与 Recipe（`build_daily = False`，`deb-version {debversion}`）。
5. 增加轻量 CI `.github/workflows/packaging-check.yml`（运行 `dpkg-buildpackage -S -d -uc -us`）。

### 3.3 独立 PR：Resolute Broadcom 镜像改用 Dell 平台包

**已定。** 从 `canonical/sonic-buildimage:202605_resolute` 单独提出 PR，消费 `canonical/platform-modules-dell-broadcom` 通过 `nos` PPA 发布的 18 个 `amd64` 二进制包。该 PR 只切换平台模块来源，不改 Dell 设备数据或 TD3 配置，不依赖全局 `sonic-device-data`、arm64 安装器或 CX204Y 整机 PR。保留现有包名和平台映射，使 Dell 可以独立验证、合入和回退。

1. **保留上游源码**：新包发布并通过验证后，将 `platform/broadcom/sonic-platform-modules-dell/` 中的下游差异还原到主仓已同步的上游 `202605` 基线。保留上游的 `platform-modules-dell.mk`，不删除目录或引入新子模块。先切换包来源，再按逆序逐笔 revert 只改 Dell 的提交。混合提交只反向应用 Dell 子树内的差异，并注明来源 SHA。核对还原后的子树与已同步上游的 Git tree SHA 一致。
2. **切换包来源**：在 `platform/broadcom/platform-modules-dell-ppa.mk` 中通过 `SONIC_ONLINE_DEBS` 引入固定版本的 18 个包。沿用 `DELL_*_PLATFORM_MODULE` 变量与 `_PLATFORM` 映射，复用 `one-image.mk` 的 `_LAZY_INSTALLS` 列表，不重复添加。
3. **同步切换构建和缓存规则**：`rules.dep` 在 Resolute 下改用配套的 `platform-modules-dell-ppa.dep`，覆盖全部 18 个在线包，不再加载针对树内源码的 `platform-modules-s6000.dep` 和 `platform-modules-dell.dep`。`platform/broadcom/rules.mk` 的对应选择如下：
   ```makefile
   ifeq ($(BLDENV),resolute)
   include $(PLATFORM_PATH)/platform-modules-dell-ppa.mk
   else
   include $(PLATFORM_PATH)/platform-modules-dell.mk
   endif
   ```
4. **同步审计项**：月度 `sonic-upstream-sync` 时检查上游 `platform-modules-dell.mk` 是否新增机型，按需补入 `platform-modules-dell-ppa.mk`。

### 3.4 全量设备数据与 Dell 平台模块在阶段 2 并行迁移

`canonical/device-data` 按第 3.1 节同步完整 `device/` 子树。`202605` 仅快进同步完整子树历史。通过 PR 将上游更新合入 `202605_resolute`，在该分支维护根目录 `debian/`、打包工具与下游配置。保留厂商目录和指向 `common/` 的符号链接，打包时再展开链接、去掉厂商层级。这样同一份共享配置可以供多个平台引用。

以 `202605` 为基线，对照 `202605_resolute`、CX204Y 支持分支和 `henrymao-zz/device-data`，保留两条产品线各自的有效配置。Dell 覆盖 18 款平台，包含 S5232F、S5248F 的动态端口拆分配置和 8 份 TD3 配置中的 `l3_ecmp_levels=2` 修复。

**CX204Y-48GT 和 CX204Y-24GT 的全部设备数据在阶段 2 迁移。** 在 `202605_resolute` 分支整合 `device/asterfusion/` 下两个平台目录的有效内容，涵盖 HwSKU、端口、缓冲区、QoS、`sai.profile`、`profile.ini`、ASK/SAI XML 及配套 `.md5` 签名，以及 `default_sku`、`installer.conf`、`platform_asic`、`pmon_daemon_control.json` 等平台文件（移除冗余的厂商残留 `machine.conf`、Python 2 旧版 `plugins/eeprom.py` 与 `platform_reboot`）。以两款机型现有的 42 个文件（每款 21 个）为核对基线，逐项验证安装路径、内容和权限。AC5X 三包继续提供内核模块、DTB、初始化服务和 `sonic_platform` wheel。Marvell 的 `mrvllibsai` 仍由官方提供。

**包名对齐 SONiC。** 保持 Git 仓库名 `canonical/device-data`，Debian `Source` 和 `Package` 均为 `sonic-device-data`，由 `nos` PPA 发布 `sonic-device-data_<版本>_all.deb`。Ubuntu NOS 的 amd64 和 arm64 镜像通过 APT 预装，Ubuntu-SONiC 在构建期以 `SONIC_ONLINE_DEBS` 锁定发布版本。两者都使用 `/usr/share/sonic/device/<platform>/`。保留上游的包名、安装路径和消费者接口，只切换来源。阶段 2 需验证以下三项。

- `src/sonic-device-data/` 位于提取范围之外。将所需 VS HwSKU 生成逻辑与校验工具纳入打包流程，保留 `lanemap.ini`、`coreportindexmap.ini`、VS profile 和 arm64 VS 硬链接。核对校验脚本对 `platform/` 的依赖，以及 VPP 和 Mellanox SIMX 的构建差异。
- `build_image.sh` 直接读取 `installer.conf` 和 `platform_asic`。确保 ONIE 安装器与镜像中的设备数据来自同一版本，同时检查 `docker-sonic-mgmt` 的打包依赖。
- Ubuntu-SONiC 按同名包升级验证 `sonic-device-data`，不得声明与自身冲突或替换自身。Ubuntu NOS 需显式从旧 `device-data` 切到 `sonic-device-data`；新包的 `Conflicts` 和 `Replaces` 针对旧名，不能假设更名会触发 APT 自动升级。发布前确认存量系统是否需要过渡包，并验证迁移与回退。两条产品线验证通过后，`202605_resolute` 树内的 `device/` 与上游保持一致，后续板级差异由独立仓库维护。

**发布前须确认平台范围。** 与 `henrymao-zz/device-data@c9a2c26` 的 242 个目录相比，叠加 TD3 和两款 CX204Y 的试做包共有 290 个目录，但缺少旧版的 26 个目录（19 款下游新增、7 款旧上游，共 980 个文件）。首两批 PR 不额外导入这些目录。须确认支持范围、再分发条件及升级与回退策略。容器内的旧文件集模拟升级和 `sonic-device-data` 1.0-1 实包替换不能代替实际产品验收。

---

## 4. Asterfusion AC5X（`platform-modules-asterfusion-ac5x`）：驱动合一与多二进制包设计

开源参考仓 `asterfusion/asternos_patches` 停留在 `202311` 分支，其原始结构为 19 个机型各自复制整套驱动与用户态代码（并混入编译产物与二进制 DTB），不具备持续上游合并价值。团队直接以 `canonical/platform-modules-asterfusion-ac5x` 为干净自维护主仓（重命名或从零重建现有 `canonical/asterfusion-platform-modules`，采用 `3.0 (native)`，主分支 `main`）。

### 4.1 合并 `x204y-48gt` 与 `x204y-24gt` CPLD 内核驱动

现有 `x204y-48gt.c` 与 `x204y-24gt.c` 各 707 行，实测仅在端口起始偏移（`49` vs `25`）、sysfs 属性组前缀（`X204Y_{48,24}GT_*`）和驱动名称上有少量差异。将其合并为单一驱动 `x204y-cpld.ko`：

- **板型识别**：对照厂商 `device.py`、24GT 实机寄存器转储及 48GT 实机读数确认，CPLD 寄存器 `0x22`（`device_type`）实际为软件写入的 PoE 功率档位（`0`=非 PoE、`1`=370W、`2`=740W），非 PoE 版 48GT 与 24GT 均读出 `0`，无法在内核驱动内靠 CPLD 自动识别。因此 `x204y-cpld.ko` 通过只读模块参数 `ports` 区分板型（默认 `48`，仅接受 `48` 或 `24`，非法值返回 `-EINVAL`）；而在用户态侧，统一的 `cx204y-init` 信任安装器按 EEPROM 核验并写入 `/host/machine.conf`（Ubuntu-SONiC）或 `/etc/machine.conf`（Ubuntu NOS）的 `onie_platform`，以纯 POSIX `sh` 匹配 `24gt`/`48gt` 自动判定端口数（支持命令行参数与 `/etc/default/cx204y` 覆写，不再在运行期重复解析二进制 EEPROM，也无需 `python3` 运行时依赖），并传给 `modprobe x204y-cpld ports=...`，零 SONiC 依赖，Ubuntu NOS 与 Ubuntu-SONiC 通用。
- **统一 sysfs 路径**：将 sysfs 属性组前缀统一为不带端口数的 `X204Y_{SYS,Reset,Sensor,Led,SFP,FAN}`（例如 `6-0040/X204Y_SFP`、`X204Y_Led`），同步更新同仓内的 `cx204y-init` 与 `sonic_platform`，消除多余分支。
- **标准 Linux hwmon ABI 导出**：用 `hwmon_device_register_with_info()` 取代已废弃的 `hwmon_device_register()`，以设备名 `x204y_cpld` 导出标准 hwmon 节点：
  - `temp1_input`（`AC5X_LM75` 无符号字节 `0..255` × 500 毫摄氏度，避免超过 63.5°C 时发生有符号溢出）+ `temp1_label`（`LM75B / AC5X`）；
  - `fan1..N_input`（`FAN{1..3}_OUTLET_RPM` × 60 RPM）+ `fan1..N_label`（`Fan 1..3`），其中 `N = (FAN_NUM == 2) ? 2 : 3`（寄存器 `0x24` 在 48GT 读出 `0` 对应 3 风扇，24GT 读出 `2` 对应 2 风扇）。
  - 由此彻底移除旧版 `/usr/local/bin/sensors` 脚本，Ubuntu NOS 的 `lm-sensors` 与 Ubuntu-SONiC 的 `sensors` / `show environment` 均可直接读取主板温度与风扇转速。
- **硬件回归**：在 CX204Y-48GT 与 CX204Y-24GT 两款真机分别完整验证 CPLD sysfs 节点、模块参数校验、SFP TX 控制、LED、标准 hwmon 温度与风扇读取。

### 4.2 同仓多二进制包拆分

单一源码包 `platform-modules-asterfusion-ac5x` 产出 3 个职责清晰、互不冲突的二进制 `.deb`，同时满足 Ubuntu NOS 统一安装与 Ubuntu-SONiC 的启动时序约束：

| 二进制包名 | 架构 | 依赖与互斥 | 包含内容 | Ubuntu-SONiC 安装时机 | Ubuntu NOS 手工 APT 安装 |
|---|---|---|---|---|---|
| `asterfusion-ac5x-modules-7.0.0-1002-sonic` | `arm64` | `Depends: linux-image-7.0.0-1002-sonic`；`Conflicts/Replaces` 旧版 `asterfusion-cx204y-modules-*` | `mvcpss.ko`、`x204y-cpld.ko`、`depmod` postinst/postrm | `INSTALLS`（镜像构建期预装） | 被板级包自动拉取 |
| `asterfusion-ac5x-dtb` | `arm64` | 无内核 ABI 依赖；`Conflicts/Replaces` 旧版 `sonic-platform-asterfusion-dtb` | `/boot/ac5-98dx35xx-asterfusion-cx204y-48gt.dtb` | `INSTALLS`（GRUB 首启内核前即需读取） | 被板级包自动拉取 |
| `platform-modules-asterfusion-cx204y` | `arm64` | 依赖以上两包；`Conflicts/Replaces` 旧版 `sonic-platform-asterfusion-x204y-48gt` 与 `sonic-platform-asterfusion-x204y-24gt` | 统一 `/usr/sbin/cx204y-init`（纯 POSIX `sh`，无 `python3` 运行时依赖；读 `/host/machine.conf` 或 `/etc/machine.conf` 的 `onie_platform` 判定 `48\|24` 并按需软链 `/etc/fw_env.config`，支持 `/etc/default/cx204y` 覆写）、单一 `/usr/lib/systemd/system/cx204y-platform-init.service`、统一 `sonic_platform` wheel（运行时通过 `sonic_py_common.device_info.get_platform()` 判定铜口数，无需 `board.py.in` 模板；两平台目录各放一份相同副本） | `LAZY_INSTALLS`（单包同时映射至 `arm64-asterfusion_cx204y_48gt_d-r0` 与 `arm64-asterfusion_cx204y_24gt_c-r0`） | 48GT / 24GT 统一的 `apt install` 主入口 |

> [!NOTE]
> - 48GT 与 24GT 的 `sonic_platform` wheel 之所以在 `/usr/share/sonic/device/arm64-asterfusion_cx204y_48gt_d-r0/` 与 `.../arm64-asterfusion_cx204y_24gt_c-r0/` 各放一份相同副本而非跨目录符号链接，是因为 SONiC `pmon` 仅将当前平台的 `/usr/share/sonic/device/<platform>` bind-mount 为容器内 `/usr/share/sonic/platform`，跨目录符号链接在容器内会悬空。已核查 `nos` PPA 的 `device-data` 包不含 `.whl` 文件，零文件冲突。
> - 仓内 vendored 的 `ac5-98dx25xx.dtsi` 与 `ac5-98dx35xx.dtsi` 拷贝自 Linux 7.0，后续 `linux-sonic` 跨主版本升级时需同步核对刷新。

**手工安装与镜像首启不同。** 上表的 APT 行为要求软件源有可用的匹配版本。Ubuntu NOS ARM64 镜像在构建期预装 旧名 `device-data` 和 DTB，用 `apt-get download` 暂存内核模块和板级包；`firstboot.sh` 用 `dpkg -i` 安装暂存包，不会下载缺失依赖。两个暂存包与预装 DTB 必须同版本。改名前的 Ubuntu-SONiC 试做镜像预装 `device-data`、模块和 DTB，首次启动用本地 APT 仓库安装板级包，关闭 `Install-Recommends`。两条镜像构建流程均须在发布前检查首启依赖已预装或已随镜像提供。

### 4.3 `canonical/sonic-buildimage` 接入与平滑过渡

- `platform/marvell-prestera/platform-asterfusion.mk` 通过 `SONIC_ONLINE_DEBS` 拉取上述 3 个包：前两个加入 `$(SONIC_ONE_IMAGE)_INSTALLS`，单个用户态包 `platform-modules-asterfusion-cx204y` 通过多值 `_PLATFORM`（`arm64-asterfusion_cx204y_48gt_d-r0 arm64-asterfusion_cx204y_24gt_c-r0`）加入 `$(SONIC_ONE_IMAGE)_LAZY_INSTALLS`（`slave.mk:1669` 与 `sonic_debian_extension.j2:861-880` 原生支持单 `.deb` 拷入 `platform/common/` 并为多平台建软链，参见 `platform/broadcom/platform-modules-arista.mk:19` 的 `sonic-platform-arista-all`）。配套的 `platform-asterfusion.dep` 需对各包声明 `_CACHE_MODE := GIT_CONTENT_SHA`（且不设 `SPATH`），以确保 `slave.mk` 正确触发在线下载规则。
- 闭环 B 本地测试包目录 `local-debs/` 仅在开发者本机 `.git/info/exclude` 忽略，不在 CX204Y 接入 PR 中修改 `sonic-buildimage/.gitignore`。
- **已定：CX204Y 首次合入即使用独立仓库发布的包。** `sonic-buildimage` 不引入 `sonic-platform-asterfusion/` 源码，也不临时导入两款机型的 42 个设备文件。镜像和 ONIE 安装器从同一份 `sonic-device-data` 包取数（见第 3.4 节），避免两处配置不一致和后续删除临时副本。
- **合入条件**：新版 `sonic-device-data` 发布前可用本地 deb 联调。正式合入 CX204Y 前，必须锁定 `nos` PPA 中的 AC5X 三包及由 `canonical/device-data` 构建、包含两款机型的全量数据包，并用发布包复验。无需等待 Dell 平台模块迁移。
- **零中断过渡**：切换完成前保留 `nos` PPA 内既有的 `asterfusion-cx204y-modules`（`1.0.3`）与 `sonic-dell-platform-modules`（`2.0-8~...`），待 Ubuntu-SONiC 与 Ubuntu NOS 均完成新包迁移并验证通过后再清理旧包。

### 4.4 CX204Y 的默认引导链

**已定。** Resolute arm64 的 CX204Y-48GT 和 24GT 经 ONIE 安装时，安装器用镜像携带的 `nos` PPA 修复版 `grub-efi-arm64-bin`（`2.14-2ubuntu1+cx204y1`）模块生成完整的 `grubaa64.efi`，写入 EFI 系统分区中 U-Boot 已使用的默认路径。不能只打包 deb 或退回使用安装环境自带的 GRUB 模块。GRUB 加载 AC5X 包提供的 DTB、带 EFI stub 修复的 `linux-sonic` 包中的原始 PE/zboot `vmlinuz` 和 initrd。保留 `efi=noruntime`，不将 VS 的 gzip 转换扩展到 CX204Y。

**安装约束。** 在改动分区前，只读确认 U-Boot 已从 eMMC 第一个分区加载 `EFI/SONiC-OS/grubaa64.efi`；匹配时沿用该路径，安装器只更新 EFI 文件和菜单，不重写 SPI 环境。不匹配时在分区前停止。失败后的菜单续装不能替代修补版完整 ONIE 安装验收。

**48GT 实测边界。** 原厂 ONIE 2023.05 的 BusyBox 1.25.1 用默认配置写完第一个 4 KiB 块后即报告 `End of range reached`。该配置只允许写一个块，而环境区有 64 KiB。把逻辑块大小临时设为 64 KiB 后，在 Rescue 中用原厂工具添加、读回和删除临时变量均成功，删除后 4 MiB 全片与进入 Rescue 时逐字节一致。此前 Ubuntu SONiC 的 `libubootenv` 也完成了实写测试，按名称排序后的环境与安装失败前的备份逐字节一致。两次测试均保留全部 55 个原变量的值，变化只涉及环境区首个物理块，未验证跨块数据变化、断电恢复或 24GT。这不改变安装器只读检查的约束。

**理由与验收。** 旧 GRUB 2.04 不识别该 zboot 内核，未修补的 2.14 在厂商 U-Boot 下会因 `net.mod` 崩溃。48GT 手动加载修复版 EFI 文件已启动到登录，不能替代默认安装验收。两款机型需分别核对内核与 deb 中的文件逐字节一致、EFI 文件使用修复版模块，并验证 ONIE 安装后无需手动选择即可启动到 SONiC。

**已定：必须从 ONIE 安装。** 运行旧测试镜像或 AsterNOS 的 CX204Y 必须进入 ONIE 重新安装，不支持在原系统内迁移引导链。仅更新 GRUB 菜单不会替换 EFI 文件，旧 GRUB 可能无法加载原始 PE/zboot 内核。对这两类来源，安装器应在改动磁盘或启动配置前拒绝原地安装，并提示从 ONIE 安装。

### 4.5 CX204Y 的 U-Boot 环境：安装时只读，运行时共享布局

**已定。** Ubuntu NOS 和 Ubuntu-SONiC 沿用固件现有的 EFI 路径，由 GRUB 管理系统启动。两者共享板级环境布局和运行时配置逻辑，不共享 GRUB 菜单或磁盘分区实现。安装、升级、回退和平台初始化均不自动写 SPI。改变固件启动目标不在本方案内。

- **两个安装器。** 从 ONIE 安装时，即使已知平台名，也要用 EEPROM 核对 CX204Y 板型。仅允许原厂别名或与 EEPROM 一致的受支持机型。在第一次磁盘变更前核对目标 eMMC、ONIE-BOOT、`bootcmd`、`bootefi`、`kernel_addr_r` 和 `efi_image`，并核对 ESP。若 ONIE 已将 ESP 挂载到 `/boot/efi`，只读检查其来源、VFAT 类型、读写挂载状态和 EFI 目录，不再重复挂载。若未挂载，则尝试只读挂载 VFAT 再卸载。后续分区和引导安装沿用已核验的设备，不再用模糊标签选盘，也不在生成菜单时重读固件。无法可靠识别、读失败或路径不匹配时停止，不能回退到写入尝试。48GT 原厂 ONIE 能用自带配置正确读取环境，因此不把新系统中的 `fw_env` 作为安装前提。写后只比较 `efi_image` 不能证明写入成功：原值可能已经匹配，且写失败前可能已擦写部分数据。普通 UEFI 平台不受影响。
- **`canonical/device-data`。** 按已验证的板型在 `asterfusion/<platform>/fw_env` 提供布局，安装到 `/usr/share/sonic/device/<platform>/fw_env`。不存变量值、整片备份或可执行脚本。该文件是第 3.4 节 42 个基线文件之外的新增项。若两款板型独立验证后布局相同，源码中 24GT 用相对符号链接复用 48GT 的文件，打包时为两个平台各展开一份普通文件。
- **`canonical/platform-modules-asterfusion-ac5x`。** 信任两个安装器按 EEPROM 核验并写入 `/host/machine.conf`（SONiC）或 `/etc/machine.conf`（Ubuntu NOS）的 `onie_platform`，`cx204y-init` 不在运行期二次校验 EEPROM 或另设板型白名单，也不用端口数覆写选择 SPI。当 `/usr/share/sonic/device/<onie_platform>/fw_env` 存在且 `/etc/fw_env.config` 尚未存在时，由 `cx204y-init` 直接建立软链，保留管理员既有配置；缺少 `machine.conf`、未知别名或数据包尚未提供 `fw_env`（如当前 24GT）时静默跳过。沿用 `marvell-prestera` 其他平台惯例，不新增 `prerm` 清理脚本、运行期状态文件、独立 Python 程序、dpkg 触发器、配置副本或启动时访问 SPI。数据包更新会直接影响默认配置，因此在发布前验证布局与实际 MTD 相符。默认配置对读写工具都生效，需核对 GRUB 配置缺失时的 U-Boot 回退行为。

**平台包依赖（试做）。** 沿用上游平台包惯例，不在 AC5X 板级包中新增对 `sonic-device-data` 或 `libubootenv-tool` 的 `Depends`、`Recommends` 或 `Suggests`。由两条产品线在构建镜像时显式提供并验证数据和工具；包名匹配不保证包含目标板的 `fw_env`。AC5X 三包之间保留精确版本依赖。

**48GT 实测配置。** `/dev/mtd0 0x3f0000 0x10000 0x10000`，逻辑块 64 KiB，物理擦除块仍为 4 KiB。此布局在同一台 48GT 的厂商 ONIE 和 Ubuntu SONiC 上均实写通过。不要将厂商自带的四列、末项 `0x1000` 配置用于写入；在该版 BusyBox 上会写完第一块后报错。Ubuntu 和 BusyBox 的 `-f` 语义不同，不能照搬命令。

**2026-12-30 端到端验收。** 从[已恢复的 AsterNOS](../2026-12-30-cx204y-factory-backup-restore-zh.md#6-已装-grub-214p3-缩为-32-gib-时的同机恢复) 进入 ONIE Rescue。测试镜像 `HEAD.0-dirty-20261230.171124` 使用 `9ae531b7d1` 基线和 SONiC 01–03 试做补丁。`sonic-device-data 2.1.0` 本机从源码包重建，AC5X 三包 `2.0.2` 本机交叉编译；ARM64 服务器用本地文件源代替 PPA，增量构建 Dockerfile/supervisord 镜像。服务器重封装只改变 `installer/platform.conf`，`fs.zip` 不变。最终 `.bin` SHA-256 为 `6e468b32357b457df7718c675a0fff88b48446e95ef24124a11e83ba5500c568`。

- 完整安装器返回 0，无补装。GRUB 2.14 默认启动原始 PE/zboot 内核 `7.0.0-1002-sonic`。安装后和首启后分别两次回读 4 MiB NOR，与本轮初始值一致。板级初始化程序与被测源码一致，默认链接指向 48GT 设备数据。
- 先用 RAM 文件预演，再用 `libubootenv-tool 0.3.5-0.2` 和默认配置（不传 `-c`）增删一个非启动临时变量。两次实写均返回 0、stderr 为空。变量数 55 → 56 → 55；每步环境 CRC 正确、固件区未变、全片符合独立预测。删除后与本轮初始全片逐字节相同。正常重启后 boot ID 改变，默认链接、NOR 双读、服务、端口和硬件监测复验通过。

**未覆盖。** 未验证基于 `machine.conf` 与 `device_info.get_platform()` 精简后的 `cx204y-init` / `board.py`（`2.0.2` 清理重复 EEPROM 解析、`2.0.3` 叠加 `/etc/fw_env.config` 软链）、清理 6 个厂商残留后的 `device-data` 42 文件基线，以及收紧后的 `platform_cx204y.conf` / `install.aarch64.sh` 启动路径校验的实机安装与启动（上述 12-30 实机验收使用的是调整前版本；调整后目前仅经本地离线交叉构建、GitHub Actions 源码包检查、`stage.py` 打包验证与 `dash`/`busybox ash`/Python 模拟测试验证）、真实 PPA 升级与回退、冷构建、异常断电、长变量跨擦除块写入、真机不匹配分支或 Ubuntu NOS 整机。24GT 独立确认布局和工具行为后再启用。两条产品线均需验证不匹配时分区未动，成功时 SPI 全片不变且默认引导到目标系统。实写需另行授权；运行时配置不是安装器修复的发布前提。

---

## 5. 轻量级开发、联调与 Launchpad 发版工作流

### 5.1 Launchpad 真实延迟特征与定位

通过 Launchpad API 统计 `ppa:tor-networking-team/nos` 近期真实构建与发布记录（当前 `private: False`、`require_virtualized: True`、`relative_build_score: 0`）：

| 典型构建记录 | 排队等待 (`WAIT`) | 构建耗时 (`BUILD`) | Publisher 签发延迟 | 总耗时 |
|---|---:|---:|---:|---:|
| `asterfusion-cx204y-modules` 1.0 – 1.0.3 (arm64, 直接 `dput`) | 9s – 36s | 4m39s – 55m48s | **10m11s – 41m29s** | 23m – 66m |
| `grub2-unsigned` 2026-12-11 (amd64) | **4h 22m** | 32m | — | ~5h |
| `grub2` 2026-12-10 (arm64 / amd64) | **2h 53m / 11h 39m** | 7m / 33m | — | 3h – 12h |
| `switchdevd` 2026-12-03 (amd64) | **37h 00m** | 5m | — | 37h |

两项结论决定工作流设计：

1. **开发与发版必须彻底解耦**：即便向 Canonical 内部申请调高 `ppa:tor-networking-team/nos` 的 `relative_build_score`（强烈建议提单申请，可显著缓解 3h–37h 排队堵车，同时保持 PPA 公开），**也无法消除 PPA Publisher 常态 20–40 分钟的批处理签发延迟**。Private PPA 会破坏公开 CI 与匿名 `apt`/`curl`，不适用于 `nos` PPA；自建 APT 仓库运维成本高且会割裂现有 PPA 体系，暂不引入。
2. **不在各平台仓库内堆砌重型 CI**：公开仓仅保留极简的 `packaging-check.yml`（源码包打包检查），不做 PR 期预编译分发，也不做复杂的 reproducible build 基建。

**为什么 `sonic-buildimage` 走 `SONIC_ONLINE_DEBS` 而不将 `nos` PPA 加入全局 APT 源**：Ubuntu NOS 直接将 `ppa:tor-networking-team/nos` 写入系统 APT 源；而 `canonical/sonic-buildimage` 选择在各 `*-ppa.mk` 中通过 `SONIC_ONLINE_DEBS` 指定精确 `.deb` URL，原因有三点：（1）**显式版本锁定**——版本精确固化在 git 与 `SONIC_DPKG_CACHE` 中，避免随 PPA 更新静默漂移；（2）**收敛影响半径**——同一 `nos` PPA 还托管了 `socat`、`grub-efi-*` 与 `linux-sonic`（`+cx204y1`）等包，加入全局 APT 会波及无关 SONiC 平台（`vs`、`broadcom` 等）；（3）**贴合 `LAZY_INSTALLS` 机制**——SONiC 平台包并非 `apt-get install` 进共享 rootfs，而是原样暂存为 `platform/common/` 下的 `.deb` 文件并在首次启动时安装。此外，Launchpad PPA 会在发布新版本后从 `Packages.gz` 与 `pool/` 中同步清理被取代的旧版二进制包；因此保障双产品线稳定性的关键在于通过下文本地闭环（或个人测试 PPA、以及后续按需引入的 `nos-stable` PPA）把日常开发迭代隔离在 `nos` PPA 之外。

### 5.2 `rules/config.user` 变量覆写机制

在 `sonic-buildimage` 中，`Makefile.work` 拉起 Docker slave 容器时仅向 `slave.mk` 转发白名单内的固定变量，**从宿主 `make` 命令行传入自定义变量会被静默丢弃**。真正零改动生效的入口是已 `.gitignore` 的 `rules/config.user`（`slave.mk:159` 在容器内直接 `-include $(RULES_PATH)/config.user`，顺序早于 `slave.mk:299` 的 `include $(PLATFORM_PATH)/rules.mk`）。

各 `*-ppa.mk` 以 `?=` 声明源地址与版本：

```makefile
ASTERFUSION_AC5X_PPA_URL ?= https://ppa.launchpadcontent.net/tor-networking-team/nos/ubuntu/pool/main/p/platform-modules-asterfusion-ac5x
ASTERFUSION_AC5X_VER     ?= 2.0.0~ubuntu26.04.1
```

每个包保持 `$(deb)_SKIP_VERSION = y`（绕过 `buildinfo` 版本检查钩子，使 `slave.mk:755` 的 `curl` 原生支持 `file://` 协议）。

### 5.3 三个开发与发布闭环

- **闭环 A：本地改代码 → 真机验证（约 5 秒构建、1 分钟内上机，零等待 Launchpad）**
  - **x86_64 原生交叉构建（优于 QEMU 模拟）**：对 `arm64` 包，QEMU user-mode 下执行 `apt-get` 与编译过慢，不适合日常闭环 A。标准做法是在 `debian/rules` 中加入 `DEB_BUILD_ARCH != DEB_HOST_ARCH` 判断（自动传入 `ARCH=$(DEB_HOST_ARCH_CPU) CROSS_COMPILE=$(DEB_HOST_GNU_TYPE)-`，在原生 arm64 节点与 Launchpad buildd 上完全无操作），在原生 x86_64 Ubuntu 26.04 容器中安装 `gcc-aarch64-linux-gnu`、解包 `nos` PPA 的 arm64 `linux-sonic-headers-7.0.0-1002` 与 `linux-headers-7.0.0-1002-sonic`，再用宿主 x86_64 `gcc` 仅重编 `scripts/basic/fixdep` 与 `scripts/mod/modpost` 两个宿主工具（传 `-I$K/scripts/include -I$K/scripts/mod`，切勿加 `-I$K/include` 以免在 GCC 15 C23 下遮蔽 libc 头文件；耗时 <1 秒）。实测全量产出 3 个 arm64 `.deb` 仅约 **5 秒**（amd64 包则直接本机容器原生构建）。
  - **debhelper 13 增量构建防坑**：直接运行 `dpkg-buildpackage -b -nc` 会命中 `debian/debhelper-build-stamp` 而静默跳过 `override_dh_auto_build`（导致 Python/DTS/C 修改未打进 `.deb`）。增量构建前必须先执行 `rm -f debian/debhelper-build-stamp`，再跑 `dpkg-buildpackage -b -nc -uc -us`（交叉构建容器内因直接解包了 arm64 headers，另加 `-d -aarm64` 跳过宿主 `Build-Depends` 检查；实测约 3 秒重编用户态，同时 kbuild 仍跳过未改动的 `.ko`）。
  - **实机原地热替换 `sonic_platform` wheel 注意事项**：SONiC 的 `pmon`（`dockers/docker-platform-monitor/start.sh`）与 `cx204y-init` 均使用固定文件名 `sonic_platform-1.0-py3-none-any.whl`，已安装同名版本时会跳过覆盖（上游假定版本升级走整镜像替换，避免每次 `pmon` 重启白耗 5–7 秒）；正常发版无需改动 `cx204y-init` 或 `pmon`。仅在闭环 A 实机原地热更 Python 代码时，手动补跑一次 `pip3 install --no-index --no-deps --force-reinstall`（`pmon` 容器内另加 `--break-system-packages`）即可生效。
- **闭环 B：本地包 → `sonic-buildimage` 整镜像联调（2～3 分钟，零等待 Launchpad）**
  - 将闭环 A 产出的 `.deb` 放入 `<sonic-buildimage>/local-debs/`（经本机 `.git/info/exclude` 忽略，slave 容器内路径为 `/sonic/local-debs`）。
  - 清除 `target/debs/resolute/` 下对应旧包，并在本地 `rules/config.user` 追加 3 行覆写（**必须使用 `SONIC_DPKG_CACHE_METHOD = rcache` 或 `none`**，防止 `slave.mk:749` 的 `LOAD_CACHE` 覆盖本地包或 `SAVE_CACHE` 将实验包污染进共享缓存）：
    ```makefile
    ASTERFUSION_AC5X_PPA_URL = file:///sonic/local-debs
    ASTERFUSION_AC5X_VER     = 2.0.0
    SONIC_DPKG_CACHE_METHOD  = rcache
    ```
  - 增量重建目标镜像（仅重跑 `build_debian.sh` 与镜像打包），验证后移除 `rules/config.user` 中这 3 行即恢复正式 PPA。若需跨机（如 Testflinger）临时拉取未合入包，将 `*_PPA_URL` 指向个人测试 PPA 即可。
- **闭环 C：定版发包 → Launchpad `nos` PPA → `sonic-buildimage` 单行 bump PR（全流程仅等 1 次）**
  - 合并平台仓 PR → 递增 `debian/changelog`（`3.0 (native)` 版本）→ 打 tag 并推送。
  - 运行发版脚本后台自动完成：`code_import.requestImport()` → 等待导入 → `recipe.requestBuilds()` → 轮询 buildd 与目标 `.deb` URL 直到返回 **HTTP 200** → 输出可直接写入 `.mk` 的 `*_VER`。
  - 在 `canonical/sonic-buildimage` 提 1 行 bump PR 过正式 CI。
  - *紧急逃生门*：若 Code Import 故障或急需热修，因采用 `3.0 (native)`，可本地 `dpkg-buildpackage -S && debsign && dput ppa:tor-networking-team/nos *.changes` 跳过前两步直进 buildd（同步推送对应 git tag，且下次切回 Recipe 时递增版本号以遵守 `X~ubuntu26.04.1 < X` 比较规则）。

### 5.4 工具脚本归属：`canonical/networking-skills`

上述本地联调与 Launchpad 触发小脚本不放入任何公开平台仓或 `sonic-buildimage`，统一作为新 skill（例如 `nos-platform-modules`）合入团队内部仓 `canonical/networking-skills`，复用其 `make check` 校验与跨 agent / 独立 Python CLI 分发机制：

1. **本地联调助手**：容器增量构建 `.deb` → 复制到 `local-debs/` → 切换/恢复 `rules/config.user` 覆写块并清理旧缓存目标。
2. **`lp-release` 发版监控脚本**：基于 `launchpadlib` 串联 `requestImport`、`requestBuilds`、队列进度打印与 HTTP 200 发布等待。
3. **紧急 `dput` 校验助手**：检查版本号单调高于 PPA 现状（防止 `~ubuntu26.04.1` 后缀引发版本倒退）并执行源码打包与上传。

---

## 6. Ubuntu NOS vs Ubuntu-SONiC 用户态冲突决议与取舍依据

### 6.1 总体原则：底线统一，不强求形态对称

Dell 与 Asterfusion CX204Y 在双产品线共享用户态包时的 9 项冲突点，按风险属性分两层处理，**不为了形式对称而强行要求两仓内部实现完全一致**：

- **跨产品线硬底线（全部仓库统一遵守）**：零 `dpkg` 文件冲突、Ubuntu NOS 上零运行报错（不因缺失 SONiC 命令或内核 MPLS 模块退出）、`postinst` 在 chroot 构建期安全、非 root Rock 容器可读 EEPROM、`Depends` 不绑死 SONiC 运行时包。
- **打包卫生与路径习惯（按上游维护模式差异化取舍）**：CX204Y 是团队自维护干净仓，无上游合并包袱，直接严格遵循 Debian Policy（`/usr/sbin`、`dh_installsystemd`、无 `override_dh_usrlocal`）；Dell 按月跟踪 `sonic-buildimage` 上游，对 Ubuntu NOS 无实质功能冲突的历史路径优先保持上游原样，避免脆弱的构建期路径重写与长期合并债。

### 6.2 冲突项决议总表

| # | 冲突项 | Dell 方案 | CX204Y 方案 | 决议状态 |
|---|---|---|---|---|
| 1 | **`sensors` 命令路径冲突** | 17 款自带该脚本的主板全部删除 `/usr/bin/sensors`（`s6000` 原未提供） | 删除 `/usr/local/bin/sensors` 与 `*_sensors.py`；由 `x204y-cpld.ko` 导出标准 hwmon ABI | 已拍板 |
| 2 | **init 脚本依赖 `sonic-cfggen` / `pip3`** | `*_platform.sh` 的 `install_python_api_package()` 加 `command -v sonic-cfggen` 守卫 | `cx204y-init` 的 wheel 安装段加 `command -v sonic-cfggen` 守卫 | 已拍板 |
| 3 | **`/usr/local/{bin,sbin}` vs `/usr/{bin,sbin}`** | **保留上游 `/usr/local/bin` + `override_dh_usrlocal:`**（不重写路径） | 唯一脚本迁至 `/usr/sbin/cx204y-init`，删除 `override_dh_usrlocal:` | 已定方向（阶段 2 确认 PPA 验收） |
| 4 | **`postinst` 服务操作与 chroot 安全** | 保留 18 个现有 `postinst`，补 `[ -d /run/systemd/system ]` 与带内核版本/`System.map` 守卫的 `depmod` | 使用 `dh_installsystemd`；`watchdog-control.service` 仅在 systemd 运行且 unit 文件存在时 `mask` | 已拍板 |
| 5 | **MPLS 模块与 sysctl 加载** | 无 | `modprobe` 容错加载（仅当两模块均加载成功时写 `sysctl \|\| true`） | 已拍板 |
| 6 | **systemd unit 路径与依赖** | 仅改 `debian/*.install` 迁至 `/usr/lib/systemd/system/`；保留原 `Before=` | 装至 `/usr/lib/systemd/system/`；保留 `Before=config-setup.service` | 已拍板 |
| 7 | **系统配置文件所有权（`/etc/fancontrol`）** | 共享包不占有 `/etc/fancontrol`，改放样例/设备路径 | 无 | 已定方向（阶段 2 与 Ubuntu NOS 确认启用方式） |
| 8 | **非 root 权限（Rock 容器兼容）** | 保留 `s5232f` EEPROM 权限修复 | 保留 `cx204y-init` 对 `7-0050/eeprom` 的 `chmod 0444` | 已拍板 |
| 9 | **`sonic_platform-*.whl` 运行时依赖** | 装至 `/usr/share/sonic/device/<platform>/`，不声明 SONiC `Depends` | 在 48GT/24GT 两平台目录各放一份相同 wheel，不声明 SONiC `Depends` | 已拍板 |

### 6.3 逐项取舍与弃用备选方案原因

1. **`#1` `sensors` 命令路径冲突（选方案 1：双仓均不占 `sensors` 路径 + CX204Y 内核导出 hwmon ABI）**
   - **依据与影响评估**：
     - *CX204Y*：SONiC 宿主已通过 `rules/docker-platform-monitor.mk:75` 安装 `cmd_wrapper:/usr/bin/sensors`（转发 `docker exec pmon sensors`）；旧 `/usr/local/bin/sensors` 反而经 `$PATH` 劫持它并因 Ubuntu 26.04 缺少 `python` 命令报错。改由 `x204y-cpld.ko` 直接导出标准 `temp1_input` / `fan1..N_input` 后，实机验证 SONiC 下 `sensors` 与 `show environment` 均正常输出 MDIO PHY、AC5X 温度及全部风扇，Ubuntu NOS 下 `lm-sensors` 原生可用。
     - *Dell*：逐板审计 18 款 Dell 主板中自带 `scripts/sensors` 的全部 17 款（`s6000` 原先即未提供）分为三类：`s6100` / `z9100`（`sonic-mgmt` `sku-sensors-data.yml` 中仅有的两款 Dell 机型）原本就只执行 `docker exec pmon sensors`，删后行为 **0 变化**；`e3224f` / `n3248pxe` / `n3248te` / `s3248t` 配有 `sensors.conf` 走标准 hwmon，且旧 `platform_sensors.py` 使用 `#!/usr/bin/python` 在 26.04 已损坏，删后反而恢复标准输出；其余 11 款 BMC/IPMI 机型（`s5212f`/`s5224f`/`s5232f`/`s5248f`/`s5296f`/`s5448f`/`z9264f`/`z9332f`/`z9432f`/`z9664f`/`z9864f`，无 `sensors.conf`）删后 `show environment` 不再附带 IPMI 机框温度/风扇/电源文本（保留 CPU `coretemp`），但 `show platform temperature`/`fan`/`psustatus`（走 `sonic_platform` API）、`pmon` 守护进程与 `sonic-mgmt` `test_sensors.py` 均不受影响，Ubuntu NOS 侧运维也直接用 `ipmitool sdr list` 查 BMC 传感器。
   - **为什么不选备选方案（方案 2：改造 SONiC `pmon` `cmd_wrapper` 或 `show environment` 按条件调用 `platform_sensors.py`）**：方案 2 必须在 SONiC 的 `show`/`pmon` 通用封装层长期维护 Resolute 专有补丁，仅为了在 `show environment` 中重复输出已有 `show platform *` 覆盖的 IPMI 文本，破坏 `show environment` 对应标准 `lm-sensors` 的职责边界并增加上游同步负担。

2. **`#2` init 脚本依赖 `sonic-cfggen` / `pip3`（选运行时守卫）**
   - **依据**：CX204Y `cx204y-init` 启用了 `set -eu`，在 Ubuntu NOS 上无条件调 `sonic-cfggen` 会以 127 退出导致 service `failed`；Dell 各板 `*_platform.sh` 的 `install_python_api_package()` 虽未开 `set -e`，但会产生 stderr 噪声与潜在非零返回码。以 `if command -v sonic-cfggen >/dev/null 2>&1` 守卫后，双产品线行为均干净无错。
   - **为什么不拆分为 `-nos` 与 `-sonic` 两个板级包**：仅为了隔离几行 shell 逻辑就把每个板级包拆倍（Dell 将从 18 个翻倍到 36 个二进制包），显著抬高打包与测试矩阵复杂度，收益远不如运行时守卫。

3. **`#3` `/usr/local/{bin,sbin}` vs `/usr/{bin,sbin}`（明确不强行统一：CX204Y 用 `/usr/sbin`，Dell 保留 `/usr/local/bin`）**
   - **依据**：CX204Y 唯一脚本 `cx204y-init` 无任何外部硬编码调用者，直接迁到 `/usr/sbin/cx204y-init` 并移除 `override_dh_usrlocal:` 零风险且符合 Debian Policy §9.1.2。而对 Dell 做全仓审计发现，`/usr/local/bin/` 硬编码不仅出现在 27 个 `.service` 文件中，还分散在 SONiC 树内 `files/build_templates/docker_image_ctl.j2:398`（`PSENSOR="/usr/local/bin/platform_sensors.py"`）、Dell `s3248t`/`s5448f`/`z9664f` 的 `platform-modules-*.sh`、`s6100/sonic_platform/component.py` 与 `s6100_*.sh`，且 `pddf-platform-init.service` 调用的 `/usr/local/bin/pddf_util.py` 属于 SONiC 宿主包而非 Dell 包（盲目替换会破坏 PDDF）。
   - **为什么不采用构建期路径替换或 `henrymao-zz` 补丁 `0004` 将 Dell 迁往 `/usr/bin`**：保留 `/usr/local/bin` + `override_dh_usrlocal:` 在 Ubuntu NOS 上没有任何运行时冲突，却能规避跨仓隐性路径断链和每月上游合并维护成本（阶段 2 仅需确认 Ubuntu NOS PPA 验收流程不硬性拒绝 `/usr/local/`）。

4. **`#4` `postinst` 服务操作与 chroot 安全（底线统一，写法各取最小代价）**
   - **安装与启动分开处理**：18 个上游 Dell `postinst` 都没有检查 systemd 是否运行，17 个还直接调用 `depmod -a`。对目标 ABI 检查 `System.map` 后再更新模块索引。由 `dh_installsystemd` 仅启用原有的主服务及指定的两个辅助服务，保留 `postinst` 的在线启动顺序与非阻塞选项。避免 SysV 脚本重复启动，也不随包安装启动 PDDF 或 SSD 监控。CX204Y 只在 systemd 运行且 `watchdog-control.service` 存在时屏蔽该服务。
   - **Dell 模块路径与索引**：保留上游 `INSTALL_MOD_PATH`，让 `modules_install` 先把模块放入包暂存目录的 `lib/modules/`。Resolute 的 `dh_installmodules` 只扫描这里，由它生成 `postinst` 和 `postrm` 的 `depmod` 片段。在 `Build-Depends` 中加入 `dh-sequence-movetousr`，让 `dh_movetousr` 在扫描后将模块移至最终的 `/usr/lib/modules/<ABI>/extra/`。不在 18 个脚本里重复维护 `depmod`。
   - **验收**：逐板检查生成的脚本与离线启用链接，模拟有无 `sonic-cfggen` 和 `pip3` 的环境。按 SONiC `LAZY_INSTALLS` 流程试装后执行 `dpkg -P`，确认模块索引不再引用已卸载的文件。离线安装成功不等于实机成功启动。

5. **`#5` MPLS 模块与 sysctl 加载（仅 CX204Y：选容错加载）**
   - **依据**：写成 `if modprobe mpls-router 2>/dev/null && modprobe mpls-iptunnel 2>/dev/null; then sysctl -w net.mpls.platform_labels=1048575 || true; fi`，在缺 MPLS 模块的 Ubuntu NOS 内核上静默跳过、不触发 `set -eu` 中断，同时在 Ubuntu-SONiC 上完全保留原行为。
   - **为什么不从 `cx204y-init` 剥离到独立 SONiC unit/包**：为 3 行命令额外维护独立 systemd unit 或 SONiC 专有包得不偿失。

6. **`#6` systemd unit 路径与依赖（双仓均迁至 `/usr/lib/systemd/system/` 并保留原 `Before=`）**
   - **依据**：systemd 原生静默忽略不存在的 `Before=` 目标（CX204Y 的 `Before=config-setup.service`、Dell 的 `Before=pmon.service determine-reboot-cause.service` 在 Ubuntu NOS 上完全无害）。
   - **为什么 `#3` 保留了 Dell 的 `/usr/local/bin`，而 `#6` 仍把 Dell unit 迁至 `/usr/lib/systemd/system/`**：systemd 按单元名而非绝对路径解析 unit（包括 drop-in 目录 `/usr/lib/systemd/system/<unit>.d/`），迁移仅需改 `debian/*.install` 中 27 个 `.service`、1 个 `.timer`（`s6100-ssd-monitor.timer`）与 4 处 `systemd-reboot.service.d/override.conf` 的安装目标，全部上游 unit 源文件保持 0 diff，既无任何硬编码路径断链风险，又避免包管理器占用面向管理员本地覆写的 `/etc/systemd/system`。

7. **`#7` `/etc/fancontrol` 所有权（仅 Dell `n3248te`：共享包不直接占有 `/etc/fancontrol`）**
   - **依据**：审计确认上游 Dell 仓与 `device/dell/` 均不分发 `/etc/fancontrol`（SONiC `pmon` 从 `/usr/share/sonic/platform/fancontrol` 拷贝），`/etc/fancontrol` 是 `henrymao-zz` 提交 `c4d8c8cc` 为 Ubuntu NOS `n3248te` 单独引入的。改为放在样例或设备路径（如 `/usr/share/doc/platform-modules-n3248te/examples/fancontrol` 或 `/usr/share/sonic/device/x86_64-dellemc_n3248te_c3338-r0/fancontrol`），阶段 2 与 `henrymao-zz` 最终确认 Ubuntu NOS 侧的启用机制。
   - **为什么不直接打包安装 `/etc/fancontrol`**：直接占有 `/etc/fancontrol` 容易与系统 `fancontrol` 包或运维手工配置发生 dpkg conffile 冲突，且会在 SONiC 宿主上引入非预期配置文件。

   - **N3248TE 驱动切换单独验收。** 延迟探测修复不依赖 EMC2305 驱动选择。首批保留上游 `emc2305.c` 和编译规则，不整组迁入 Henry 的八个提交。后续若改用内核驱动，仅停编板内副本，保留上游源码。驱动切换须同时处理 `sonic_platform` 对 hwmon 路径的读取和两条产品线的风扇控制；在 N3248TE 上验证首次安装、重启、升级与回退时的实际驱动、转速、故障状态，以及控制服务未启动或配置失效时的安全转速。验证前不切换驱动，也不以仍带板内驱动的试做包替换 Ubuntu NOS 已发布版本。
   - **包内容不等于加载结果。** 在 Resolute amd64 容器中合并 `linux-modules-7.0.0-1002-sonic`（`7.0.0-1002.2`）与各板模块后运行 `depmod` 和 `modprobe --show-depends emc2305`。原 SONiC N3248TE `1.1` 和试做 `2.1.0` 的 N3248TE、N3248PXE、E3224F、S3248T 都解析到 `kernel/drivers/hwmon/emc2305.ko.zst`，而不是 `extra/emc2305.ko`。这只是离线解析，未加载模块，不代表任一产品实机。发布前需分别确认目标镜像的模块优先级与实际绑定；本批不改优先级。

8. **`#8` 非 root 权限（Rock 容器兼容：双仓全保留）**
   - **依据**：保留 CX204Y `chmod 0444 7-0050/eeprom` 与 Dell `s5232f` EEPROM 权限修复，对 Ubuntu NOS 完全无害。
   - **为什么不推给 SONiC 容器启动时自行处理**：Rock 架构下守护进程以非 root 身份运行，容器内无权 `chmod` 宿主 sysfs 节点；必须在宿主板级初始化阶段统一放开只读权限。

9. **`#9` `sonic_platform-*.whl` 运行时依赖（保留 wheel、不声明 SONiC `Depends`）**
   - **依据**：wheel 仅约 11 KB，放在 `/usr/share/sonic/device/<platform>/sonic_platform-1.0-py3-none-any.whl` 在 Ubuntu NOS 上完全惰性，仅在 SONiC 侧按需安装。
   - **为什么不把 wheel 拆进独立 `*-sonic` 包**：避免仅为十几 KB 的静态文件将全部板级包数量翻倍（Dell 将由 18 个增至 36 个）。

---

## 7. 迁移与落地顺序

按依赖关系分四个阶段推进，确保全过程不中断现有镜像构建与设备部署：

1. **阶段 0：对齐整体设计**
   - 团队评审本设计文档，对齐整体架构边界：按 `(Vendor, ASIC)` 拆分仓库、分支管理模型（`202605` + `202605_resolute` / `main`）、`3.0 (native)` 与上游代码同步策略、本地联调与 `nos` PPA 发版策略，以及第 6 节冲突决议（仅剩 Dell 侧 `#3`/`#7` 两项 Ubuntu NOS 细节在阶段 2 最终确认）。
   - 向 Canonical 内部提单申请调高 `ppa:tor-networking-team/nos` 的 `relative_build_score`。
2. **阶段 1：迁移 CX204Y 的 AC5X 平台模块三包**
   - 将现有 `canonical/asterfusion-platform-modules` 重命名/重整为 `canonical/platform-modules-asterfusion-ac5x`（更新 LP Code Import URL 与 Recipe）。
   - 落地 `x204y-cpld.ko` 单驱动合一（`ports=48|24` + 标准 hwmon ABI）、3 个二进制包拆分（单用户态包 `platform-modules-asterfusion-cx204y`，运行时按安装器写入的 `machine.conf` 与 `device_info.get_platform()` 自动区分 48GT/24GT）与第 6 节决议（`#1–#6, #8, #9`）；在 CX204Y-48GT 与 CX204Y-24GT 两台真机上完成硬件回归与 Ubuntu NOS / Ubuntu-SONiC 双线验证。
   - 本阶段交付 AC5X 三包，不单独合入依赖树内设备数据的 CX204Y 镜像。
3. **阶段 2：并行迁移 Dell 平台模块和全量设备数据，接入 CX204Y 整机**
   - 按第 3.1 节建立两个纯上游镜像。后续按第 3.4 节准备数据包，在打包分支就绪后配置 Launchpad Code Import 和 Recipe。
   - **迁移 CX204Y-48GT 和 CX204Y-24GT 的全部设备数据**，与 Dell 及其他厂商的数据一起发布。验证 Ubuntu NOS 升级、Ubuntu-SONiC 镜像构建、VS 配置生成和 ONIE 安装器取数，并确认两个 HwSKU 的 `syncd` 均能读取配套的 SAI 配置。
   - **建议的主仓 PR 拆分**：全局 `sonic-device-data` 接入（含 ONIE 取数和管理容器）与通用 arm64 UEFI/DTB 安装器支持可并行评审。两者合入且满足第 4.3 节的条件后，再合入 `marvell-prestera` 的 CX204Y 整机支持。分别在两款真机上验证从安装到默认启动、平台初始化和前面板转发。
   - 与 Ubuntu NOS 维护者最终确认第 6 节 Dell 侧两项待确认细节（`#3` PPA 对 `/usr/local/` 的验收策略、`#7` `n3248te` 在 Ubuntu NOS 上的 `fancontrol` 启用方式）。
   - 另行配置两仓的镜像分支保护和定期同步。
   - 在 Dell 仓创建 `202605_resolute` 分支，按 `3.0 (native)` 合入 `canonical/sonic-buildimage:202605_resolute` 与 `henrymao-zz/platform-modules` 的有效修复并落实第 6 节决议（`#1–#4, #6–#9`），接入 `~tor-networking-team` LP Code Import + Recipe 发布首版。
   - **第 4 个主仓 PR（Dell，独立合入）**：按第 3.3 节切换包来源。合入前，用已发布的包构建 Resolute `amd64` Broadcom 镜像，核对内核 ABI、18 个平台的惰性安装映射及不再从树内编译 Dell 模块。两条产品线分别验证安装、升级和回退，实机确认 N3248TE 的风扇驱动绑定和安全转速。
4. **阶段 3：收尾与工具沉淀**
   - 在 `canonical/networking-skills` 中新增 `nos-platform-modules` skill 及本地联调 / `lp-release` / 紧急 `dput` 辅助脚本。
   - 更新 `ppa:tor-networking-team/nos` 页面顶部的源码仓索引表；确认存量消费完全切换后，归档个人仓 `henrymao-zz/platform-modules` 与旧版 PPA 包。

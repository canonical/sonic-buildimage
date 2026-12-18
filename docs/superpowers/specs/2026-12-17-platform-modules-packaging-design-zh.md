# 平台模块源码仓与双产品线打包架构设计

## 1. 背景与目标

Canonical ToR Networking 团队在 Ubuntu 26.04（Resolute）上同时交付两条产品线：

- **Ubuntu NOS**（`switchdevd` + `device-data` + `ppa:tor-networking-team/nos`）：标准 Ubuntu 系统通过 `apt install` 安装全部板级驱动与初始化组件，没有 `sonic-buildimage` 整镜像构建树。
- **Ubuntu-SONiC**（`canonical/sonic-buildimage` 的 `202605_resolute` 分支）：沿用 SONiC 整镜像构建框架，同时部分基础组件（内核、GRUB、平台内核模块）已转向消费 `ppa:tor-networking-team/nos`（以下简称 `nos` PPA）。

当前平台模块维护存在三项结构性问题：

1. **Dell 平台模块双源分叉**：`henrymao-zz/platform-modules`（给 Ubuntu NOS 使用的 PPA 仓）与 `canonical/sonic-buildimage` 树内 `platform/broadcom/sonic-platform-modules-dell/` 各自积累了对方缺失的修复（例如 `202605_resolute` 含有 `s5232f` 非 root EEPROM 权限修复与 Linux 7.0 适配；`henrymao-zz/platform-modules` 含有 `/usr/bin/sensors` 冲突修复与 `n3248te` 风扇配置）。
2. **Asterfusion CX204Y 内核态与用户态跨仓割裂**：内核模块托管在 `canonical/asterfusion-platform-modules`（走 `nos` PPA），而板级初始化（`cx204y-init`）、DTB 与 `sonic_platform` 用户态仍在 `sonic-buildimage` PR 栈（#49–#51）树内；Ubuntu NOS 仅装内核模块包无法完成硬件初始化与 DTB 部署。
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
| `canonical/device-data`（暂定名） | `device-data`（拟沿用） | `all` | 全部厂商、共享配置与 VS | 从 `sonic-net/sonic-buildimage` 提取完整 `device/` 历史，整合 `henrymao-zz/device-data` 的下游配置 |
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

## 3. Dell 平台模块与设备数据的上游同步和打包

### 3.1 双分支模型与 GHA 确定性子树同步

Dell 平台模块仓和设备数据仓各维护两条受保护的长期分支。以下脚本以 Dell 为例。

- `upstream/202605`：**只读上游镜像分支**。通过 GitHub Branch Protection 禁止人工 push 与 force-push，仅由同步 workflow 以 fast-forward 方式推进。
- `ubuntu/resolute`：**Ubuntu 打包分支**。基于 `upstream/202605` 切出，所有 Ubuntu / Linux 7.0 适配以普通 git commit 维护；上游更新后通过 PR 执行 `git merge upstream/202605`。

采用 `--filter=blob:none` 偏克隆配合批量拉取目标子目录缺失 blob，再离线运行 `git filter-repo` 提取子树历史。实测确认该方式产出的 commit SHA 与全量克隆逐字节一致，同时跳过仓库内其他目录数百 MB 无关 blob 且避免 `fast-export` 的 N+1 逐对象网络请求：

```bash
UPSTREAM_URL="https://github.com/sonic-net/sonic-buildimage.git"
BRANCH="202605"
SUBDIR="platform/broadcom/sonic-platform-modules-dell"
MIRROR_BRANCH="upstream/${BRANCH}"

# 1. 完整 commit/tree 历史、无无关 blob、不引入上游无关 tag
git clone --filter=blob:none --no-checkout --no-tags \
  --single-branch --branch "${BRANCH}" "${UPSTREAM_URL}" work
cd work

# 2. 仅批量拉取目标子目录历史上缺失的 blob（每批 500 个 OID）
git rev-list --objects --missing=print "refs/heads/${BRANCH}" -- "${SUBDIR}" \
  | awk '/^\?/{print substr($1, 2)}' \
  | xargs -r -n 500 git fetch --no-tags --no-write-fetch-head origin

# 3. 使用锁定版本的 git-filter-repo 离线过滤子树
git filter-repo --subdirectory-filter "${SUBDIR}" --force

# 4. 严格快进校验（绝不 force-push，上游若路径重构导致断链则报警人工介入）
git remote add target "https://x-access-token:${GH_TOKEN}@github.com/canonical/platform-modules-dell-broadcom.git"
if git ls-remote --exit-code --heads target "${MIRROR_BRANCH}" >/dev/null; then
  git fetch --no-tags target "refs/heads/${MIRROR_BRANCH}:refs/remotes/target/${MIRROR_BRANCH}"
  git merge-base --is-ancestor "refs/remotes/target/${MIRROR_BRANCH}" "refs/heads/${BRANCH}"
fi
git push target "refs/heads/${BRANCH}:refs/heads/${MIRROR_BRANCH}"
```

同步 workflow 必须**锁定 `git-filter-repo` 确切版本号与参数**，确保跨时间执行严格确定性。

### 3.2 采用 `3.0 (native)` 并收口相对上游的最小差量

在缺少独立 `pristine-tar` 分支时，Launchpad `git-build-recipe` 会通过 `--allow-fallback-to-native` 自动应用 `debian/patches/` 后转为 `3.0 (native)` 构建。由于上游 `sonic-platform-modules-dell/` 自身已携带完整 `debian/` 目录，强行套用 `3.0 (quilt)` 既无法复用 `.orig.tar.xz`，又会让每次 `git merge upstream/202605` 额外承担手工 `quilt refresh` 和 diff-of-diff 评审成本。因此统一采用 **`3.0 (native)`**。

实测统计表明，Dell 模块相对上游的实际业务代码分叉极小：

- `202605_resolute` 全部 4 个 Dell 实质提交合计仅 **9 个文件、约 40 行代码**：
  - Linux 7.0 内核 API 适配（`530a4fdb`）：7 个文件，`+27/-25` 行；
  - FPGA 驱动修复（`0eae6e19`）：1 个文件（`common/dell_fpga_ocores.c`），`+2/-1` 行；
  - `s5232f` 非 root EEPROM 权限（`4c4551f3`、`510f83d9`）：1 个文件，`+11/-1` 行。
- 此前 `henrymao-zz/platform-modules` 中 `0005` 补丁触碰的 10 个子板 `dell_*_fpga_ocores.c` 实为构建期由 `common/dell_fpga_ocores.c` 拷贝生成的副本，只需修改 `common/dell_fpga_ocores.c` 一处。
- Dell 保留上游 `/usr/local/bin` 安装路径（配 `override_dh_usrlocal:`），而仅在 `debian/*.install` 中将 systemd unit 安装目标改为 `/usr/lib/systemd/system/`（详见第 6 节 `#3` 与 `#6`），从而保持上游 27 个 `.service` 源文件 **0 diff**，且无需脆弱的构建期路径替换。

建仓与迁入改造清单：

1. `debian/source/format` 设为 `3.0 (native)`，移除 `debian/patches/`，将 Linux 7.0 适配与 `s5232f` EEPROM 权限等改动合并为清晰的 git commit（可通过 `git diff --stat upstream/202605..ubuntu/resolute` 随时审计全部差量）。
2. `debian/changelog` 采用 native 版本号（无 `-revision`），起始版本高于现 PPA 中 `2.0-8~...`（例如 `2.0.1` 或直接采用新源码包名从 `2.1.0` 起步），发行版为 `resolute`。
3. `debian/control` 补全 `Vcs-Git` 与 `Vcs-Browser`；`debian/rules` 中 `KVERSION ?= 7.0.0-1002-sonic` 便于本地覆盖验证。
4. 在 `~tor-networking-team` 下配置 LP Project、Code Import（指向 `ubuntu/resolute`）与 Recipe（`build_daily = False`，`deb-version {debversion}`）。
5. 增加轻量 CI `.github/workflows/packaging-check.yml`（运行 `dpkg-buildpackage -S -d -uc -us`）。

### 3.3 `canonical/sonic-buildimage` 零冲突切 PPA

为确保切换单源后**降低而非增加** `sonic-upstream-sync` 的合并冲突：

1. **不删除树内目录，而是还原至上游 0 diff**：待新 Dell PPA 包发布并验证通过后，将 `202605_resolute` 中的 `platform/broadcom/sonic-platform-modules-dell/` 与 `platform/broadcom/platform-modules-dell.mk` 还原为与上游 `202605` 完全一致。此后上游任何 Dell 驱动与脚本更新在合并时均自动无冲突通过。
2. **新增独立文件 `platform/broadcom/platform-modules-dell-ppa.mk`**：将 Dell 各板二进制包以 `SONIC_ONLINE_DEBS` 引入，保留 `_PLATFORM` 与 `$(SONIC_ONE_IMAGE)_LAZY_INSTALLS` 映射（已验证 `slave.mk:1669` 原生支持 `SONIC_ONLINE_DEBS` 参与惰性安装映射）。
3. **单点条件切换**：在 `platform/broadcom/rules.mk` 中仅保留一处隔离切换：
   ```makefile
   ifeq ($(BLDENV),resolute)
   include $(PLATFORM_PATH)/platform-modules-dell-ppa.mk
   else
   include $(PLATFORM_PATH)/platform-modules-dell.mk
   endif
   ```
4. **同步审计项**：月度 `sonic-upstream-sync` 时检查上游 `platform-modules-dell.mk` 是否新增机型，按需补入 `platform-modules-dell-ppa.mk`。

### 3.4 全量设备数据与 Dell 平台模块在阶段 2 并行迁移

设备数据仓暂定名为 `canonical/device-data`。复用第 3.1 节的同步流程，设置 `SUBDIR=device` 并将同步目标指向该仓。`upstream/202605` 仅快进同步完整子树历史。通过 PR 将上游更新合入 `ubuntu/resolute`，在该分支维护根目录 `debian/`、打包工具与下游配置。保留厂商目录和指向 `common/` 的符号链接，打包时再展开链接、去掉厂商层级。这样同一份共享配置可以供多个平台引用。

以 `202605` 为基线，对照 `202605_resolute`、CX204Y 支持分支和 `henrymao-zz/device-data`，保留两条产品线各自的有效配置。Dell 覆盖 18 款平台，包含 S5232F、S5248F 的动态端口拆分配置和 8 份 TD3 配置中的 `l3_ecmp_levels=2` 修复。

**CX204Y-48GT 和 CX204Y-24GT 的全部设备数据在阶段 2 迁移。** 在 `ubuntu/resolute` 分支整合 `device/asterfusion/` 下两个平台目录的完整内容，涵盖 HwSKU、端口、缓冲区、QoS、`sai.profile`、`profile.ini`、ASK/SAI XML 及配套 `.md5` 签名，以及 `installer.conf`、`platform_asic`、EEPROM 插件等平台文件。以两款机型现有的 48 个文件为核对基线，逐项验证安装路径、内容和权限。AC5X 三包继续提供内核模块、DTB、初始化服务和 `sonic_platform` wheel。Marvell 的 `mrvllibsai` 仍由官方提供。

目标是通过 `nos` PPA 交付一个 `Architecture: all` 的全量数据包。Ubuntu NOS 通过 APT 安装，Ubuntu-SONiC 在镜像构建期预装，两者都使用 `/usr/share/sonic/device/<platform>/`。阶段 2 需验证以下三项。

- `src/sonic-device-data/` 位于提取范围之外。将所需 VS HwSKU 生成逻辑与校验工具纳入打包流程，保留 `lanemap.ini`、`coreportindexmap.ini`、VS profile 和 arm64 VS 硬链接。核对校验脚本对 `platform/` 的依赖，以及 VPP 和 Mellanox SIMX 的构建差异。
- `build_image.sh` 直接读取 `installer.conf` 和 `platform_asic`。确保 ONIE 安装器与镜像中的设备数据来自同一版本，同时检查 `docker-sonic-mgmt` 的打包依赖。
- 验证 Ubuntu NOS 的 `device-data` 升级和 Ubuntu-SONiC 的 `sonic-device-data` 替换路径。两包有大量同名文件，切换后同一文件只由一个包管理。两条产品线验证通过后，`202605_resolute` 树内的 `device/` 与上游保持一致，后续板级差异由独立仓库维护。

---

## 4. Asterfusion AC5X（`platform-modules-asterfusion-ac5x`）：驱动合一与多二进制包设计

开源参考仓 `asterfusion/asternos_patches` 停留在 `202311` 分支，其原始结构为 19 个机型各自复制整套驱动与用户态代码（并混入编译产物与二进制 DTB），不具备持续上游合并价值。团队直接以 `canonical/platform-modules-asterfusion-ac5x` 为干净自维护主仓（重命名或从零重建现有 `canonical/asterfusion-platform-modules`，采用 `3.0 (native)`，主分支 `main`）。

### 4.1 合并 `x204y-48gt` 与 `x204y-24gt` CPLD 内核驱动

现有 `x204y-48gt.c` 与 `x204y-24gt.c` 各 707 行，实测仅在端口起始偏移（`49` vs `25`）、sysfs 属性组前缀（`X204Y_{48,24}GT_*`）和驱动名称上有少量差异。将其合并为单一驱动 `x204y-cpld.ko`：

- **板型识别**：对照厂商 `device.py`、24GT 实机寄存器转储及 48GT 实机读数确认，CPLD 寄存器 `0x22`（`device_type`）实际为软件写入的 PoE 功率档位（`0`=非 PoE、`1`=370W、`2`=740W），非 PoE 版 48GT 与 24GT 均读出 `0`，无法在内核驱动内靠 CPLD 自动识别。因此 `x204y-cpld.ko` 通过只读模块参数 `ports` 区分板型（默认 `48`，仅接受 `48` 或 `24`，非法值返回 `-EINVAL`）；而在用户态侧，由于 `at24` 驱动在加载 `x204y-cpld.ko` 前已由 DTB 绑定 `7-0050/eeprom`，统一的 `cx204y-init` 在运行时直接解析 ONIE EEPROM TLV `0x21`（`CX204Y-48GT-M-S` / `CX204Y-24GT-M-S`）或 `0x28`（平台名）自动判定 `48` 或 `24`（支持 `/etc/default/cx204y` 手工覆写）并传给 `modprobe x204y-cpld ports=...`，零 SONiC 依赖，Ubuntu NOS 与 Ubuntu-SONiC 通用。
- **统一 sysfs 路径**：将 sysfs 属性组前缀统一为不带端口数的 `X204Y_{SYS,Reset,Sensor,Led,SFP,FAN}`（例如 `6-0040/X204Y_SFP`、`X204Y_Led`），同步更新同仓内的 `cx204y-init` 与 `sonic_platform`，消除多余分支。
- **标准 Linux hwmon ABI 导出**：用 `hwmon_device_register_with_info()` 取代已废弃的 `hwmon_device_register()`，以设备名 `x204y_cpld` 导出标准 hwmon 节点：
  - `temp1_input`（`AC5X_LM75` 无符号字节 `0..255` × 500 毫摄氏度，避免超过 63.5°C 时发生有符号溢出）+ `temp1_label`（`LM75B / AC5X`）；
  - `fan1..N_input`（`FAN{1..3}_OUTLET_RPM` × 60 RPM）+ `fan1..N_label`（`Fan 1..3`），其中 `N = (FAN_NUM == 2) ? 2 : 3`（寄存器 `0x24` 在 48GT 读出 `0` 对应 3 风扇，24GT 读出 `2` 对应 2 风扇）。
  - 由此彻底移除旧版 `/usr/local/bin/sensors` 脚本，Ubuntu NOS 的 `lm-sensors` 与 Ubuntu-SONiC 的 `sensors` / `show environment` 均可直接读取主板温度与风扇转速。
- **硬件回归**：在 CX204Y-48GT 与 CX204Y-24GT 两款真机分别完整验证 CPLD sysfs 节点、模块参数校验、SFP TX 控制、LED、标准 hwmon 温度与风扇读取。

### 4.2 同仓多二进制包拆分

单一源码包 `platform-modules-asterfusion-ac5x` 产出 3 个职责清晰、互不冲突的二进制 `.deb`，同时满足 Ubuntu NOS 统一安装与 Ubuntu-SONiC 的启动时序约束：

| 二进制包名 | 架构 | 依赖与互斥 | 包含内容 | Ubuntu-SONiC 安装时机 | Ubuntu NOS 安装方式 |
|---|---|---|---|---|---|
| `asterfusion-ac5x-modules-7.0.0-1002-sonic` | `arm64` | `Depends: linux-image-7.0.0-1002-sonic`；`Conflicts/Replaces` 旧版 `asterfusion-cx204y-modules-*` | `mvcpss.ko`、`x204y-cpld.ko`、`depmod` postinst/postrm | `INSTALLS`（镜像构建期预装） | 被板级包自动拉取 |
| `asterfusion-ac5x-dtb` | `arm64` | 无内核 ABI 依赖；`Conflicts/Replaces` 旧版 `sonic-platform-asterfusion-dtb` | `/boot/ac5-98dx35xx-asterfusion-cx204y-48gt.dtb` | `INSTALLS`（GRUB 首启内核前即需读取） | 被板级包自动拉取 |
| `platform-modules-asterfusion-cx204y` | `arm64` | 依赖以上两包；`Conflicts/Replaces` 旧版 `sonic-platform-asterfusion-x204y-48gt` 与 `sonic-platform-asterfusion-x204y-24gt` | 统一 `/usr/sbin/cx204y-init`（运行时读 ONIE EEPROM `7-0050/eeprom` TLV `0x21`/`0x28` 自动判定 `48\|24`，支持 `/etc/default/cx204y` 覆写）、单一 `/usr/lib/systemd/system/cx204y-platform-init.service`、统一 `sonic_platform` wheel（运行时从 EEPROM / `/sys/module/x204y_cpld/parameters/ports` 判定铜口数，无需 `board.py.in` 模板；两平台目录各放一份相同约 11 KB 副本） | `LAZY_INSTALLS`（单包同时映射至 `arm64-asterfusion_cx204y_48gt_d-r0` 与 `arm64-asterfusion_cx204y_24gt_c-r0`） | 48GT / 24GT 统一的 `apt install` 主入口 |

> [!NOTE]
> - 48GT 与 24GT 的 `sonic_platform` wheel 之所以在 `/usr/share/sonic/device/arm64-asterfusion_cx204y_48gt_d-r0/` 与 `.../arm64-asterfusion_cx204y_24gt_c-r0/` 各放一份相同副本而非跨目录符号链接，是因为 SONiC `pmon` 仅将当前平台的 `/usr/share/sonic/device/<platform>` bind-mount 为容器内 `/usr/share/sonic/platform`，跨目录符号链接在容器内会悬空。已核查 `nos` PPA 的 `device-data` 包不含 `.whl` 文件，零文件冲突。
> - 仓内 vendored 的 `ac5-98dx25xx.dtsi` 与 `ac5-98dx35xx.dtsi` 拷贝自 Linux 7.0，后续 `linux-sonic` 跨主版本升级时需同步核对刷新。

### 4.3 `canonical/sonic-buildimage` 接入与平滑过渡

- `platform/marvell-prestera/platform-asterfusion.mk` 通过 `SONIC_ONLINE_DEBS` 拉取上述 3 个包：前两个加入 `$(SONIC_ONE_IMAGE)_INSTALLS`，单个用户态包 `platform-modules-asterfusion-cx204y` 通过多值 `_PLATFORM`（`arm64-asterfusion_cx204y_48gt_d-r0 arm64-asterfusion_cx204y_24gt_c-r0`）加入 `$(SONIC_ONE_IMAGE)_LAZY_INSTALLS`（`slave.mk:1669` 与 `sonic_debian_extension.j2:861-880` 原生支持单 `.deb` 拷入 `platform/common/` 并为多平台建软链，参见 `platform/broadcom/platform-modules-arista.mk:19` 的 `sonic-platform-arista-all`）。配套的 `platform-asterfusion.dep` 需对各包声明 `_CACHE_MODE := GIT_CONTENT_SHA`（且不设 `SPATH`），以确保 `slave.mk` 正确触发在线下载规则。
- `sonic-buildimage/.gitignore` 补充 `local-debs/` 条目，避免闭环 B 的本地测试包污染工作树。
- 阶段 1 仅切换 AC5X 三个包，移除重复的 `sonic-platform-asterfusion/` 源码。两条产品线沿用各自现有的设备数据来源，直到阶段 2 统一迁移 CX204Y-48GT 和 CX204Y-24GT 的完整平台目录（见第 3.4 节）。
- **零中断过渡**：切换完成前保留 `nos` PPA 内既有的 `asterfusion-cx204y-modules`（`1.0.3`）与 `sonic-dell-platform-modules`（`2.0-8~...`），待 Ubuntu-SONiC 与 Ubuntu NOS 均完成新包迁移并验证通过后再清理旧包。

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
  - 将闭环 A 产出的 `.deb` 放入 `<sonic-buildimage>/local-debs/`（加入 `.gitignore`，slave 容器内路径为 `/sonic/local-debs`）。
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
   - **依据**：上游 18 个 Dell `debian/platform-modules-*.postinst` 均无 `[ -d /run/systemd/system ]` 守卫且裸跑 `depmod -a` + `systemctl enable/start`（SONiC 侧未报错仅因 Dell 走 `LAZY_INSTALLS` 在已启动交换机上安装，chroot 构建镜像时必挂）。补加 systemd 活跃守卫与带内核版本/`System.map` 守卫的 `depmod` 即可保证 chroot 安全；CX204Y 则原生用 `dh_installsystemd`，仅在 `[ -d /run/systemd/system ] && [ -f /usr/lib/systemd/system/watchdog-control.service ]` 成立时 `mask` `watchdog-control.service`，避免在 Ubuntu NOS 遗留悬空 `/dev/null` 符号链接。
   - **为什么不把 Dell 全部 18 个 `postinst` 重写为 `dh_installsystemd`**：两者在 chroot 安全与运行时行为上完全等价；保留 Dell 既有 `postinst` 骨架并只补最小守卫行，可把对上游 `sonic-platform-modules-dell` 的合并冲突降到最低。

5. **`#5` MPLS 模块与 sysctl 加载（仅 CX204Y：选容错加载）**
   - **依据**：写成 `if modprobe mpls-router 2>/dev/null && modprobe mpls-iptunnel 2>/dev/null; then sysctl -w net.mpls.platform_labels=1048575 || true; fi`，在缺 MPLS 模块的 Ubuntu NOS 内核上静默跳过、不触发 `set -eu` 中断，同时在 Ubuntu-SONiC 上完全保留原行为。
   - **为什么不从 `cx204y-init` 剥离到独立 SONiC unit/包**：为 3 行命令额外维护独立 systemd unit 或 SONiC 专有包得不偿失。

6. **`#6` systemd unit 路径与依赖（双仓均迁至 `/usr/lib/systemd/system/` 并保留原 `Before=`）**
   - **依据**：systemd 原生静默忽略不存在的 `Before=` 目标（CX204Y 的 `Before=config-setup.service`、Dell 的 `Before=pmon.service determine-reboot-cause.service` 在 Ubuntu NOS 上完全无害）。
   - **为什么 `#3` 保留了 Dell 的 `/usr/local/bin`，而 `#6` 仍把 Dell unit 迁至 `/usr/lib/systemd/system/`**：systemd 按单元名而非绝对路径解析 unit（包括 drop-in 目录 `/usr/lib/systemd/system/<unit>.d/`），迁移仅需改 `debian/*.install` 中 27 个 `.service`、1 个 `.timer`（`s6100-ssd-monitor.timer`）与 4 处 `systemd-reboot.service.d/override.conf` 的安装目标，全部上游 unit 源文件保持 0 diff，既无任何硬编码路径断链风险，又避免包管理器占用面向管理员本地覆写的 `/etc/systemd/system`。

7. **`#7` `/etc/fancontrol` 所有权（仅 Dell `n3248te`：共享包不直接占有 `/etc/fancontrol`）**
   - **依据**：审计确认上游 Dell 仓与 `device/dell/` 均不分发 `/etc/fancontrol`（SONiC `pmon` 从 `/usr/share/sonic/platform/fancontrol` 拷贝），`/etc/fancontrol` 是 `henrymao-zz` 提交 `c4d8c8cc` 为 Ubuntu NOS `n3248te` 单独引入的。改为放在样例或设备路径（如 `/usr/share/doc/platform-modules-n3248te/examples/fancontrol` 或 `/usr/share/sonic/device/x86_64-dellemc_n3248te_c3338-r0/fancontrol`），阶段 2 与 `henrymao-zz` 最终确认 Ubuntu NOS 侧的启用机制。
   - **为什么不直接打包安装 `/etc/fancontrol`**：直接占有 `/etc/fancontrol` 容易与系统 `fancontrol` 包或运维手工配置发生 dpkg conffile 冲突，且会在 SONiC 宿主上引入非预期配置文件。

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
   - 团队评审本设计文档，对齐整体架构边界：按 `(Vendor, ASIC)` 拆分仓库、分支管理模型（`upstream/202605` + `ubuntu/resolute` / `main`）、`3.0 (native)` 与上游代码同步策略、本地联调与 `nos` PPA 发版策略，以及第 6 节冲突决议（仅剩 Dell 侧 `#3`/`#7` 两项 Ubuntu NOS 细节在阶段 2 最终确认）。
   - 向 Canonical 内部提单申请调高 `ppa:tor-networking-team/nos` 的 `relative_build_score`。
2. **阶段 1：迁移 CX204Y 的 AC5X 平台模块三包**
   - 将现有 `canonical/asterfusion-platform-modules` 重命名/重整为 `canonical/platform-modules-asterfusion-ac5x`（更新 LP Code Import URL 与 Recipe）。
   - 落地 `x204y-cpld.ko` 单驱动合一（`ports=48|24` + 标准 hwmon ABI）、3 个二进制包拆分（单用户态包 `platform-modules-asterfusion-cx204y`，运行时由 ONIE EEPROM 自动识别 48GT/24GT）与第 6 节决议（`#1–#6, #8, #9`）；在 CX204Y-48GT 与 CX204Y-24GT 两台真机上完成硬件回归与 Ubuntu NOS / Ubuntu-SONiC 双线验证。
   - 更新 CX204Y PR 栈：通过 `SONIC_ONLINE_DEBS`（含 `platform-asterfusion.dep`）消费上述 3 个包（`platform-modules-asterfusion-cx204y` 经多值 `_PLATFORM` 映射两机型），在 `.gitignore` 补入 `local-debs/`，移除树内重复的 `sonic-platform-asterfusion/` 源码。
3. **阶段 2：并行迁移 Dell 平台模块和全量设备数据**
   - 按第 3.4 节为完整 `device/` 子树建立独立仓库，配置定期上游同步、Launchpad Code Import 和 Recipe。
   - **迁移 CX204Y-48GT 和 CX204Y-24GT 的全部设备数据**，与 Dell 及其他厂商的数据一起发布。验证 Ubuntu NOS 升级、Ubuntu-SONiC 镜像构建、VS 配置生成和 ONIE 安装器取数，并确认两个 HwSKU 的 `syncd` 均能读取配套的 SAI 配置。
   - 与 Ubuntu NOS 维护者最终确认第 6 节 Dell 侧两项待确认细节（`#3` PPA 对 `/usr/local/` 的验收策略、`#7` `n3248te` 在 Ubuntu NOS 上的 `fancontrol` 启用方式）。
   - 用第 3.1 节脚本建立 `canonical/platform-modules-dell-broadcom` 并保护 `upstream/202605` 分支，配置定期同步 GHA。
   - 创建 `ubuntu/resolute` 分支，按 `3.0 (native)` 合入 `202605_resolute` 与 `henrymao-zz/platform-modules` 的有效修复并落实第 6 节决议（`#1–#4, #6–#9`），接入 `~tor-networking-team` LP Code Import + Recipe 发布首版。
   - 在 Ubuntu NOS 与 Ubuntu-SONiC 上验证新包通过后，向 `canonical/sonic-buildimage` 提 PR：新增 `platform-modules-dell-ppa.mk`、在 `rules.mk` 切换 `BLDENV=resolute`，并将树内 `sonic-platform-modules-dell/` 还原为与上游 0 diff。
4. **阶段 3：收尾与工具沉淀**
   - 在 `canonical/networking-skills` 中新增 `nos-platform-modules` skill 及本地联调 / `lp-release` / 紧急 `dput` 辅助脚本。
   - 更新 `ppa:tor-networking-team/nos` 页面顶部的源码仓索引表；确认存量消费完全切换后，归档个人仓 `henrymao-zz/platform-modules` 与旧版 PPA 包。

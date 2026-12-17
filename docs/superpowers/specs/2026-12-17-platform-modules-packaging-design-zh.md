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

1. 建立按**厂商 + ASIC 芯片族**划分的独立团队仓库体系，作为 Ubuntu NOS 与 Ubuntu-SONiC 的唯一源码与二进制真源。
2. 为有 SONiC 上游历史的平台（Dell）建立保留上游 git 历史的自动化镜像同步机制，同时消除 `canonical/sonic-buildimage` 树内分叉与上游同步冲突。
3. 为 Asterfusion AC5X 建立驱动合一、多二进制包分层的打包结构，同时满足 Ubuntu NOS 一键 `apt install` 与 Ubuntu-SONiC 的 `INSTALLS` / `LAZY_INSTALLS` 分层约束。
4. 建立零重基建的本地开发联调闭环，将日常迭代压在秒级至分钟级，仅在定版发布时触发一次 Launchpad 构建。
5. 列出全部 Ubuntu NOS 与 Ubuntu-SONiC 的用户态冲突项，供团队在实施前逐项决议。

---

## 2. 仓库划分与命名规范

### 2.1 分仓原则：一仓对应一个 `(厂商, ASIC 系列)`

仓库与 Debian 源码包按 **厂商 + ASIC 系列** 划分，严格对应 SONiC 上游的二维目录模型 `platform/<asic>/sonic-platform-modules-<vendor>`：

| 仓库名（GitHub `canonical/`） | 源码包名 | 目标架构 | 覆盖机型 | 源码来源 |
|---|---|---|---|---|
| `canonical/platform-modules-dell-broadcom` | `platform-modules-dell-broadcom` | `amd64` | Dell 18 款 Broadcom 交换机 | 从 `sonic-net/sonic-buildimage` 子树镜像同步（取代 `henrymao-zz/platform-modules`） |
| `canonical/platform-modules-asterfusion-ac5x` | `platform-modules-asterfusion-ac5x` | `arm64` | Asterfusion CX204Y-48GT / 24GT（Marvell AC5X） | 团队自维护（重命名/重整现有 `canonical/asterfusion-platform-modules`） |
| `canonical/platform-modules-asterfusion-teralynx`（预留） | `platform-modules-asterfusion-teralynx` | `amd64` | Asterfusion CX864E 等 Teralynx 机型 | 团队自维护（按需新建） |

### 2.2 为什么不跨厂商合并，也不跨 ASIC 合并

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

    AF_MAIN["canonical/platform-modules-asterfusion-ac5x<br/>main (3.0 native)<br/>unified x204y-cpld + mvcpss + dtb + userspace"] --> LP_AF["LP Code Import + Recipe<br/>build_daily=False, {debversion}"]

    LP_DELL --> PPA["ppa:tor-networking-team/nos"]
    LP_AF --> PPA

    PPA -->|"apt install"| UNOS["Ubuntu NOS<br/>(switchdevd)"]
    PPA -->|"SONIC_ONLINE_DEBS<br/>(INSTALLS + LAZY_INSTALLS)"| SONIC["Ubuntu-SONiC<br/>(canonical/sonic-buildimage)"]
```

---

## 3. Dell（`platform-modules-dell-broadcom`）：上游同步与 `3.0 (native)` 改造

### 3.1 双分支模型与 GHA 确定性子树同步

仓库维护两条受保护长期分支：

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
- 若团队决定将 `/usr/local/bin` 统一迁至 `/usr/bin`，可在 `debian/rules` 的 `override_dh_auto_install` 中对暂存目录内的 `.service` 文件做构建期替换，保持上游 27 个 `.service` 源文件 **0 diff**。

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

---

## 4. Asterfusion AC5X（`platform-modules-asterfusion-ac5x`）：驱动合一与多二进制包设计

开源参考仓 `asterfusion/asternos_patches` 停留在 `202311` 分支，其原始结构为 19 个机型各自复制整套驱动与用户态代码（并混入编译产物与二进制 DTB），不具备持续上游合并价值。团队直接以 `canonical/platform-modules-asterfusion-ac5x` 为干净自维护主仓（重命名或从零重建现有 `canonical/asterfusion-platform-modules`，采用 `3.0 (native)`，主分支 `main`）。

### 4.1 合并 `x204y-48gt` 与 `x204y-24gt` CPLD 内核驱动

现有 `x204y-48gt.c` 与 `x204y-24gt.c` 各 707 行，实测仅在端口起始偏移（`49` vs `25`）、sysfs 属性组前缀（`X204Y_{48,24}GT_*`）和驱动名称上有少量差异。将其合并为单一驱动 `x204y-cpld.ko`：

- **板型识别**：优先确认 48GT 与 24GT 真机 CPLD 的 `device_type` 寄存器值是否不同；若不同则在 `probe()` 中自动识别（零参数），若相同则提供模块参数（如 `ports=48` / `24`）。
- **统一 sysfs 路径**：将 sysfs 属性组前缀统一为不带端口数的 `X204Y_*`（如 `6-0040/X204Y_SFP`、`X204Y_Led`），同步更新同仓内的 `cx204y-init` 与 `sonic_platform`，消除多余分支。
- **硬件回归**：合并后在 CX204Y-48GT 与 CX204Y-24GT 真机分别完整验证 CPLD sysfs 节点、SFP TX 控制、LED、风扇与温度读取。

### 4.2 同仓多二进制包拆分

单一源码包 `platform-modules-asterfusion-ac5x` 产出 4 个职责清晰、互不冲突的二进制 `.deb`，同时满足 Ubuntu NOS 便捷安装与 Ubuntu-SONiC 的启动时序及互斥约束：

| 二进制包名 | 架构 | 依赖 | 包含内容 | Ubuntu-SONiC 安装时机 | Ubuntu NOS 安装方式 |
|---|---|---|---|---|---|
| `asterfusion-ac5x-modules-7.0.0-1002-sonic` | `arm64` | `linux-image-7.0.0-1002-sonic` | `mvcpss.ko`、`x204y-cpld.ko`、`depmod` postinst/postrm | `INSTALLS`（镜像构建期预装） | 被板级包自动拉取 |
| `asterfusion-ac5x-dtb` | `arm64` | 无内核 ABI 依赖 | `/boot/ac5-98dx35xx-asterfusion-cx204y-48gt.dtb` | `INSTALLS`（GRUB 首启内核前即需读取） | 被板级包自动拉取 |
| `platform-modules-asterfusion-cx204y-48gt` | `arm64` | 依赖以上两包 | `cx204y-init`、`x204y_48gt-platform-init.service`、48GT `sonic_platform` wheel 等 | `LAZY_INSTALLS`（按平台惰性安装） | 用户执行 `apt install` 主入口 |
| `platform-modules-asterfusion-cx204y-24gt` | `arm64` | 依赖以上两包 | `cx204y-init`、`x204y_24gt-platform-init.service`、24GT `sonic_platform` wheel 等 | `LAZY_INSTALLS`（按平台惰性安装） | 用户执行 `apt install` 主入口 |

> [!NOTE]
> 仓内 vendored 的 `ac5-98dx25xx.dtsi` 与 `ac5-98dx35xx.dtsi` 拷贝自 Linux 7.0，后续 `linux-sonic` 跨主版本升级时需同步核对刷新。

### 4.3 `canonical/sonic-buildimage` 接入与平滑过渡

- `platform/marvell-prestera/platform-asterfusion.mk` 通过 `SONIC_ONLINE_DEBS` 拉取上述 4 个包：前两个加入 `$(SONIC_ONE_IMAGE)_INSTALLS`，后两个带 `_PLATFORM` 加入 `$(SONIC_ONE_IMAGE)_LAZY_INSTALLS`。
- `sonic-buildimage` 仅保留 `device/asterfusion/` 下的 SKU/端口/SAI 配置文件，不再在树内重复维护 `sonic-platform-asterfusion/` 源码。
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

### 5.2 `rules/config.user` 变量覆写机制

在 `sonic-buildimage` 中，`Makefile.work` 拉起 Docker slave 容器时仅向 `slave.mk` 转发白名单内的固定变量，**从宿主 `make` 命令行传入自定义变量会被静默丢弃**。真正零改动生效的入口是已 `.gitignore` 的 `rules/config.user`（`slave.mk:159` 在容器内直接 `-include $(RULES_PATH)/config.user`，顺序早于 `slave.mk:299` 的 `include $(PLATFORM_PATH)/rules.mk`）。

各 `*-ppa.mk` 以 `?=` 声明源地址与版本：

```makefile
ASTERFUSION_AC5X_PPA_URL ?= https://ppa.launchpadcontent.net/tor-networking-team/nos/ubuntu/pool/main/p/platform-modules-asterfusion-ac5x
ASTERFUSION_AC5X_VER     ?= 2.0.0~ubuntu26.04.1
```

每个包保持 `$(deb)_SKIP_VERSION = y`（绕过 `buildinfo` 版本检查钩子，使 `slave.mk:756` 的 `curl` 原生支持 `file://` 协议）。

### 5.3 三个开发与发布闭环

- **闭环 A：本地改代码 → 真机验证（30 秒～1 分钟，零等待 Launchpad）**
  - 使用预装 `linux-headers-7.0.0-1002-sonic` 与打包工具的 Ubuntu 26.04 容器（amd64 本机直接运行；arm64 在原生 arm64 节点或经 `qemu-v9.2.2` 运行）。
  - 执行 `dpkg-buildpackage -b -nc -uc -us`（利用 `-nc` 与 `kbuild` 增量机制，仅改 Python/脚本/DTS 时瞬时跳过内核模块重编），直接 `scp` 至交换机 `dpkg -i` 验证。
- **闭环 B：本地包 → `sonic-buildimage` 整镜像联调（2～3 分钟，零等待 Launchpad）**
  - 将闭环 A 产出的 `.deb` 放入 `<sonic-buildimage>/local-debs/`（已忽略，slave 容器内路径为 `/sonic/local-debs`）。
  - 清除 `target/debs/resolute/` 下对应旧包，并在本地 `rules/config.user` 追加 3 行覆写（**必须使用 `SONIC_DPKG_CACHE_METHOD = rcache` 或 `none`**，防止 `slave.mk:751` 的 `LOAD_CACHE` 覆盖本地包或 `SAVE_CACHE` 将实验包污染进共享缓存）：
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

### 5.4 工具脚本归属：`canonical/ubuntu-sonic-skills`

上述本地联调与 Launchpad 触发小脚本不放入任何公开平台仓或 `sonic-buildimage`，统一作为新 skill（例如 `nos-platform-modules`）合入团队内部仓 `canonical/ubuntu-sonic-skills`，复用其 `make check` 校验与跨 agent / 独立 Python CLI 分发机制：

1. **本地联调助手**：容器增量构建 `.deb` → 复制到 `local-debs/` → 切换/恢复 `rules/config.user` 覆写块并清理旧缓存目标。
2. **`lp-release` 发版监控脚本**：基于 `launchpadlib` 串联 `requestImport`、`requestBuilds`、队列进度打印与 HTTP 200 发布等待。
3. **紧急 `dput` 校验助手**：检查版本号单调高于 PPA 现状（防止 `~ubuntu26.04.1` 后缀引发版本倒退）并执行源码打包与上传。

---

## 6. Ubuntu NOS vs Ubuntu-SONiC 用户态冲突评审清单

以下 9 项为 Dell 与 Asterfusion CX204Y 在双产品线共享用户态包时的具体冲突点与分歧点，**需在实施代码改造前由 Ubuntu NOS 与 Ubuntu-SONiC 维护者共同拍板**：

| # | 冲突项 | Dell 现状 | CX204Y（PR #50）现状 | 双产品线影响 | 建议方案 | 决议状态 |
|---|---|---|---|---|---|---|
| 1 | **`sensors` 命令路径冲突** | 上游装 `/usr/bin/sensors`（`docker exec pmon`）；`henrymao-zz` 提交 `39286797` 已删除 | 装 `/usr/local/bin/sensors`（调用 `sudo python .../sensors.py`） | Dell 与 `lm-sensors` 直接 dpkg 文件冲突；CX204Y 在 `$PATH` 中劫持系统 `sensors`，且 Ubuntu 26.04 默认无 `python` 命令 | **不再占用 `/usr/bin/sensors` 或 `/usr/local/bin/sensors`**；核查 SONiC 宿主是否真需包装脚本，若需要则改名（如 `sonic-platform-sensors`）并改用 `python3` | 待评审 |
| 2 | **init 脚本依赖 `sonic-cfggen` / `pip3`** | 需逐板审计 `*_platform.sh` 是否调用 `sonic-cfggen`、`docker` 或 `/host/machine.conf` | `cx204y-init` 启用 `set -eu`，末尾无条件执行 `sonic-cfggen` + `pip3 install` | **Ubuntu NOS 上 `cx204y-init` 必以 127 退出，导致 systemd service `failed`** | 用 `if command -v sonic-cfggen >/dev/null 2>&1; then ... fi` 守卫 SONiC 专属段（并对 Dell 脚本做同等审计） | 待评审 |
| 3 | **`/usr/local/{bin,sbin}` vs `/usr/{bin,sbin}`** | 上游装 `/usr/local/bin`；`henrymao-zz` 补丁 `0004` 改为 `/usr/bin` | `cx204y-init` 装 `/usr/local/sbin`，传感器脚本装 `/usr/local/bin` | Debian 政策禁止 `.deb` 写 `/usr/local/`；迁至 `/usr/{bin,sbin}` 需核查 SONiC 容器/CLI 是否硬编码 `/usr/local/` 路径 | 统一装 `/usr/bin` 与 `/usr/sbin`；Dell 在 `debian/rules` 的 `override_dh_auto_install` 中构建期替换路径（保持 27 个上游 `.service` 0 diff），同步核查 SONiC 调用点 | 待评审 |
| 4 | **`postinst` 服务操作与 chroot 安全** | Dell `postinst` 裸跑 `systemctl enable && start`，无 chroot 守卫 | CX204Y 有 `[ -d /run/systemd/system ]` 守卫，但含 `systemctl mask watchdog-control.service` | Dell 在 chroot 镜像构建期安装会报错；CX204Y 在 Ubuntu NOS 上会留一个无害但多余的 `/etc/systemd/system/watchdog-control.service -> /dev/null` 符号链接 | 统一使用 `dh_installsystemd` 或严格 `[ -d /run/systemd/system ]` 守卫；`watchdog-control` 改为仅在 unit 文件存在时执行 `mask` | 待评审 |
| 5 | **MPLS 模块与 sysctl 加载** | 无 | `cx204y-init` 在 `set -eu` 下执行 `modprobe mpls-router mpls-iptunnel` 与 `sysctl -w net.mpls.platform_labels=1048575` | 若 Ubuntu NOS 运行未编入 MPLS 模块的内核，`set -eu` 会直接中断硬件初始化 | 改为容错加载（模块不存在时跳过）或交由上层 NOS 自行管理 | 待评审 |
| 6 | **systemd unit 路径与依赖** | Dell 装在 `/etc/systemd/system` | CX204Y 装在 `/usr/lib/systemd/system`，含 `Before=config-setup.service` | `/etc/systemd/system` 违反 Debian 打包规范；不存在的 `Before=` 目标会被 systemd 静默忽略（无害） | 统一安装至 `/usr/lib/systemd/system`；保留 `Before=config-setup.service` 兼容 SONiC 启动序 | 待评审 |
| 7 | **系统配置文件所有权** | `henrymao-zz` 提交 `c4d8c8cc` 将 `n3248te` 配置直接装至 `/etc/fancontrol` | 暂无 | 可能与系统 `fancontrol` 包或运维自定义配置冲突 | 核查是否应作为平台样例配置或声明正确归属，避免与标准包抢占 `/etc` 路径 | 待评审 |
| 8 | **非 root 权限（Rock 容器兼容）** | `202605_resolute` 有 `s5232f` EEPROM `chmod` 修复，旧 PPA 仓缺失 | `cx204y-init` 已对 `7-0050/eeprom` 执行 `chmod 0444` | 缺失会导致非 root Rock daemon（如 `pmon`）读 EEPROM 失败 | 全部保留并合入新仓，双产品线共同受益 | 待评审 |
| 9 | **`sonic_platform-*.whl` 运行时依赖** | 装至 `/usr/share/sonic/device/<platform>/`，不声明 SONiC 依赖 | 同左 | 在 Ubuntu NOS 上仅多占数十 KB，无功能冲突；若声明强依赖 `sonic-platform-common` 则会导致 Ubuntu NOS 无法安装 | 保持不在 `Depends` 中强绑 SONiC 运行时包；仅在 SONiC 侧按需由 `pmon` 或 `cx204y-init` 守卫段安装 | 待评审 |

---

## 7. 迁移与落地顺序

按依赖关系分四个阶段推进，确保全过程不中断现有镜像构建与设备部署：

1. **阶段 0：前置对齐与 PPA 提分**
   - 团队评审本设计文档，逐项敲定第 6 节冲突清单的最终决议。
   - 向 Canonical 内部提单申请调高 `ppa:tor-networking-team/nos` 的 `relative_build_score`。
2. **阶段 1：落地 `canonical/platform-modules-dell-broadcom` 并切换 `202605_resolute`**
   - 用第 3.1 节脚本建仓并保护 `upstream/202605` 分支，配置定期同步 GHA。
   - 创建 `ubuntu/resolute` 分支，按 `3.0 (native)` 合入 `202605_resolute` 与 `henrymao-zz/platform-modules` 的有效修复并落定第 6 节决议，接入 `~tor-networking-team` LP Code Import + Recipe 发布首版。
   - 在 Ubuntu NOS 与 Ubuntu-SONiC 上验证新包通过后，向 `canonical/sonic-buildimage` 提 PR：新增 `platform-modules-dell-ppa.mk`、在 `rules.mk` 切换 `BLDENV=resolute`，并将树内 `sonic-platform-modules-dell/` 还原为与上游 0 diff。
3. **阶段 2：重整 `canonical/platform-modules-asterfusion-ac5x` 并更新 CX204Y PR 栈**
   - 将现有 `canonical/asterfusion-platform-modules` 重命名/重整为 `canonical/platform-modules-asterfusion-ac5x`（更新 LP Code Import URL 与 Recipe）。
   - 完成 `x204y-cpld.ko` 单驱动合一、4 个二进制包拆分与第 6 节冲突修复；在 CX204Y-48GT 与 CX204Y-24GT 两台真机上完成硬件回归与 Ubuntu NOS / Ubuntu-SONiC 双线验证。
   - 更新 CX204Y PR 栈：通过 `SONIC_ONLINE_DEBS` 消费上述 4 个包，移除树内重复的 `sonic-platform-asterfusion/` 源码。
4. **阶段 3：工具沉淀与旧资源收尾**
   - 在 `canonical/ubuntu-sonic-skills` 中新增 `nos-platform-modules` skill 及本地联调 / `lp-release` / 紧急 `dput` 辅助脚本。
   - 更新 `ppa:tor-networking-team/nos` 页面顶部的源码仓索引表；确认存量消费完全切换后，归档个人仓 `henrymao-zz/platform-modules` 与旧版 PPA 包。

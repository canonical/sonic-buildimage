# `ppa:tor-networking-team/nos` 源码仓库与维护工作流设计

## 1. 背景与目标

`ppa:tor-networking-team/nos`（以下简称 `nos` PPA）是团队交付 Ubuntu NOS 与 Ubuntu-SONiC 定制软件包的公共 PPA。截至 2026-12-15，该 PPA 在 `resolute` 发行版上包含 9 个已发布源码包，其中 3 个为 Asterfusion CX204Y 在 Ubuntu Resolute 上的必需组件，当前由本地脚本打包并手工 `dput` 上传：

- `asterfusion-cx204y-modules`（`1.0.3`，`3.0 (native)`，约 57 KB）
- `grub2-unsigned`（`2.14-2ubuntu1+cx204y1`，`3.0 (quilt)`）
- `linux-sonic`（`7.0.0-1002.2+cx204y1`，`1.0`）

其余 6 个包（`switchdevd`、`device-data`、`sonic-dell-platform-modules`、`opennsl`、`sswsyncd`、`socat`）中，仅 `switchdevd` 托管在 `canonical/` 组织并接入 `~tor-networking-team` 的 Launchpad Code Import 与 Recipe，其余大多分散在个人账号名下。

本设计的目标：

1. 为上述 3 个包建立规范、团队共管的源码仓库，并按真实 PPA 发布时间线还原完整 git 历史与标签。
2. 确立面向 `canonical/` 与 `~tor-networking-team` 的长期包维护分层规范，后续新增 `nos` PPA 包可直接沿用。
3. 避免把本来就在 Launchpad 维护的 Ubuntu 上游源码重复搬运到 GitHub，同时通过 Launchpad PPA Description 与 `Vcs-Git` 元数据保证全部包源码一眼可查。

---

## 2. 团队维护分层规范

按 **“是否有 Ubuntu 官方 Launchpad 上游”** 划分为三类。所有新建仓库、Code Import 与 Recipe 一律归属 `canonical/`（GitHub）或 `~tor-networking-team`（Launchpad），不挂在个人账号名下。

```mermaid
flowchart LR
    subgraph T1["类别一：团队自维护包（无 Ubuntu 上游）"]
        G1["GitHub<br/>canonical/&lt;repo&gt; (public)"]
        CI["Launchpad Code Import<br/>lp:~tor-networking-team/&lt;proj&gt;/+git/main"]
        R1["LP Recipe<br/>build_daily=False, {debversion}"]
        G1 --> CI --> R1
    end

    subgraph T2["类别二：Ubuntu 普通衍生包（git-ubuntu 上游）"]
        L2["Launchpad 原生 Git<br/>lp:~tor-networking-team/ubuntu/+source/&lt;pkg&gt;"]
        R2["LP Recipe<br/>build_daily=False, {debversion}"]
        L2 --> R2
    end

    subgraph T3["类别三：Ubuntu 内核衍生包（~canonical-kernel 上游）"]
        L3["Launchpad 原生 Git<br/>lp:~tor-networking-team/ubuntu/+source/&lt;pkg&gt;/+git/&lt;series&gt;"]
        D3["标准内核源码打包<br/>debian/rules clean + dpkg-buildpackage -S -sd + dput"]
        L3 --> D3
    end

    PPA["ppa:tor-networking-team/nos"]
    R1 --> PPA
    R2 --> PPA
    D3 --> PPA
```

| 类别 | 适用特征 | 源码主仓 | 进 `nos` PPA 方式 | 本次落地包 | 后续扩展示例 |
|---|---|---|---|---|---|
| **类别一：团队自维护包** | 无 Ubuntu 上游，团队是 upstream | GitHub `canonical/<repo>`（开源包设 `public`） | LP Code Import → LP `git-build-recipe` | `asterfusion-cx204y-modules`（仓名 `canonical/asterfusion-platform-modules`） | 其他厂商平台内核模块、后续迁入团队的自研包（与 `canonical/switchdevd` 对齐） |
| **类别二：Ubuntu 普通衍生包** | 上游在 `lp:ubuntu/+source/<pkg>`（`3.0 (quilt)`），仅加少量补丁 | Launchpad `lp:~tor-networking-team/ubuntu/+source/<pkg>`（**不建 GitHub 仓**） | LP `git-build-recipe` | `grub2-unsigned` | `socat`（若迁至团队名下）、其他普通 Ubuntu 补丁包 |
| **类别三：Ubuntu 内核衍生包** | 上游在 `lp:~canonical-kernel/...`（`debian.sonic/` + Format `1.0`） | Launchpad `lp:~tor-networking-team/ubuntu/+source/<pkg>/+git/<series>`（**不建 GitHub 仓**） | 本地标准内核打包 + `debsign` + `dput` | `linux-sonic`（`resolute`） | 未来新的 Ubuntu 内核系列衍生包 |

### 2.1 Launchpad Recipe 统一约束（类别一、类别二）

1. **关闭每日构建（`build_daily = False`）**：`sonic-buildimage` 通过精确 `.deb` 文件名 URL 拉取 `nos` PPA 产物；开启每日构建配合时间戳会不断覆盖并清理旧包。所有 Recipe 仅在需要发版时由维护者手工（或通过 Launchpad API）触发构建。
2. **版本模板固定为 `{debversion}`**：由 git 仓库内的 `debian/changelog` 决定版本号，不使用 `{revtime}`。
3. **`~ubuntu<YY.MM>.1` 自动后缀规则**：`launchpad-buildd` 执行 `git-build-recipe` 时固定附带 `--append-version ~ubuntu26.04.1`（Resolute）。在 Debian 版本比较中 `~` 小于空串，因此 `X~ubuntu26.04.1 < X`。从手工 `dput` 切换到 Recipe 时，首次发版必须递增 `debian/changelog` 的主/修订号，使新版本号高于 PPA 已有版本。
4. **`3.0 (quilt)` 的 native fallback 行为**：在缺少匹配本地 `pristine-tar` 分支时，`launchpad-buildd` 的 `--allow-fallback-to-native` 会先将 `debian/patches/series` 中的补丁全部应用到源码树，再将源码包格式转为 `3.0 (native)` 构建。类别二的补丁必须保证可无冲突依次 apply，且 `debian/rules` 对 `dpkg-parsechangelog` 版本号的解析必须兼容带 `~ubuntu26.04.1` 后缀的格式。

### 2.2 为什么 `linux-sonic` 不使用 `git-build-recipe`

`linux-sonic` 沿用 Ubuntu 内核专有打包体系，与 `git-build-recipe` 存在三项结构性冲突：

1. **上游 git 树不含 `debian/changelog` 与 `debian/control`**：这两个文件在打包前由 `fakeroot debian/rules clean` 从 `debian.sonic/` 动态生成，而 `git-build-recipe` 在运行 `debian/rules clean` 之前就会解析并改写 `debian/changelog`。
2. **`debian/rules clean` 会覆盖 `debian/changelog`**：`debian/rules.d/0-common-vars.mk` 固定从 `$(DEBIAN)/changelog`（即 `debian.sonic/changelog`）读取 `DEB_SOURCE` 与 `DEB_VERSION`，且 `debian/rules:143` 在 `clean` 目标中无条件执行 `cp $(DEBIAN)/changelog debian/changelog`，直接擦除 `git-build-recipe` 写入的新版本号条目。
3. **体量与增量上传效率**：Ubuntu 内核 git 历史为 3–4 GB、`orig.tar.gz` 约 255 MB。强制走 native fallback 每次都需要重打并上传整包；而保留官方 Format `1.0` 走 `dpkg-buildpackage -S -sd` + `dput` 在同一 `7.0.0` 上游系列内可直接复用 `nos` PPA 已有 `orig.tar.gz`，后续版本仅上传数 MB 的 `.diff.gz`，并与 Canonical Kernel Team 内部流程一致。

---

## 3. 三个包的详细设计

### 3.1 `canonical/asterfusion-platform-modules`（GitHub + LP Code Import + LP Recipe）

#### 仓库命名与可见性

- **GitHub 仓库**：`https://github.com/canonical/asterfusion-platform-modules`
- **可见性**：`public`。仓库内全部源码均为 GPL-2（`mvcpss` 选用 `Marvell-switching/mrvl-prestera` 的 GPL-2 许可，`x204y-48gt`/`x204y-24gt` 来自公开的 `asterfusion/asternos_patches`，`debian/` 为 Canonical GPL-2），且已在公开的 `nos` PPA 发布。公开仓库可让 Launchpad Code Import 匿名拉取，避免像私有/内部仓库那样绑定个人 GitHub token。
- **宽泛命名与包名解耦**：仓库名采用 `asterfusion-platform-modules`，预留给未来其他 Asterfusion 机型以及可能的源码包更名；当前 Debian 源码包名保持 `asterfusion-cx204y-modules`、二进制包名保持 `asterfusion-cx204y-modules-7.0.0-1002-sonic`，保证 `sonic-buildimage` 现有 PR（#24 / #51）无需修改即可继续工作。

#### 分支与目录布局

- **主分支**：`main`（当前对应 Ubuntu Resolute；未来若同时维护多个 Ubuntu 发行版，再按系列拆分分支如 `resolute`、`noble`）。
- **目录结构**：
  - `mvcpss/`：Marvell CPSS 内核模块源码
  - `x204y-48gt/`：CX204Y-48GT CPLD I2C hwmon 驱动
  - `x204y-24gt/`：CX204Y-24GT CPLD I2C hwmon 驱动
  - `debian/`：Debian `3.0 (native)` 打包文件（不含构建期临时产物 `debian/files`）
  - `README.md`、`LICENSE`（GPL-2）、`.gitignore`、`.github/workflows/packaging-check.yml`

#### 按 PPA 发布时间还原 Git 历史

从本地归档 `~/scratch/cx204/kmod-pkg/asterfusion-cx204y-modules-{1.0,1.0.1,1.0.2,1.0.3}` 依次还原为 4 个 GPG 签名提交与签名附注标签，使用对应版本 `debian/changelog` 中的发布时间作为 `GIT_AUTHOR_DATE` 与 `GIT_COMMITTER_DATE`（排除 `debian/files`）：

| 顺序 | 标签 | 提交时间（UTC） | PPA 对应发布时间（UTC） | 变更摘要 |
|---|---|---|---|---|
| 1 | `1.0` | `2026-12-08T04:02:01Z` | `2026-12-08T04:19:43Z` | 初始版本：`mvcpss`（`mrvl-prestera@5607a8b`）+ 适配 Linux 7.0 的 `x204y-48gt` 驱动 |
| 2 | `1.0.1` | `2026-12-08T04:11:39Z` | `2026-12-08T04:19:43Z` | 新增 `postinst`/`postrm` 对 `7.0.0-1002-sonic` 执行 `depmod` |
| 3 | `1.0.2` | `2026-12-08T10:10:42Z` | `2026-12-08T10:49:41Z` | 新增适配 Linux 7.0 的 `x204y-24gt` CPLD 驱动（`asternos_patches@105a124`） |
| 4 | `1.0.3` | `2026-12-14T10:41:00Z` | `2026-12-14T11:22:16Z` | 对齐新版 AsterNOS CPLD sysfs ABI（`cpld_version`/`board_version` 原始十六进制输出，新增 `fan_num`/`device_type`/`poe_percent`） |

在第 4 个提交之后追加 1 个仓库运维提交（不改 `debian/changelog`，不触发 PPA 新版本）：
- 在 `debian/control` 补充 `Vcs-Git` 与 `Vcs-Browser`
- 新增 `README.md`、`LICENSE`、`.gitignore`
- 新增 `.github/workflows/packaging-check.yml`（在 PR 上运行 `dpkg-buildpackage -S -d -uc -us` 验证源码包可干净打包，不依赖内核头文件）

#### Launchpad 接入配置

1. 在 Launchpad 注册项目 `asterfusion-platform-modules`（Maintainer 设为 `~tor-networking-team`）。
2. 为该项目创建 Code Import：从 `https://github.com/canonical/asterfusion-platform-modules` 同步至 `lp:~tor-networking-team/asterfusion-platform-modules/+git/main`。
3. 在 `~tor-networking-team` 下创建 Recipe `asterfusion-cx204y-modules-resolute`：
   ```text
   # git-build-recipe format 0.4 deb-version {debversion}
   lp:~tor-networking-team/asterfusion-platform-modules/+git/main main
   ```
   - `build_daily`：`False`
   - 目标系列：`resolute`
   - 目标 PPA：`ppa:tor-networking-team/nos`
4. **版本衔接**：当前 `nos` PPA 已有 `1.0.3`。下次实际发版时，将 `debian/changelog` 升至 `1.0.4`，Recipe 产出版本为 `1.0.4~ubuntu26.04.1`（大于 `1.0.3`）。
5. **内核 ABI 升级操作**：当 `linux-sonic` 升级 ABI（例如从 `7.0.0-1002-sonic` 升至 `7.0.0-1003-sonic`）时，在 PR 中更新 `debian/rules` 的 `KVER`、`debian/control` 中的包名与依赖、重命名 `*.postinst`/`*.postrm` 并递增 `debian/changelog`，合入等待 Code Import 同步后触发 Recipe 构建。

---

### 3.2 `lp:~tor-networking-team/ubuntu/+source/grub2-unsigned`（Launchpad 原生 Git + LP Recipe）

#### 仓库与分支基线

- **Launchpad 仓库**：`https://git.launchpad.net/~tor-networking-team/ubuntu/+source/grub2-unsigned`（团队归属，不在 GitHub 建镜像仓）。
- **上游基线**：直接从 Ubuntu 官方 `git-ubuntu` 仓库 `https://git.launchpad.net/ubuntu/+source/grub2-unsigned` 同步 `ubuntu/resolute` 分支（commit `5f6d2313233106c68c95bcb06672f848eb08cc08`，tag `import/2.14-2ubuntu1`，patches-unapplied），基于该基线创建团队维护分支 `nos/resolute`。

#### 按 PPA 发布时间还原 Git 历史

对应 `nos` PPA 已发布的 `2.14-2ubuntu1+cx204y1`（changelog 时间 `2026-12-11T01:05:00Z`，PPA 发布时间 `2026-12-11T04:34:15Z`），在 `nos/resolute` 上按逻辑拆分提交：

| 顺序 | 标签 | 提交时间（UTC） | 内容 |
|---|---|---|---|
| 1 | — | `2026-12-11T01:03:00Z` | 回移 `src:grub2 2.14-2ubuntu2` 的 4 个 glibc 2.43 / C23 兼容补丁至 `debian/patches/upstream/` 并登记到 `series`（独立提交，Ubuntu 更新 `grub2-unsigned` 后可直接丢弃） |
| 2 | — | `2026-12-11T01:04:00Z` | 新增 `debian/patches/network/efi-net-handle-missing-image-device-path.patch` 并登记到 `series`（独立提交，可直接用于向 `lp:ubuntu/+source/grub2-unsigned` 提 Merge Proposal） |
| 3 | `2.14-2ubuntu1+cx204y1` | `2026-12-11T01:05:00Z` | 更新 `debian/changelog` 至 `2.14-2ubuntu1+cx204y1`，源码树与已发布 `.debian.tar.xz` 逐字节一致 |
| 4 | — | 当前时间 | 更新 `debian/control` 中的 `Vcs-Git` 与 `Vcs-Browser` 指向团队 Launchpad 仓（不发新版本） |

#### Launchpad Recipe 配置

在 `~tor-networking-team` 下创建 Recipe `grub2-unsigned-resolute-nos`：

```text
# git-build-recipe format 0.4 deb-version {debversion}
lp:~tor-networking-team/ubuntu/+source/grub2-unsigned nos/resolute
```

- `build_daily`：`False`
- 目标系列：`resolute`
- 目标 PPA：`ppa:tor-networking-team/nos`
- **版本衔接**：下次实际发版将 `debian/changelog` 升至 `2.14-2ubuntu1+cx204y2`，Recipe 产出 `2.14-2ubuntu1+cx204y2~ubuntu26.04.1`（保留 `-` 分隔符，保证 `debian/rules` 正确解析 `upstream_version = 2.14`）。

---

### 3.3 `lp:~tor-networking-team/ubuntu/+source/linux-sonic/+git/resolute`（Launchpad 原生 Git + 标准内核 `dput`）

#### 仓库与分支基线

- **Launchpad 仓库**：`https://git.launchpad.net/~tor-networking-team/ubuntu/+source/linux-sonic/+git/resolute`（团队归属，不在 GitHub 建镜像仓）。
- **上游基线说明**：`lp:~canonical-kernel/ubuntu/+source/linux-sonic/+git/resolute` 的 `master-next` 目前最新标签为 `Ubuntu-sonic-7.0.0-1001.1`（`e3b5b1ea3d845c570ce20acd8eaaa7fe172dfc4a`），尚未包含 bootstrap PPA 中的 `7.0.0-1002.2`（该版本仅在 `1001.1` 上增加了 `disable signing`、`update Vcs-Git URL` 与 changelog 条目）。因此我们在 `Ubuntu-sonic-7.0.0-1001.1` 之上先落地 1 个基线对齐提交并打标签 `Ubuntu-sonic-7.0.0-1002.2-bootstrap`，保证与 bootstrap PPA 的 `linux-sonic_7.0.0-1002.2.dsc` 逐字节一致，再由此拉出 `nos/resolute` 分支。待 `~canonical-kernel` 后续发布正式新标签（如 `7.0.0-1003.x`）时，直接将 `nos/resolute` 的 3 个内核补丁提交 rebase 到新标签上。

#### 按 PPA 发布时间还原 Git 历史

对应 `nos` PPA 已发布的 `7.0.0-1002.2+cx204y1`（changelog 时间 `2026-12-08T02:11:07Z`，PPA 发布时间 `2026-12-08T03:22:59Z`）：

| 顺序 | 标签 | 提交时间 | 内容 |
|---|---|---|---|
| 1 | `Ubuntu-sonic-7.0.0-1002.2-bootstrap` | `2026-04-29T12:40:23+0200` | 对齐 bootstrap PPA `linux-sonic 7.0.0-1002.2` 相对 `Ubuntu-sonic-7.0.0-1001.1` 的打包增量 |
| 2 | — | `2026-12-07T02:40:50Z` | `git am` 导入 `0001-efi-libstub-arm64-do-not-use-firmware-CopyMem-for-me.patch` |
| 3 | — | `2026-12-07T02:42:25Z` | `git am` 导入 `0002-efi-libstub-arm64-do-not-install-the-boot-memmap-con.patch` |
| 4 | — | `2026-12-07T02:42:49Z` | `git am` 导入 `0003-efi-libstub-seed-desc_size-before-sizing-the-memory-.patch` |
| 5 | `Ubuntu-sonic-7.0.0-1002.2+cx204y1` | `2026-12-08T02:11:07Z` | 更新 `debian.sonic/changelog` 至 `7.0.0-1002.2+cx204y1`（运行 `debian/rules clean` 后与已发布源码包一致） |
| 6 | — | 当前时间 | 更新 `debian.sonic/control.stub.in` 中的 `Vcs-Git` 指向团队 Launchpad 仓（不发新版本） |

提交 2–4 保持与 Linux 上游兼容的独立补丁形态，可直接对 `lp:~canonical-kernel/ubuntu/+source/linux-sonic/+git/resolute` 发起 Launchpad Merge Proposal。

#### 标准发版流程（不配 Recipe）

```bash
# 1. 准备同目录上层的 orig tarball（同 7.0.0 系列可从 nos/bootstrap PPA 获取）
#    ../linux-sonic_7.0.0.orig.tar.gz
# 2. 更新 debian.sonic/changelog 并提交、打 tag Ubuntu-sonic-<ver>
fakeroot debian/rules clean
# 3. 同 7.0.0 系列使用 -sd 仅上传 diff.gz；换新上游大版本（如 7.1.0）时改用 -sa
dpkg-buildpackage -S -sd -d -nc -us -uc
debsign -k <GPG_KEY_ID> ../linux-sonic_<ver>_source.changes
dput ppa:tor-networking-team/nos ../linux-sonic_<ver>_source.changes
git push origin nos/resolute --tags
```

---

## 4. 可发现性：Launchpad PPA Description 源码索引与 `Vcs-Git`

由于源码分别托管在 GitHub 与 Launchpad 两个平台，采用双层机制保证零跳转盲区：

1. **PPA 页面顶部索引（主入口）**：`ppa:tor-networking-team/nos` 当前 `description` 为空。直接通过 Launchpad PPA `+edit` 页面写入简明的源码仓库索引表（纯文本，Launchpad 自动把 URL 渲染为可点击链接）：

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

2. **包级元数据**：上述 3 个包都在 `debian/control`（内核在 `debian.sonic/control.stub.in`）里填写准确的 `Vcs-Git` 与 `Vcs-Browser`，使每个发布的 `.dsc` 都能自描述源码来源。

---

## 5. 权限、风险与验收标准

### 5.1 权限前置核查结果

- **GitHub `canonical` 组织**：当前账号为活跃成员，组织已允许成员直接创建 public/private/internal 仓库。
- **Launchpad SSH（`git.launchpad.net`）**：密钥认证已就绪，可直接推送仓库。
- **Launchpad `~tor-networking-team`**：当前账号为团队成员，拥有 `nos` PPA 写入与管理权限；注册新 Launchpad 项目、创建 Code Import、创建 Recipe 及编辑 PPA Description 需经 Launchpad Web 或 `launchpadlib` 完成。

### 5.2 风险控制

- **不扰动当前 `nos` PPA 线上版本**：建仓、还原历史、配置 Recipe 与更新 PPA Description 的过程中，两个 Recipe 均设 `build_daily = False` 且不触发向 `nos` PPA 的构建，确保现已发布并被 `sonic-buildimage` 消费的 `1.0.3`、`2.14-2ubuntu1+cx204y1`、`7.0.0-1002.2+cx204y1` 保持原样。
- **Recipe 端到端预验证**：如需在正式发版前验证 `asterfusion-cx204y-modules-resolute` 和 `grub2-unsigned-resolute-nos` 两个 Recipe 能否在 Launchpad buildd 中完整出包，可临时针对个人测试 PPA（如 `ppa:sheldon-qi/...`）跑一次试构建，确认 `grub-efi-arm64-bin` 与 `asterfusion-cx204y-modules-7.0.0-1002-sonic` 的 arm64 产物正常，而不污染 `nos` PPA。
- **内核大仓库推送**：向 Launchpad 首次推送 `linux-sonic` 完整历史数据量较大，需确保网络稳定；基于官方 `lp:~canonical-kernel/ubuntu/+source/linux-sonic/+git/resolute` 克隆后推送到同一源包目标 `ubuntu/+source/linux-sonic` 可最大限度复用服务端对象。

### 5.3 验收标准

1. **历史与源码一致性**：
   - `canonical/asterfusion-platform-modules` 的 `1.0`、`1.0.1`、`1.0.2`、`1.0.3` 四个 tag 导出的文件树与 `nos` PPA 对应已发布源码压缩包逐文件一致（不含 `debian/files`），提交日期与 `debian/changelog` 一致。
   - `lp:~tor-networking-team/ubuntu/+source/grub2-unsigned` 的 `2.14-2ubuntu1+cx204y1` tag 与 `nos` PPA 已发布 `debian.tar.xz` 逐字节一致。
   - `lp:~tor-networking-team/ubuntu/+source/linux-sonic/+git/resolute` 的 `Ubuntu-sonic-7.0.0-1002.2+cx204y1` tag 在执行 `fakeroot debian/rules clean` 后与 `nos` PPA 已发布源码树在修改文件集合上逐字节一致（仅 3 个 `efi/libstub` 源文件及 changelog/control 生成文件）。
2. **Launchpad 接线就绪**：
   - `asterfusion-platform-modules` 的 LP Code Import 状态为 `Reviewed` 且首次同步成功。
   - `asterfusion-cx204y-modules-resolute` 与 `grub2-unsigned-resolute-nos` 两个 Recipe 归属 `~tor-networking-team`，`build_daily = False`，目标指向 `ppa:tor-networking-team/nos`。
   - `ppa:tor-networking-team/nos` 页面顶部已展示完整的源码仓库索引表。
3. **不越界范围**：
   - 不迁移 `henrymao-zz/*` 下已有个人仓库与个人 Recipe（先在 PPA Description 中如实登记，后续与维护者协商后再按本规范迁入团队名下）。
   - `canonical/sonic-buildimage` 现有 CX204Y PR 栈（#49–#51）已不再包含 `x204y-*/modules` 源码目录，本工作流不改动 `sonic-buildimage` 代码分支。

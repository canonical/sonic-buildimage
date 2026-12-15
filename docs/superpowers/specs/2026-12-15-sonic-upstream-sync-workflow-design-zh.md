# SONiC 202605 上游月度同步与镜像归档工作流设计

## 1. 背景与目标

`canonical/sonic-buildimage` 的 `202605_resolute` 分支通过月度 merge PR 同步上游 `sonic-net/sonic-buildimage:202605`（连同 Canonical 维护的 fork 子模块以及 `canonical/sonic-mgmt:202605_resolute`）。同步过程中同时需要归档目标上游 commit 对应的 `sonic-vs.img.gz`（来自 Azure DevOps `official.vs` 构建）到公开的 GHCR OCI 仓库 `ghcr.io/canonical/sonic-vs-upstream`，用于合入前的 A/B 对照测试及超越 AzDO 制品保留期的长期留存。

选定带成功 `official.vs` 构建的上游 commit、归档 `sonic-vs.img.gz`、预合并各子模块、以及搭建主仓 `sync/202605-YYYYMM-raw` / `-review` 叠栈分支与 PR 天然属于同一条月度同步流水线，且必须在发起 `sync/` 时而非合入 `202605_resolute` 之后完成。

```mermaid
flowchart TD
    A0["(推荐) start --dry-run + AI 预审冲突子模块, 确定 --defork 清单"]
    A["sync_upstream.py start [--defork ...]: 选点 / 归档 public GHCR / 子模块分流 / 建 -raw PR / 静默扫描"]
    B["产出 sync-state.json + handoff.md + 本地 worktree"]
    C{"有冲突 / 去分叉 / 静默适配?"}
    D["AI Skill: 解冲突 / 去分叉 / 补 Resolute 和 rock 适配 / 开 -review PR / 勾选 checklist"]
    E["人工评审并合入子模块与 sonic-mgmt PR"]
    F["sync_upstream.py refresh --commit + verify + AI 更新 checklist"]
    G["评审合入主仓 -review -> -raw -> 202605_resolute"]

    A0 --> A --> B --> C
    C -- "是" --> D --> E
    C -- "否" --> E
    E --> F --> G
```

### 设计目标与演进路线
1. **机械与智能清晰解耦**：
   - **确定性机械 CLI**（零 AI 参与、纯 Python 标准库、可单测、可幂等续跑）：一条命令 `start` 一步到位完成选点、public GHCR 归档、子模块分流与零冲突直推、有冲突子模块/`sonic-mgmt`/主仓 `-raw` Draft PR 搭建、以及 Resolute/rock 静默适配候选扫描。
   - **可选 AI Skill**（`/sonic-upstream-sync`）：仅在存在文本冲突、去分叉决策或 Resolute/rock 静默镜像适配需求时调用，负责解冲突、补适配 commit、跑局部验证并提交 `-review` 叠栈 PR。
2. **先 B 再 A 的平滑演进**：
   - **阶段 B（当前）**：落位本机 `~/.claude/skills/sonic-upstream-sync/`，在 1–2 次真实月度同步中实战打磨，不向 `canonical/sonic-buildimage` 引入过早的 PR 变更。
   - **阶段 A（后续迁入仓库）**：脚本层完全不硬编码个人目录或 Claude 路径；成熟后直接把 `scripts/` 整体迁入 `canonical/sonic-buildimage` 的 `scripts/upstream-sync/` 开 PR，`SKILL.md` 自动优先调用仓库内脚本。
3. **硬约束（对齐 `AGENTS.md`）**：
   - 所有 git 操作在独立 `--workdir` 下的 worktree 中执行，**绝不修改**用户当前主工作树。
   - **绝不向主仓 `canonical/202605_resolute` 直接推送**；主仓只能通过评审 PR 合入推进。
   - 上游更新进入 `202605_resolute` 和各 fork 子模块一律采用 **merge**（禁止 rebase 与 force-push），保证历史完整且旧版本 tag 的 gitlink 始终可达。
   - `.gitmodules` 中所有 URL 保持 `https://`，且只原地编辑已有 section。

---

## 2. 目录结构与模块边界

阶段 B 安装于 `~/.claude/skills/sonic-upstream-sync/`：

```text
~/.claude/skills/sonic-upstream-sync/
├── SKILL.md                       # 可选 AI 接力作业流（消费 sync-state.json + handoff.md）
└── scripts/
    ├── sync_upstream.py           # 统一 CLI 入口（start / archive / status / refresh / verify）
    ├── archive_upstream_vs.py     # AzDO official.vs 查询、下载校验与 public GHCR raw OCI 归档
    ├── git_ops.py                 # git worktree / fetch / merge / raw-commit / push / gh PR 封装
    ├── submodules.py              # 子模块枚举、URL 配对、五分类试合并与推/开 PR
    ├── sonic_mgmt.py              # canonical/sonic-mgmt:202605_resolute 同步
    ├── superrepo.py               # 主仓 raw/review 搭建与 Landing PR checklist 生成
    ├── mirror_scan.py             # 上游 diff -> Resolute/rock 静默适配候选扫描
    ├── state.py                   # sync-state.json 原子读写与 handoff.md 渲染
    └── tests/
        ├── test_archive_upstream_vs.py
        ├── test_mirror_scan.py
        ├── test_state_and_pr_body.py
        └── test_sync_integration.py
```

### 模块职责与边界
| 模块 | 职责 | 外部依赖 |
|---|---|---|
| `archive_upstream_vs.py` | 查询 AzDO `official.vs` 构建、筛选 git 可达目标 SHA、下载并校验 gzip/sha256、通过 ORAS 推送 raw OCI 1.1 制品到 public GHCR 并校验公开可见性 | `urllib`、`curl`、`oras`（或 `docker` fallback）、`gh` |
| `git_ops.py` | 按 URL 识别 `canonical` / `sonic-net` 远端（不依赖 remote 名称）、管理隔离 worktree、生成保留冲突标记的 `-raw` commit、封装幂等 `gh pr create`/`gh pr list`/`gh pr view` | `git`、`gh` |
| `submodules.py` | 解析两端 `.gitmodules` 与 gitlink 树、维护本地裸仓缓存、对子模块执行五分类试合并、直推零冲突 fork 或为冲突 fork 建 `-raw` Draft PR | `git_ops.py` |
| `sonic_mgmt.py` | 同步 `sonic-net/sonic-mgmt:202605` 到 `canonical/sonic-mgmt:202605_resolute`（零冲突直开 PR，冲突走 `-raw` Draft PR） | `git_ops.py` |
| `superrepo.py` | 在干净 worktree 中执行主仓合并、按精确 git index 规则创建 `-raw` 提交或单分支提交、拼装跨仓 Blocking Checklist 并开 Draft Landing PR、创建本地 `-review` worktree | `git_ops.py` |
| `mirror_scan.py` | 扫描 `old_merge_base..target_sha` 中的跨文件镜像目标与双边同改无冲突文件 | `git_ops.py` |
| `state.py` | 维护 `schema_version: 1` 的 `sync-state.json` 原子落盘与 `handoff.md` 渲染 | Python stdlib |
| `sync_upstream.py` | 解析 CLI 参数、执行前置检查、编排 `start`/`archive`/`status`/`refresh`/`verify` 五个子命令 | 以上全部模块 |

### 阶段 B → 阶段 A 迁移契约
- `scripts/` 内所有模块只使用相对/同目录导入与显式 CLI 参数，不引用 `~/.claude/`。
- `SKILL.md` 启动脚本时按顺序解析：优先 `<sbi-repo>/scripts/upstream-sync/sync_upstream.py`，不存在则回退使用本 skill 自带的 `scripts/sync_upstream.py`。迁入仓库时直接移动 `scripts/` 即可零修改切换。

---

## 3. CLI 接口设计

所有子命令通过 `python3 <scripts>/sync_upstream.py <subcommand> [options]` 调用：

### `start`（机械一步到位）
```bash
sync_upstream.py start \
  [--label 202605-YYYYMM] \
  [--upstream-sha SHA] \
  [--mgmt-sha SHA] \
  [--upstream-branch 202605] \
  [--resolute-branch 202605_resolute] \
  [--sbi-repo PATH] \
  [--mgmt-repo PATH] \
  [--workdir PATH] \
  [--oci-repo ghcr.io/canonical/sonic-vs-upstream] \
  [--git-protocol ssh|https] \
  [--defork SUBMODULE_PATH]... \
  [--skip-archive] \
  [--dry-run]
```
- `--label`：默认按当前 UTC 年月生成 `202605-YYYYMM`（分支命名为 `sync/<label>-raw`、`sync/<label>-review` 或单分支 `sync/<label>`）。
- `--sbi-repo`：默认取当前目录 `git rev-parse --show-toplevel`。
- `--mgmt-repo`：默认探测 `<sbi-repo-parent>/sonic-mgmt`；若未找到且未显式传入则报错退出，避免静默漏掉 `sonic-mgmt`。
- `--workdir`：默认 `<sbi-repo-parent>/scratch/sync-<YYYYMM>`（若目录已有状态文件则自动进入幂等续跑）。
- `--git-protocol`：默认 `ssh`，用于构造向 `canonical/<repo>` 推送时的 push URL（`git@github.com:canonical/<repo>.git`），同时 `.gitmodules` 内仍保持 `https://`。
- `--defork SUBMODULE_PATH`（可重复）：跳过该子模块 fork 的远端推送与建 PR，直接标记为 `defork_candidate`（`selected_by_flag: true`），留待主仓 `-review` 分支改回上游 `.gitmodules` URL 与 gitlink。典型用法是先跑 `--dry-run`，由 AI 检查冲突子模块的历史提交与 diff 后，在正式执行 `start` 时对确认可去分叉的子模块（例如仅剩上游已覆盖依赖升级的 `src/sonic-gnmi`）显式传入。
- `--dry-run`：完整执行前置检查、选点、public GHCR 匿名存在性查询、全部本地试合并与静默适配扫描，输出完整报告与 `sync-state.json`（标记 `dry_run: true`）。所有临时试合并均在 detached worktree 中完成并在 `finally` 清理，**零下载、零 push、零 `gh pr create`、零分支与 worktree 残留**；同时保留 `<workdir>/sub-cache/*.git` 与冲突子模块的 `prior_canonical_commits`，便于 AI 预审去分叉。

### `archive`（独立归档 / 补归档）
```bash
sync_upstream.py archive \
  (--upstream-sha SHA | --workdir PATH) \
  [--build-id ID] \
  [--branch 202605] \
  [--oci-repo ghcr.io/canonical/sonic-vs-upstream] \
  [--force]
```
脱离 `start` 单独归档或强制重推指定上游 commit 到 public GHCR，并校验公开可见性。

### `status`（跨仓状态汇总）
```bash
sync_upstream.py status --workdir PATH [--json]
```
读取 `<workdir>/sync-state.json` 并调用 `gh pr view` 查询所有已追踪 PR（冲突子模块、`sonic-mgmt`、主仓 `-raw`/`-review`）的实时状态（`OPEN` / `MERGED` / `CLOSED` / `DRAFT`），打印阻塞项汇总。

### `refresh`（合后对齐 gitlink 与 `sonic-mgmt.ref`）
```bash
sync_upstream.py refresh --workdir PATH [--commit]
```
当有冲突的子模块 PR 或 `sonic-mgmt` PR 合入各自的 `202605_resolute` 分支后执行：
1. Fetch 各冲突子模块的 `canonical/202605_resolute`，若 `<upstream_sha>` 已成为其祖先且 HEAD 领先当前 `<workdir>/sbi-review` 中的 gitlink，则更新该 gitlink（若该子模块已在 `.gitmodules` 中被人工去分叉改回 `sonic-net/`，尊重 `.gitmodules` 不覆盖）。
2. Fetch `canonical/sonic-mgmt:202605_resolute`，若目标 `<mgmt_upstream_sha>` 已成为其祖先且 `.github/testflinger/t0/config/sonic-mgmt.ref` 与其 HEAD 不一致，则更新该文件内容为新的 40 位 SHA（末尾带单个换行）。
3. 打印已更新项与仍未合入的等待项；传入 `--commit` 且工作区有变更时，自动创建对齐 commit（如 `build(submodules): align synced gitlinks and sonic-mgmt.ref`）。

### `verify`（落地前门禁校验）
```bash
sync_upstream.py verify --workdir PATH [--local-only]
```
在 `<workdir>/sbi-review` 中依次执行 5 项检查：
1. 运行主仓 `scripts/submodule-ff-audit.sh <target_sha>`，并直接借助 `<workdir>/sub-cache` 校验全部变更子模块 gitlink 的祖先关系与远端 `canonical/202605_resolute` 可达性（避免干净 worktree 中未初始化子模块被跳过），要求退出码为 0（传入 `--local-only` 时对尚有未合入冲突 PR 的子模块仅做告警不阻断）。
2. 扫描 `raw..HEAD` 改动文件及当前工作树，确认不存在未清理的 git 冲突标记（`^<<<<<<< `, `^=======$`, `^>>>>>>> `）。
3. 校验 `.gitmodules` 所有 `*.url` 均以 `https://` 开头。
4. 若 `.github/testflinger/t0/config/sonic-mgmt.ref` 存在，校验其为合法 40 位 SHA 且在 `canonical/sonic-mgmt:202605_resolute` 上可达并包含本次目标 `<mgmt_upstream_sha>`（`--local-only` 且 `sonic-mgmt` PR 尚未合入时仅做告警）。
5. 调用 `gh pr view` 检查所有冲突子模块 PR 与 `sonic-mgmt` PR 是否已全部 `MERGED`（`--local-only` 时跳过此项阻断）。

默认（全量落地门禁）全部通过退出码为 0，否则列出具体阻塞项并退出码为 1；`--local-only` 用于开主仓 `-review` PR 前的本地卫生检查。

---

## 4. `start` 机械一步到位流程设计

### 4.0 启动前置检查
在触碰任何远端写操作前一次性校验，失败即终止：
- `git` 与 `gh` 可用；`gh auth status` 已登录。
- 若未传 `--skip-archive` 且非 `--dry-run`：确认 `gh` token 含 `write:packages` scope，且本机存在 `oras` 或可调用 `docker`。
- 若本地主仓配置了 `commit.gpgsign=true` 且非 `--dry-run`：执行一次空消息 `gpg --sign` 预检（写入 `/dev/null`），避免跑到一半因 GPG agent 未解锁中断。
- 通过 URL 正则（`github.com[:/]canonical/`、`github.com[:/]sonic-net/`）定位主仓与 `sonic-mgmt` 的 Canonical 和上游 remote 名称，不硬编码 `origin`/`canonical`。

### 4.1 通用机制：合并与 `-raw` / `-review` 叠栈原语（`git_ops.py`）
子模块、`sonic-mgmt` 与主仓共用同一套底层合并与叠栈规则（各仓后续小节仅说明各自差异）：
- **零冲突直合**：在隔离 worktree 中从目标基线执行 `git merge --no-edit <up_sha>`，按仓库策略直接推送 `202605_resolute` 或推送 `sync/<label>` 开单分支 PR。
- **有冲突叠栈（`-raw` / `-review`）**：执行 `git merge --no-commit --no-ff <up_sha>` 后，按精确 git index 规则生成 `sync/<label>-raw` 提交：
  1. 文本冲突（`UU`/`AA` 且 mode 非 `160000`）：`git add -- <path>`，原样保留 `<<<<<<<` / `=======` / `>>>>>>>` 冲突标记；
  2. Gitlink 冲突（mode `160000`）：保持 stage 2（`ours` 原 SHA），确保 `-review` PR diff 清晰呈现每次 gitlink bump；
  3. Modify/Delete 冲突（`UD`/`DU`）：将有内容的一侧 stage 进 `-raw`，并在 `sync-state.json` 记录精确冲突类别（`UD` / `DU`）防静默丢失。
  提交 `WIP: raw merge of <upstream> (<sha10>) with conflict markers (DO NOT MERGE)` 并推送 `sync/<label>-raw`，通过 `gh pr create --draft` 开 Landing PR（`sync/<label>-raw` → `202605_resolute`，正文附 `> [!CAUTION]` 阻塞提示），再在本地基于 `-raw` 建好 `sync/<label>-review` worktree 交给可选 AI skill。

### 4.2 阶段 1：目标上游选点与 public GHCR 归档（`archive_upstream_vs.py`）
1. 在 `--sbi-repo` 中 `git fetch --no-tags` 拉取 Canonical `202605_resolute` 与上游 `202605`，计算 `old_merge_base = git merge-base <canonical_ref> <upstream_ref>`。
2. 确定 `target_sha`：
   - 若指定 `--upstream-sha`：验证该 commit 在 `<upstream_ref>` 历史中可达；除 `--skip-archive` 外同时查 AzDO `official.vs` 确认存在对应成功构建（或支持通过独立 `archive --build-id` 覆盖）。
   - 若未指定 `--upstream-sha`：请求 AzDO `https://dev.azure.com/mssonic/build/_apis/build/builds?definitions=142&branchName=refs/heads/202605&resultFilter=succeeded&$top=200&api-version=7.1`，按最新优先遍历 `value`，选中第一条满足以下条件的构建：
     - `sourceVersion` 在本地 `<upstream_ref>` 中存在且是其祖先（防上游刚更新本地未覆盖或历史漂移）；
     - `old_merge_base` 是 `sourceVersion` 的严格祖先（`sourceVersion != old_merge_base`）。
3. 归档到 **public GHCR**（`ghcr.io/canonical/sonic-vs-upstream:<sha12>`，并加 tag `build-<build_id>`）：
   - **匿名读取与公开关联**：所有下游消费者（开发机、Testflinger 节点、CI runner）均应可匿名 `oras pull ghcr.io/canonical/sonic-vs-upstream:<sha12>`，无需配置 registry token。因此：
     - 推送时固定附带 `--annotation org.opencontainers.image.source=https://github.com/canonical/sonic-buildimage`，让 GHCR 将 package 自动关联到公开仓库 `canonical/sonic-buildimage`；
     - 幂等探测与 `--dry-run` 阶段通过匿名 `oras manifest fetch <oci_repo>:<sha12>` 检查是否已公开存在，不消耗写权限凭证。
   - **ORAS 执行层**：检测 `shutil.which("oras")`；无论使用本机 `oras` 还是容器回退，推镜像时均在 `tempfile.TemporaryDirectory()` 中创建权限 `0700` 的临时 `DOCKER_CONFIG` 目录，通过 `gh auth token` 管道送入 `oras login ghcr.io -u <gh_user> --password-stdin` 写入该隔离目录，执行完在 `finally` 中自动清理（凭证绝不写入仓库、全局 `~/.docker` 或命令行参数）。若本机无 `oras`，回退 `docker run --rm --init --user <uid>:<gid> -v <tmp_cfg>:/auth -e DOCKER_CONFIG=/auth -v <dl_dir>:/work -w /work ghcr.io/oras-project/oras:v1.2.2 ...`，保证跨多次 `docker run` 共享登录态且不产生 root 属主文件。
   - 归档内容与校验：下载 `sonic-vs.img.gz`，校验 gzip 魔数 `\x1f\x8b` 并计算 sha256 与字节数，推送 raw OCI 1.1 制品（`--artifact-type application/vnd.canonical.sonic-vs-upstream.v1`，单 gzip blob 层 + OCI revision/title/description 与 AzDO `build_id`/`build_number`/`branch` annotations），再打 `build-<build_id>` tag，写入 `sync-state.json` 后删除临时大文件释放磁盘。
   - **Public 可见性自动核验**：推送完成后自动检查两项：
     1. 通过 `gh api /orgs/<owner>/packages/container/<pkg> --jq .visibility`（个人命名空间回退 `/users/<owner>/...`）确认 `visibility == "public"`；
     2. 使用空配置执行一次匿名 `oras manifest fetch <oci_repo>:<sha12>` 确认无鉴权可读。
     - 若两者均通过，在 `sync-state.json` 记录 `public_verified: true`；若因组织新建包默认策略仍为 `private`/`internal`（GitHub REST API 不支持直接修改 package visibility），不静默吞掉，而是标记 `public_verified: false` 并打印明确的 GitHub Package Settings URL（`https://github.com/orgs/<owner>/packages/container/<pkg>/settings`）提示一次性切换为 Public。

### 4.3 阶段 2：子模块五分类分流与同步（`submodules.py`）
1. 通过 `git ls-tree -r --full-tree` 读取 `canonical/202605_resolute` 与 `<target_sha>` 两侧全部 gitlink（mode `160000`），并解析两侧 `.gitmodules` 的 `path -> url` 映射。
2. 仅处理两端路径交集中 `ours_sha != upstream_sha` 的子模块：按 `ours_url` 匹配 `github\.com[:/]canonical/` 识别 Canonical fork，上游 URL 取 `<target_sha>:.gitmodules` 对应项（精确处理 `src/dhcprelay -> sonic-dhcp-relay`、`platform/vpp -> sonic-platform-vpp`、`platform/broadcom/saibcm-modules -> saibcm-modules` 等路径与仓名差异）。
3. 复用 `--sbi-repo` 已初始化的子模块 gitdir（若缺失则 bare clone 到 `<workdir>/sub-cache/<safe_name>.git`），只读 fetch Canonical `202605_resolute` 与上游 `<upstream_sha>`。
4. 按决策树归入 5 类：

```mermaid
flowchart TD
    S["子模块路径"] --> Q0{"显式传入 --defork?"}
    Q0 -- "是" --> C4["defork_candidate: 不推送, 交主仓去分叉"]
    Q0 -- "否" --> Q1{"ours_sha == up_sha 或 up_sha 已是 ours_sha 祖先?"}
    Q1 -- "是" --> C1["跳过 / upstream_ancestor"]
    Q1 -- "否" --> Q2{"非 Canonical fork 或零私有提交?"}
    Q2 -- "是" --> C2["behind_ff: 仅记录 up_sha 待主仓前进"]
    Q2 -- "否" --> M["在 detached worktree 基于 canonical/202605_resolute 试合并 up_sha"]
    M --> Q3{"合并是否零冲突?"}
    Q3 -- "否" --> C5["conflict: 记录历史提交并走 4.1 叠栈原语"]
    Q3 -- "是" --> Q4{"git diff up_sha..HEAD 为空?"}
    Q4 -- "是" --> C4
    Q4 -- "否" --> C3["clean_merge: 直推 canonical/202605_resolute"]
```

| 分类 | 判定条件 | 机械动作（非 `--dry-run`） |
|---|---|---|
| `upstream_ancestor` | `merge-base --is-ancestor <up_sha> <ours_sha>` 成立 | 跳过 |
| `behind_ff` | 非 Canonical fork；或零私有提交（`ours_sha` 是 `up_sha` 祖先，如 `sonic-host-services`） | 不推子模块仓，记录 `new_sha = <up_sha>` 供主仓前进 gitlink |
| `clean_merge` | Canonical fork；基于远端 `canonical/<sub>:202605_resolute` 最新 HEAD（已含 `up_sha` 则复用）试合并零冲突且 `git diff <up_sha> HEAD` **非空** | 走 4.1 直合，直接推送 `canonical/<sub>:202605_resolute`（已包含则跳过 push），记录 `new_sha` |
| `defork_candidate` | ① 命令行显式传入 `--defork <path>`（例如 dry-run 审查后确认上游已覆盖依赖升级的 `src/sonic-gnmi`）；或 ② 合并零冲突但 `git diff <up_sha> HEAD` **为空** | **不推送、不建子模块 PR**；记录 `<up_sha>`、上游 URL 与原提交列表，交由主仓 `-review` 去分叉回上游 URL |
| `conflict` | Canonical fork；合并存在冲突且未被 `--defork` 选中（如 `sonic-mgmt-framework`、`sonic-sairedis`） | 记录 `cache_repo` 与 `prior_canonical_commits`（便于 `--dry-run` 预审去分叉），并走 4.1 叠栈原语（worktree 放 `<workdir>/sub-{raw,review}/<name>`） |

### 4.4 阶段 3：`sonic-mgmt` 同步（`sonic_mgmt.py`）
1. Fetch `--mgmt-repo` 的 Canonical 与上游 remote，确定 `target_mgmt_sha`（`--mgmt-sha` 或上游 `202605` HEAD）；若已是 `canonical/202605_resolute` 祖先则标记 `up_to_date` 跳过。
2. 否则在 `<workdir>/mgmt-{raw,review}` 合并：零冲突走 4.1 直合，推 `sync/<label>` 并直接开常规 PR（`→ 202605_resolute`）；有冲突走 4.1 叠栈原语。

### 4.5 阶段 4：主仓 `sonic-buildimage` 搭建（`superrepo.py`）
在 `<workdir>/sbi-raw` worktree（起点 `canonical/202605_resolute`）合并 `<target_sha>`（硬约束：绝不直推主仓 `202605_resolute`）：
- **`single` 模式**（全零冲突特例：主仓无冲突、且子模块无 `conflict` 与 `defork_candidate`）：走 4.1 直合并顺手把全部 `clean_merge`/`behind_ff` gitlink 更新为 `new_sha`，推 `sync/<label>` 开 **Draft** PR（仍标 Draft，便于核查静默适配与 `sonic-mgmt.ref`），`<workdir>/sbi-review` 指向该分支。
- **`stacked` 模式**（常规月度同步）：走 4.1 叠栈原语（worktree 为 `<workdir>/sbi-{raw,review}`），主仓 Draft Landing PR 正文除 `CAUTION` 提示外，自动填入同步范围（非合并提交数）、public GHCR 镜像引用及全量 Blocking Checklist（已直推零冲突子模块 SHA、冲突子模块 Draft PR 链接、去分叉候选、`sonic-mgmt` PR、`.github/testflinger/t0/config/sonic-mgmt.ref`、CI `resolute-build` 与 `/test-t0`）。

---

## 5. 静默适配扫描（`mirror_scan.py`）

针对「上游改动未触发 git 文本冲突，但 Resolute / rock / pebble 侧需要同步跟进」的历史高频回归，`start` 对 `old_merge_base..target_sha` 运行两层共 6 条规则扫描：

1. **规则映射层（跨文件对应关系，5 条规则）**：
   - **`trixie_to_resolute`**：任意路径（目录名**或文件名**）包含 `-trixie` 时，检查主仓 `canonical/202605_resolute` 是否存在对应 `-resolute` 文件或目录（覆盖 `sonic-slave-resolute/*`、`dockers/docker-*-resolute/*`、`rules/docker-*-resolute.{mk,dep}` 以及 `platform/template/docker-{syncd,gbsyncd}-resolute.mk`）。
   - **`docker_to_rock`**：扫描主仓 `canonical/202605_resolute` 中所有包含 `rockcraft.yaml` 的目录（同时覆盖 `dockers/*` 与 `platform/*/*`，如 `platform/broadcom/docker-syncd-brcm/rockcraft.yaml`）；目录内除 `rockcraft.yaml`、`pebble-layer.j2`、`*-layer.yaml` 外的任意上游变更均标出该 `rockcraft.yaml`（捕捉 `Dockerfile.j2` 新增依赖包或启动脚本新增工具依赖，如 `libyaml-cpp0.8`、`coreutils_mv-bin`）。
   - **`rules_to_rock`**：`rules/docker-<name>.{mk,dep}` 有上游变更且主仓存在同名 `docker-<name>` 的 `rockcraft.yaml` → 标出对应 `rockcraft.yaml`（捕捉规则层新增 deb 依赖或产物打包变动）。
   - **`supervisord_to_pebble_layer`**：上游修改 `supervisord.conf` / `supervisord.conf.j2` / `start.sh` / `critical_processes` 且同目录存在 `pebble-layer.j2` 或 `*-layer.yaml` → 标出对应 Pebble layer 配置（捕捉进程启动命令、参数或关键进程清单变化）。
   - **`supervisord_rs_to_pebble`**：`src/sonic-supervisord-utilities-rs/` 下非 `pebble_mode.rs` 文件有变更 → 标出 `src/sonic-supervisord-utilities-rs/src/pebble_mode.rs`。
2. **双边同改无冲突层（`both_touched_clean` 语义冲突预警）**：
   - 取 `diff(old_merge_base..canonical/202605_resolute)` 与 `diff(old_merge_base..target_sha)` 的文件路径交集，排除已在主仓 `conflicts` 中的路径及子模块 gitlink（如 `build_debian.sh`、`files/build_templates/sonic_debian_extension.j2`、`rules/*.mk` 等双边均有改动但 git 静默合并成功的路径）。

每条候选记录输出 `{upstream_path, target_path, rule, commits: ["<sha10> <subject>", ...]}`，写入 `sync-state.json` 并按规则分组渲染进 `handoff.md`。

---

## 6. 状态契约（`sync-state.json` 与 `handoff.md`）

每次写回 `sync-state.json` 均通过同目录临时文件 + `os.replace` 原子更新，确保中途报错不损坏状态：

```json
{
  "schema_version": 1,
  "label": "202605-202612",
  "dry_run": false,
  "created_at": "2026-12-15T05:00:00Z",
  "repos": {
    "sbi_repo": "/path/to/sonic-buildimage-resolute",
    "mgmt_repo": "/path/to/sonic-mgmt",
    "workdir": "/path/to/scratch/sync-202612",
    "upstream_branch": "202605",
    "resolute_branch": "202605_resolute"
  },
  "upstream": {
    "old_merge_base": "ba3fb8d5f5...",
    "target_sha": "b67580123d...",
    "non_merge_commits": 339
  },
  "archive": {
    "status": "archived",
    "oci_repo": "ghcr.io/canonical/sonic-vs-upstream",
    "oci_ref": "ghcr.io/canonical/sonic-vs-upstream:b67580123d8a",
    "build_id": "1300588",
    "build_number": "20261208.3",
    "sha256": "...",
    "size_bytes": 1234567890,
    "public_verified": true
  },
  "submodules": {
    "src/sonic-sairedis": {
      "category": "conflict",
      "canonical_repo": "canonical/sonic-sairedis",
      "upstream_url": "https://github.com/sonic-net/sonic-sairedis.git",
      "old_sha": "9b273b92e7...",
      "upstream_sha": "33b5a3026d...",
      "new_sha": null,
      "raw_branch": "sync/202605-202612-raw",
      "review_branch": "sync/202605-202612-review",
      "raw_pr_url": "https://github.com/canonical/sonic-sairedis/pull/3",
      "worktree_raw": ".../sub-raw/sonic-sairedis",
      "worktree_review": ".../sub-review/sonic-sairedis",
      "cache_repo": ".../sub-cache/src__sonic-sairedis.git",
      "prior_canonical_commits": ["1234567 build(resolute): ..."],
      "conflicts": [{"path": "pyext/py3/Makefile.am", "kind": "UU"}]
    }
  },
  "sonic_mgmt": {
    "status": "pr_opened",
    "old_sha": "...",
    "upstream_sha": "0423313b0...",
    "branch": "sync/202605-202612",
    "pr_url": "https://github.com/canonical/sonic-mgmt/pull/11",
    "worktree_raw": ".../mgmt-raw",
    "worktree_review": null
  },
  "superrepo": {
    "mode": "stacked",
    "raw_branch": "sync/202605-202612-raw",
    "review_branch": "sync/202605-202612-review",
    "raw_pr_url": "https://github.com/canonical/sonic-buildimage/pull/55",
    "worktree_raw": ".../sbi-raw",
    "worktree_review": ".../sbi-review",
    "conflicts": [{"path": "build_debian.sh", "kind": "UU"}]
  },
  "mirror_candidates": [
    {
      "upstream_path": "sonic-slave-trixie/Dockerfile.j2",
      "target_path": "sonic-slave-resolute/Dockerfile.j2",
      "rule": "trixie_to_resolute",
      "commits": ["abc1234567 Bump Go to 1.26"]
    }
  ]
}
```

`<workdir>/handoff.md` 在每次 `start` 和 `refresh` 后由 `sync-state.json` 自动重新渲染，包含：目标 SHA 与 public GHCR 归档信息、各子模块分类表格、待解冲突文件列表、去分叉候选、静默适配候选分组清单、以及下一步可直接执行的命令提示。

---

## 7. 幂等性与错误处理

- **全链路幂等重跑**：
  - public GHCR 归档：匿名 `oras manifest fetch` 已存在即跳过；
  - 零冲突子模块：检查 `canonical/<sub>:202605_resolute` 是否已包含 `<upstream_sha>`，是则直接复用；
  - `-raw` 分支与 PR：若远端已存在同名 `sync/<label>-raw` 分支（且父提交与当前一致）或 `gh pr list --head sync/<label>-raw --state open` 已存在 PR，则直接复用而非重复建 PR 或强推；若远端存在同名但父提交不一致的旧分支，明确报错提示更换 `--label`；
  - 本地 worktree：目录已存在且指向预期分支则复用，否则报错提示清理或换 `--workdir`。
- **局部失败处理**：任意子模块推送或 PR 创建失败时立即保存已完成步骤的 `sync-state.json`、打印精确失败命令与仓库名并以非零码退出，问题排除后原命令重跑自动续接。
- **凭证安全**：`gh auth token` 仅通过 stdin 传给 `oras login`（写入临时隔离的 `DOCKER_CONFIG` 目录并在 `finally` 中删除），绝不打印日志、绝不出现在进程参数列表或状态文件中。

---

## 8. AI Skill 作业流（`SKILL.md`）

`~/.claude/skills/sonic-upstream-sync/SKILL.md` 作为可选的 AI 接力层，面向「需要解冲突、判断是否去分叉或补 Resolute/rock 适配 PR」的场景：

1. **dry-run 预审与机械 `start`（或加载既有状态）**：
   - 若用户传入已执行过正式 `start` 的 `<workdir>`，直接读取 `sync-state.json` 与 `handoff.md` 并运行 `sync_upstream.py status --workdir <workdir>`，汇总待办；
   - 若尚未运行机械阶段（推荐流程）：
     1. 确认 `--sbi-repo`、`--mgmt-repo`、`--label` 等参数后，先执行 `sync_upstream.py start ... --dry-run`（零远端推送、零 PR、零 worktree 残留）；
     2. 逐个检查 `handoff.md` 中 `### Conflicting Submodules` 列出的 `prior_canonical_commits` 与 `<cache_repo>` 内的真实提交 diff，判断上游是否已实质覆盖我方改动从而可直接去分叉（不必为可去分叉子模块开 PR）；对非显然的去分叉向用户确认；
     3. 正式运行 `sync_upstream.py start ... --defork <path> ...`，跳过已确认去分叉子模块的推仓与建 PR。
2. **优先处理有冲突的子模块**：
   - 逐个进入 `<workdir>/sub-review/<name>`，阅读冲突上下文与 Resolute 侧既有提交历史，保留双方意图解冲突；
   - 跑该子模块最窄本地校验（语法/单测），提交 `sync: resolve <label> merge conflicts`，推送 `sync/<label>-review` 并开叠栈 PR（`sync/<label>-review` → `sync/<label>-raw`）。
3. **处理 `sonic-mgmt` 冲突（若有）**：
   - 在 `<workdir>/mgmt-review` 解冲突、跑受影响 pytest、推送 `sync/<label>-review` 并开叠栈 PR。
4. **处理主仓冲突、去分叉与 gitlink 更新**：
   - 在 `<workdir>/sbi-review` 逐条解 `superrepo.conflicts`，严格遵守 `AGENTS.md`（保留 Resolute pinned 依赖、`.gitmodules` 全 `https://` 且原地修改 section）；
   - 对每个 `defork_candidate` 核查历史提交确认上游确实已完整吸收功能改动后，在 `.gitmodules` 改回 `upstream_url` 并将 gitlink 更新为 `<upstream_sha>`；
   - 将所有 `clean_merge`、`behind_ff` 与已去分叉子模块的 gitlink 一并纳入第 1 笔 `sync: resolve merge conflicts and bump synced submodule gitlinks` 提交。
5. **逐项核查 `mirror_candidates`**：
   - 按 `handoff.md` 分组清单逐条检查 6 类规则（`trixie_to_resolute`、`docker_to_rock`、`rules_to_rock`、`supervisord_to_pebble_layer`、`supervisord_rs_to_pebble`、`both_touched_clean`）对应的上游 commit diff，判断 Resolute/rock/pebble 侧是否需要同步跟进；
   - 需要修改的按独立主题拆分提交（`build(resolute):` / `build(rock):` / `fix(rock):`），无需修改的在汇报中说明跳过理由。
6. **局部验证、开主仓 `-review` PR 并更新 Landing PR checklist**：
   - 对受影响组件运行最窄本地检查（如 `cargo test`、`pytest`、`bash -n`）并运行 `sync_upstream.py verify --workdir <workdir> --local-only`；
   - 推送主仓 `sync/<label>-review` 并开叠栈 PR（`sync/<label>-review` → `sync/<label>-raw`），正文按「Conflict Resolutions」「Resolute & Rock Mirror Fixes」「Local Verification」三段生成；
   - 通过 `gh pr view <url> --json body -q .body` + `gh pr edit <url> --body-file -` 更新主仓 Draft Landing PR 正文，补充新开的 `-review` PR 链接并勾选已完成项（`[x]`）。
7. **合后收口**：
   - 冲突子模块 PR 与 `sonic-mgmt` PR 合入后，再次调用 skill 执行 `sync_upstream.py refresh --workdir <workdir> --commit` + `sync_upstream.py verify --workdir <workdir>`，确认全绿后推送更新主仓 `-review` PR，并再次通过 `gh pr edit` 勾选 Landing PR 中已合入的依赖 PR、`refresh` 与 `verify` 条目。

---

## 9. 测试与验证方案

1. **单元测试（`scripts/tests/`）**：
   - `test_archive_upstream_vs.py`：覆盖 AzDO `official.vs` 构建查询、URL 派生、ORAS raw OCI 推送命令组装、可达 commit 选点（跳过不可达/过旧构建）、public GHCR 匿名已存在跳过、`oras` 缺失回退 `docker` 命令行组装、public 可见性核验（`public` 通过与非 `public` 告警）、以及非法 SHA/build-id 校验。
   - `test_mirror_scan.py`：覆盖全部 6 类规则（目录及文件名 `*-trixie -> *-resolute`、`dockers/*` 与 `platform/*/*` 下的 `rockcraft.yaml`、`rules/docker-*.{mk,dep} -> rockcraft.yaml`、`supervisord.conf*/start.sh/critical_processes -> pebble-layer.j2 / *-layer.yaml`、`sonic-supervisord-utilities-rs -> pebble_mode.rs` 以及双边同改无冲突交集，并确认排除冲突文件和 gitlink）。
   - `test_state_and_pr_body.py`：覆盖 `sync-state.json` 原子读写、`handoff.md` 渲染、主仓 Landing PR checklist 组装（含五类子模块与 `sonic-mgmt` 链接）。
2. **本地裸仓全链路集成测试（`test_sync_integration.py`）**：
   - 在 `tempfile.TemporaryDirectory` 内构建全套真实本地裸仓库（模拟 `sonic-net` 与 `canonical` 的主仓、`sonic-mgmt` 以及 5 个分别对应 `same`、`behind_ff`、`clean_merge`、`defork_candidate`、`conflict` 的子模块），并在临时 `PATH` 中注入记录调用参数的 mock `gh`：
     - 验证 `start --dry-run`：零远端引用变化、零 PR 创建、零分支/worktree 残留、五分类与静默适配清单准确、且冲突子模块包含 `prior_canonical_commits` 与 `cache_repo`；
     - 验证 `start` 完整执行：零冲突子模块已推上假 `canonical/<sub>:202605_resolute`；`defork_candidate` 未被盲推；冲突子模块与主仓 `-raw` 提交中文本保留冲突标记、`UD`/`DU` 冲突保留内容并记录类型、冲突 gitlink 保持 `ours`；`sonic-mgmt` 零冲突 PR 与主仓 Draft Landing PR 均按预期创建；
     - 验证 `start --defork <path>`：跳过被显式指定去分叉的冲突子模块推仓与建 PR，记录 `selected_by_flag: true` 并在 `handoff.md` 标明；
     - 验证全零冲突场景的 `single` 模式分支与 Draft PR 创建；
     - 验证二次重跑 `start` 幂等：零重复 push、零重复 `gh pr create`；
     - 模拟冲突子模块 PR 与 `sonic-mgmt` PR 合入假远端 `202605_resolute`、并在主仓 `-review` 解完冲突且手工去分叉 `defork_candidate` 后，验证 `refresh --commit` 准确更新冲突子模块 gitlink 与 `sonic-mgmt.ref`、同时不覆盖已被去分叉的子模块；
     - 验证 `verify`：在残留冲突标记、非 https URL、子模块未对齐时各返回 1 并指出具体原因，全部修正后返回 0。
3. **真实仓库只读冒烟验证**：
   - 对本机 `/home/sheldon-qi/sonic-buildimage-resolute` 与 `/home/sheldon-qi/sonic-mgmt` 运行 `sync_upstream.py start --dry-run`（含 `--defork` 验证），核对五分类、冲突子模块 `prior_canonical_commits` 与静默适配清单，确认与 12 月真实同步结果一致且零远端修改、零 worktree 残留。

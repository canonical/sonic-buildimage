# SONiC 202605 Upstream Monthly Sync and Image Archive Workflow Design

## 1. Background and Goals

The `202605_resolute` branch of `canonical/sonic-buildimage` tracks upstream `sonic-net/sonic-buildimage:202605` through monthly merge PRs, together with Canonical's forked submodules and `canonical/sonic-mgmt:202605_resolute`. Each sync also archives the matching upstream `sonic-vs.img.gz` image (built by Azure DevOps `official.vs`) to the public GHCR OCI repository `ghcr.io/canonical/sonic-vs-upstream` for pre-merge A/B comparison testing and retention beyond AzDO's artifact retention window.

Picking an upstream commit with a succeeded `official.vs` build, archiving `sonic-vs.img.gz`, pre-merging submodules, and scaffolding the `sync/202605-YYYYMM-raw` / `-review` stacked branches and PRs belong to one monthly sync pipeline and are needed when preparing `sync/` branches rather than after merging into `202605_resolute`.

```mermaid
flowchart TD
    A0["(Recommended) start --dry-run + AI inspects conflicting submodules to decide --defork"]
    A["sync_upstream.py start [--defork ...]: pick SHA / archive public GHCR / triage submodules / open -raw PRs / mirror scan"]
    B["Write sync-state.json + handoff.md + isolated worktrees"]
    C{"Conflicts, de-forks, or mirror fixes?"}
    D["AI Skill: resolve conflicts / de-fork / add Resolute and rock fixes / open -review PRs / update checklist"]
    E["Review and merge submodule and sonic-mgmt PRs"]
    F["sync_upstream.py refresh --commit + verify + AI updates checklist"]
    G["Review and merge super-repo -review -> -raw -> 202605_resolute"]

    A0 --> A --> B --> C
    C -- "Yes" --> D --> E
    C -- "No" --> E
    E --> F --> G
```

### Design Goals and Staged Rollout
1. **Clean split between mechanical automation and AI judgment**:
   - **Deterministic mechanical CLI** (zero AI, pure Python stdlib, unit- and integration-tested, idempotent): a single `start` command runs every mechanical step end-to-end — target selection, public GHCR archiving, submodule classification and direct push of clean merges, `-raw` Draft PR scaffolding for conflicting submodules / `sonic-mgmt` / super-repo, and silent Resolute/rock mirror scanning.
   - **Optional AI skill** (`/sonic-upstream-sync`): invoked only when conflict resolution, de-fork verification, or Resolute/rock mirror fixes are needed; resolves conflicts, authors scoped mirror-fix commits, runs narrow local checks, and opens `-review` stacked PRs.
2. **Phase B first, then Phase A graduation**:
   - **Phase B (initial)**: install locally under `~/.claude/skills/sonic-upstream-sync/` to battle-test across 1–2 real monthly syncs without churning `canonical/sonic-buildimage`.
   - **Phase A (repository graduation)**: keep the script layer free of personal paths and Claude-specific dependencies so `scripts/` can later be moved straight into `canonical/sonic-buildimage` at `scripts/upstream-sync/` via PR, with `SKILL.md` automatically preferring the in-repo scripts.
3. **Hard invariants (aligned with `AGENTS.md`)**:
   - All git operations run inside isolated worktrees under `--workdir`; the user's primary working trees are never modified.
   - Never push directly to super-repo `canonical/202605_resolute`; it advances strictly via reviewed PR merges.
   - Upstream updates enter `202605_resolute` and forked submodules strictly via **merge** (never rebase or force-push), preserving history and keeping older release gitlinks reachable.
   - All `.gitmodules` URLs stay `https://`, and existing sections are edited in place.

---

## 2. Directory Layout and Module Boundaries

Phase B installs under `~/.claude/skills/sonic-upstream-sync/`:

```text
~/.claude/skills/sonic-upstream-sync/
├── SKILL.md                       # Optional AI handoff playbook (reads sync-state.json + handoff.md)
└── scripts/
    ├── sync_upstream.py           # Unified CLI entrypoint (start / archive / status / refresh / verify)
    ├── archive_upstream_vs.py     # AzDO official.vs query, download verification, public GHCR raw OCI push
    ├── git_ops.py                 # git worktree / fetch / merge / raw-commit / push / gh PR helpers
    ├── submodules.py              # Submodule discovery, URL pairing, five-way merge triage, push/PR
    ├── sonic_mgmt.py              # canonical/sonic-mgmt:202605_resolute sync
    ├── superrepo.py               # Super-repo raw/review scaffolding and Landing PR checklist rendering
    ├── mirror_scan.py             # Upstream diff -> Resolute/rock silent-mirror candidate scanner
    ├── state.py                   # Atomic sync-state.json persistence and handoff.md renderer
    └── tests/
        ├── test_archive_upstream_vs.py
        ├── test_mirror_scan.py
        ├── test_state_and_pr_body.py
        └── test_sync_integration.py
```

### Module Responsibilities
| Module | Responsibility | External Dependencies |
|---|---|---|
| `archive_upstream_vs.py` | Query AzDO `official.vs` builds, select git-reachable target SHA, download & verify gzip/sha256, push raw OCI 1.1 artifact to public GHCR via ORAS, and verify public visibility | `urllib`, `curl`, `oras` (or `docker` fallback), `gh` |
| `git_ops.py` | Identify `canonical` / `sonic-net` remotes by URL (never by remote name), manage isolated worktrees, build verbatim `-raw` conflict commits, wrap idempotent `gh pr create`/`list`/`view` | `git`, `gh` |
| `submodules.py` | Parse gitlink trees and both `.gitmodules`, maintain bare object caches, run five-way merge triage, push clean forks directly or open `-raw` Draft PRs for conflicts | `git_ops.py` |
| `sonic_mgmt.py` | Sync `sonic-net/sonic-mgmt:202605` into `canonical/sonic-mgmt:202605_resolute` (direct PR if clean, `-raw` Draft PR if conflicting) | `git_ops.py` |
| `superrepo.py` | Merge in a clean worktree, build `-raw` commit (or single-branch commit when fully clean) using exact git index rules, render cross-repo Blocking Checklist into Draft Landing PR, create local `-review` worktree | `git_ops.py` |
| `mirror_scan.py` | Scan `old_merge_base..target_sha` for cross-file Resolute/rock mirror targets and both-touched clean-merge files | `git_ops.py` |
| `state.py` | Manage `schema_version: 1` atomic `sync-state.json` I/O and render `handoff.md` | Python stdlib |
| `sync_upstream.py` | Parse CLI arguments, run preflight checks, orchestrate `start`/`archive`/`status`/`refresh`/`verify` | All modules above |

### Phase B → Phase A Graduation Contract
- Every module in `scripts/` uses relative/sibling imports and explicit CLI arguments, with zero references to `~/.claude/`.
- `SKILL.md` resolves the CLI entrypoint by checking `<sbi-repo>/scripts/upstream-sync/sync_upstream.py` first and falling back to the skill-bundled `scripts/sync_upstream.py`. Graduating to Phase A requires only moving `scripts/` into the repository.

---

## 3. CLI Interface

All subcommands run via `python3 <scripts>/sync_upstream.py <subcommand> [options]`:

### `start` (One-Shot Mechanical Run)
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
- `--label`: defaults to `202605-YYYYMM` from the current UTC month (branches are named `sync/<label>-raw`, `sync/<label>-review`, or single-branch `sync/<label>`).
- `--sbi-repo`: defaults to `git rev-parse --show-toplevel` from the current working directory.
- `--mgmt-repo`: defaults to sibling `<sbi-repo-parent>/sonic-mgmt`; fails fast if not found and not explicitly provided so `sonic-mgmt` is never silently skipped.
- `--workdir`: defaults to `<sbi-repo-parent>/scratch/sync-<YYYYMM>` (re-running against an existing workdir resumes idempotently).
- `--git-protocol`: defaults to `ssh` for Canonical push URLs (`git@github.com:canonical/<repo>.git`) while keeping `.gitmodules` entries `https://`.
- `--defork SUBMODULE_PATH` (repeatable): skips remote push and PR creation for that submodule fork and records it as `defork_candidate` (`selected_by_flag: true`) so `.gitmodules` and its gitlink can be repointed back to upstream on the super-repo `-review` branch. Typically used after an initial `--dry-run` where the AI inspects conflicting submodules' commit history and diffs to identify forks whose delta upstream has already superseded (such as `src/sonic-gnmi`).
- `--dry-run`: runs preflight checks, target selection, anonymous public GHCR existence probe, all local trial merges, and silent-mirror scanning; writes the report and `sync-state.json` (`dry_run: true`). All trial merges execute in temporary detached worktrees cleaned up in `finally`, leaving **zero downloads, zero pushes, zero `gh pr create` calls, and zero leftover branches or worktrees**, while retaining `<workdir>/sub-cache/*.git` and conflicting submodules' `prior_canonical_commits` for AI de-fork review.

### `archive` (Standalone Archive / Re-archive)
```bash
sync_upstream.py archive \
  (--upstream-sha SHA | --workdir PATH) \
  [--build-id ID] \
  [--branch 202605] \
  [--oci-repo ghcr.io/canonical/sonic-vs-upstream] \
  [--force]
```
Runs `archive_upstream_vs.py` standalone to archive or force-repush a specific upstream commit to public GHCR and verify public readability.

### `status` (Cross-Repo Live Progress)
```bash
sync_upstream.py status --workdir PATH [--json]
```
Reads `<workdir>/sync-state.json` and queries `gh pr view` for every tracked PR (conflicting submodules, `sonic-mgmt`, super-repo `-raw` and `-review`) to print live merge/draft status and remaining blockers.

### `refresh` (Post-Merge Alignment of Gitlinks and `sonic-mgmt.ref`)
```bash
sync_upstream.py refresh --workdir PATH [--commit]
```
Run after conflicting submodule PRs and/or the `sonic-mgmt` PR merge into their respective `202605_resolute` branches:
1. Fetches `canonical/202605_resolute` for each conflicting submodule; when `<upstream_sha>` is now an ancestor and remote HEAD differs from the gitlink in `<workdir>/sbi-review`, updates the gitlink (if `.gitmodules` in `<workdir>/sbi-review` has already been intentionally de-forked back to `sonic-net/`, respects `.gitmodules` and does not overwrite it).
2. Fetches `canonical/sonic-mgmt:202605_resolute`; when `<mgmt_upstream_sha>` is now an ancestor and `.github/testflinger/t0/config/sonic-mgmt.ref` differs from remote HEAD, writes the new 40-char SHA (with trailing newline).
3. Reports updated items and any PRs still open; with `--commit`, creates the alignment commit when changes exist (e.g. `build(submodules): align synced gitlinks and sonic-mgmt.ref`).

### `verify` (Pre-Landing Readiness Gate)
```bash
sync_upstream.py verify --workdir PATH [--local-only]
```
Runs 5 checks against `<workdir>/sbi-review`:
1. Runs `scripts/submodule-ff-audit.sh <target_sha>` and directly audits every changed submodule gitlink's ancestry and remote `canonical/202605_resolute` reachability via `<workdir>/sub-cache` (avoiding uninitialized-submodule skips in fresh worktrees), requiring exit code 0 (with `--local-only`, submodules whose conflict PR is still open emit a warning instead of failing).
2. Scans files changed in `raw..HEAD` and the working tree for leftover git conflict markers (`^<<<<<<< `, `^=======$`, `^>>>>>>> `).
3. Verifies every `*.url` in `.gitmodules` starts with `https://`.
4. If `.github/testflinger/t0/config/sonic-mgmt.ref` exists, verifies it holds a valid 40-char SHA reachable on `canonical/sonic-mgmt:202605_resolute` that contains `<mgmt_upstream_sha>` (with `--local-only` while the `sonic-mgmt` PR is still open, warns instead of failing).
5. Queries `gh pr view` to confirm all conflicting submodule PRs and the `sonic-mgmt` PR are `MERGED` (skipped as a blocker under `--local-only`).

In default (full pre-landing) mode, exits 0 only when all 5 pass and exits 1 with remaining blockers otherwise; `--local-only` serves as the pre-PR local hygiene check before opening the super-repo `-review` PR.

---

## 4. End-to-End Mechanical Pipeline (`start`)

### 4.0 Preflight Checks
Validated up front before any remote write:
- `git` and `gh` available; `gh auth status` authenticated.
- Unless `--skip-archive` or `--dry-run`: `gh` token includes `write:packages`, and either native `oras` or `docker` is available.
- If `commit.gpgsign=true` and not `--dry-run`: runs a lightweight `gpg --sign` check (output discarded) so a locked GPG agent fails immediately rather than mid-run.
- Resolves Canonical and upstream remote names on both `--sbi-repo` and `--mgmt-repo` by matching remote URLs (`github.com[:/]canonical/` and `github.com[:/]sonic-net/`), never assuming remote names.

### 4.1 Shared Primitive: Direct Merge vs. Stacked `-raw` / `-review` PRs (`git_ops.py`)
Submodules, `sonic-mgmt`, and the super-repo share one merge and stacked-PR primitive (later subsections state only per-repo specifics):
- **Clean direct merge**: in an isolated worktree, runs `git merge --no-edit <up_sha>` from the target base and either pushes directly to `202605_resolute` or pushes `sync/<label>` to open a single-branch PR, depending on repo policy.
- **Conflicting stacked flow (`-raw` / `-review`)**: runs `git merge --no-commit --no-ff <up_sha>` and commits `sync/<label>-raw` using exact git index rules:
  1. Text conflicts (`UU`, `AA`, mode != `160000`): `git add -- <path>`, preserving `<<<<<<<` / `=======` / `>>>>>>>` markers verbatim;
  2. Gitlink conflicts (mode `160000`): keep stage 2 (`ours` SHA) via `git update-index --cacheinfo` so the `-review` diff shows every gitlink bump cleanly;
  3. Modify/Delete conflicts (`UD`, `DU`): stage the surviving content side into `-raw` and record `{path, kind}` in `sync-state.json` so no content disappears silently.
  Commits `WIP: raw merge of <upstream> (<sha10>) with conflict markers (DO NOT MERGE)`, pushes `sync/<label>-raw`, opens a **Draft** Landing PR (`sync/<label>-raw` → `202605_resolute`, with `> [!CAUTION]` banner), and creates a local `sync/<label>-review` worktree from `-raw` for the optional AI skill.

### 4.2 Stage 1: Upstream Target Selection and Public GHCR Archiving (`archive_upstream_vs.py`)
1. Runs `git fetch --no-tags` for Canonical `202605_resolute` and upstream `202605` in `--sbi-repo`; computes `old_merge_base = git merge-base <canonical_ref> <upstream_ref>`.
2. Resolves `target_sha`:
   - If `--upstream-sha` is supplied: verifies reachability on `<upstream_ref>`; unless `--skip-archive`, queries AzDO `official.vs` to confirm a succeeded build exists for that commit (overrideable via standalone `archive --build-id`).
   - Otherwise: queries `https://dev.azure.com/mssonic/build/_apis/build/builds?definitions=142&branchName=refs/heads/202605&resultFilter=succeeded&$top=200&api-version=7.1` and picks the newest build whose `sourceVersion` is:
     - present and reachable on local `<upstream_ref>` (protects against upstream rewrites or unfetched tips);
     - strictly ahead of `old_merge_base` (`old_merge_base` is an ancestor and `sourceVersion != old_merge_base`).
3. Archives to **public GHCR** (`ghcr.io/canonical/sonic-vs-upstream:<sha12>`, plus tag `build-<build_id>`):
   - **Anonymous consumption and public repository link**: every consumer (developer machines, Testflinger nodes, CI runners) must be able to run `oras pull ghcr.io/canonical/sonic-vs-upstream:<sha12>` anonymously without registry credentials. Therefore:
     - Every push attaches `--annotation org.opencontainers.image.source=https://github.com/canonical/sonic-buildimage` so GHCR links the package to the public repository `canonical/sonic-buildimage`;
     - Idempotency checks and `--dry-run` probe `<oci_repo>:<sha12>` using anonymous `oras manifest fetch` with no credentials.
   - **ORAS runner**: checks `shutil.which("oras")`; for both native `oras` and the container fallback, pushes create a `0700` ephemeral `DOCKER_CONFIG` directory via `tempfile.TemporaryDirectory()`, pipe `gh auth token` over stdin into `oras login ghcr.io -u <gh_user> --password-stdin`, and delete the directory in `finally` (credentials never touch argv, logs, `~/.docker`, or repo files). When `oras` is absent locally, falls back to `docker run --rm --init --user <uid>:<gid> -v <tmp_cfg>:/auth -e DOCKER_CONFIG=/auth -v <dl_dir>:/work -w /work ghcr.io/oras-project/oras:v1.2.2 ...`, preserving login state across invocations without leaving root-owned files.
   - Artifact payload and verification: downloads `sonic-vs.img.gz`, checks gzip magic `\x1f\x8b`, computes sha256 and byte length, pushes the raw OCI 1.1 artifact (`--artifact-type application/vnd.canonical.sonic-vs-upstream.v1`, single gzip blob layer plus OCI revision/title/description and AzDO `build_id`/`build_number`/`branch` annotations), applies the `build-<build_id>` tag, persists state, and removes the temporary archive file.
   - **Post-push public visibility verification**: after pushing, automatically checks:
     1. `gh api /orgs/<owner>/packages/container/<pkg> --jq .visibility` (falling back to `/users/<owner>/...` for personal namespaces) returns `"public"`;
     2. An anonymous `oras manifest fetch <oci_repo>:<sha12>` with empty credentials succeeds.
     - Records `public_verified: true` when both pass; if a newly created package defaults to `private`/`internal` under org policy (GitHub's REST API does not expose a visibility PATCH endpoint), records `public_verified: false` and prints the exact GitHub Package Settings URL (`https://github.com/orgs/<owner>/packages/container/<pkg>/settings`) to flip it to Public once.

### 4.3 Stage 2: Submodule Five-Way Triage and Sync (`submodules.py`)
1. Reads all gitlinks (mode `160000`) from `canonical/202605_resolute` and `<target_sha>` via `git ls-tree -r --full-tree`, plus `path -> url` maps from both `.gitmodules` blobs.
2. Evaluates shared paths where `ours_sha != upstream_sha`: identifies Canonical forks by matching `ours_url` against `github\.com[:/]canonical/` and looks up the upstream URL from `<target_sha>:.gitmodules` (handling path/repo-name mismatches such as `src/dhcprelay -> sonic-dhcp-relay`, `platform/vpp -> sonic-platform-vpp`, and `platform/broadcom/saibcm-modules -> saibcm-modules`).
3. Reuses the initialized submodule gitdir in `--sbi-repo` when present (otherwise bare-clones into `<workdir>/sub-cache/<safe_name>.git`) and fetches Canonical `202605_resolute` plus `<upstream_sha>`.
4. Classifies into 5 deterministic categories:

```mermaid
flowchart TD
    S["Submodule path"] --> Q0{"Explicitly passed via --defork?"}
    Q0 -- "Yes" --> C4["defork_candidate: do not push; de-fork in super-repo"]
    Q0 -- "No" --> Q1{"ours_sha == up_sha or up_sha is ancestor of ours_sha?"}
    Q1 -- "Yes" --> C1["skip / upstream_ancestor"]
    Q1 -- "No" --> Q2{"Not a Canonical fork or 0 Canonical commits?"}
    Q2 -- "Yes" --> C2["behind_ff: record up_sha for gitlink bump"]
    Q2 -- "No" --> M["Trial merge up_sha onto canonical/202605_resolute in detached worktree"]
    M --> Q3{"Zero merge conflicts?"}
    Q3 -- "No" --> C5["conflict: record prior commits and run 4.1 stacked primitive"]
    Q3 -- "Yes" --> Q4{"git diff up_sha..HEAD empty?"}
    Q4 -- "Yes" --> C4
    Q4 -- "No" --> C3["clean_merge: push directly to canonical/202605_resolute"]
```

| Category | Condition | Mechanical Action (non-`--dry-run`) |
|---|---|---|
| `upstream_ancestor` | `merge-base --is-ancestor <up_sha> <ours_sha>` | Skip |
| `behind_ff` | Not a Canonical fork, or 0 Canonical commits ahead (`ours_sha` is an ancestor of `up_sha`, e.g. `sonic-host-services`) | No submodule push; record `new_sha = <up_sha>` for super-repo gitlink fast-forward |
| `clean_merge` | Canonical fork; starts from latest remote `canonical/<sub>:202605_resolute` HEAD (reused if already containing `up_sha`), merges cleanly AND `git diff <up_sha> HEAD` is **non-empty** | Run 4.1 direct merge and push directly to `canonical/<sub>:202605_resolute` (skip push if already present); record `new_sha` |
| `defork_candidate` | (a) Explicitly passed via `--defork <path>` (e.g. `src/sonic-gnmi` after dry-run review confirms upstream superseded Canonical's delta); or (b) merges cleanly AND `git diff <up_sha> HEAD` is **empty** | Do **not** push or open a submodule PR; record `<up_sha>`, upstream URL, and prior Canonical commits for de-forking in super-repo `-review` |
| `conflict` | Canonical fork; merge produces conflicts and is not selected via `--defork` (e.g. `sonic-mgmt-framework`, `sonic-sairedis`) | Record `cache_repo` and `prior_canonical_commits` (for dry-run de-fork inspection) and run 4.1 stacked primitive (worktrees at `<workdir>/sub-{raw,review}/<name>`) |

### 4.4 Stage 3: `sonic-mgmt` Sync (`sonic_mgmt.py`)
1. Fetches Canonical and upstream remotes in `--mgmt-repo` and resolves `target_mgmt_sha` (`--mgmt-sha` or upstream `202605` HEAD); if already an ancestor of `canonical/202605_resolute`, marks `up_to_date` and skips.
2. Otherwise merges in `<workdir>/mgmt-{raw,review}`: zero conflict runs 4.1 direct merge, pushing `sync/<label>` and opening a regular PR (`→ 202605_resolute`); any conflict runs 4.1 stacked primitive.

### 4.5 Stage 4: Super-Repo `sonic-buildimage` Scaffolding (`superrepo.py`)
Merges `<target_sha>` inside `<workdir>/sbi-raw` from `canonical/202605_resolute` (hard rule: never push directly to super-repo `202605_resolute`):
- **`single` mode** (fully clean edge case: 0 super-repo conflicts and 0 `conflict`/`defork_candidate` submodules): runs 4.1 direct merge while bumping all `clean_merge`/`behind_ff` gitlinks to `new_sha`, pushes `sync/<label>`, opens a **Draft** PR (kept Draft for silent-mirror and `sonic-mgmt.ref` checks), and points `<workdir>/sbi-review` at `sync/<label>`.
- **`stacked` mode** (normal monthly sync): runs 4.1 stacked primitive (worktrees `<workdir>/sbi-{raw,review}`); the super-repo Draft Landing PR body adds the sync range summary (non-merge commit count), public GHCR archive ref, and full Blocking Checklist (clean-merged submodule SHAs, conflicting submodule Draft PR links, de-fork candidates, `sonic-mgmt` PR, `.github/testflinger/t0/config/sonic-mgmt.ref`, CI `resolute-build`, and `/test-t0`).

---

## 5. Silent-Mirror Scanner (`mirror_scan.py`)

To catch upstream updates that merge cleanly without textual conflicts yet require follow-up in Resolute, rock, or Pebble files, `start` runs a two-layer scan with 6 rules across `old_merge_base..target_sha`:

1. **Rule-based cross-file mirror layer (5 rules)**:
   - **`trixie_to_resolute`**: any changed path containing `-trixie` (directory **or filename**) where the matching `-resolute` file or directory exists in `canonical/202605_resolute` (covers `sonic-slave-resolute/*`, `dockers/docker-*-resolute/*`, `rules/docker-*-resolute.{mk,dep}`, and `platform/template/docker-{syncd,gbsyncd}-resolute.mk`).
   - **`docker_to_rock`**: indexes every directory owning a `rockcraft.yaml` in `canonical/202605_resolute` (both `dockers/*` and `platform/*/*`, e.g. `platform/broadcom/docker-syncd-brcm/rockcraft.yaml`); any changed path under that directory other than `rockcraft.yaml`, `pebble-layer.j2`, or `*-layer.yaml` flags its `rockcraft.yaml` (catches new runtime packages or script tools such as `libyaml-cpp0.8` and `coreutils_mv-bin`).
   - **`rules_to_rock`**: any changed `rules/docker-<name>.{mk,dep}` whose matching `docker-<name>` owns a `rockcraft.yaml` flags that `rockcraft.yaml` (catches newly added deb dependencies or staged build outputs).
   - **`supervisord_to_pebble_layer`**: any changed `supervisord.conf`, `supervisord.conf.j2`, `start.sh`, or `critical_processes` flags sibling `pebble-layer.j2` and `*-layer.yaml` files in the same directory (catches service command, argument, or critical-process changes).
   - **`supervisord_rs_to_pebble`**: any change under `src/sonic-supervisord-utilities-rs/` outside `pebble_mode.rs` flags `src/sonic-supervisord-utilities-rs/src/pebble_mode.rs`.
2. **Both-touched clean-merge layer (`both_touched_clean`)**:
   - Intersection of file paths changed in `old_merge_base..canonical/202605_resolute` and `old_merge_base..target_sha`, excluding super-repo `conflicts` and submodule gitlinks (flags files like `build_debian.sh`, `sonic_debian_extension.j2`, and `rules/*.mk` where git merged hunks cleanly but semantic conflicts may exist).

Each finding records `{upstream_path, target_path, rule, commits: ["<sha10> <subject>", ...]}` in `sync-state.json` and renders grouped checklists into `handoff.md`.

---

## 6. State Contract (`sync-state.json` and `handoff.md`)

Every update to `sync-state.json` writes a sibling temp file and calls `os.replace` so mid-run failures never corrupt persisted state:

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

`<workdir>/handoff.md` is regenerated from `sync-state.json` after every `start` and `refresh`, summarizing the target SHA and public GHCR archive ref, submodule classification table, conflict lists, de-fork candidates, grouped silent-mirror candidates, and exact follow-up commands.

---

## 7. Idempotency and Error Handling

- **Idempotent re-runs**:
  - Public GHCR archive: skipped when anonymous `oras manifest fetch` succeeds;
  - Clean submodules: skipped when remote `canonical/<sub>:202605_resolute` already contains `<upstream_sha>`;
  - `-raw` branches and PRs: reused when a matching remote branch (same parent commits) or open PR (`gh pr list --head <branch> --state open`) already exists; if a remote branch with the same name has mismatched parents, fails with a clear message suggesting a distinct `--label`;
  - Worktrees: reused if already checked out on the expected branch, otherwise errors cleanly without destroying local work.
- **Partial-failure recovery**: any push or PR failure persists completed progress into `sync-state.json`, prints the exact failing repo/command, and exits non-zero; re-running the same `start` command resumes cleanly from the next incomplete step.
- **Credential hygiene**: `gh auth token` is only passed over stdin into `oras login` using an ephemeral `DOCKER_CONFIG` directory removed in `finally`, never logged, passed on argv, or stored in state files.

---

## 8. AI Skill Playbook (`SKILL.md`)

`~/.claude/skills/sonic-upstream-sync/SKILL.md` provides the optional AI layer for conflict resolution, de-fork confirmation, and Resolute/rock follow-up fixes:

1. **Dry-run triage & mechanical `start` (or load existing context)**:
   - If given a `<workdir>` with an existing live `sync-state.json`, read `sync-state.json` and `handoff.md` and run `sync_upstream.py status --workdir <workdir>` to summarize remaining work.
   - If mechanical scaffolding has not run yet (recommended flow):
     1. Confirm `--sbi-repo`, `--mgmt-repo`, `--label`, etc., and run `sync_upstream.py start ... --dry-run` first (zero pushes, zero PRs, zero leftover worktrees).
     2. Inspect `prior_canonical_commits` and actual diffs inside `<cache_repo>` for every submodule under `### Conflicting Submodules` to decide whether upstream has already superseded Canonical's delta so the fork can be dropped instead of opening a submodule PR; confirm non-obvious de-forks with the user.
     3. Run the live `sync_upstream.py start ... --defork <path> ...` so confirmed de-forks skip remote push and PR creation.
2. **Resolve conflicting submodules first**: work inside each `<workdir>/sub-review/<name>`, inspect Resolute-side commits alongside upstream changes, resolve conflicts preserving both intents, run the narrowest local test/lint, commit `sync: resolve <label> merge conflicts`, push `sync/<label>-review`, and open a stacked PR (`sync/<label>-review` → `sync/<label>-raw`).
3. **Resolve `sonic-mgmt` conflicts (if any)**: resolve inside `<workdir>/mgmt-review`, run affected pytest targets, push `sync/<label>-review`, and open the stacked PR.
4. **Resolve super-repo conflicts, de-forks, and gitlink bumps**: work inside `<workdir>/sbi-review` following `AGENTS.md` (keep Resolute pins, keep `.gitmodules` URLs `https://`, edit sections in place); confirm each `defork_candidate` has zero remaining functional delta before repointing `.gitmodules` to `upstream_url` and bumping its gitlink to `<upstream_sha>`; stage all `clean_merge`, `behind_ff`, and de-forked gitlinks together into the first commit `sync: resolve merge conflicts and bump synced submodule gitlinks`.
5. **Audit `mirror_candidates`**: walk through all 6 rule groups (`trixie_to_resolute`, `docker_to_rock`, `rules_to_rock`, `supervisord_to_pebble_layer`, `supervisord_rs_to_pebble`, `both_touched_clean`) in `handoff.md`; author separate scoped commits (`build(resolute):`, `build(rock):`, `fix(rock):`) for required adaptations and explain why skipped items need no action.
6. **Verify, open super-repo `-review` PR & update Landing PR checklist**: run the narrowest local checks (`cargo test`, `pytest`, `bash -n`) plus `sync_upstream.py verify --workdir <workdir> --local-only`, push `sync/<label>-review`, open the stacked PR (`sync/<label>-review` → `sync/<label>-raw`) structured into Conflict Resolutions, Resolute & Rock Mirror Fixes, and Local Verification, and update the super-repo Draft Landing PR body (`gh pr view <url> --json body -q .body` + `gh pr edit <url> --body-file -`) to link the `-review` PRs and check off completed items (`[x]`).
7. **Post-merge wrap-up**: after submodule and `sonic-mgmt` PRs merge, invoke the skill again to run `sync_upstream.py refresh --workdir <workdir> --commit` and `sync_upstream.py verify --workdir <workdir>`, push the updated `-review` branch, and update the super-repo Draft Landing PR checklist via `gh pr edit` to check off merged dependency PRs, `refresh`, and `verify`.

---

## 9. Testing and Verification Strategy

1. **Unit tests (`scripts/tests/`)**:
   - `test_archive_upstream_vs.py`: covers AzDO `official.vs` build queries, artifact URL derivation, ORAS raw OCI push command construction, git-reachable build selection (skipping unreachable/stale builds), anonymous public GHCR already-archived skip, `docker` fallback command construction when `oras` is absent, public visibility verification (both `public` pass and non-`public` warning), and invalid SHA / build-id rejection.
   - `test_mirror_scan.py`: tests all 6 rules (directory and filename `*-trixie -> *-resolute`, `dockers/*` and `platform/*/*` `rockcraft.yaml`, `rules/docker-*.{mk,dep} -> rockcraft.yaml`, `supervisord.conf*/start.sh/critical_processes -> pebble-layer.j2 / *-layer.yaml`, `sonic-supervisord-utilities-rs -> pebble_mode.rs`, and the both-touched clean-merge intersection excluding conflicts and gitlinks).
   - `test_state_and_pr_body.py`: tests atomic `sync-state.json` I/O, `handoff.md` rendering, and Landing PR checklist generation across all five submodule categories plus `sonic-mgmt`.
2. **Local bare-repo integration tests (`test_sync_integration.py`)**:
   - Builds real local bare repositories inside `tempfile.TemporaryDirectory` simulating `sonic-net` and `canonical` for the super-repo, `sonic-mgmt`, and five submodules covering `same`, `behind_ff`, `clean_merge`, `defork_candidate`, and `conflict`, paired with a mock `gh` stub on `PATH`:
     - `start --dry-run`: asserts zero remote ref mutations, zero PR creations, zero leftover branches/worktrees, accurate five-way triage, expected `mirror_candidates`, and `prior_canonical_commits` + `cache_repo` on conflicting submodules;
     - `start`: asserts clean fork pushed to fake `canonical/<sub>:202605_resolute`, `defork_candidate` untouched remotely, `-raw` commits preserve text conflict markers, `UD`/`DU` content preserved and recorded, conflicting gitlinks kept at `ours`, `sonic-mgmt` PR and super-repo Draft Landing PR created with full checklist;
     - `start --defork <path>`: asserts explicitly de-forked conflicting submodule skips push and PR creation, records `selected_by_flag: true`, and renders accordingly in `handoff.md`;
     - `single` mode: asserts fully clean sync creates single `sync/<label>` branch and Draft PR;
     - Re-running `start`: asserts idempotency (zero duplicate pushes or PRs);
     - Post-merge `refresh --commit`: after merging conflicting submodule and `sonic-mgmt` PRs in the fake remotes and resolving/de-forking in `-review`, asserts gitlink and `sonic-mgmt.ref` updates while preserving the manual de-fork;
     - `verify`: asserts exit 1 on leftover conflict markers, non-https `.gitmodules`, or unmerged submodules, and exit 0 once resolved.
3. **Read-only live smoke test**:
   - Runs `sync_upstream.py start --dry-run` (including `--defork`) against the real local `/home/sheldon-qi/sonic-buildimage-resolute` and `/home/sheldon-qi/sonic-mgmt` repos to confirm five-way classification, conflicting submodule `prior_canonical_commits`, and silent-mirror output match the December 2026 sync with zero remote mutations and zero leftover worktrees.

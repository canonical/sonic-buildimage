# SONiC 202605 Upstream Monthly Sync and Image Archive Workflow Design

## 1. Background and Goals

The `202605_resolute` branch of `canonical/sonic-buildimage` tracks upstream `sonic-net/sonic-buildimage:202605` through monthly merge PRs, together with Canonical's forked submodules and `canonical/sonic-mgmt:202605_resolute`. Each sync also archives the matching upstream `sonic-vs.img.gz` image (built by Azure DevOps `official.vs`) to the public GHCR OCI repository `ghcr.io/canonical/sonic-vs-upstream` for pre-merge A/B comparison testing and retention beyond AzDO's artifact retention window.

Picking an upstream commit with a succeeded `official.vs` build, archiving `sonic-vs.img.gz`, pre-merging submodules, and scaffolding the `sync/202605-YYYYMM-raw` / `-review` stacked branches and PRs belong to one monthly sync pipeline and are needed when preparing `sync/` branches rather than after merging into `202605_resolute`.

```mermaid
flowchart TD
    A["sync_upstream.py start: pick SHA / archive public GHCR / triage submodules / open -raw PRs / mirror scan"]
    B["Write sync-state.json + handoff.md + isolated worktrees"]
    C{"Conflicts, de-forks, or mirror fixes?"}
    D["Optional AI Skill: resolve conflicts / confirm de-forks / add Resolute and rock fixes / open -review PRs"]
    E["Review and merge submodule and sonic-mgmt PRs"]
    F["sync_upstream.py refresh --commit + verify: align gitlinks and sonic-mgmt.ref"]
    G["Review and merge super-repo -review -> -raw -> 202605_resolute"]

    A --> B --> C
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
  [--skip-archive] \
  [--dry-run]
```
- `--label`: defaults to `202605-YYYYMM` from the current UTC month (branches are named `sync/<label>-raw`, `sync/<label>-review`, or single-branch `sync/<label>`).
- `--sbi-repo`: defaults to `git rev-parse --show-toplevel` from the current working directory.
- `--mgmt-repo`: defaults to sibling `<sbi-repo-parent>/sonic-mgmt`; fails fast if not found and not explicitly provided so `sonic-mgmt` is never silently skipped.
- `--workdir`: defaults to `<sbi-repo-parent>/scratch/sync-<YYYYMM>` (re-running against an existing workdir resumes idempotently).
- `--git-protocol`: defaults to `ssh` for Canonical push URLs (`git@github.com:canonical/<repo>.git`) while keeping `.gitmodules` entries `https://`.
- `--dry-run`: runs preflight checks, target selection, anonymous public GHCR existence probe, all local trial merges, and silent-mirror scanning; writes the report and `sync-state.json` (`dry_run: true`) with **zero downloads, zero pushes, and zero `gh pr create` calls**.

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
1. Runs `scripts/submodule-ff-audit.sh <target_sha>` (after refreshing submodule remotes) and requires exit code 0 (with `--local-only`, submodules whose conflict PR is still open emit a warning instead of failing).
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

### 4.1 Stage 1: Upstream Target Selection and Public GHCR Archiving (`archive_upstream_vs.py`)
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

### 4.2 Stage 2: Submodule Five-Way Triage and Sync (`submodules.py`)
1. Reads all gitlinks (mode `160000`) from `canonical/202605_resolute` and `<target_sha>` via `git ls-tree -r --full-tree`, plus `path -> url` maps from both `.gitmodules` blobs.
2. Evaluates every shared path where `ours_sha != upstream_sha`:
   - Canonical fork detection: `ours_url` matches `github\.com[:/]canonical/`.
   - Upstream URL lookup: taken from `<target_sha>:.gitmodules` for that path (cleanly handles path/repo-name mismatches such as `src/dhcprelay -> sonic-dhcp-relay`, `platform/vpp -> sonic-platform-vpp`, and `platform/broadcom/saibcm-modules -> saibcm-modules`).
3. Obtains a local bare git object store per submodule (reusing the initialized submodule gitdir in `--sbi-repo` if present, otherwise bare-cloning into `<workdir>/sub-cache/<safe_name>.git`) and fetches Canonical `202605_resolute` plus `<upstream_sha>` (falling back to fetching upstream `202605` / default refs).
4. Classifies into 5 deterministic categories:

```mermaid
flowchart TD
    S["Submodule ours_sha != up_sha"] --> Q1{"Is up_sha an ancestor of ours_sha?"}
    Q1 -- "Yes" --> C1["upstream_ancestor: skip"]
    Q1 -- "No" --> Q2{"Not a Canonical fork or 0 Canonical commits?"}
    Q2 -- "Yes" --> C2["behind_ff: record up_sha for gitlink bump"]
    Q2 -- "No" --> M["Trial merge up_sha onto canonical/202605_resolute in worktree"]
    M --> Q3{"Zero merge conflicts?"}
    Q3 -- "No" --> C5["conflict: push -raw + Draft PR + local -review"]
    Q3 -- "Yes" --> Q4{"git diff up_sha..HEAD empty?"}
    Q4 -- "Yes" --> C4["defork_candidate: do not push; hand to AI"]
    Q4 -- "No" --> C3["clean_merge: push directly to canonical/202605_resolute"]
```

| Category | Condition | Mechanical Action (non-`--dry-run`) |
|---|---|---|
| `upstream_ancestor` | `merge-base --is-ancestor <up_sha> <ours_sha>` | Skip |
| `behind_ff` | Not a Canonical fork, or `merge-base --is-ancestor <ours_sha> <up_sha>` with 0 Canonical commits ahead (e.g. `sonic-host-services`) | No submodule push; record `new_sha = <up_sha>` for super-repo gitlink fast-forward |
| `clean_merge` | Canonical fork; always starts from the latest remote `canonical/<sub>:202605_resolute` HEAD — if it already contains `<up_sha>` and `git diff <up_sha> HEAD` is non-empty, reuse it; else `git merge --no-edit <up_sha>` in `<workdir>/sub-work/<name>` succeeds cleanly AND `git diff <up_sha> HEAD` is **non-empty** | Push directly via `git push <canonical_push_url> HEAD:refs/heads/202605_resolute` (skip push if already present); record `new_sha = HEAD` |
| `defork_candidate` | Canonical fork; merge succeeds cleanly AND `git diff <up_sha> HEAD` is **empty** (upstream superseded all Canonical delta, e.g. `sonic-gnmi`) | Do **not** push to `canonical/<sub>:202605_resolute`; record candidate, prior Canonical commits, and `<up_sha>` for AI confirmation to de-fork `.gitmodules` back to upstream |
| `conflict` | Canonical fork; `git merge --no-commit --no-ff <up_sha>` produces conflicts (e.g. `sonic-mgmt-framework`, `sonic-sairedis`) | Commit verbatim conflict markers to `sync/<label>-raw` in `<workdir>/sub-raw/<name>`, push to `canonical/<repo>`, open **Draft** Landing PR (`sync/<label>-raw` → `202605_resolute`, with `CAUTION: Blocked by review PR`), and create local `<workdir>/sub-review/<name>` worktree on `sync/<label>-review` |

### 4.3 Stage 3: `sonic-mgmt` Sync (`sonic_mgmt.py`)
1. Fetches Canonical and upstream remotes in `--mgmt-repo` and resolves `target_mgmt_sha` (`--mgmt-sha` or upstream `202605` HEAD).
2. If `merge-base --is-ancestor <target_mgmt_sha> <canonical_202605_resolute>`: marks `status: "up_to_date"` and records current Canonical HEAD.
3. Otherwise attempts merge in `<workdir>/mgmt-raw`:
   - **Zero conflict**: commits `Merge sonic-net/sonic-mgmt 202605 (<sha9>) into 202605_resolute` on `sync/<label>`, pushes to `canonical/sonic-mgmt`, and opens a regular PR (`sync/<label>` → `202605_resolute`) ready for review.
   - **Conflict**: commits verbatim conflict markers on `sync/<label>-raw`, pushes, opens a **Draft** Landing PR (`sync/<label>-raw` → `202605_resolute`), and creates `<workdir>/mgmt-review` on `sync/<label>-review`.

### 4.4 Stage 4: Super-Repo `sonic-buildimage` Scaffolding (`superrepo.py`)
Creates a clean `<workdir>/sbi-raw` worktree at `canonical/202605_resolute` and runs `git merge --no-commit --no-ff <target_sha>`:

- **Mode selection**:
  - **`single` mode** (fully clean edge case): no unmerged entries in `git ls-files -u`, zero `conflict` submodules, and zero `defork_candidate` submodules. Stages all `clean_merge` and `behind_ff` gitlink bumps onto `sync/<label>`, commits, pushes, opens a **Draft** PR (`sync/<label>` → `202605_resolute`), and points `<workdir>/sbi-review` at `sync/<label>` so the AI skill can still review `mirror_candidates` and `sonic-mgmt.ref`.
  - **`stacked` mode** (normal monthly sync): builds `sync/<label>-raw` using exact git index rules:
    1. Inspects every unmerged entry from `git status --porcelain=v1 -z` and `git ls-files -u`:
       - **Text conflicts (`UU`, `AA`) with non-`160000` mode**: runs `git add -- <path>`, committing conflict markers (`<<<<<<<` / `=======` / `>>>>>>>`) verbatim.
       - **Gitlink conflicts (mode `160000`)**: restores stage 2 (`ours` SHA from `canonical/202605_resolute`) via `git update-index --cacheinfo 160000,<ours_sha>,<path>` so the `-review` PR diff clearly displays every gitlink bump from old to new.
       - **Modify/Delete conflicts (`UD`, `DU`)**: records the exact conflict kind (`UD` = modified by us / deleted upstream, `DU` = deleted by us / modified upstream) and stages the surviving content side into `-raw` (`git add -- <path>` if present on disk, else checks out the non-empty stage and stages it) so no content vanishes silently.
    2. Commits `WIP: raw merge of sonic-net/202605 (<sha10>) with conflict markers (DO NOT MERGE)` on `sync/<label>-raw` and pushes to `canonical/sonic-buildimage`.
    3. Opens a **Draft** Landing PR (`sync/<label>-raw` → `202605_resolute`) via `gh pr create --draft` populated with:
       - `> [!CAUTION]` banner blocking merge until the `-review` PR lands;
       - Sync scope summary (`old_merge_base..target_sha`, non-merge commit count);
       - Archived upstream image reference (`ghcr.io/canonical/sonic-vs-upstream:<sha12>` and AzDO build ID);
       - Pre-populated Blocking Checklist covering clean-merged submodule SHAs, conflicting submodule Draft PR links, de-fork candidates, `sonic-mgmt` PR link, `.github/testflinger/t0/config/sonic-mgmt.ref` update, CI `resolute-build`, and `/test-t0`.
    4. Creates local `<workdir>/sbi-review` worktree on `sync/<label>-review` branched from `sync/<label>-raw`.

---

## 5. Silent-Mirror Scanner (`mirror_scan.py`)

To catch upstream updates that merge cleanly without textual conflicts yet require follow-up in Resolute or rock files, `start` runs a two-layer scan across `old_merge_base..target_sha`:

1. **Rule-based cross-file mirror layer**:
   - **Trixie → Resolute pairs**: any changed path matching `(?P<prefix>.+)-trixie/(?P<rest>.+)` where `<prefix>-resolute/<rest>` or directory `<prefix>-resolute/` exists in `canonical/202605_resolute` (covers `sonic-slave-resolute`, `docker-base-resolute`, `docker-config-engine-resolute`, etc.).
   - **Docker → Rock pairs**: any changed path under `dockers/<name>/` (excluding `rockcraft.yaml` itself) where `dockers/<name>/rockcraft.yaml` exists in `canonical/202605_resolute` (catches new runtime packages or script tools such as `libyaml-cpp0.8` and `coreutils_mv-bin`).
   - **Supervisord-utilities-rs → Pebble listener**: any change under `src/sonic-supervisord-utilities-rs/` outside `pebble_mode.rs` flags `src/sonic-supervisord-utilities-rs/src/pebble_mode.rs`.
2. **Both-touched clean-merge layer**:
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

1. **Load context**: if given a `<workdir>`, read `sync-state.json` and `handoff.md` and run `sync_upstream.py status --workdir <workdir>`; if mechanical scaffolding has not run yet, confirm arguments (or invoke `sync_upstream.py start`) and summarize remaining work.
2. **Resolve conflicting submodules first**: work inside each `<workdir>/sub-review/<name>`, inspect Resolute-side commits alongside upstream changes, resolve conflicts preserving both intents, run the narrowest local test/lint, commit `sync: resolve <label> merge conflicts`, push `sync/<label>-review`, and open a stacked PR (`sync/<label>-review` → `sync/<label>-raw`).
3. **Resolve `sonic-mgmt` conflicts (if any)**: resolve inside `<workdir>/mgmt-review`, run affected pytest targets, push `sync/<label>-review`, and open the stacked PR.
4. **Resolve super-repo conflicts, de-forks, and gitlink bumps**: work inside `<workdir>/sbi-review` following `AGENTS.md` (keep Resolute pins, keep `.gitmodules` URLs `https://`, edit sections in place); inspect each `defork_candidate`'s commit history to confirm zero remaining functional delta before repointing `.gitmodules` to `upstream_url` and bumping its gitlink to `<upstream_sha>`; stage all `clean_merge`, `behind_ff`, and de-forked gitlinks together into the first commit `sync: resolve merge conflicts and bump synced submodule gitlinks`.
5. **Audit `mirror_candidates`**: inspect upstream diffs for each candidate in `handoff.md`; author separate scoped commits (`build(resolute):`, `build(rock):`, `fix(rock):`) for required adaptations and explain why skipped items need no action.
6. **Verify and open super-repo `-review` PR**: run the narrowest local checks (`cargo test`, `pytest`, `bash -n`) plus `sync_upstream.py verify --workdir <workdir> --local-only`, push `sync/<label>-review`, and open the stacked PR (`sync/<label>-review` → `sync/<label>-raw`) structured into Conflict Resolutions, Resolute & Rock Mirror Fixes, and Local Verification.
7. **Post-merge wrap-up**: after submodule and `sonic-mgmt` PRs merge, invoke the skill again to run `sync_upstream.py refresh --workdir <workdir> --commit` and `sync_upstream.py verify --workdir <workdir>`, then push the updated `-review` branch.

---

## 9. Testing and Verification Strategy

1. **Unit tests (`scripts/tests/`)**:
   - `test_archive_upstream_vs.py`: covers AzDO `official.vs` build queries, artifact URL derivation, ORAS raw OCI push command construction, git-reachable build selection (skipping unreachable/stale builds), anonymous public GHCR already-archived skip, `docker` fallback command construction when `oras` is absent, public visibility verification (both `public` pass and non-`public` warning), and invalid SHA / build-id rejection.
   - `test_mirror_scan.py`: tests `*-trixie -> *-resolute`, `dockers/<dir> -> rockcraft.yaml`, `sonic-supervisord-utilities-rs -> pebble_mode.rs`, and the both-touched clean-merge intersection (verifying conflicts and gitlinks are excluded).
   - `test_state_and_pr_body.py`: tests atomic `sync-state.json` I/O, `handoff.md` rendering, and Landing PR checklist generation across all five submodule categories plus `sonic-mgmt`.
2. **Local bare-repo integration tests (`test_sync_integration.py`)**:
   - Builds real local bare repositories inside `tempfile.TemporaryDirectory` simulating `sonic-net` and `canonical` for the super-repo, `sonic-mgmt`, and five submodules covering `same`, `behind_ff`, `clean_merge`, `defork_candidate`, and `conflict`, paired with mock `gh` and `oras` stubs on `PATH`:
     - `start --dry-run`: asserts zero remote ref mutations, zero PR creations, accurate five-way triage, and expected `mirror_candidates`;
     - `start`: asserts clean fork pushed to fake `canonical/<sub>:202605_resolute`, `defork_candidate` untouched remotely, `-raw` commits preserve text conflict markers, `UD`/`DU` content preserved and recorded, conflicting gitlinks kept at `ours`, `sonic-mgmt` PR and super-repo Draft Landing PR created with full checklist;
     - Re-running `start`: asserts idempotency (zero duplicate pushes or PRs);
     - Post-merge `refresh --commit`: after merging conflicting submodule and `sonic-mgmt` PRs in the fake remotes and resolving/de-forking in `-review`, asserts gitlink and `sonic-mgmt.ref` updates while preserving the manual de-fork;
     - `verify`: asserts exit 1 on leftover conflict markers, non-https `.gitmodules`, or unmerged submodules, and exit 0 once resolved.
3. **Read-only live smoke test**:
   - After unit and integration suites pass, run `sync_upstream.py start --dry-run` against the real local `/home/sheldon-qi/sonic-buildimage-resolute` and `/home/sheldon-qi/sonic-mgmt` repos (against `b67580123d8af1b24b1ea4bf7fa5a464104316e2` or latest `202605`) to confirm classification and silent-mirror output match the December 2026 sync without mutating any remote state.

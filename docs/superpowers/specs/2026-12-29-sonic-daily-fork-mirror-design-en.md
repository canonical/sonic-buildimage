# Daily SONiC mirrors and preservation of legacy branches

[中文](2026-12-29-sonic-daily-fork-mirror-design-zh.md)

## Goal and scope

Mirror `master`, `main` and valid `YYYYMM` branches from 2020 onward under their original names in Canonical repositories. Mirror tips must match the selected upstream snapshot by commit SHA. Daily mirroring does not integrate Ubuntu product branches, update product gitlinks or replace [monthly integration](2026-12-15-sonic-upstream-sync-workflow-design-en.md).

## Decision: preserve legacy Ubuntu history

For the identified branches with Ubuntu-specific commits, retain the original tip under the original name plus `_noble`. The name does not depend on the presence of any other branch in that repository.

| Original branch | Preservation branch | Repositories in the 2026-12-29 local snapshot |
|---|---|---:|
| `202405` | `202405_noble` | 7 |
| `master` | `master_noble` | 3 |

`sonic-mgmt-framework`, `sonic-swss` and `sonic-utilities` need both histories. `sonic-mgmt-common`, `sonic-sairedis`, `sonic-snmpagent` and `sonic-swss-common` also need their `202405` tips preserved. All seven `202405` tips match the corresponding gitlinks in the local `sonic-buildimage:202405_noble@3b003c365d` snapshot. The separate `sonic-mgmt` repository was not included.

This one-to-one mapping identifies the original branch, keeps `202405_noble` available for its own history and remains stable if a release branch appears later. The suffix identifies preserved history, not a claim that every commit targets Noble. Neither preservation name matches the daily mirror selection.

## Decision: configure GitHub Actions separately

Configure Actions once as a repository administration task, not as part of daily mirroring. Leave upstream workflow files unchanged to preserve commit SHAs. Disable workflows by repository and workflow ID only if they ran or queued during the initial mirror push. Leave skipped-only workflows and repository-wide Actions settings untouched. Record the original states and verify the changes by reading them back. To roll back, re-enable only previously active IDs disabled by this operation.

Disabling a workflow applies to all branches and events in the repository, including product PR checks using the same workflow. New or renamed upstream workflows may have new IDs and need separate review. Future pushes can still trigger Actions.

## Operational constraints and acceptance criteria

1. Before one-time realignment, read both the original and preservation refs from the remote. Reuse an existing preservation ref only if it points to the same SHA. Stop without overwriting if it differs or the original tip has changed.
2. Before realignment, read back the remote preservation ref, verify the exact original SHA and confirm that legacy product gitlinks remain fetchable. Rewriting any original branch requires independent review and explicit authorization.
3. Routine jobs may only create missing mirrors or fast-forward existing ones. Preserve and report target-ahead, diverged and target-only branches. Never automatically force-push, merge or delete branches.
4. The local tool supports manual use and a systemd user timer. Manual `sync` defaults to an offline preview. `--apply` requires explicit repository selection and uses the local SSH identity to push source commits only to same-named `canonical` branches. Recheck both sides before pushing and require the receiver to advertise the expected old SHA or absence. Unlike one-time realignment, routine updates use ordinary Git pushes only. Each repository is updated atomically and the result recorded after readback. There is no cross-repository transaction.
5. Skip creations and updates involving GitHub Actions workflow files unless `--include-workflows` is explicit. Even unchanged workflows may run on push. Team credentials and subtree sync are outside this phase.
6. Install a local systemd user oneshot service and a daily timer. The timer fires at midnight Beijing time (`Asia/Shanghai`) with one catch-up run after a missed activation. The service runs `sync --refresh --apply` with the superproject and 15 submodules listed explicitly to prevent configuration additions from widening the write scope. Exclude the separate shallow `sonic-mgmt` clone and omit `--include-workflows`. On a nonzero exit, review the journal and check remote tips. Installing the files does not authorize enabling scheduled pushes. Running without a login also involves the account-wide linger setting.

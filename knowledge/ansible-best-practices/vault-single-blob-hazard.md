---
okf_version: "0.2"
---

# Vault Single-Blob Hazard

An Ansible vault file encrypted as a single blob cannot be git-merged. When
two lineages of the vault diverge — different keys added in each — any
checkout of one lineage silently drops the other's keys. There is no merge
conflict, no warning, no error. The keys simply vanish, and every playbook
referencing them starts rendering empty strings.

## The incident pattern

1. Vault edited from a stale worktree or checkout (behind `master`)
2. Commit carries the old blob with new keys added — other streams' keys lost
3. Recovery requires union-merge: decrypt both lineages, merge the YAML key
   sets, re-encrypt. All 188 keys were recoverable only because both lineages
   were still in git history.

Compounding failure: the vault commit can sweep unrelated staged worktree
content into itself. A rotation commit reverted the OpenWrt segmentation
config (IoT/guest SSIDs, WPA3+FT, persistent logging) to a stale lineage
because foreign staged changes rode along.


## Pre-edit lineage refresh contract

Before any user-facing vault edit, refresh the vault blob from canonical
`master`/`main` without overwriting local work:

1. Fetch `origin` and identify the remote HEAD branch.
2. If the vault file has uncommitted changes, stop. Do not overwrite them.
3. Compare the vault blob at `HEAD`, at the merge base with the canonical
   branch, and at the canonical branch.
4. If the local vault blob differs from the merge-base blob, stop. The local
   lineage may contain keys that exist nowhere else; decrypt both lineages and
   union-merge the YAML keys.
5. Only when the local vault blob is unchanged since the merge base, copy the
   canonical branch's vault blob into the working tree and then hand the user
   the containerized `ansible-vault edit` command.

This is file-scoped refresh, not a blanket reset of the working tree. Unrelated
local commits must not be disturbed, and dirty or divergent vault content must
never be discarded to make the check pass.

## Countermeasures

- **Staleness check in the vault-edit script**: compare the vault blob hash
  against `origin/master` before opening the editor; hard-warn and require
  confirmation when behind; refuse non-interactively. Never overwrite a dirty
  or locally divergent vault blob to force the check — preserve it and
  union-merge plaintext keys instead.
- **Commit only the vault file explicitly** — never bare `git commit` in a
  worktree that may hold foreign staged content. `git commit <path>` or
  verify `git status` is otherwise clean first.
- **Lineage verification before merging vault PRs**: decrypt and count keys;
  compare marker groups against the known union counts. A vault PR that
  *reduces* key count is a clobber until proven otherwise.
- **Verify against live state after deploy**: hash-compare deployed secret
  values on hosts against vault values — never print the secret; compare
  hashes or byte lengths only.

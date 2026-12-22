---
type: Practice
title: Ansible Vault Distribution
description: Use Ansible vault variables for secure distribution at runtime, plus the generated-secret handoff protocol — exact key name, complete generation command, vault path, safe main/master refresh, and containerized user edit.
tags: [ansible, vault, variables, distribution, runtime, security]
date:
  created: "2026-07-18"
  knowledge-basis: "2026-12-22"
  last-used: "2026-12-22"
sources:
  - id: adr-20260624001-hybrid-sensitive-information-storage
    resource: shared/active/08-docs/adr/adr-20260624001-hybrid-sensitive-information-storage.md
    title: 'infrahub'
  - id: vault-password-and-agent-workflow-sections
    resource: Infrahub AGENTS.md
    title: 'vault password and agent workflow sections'
  - id: user-generated-secret-handoff-requirement
    resource: conversation:2026-12-21-generated-secret-vault-handoff
    title: 'user-generated secret vault handoff requirements'
---

# Ansible Vault Distribution

## Failure Mode

Hardcoding secrets in service configurations prevents secure distribution.
Without vault variable references, secret rotation requires editing multiple
files. Missing vault password management breaks deployment.

## Practice

Use **Ansible vault variables** for secure distribution at runtime.

### Reference Pattern

```yaml
# In client-specific host_vars or inventory
proxy_authelia_postgres_password: "{{ vault_authelia_postgres_password }}"
proxy_authelia_redis_password: "{{ vault_authelia_redis_password }}"
proxy_authelia_jwt_secret: "{{ vault_authelia_jwt_secret }}"
```

### Benefits

- Single definition in vault
- Multiple references across services
- Ansible handles secure distribution
- Easy rotation (update vault, redeploy)

### Vault Password Management

- Vault password file at `~/.ansible/vault_password`
- Used for all vault operations:
  ```bash
  ansible-playbook -i inventory.yml playbook.yml \
    --vault-password-file ~/.ansible/vault_password
  ```

### Agent Workflow for New Secrets

First classify the credential:

- **Third-party-issued** (Cloudflare, GitHub, provider consoles): give the
  service-specific retrieval or creation instructions. Never generate a local
  substitute for a credential the service must issue.
- **Locally generated** (passwords, symmetric keys, internal tokens): use the
  generated-secret handoff below.

#### Generated-Secret Handoff Protocol

When a password/key must be generated locally, the agent must **not** print the
secret value and must **not** edit the vault directly. Before asking the user to
edit the vault, always provide:

1. **Key name** — the exact vault variable, for example
   `vault_<service>_<secret_name>`.
2. **Complete generation command** — fully copyable, with the required prefix,
   length, alphabet, encoding, and output format. Examples:
   ```bash
   # 256-bit hex secret, no prefix
   openssl rand -hex 32

   # 256-bit hex secret with a required service prefix
   printf 'svc_%s\n' "$(openssl rand -hex 32)"

   # 384-bit base64 encryption key, when base64 is required
   openssl rand -base64 48
   ```
3. **Vault path** — the expanded absolute host path of the vault file. Resolve
   `$HOME` at runtime; do not write operator-specific absolute paths into
   reusable documentation.
4. **Lineage refresh confirmation** — proof that the vault blob was refreshed
   from canonical `main`/`master` before the edit, without overwriting dirty or
   divergent local changes.
5. **Vault edit command** — the full containerized interactive edit command,
   with the vault directory mounted (not only the file).
6. **YAML insertion line** — a line template such as
   `vault_<service>_<secret_name>: "<paste generated value here>"`. The user
   generates and pastes the value locally; the agent never transmits it.

#### Safe Vault Refresh Before Handoff

Run this preflight as a script from the vault repository before asking the user
to edit; its `exit` statuses intentionally terminate the preflight. In real use,
substitute the concrete repository and repo-relative vault path. The substituted
command given to the user must be complete and copyable.

```bash
vault_repo="<absolute-path-to-vault-repo>"
vault_path="<repo-relative-vault-path>"

git -C "$vault_repo" fetch origin
default_branch=$(git -C "$vault_repo" remote show origin |
  sed -n 's/.*HEAD branch: //p')

if [ -z "$default_branch" ]; then
  echo "STOP: could not identify origin HEAD branch." >&2
  exit 2
fi

if [ -n "$(git -C "$vault_repo" status --porcelain -- "$vault_path")" ]; then
  echo "STOP: vault has uncommitted changes; do not overwrite them." >&2
  echo "Commit the vault-only change or reconcile the plaintext key union first." >&2
  exit 2
fi

base=$(git -C "$vault_repo" merge-base HEAD "origin/$default_branch")
blob() {
  git -C "$vault_repo" rev-parse -q --verify "$1:$vault_path" 2>/dev/null || true
}
local_blob=$(blob HEAD)
base_blob=$(blob "$base")
remote_blob=$(blob "origin/$default_branch")

if [ "$local_blob" != "$base_blob" ]; then
  echo "STOP: local vault lineage diverged; do not overwrite it." >&2
  echo "Decrypt both lineages and union-merge the YAML keys before editing." >&2
  exit 3
fi

if [ -z "$remote_blob" ]; then
  echo "STOP: vault file is absent on origin/$default_branch; not overwriting local copy." >&2
  exit 4
fi

if [ "$local_blob" != "$remote_blob" ]; then
  vault_dir=$(dirname "$vault_repo/$vault_path")
  if ! tmp_vault=$(mktemp "$vault_dir/.vault-refresh.XXXXXX"); then
    echo "STOP: could not create a temporary vault file; local copy left unchanged." >&2
    exit 4
  fi
  if ! git -C "$vault_repo" show "origin/$default_branch:$vault_path" \
    > "$tmp_vault"; then
    rm -f "$tmp_vault"
    echo "STOP: could not read canonical vault blob; local copy left unchanged." >&2
    exit 4
  fi
  mv "$tmp_vault" "$vault_repo/$vault_path"
fi
```

The blob comparisons are deliberately file-scoped. Unrelated local commits do
not block refresh when the vault blob itself is unchanged since the merge base.
A dirty or locally changed vault blob does block refresh because encrypted vault
files cannot be merged safely as blobs.

#### Vault Edit Handoff

After the refresh preflight passes, give the user a concrete command in this
form, with every path expanded:

```bash
docker run --rm -it \
  -v "$HOME/.ansible/vault_password:/vault_password:ro" \
  -v "<expanded-absolute-vault-directory>:/vault-dir" \
  -e EDITOR=vi \
  alpine/ansible:latest \
  ansible-vault edit "/vault-dir/<vault-file-name>" \
    --vault-password-file /vault_password
```

Mount the directory, not only the file. `ansible-vault edit` writes a temporary
file and atomically replaces the original; file bind mounts can make that
replace fail inside Docker.

**Never** run `ansible-vault edit` directly from the agent shell (no interactive
TTY). **Never** decrypt → edit → re-encrypt manually. **Never** overwrite a
dirty or divergent vault blob merely to make the refresh pass.

## Related Concepts

- [Hybrid Vault Storage](hybrid-vault-storage.md) — Where vault files live
- [Vault Troubleshooting](vault-troubleshooting.md) — Recovery from vault issues



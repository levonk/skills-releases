---
type: Practice
title: Varlock Agent-Safe Secrets
description: Use varlock's sensitivity decorators, local encryption, secret-manager plugins, redaction, and agent-safe CLI modes to keep environment-variable secrets out of plaintext files, logs, terminals, and AI-agent transcripts.
tags: [secrets, varlock, environment-variables, ai-safety, redaction, encryption, egress-security]
date:
  created: "2026-12-15"
  knowledge-basis: "2026-12-15"
  last-used: "2026-12-15"
sources:
  - id: varlock-secrets-guide
    resource: "https://varlock.dev/guides/secrets/"
    title: "Secrets management — official varlock guide"
  - id: varlock-cli-load-and-run
    resource: "https://varlock.dev/reference/cli/load-and-run/"
    title: "varlock load and run — official CLI reference"
  - id: varlock-upstream-agent-skill
    resource: "https://github.com/dmno-dev/varlock/blob/main/skills/varlock/SKILL.md"
    title: "Upstream varlock agent skill"
---

# Varlock Agent-Safe Secrets

## Threat Model

Plaintext `.env` files expose secrets to accidental commits, shell history,
editor indexing, CI logs, malicious dependencies, and AI agents. Once an agent
reads a raw `.env` file, the value can persist in transcripts, caches, prompts,
or tool output. Traditional dotenv gives no way to distinguish public
configuration from credentials and no reliable mechanism to keep values out of
agent-visible output.

## Practice

Use varlock as the secrets-aware boundary around environment variables. Declare
sensitivity explicitly in `.env.schema` and use varlock's protected resolution
paths instead of raw file reads.

### Canonical controls

1. **Declare sensitivity** — mark credentials with `@sensitive`; use
   `@defaultSensitive` deliberately rather than inheriting accidental exposure.
2. **Keep secrets out of plaintext** — use secret-manager plugins (`op()`,
   AWS, Vault, Infisical, Bitwarden, Azure, Google, and other official plugins)
   or local encrypted `varlock(local:...)` values in gitignored `.env.local`
   files. Device-tied encrypted payloads are not meant to be shared or
   committed. Do not store plaintext secrets in committed files.
3. **Use redacted inspection** — use `varlock load --agent` when an agent needs
   to inspect configuration. Do not use `--format env` or `--format shell` in
   logged contexts when secrets may be present.
4. **Run through the proxy boundary** — use `varlock run -- <cmd>` so injected
   config is validated and piped/redirected output can be redacted.
5. **Reveal narrowly** — when a human must inspect one local value, use
   `varlock reveal VAR_NAME`; never dump a whole env file.
6. **Scan before commit** — use `varlock scan` where available plus the normal
   secret-scanning hooks (`scan_secrets`, git-secrets, gitleaks) as layered
   defenses.

### Agent operating contract

AI agents:

- **MAY** read and edit committed `.env.schema` files.
- **MUST NOT** read `.env`, `.env.local`, or other gitignored env files.
- **MUST NOT** invent, paste, or ask users to paste secret values into the
  transcript.
- **MUST NOT** print raw `process.env` or all environment variables.
- **MUST** use `varlock load --agent` for inspection when varlock is present.
- **MUST** use `varlock run -- <cmd>` or the project's framework integration
  for execution.
- **SHOULD** install and follow the upstream `dmno-dev/varlock` skill for
  detailed env-spec and CLI guidance rather than duplicating it locally.

If a task appears impossible without reading a secret, stop and ask the human
to configure the value locally. Do not work around the boundary.

### Relationship to vault and infrastructure secrets

Varlock does not replace Ansible Vault, cloud secret managers, or platform
secret stores. It is the application/developer-facing environment contract.
Infrastructure secrets may remain in Ansible Vault or centralized vaults, while
application config references or receives those values through varlock schema
and provider plugins. Use the existing hybrid-vault and Ansible distribution
practices for infrastructure ownership and rotation; use varlock to prevent
plaintext runtime env files and agent exposure.

### Ignore-file contract

`.env` and `.env.*` remain ignored because they may contain local or secret
values. `.env.schema` is the deliberate exception: it is committed and must be
negated after broad `.env.*` ignore rules:

```gitignore
.env
.env.*
!.env.schema
```

Legacy `!.env.example` / `!.env.template` exceptions may remain for old
projects, but new projects document and validate variables in `.env.schema`
instead.

## Anti-Patterns

- `cat .env` or `cat .env.local` in an agent transcript.
- Copying `.env` content into CI logs, bug reports, or prompts.
- Using `.env.example` as a substitute for schema validation.
- Marking everything sensitive without considering redaction collisions, or
  marking nothing sensitive because the file is gitignored.
- Committing plaintext secrets because `.env.schema` is committed and therefore
  "official".
- Fetching secrets with ad hoc shell commands when an official varlock plugin
  exists.

## Verification

A healthy project has these properties:

- `.env.schema` is committed, current, and validates cleanly with `varlock
  load` or `varlock load --agent`.
- `.env` / `.env.local` are absent from git and ignored.
- Committed files contain secret-manager references, not plaintext literals.
  Device-local encrypted `varlock(local:...)` values may exist only in
  gitignored local files.
- Documentation tells agents to use varlock rather than reading env files.
- CI validates the schema without printing secrets.

## Related

- [Shared Path Cleanliness](shared-path-cleanliness.md) — shared content must
  not contain sensitive values.
- [Hybrid Vault Storage](hybrid-vault-storage.md) — ownership model for shared
  and transient infrastructure secrets.
- [Varlock Environment Schema Discipline](https://github.com/levonk/skills-releases/blob/main/knowledge/dev-environment-practices/varlock-env-schema-discipline.md)
  — developer-environment adoption and migration path.

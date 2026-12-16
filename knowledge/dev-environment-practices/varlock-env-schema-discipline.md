---
type: Practice
title: Varlock Environment Schema Discipline
description: Use varlock and a committed .env.schema as the single source of truth for environment variables — not .env.example files or ad hoc dotenv usage — so configuration is validated, documented, type-safe, and safe for AI agents.
tags: [dev-environment, environment-variables, varlock, dotenv, configuration, validation, secrets, ai-safety]
date:
  created: "2026-12-15"
  knowledge-basis: "2026-12-15"
  last-used: "2026-12-15"
sources:
  - id: varlock-introduction
    resource: "https://varlock.dev/getting-started/introduction/"
    title: "Varlock introduction — official documentation"
  - id: varlock-migrate-from-dotenv
    resource: "https://varlock.dev/guides/migrate-from-dotenv/"
    title: "Migrate from dotenv — official varlock guide"
  - id: varlock-cli-load-and-run
    resource: "https://varlock.dev/reference/cli/load-and-run/"
    title: "varlock load and run — official CLI reference"
  - id: varlock-agent-skill
    resource: "https://github.com/dmno-dev/varlock/blob/main/skills/varlock/SKILL.md"
    title: "Upstream varlock agent skill"
---

# Varlock Environment Schema Discipline

## Failure Mode

Projects document environment variables in `.env.example`, load them with
`dotenv`, and treat `.env` as an untyped bag of strings. The example file drifts
from the code, missing or malformed values fail only at runtime, and local
secrets sit in plaintext files that AI agents, scanners, and accidental commits
can expose. Documentation copied from upstream npm packages often adds `dotenv`
even when the project family has standardized on varlock.

## Practice

Use **varlock** as the canonical environment-variable system. Commit a
`.env.schema` file as the single source of truth for variable names,
descriptions, types, defaults, validation, and sensitivity. Keep actual local
values in gitignored `.env` / `.env.local` files.

### Canonical layout

```text
project/
├── .env.schema   # committed schema, docs, validation, decorators
├── .env          # local overrides, gitignored
├── .env.local    # local secret overrides, gitignored
└── src/
```

`.env.schema` is **not** a secret file and must not be ignored. `.env` and
`.env.*` are gitignored except for explicit schema/template negations such as
`!.env.schema`. Legacy `.env.example` and `.env.template` negations may remain
for compatibility, but new projects must not use them as the documentation
mechanism.

### Node.js adoption

In this project family, initialize varlock with pnpm:

```bash
pnpm dlx varlock init --agent
```

For code that previously used dotenv, replace the runtime import:

```diff
-import 'dotenv/config';
+import 'varlock/auto-load';
```

Remove direct dotenv usage with `pnpm remove dotenv`. When a dependency still
uses dotenv internally, use the package-manager override documented by varlock.
For pnpm 10+, put the override in `pnpm-workspace.yaml`; for pnpm 9, put it in
root `package.json#pnpm.overrides` instead:

```yaml
overrides:
  dotenv: npm:varlock
```

### Command discipline

| Operation | Use | Do not use |
|-----------|-----|------------|
| Initialize or migrate env schema | `pnpm dlx varlock init --agent` in Node projects | Hand-writing `.env.example` as the canonical documentation |
| Validate configuration | `varlock load` | Importing `.env` and hoping values are correct |
| Agent-safe inspection | `varlock load --agent` | `cat .env`, `cat .env.local`, printing raw `process.env` |
| Run a process with validated config | `varlock run -- <cmd>` | `dotenvx run -- <cmd>` or ad hoc shell exports |
| Reveal one value for a human | `varlock reveal VAR_NAME` | Printing a whole env file or dumping all secrets |

Use `varlock run` when no framework integration exists. Prefer the official
framework integration where one exists. CI should fail when schema validation
fails.

### Schema discipline

A good `.env.schema` is documentation plus executable validation:

- Mark secrets with `@sensitive` and required config with `@required`.
- Give items explicit types and examples instead of relying on stringly typed
  conventions.
- Reference secret-manager values through plugin resolvers such as `op()` or
  provider-specific plugins rather than committing plaintext values.
- Use local encrypted values (`varlock(local:...)`) in gitignored local files
  for device-local secrets when no external secret manager is available. These
  device-tied payloads are not meant to be shared or committed.
- Do not commit plaintext secrets to `.env.schema`. Declarative secret-manager
  references are safe to commit; device-local encrypted values belong in
  gitignored local files and are not portable.

### Agent rules

AI agents may read and edit `.env.schema`. They must not read `.env`,
`.env.local`, or other gitignored env files. They must not fill in secrets
themselves or ask the user to paste secrets into the transcript. When
inspection is required, use `varlock load --agent`; when execution is required,
use `varlock run -- <cmd>`. For detailed operational behavior, install and
follow the upstream `dmno-dev/varlock` agent skill instead of duplicating its
full security manual here.

## Anti-Patterns

- Treating `.env.example` as the source of truth for configuration.
- Copying `.env.example` to `.env` as the primary setup flow for a new project.
- Adding the `dotenv` package to new Node.js projects.
- Committing `.env.schema` to `.gitignore` because it starts with `.env`.
- Committing plaintext API keys in `.env.schema` because the schema file is
  committed.
- Reading `.env` or `.env.local` "just to debug" in an agent transcript.

## Migration Notes

For existing projects, run the varlock initializer and let it derive a schema
from existing env files. In agent-driven workflows use the non-interactive form
(`varlock init --agent`). Review the generated schema manually: fix names, add
types and descriptions, mark sensitive values, then delete obsolete
`.env.example` instructions after docs and automation point at `.env.schema`.
Use `varlock scan` to look for accidental secret leakage where supported by the
current varlock version.

## Related

- [Package Manager Command Discipline](package-manager-command-discipline.md) —
  use `pnpm dlx` / `pnpm exec` forms when invoking Node package executables.
- [Varlock Agent-Safe Secrets](https://github.com/levonk/skills-releases/blob/main/knowledge/secrets-egress-security/varlock-agent-safe-secrets.md) —
  the security-side operating contract for agents and secret storage.

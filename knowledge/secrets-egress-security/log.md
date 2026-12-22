# Directory Update Log

## 2026-12-22

* **Update**: Expanded [ansible-vault-distribution.md](ansible-vault-distribution.md)
  with the generated-secret handoff protocol: exact key name, complete
  generation command, expanded vault path, file-scoped canonical-branch refresh,
  containerized vault edit command, and no-secret-in-chat handling.
* **Update**: Updated [vault-troubleshooting.md](vault-troubleshooting.md) to
  require the lineage-safe refresh before Docker-based editing and to prohibit
  overwriting dirty or divergent vault blobs.

## 2026-12-15

* **Add**: [varlock-agent-safe-secrets.md](varlock-agent-safe-secrets.md) —
  application environment secret handling through varlock: explicit
  `@sensitive` metadata, secret-manager plugin references, local encrypted
  values, redacted agent-safe inspection, `varlock run` output redaction, and
  the critical rule that agents never read `.env` or `.env.local`. Clarifies
  the relationship between varlock and existing Ansible/hybrid vault practices.
* **Update**: Updated [index.md](index.md) and
  [overview.md.tmpl](overview.md.tmpl) with the new concept.

## 2026-10-26

* **Ingest**: Authored
  [model-weights-supply-chain.md](model-weights-supply-chain.md) —
  backdoored fine-tuned/abliterated model weights, trigger-phrase
  tool-call hijack, staged payload egress on trusted domains, weight
  provenance and runtime egress controls — sourced from ProjectDiscovery
  research (2026-10-06).
* **Update**: Updated [index.md](index.md) and [overview.md](overview.md)
  with the new concept; added cross-link from
  [dependency-supply-chain.md](https://github.com/levonk/skills-releases/blob/main/knowledge/devsecops-codeguard/dependency-supply-chain.md)
  in the devsecops-codeguard bundle.

## 2026-08-05

* **Ingest**: Authored 4 new security concept pages sourced from the
  project-lint audit (linter/security tool gaps). All pages grounded against
  project-lint/Cargo.toml versions on 2026-08-05.
  - [regex-dos-prevention.md](regex-dos-prevention.md) — catastrophic
    backtracking, Rust regex crate safety, complexity limits (regex 1.10)
  - [path-traversal-in-scanners.md](path-traversal-in-scanners.md) — path
    traversal in file scanning, canonicalization, symlink validation
  - [toml-config-injection.md](toml-config-injection.md) — TOML injection
    vectors, safe serde parsing, config permissions (toml 0.8, serde 1.0)
  - [tree-sitter-grammar-supply-chain.md](tree-sitter-grammar-supply-chain.md)
    — supply-chain risks in tree-sitter grammars, validation, pinning
    (tree-sitter 0.23)
* **Update**: Updated [index.md](index.md) with 4 new concept entries.

## 2026-07-26
* **Migration**: Migrated `## Citations` body sections to `sources` frontmatter with stable `id` attributes per OKF v0.2 §13.1.
* **Migration**: Migrated bundle from OKF v0.1 to OKF v0.2 — bumped `okf_version` in index.md. No `# Citations` sections or `timestamp` fields to migrate.

## 2026-07-17

* **Initialization**: Created the `secrets-egress-security` knowledge bundle to consolidate secret management and egress security practices from infrahub ADRs and boilerplate documentation.
* **Creation**: Authored 5 concept pages covering the security stack.
  - [hybrid-vault-storage.md](hybrid-vault-storage.md) — per-client central vault + in-service transient secrets
  - [shared-path-cleanliness.md](shared-path-cleanliness.md) — shared/ must never contain secrets, pre-commit validation
  - [ansible-vault-distribution.md](ansible-vault-distribution.md) — vault variable references, runtime distribution, agent workflow
  - [iron-proxy-egress-firewall.md](iron-proxy-egress-firewall.md) — CI egress firewall with allowlist, warn/enforce modes
  - [vault-troubleshooting.md](vault-troubleshooting.md) — corruption recovery, git history restore, Docker-based editing
* **Creation**: Established [overview.md](overview.md) synthesis and [index.md](index.md) directory listing.
* **Note**: Concepts extracted from ADR-20260624001 (hybrid sensitive information storage, 402 lines) in infrahub, boilerplate AGENTS.md (iron-proxy section), and infrahub AGENTS.md (vault troubleshooting section).

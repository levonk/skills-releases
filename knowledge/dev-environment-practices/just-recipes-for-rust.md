---
type: Practice
title: Just Recipes for Rust
description: Standard justfile recipes for Rust projects — build, test, clippy, fmt, doc, bench, audit, outdated, validate, scoped Anneal formal verification, feature flags, cross-compilation, and workspace-aware targets with devbox auto-detection integration.
tags: [dev-environment, rust, just, cargo, build-tools, developer-experience, cargo-audit, cargo-outdated, anneal, formal-verification]
date:
  created: "2026-08-05"
  knowledge-basis: "2026-12-22"
  last-used: "2026-12-22"
sources:
  - id: project-lint-audit
    resource: "project-lint/Cargo.toml"
    title: "project-lint"
  - id: levonk-base-boilerplate
    resource: "apps/cli/rust/core/files/justfile.jinja"
    title: "levonk-base-boilerplate"
  - id: levonk-base-boilerplate-package
    resource: "packages/category/general/domain/package-name/rust/core/files/justfile"
    title: "levonk-base-boilerplate"
  - id: google-anneal
    resource: "https://github.com/google/anneal"
    title: "google/anneal — formal verification for Rust"
---

# Just Recipes for Rust

## Failure Mode

Rust projects without a shared task runner end up with ad-hoc `cargo` invocations
scattered across READMEs, CI YAML, and shell history. Feature flags, workspace
targets, and cross-compilation triples are reinvented per repo, and contributors
guess whether `cargo test` includes doctests or whether clippy runs with
`-D warnings`. The result is drift between local, CI, and agent environments.
Security audits and dependency drift checks are either missing or run
inconsistently — `cargo audit` is forgotten, `cargo outdated` is never run,
and vulnerable or stale dependencies ship unnoticed.

## Practice

Define a single `justfile` that wraps every `cargo` subcommand the project uses.
Recipes are thin, named after the developer intent (`test`, `lint`, `doc`), and
delegate to `*_impl` targets that hold the real `cargo` invocation. The
`_devbox` helper handles environment auto-detection so the same `just test`
works for agents, novices, and power users.

### Complete justfile

The `_devbox` helper re-execs through `devbox run --` when
`DEVBOX_SHELL_ENABLED` is unset, so the same `just build` works for agents, CI,
and power users without a prefix. See
[Standard Developer UX Flow](standard-developer-ux-flow.md) for the full helper.

```just
# project-lint — Rust justfile
default: build

_devbox target *args:
    #!/usr/bin/env bash
    if [ "${DEVBOX_SHELL_ENABLED:-0}" = "1" ]; then
        exec just "{{target}}" {{args}}
    elif command -v devbox >/dev/null 2>&1; then
        exec devbox run -- just "{{target}}" {{args}}
    else
        echo "devbox not found" >&2; just doctor 2>/dev/null || true; exit 1
    fi

build:
    just _devbox build_impl

test:
    just _devbox test_impl

lint:
    just _devbox lint_impl

fmt:
    just _devbox fmt_impl

doc:
    just _devbox doc_impl

bench:
    just _devbox bench_impl

audit:
    just _devbox audit_impl

outdated:
    just _devbox outdated_impl

formal-verify:
    just _devbox formal_verify_impl

validate:
    just _devbox validate_impl

build_impl:
    cargo build

test_impl *a:
    cargo nextest run {{a}} || cargo test {{a}}

lint_impl:
    cargo clippy --all-targets -- -D warnings

fmt_impl:
    cargo fmt -- --check

doc_impl:
    cargo doc --no-deps

bench_impl:
    cargo bench

audit_impl:
    cargo audit

outdated_impl:
    cargo outdated --exit-code 0 || true

formal_verify_impl:
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p target/anneal
    if [ -f anneal/request.json ]; then
        cargo anneal verify --request anneal/request.json \
            --receipt-out target/anneal/receipt.json
    elif [ -f proof/Spec.lean ] && [ -f proof/Proof.lean ]; then
        cargo anneal verify --manifest-path Cargo.toml \
            --proof-dir proof \
            --receipt-out target/anneal/receipt.json
    else
        echo "Anneal is not configured; create anneal/request.json or proof/Spec.lean + proof/Proof.lean" >&2
        exit 2
    fi

validate_impl:
    #!/usr/bin/env bash
    set -euo pipefail
    just fmt_impl
    just lint_impl
    just test_impl
    just doc_impl
    just audit_impl
    just outdated_impl
    if [ -f anneal/request.json ] || { [ -f proof/Spec.lean ] && [ -f proof/Proof.lean ]; }; then
        just formal_verify_impl
    elif [ "${ANNEAL_REQUIRED:-0}" = "1" ]; then
        echo "ANNEAL_REQUIRED=1 but no Anneal request/proof configuration exists" >&2
        exit 2
    else
        echo "Anneal formal verification not configured; skipping"
    fi
```

`cargo nextest run` is preferred when available (faster, better diagnostics);
the `|| cargo test` fallback keeps the recipe working on toolchains without
nextest installed.

### Validation Pipeline

`just validate` runs the base 6-step pipeline plus a conditional formal lane.
The first 5 steps are blocking — any failure aborts validate. The outdated check is non-blocking
(`--exit-code 0` with `|| true`) so drift reports never abort validate:

1. `cargo fmt -- --check` (blocking)
2. `cargo clippy --all-targets -- -D warnings` (blocking)
3. `cargo test` (blocking)
4. `cargo doc --no-deps` (blocking)
5. `cargo audit` (blocking — vulnerable deps fail validation)
6. `cargo outdated --exit-code 0` (non-blocking — reports drift only)
7. `cargo anneal verify` (conditional; blocking when `anneal/request.json` or
   `proof/Spec.lean` + `proof/Proof.lean` exists)

The blocking counterpart to the non-blocking outdated check is the weekly CI
cron job that runs `cargo update` and creates a PR (see
[Quality Gates](https://github.com/levonk/skills-releases/blob/main/knowledge/rust-development-practices/quality-gates.md)).

### Security and Dependency Recipes

```just
# Security audit — checks for known vulnerabilities (blocking)
audit:
    just _devbox audit_impl

audit_impl:
    cargo audit

# Outdated check — reports dependency drift (non-blocking)
outdated:
    just _devbox outdated_impl

outdated_impl:
    # Non-blocking: --exit-code 0 reports drift without failing
    cargo outdated --exit-code 0 || true
```

Both `cargo-audit` and `cargo-outdated` are provisioned via the shared devbox
package partial, so they're always available in the devbox environment. See
[Devbox Rust Versions](devbox-rust-versions.md) for toolchain pinning.

### Anneal Formal Verification Recipe

Expose `just formal-verify` in every Rust project, even before proofs exist.
Direct invocation fails with setup instructions when no request/proof artifacts
exist; `just validate` skips explicitly in that case unless `ANNEAL_REQUIRED=1`.
Once artifacts exist, verification is blocking and writes
`target/anneal/receipt.json` (Receipt Schema v3). Do not run `--fast-check` as
the gate — it exits 3 and prints `UNVERIFIED_DEV_ONLY`.

Install/setup is explicit and version-pinned:

```bash
cargo install --locked cargo-anneal@<published-alpha-version>
cargo anneal setup
cargo anneal skill
```

In CI and other non-interactive shells, use `cargo anneal setup </dev/null` so
an old-cache cleanup prompt cannot block. Pass `--clear-old` only when pruning
older cached toolchain directories is intentional.

Anneal is alpha and platform/crate-shape constrained; the CI lane should use a
supported x86-64 Linux/glibc job. The recipe is the stable interface even when
the underlying verifier invocation evolves. See
[Anneal Formal Verification](https://github.com/levonk/skills-releases/blob/main/knowledge/rust-development-practices/anneal-formal-verification.md).

### Feature Flag Handling

Pass feature sets through a recipe argument so CI and local runs use identical
flags. Default to the release feature set; override with
`just test --features foo`.

```just
test features="release":
    just _devbox test_impl --features {{features}}
```

### Cross-Compilation

Pin the target triple in a named recipe so contributors do not memorize
`--target` strings. The devbox environment provides the cross-linker; the
recipe only supplies the triple.

```just
build-arm64:
    just _devbox build_arm64_impl

build_arm64_impl:
    cargo build --target aarch64-unknown-linux-gnu
```

### Workspace-Aware Recipes

For cargo workspaces, scope recipes with `--workspace` so a single command
covers every member crate. Per-crate recipes take the crate name as an argument.

```just
test-workspace:
    just _devbox test_workspace_impl

test_workspace_impl:
    cargo nextest run --workspace

test-crate crate:
    just _devbox test_impl -p {{crate}}
```

## Related Concepts

- [Just Over Makefiles](just-over-makefiles.md) — Why just is the task runner, not Make
- [Standard Developer UX Flow](standard-developer-ux-flow.md) — The `_devbox` auto-detection helper these recipes delegate to
- [Devbox Rust Versions](devbox-rust-versions.md) — Toolchain pinning (rustup + rust-toolchain.toml)
- [Quality Gates](https://github.com/levonk/skills-releases/blob/main/knowledge/rust-development-practices/quality-gates.md) — CI runs cargo audit + weekly outdated PR
- [Anneal Formal Verification](https://github.com/levonk/skills-releases/blob/main/knowledge/rust-development-practices/anneal-formal-verification.md) — proof scope, receipt interpretation, and alpha boundaries
- [Security and Auditing](https://github.com/levonk/skills-releases/blob/main/knowledge/rust-development-practices/security-auditing.md) — cargo audit + cargo outdated in the validation pipeline

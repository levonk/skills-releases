---
type: Practice
title: Quality Gates
description: Pre-commit hooks for fmt/clippy/test, CI/CD with multiple Rust versions (stable/beta/nightly), cross-platform testing, documentation builds, security audits, cargo outdated drift detection, weekly dependency update PRs, and a scoped Anneal formal-verification lane when proof artifacts exist.
tags: [rust, quality-gates, pre-commit, ci-cd, cross-platform, testing, cargo-outdated, cargo-audit, anneal, formal-verification]
date:
  created: "2026-07-18"
  knowledge-basis: "2026-12-22"
  last-used: "2026-12-22"

sources:
  - id: levonk-base-boilerplate
    resource: "internal-docs/adr/adr-20260128001-rust-package-boilerplate-requirements.md"
    title: "levonk-base-boilerplate"
  - id: levonk-base-boilerplate-cargo-audit-wiring
    resource: "internal-docs/feature/todo/cargo-audit-wiring/feat-202608201814-cargo-audit-wiring.md"
    title: "levonk-base-boilerplate"
  - id: makepad-relax
    resource: "https://github.com/makepad/relax"
    title: "Relax — Rust JIT (makepad)"
  - id: google-anneal
    resource: "https://github.com/google/anneal"
    title: "google/anneal — formal verification for Rust"
---

# Quality Gates

## Failure Mode

Without quality gates, unformatted code, linting failures, and untested changes
land in the repository. Single-version testing misses compatibility issues.
Missing security audits let vulnerable dependencies ship. Dependency drift
accumulates with no visibility — projects fall behind security patches silently.

## Practice

### Pre-commit Hooks

```bash
#!/bin/sh
cargo fmt --all -- --check
cargo clippy --all-targets --all-features -- -D warnings
cargo test
```

### Validation Pipeline (`just validate`)

A Rust project following this bundle exposes a `just validate` target that runs the base 6-step pipeline plus a conditional formal-verification lane. The current shared boilerplate template provides the base cargo validation lane; project adoption or project-specific templates add the Anneal lane:

```just
validate:
    just format-check      # cargo fmt --check (blocking)
    just lint              # cargo clippy -D warnings (blocking)
    just test              # cargo test (blocking)
    just doc-no-open       # cargo doc --no-deps (blocking)
    just audit             # cargo audit (blocking)
    just outdated          # cargo outdated --exit-code 0 (non-blocking)
    # Runs only when anneal/request.json or proof/Spec.lean + proof/Proof.lean exists:
    just formal-verify       # cargo anneal verify + Receipt Schema v3 (blocking when configured)
```

The outdated check is non-blocking (`--exit-code 0` with `|| log_warn`) so
drift reports never abort validate — they warn and continue. The blocking
version is the weekly CI cron job.

### Anneal Formal Verification Lane

When a Rust project contains `anneal/request.json` or both `proof/Spec.lean`
and `proof/Proof.lean`, `just validate` must run `just formal-verify` and
fail if `cargo anneal verify` exits non-zero. When neither shape exists,
validation prints an explicit informational skip. Projects that require
formal coverage set `ANNEAL_REQUIRED=1`; then missing configuration is a
validation failure. Anneal is alpha and scoped, so it does not replace any
cargo gate — it adds machine-checked evidence for the declared proof scope.
Receipts must be inspected for selected-unit scope, assumptions, exclusions,
and taint before being reported. `--fast-check` / exit 3 is never a pass.
See [Anneal Formal Verification](anneal-formal-verification.md).

### Dev-Loop Feedback (not a gate)

During development, `relax test --live` re-runs only the tests a save touched
and `relax check` re-checks in the background as you edit — see
[Relax JIT Dev Loop](relax-jit-dev-loop.md). They are feedback tools only:
Relax is an experimental JIT with no rustc guarantee, so the cargo pipeline
above remains the gate. `relax check` is also not yet faster than
`cargo check` on large packages — run it where hot patching pays off, not
as a gate substitute.

### CI/CD Requirements

- **Multiple Rust versions**: Test against stable, beta, and nightly
- **Cross-platform**: Test on Linux, macOS, and Windows
- **Documentation**: Ensure docs build without warnings
- **Security**: Run `cargo audit` in CI (blocking)
- **Formal verification**: Run the Anneal lane on a supported pinned platform
  (currently prefer x86-64 Linux/glibc) when proof artifacts exist; configured
  proof failure is blocking
- **Outdated check**: Run `cargo outdated` in CI (non-blocking,
  `continue-on-error: true`)

### Shared CI Workflow

Both Rust boilerplates (CLI and package) consume the shared CI workflow at
`_shared/.github/workflows/rust-ci.yml.jinja`. The pinned shared workflow
currently provides 5 base jobs and does **not** include an Anneal job:

- `test` — cargo test (matrix: ubuntu/macos/windows)
- `lint` — clippy + fmt check
- `build` — cargo build --release (matrix)
- `security` — cargo audit (blocking)
- `outdated-check` — cargo outdated (non-blocking, `continue-on-error: true`)

A project with an Anneal proof scope must therefore add a conditional
`formal-verify` CI job itself (or update the shared boilerplate upstream and
then consume the newer pin): `just formal-verify` on x86-64 Linux/glibc,
blocking once configured. Do not describe the current shared workflow as
already providing that job.

### Weekly Dependency Update Workflow

A weekly scheduled workflow at `_shared/.github/workflows/rust-weekly-outdated.yml.jinja`
runs every Monday at 09:00 UTC:

1. `cargo update` (no dry-run — actually updates Cargo.lock)
2. `cargo audit` (verifies no new vulnerabilities introduced)
3. `cargo build --all-features` (verifies the project still builds)
4. `cargo test --all-features` (verifies tests still pass)
5. Creates a pull request with the updated `Cargo.lock` via
   `peter-evans/create-pull-request@v6`

This is the blocking counterpart to the non-blocking `cargo outdated` in
validate — instead of just reporting drift, it applies the update and
verifies it doesn't break anything.

### Validation Criteria

A Rust package is considered complete when:

1. `cargo check` passes without warnings
2. `cargo test` passes all tests
3. `cargo clippy` passes without warnings
4. `cargo fmt --check` passes
5. `cargo doc --no-deps` generates docs without warnings
6. `cargo build --release` succeeds
7. `cargo audit` passes (no known vulnerabilities)
8. `cargo outdated` reports no critical drift
9. If an Anneal proof scope exists, `just formal-verify` exits 0 and the
   receipt scope/assumptions/taint are reported honestly
10. Docker image builds and runs successfully
11. `nix build` succeeds in development shell

## Related Concepts

- [Rustfmt and Clippy](rustfmt-clippy-config.md) — Formatting and linting config
- [Testing Strategy](testing-strategy.md) — Test types that gates enforce
- [Anneal Formal Verification](anneal-formal-verification.md) — scoped Lean/proof verification lane and receipt rules
- [Relax JIT Dev Loop](relax-jit-dev-loop.md) — `relax check`/`relax test` dev-loop feedback, not a gate
- [Security and Auditing](security-auditing.md) — cargo audit + cargo outdated in CI

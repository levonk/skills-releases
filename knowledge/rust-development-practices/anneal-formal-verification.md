---
type: Practice
title: Anneal Formal Verification
description: Use google/anneal as a Rust verification lane when a crate or selected function has a formal specification and proof. Treat it as an alpha, scoped, receipt-producing verifier — never as a universal replacement for cargo test, clippy, Miri, or human specification review.
tags: [rust, anneal, formal-verification, lean4, correctness, unsafe, verification, receipts]
date:
  created: "2026-12-18"
  knowledge-basis: "2026-12-22"
  last-used: "2026-12-22"
sources:
  - id: google-anneal-readme
    resource: "https://github.com/google/anneal/blob/main/README.md"
    title: "google/anneal README"
  - id: google-anneal-alpha-guide
    resource: "https://github.com/google/anneal/blob/main/docs/alpha.md"
    title: "google/anneal MIR verifier alpha guide"
  - id: cargo-anneal-skill
    resource: "https://github.com/google/anneal/blob/main/trusted/cargo-anneal/skills/cargo-anneal/SKILL.md"
    title: "cargo-anneal bundled agent skill"
---

# Anneal Formal Verification

## Failure Mode

Rust teams often treat `cargo check`, clippy, and tests as proof that unsafe
code, boundary logic, or a critical invariant is correct. Those tools are
necessary, but they do not machine-check developer-written behavioral contracts
for every input. The opposite failure is also common: a team sees a formal
verifier, wires `cargo anneal verify` into CI as if every Rust crate were
supported, and then either blocks all development on unsupported alpha coverage
or reports a green check without stating what was actually proven.

## Practice

Use [Anneal](https://github.com/google/anneal) as a **scoped formal
verification lane** in the Rust verification process. Anneal validates three
artifacts against each other:

1. the Rust program,
2. the Lean specification of intended behavior, and
3. the Lean proof that the program conforms to that specification.

A successful run emits a Receipt Schema v3 describing what was proven, what was
assumed, what was excluded, and what was not correct. A receipt is evidence
only when its scope, configuration, assumptions, sandbox, and taint are reported
honestly.

### Alpha Boundary — Do Not Overclaim

Anneal is alpha software in rapid development. It is a useful oracle for
program bugginess, but upstream does not yet present it as a trustworthy
production oracle for program correctness. Support depends on the installed
version, target triple, compilation flags, crate shape, and verification scope.
The current alpha documentation targets x86-64 Linux/glibc, a limited
version-dependent MIR subset, and single library or binary crates with no
required normal or build dependencies (dev-dependencies and inactive optional
dependencies are ignored). Unsupported constructs, manifests, dependencies,
configuration, and host environments fail closed. The
`--manifest-path` shortcut is deliberately strict about Cargo configuration:
it refuses manifest `[profile.*]`, `[patch.*]`, `[replace]`, `[lints]`,
`[workspace.lints]`, `cargo-features`, forced/default targets, symlinked or
unparseable manifests, and most compilation-affecting `.cargo` configuration.
Use an explicit `anneal/request.json` when a real project uses normal Cargo
configuration; do not remove project lint or profile configuration merely to
fit the alpha shortcut. Therefore:

- **Do not make Anneal a universal unconditional gate for every Rust crate.**
- **Do make it a blocking gate when the project has an Anneal request/proof
  scope covering the changed code.**
- When the verifier rejects a construct as unsupported, report the exact
  construct and use tests, property tests, Miri, review, or another verifier as
  fallback evidence. Never silently weaken code, specifications, or gates to
  force a pass.
- Treat `--fast-check` as proof-development feedback only. It exits `3`, skips
  kernel replay, prints `UNVERIFIED_DEV_ONLY`, and never counts as verification.

### Verification Topology

Keep the standard cargo pipeline as the base gate. Anneal sits beside it as a
formal lane:

```text
cargo fmt -- --check
cargo clippy --all-targets -- -D warnings
cargo check
cargo nextest run  (or cargo test)
cargo doc --no-deps
cargo audit
cargo anneal verify  ← only when an Anneal scope exists; then blocking
```

The standard pipeline remains mandatory even when Anneal passes. Anneal does
not replace tests, clippy, documentation checks, dependency audits, review of
specifications, or review of the trusted-computing-base audit surface.

### Project Setup Contract

A normal Rust project should expose the lane through the standard just
interface even before proofs exist:

```just
formal-verify:
    just _devbox formal_verify_impl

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
        echo "Anneal is not configured." >&2
        echo "Create anneal/request.json or proof/Spec.lean + proof/Proof.lean first." >&2
        echo "Run 'cargo anneal skill' for upstream authoring guidance." >&2
        exit 2
    fi
```

`just validate` runs `just formal-verify` when either configuration shape is
present. If neither is present, validation prints an explicit informational
skip. Projects that require formal coverage set `ANNEAL_REQUIRED=1`; then a
missing Anneal configuration is a validation failure rather than a skip. Once
configured, Anneal failure is blocking — never mark it non-blocking because it
is slow or alpha.

Example validation fragment:

```just
validate_impl:
    #!/usr/bin/env bash
    set -euo pipefail
    cargo fmt -- --check
    just lint_impl
    just typecheck_impl
    just test_impl
    cargo doc --no-deps
    cargo audit
    cargo outdated --exit-code 0 || true
    if [ -f anneal/request.json ] || { [ -f proof/Spec.lean ] && [ -f proof/Proof.lean ]; }; then
        just formal_verify_impl
    elif [ "${ANNEAL_REQUIRED:-0}" = "1" ]; then
        echo "ANNEAL_REQUIRED=1 but no Anneal request/proof configuration exists" >&2
        exit 2
    else
        echo "Anneal formal verification not configured; skipping"
    fi
```

### Installing and Setting Up

Install a published alpha explicitly by version, then run setup as the same
user and with the same `XDG_CACHE_HOME` used for verification. Replace
`<published-alpha-version>` with the exact semver from a published
`anneal-v<version>` GitHub prerelease (without the `anneal-v` prefix); do not
use a floating `latest`/`main` guess:

```bash
cargo install --locked cargo-anneal@<published-alpha-version>
cargo anneal setup
cargo anneal --version
cargo anneal skill
```

Run plain `cargo anneal setup` by default in an interactive shell. In CI,
scripts, and other non-interactive shells, use `cargo anneal setup </dev/null`
so a cache-cleanup prompt cannot block the job. Pass `--clear-old` only when
you intentionally want to prune older cached Anneal toolchain directories.

Use `cargo anneal skill` before authoring or debugging proofs. It prints the
upstream CLI skill and points to companion guidance:

- `cargo anneal skill spec-authoring` — specification translation, anti-echo,
  vacuity, and client-sufficiency checks
- `cargo anneal skill proof-scaling` — proof decomposition, memory, timeout,
  and scaling guidance
- `cargo anneal skill boundary-audit` — pre-ship review of unsafe, FFI,
  assumptions, taint, exclusions, and unstable features
- `cargo anneal skill --example` — a complete runnable example

Package-mode `cargo anneal init` intentionally scaffolds proof placeholders;
it does not create a passing proof. `cargo anneal init --standalone` creates a
complete standalone example for testing the environment, not project evidence.

### Authoring and Verification Workflow

1. **Select scope honestly** — a selected function (`selected_unit`) or a
   crate (`crate`). Record exact roots, target triple, feature flags, cfg,
   panic mode, and overflow-check mode.
2. **Write the property in plain language first** — the caller-visible contract
   and the harm if it breaks. Do not copy the implementation control flow into
   the specification.
3. **Author `Spec.lean` / `Spec.*` before proof work** — use upstream
   `spec-authoring` guidance. For unsafe functions, `Specs.safety` expresses
   real caller preconditions; a vacuous `False` admits no callers and is not
   useful evidence.
4. **Author `Proof.lean` / `Proof.*`** — use upstream `proof-scaling` guidance
   when direct simplification stalls. Never use `sorry`, custom axioms, or a
   weakened property as a hidden shortcut; relaxation flags taint the receipt.
5. **Run verification with a receipt**:

   ```bash
   mkdir -p target/anneal
   cargo anneal verify --manifest-path Cargo.toml --proof-dir proof \
       --receipt-out target/anneal/receipt.json
   ```

   Or, for an explicit request:

   ```bash
   cargo anneal verify --request anneal/request.json \
       --receipt-out target/anneal/receipt.json
   ```

6. **Interpret exit codes correctly**:
   - `0` — verification succeeded (possibly scoped or tainted; inspect receipt)
   - `1` — verification failed
   - `2` — operational, argument, setup, unsupported-input, or tool error
   - `3` — `--fast-check` elaboration only; **not verified**
7. **Inspect and summarize the receipt** — use the offline inspector, then
   report status, exact verified units or crate scope, platform/configuration,
   assumptions, exclusions, `taint_reasons`, `elaboration_sandbox`, spec
   warnings, unverified required items, residual caller obligations, and
   deferred checks. `[SCOPED]` is not whole-crate proof. `[OK]` is only for an
   untainted, warning-free whole-crate result.

   ```bash
   cargo anneal inspect target/anneal/receipt.json \
       --allow-anneal-unstable=capture_alpha,mir_ast,mir_semantics,refinement
   ```

   The explicit `--allow-anneal-unstable` admission is currently required
   because alpha receipts always record `capture_alpha` while capture remains
   in the unaudited alpha ring, and current MIR proofs also record the
   candidate Lean semantics they used (`mir_ast`, `mir_semantics`, and, for
   envelope roots, `refinement`). Treat that allowlist as version- and
   receipt-specific audit input, not a blanket future waiver: when the
   inspector names a different unadmitted feature, investigate the exact
   feature before admitting it. Do not use `--passive` as the audit command:
   it disables status and taint gates. If inspection rejects taint, warnings,
   missing containment, or an assurance regression, the lane has evidence
   requiring review — not a clean proof. Projects that intentionally accept a taint or a selected-unit scope
   must state that acceptance explicitly.
8. **Boundary-audit before shipping** when the receipt or code involves
   `unsafe`, `extern`, inline assembly, Profile v2, custom configuration,
   taint, exclusions, assumed stubs, unstable features, spec warnings, or a
   Miri mismatch.

### CI Integration

Run Anneal in CI only on a supported pinned platform (currently prefer an
x86-64 Linux/glibc job). Keep it in the same validation script as local runs.
When verification is configured, CI must fail on exit `1` or `2`; exit `3` is
also failure for a verification gate because it means only fast-check ran.
Cache directories and prebuilt `.olean` bundles are trusted inputs: keep them
outside the checkout, writable only by trusted CI identities, and isolated for
untrusted Rust inputs. Rust compilation and build scripts execute outside the
Lean sandbox, so untrusted repositories require an isolated runner or container.

### Story and Task Integration

Every Rust story or task that changes verified code must carry a verification
row in its story file:

| Purpose | Command | Expected result |
|---------|---------|-----------------|
| Base validation | `just validate` | exit 0 |
| Anneal formal verification | `just formal-verify` | exit 0; Receipt Schema v3 written |

When a story modifies a function or crate covered by an Anneal proof, updating
`Spec.lean`, `Proof.lean`, the request, and the expected receipt summary is part
of the implementation — not follow-up work. When a story introduces `unsafe`,
FFI, a critical invariant, parser boundary, allocator/layout logic, or another
high-cost correctness promise, the task plan must either:

- add/select an Anneal verification scope, or
- document why the current Anneal alpha cannot cover it and name the fallback
  evidence (Miri, property tests, targeted tests, review).

A story is not complete if it bypasses a configured Anneal gate, counts
`--fast-check` as proof, weakens a spec to pass, or reports only "cargo anneal
passed" without scope and assumptions.

### Anti-Patterns

- **Universal alpha gate** — requiring every Rust project on every host to pass
  Anneal regardless of platform, dependencies, or MIR support.
- **Proof-shaped theater** — writing a specification that echoes the
  implementation or is too weak to falsify bugs.
- **Fast-check laundering** — treating exit `3` or `UNVERIFIED_DEV_ONLY` as a
  successful proof.
- **Green-check laundering** — reporting exit `0` without stating selected-unit
  scope, taint, exclusions, assumptions, unverified required items, or residual caller obligations.
- **Spec weakening** — editing `Specs.safety` or `Specs.property` merely to
  make a proof compile.
- **Replacing tests** — removing unit/property/integration tests because a
  narrow formal lane passes.

## Related Concepts

- [Quality Gates](quality-gates.md) — the base Rust validation pipeline this
  lane joins
- [Testing Strategy](testing-strategy.md) — tests and property-based evidence
  that remain mandatory beside formal verification
- [Unsafe Code Practices](unsafe-code-practices.md) — encapsulation and SAFETY
  documentation that define the contracts Anneal can check
- [Formal Verification for State Machines and Logic](https://github.com/levonk/skills-releases/blob/main/knowledge/cicd-testing-practices/formal-verification-state-machines.md)
  — when to choose TLA+, Lean, property testing, or implementation-level
  verification
- [Rust CI Tooling](https://github.com/levonk/skills-releases/blob/main/knowledge/cicd-testing-practices/rust-ci-tooling.md) — CI wiring
  and platform matrix for the verification lane
- [Just Recipes for Rust](https://github.com/levonk/skills-releases/blob/main/knowledge/dev-environment-practices/just-recipes-for-rust.md)
  — canonical `formal-verify` and `validate` target wiring
- [Meaningful Test Oracles](https://github.com/levonk/skills-releases/blob/main/knowledge/cicd-testing-practices/meaningful-test-oracles.md)
  — independent, falsifiable oracle rules that also apply to specifications

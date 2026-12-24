# Rust Project Changes

This document outlines all changes made by the project-adopter skill specifically for Rust projects.

## Detection Patterns

Projects are detected as Rust when they contain:
- `Cargo.toml`
- `Cargo.lock`
- `src/main.rs` or `src/lib.rs`

## Files Created

### Core Files
- **devbox.json** - Environment with Rust packages
- **justfile** - Rust-specific targets and commands, including conditional Anneal formal verification
- **anneal/README.md** - Opt-in formal-verification lane setup and boundary documentation
- **README.md** - Rust development setup guide
- **AGENTS.md** - Rust AI agent configuration
- **.envrc** - Rust environment configuration

## devbox.json Changes

### Adopt Mode Packages
```json
{
  "packages": [
    "just", "yq-go", "jq", "ripgrep", "fd", "bat",
    "rustc", "cargo", "clippy", "rustfmt", "rust-analyzer",
    "cargo-audit", "cargo-outdated"
  ]
}
```

### Standardize Mode Packages
```json
{
  "packages": [
    "just", "yq-go", "jq", "ripgrep", "fd", "bat",
    "rustc", "cargo", "clippy", "rustfmt", "rust-analyzer",
    "cargo-audit", "cargo-outdated", "cargo-deny", "cargo-expand",
    "cargo-flamegraph", "cargo-metadata", "cargo-tree", "cargo-udeps"
  ]
}
```

### Shared Devbox Package Partial

The boilerplate provides a shared devbox package partial at
`_shared/partials/devbox-partials/devbox-packages-rust.jinja` that both
Rust templates (CLI and package) include. This ensures `cargo-audit` and
`cargo-outdated` are always provisioned — the tools are part of the standard
Rust devbox environment, not an optional addition. `cargo-anneal` is not
preinstalled because it is alpha and must be pinned deliberately when a
project chooses a proof scope.

## justfile Changes

### Standard Interface Targets
```just
# Standard interface (delegates into devbox through `_devbox`)
dev:
    just _devbox dev_impl

build:
    just _devbox build_impl

test:
    just _devbox test_impl

lint:
    just _devbox lint_impl

typecheck:
    just _devbox typecheck_impl

clean:
    just _devbox clean_impl

validate:
    just _devbox validate_impl

formal-verify:
    just _devbox formal_verify_impl
```

### Language-Specific *_impl Targets
```just
# Rust-specific implementations
dev_impl:
    cargo run

build_impl:
    cargo build --release

test_impl:
    cargo test

lint_impl:
    cargo clippy --all-targets -- -D warnings

typecheck_impl:
    cargo check

clean_impl:
    cargo clean

bootstrap_impl:
    cargo build
    echo "Rust development environment ready!"

formal_verify_impl:
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p target/anneal
    if [ -f anneal/request.json ]; then
        cargo anneal verify --request anneal/request.json --receipt-out target/anneal/receipt.json
    elif [ -f proof/Spec.lean ] && [ -f proof/Proof.lean ]; then
        cargo anneal verify --manifest-path Cargo.toml --proof-dir proof --receipt-out target/anneal/receipt.json
    else
        echo "Anneal is not configured." >&2
        echo "Create anneal/request.json or proof/Spec.lean + proof/Proof.lean first." >&2
        echo "Run 'cargo anneal skill' for upstream authoring guidance." >&2
        exit 2
    fi

validate_impl:
    #!/usr/bin/env bash
    set -euo pipefail
    cargo fmt -- --check
    cargo clippy --all-targets -- -D warnings
    cargo test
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

### Additional Targets
```just
# Development loop
loop: bootstrap build test dev

# CI pipeline
ci: bootstrap validate build
```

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

`formal-verify` writes `target/anneal/receipt.json` (Receipt Schema v3). The
receipt must be inspected for selected-unit scope, assumptions, exclusions,
and taint. `--fast-check` (exit 3) is development-only and never evidence.
Anneal is alpha and currently constrained by platform, crate shape, and MIR
coverage, so projects without a proof scope skip explicitly rather than run a
green no-op.

## Anneal Verification Lane

Adoption creates `anneal/README.md` if absent. The file documents the two
supported configuration shapes (`anneal/request.json` or root-level
`proof/Spec.lean` + `proof/Proof.lean`), version-pinned setup, alpha/platform
boundaries, and receipt reporting. It does not scaffold fake specs or proofs.
A story that introduces or modifies code inside an Anneal proof scope must
update the Lean spec/proof and run `just formal-verify`; unsupported alpha
constructs need documented fallback evidence instead of silent bypass.

## Cargo.toml Surgical Changes

### Development Dependencies Added (Adopt Mode)
```toml
[dev-dependencies]
tokio-test = "0.4"
serde_json = "1.0"
```

### Development Dependencies Added (Standardize Mode)
```toml
[dev-dependencies]
tokio-test = "0.4"
serde_json = "1.0"
criterion = "0.5"
proptest = "1.0"
```

### Features Added
```toml
[features]
default = []
dev = ["tokio-test", "serde_json"]
```

## Configuration Files

### .rustfmt.toml (Created if missing)
```toml
edition = "2021"
hard_tabs = false
tab_spaces = 4
max_width = 100
newline_style = "Unix"
```

### clippy.toml (Created if missing)
```toml
msrv = "1.70.0"
warn-all-levels = true
allow-dirty = false
```

## README.md Sections

### Rust-Specific Content
````markdown
## Development Setup

### Prerequisites
- Rust 1.70+
- Cargo
- Devbox
- Just

### Quick Start
```bash
# Clone and setup
git clone <repository-url>
cd project-name

# Setup development environment
devbox shell

# Bootstrap the project
just bootstrap

# Start development
just dev
````

## Project Structure
src/                     # Source code
├── main.rs              # Application entry point
├── lib.rs               # Library root
├── bin/                 # Binary executables
├── models/              # Data models
├── services/            # Business logic
└── utils/               # Utility modules

tests/                   # Test files
├── unit/                 # Unit tests
├── integration/          # Integration tests
└── common/              # Test utilities

target/                  # Build output (auto-generated)
```

## Testing Strategy
- **Unit tests**: `just test` (cargo test)
- **Integration tests**: `just test:integration`
- **Documentation tests**: `just test:doc`
- **Benchmarks**: `just test:bench`
```

## Mode-Specific Differences

### Adopt Mode (Conservative)
- **Essential packages only** - rustc, cargo, clippy, rustfmt, rust-analyzer, cargo-audit, cargo-outdated
- **Basic configuration** - Minimal rustfmt and clippy configs
- **Standard commands** - build, test, run, check, clean, validate, conditional formal-verify
- **Preserves existing** - Won't override existing Cargo.toml sections

### Standardize Mode (Comprehensive)
- **Full ecosystem** - Adds cargo-deny, cargo-expand, cargo-flamegraph, and related analysis tools
- **Complete configuration** - Comprehensive linting and formatting rules
- **Advanced commands** - Security audit, dependency analysis, profiling, conditional formal verification
- **Standardizes** - Enforces our preferred Rust configurations

## Related Documentation

- [All Projects Changes](changes-all-projects.md)
- [Node.js Project Changes](changes-nodejs-typescript-projects.md)
- [Python Project Changes](changes-python-projects.md)
- [Go Project Changes](changes-go-projects.md)
- [Java Project Changes](changes-java-projects.md)

<!-- vim: set ft=markdown: -->

# Supported Languages & Frameworks

## JavaScript/TypeScript
- **Linting**: ESLint with configurable rules
- **Formatting**: Prettier with consistent style
- **Testing**: Jest, Vitest, Mocha, or `pnpm test`
- **Security**: `pnpm audit`, dependency checks

## Rust
- **Linting**: Clippy with comprehensive checks
- **Formatting**: rustfmt with standard style
- **Testing**: cargo test with coverage options
- **Formal verification**: google/anneal through the project `just formal-verify` recipe when present, or `cargo anneal verify` directly when `anneal/request.json` or `proof/Spec.lean` + `proof/Proof.lean` exists; configured scopes are blocking, unconfigured projects print an explicit skip, and `--fast-check` never counts as evidence
- **Security**: cargo audit, dependency checks

## Python
- **Linting**: Flake8, Black, Ruff
- **Formatting**: Black, isort
- **Testing**: pytest, unittest
- **Security**: bandit, safety checks

## Go
- **Linting**: golangci-lint, go vet
- **Formatting**: gofmt, goimports
- **Testing**: go test with coverage
- **Security**: gosec

## General
- **Git Hooks**: pre-commit validation
- **CI/CD**: Pipeline integration scripts
- **Documentation**: README generation
- **Dependencies**: License compliance checks

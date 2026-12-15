---
type: Practice
title: pyproject.toml as Single Source of Truth
description: All Python apps and packages use pyproject.toml as the canonical manifest; requirements.txt is deprecated except for narrowly scoped tooling.
tags: [python, pyproject-toml, pep621, dependencies, manifest, uv]
date:
  created: "2026-07-18"
  knowledge-basis: "2026-12-13"
  last-used: "2026-12-13"
sources:
  - id: levonk-base-boilerplate
    resource: internal-docs/adr/adr-20251129003-python-services-and-packages-standard.md
    title: levonk-base-boilerplate
  - id: uv-pip-interface-docs
    resource: "https://docs.astral.sh/uv/pip/"
    title: "The uv pip interface — official uv documentation"
  - id: uv-managing-packages-docs
    resource: "https://docs.astral.sh/uv/pip/packages/"
    title: "Managing packages with uv pip — official uv documentation"
---

# pyproject.toml as Single Source of Truth

## Failure Mode

Mixed use of `requirements.txt` and `pyproject.toml` creates duplicative
manifests, harder tooling standardization, and weaker integration with modern
Python packaging (PEP 621) and tools like uv.

## Practice

All Python apps and packages use **`pyproject.toml`** as the canonical manifest.
`requirements*.txt` is deprecated except for narrowly scoped tooling (e.g.,
third-party templates that cannot yet be migrated).

### Required Sections

```toml
[project]
name = "app"
version = "0.1.0"
dependencies = ["fastapi", "uvicorn"]

[project.optional-dependencies]
dev = ["pytest", "pytest-asyncio", "httpx", "mypy", "ruff", "black", "isort"]
```

### Why Not requirements.txt

- Duplicative manifests
- Harder to standardize tooling
- Weaker integration with PEP 621 and uv
- No support for optional dependencies (dev vs prod)

### Package Mutation Commands

Use uv for Python package operations. Do not mutate project or virtualenv
state with bare pip. The pip-compatible `uv pip` interface requires an active
or discovered virtualenv; automation should create/reuse one explicitly with
`uv venv --allow-existing .venv` unless `--system` is intentional in a
container or ephemeral CI image.

| Operation | Use | Do not use |
|-----------|-----|------------|
| Install through the pip-compatible interface | `uv pip install <pkg>` | `pip install <pkg>`, `python -m pip install <pkg>` |
| Remove through the pip-compatible interface | `uv pip uninstall <pkg>` | `pip uninstall <pkg>` |
| Add/remove dependencies in a uv-managed pyproject project | `uv add <pkg>` / `uv remove <pkg>` | editing only the environment while leaving the manifest stale |
| Sync the locked project environment | `uv sync` | hand-maintained pip install sequences |

The dependency declaration in `pyproject.toml` remains authoritative. An
install command may populate or update an environment, but it must not
become a hidden second manifest. See
[Package Manager Command Discipline](https://github.com/levonk/skills-releases/blob/main/knowledge/dev-environment-practices/package-manager-command-discipline.md)
for the cross-ecosystem rules.

## Related Concepts

- [FastAPI Service Layout](fastapi-service-layout.md) — Where pyproject.toml lives
- [nox Orchestration](nox-orchestration.md) — nox installs from pyproject.toml dev extras
- [Package Manager Command Discipline](https://github.com/levonk/skills-releases/blob/main/knowledge/dev-environment-practices/package-manager-command-discipline.md) — uv command matrix and no-bare-pip rule

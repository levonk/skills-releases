---
type: Practice
title: Package Manager Command Discipline
description: Use the project's canonical package manager commands exactly — pnpm for Node dependency, script, and executable operations; uv for Python package and script operations — so lockfiles, workspaces, virtualenvs, and agent-generated instructions stay deterministic.
tags: [dev-environment, package-management, pnpm, uv, node, python, reproducibility, lockfiles]
date:
  created: "2026-12-13"
  knowledge-basis: "2026-12-13"
  last-used: "2026-12-13"
sources:
  - id: pnpm-add-docs
    resource: "https://pnpm.io/cli/add"
    title: "pnpm add — official pnpm CLI documentation"
  - id: pnpm-remove-docs
    resource: "https://pnpm.io/cli/remove"
    title: "pnpm remove — official pnpm CLI documentation"
  - id: pnpm-exec-docs
    resource: "https://pnpm.io/cli/exec"
    title: "pnpm exec — official pnpm CLI documentation"
  - id: uv-pip-interface-docs
    resource: "https://docs.astral.sh/uv/pip/"
    title: "The uv pip interface — official uv documentation"
  - id: uv-managing-packages-docs
    resource: "https://docs.astral.sh/uv/pip/packages/"
    title: "Managing packages with uv pip — official uv documentation"
---

# Package Manager Command Discipline

## Failure Mode

Documentation, scripts, CI, and agents mix package manager commands. A Node
project nominally uses pnpm, but examples use `npm install`, `npm run`, or
`npx`. A Python project nominally uses uv, but setup instructions use bare
`pip install` or `pip uninstall`. Each substitution bypasses the intended
lockfile, workspace, virtualenv, or dependency resolver. The result is host
pollution, non-reproducible installs, phantom dependencies, and instructions
that work only on the author's machine.

## Practice

Choose the canonical package manager once per ecosystem, then use its command
vocabulary consistently in code, scripts, CI, documentation, prompts, skills,
and generated artifacts.

### Node.js Command Matrix

In this project family, Node uses **pnpm** — not npm, yarn, bun, or npx.

| Operation | Use | Do not use |
|-----------|-----|------------|
| Add a runtime dependency | `pnpm add <pkg>` | `npm install <pkg>` |
| Add a dev dependency | `pnpm add -D <pkg>` | `npm install --save-dev <pkg>` |
| Remove a dependency | `pnpm remove <pkg>` | `npm uninstall <pkg>` |
| Install locked workspace dependencies | `pnpm install` or `pnpm install --frozen-lockfile` | `npm install`, `npm ci` |
| Run a package script | `pnpm <script>` (`pnpm run <script>` only when the explicit run form is needed) | `npm run <script>` |
| Execute a workspace-installed binary | `pnpm exec <cmd>` | `npx <cmd>` |
| Execute an ad-hoc package | `pnpm dlx <pkg>` | `npx <pkg>`, `bunx <pkg>`, `yarn dlx <pkg>` |

Examples:

```bash
# Correct
pnpm add react
pnpm add -D vitest
pnpm remove lodash
pnpm test
pnpm exec eslint .
pnpm dlx skills add levonk/skills-releases

# Wrong in a pnpm workspace
npm install react
npm uninstall lodash
npm run test
npx eslint .
```

### Python Command Matrix

In this project family, Python uses **uv** — not bare pip for environment or
package operations.

| Operation | Use | Do not use |
|-----------|-----|------------|
| Install into a pip-style virtualenv workflow | `uv pip install <pkg>` | `pip install <pkg>`, `python -m pip install <pkg>` |
| Remove from a pip-style virtualenv workflow | `uv pip uninstall <pkg>` | `pip uninstall <pkg>` |
| Run a PEP 723 script | `uv run --script <file>` | `pip install <deps> && python3 <file>` |
| Execute an ad-hoc Python package | `uvx <pkg>` | `pipx run <pkg>` |
| Sync a uv-managed project | `uv sync` | hand-maintained pip install sequences |

For pyproject-managed application dependencies, prefer uv's higher-level
project interface (`uv add` / `uv remove`) when the project has adopted it.
Use `uv pip install` / `uv pip uninstall` for the lower-level pip-compatible
interface or an explicitly managed virtualenv. In either case, do not invoke
bare `pip`.

`uv pip` mutates a Python environment; it does not implicitly create one.
Automation that uses the pip-compatible interface must either create or reuse
the project virtualenv first (`uv venv --allow-existing .venv`) or intentionally pass
`--system` in an ephemeral CI/container image. For application projects with
`pyproject.toml`, `uv sync` is usually the correct operation instead.

Examples:

```bash
# Correct
uv venv --allow-existing .venv
uv pip install httpx
uv pip uninstall httpx
uv run --script scripts/report.py
uvx ruff check .

# Correct for a uv-managed pyproject application
uv sync

# Wrong in a uv-managed environment
pip install httpx
python -m pip install httpx
pip uninstall httpx
```

## Operating Rules

1. **Translate upstream documentation before copying it.** If an upstream
   README says `npm install <pkg>`, `npm run <script>`, `npx <tool>`,
   `pip install <pkg>`, or `pip uninstall <pkg>`, translate it into the
   canonical pnpm/uv form before writing it into project instructions.
   Do not carry npm's `--` argument separator into pnpm script calls: pnpm
   passes a literal `--` through to the script, so write `pnpm test --run`,
   not `pnpm test -- --run`.
2. **Do not mix resolver state.** Do not add some dependencies with pnpm and
   others with npm, or some Python packages with uv and others with pip. The
   lockfile and environment must have one owner.
3. **Keep system tools out of language package managers.** devbox provides
   system tools; pnpm and uv manage language libraries. Do not use npm or pip
   as a host-level software installer.
4. **Use workspace-aware execution.** `pnpm exec` runs workspace binaries
   with the correct `node_modules/.bin`; `uv run` activates the correct
   Python environment. Do not rely on global installs.
5. **Do not leak uv environment selections across project boundaries.**
   Toolchain managers may export `UV_PROJECT_ENVIRONMENT` pointing at the
   outer project's `.venv`. Automation that `cd`s into another repository must
   unset that variable or pin the target project's environment explicitly (for
   example `uv venv --allow-existing .venv` for pip-compatible workflows), or
   `uv sync`/`uv pip` may mutate the outer project's environment instead of
   the target's.
6. **Preserve exceptions explicitly.** A legacy upstream project or container
   image may require a different tool. Document that exception at the point of
   use; do not let it weaken the default rule everywhere else.

## Agent Rules

When an agent needs a dependency, binary, or script:

1. Detect the ecosystem and project package manager first.
2. Use the command matrix exactly.
3. Never "simplify" instructions back to npm/pip because those commands are
   more familiar.
4. If the canonical tool is missing, remediate the environment through devbox
   or the project's documented toolchain path. Do not silently fall back to
   npm/pip inside a project that forbids them.
5. Scan generated documentation and scripts for forbidden command forms
   before committing.

## Anti-Patterns

- **npm-shaped instructions in a pnpm workspace** — especially
  `npm install <pkg>` as a substitute for `pnpm add <pkg>`.
- **npx muscle memory** — using `npx` for either workspace binaries or
  ad-hoc execution instead of `pnpm exec` / `pnpm dlx`.
- **Bare pip mutation** — using `pip install` or `pip uninstall` in a
  uv-managed environment.
- **Global tool drift** — installing CLI tools globally rather than through
  the workspace or an ad-hoc runner.
- **Silent fallback** — treating npm/pip as acceptable when pnpm/uv is
  missing instead of fixing the environment.

## Related Concepts

- [Multi-Language Devbox](multi-language-devbox.md) — devbox provides system
  tools while native package managers own language libraries.
- [Devbox Broken Override](devbox-broken-override.md) — exceptional fallback
  behavior when the devbox environment itself cannot build.
- [Shell Scripting Best Practices](shell-scripting-best-practices.md) —
  scripts should detect and resolve tools deliberately rather than assuming
  host installs.
- [pnpm and Nx Monorepo](https://github.com/levonk/skills-releases/blob/main/knowledge/typescript-monorepo-best-practices/pnpm-nx-monorepo.md) —
  detailed pnpm workspace, catalog, Nx, and `pnpm dlx`/`pnpm exec` rules.
- [pyproject.toml as Single Source of Truth](https://github.com/levonk/skills-releases/blob/main/knowledge/python-services-practices/pyproject-toml-manifest.md) —
  Python dependency declaration and manifest ownership.
- [Standalone Scripts (PEP 723)](https://github.com/levonk/skills-releases/blob/main/knowledge/python-services-practices/standalone-scripts.md) —
  `uv run --script` for dependency-declaring Python scripts.

# Tool-Substitution Table

When the subagent reaches for a tool, it must use the sanctioned form. The
"Disallowed / Wrong" column lists tools that are either not present on the
system, not permitted by the project's universal contracts, or known to
cause problems (e.g., `npx` fetching unvetted packages, `grep` being slow
and noisy on large repos).

## Package runners (host / pnpm workspace)

| Disallowed / Wrong | Sanctioned | Notes |
|---|---|---|
| `npx <pkg>` | `pnpm dlx <pkg>` | Default on host and in any pnpm workspace. |
| `npm exec <cmd>` | `pnpm exec <cmd>` | For binaries already installed in the workspace. |
| `npm run <script>` | `pnpm <script>` | Or `pnpm run <script>` if ambiguous. |
| `npm install <pkg>` | `pnpm add <pkg>` | `npm install` with a package argument mutates dependencies; the pnpm equivalent is `pnpm add`, not bare `pnpm install`. |
| `npm install --save-dev <pkg>` / `npm install -D <pkg>` | `pnpm add -D <pkg>` | |
| `npm uninstall <pkg>` | `pnpm remove <pkg>` | |
| `npm install` (no package argument) | `pnpm install` | Install locked workspace dependencies. |
| `npm ci` | `pnpm install --frozen-lockfile` | |
| `yarn dlx <pkg>` | `pnpm dlx <pkg>` | |
| `yarn <script>` | `pnpm <script>` | |
| `bunx <pkg>` (on host) | `pnpm dlx <pkg>` | `bunx` is container-only. |
| `bun x <pkg>` (on host) | `pnpm dlx <pkg>` | |

Do not carry npm's `--` argument separator into pnpm script calls. pnpm passes
a literal `--` through to the script; write `pnpm test --run`, not
`pnpm test -- --run`.

## Package runners (inside a Docker container)

| Disallowed / Wrong | Sanctioned | Notes |
|---|---|---|
| `pnpm dlx <pkg>` (in container) | `bunx <pkg>` | Do not install pnpm merely for ad-hoc execution in a container. Build-time dependency installation is a separate axis and may use pnpm when workspace/catalog fidelity requires it. |
| `npx <pkg>` (in container) | `bunx <pkg>` | |
| `npm install` (in container) | `bun install` | If the container uses bun. |

## Python package and script execution

| Disallowed / Wrong | Sanctioned | Notes |
|---|---|---|
| `pip install <pkg>` | `uv venv --allow-existing .venv && uv pip install <pkg>` | Pip-compatible virtualenv mutation uses uv; create/reuse the project venv first. Do not invoke bare pip. In uv-managed application projects, use `uv sync`/`uv add` instead. |
| `python -m pip install <pkg>` | `uv venv --allow-existing .venv && uv pip install <pkg>` | |
| `pip uninstall <pkg>` | `uv pip uninstall <pkg>` | Assumes the same uv-managed virtualenv. |
| `pipx run <pkg>` | `uvx <pkg>` | Ad-hoc Python package execution. |
| `pip install <deps> && python3 <script>` | `uv run --script <script>` | PEP 723 dependencies belong in the script metadata. |
| editing only the environment in a uv-managed project | `uv add <pkg>` / `uv remove <pkg>` / `uv sync` | Keep `pyproject.toml` and the lockfile authoritative. |

## Search and file tools

| Disallowed / Wrong | Sanctioned | Notes |
|---|---|---|
| `grep <pat>` (shell) | The agent's `grep` tool | The agent tool is permission-optimized. |
| `egrep` / `fgrep` | The agent's `grep` tool | |
| `rg <pat>` (shell, when on host) | The agent's `grep` tool | Prefer the agent tool; fall back to `rg` only when the agent tool is unavailable. |
| `find <dir> -name <pat>` | The agent's `find_file_by_name` tool | |
| `cat <file>` / `head -n` / `sed -n 'Np'` | The agent's `read` tool | |
| `mv <committed-file>` | `git mv <committed-file>` | Per the repo's universal contract. |

## Project environment wrappers

| Disallowed / Wrong | Sanctioned | Notes |
|---|---|---|
| Direct `<cmd>` in a devbox project | `just <recipe>` | `just` auto-detects devbox via `_devbox` helper. Only use `devbox run -- <cmd>` for commands not covered by a just target. |
| `rtk <cmd>` directly | `devbox run -- rtk <cmd>` | `rtk` is only available inside devbox. |
| `devbox run -- just <recipe>` | `just <recipe>` | Redundant — `just` auto-detects devbox. |
| Claiming "devbox not found" | Add nix paths to `PATH` first | See [diagnosing-tool-not-found.md](diagnosing-tool-not-found.md). |

## Ansible (infrahub and similar)

| Disallowed / Wrong | Sanctioned | Notes |
|---|---|---|
| `ansible-vault edit` (in subagent) | Escalate to user with the generated-secret vault handoff | Subagents have no interactive TTY. The escalation must include the exact key name, a complete generation command (prefix/length/format), the expanded vault path, proof of a non-destructive canonical `main`/`master` vault refresh, and the full containerized edit command with the vault directory mounted. |
| Decrypt → edit → re-encrypt manually | Escalate to user | Corruption risk. |

## See Also

- [diagnosing-tool-not-found.md](diagnosing-tool-not-found.md) — what to do
  when a tool isn't on `PATH` and the sanctioned alternative isn't obvious
- [principle.md](principle.md) — the persist-before-reporting discipline

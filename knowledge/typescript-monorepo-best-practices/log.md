# Directory Update Log

## 2026-12-13

* **Update**: Expanded [pnpm-nx-monorepo.md](pnpm-nx-monorepo.md) with an
  exact pnpm command matrix: `pnpm add` / `pnpm add -D` / `pnpm remove` for
  dependency mutation, `pnpm install` for locked workspace installation,
  and `pnpm <script>` for package scripts. The page already
  prohibited `npx`/`bunx`/`yarn dlx`; it now also explicitly prohibits
  npm-shaped dependency and script commands inside pnpm workspaces and
  requires translation of upstream npm documentation before copying it.
* **Update**: Cross-linked the new
  [dev-environment package-manager command discipline](https://github.com/levonk/skills-releases/blob/main/knowledge/dev-environment-practices/package-manager-command-discipline.md)
  concept and updated [index.md](index.md) and [overview.md.tmpl](overview.md.tmpl).
* **Update**: Corrected [linter-zero-tolerance.md](linter-zero-tolerance.md)
  so the recommended `validate` script uses `pnpm lint` / `pnpm type-check` /
  `pnpm test` directly. The conversion also drops npm's `--` argument
  separator because pnpm passes a literal `--` through to scripts.
* **Update**: Scoped the container exception in
  [pnpm-nx-monorepo.md](pnpm-nx-monorepo.md) to ad-hoc package execution.
  `bunx` remains the container ad-hoc runner, while build-time dependency
  installation may use pnpm in Node/Nx builder images when workspace/catalog
  fidelity requires it.

## 2026-08-04

* **Update**: Rewrote the Next.js/Turbopack section of
  [explicit-file-extensions.md](explicit-file-extensions.md) from
  "Framework Exception" to **"Forced Workaround"** framing. The
  original framing validated `.ts` as a legitimate choice for Next.js;
  the corrected framing makes clear that `.ts` is **never the right
  answer** — Next.js apps are forced to use it because Turbopack is
  broken. Added a **support matrix table** showing Turbopack is the
  lone outlier (every other tool — `tsc`, Node.js, webpack, Vite,
  Vitest — supports `.mts`). Added a "When the issue is fixed, migrate
  back to `.mts`" callout with a direct link to
  [#82945](https://github.com/vercel/next.js/issues/82945). Renamed
  "What to Use Instead" → "What Next.js Apps Must Do (Temporary)" and
  "When the Exception Does NOT Apply" → "Where the Workaround Does NOT
  Apply" to reinforce the temporary nature. The root cause details
  (Turbopack lacks `resolve.extensionAlias` parity, server/client
  boundary breaks, Node.js builtins leak, TypeScript warns against
  `.mts` in bundler projects) and ESLint glob exception config are
  unchanged. Triggered by user feedback that the original framing
  made `.ts` look like a sanctioned choice rather than tech debt.

## 2026-08-02

* **Ingest**: Created
  [build-tool-selection.md](build-tool-selection.md) — documents the
  three-layer TypeScript build tool model: `tsc --noEmit` for type-checking
  (always in CI, never for bundling), **tsup** for library bundling
  (esbuild speed + `.d.ts` generation in one step, ESM+CJS multi-format
  output), and **Rolldown** for application/CLI bundling (Rust-based,
  Rollup-compatible plugin API, esbuild-level speed, powers Vite 8+).
  Includes the decision matrix (library → tsup, app/CLI → Rolldown,
  type-check → tsc), combined CI workflow, migration paths (tsc→tsup for
  libraries, Rollup→Rolldown for apps), and the `tsgo` note (faster tsc
  preview, same layer when stable). Sourced from the Rolldown 1.0
  announcement, tsup docs, and TypeScript compiler docs. Added to
  [index.md](index.md). Cross-linked from
  [pnpm-nx-monorepo.md](pnpm-nx-monorepo.md),
  [explicit-file-extensions.md](explicit-file-extensions.md), and
  [javascript-typescript-fundamentals.md](javascript-typescript-fundamentals.md)
  Related Concepts. Triggered by a user query that initially referenced a
  non-existent "Togo" bundler — corrected to Rolldown (the real Rust-based
  Rollup successor) after source verification.

## 2026-07-30

* **Ingest**: Created
  [parallel-export-collisions.md](parallel-export-collisions.md) — documents
  the failure mode where parallel subagents independently choose export
  names and modify barrel files (`src/index.ts`), colliding on merge
  (TS2308 errors, barrel file merge conflicts). Prevention: forbid
  subagents from modifying barrel exports — the orchestrator reconciles
  exports during merge with full visibility into every story's chosen names.
  Resolution: rename the newer module's colliding symbol with a
  module-specific prefix (`FetchFn` → `ActorFetchFn`). Includes the merge
  reconciliation protocol, the "which symbol to rename" decision table, and
  the "when parallel dispatch is not safe" guidance. Sourced from the
  seodata-execute workflow (commit 2c23734) and the execute-upsert skill's
  parallel-dispatch reference. Added to [index.md](index.md) and
  [overview.md](overview.md.tmpl) table.

## 2026-07-28

* **Cross-link**: Added a Related Concepts entry in
  [pnpm-nx-monorepo.md](pnpm-nx-monorepo.md) pointing to the new
  [Nx Monorepo Docker Patterns](https://github.com/levonk/skills-releases/blob/main/knowledge/container-best-practices/nx-monorepo-docker-patterns.md)
  concept in the `container-best-practices` bundle. The new page applies this
  bundle's `npx`/`bunx`/`pnpm exec` rule to Docker builds and documents the
  pnpm-sidecar shared store pattern for monorepo container builds.

## 2026-07-26
* **Migration**: Migrated `## Citations` body sections to `sources` frontmatter with stable `id` attributes per OKF v0.2 §13.1.
* **Migration**: Migrated bundle from OKF v0.1 to OKF v0.2 — bumped `okf_version` in index.md, migrated `# Citations` body sections to `sources` frontmatter with footnote attribution per §13.1, migrated `timestamp` to `generated` (typescript-monorepo only).

## 2026-07-23

* **Ingest**: Created a new concept page
  [pnpm-supply-chain.md](pnpm-supply-chain.md) covering five pnpm supply-chain
  hardening features not previously in the bundle: `overrides` (transitive dep
  CVE remediation), `patchedDependencies` / `pnpm patch` (install-time patches
  with the GHSA-rxhj-4m44-96r4 path-traversal advisory warning and patch hygiene
  rules), `onlyBuiltDependencies` (postinstall script allowlist, defense
  against the Shai-Hulud npm worm), `.pnpmfile.mjs` hooks (`readPackage`,
  `afterAllResolved`, `beforePacking`), and `packageExtensions` (fixing broken
  upstream peer dep declarations). Documents the pnpm 11 silent-ignore
  regression for `pnpm.overrides`/`pnpm.patchedDependencies` in `package.json`
  (issue #11536). Added to [index.md](index.md). Cross-linked from
  [pnpm-nx-monorepo.md](pnpm-nx-monorepo.md) Related Concepts.
* **Update**: Added a "Workspace Mechanics" subsection to
  [pnpm-nx-monorepo.md](pnpm-nx-monorepo.md) covering `sharedWorkspaceLockfile`,
  `saveWorkspaceProtocol`, and `injectWorkspacePackages` /
  `dependenciesMeta[].injected` (with a per-package inject example and
  guidance on when to inject vs symlink).
* **Fix**: Removed the stale `.test.ts` exception from
  [explicit-file-extensions.md](explicit-file-extensions.md) line 43. Tests
  must use `.test.mts` per [vitest-testing.md](vitest-testing.md) and the
  `job-aide/test-files-explicit-extension` ESLint rule — `.test.ts` was listed
  as an exception to the `.ts` ban but was never actually allowed by the test
  extension rule. Added a cross-link to vitest-testing.md for clarity.
* **Rule**: Established **pnpm catalogs (`catalog:` protocol) as the mandatory
  standard** for external dependency version management across all pnpm
  monorepos. Added a new "Catalogs: Centralize External Dependency Versions"
  section to [pnpm-nx-monorepo.md](pnpm-nx-monorepo.md) covering: the
  `catalog:` / `catalog:default` / `catalog:<name>` protocol with
  `pnpm-workspace.yaml` examples, the **anti-pattern that `"*"` does NOT
  inherit from root** (it resolves to the latest registry release — a common
  misconception), `catalogMode: strict` enforcement (refuses `pnpm add`
  outside the catalog), the `catalog:` vs `workspace:` decision table
  (external vs internal deps), and the `pnpm dlx codemod pnpm/catalog`
  migration path. Updated the Failure Mode list (added version drift + the
  `"*"` misconception as failure mode 6), Rationale, Consequences,
  Migration (added step 11), and Citations (added pnpm Catalogs docs).
  Updated [index.md](index.md) to surface the catalog rule in the concept
  blurb. Updated [overview.md](overview.md.tmpl) lifecycle diagram and
  table to include `catalog:`. Added a row to the canonical tech-stack
  table include (`src/current/includes/tech-stack-table.md.tmpl`) so every
  overview that includes it inherits the catalog standard. Triggered by a
  user query that initially assumed `"*"` inherits from root — corrected
  the premise and ingested the actual pnpm feature (`catalog:`) as the
  standard instead.

## 2026-07-18

* **Rule**: Added a hard "NEVER `npx`/`bunx`/`yarn dlx` — always `pnpm dlx` or
  `pnpm exec`" section to [pnpm-nx-monorepo.md](pnpm-nx-monorepo.md) with a
  decision table and before/after examples. The rule is absolute on the host
  and inside pnpm workspaces — no exceptions, including when contributing to
  upstream projects that use bun or yarn. **Container exception**: inside a
  Docker container, use `bunx <pkg>` and never install pnpm in a container.
  Replaced every prescriptive `npx`/`bunx` reference in this bundle with
  `pnpm dlx` (ad-hoc packages) or `pnpm exec` (workspace binaries). Added
  matching rows to the canonical tech-stack table include
  (`src/current/includes/tech-stack-table.md.tmpl`) — one for host/pnpm-workspace
  use, one for container use — so every overview that includes it inherits
  both rules. Updated [index.md](index.md) to surface the rule in the concept
  blurb.

## 2026-07-18

* **DRY**: Converted [overview.md](overview.md.tmpl) to `overview.md.tmpl` and
  added `{{{ include "includes/tech-stack-table.md" . }}}` so the canonical
  tech-stack choices table (Nx, pnpm, Vitest, ESLint+antfu, no Prettier/Turbo/
  Jest/Biome) is inlined from a single source of truth at
  `src/current/includes/tech-stack-table.md.tmpl`. When a choice changes, update
  that one include file and every overview that includes it stays in sync at
  build time. The build output remains `overview.md` (`.tmpl` stripped).

## 2026-07-17

* **Ingest**: Ingested ADR-20260419001 (Use Nx for Monorepo Build Orchestration),
  which supersedes ADR-20251106001 (pnpm + Turborepo). Renamed
  [pnpm-turborepo-monorepo.md](pnpm-nx-monorepo.md) →
  [pnpm-nx-monorepo.md](pnpm-nx-monorepo.md) and rewrote it to document Nx as
  the unified polyglot build orchestrator (JavaScript, Docker, Python, Rust),
  keeping pnpm as the package manager. Updated [overview.md](overview.md),
  [index.md](index.md), and cross-references in
  [vitest-testing.md](vitest-testing.md),
  [app-naming-convention.md](app-naming-convention.md), and
  [package-naming-convention.md](package-naming-convention.md) to reflect the
  turbo→nx migration.

## 2026-07-17

* **Update**: Added [monorepo-structure.md](monorepo-structure.md) to complete the concept pages referenced in [index.md](index.md).

## 2026-07-17

* **Initialization**: Created the `typescript-monorepo-best-practices` knowledge bundle as an OKF v0.1 knowledge base, sourced from real findings in the job-aide monorepo.
* **Creation**: Established [index.md](index.md) directory listing and [overview.md](overview.md) synthesis covering the full TypeScript monorepo practice set.
* **Creation**: Added 8 concept pages sourced from job-aide `.devin/rules`, `internal-docs/adr`, and ESLint config documentation.
  - [explicit-file-extensions.md](explicit-file-extensions.md) — `.mts`/`.cts`/`.tsx`/`.mjs`/`.cjs`/`.d.ts` usage; banned ambiguous `.ts` and `.js`
  - [path-alias-safety.md](path-alias-safety.md) — explicit category-based aliases instead of bare `@/*`
  - [eslint-composition-api.md](eslint-composition-api.md) — three patterns for `@job-aide/tools-lint-eslint-config`
  - [pnpm-nx-monorepo.md](pnpm-nx-monorepo.md) — pnpm workspaces, `workspace:*`, Nx polyglot task orchestration (originally Turborepo, migrated per ADR-20260419001)
  - [vitest-testing.md](vitest-testing.md) — `.test.mts` extension, project-based unit/integration testing
  - [package-naming-convention.md](package-naming-convention.md) — `packages/{active|icebox}/{category}/{platform}/{domain}/{package-name}/{language}`
  - [app-naming-convention.md](app-naming-convention.md) — `apps/{status}/{product-suite}/{app-name}/{platform}/{language}`
  - [code-style.md](code-style.md) — double quotes, 2-space indent, semicolons, kebab-case, `type` over `interface`
  - [monorepo-structure.md](monorepo-structure.md) — active vs icebox, core/features/services/ui/tools categories, node/web/shared platforms

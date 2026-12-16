---
type: Synthesis
title: Frontend Stack Practices Overview
description: Synthesis of frontend stack practices — explicit file extensions, path alias safety, ESLint composition API, Vitest testing, code style conventions, HTMX hypermedia-first interaction design, micro-interaction feedback patterns, and cross-platform client image loading (Android, iOS, Web, Flutter, React Native, Desktop) for TypeScript/React and mobile projects.
tags: [typescript, react, eslint, vitest, frontend, micro-interactions, overview, synthesis]
date:
  created: "2026-07-17"
  knowledge-basis: "2026-10-22"
  last-used: "2026-10-22"
sources:
  - id: adr-20251019001-explicit-file-extensions
    resource: "internal-docs/adr/adr-20251019001-explicit-file-extensions.md"
    title: "job-aide"
  - id: adr-20251019002-path-alias-safety
    resource: "internal-docs/adr/adr-20251019002-path-alias-safety.md"
    title: "job-aide"
  - id: adr-20251019003-plugin-composition-api
    resource: "internal-docs/adr/adr-20251019003-plugin-composition-api.md"
    title: "job-aide"
  - id: adr-20251106002-vitest-for-testing
    resource: "internal-docs/adr/adr-20251106002-vitest-for-testing.md"
    title: "levonk-base-boilerplate"
  - id: medium-android-image-loading-libraries-2024
    resource: "https://medium.com/intuition/android-image-loading-libraries-glide-picasso-fresco-and-coil-f8a61008aeb9"
    title: "Android Image Loading Libraries — Sandeep Kella, April 2024"
  - id: coil-kt-github
    resource: "https://github.com/coil-kt/coil"
    title: "Coil (coil-kt/coil) — v3.5.0 June 2026"
  - id: kingfisher-github
    resource: "https://github.com/onevcat/Kingfisher"
    title: "Kingfisher (onevcat/Kingfisher) — v8.10.0 June 2026"
  - id: expo-image-docs
    resource: "https://docs.expo.dev/versions/latest/sdk/image/"
    title: "expo-image — Expo SDK documentation"
  - id: bumptech-glide-github
    resource: "https://github.com/bumptech/glide"
    title: "Glide (bumptech/glide) — v5.0.9 July 2026"
  - id: facebook-fresco-github
    resource: "https://github.com/facebook/fresco"
    title: "Fresco (facebook/fresco) — v3.7.0 June 2026"
  - id: square-picasso-github
    resource: "https://github.com/square/picasso"
    title: "Picasso (square/picasso) — deprecated"
  - id: nuke-github
    resource: "https://github.com/kean/Nuke"
    title: "Nuke (kean/Nuke) — latest July 2026"
  - id: sdwebimage-github
    resource: "https://github.com/SDWebImage/SDWebImage"
    title: "SDWebImage (SDWebImage/SDWebImage) — v5.21.7 Feb 2026"
  - id: mdn-loading-lazy
    resource: "https://developer.mozilla.org/en-US/docs/Web/HTML/Element/img#loading"
    title: "MDN — native loading=lazy attribute"
  - id: nextjs-image-docs
    resource: "https://nextjs.org/docs/app/api-reference/components/image"
    title: "Next.js Image component documentation (v4)"
  - id: sharp-github
    resource: "https://github.com/lovell/sharp"
    title: "sharp (lovell/sharp) — v0.35.3 June 2026"
  - id: cached-network-image-ce
    resource: "https://pub.dev/packages/cached_network_image_ce"
    title: "cached_network_image_ce — pub.dev, v4.10.0 July 2026"
  - id: tauri-plugin-redb-cache
    resource: "https://github.com/tauri-apps/tauri-plugin-redb-cache"
    title: "tauri-plugin-redb-cache — v0.1.2"
  - id: typeui-micro-interactions
    resource: "https://www.typeui.sh/micro-interactions"
    title: "TypeUI — Micro Interactions catalog (113 interactions, 11 categories)"
---

---
description: STE100-inspired Simplified Technical English guidelines for technical prose output — active voice, short sentences, one-word-one-meaning, imperative for instructions
---

### Simplified Technical English (STE100-Inspired)

This artifact produces technical English (instructions, procedures, descriptions,
reference documentation). Apply these STE100-inspired guidelines to all technical
prose output so the result is unambiguous, translatable, and easy to read for
non-native speakers and for AI agents that must execute the steps precisely.

These are **STE-inspired guidelines**, not the full ASD-STE100 vocabulary
restriction. Domain terms (Dockerfile, pnpm, devbox, Nx, etc.) are permitted
when they are the correct technical term — STE100's 1000-word approved
vocabulary is too narrow for this domain. The goal is the *clarity discipline*
of STE100, not its word list.

For the full writing rules, before/after examples, and the approved-words
reference, see the
[Simplified Technical English](https://github.com/levonk/skills-releases/blob/main/knowledge/simplified-technical-english/simplified-technical-english.md)
and
[Detailed Guide](https://github.com/levonk/skills-releases/blob/main/knowledge/simplified-technical-english/detailed-guide.md)
concept pages in the `simplified-technical-english` knowledge bundle. The
bundle is the canonical, publicly-reachable home for these guidelines; this
include is the build-time gist that gets inlined into skills and other
bundles.

#### Core Principles

1. **One word, one meaning.** Pick one term for each concept and use it
   everywhere. Do not alternate between "image" and "container image" and
   "docker image" for the same thing. Pick one, define it once, reuse it.

2. **Short sentences.** Keep procedural sentences under 20 words. Keep
   descriptive sentences under 25 words. Split long sentences into two.

3. **Active voice.** Write "The build copies the file" not "The file is copied
   by the build." The actor does the action. Passive voice hides who does what
   and is the single largest source of ambiguity in technical prose.

4. **Imperative mood for instructions.** Write "Run the tests" not "You should
   run the tests" or "The tests should be run." Instructions tell the reader
   (or agent) what to do, directly.

5. **One topic per sentence.** One idea per sentence. Do not chain unrelated
   clauses with "and" or "while." If a sentence has two ideas, split it.

6. **Consistent verb forms.** Use the same verb for the same action across the
   document. If you "run" a script in section 1, do not "execute" it in
   section 2. Pick one verb per action and keep it.

7. **Approved modifiers only.** Avoid decorative adjectives and adverbs
   ("very", "extremely", "simply", "just"). Keep modifiers that carry
   information ("non-root", "read-only", "idempotent"). Drop modifiers that
   carry only emphasis.

8. **Define every acronym on first use.** Write "Continuous Integration (CI)"
   on first use, then "CI" thereafter. Never assume the reader knows the
   acronym.

9. **No em dashes.** Do not use em dashes (—). Use commas or parentheses
   instead. AI overuses em dashes for dramatic pauses and parenthetical
   asides. See the
   [AI Writing Tells](https://github.com/levonk/skills-releases/blob/main/knowledge/simplified-technical-english/ai-writing-tells.md)
   concept page for the full rationale.

#### AI Writing Tells

AI-generated text has recognizable overuse patterns that survive the clarity
rules above. A sentence can be active, short, and one-topic-per-sentence and
still read as AI slop. The tells include: negative parallelism ("It's not X,
it's Y"), magic adverbs ("quietly", "deeply"), "delve" and friends, "tapestry"
and "landscape", anaphora abuse, tricolon abuse, "Here's the kicker", false
vulnerability, grandiose stakes inflation, fractal summaries, signposted
conclusions, and more. For the full catalog and self-check, see the
[AI Writing Tells](https://github.com/levonk/skills-releases/blob/main/knowledge/simplified-technical-english/ai-writing-tells.md)
concept page in the `simplified-technical-english` knowledge bundle. When
rewriting existing AI-sounding text, apply the two-pass method (remove the
tells, then rebuild structure at ~80% of ASD-STE100 while keeping every
fact) in the
[STE80 Rewrite Method](https://github.com/levonk/skills-releases/blob/main/knowledge/simplified-technical-english/ste80-rewrite-method.md)
concept page.

#### What Counts as Technical English

Apply these guidelines to:

- Procedural instructions ("Run `just build`", "Add the user to the group")
- Descriptions of failure modes, symptoms, and practices
- Reference documentation and concept pages
- Checklists and review guidance
- Synthesis and overview prose in knowledge bundles

Do **not** apply these guidelines to:

- Code, commands, and file paths (those have their own syntax)
- Frontmatter and structured data (YAML, JSON)
- Diagrams and their source syntax (Mermaid, PlantUML)
- Business communication, marketing copy, or creative content
- Log entries and change logs (those are append-only records)

#### Quick Self-Check

Before finishing a piece of technical prose, run this checklist:

- [ ] Is every sentence under 25 words? (Procedural: under 20.)
- [ ] Is every sentence active voice? (Or is the passive voice intentional and
      necessary?)
- [ ] Are instructions in imperative mood?
- [ ] Does each technical term have one and only one form in this document?
- [ ] Is every acronym defined on first use?
- [ ] Are decorative modifiers removed?
- [ ] Does each sentence carry one topic?
- [ ] Are em dashes avoided? (Use commas or parentheses instead.)
- [ ] Is the prose free of AI writing tells? (Negative parallelism, anaphora
      abuse, tricolon abuse, "delve", "tapestry", "Here's the kicker", fractal
      summaries, signposted conclusions. See the AI Writing Tells concept page.)

If any answer is "no," revise before publishing.



# Frontend Stack Practices Overview

This bundle documents practices for the TypeScript/React frontend stack and
cross-platform client image loading. Each concept was extracted from real
project ADRs and verified 2026 research — the standards that ensure consistent
module systems, safe imports, flexible linting, unified testing, hypermedia-first
interaction design, and correct image loading library selection across all
client platforms.

## The Frontend Stack

```
file-extensions → path-aliases → eslint-config → testing → code-style → interaction-model → micro-interactions → image-loading
```

| Phase | Practice | Prevents |
|-------|----------|----------|
| Modules | [Explicit File Extensions](explicit-file-extensions.md) | Ambiguous module system, tooling confusion, ESM/CJS errors |
| Imports | [Path Alias Safety](path-alias-safety.md) | npm scope conflicts, import confusion, monorepo ambiguity |
| Linting | [ESLint Composition API](eslint-composition-api.md) | Rigid configs, forced forks, plugin divergence |
| Testing | [Vitest Testing Framework](vitest-testing-framework.md) | Slow tests, Jest config complexity, fragmented test runners |
| Style | [Code Style Conventions](code-style-conventions.md) | Inconsistent formatting, style debates, mixed conventions |
| Interaction | [HTMX Hypermedia-First](htmx-hypermedia-first.md) | SPA complexity for CRUD UIs, duplicated client state, heavier payloads |
| Interaction | [Micro-Interactions](micro-interactions.md) + [Patterns](micro-interaction-patterns.md) | Dead-feeling UI, unclear state changes, gratuitous or missing feedback |
| Images | [Android Image Loading](android-image-loading.md) | OOM crashes, janky scrolling, deprecated library usage |
| Images | [iOS Image Loading](ios-image-loading.md) | Memory spikes, ObjC/Swift mismatch, missing SwiftUI support |
| Images | [Cross-Platform Image Loading](cross-platform-image-loading.md) | Unmaintained libraries, missing native standards, memory leaks |

## Canonical Tech-Stack Choices

The following table is the single source of truth for tech-stack choices across
this bundle. Individual concept pages deep-dive on the rationale; this table is
kept in sync via the templater at build time.

> **Single source of truth.** When a choice changes, update this table once.
> Every knowledge file that includes it stays in sync automatically at build
> time. Do not restate these choices in individual knowledge files — include
> this table or link to it instead.
>
> This table records the *what* — use this, don't use this, with exceptions
> where they matter. For the *why* (decision process, risk hierarchy,
> alternatives considered, timeline estimates), see the footnotes at the bottom.

| Category | Concern | Use | Don't use | Exceptions |
|----------|---------|-----|-----------|------------|
| build | Build orchestrator | **Nx** | Turborepo, Bazel, Pants | — |
| build | Task runner | **just** (justfile) | Makefiles, npm scripts, custom shell scripts | — |
| build | Development environment (system tools) | **devbox** (Nix-backed) + direnv | brew/apt/system npm/pip for system tools, raw Nix flakes, mise | Language-native package managers (pnpm/cargo/uv) remain canonical for language libraries — never install language deps via devbox |
| node | Package manager | **pnpm** | npm, yarn, bun | — |
| node | Dependency mutation, install, and scripts | **`pnpm add <pkg>`** / **`pnpm add -D <pkg>`** / **`pnpm remove <pkg>`** / **`pnpm install`** / **`pnpm <script>`** | `npm install <pkg>`, `npm uninstall <pkg>`, `npm ci`, `npm run <script>` | Translate upstream npm docs before copying them. See `dev-environment-practices/package-manager-command-discipline.md` |
| node | External dependency version management (monorepo) | **`catalog:` protocol** (versions centralized in `pnpm-workspace.yaml`, `catalogMode: strict`) | Hardcoded version ranges duplicated across sub-package `package.json` files, `"*"` (resolves to latest registry release — does NOT inherit from root) | `workspace:*` remains for internal workspace packages; `catalog:` is for external registry deps. See `typescript-monorepo-best-practices/pnpm-nx-monorepo.md` |
| node | Ad-hoc package execution (host / pnpm workspace) | **`pnpm dlx <pkg>`** (for packages not installed) or **`pnpm exec <cmd>`** (for workspace-installed binaries) | `npx`, `bunx`, `yarn dlx`, `bun x` | None — `pnpm dlx`/`pnpm exec` always, even when contributing to upstream projects that use a different package manager |
| node | Test runner (TypeScript) | **Vitest** | Jest, Mocha/Chai, Playwright Test Runner | Playwright is still used for E2E browser automation — just not as the primary test runner |
| node | Type-checking (CI) | **`tsc --noEmit`** | Bundler-only builds (esbuild/Rolldown strip types without checking) | Non-negotiable — always run alongside any bundler. See `typescript-monorepo-best-practices/build-tool-selection.md` |
| node | Library bundler (npm packages) | **tsup** (esbuild wrapper + `.d.ts` via tsc) | `tsc` alone (no tree-shaking/minification/multi-format), esbuild directly (no `.d.ts`), Rollup (slower, more config) | For publishable libraries needing ESM+CJS+`.d.ts`. See `typescript-monorepo-best-practices/build-tool-selection.md` |
| node | Application/CLI bundler | **Rolldown** (Rust, Rollup-compatible API, powers Vite 8+) | Rollup (10-30x slower), webpack (complex), esbuild for apps (limited plugin API) | Vite 8+ uses Rolldown as its bundled backend — no separate config needed for Vite projects. See `typescript-monorepo-best-practices/build-tool-selection.md` |
| node | Linter | **ESLint** (`@antfu/eslint-config` + `@job-aide/tools-lint-eslint-config`) | Biome, XO | — |
| node | Formatter | **ESLint stylistic rules** (via antfu) — no separate formatter | Prettier, Biome | — |
| node | ORM (TypeScript) | **Drizzle ORM** | Prisma, Kysely, raw SQL | — |
| python | Ad-hoc package execution (Python, packages) | **`uvx <pkg>`** | `pip install` at runtime, `python -m pip install` in scripts, `pipx run` | Use `uvx` for one-off package execution; `uv run --script` for PEP 723 inline-metadata scripts. When `uv` is not on PATH inside a managed project, fix the toolchain path (usually devbox) rather than silently falling back to bare pip |
| python | Pip-compatible environment mutation | **`uv pip install <pkg>`** / **`uv pip uninstall <pkg>`** | `pip install <pkg>`, `python -m pip install <pkg>`, `pip uninstall <pkg>` | Lower-level interface for explicitly managed virtualenvs. For uv-managed pyproject projects, prefer `uv add`/`uv remove` and `uv sync` so the manifest and lockfile stay authoritative. See `dev-environment-practices/package-manager-command-discipline.md` |
| python | Ad-hoc script execution (Python, PEP 723) | **`uv run --script <file>`** | `python3 <file>` (when deps are pre-installed), `pip install` + `python3 <file>` | The PEP 723 `# /// script` block is a comment to `python3`, so `python3 script.py` works if deps are already installed. `uv run --script` provisions deps automatically. See `python-services-practices/standalone-scripts.md` |
| python | Python orchestration | **nox** | Bazel, Pants | — |
| rust | Ad-hoc package execution (Rust) | **`cargo binstall -y <pkg>`** (prebuilt binaries) | `cargo install <pkg>` (source build, slow), `rustup component add` | `cargo binstall` fetches prebuilt binaries — much faster than `cargo install`. Use `cargo install` only when binstall has no package for the target. Resolve via `cli-tool-discovery.sh --runner rust` |
| rust | Dev edit-run loop (JIT) | **Relax** (`relax run` / `relax test --live` / `relax check` / `relax inspect <pid>` — makepad/relax live compiler + JIT, hot-patches saved edits into the running process) | Full `cargo build` + restart per dev iteration (state lost), `cargo watch`-style rebuild loops for stateful programs | Experimental — dev-loop only, no inherited rustc guarantees. `cargo build --release` remains the release path; `cargo test`/`cargo check`/`clippy`/`fmt` remain the CI gates. Not on crates.io — build `relax` from a kept source checkout. See `rust-development-practices/relax-jit-dev-loop.md` |
| go | Ad-hoc package execution (Go) | **`go install <pkg>@latest`** | `go get` (deprecated for binaries), manual `git clone` + `go build` | `go install <pkg>@version` is the canonical way to install a Go binary. Resolve via `cli-tool-discovery.sh --runner go` |
| shell | Test runner (shell / bash) | **bats-core** (`bats` executable, `bats-core` + `bats-support` + `bats-assert` + `bats-file` libraries) | Plain shell scripts masquerading as tests, `shunit2`, `shellcheck` used as a test runner, hand-rolled `test_*.sh` scripts with `set -e` and assertions | Ad-hoc one-line smoke checks (`script.sh && echo ok`) inside a Justfile are fine for smoke commands but do not count as a test suite; promote them to a `bats` file when they grow past one assertion |
| shell | Linter (shell / bash) | **shellcheck** (`shellcheck -x` for sourced scripts) | `sh -n` (syntax-only, no semantic checks), ignoring shell issues, relying on `set -e` alone | `shellcheck` is a static analyzer — it catches common shell bugs (unquoted variables, word-splitting, SC2086, etc.) but does not execute code. Not a replacement for `bats` behavior tests. Use `-x` to follow sourced scripts |
| shell | Formatter (shell / bash) | **shfmt** (default: `shfmt -i 2 -ci -bn` — 2-space indent, case indent, binary-next-line) | hand-rolling indentation, `bash -n` as a format check, editor-specific formatting | `shfmt` enforces consistent formatting (indentation, line breaks, spacing). Pairs with `shellcheck` — `shfmt` for format, `shellcheck` for semantics. Not a test runner |
| container | Ad-hoc package execution (inside a container) | **`bunx <pkg>`** | `npx`, `pnpm dlx`, `pnpm exec`, `yarn dlx` | Containers use bun as their runtime — do not install pnpm merely for ad-hoc execution. Applies to Dockerfiles, container entrypoint scripts, and any script that runs inside a container image. Build-time dependency installation is a separate axis and may use pnpm in Node/Nx builder images when workspace/catalog fidelity requires it |
| container | Container system packages | **Container's native package manager** (`apk` on Alpine, `apt-get` on Debian slim) or **bare container** (`scratch`/`distroless`) for static binaries | Installing system packages via npm/pip/cargo at runtime; baking dev toolchains into runtime images | Dev toolchains (`build-base`, gcc, make) belong in the builder stage only |
| container | Container runtime tooling | **Docker** — OrbStack on x86_64 Darwin, Docker Desktop on Windows, `dockerd` on Linux; platform-native on aarch64 Darwin | podman, colima | — |
| container | Container orchestration (local dev) | **k3s** | kind, minikube, microk8s, full k8s | — |
| container | Container orchestration (production) | **k8s** (full Kubernetes) | k3s, Docker Swarm, Nomad | — |
| deployment | Service deployment & configuration | **Ansible** (`community.docker` modules) | `docker compose` for deployment | `docker-compose.yml` is valid for sharing a deployable service externally (outside the org) where the recipient doesn't have the Ansible overhead |
| security | Auth provider | **better-auth** (passkey / organization / two-factor plugins) | Supabase Auth, Auth0, Clerk, Lucia | Auth method preference: passkey-first > passkey > Google/Apple OAuth > local password + 2FA > local password only; email always collected for recovery |
| data | Database (SaaS / multi-tenant OLTP) | **Supabase Postgres** with RLS via per-request session variables | PocketBase, SQLite-per-tenant, shared-schema Postgres without RLS, per-tenant Postgres clusters | — |
| data | Analytics / ETL sidecar | **Per-tenant SQLite export + DuckDB** | PocketBase as OLTP, direct analytics on production Postgres, per-tenant Postgres replicas | — |
| tooling | Environment variables & secrets | **varlock** + committed `.env.schema` | dotenv/dotenvx as the canonical loader, `.env.example` as the source of truth, plaintext committed secrets, agents reading `.env`/`.env.local` | Legacy `.env.example` files may remain in upstream/vendor projects while migrating. Use `varlock/auto-load` or framework integrations in code; use `varlock run -- <cmd>` where no integration exists. See `dev-environment-practices/varlock-env-schema-discipline.md` and `secrets-egress-security/varlock-agent-safe-secrets.md` |
| tooling | Ad-hoc runner resolution (all ecosystems) | **`cli-tool-discovery.sh --runner <python\|node\|rust\|go>`** | Hardcoding `uvx` / `pnpm dlx` / `cargo binstall` / `go install` in scripts | The runner mode pairs binary resolution with the canonical invocation. Returns JSON with `script`, `package`, `fallback`, and `recommendation` fields. Single source of truth for "how do I invoke an ad-hoc command in ecosystem X?" — `detect-package-manager.sh` delegates to it for the `runner` field |
| tooling | Code intelligence (text search) | **ripgrep** (fresh, no index) + **xgrep** (repeated queries, trigram index) + **fzf** (interactive fuzzy) | grep, find, skim | Per ADR-20260520001 §6×2 matrix rows 1, 4, 5 (filename, exact, fuzzy). ripgrep for one-off fresh searches; xgrep for 2–46× faster repeated queries; fzf for interactive selection |
| tooling | Code intelligence (semantic search) | **semble_rs** (hybrid BM25 + Model2Vec, ephemeral, single Rust binary) | qmd, Sourcegraph Cody | Per ADR-20260520001 §6. Ephemeral index rebuilt every run — zero config. Also provides `digest` for build/CI log compression (-99%) and `tree` for token-efficient codebase trees |
| tooling | Code intelligence (AST: indexed) | **CodeGraph** (single-project, auto-sync) + **Graphify** (multimodal: code + PDFs/docs/video) + **GitNexus** (multi-repo impact analysis) — run together per workload | Standardizing on one indexed AST tool for all workloads (each wins only 2 of 6 rounds — no universal winner; see ADR-20260520001 v3.0.0), building a unified wrapper (hides meaningful capability differences) | Per ADR-20260520001 v3.0.0 §4 AST Search / §5 AST Insights, "With index" row. These are indexed AST tools (persistent node/edge graph + MCP), not a separate modality. CodeGraph (MIT, file watcher 2s, single MCP tool, dynamic dispatch) for fresh single-project work. Graphify (MIT, Python, 36 langs, multimodal) when docs/PDFs/video link to code. GitNexus (⚠️ PolyForm NC — commercial license required for business use, 17 MCP tools, cross-repo) for multi-repo impact. See `software-architecture-essentials/indexed-ast-tools.md` for the sub-decision tree. Setup via the **dev-env-upsert** skill (manages devbox.json + .envrc + justfile as a coupled trio, file-type-aware detection-driven install of the right tool, folds indexing into `prime_impl` per the Standard Developer UX Flow). See `software-architecture-essentials/indexed-ast-tools.md` § Setup via dev-env-upsert. |
| mobile | Image loading (Android) | **Coil** (Kotlin/Compose, v3.5.0) | Picasso (deprecated by Square), Glide for new Kotlin/Compose projects, Fresco for non-memory-intensive apps | **Glide** (v5.0.9) for legacy View-based or image-heavy apps (galleries, e-commerce grids) — battle-tested 4-level cache, superior cache hit ratio. **Fresco** (v3.7.0) for memory-intensive feeds or very old devices — native memory management, bitmap recycling, progressive JPEGs. See `frontend-stack-practices/android-image-loading.md` |
| mobile | Image loading (iOS) | **Kingfisher** (Swift/SwiftUI, v8.10.0) | SDWebImage for new pure-Swift projects | **Nuke** for performance-critical or memory-constrained apps (40% lower memory footprint). **SDWebImage** (v5.21.7) only for legacy Objective-C codebases or when watchOS/tvOS/visionOS support is required. See `frontend-stack-practices/ios-image-loading.md` |
| mobile | Image loading (Flutter) | **cached_network_image_ce** (v4.10.0) | `cached_network_image` (original, unmaintained since Aug 2024 — memory leaks, 300+ open issues) | Drop-in replacement with 8x faster cache reads (sqflite → hive_ce). 99% API compatible. See `frontend-stack-practices/cross-platform-image-loading.md` |
| mobile | Image loading (React Native) | **expo-image** | `react-native-fast-image` (legacy), built-in `Image` (no persistent disk cache on Android) | Wraps SDWebImage (iOS) + Glide (Android). BlurHash/ThumbHash placeholders, WebP/AVIF, smooth transitions. See `frontend-stack-practices/cross-platform-image-loading.md` |
| frontend | Image loading (Web) | **Native `loading="lazy"`** + **`next/image`** (Next.js) + **sharp** (server-side) | JS lazy-loading libraries (browser-native standard replaces them) | `loading="lazy"` is universal (Chrome 77+, Firefox 121+, Safari 16.4+). `next/image` v4 defaults to AVIF. sharp v0.35.3 requires Node.js >= 20.9.0. Use unjs/ipx for image optimization service layer. See `frontend-stack-practices/cross-platform-image-loading.md` |
| desktop | Image loading (Tauri) | **tauri-plugin-redb-cache** (v0.1.2) | Custom ad-hoc caching without size limits | Two-tier caching (LRU memory + Redb persistent), automatic Zlib compression, cross-platform. See `frontend-stack-practices/cross-platform-image-loading.md` |

### Notable "considered and rejected" choices

- **Turborepo** — superseded by ADR-20260419001. JS-only; cannot cache or orchestrate Docker, Python, or Rust builds.
- **Jest** — replaced by Vitest per ADR-20251106002. Slower in ESM, complex TS/ESM config.
- **Plain shell scripts as tests** — rejected in favor of bats-core. Hand-rolled `test_*.sh` scripts with `set -e` and manual assertions give no fixture isolation, no parallel execution, no TAP output, no `setup`/`teardown` hooks, and silently pass on skipped assertions. bats-core provides all of these, is a single portable bash script with no runtime deps, and emits TAP 13 output that CI runners and `bats-reporter` consume natively. Use `shellcheck`/`shfmt` for lint/format, `bats` for behavior.
- **`sh -n` as a lint/format substitute** — rejected. `sh -n` only checks syntax (parse errors), not semantics — it misses unquoted variables (SC2086), word-splitting, unsafe globs, and the hundreds of other issues `shellcheck` catches. It also does not format. `shellcheck` for semantics + `shfmt` for formatting is the canonical pair; `sh -n` is a smoke check, not a lint pipeline.
- **Prettier** — not used. Formatting is enforced through ESLint (antfu stylistic rules).
- **dotenv / dotenvx as the canonical env system** — rejected in favor of varlock. Plain dotenv has no schema validation, no explicit sensitivity metadata, no agent-safe redaction boundary, and encourages `.env.example` drift. Legacy dependencies that internally require dotenv may be mapped to `npm:varlock` through package-manager overrides after compatibility review.
- **Biome** — rejected. ESLint composition API and plugin ecosystem (Drizzle, Tailwind, Prisma, antfu framework support) cannot be replaced by Biome's static JSON config.
- **podman** — rejected after real-world use. No working molecule driver in nixpkgs; molecule can't find podman binary in Ansible's restricted PATH; `community.docker` modules target the Docker Engine API.
- **Raw Nix flakes for dev environments** — superseded by ADR-20251226001 (devbox + direnv). Too verbose; learning curve too steep for non-Nix-expert developers.
- **brew/apt/system pip/system npm for system tools** — rejected for host dev environments (host pollution, drift, broken reproducibility). Still used **inside containers** (apk/apt-get) where the container's native package manager is correct.
- **Supabase Auth** — rejected in favor of better-auth. No passkey-first onboarding; passkey API beta as of April 2026; tightly coupled to Postgres via `auth.uid()` in RLS policies (migration = end-user-impact risk); MAU billing above 50k.
- **PocketBase** — rejected as primary OLTP and as a free-tier backend. Collection rules are app-layer filters, not storage-engine RLS (unacceptable for financial data with FTC Safeguards exposure). SQLite remains in the stack as the **analytics export format**, not as a live backend.
- **Standardizing on one indexed AST tool** — rejected per ADR-20260520001 v3.0.0. The three contenders (CodeGraph, Graphify, GitNexus) each win exactly two of six rounds (index freshness, content breadth, dynamic dispatch, query power, multi-repo support, visualization) — there is no universal winner. Defaulting to CodeGraph for a multi-repo microservices project loses GitNexus's cross-repo blast radius; defaulting to GitNexus for a single-project zero-setup workflow loses CodeGraph's auto-sync; defaulting to either for a project with architecture docs/PDFs loses Graphify's multimodal coverage. The three do not conflict at runtime and can be run together. GitNexus's PolyForm Noncommercial license is a separate consideration — procure a commercial license before indexing proprietary code for business use.
- **Picasso (Android image loading)** — deprecated by Square. No new releases to Maven Central. Migrate to Coil for new projects; keep Picasso only in legacy Java codebases with no migration budget. See `frontend-stack-practices/android-image-loading.md`.
- **cached_network_image (Flutter, original)** — unmaintained since August 2024. 300+ open issues including critical memory leaks and scroll performance bugs. Use `cached_network_image_ce` (community edition) — drop-in replacement with 8x faster cache reads. See `frontend-stack-practices/cross-platform-image-loading.md`.
- **react-native-fast-image** — superseded by `expo-image`. expo-image wraps the same native libraries (SDWebImage + Glide) with better features (BlurHash, AVIF, smooth transitions). Migrate when convenient. See `frontend-stack-practices/cross-platform-image-loading.md`.

> **Decision process & rationale** for these choices — including the full risk
> hierarchy, alternatives considered, and AI + human timeline estimate format
> that drove decisions like better-auth-from-day-one over a "use Supabase Auth
> now, migrate later" path — live in the
> [software-architecture-essentials](https://github.com/levonk/skills-releases/blob/main/knowledge/software-architecture-essentials/overview.md)
> and
> [api-auth-payment-practices](https://github.com/levonk/skills-releases/blob/main/knowledge/api-auth-payment-practices/overview.md)
> knowledge bundles. For code knowledge graph tool selection specifically, see
> [indexed-ast-tools.md](https://github.com/levonk/skills-releases/blob/main/knowledge/software-architecture-essentials/indexed-ast-tools.md).
> This table records the *what*; those bundles record the *why*.


## Scope

This bundle covers **frontend TypeScript/React development practices and
cross-platform client image loading** — file extensions, path aliases, ESLint
configuration, testing, code style, hypermedia-first interaction design (HTMX
over client-side JS), micro-interaction feedback discipline and embedded
pattern implementations (sourced from the TypeUI catalog), and image loading
library selection for Android, iOS, Web, Flutter, React Native, and Desktop.
It does **not** cover:

- Monorepo build orchestration — see
  [typescript-monorepo-best-practices](https://github.com/levonk/skills-releases/blob/main/knowledge/typescript-monorepo-best-practices/overview.md).
- Dev environment setup — see
  [dev-environment-practices](https://github.com/levonk/skills-releases/blob/main/knowledge/dev-environment-practices/overview.md).
- Container patterns — see
  [container-best-practices](https://github.com/levonk/skills-releases/blob/main/knowledge/container-best-practices/overview.md).

## Sources

- `internal-docs/adr/adr-20251019001-explicit-file-extensions.md` — job-aide (204 lines)
- `internal-docs/adr/adr-20251019002-path-alias-safety.md` — job-aide (253 lines)
- `internal-docs/adr/adr-20251019003-plugin-composition-api.md` — job-aide (266 lines)
- `internal-docs/adr/adr-20251106002-vitest-for-testing.md` — boilerplate (83 lines)
- Medium — "Android Image Loading Libraries: Glide, Picasso, Fresco, and Coil" (April 2024)
- GitHub — coil-kt/coil v3.5.0, bumptech/glide v5.0.9, facebook/fresco v3.7.0, square/picasso (deprecated)
- GitHub — onevcat/Kingfisher v8.10.0, kean/Nuke, SDWebImage v5.21.7
- Expo — expo-image SDK documentation
- pub.dev — cached_network_image_ce v4.10.0
- GitHub — tauri-plugin-redb-cache v0.1.2
- TypeUI — [Micro Interactions catalog](https://www.typeui.sh/micro-interactions)
  (113 interactions across 11 categories; free previews, paid implementation
  prompts)

## Related Knowledge Bundles

- [typescript-monorepo-best-practices](https://github.com/levonk/skills-releases/blob/main/knowledge/typescript-monorepo-best-practices/overview.md)
  — Monorepo orchestration that uses these frontend conventions
- [dev-environment-practices](https://github.com/levonk/skills-releases/blob/main/knowledge/dev-environment-practices/overview.md) —
  Environment management for frontend projects
- [web-resource-catalog](https://github.com/levonk/skills-releases/blob/main/knowledge/web-resource-catalog/overview.md) — External
  resources for frontend development

---

## Content Ordering

This artifact is optimized for machine consumption. Generic framework content
(shared includes, knowledge bundles) appears before the skill-specific body.
This ordering maximizes cross-skill prefix caching: skills that share the same
includes produce identical byte prefixes, so an LLM context cache warmed by one
skill serves all skills that share the same preamble.

This is sub-optimal for human reading — the skill-specific content starts deep
in the file, after the generic preamble. Human readers can jump to the
skill-specific body by searching for the first `# ` heading that follows the
generic sections. Each section is self-contained and documented with its own
heading hierarchy.


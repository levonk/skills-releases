# Architecture Analysis

## Table of Contents

- [Inherent Platform Scope](#inherent-platform-scope)
- [Check for Prebuilt Release Tarballs](#check-for-prebuilt-release-tarballs)
- [npm Registry Tarball (Published Package Route)](#npm-registry-tarball-published-package-route)
- [Partial Platform Coverage](#partial-platform-coverage)
- [Complex Distribution Requirements](#complex-distribution-requirements)
- [Multi-Toolchain Desktop Apps](#multi-toolchain-desktop-apps)
- [Success and Failure Patterns](#success-and-failure-patterns)
- [Make Build Scripts Nix-Aware](#make-build-scripts-nix-aware)
- [Ensure Lockfiles in npm Tarballs](#ensure-lockfiles-in-npm-tarballs)
- [Inspecting Existing nixpkgs Derivations](#inspecting-existing-nixpkgs-derivations)
- [nixpkgs Superset Comparison](#nixpkgs-superset-comparison)
- [Build-Time Network Fetches](#build-time-network-fetches)
- [Gitignored Lockfiles](#gitignored-lockfiles)
- [Postinstall Home-Directory Writes](#postinstall-home-directory-writes)
- [Prebuilt Apps with In-Place Self-Mutation](#prebuilt-apps-with-in-place-self-mutation)

---

## Inherent Platform Scope

> **Knowledge base**: The canonical concept page for this practice is
> [`inherent-platform-scope`](../included/knowledge/nix-build-practices/inherent-platform-scope.md)
> in the `nix-build-practices` bundle. This section is the skill-specific
> operational guidance; the bundle page is the compounding reference.

**CRITICAL**: Before checking for prebuilt tarballs or computing platform
coverage, determine whether the project is inherently platform-specific. Some
software only runs on one OS family by design — a macOS menu-bar app cannot
run on Linux (no AppKit/Cocoa), and a GRUB/systemd tool cannot run on Darwin
(no Linux kernel ABI). For such projects, the flake should target only the
platforms the software actually supports, rather than the default 4-system
set. Narrowing scope is NOT a coverage gap — it is the project's correct
release policy.

**How to detect**: Run `scripts/detect-platform-scope.sh <project-dir>`. The
script inspects CI matrix (`.github/workflows/*.yml` `runs-on:` / `matrix.os:`),
Rust manifests (`Cargo.toml`/`Cargo.lock` for `cocoa`, `objc`, `systemd`,
etc.), Swift source files (`import SwiftUI/AppKit/UIKit`), Go build tags
(`//go:build linux` / `//go:build darwin`), Node.js native deps, and
README/docs for platform-defining signals. It reports:

- `target_platforms`: JSON array subset of the 4 Nix systems
- `platform_scope`: `all`, `darwin_only`, or `linux_only`
- `confidence`: `high`, `medium`, or `low`
- `signals`: array of `{ signal, scope, source, confidence }`
- `rationale`: human-readable summary

**Decision tree:**

- **`platform_scope=all`** (the common case): The project is cross-platform
  or has no platform-narrowing signals. Proceed with the default 4-system
  target set. No special handling needed downstream.
- **`platform_scope=darwin_only` or `linux_only` with `confidence=high`**: A
  high-confidence signal (e.g. CI matrix only runs on macOS, or Swift source
  imports AppKit) with no signals for the other OS family. The flake targets
  only the detected family. Do NOT attempt cross-compilation to the excluded
  family — a from-source build of a Cocoa app on Linux is impossible (no
  AppKit), and a systemd service on Darwin is impossible (no Linux ABI).
- **`platform_scope=darwin_only` or `linux_only` with `confidence=medium`**:
  Multiple medium-confidence signals (e.g. `cocoa` crate + README says "macOS
  only") but no single definitive one. Present the detection result to the
  user with the `rationale` and `signals` list, and confirm before narrowing
  scope. The user may know the project is cross-platform despite the signals.
- **`confidence=low`** (conflicting signals): Keep `platform_scope=all` and
  proceed with the 4-system default. Do not narrow scope on conflicting
  evidence.

**Manual override**: If the user explicitly states the project is
platform-specific (or cross-platform despite detection), honor their input
over the script. Set `target_platforms` and `platform_scope` accordingly and
note the override in the PR body.

**What NOT to do:**

- Do NOT attempt cross-compilation to fill the "missing" platform. A Mac
  toolbar app doesn't need a Linux build — the Linux build would fail or
  produce a broken binary. The "missing" platform is correct by design.
- Do NOT use the hybrid fallback variant to fill inherent-scope gaps. The
  hybrid fallback is for projects that *could* build on the missing platform
  but just don't ship a prebuilt binary for it. An inherently darwin-only
  project cannot build on Linux at all.
- Do NOT ignore the detection and target all 4 systems anyway. A flake that
  advertises Linux support for a macOS-only app will fail to build on Linux,
  which is worse than honestly declaring darwin-only support.

**Downstream consumption:**

- `target_platforms` is passed to `check-releases.sh` (Step 4b) as the third
  argument, so `partial_platform_coverage` is computed relative to the
  project's scope, not the hardcoded 4-system set.
- At Step 12, the flake's `allSystems`, `assets`, and `meta.platforms` are
  scoped to `target_platforms`.
- At Steps 24 and 27, the PR/issue templates include a "Platform scope"
  clause when `platform_scope` is not `all`, pre-empting the "why no
  Linux/macOS?" review comment.

**Examples:**

- **macOS menu-bar app** (Swift, imports AppKit): `platform_scope=darwin_only`,
  `target_platforms=["x86_64-darwin","aarch64-darwin"]`. The flake targets
  darwin only. A Linux user who tries `nix run github:...` gets "package not
  available for this system" — correct, because the app cannot run on Linux.
- **systemd service manager** (Rust, depends on `systemd` crate): `platform_scope=linux_only`,
  `target_platforms=["x86_64-linux","aarch64-linux"]`. The flake targets Linux
  only. A macOS user gets "package not available" — correct, because the tool
  needs the Linux kernel ABI.
- **CLI tool written in Rust** (no platform-specific deps, CI runs on both
  ubuntu and macos): `platform_scope=all`, `target_platforms` = all 4
  systems. The flake targets all 4 platforms as before — no narrowing.

---

## Check for Prebuilt Release Tarballs

**CRITICAL**: Before proceeding with a source build, check if the project publishes prebuilt release tarballs. This is the preferred approach as it preserves exact layout and avoids complex builds.

Use `scripts/check-releases.sh <owner> <repo> '<target_platforms_json>'` rather than hand-rolling API queries. It selects the newest stable non-draft, non-prerelease, non-preview release that carries an installable artifact; matches CLI archives and desktop installers (`.AppImage`, `.deb`, `.dmg`, `.app.tar.gz`) to platforms; and surfaces verification companions (`SHA256SUMS`, per-file `.sha256`, detached `.sig`) separately from installable assets.

**Stable-release authority:** never treat the first entry in `/releases` — or a checked-in manifest — as authoritative. Preview releases are often newer than stable even when the maintainer forgot to set GitHub's prerelease flag, and desktop release pipelines often inject versions externally (stable release `v1.0.19` while `tauri.conf.json` still says `1.0.1`). For prebuilt flakes, consume `latest_stable_release`/`latest_release` from the script and keep the full tag for download URLs. If `release_selection=non_prerelease_fallback`, inspect the tag manually because the project does not use a semver-shaped stable tag.

**If prebuilt release tarballs exist:**
- Use fetchurl approach (see `references/flake-templates/prebuilt-tarball.md`)
- Extract and preserve exact layout (bin/ + runtime/ as siblings)
- Add explicit SHA256 hashes for each platform's tarball

**If no prebuilt tarballs exist:**
- Fall back to build from source or defer as tracked follow-up

**CRITICAL — prebuilt is MANDATORY, not just "preferred", when the binary resolves runtime assets beside itself.** Even if the project *also* builds cleanly from source, a from-source flake is broken (not merely suboptimal) when any of these hold:
- The binary walks up from `current_exe()` to find a sibling `runtime/`, `assets/`, or `resources/` directory (e.g. nub resolves `runtime/preload.mjs` beside its binary).
- The release tarball carries a vendored `node_modules/`, a N-API addon (`.node`), or other native artifacts produced by a separate build step the flake does not reproduce.
- A bare `cargo build` / `go build` / `npm run build` produces a binary that passes `--version` but fails real workloads because the runtime tree is absent.

A from-source `buildRustPackage` for such a project produces a binary that passes `nix run . -- --version` in CI but is non-functional for real use. Prefer the prebuilt tarball even when source builds are possible. (Reference: nubjs/nub#169 — prebuilt chosen precisely because from-source omits the vendored `runtime/` tree.)

---

## npm Registry Tarball (Published Package Route)

For Node.js projects there is a third artifact source between GitHub release
binaries and a from-source build: **the published npm tarball**. The tarball
the maintainer already ships to `npm install -g` users frequently contains
the compiled output (`dist/`, staged `daemon/`/`ui/` trees) — and when it
does, a `buildNpmPackage` over `fetchurl` of `registry.npmjs.org` reproduces
the installable artifact without replicating the project's build pipeline in
the derivation.

**How to detect**: Run `scripts/check-npm-registry.sh <project-dir>` for
Node.js projects (Step 5, after `classify-node-complexity.sh`). The script
reads `package.json`, queries the registry (`npm view <name> version` /
`dist.tarball` / `engines.node`), downloads the tarball, and lists its
contents. It reports:

- `is_published` — the package is on npm (`private: true` or unpublished
  packages are not eligible).
- `bin_targets_exist` — every `bin` entry resolves to a file inside the
  tarball. **The load-bearing check**: if the tarball only ships `src/` and
  `bin` points at a build output it omits, the route cannot work.
- `bin_targets_are_typescript` — bin targets are `.ts` files shipped but not
  runnable (source-publish projects like some Deno-first tools).
- `tarball_has_compiled_output` — `dist/`/`lib/`/`build/`/`out/` present.
- `tarball_has_lockfile` — `package-lock.json`/`npm-shrinkwrap.json` shipped
  (uncommon — npm excludes lockfiles by default; only `npm shrinkwrap`
  produces one that ships).
- `tarball_has_gypfile` — `binding.gyp` shipped (install compiles a native
  addon — sandbox failure).
- `native_deps` — deps known to carry native addons. Each must ship N-API
  prebuilds inside its own npm package (e.g. `better-sqlite3` >= 13 bundles
  `prebuilds/`) — a dep that falls back to `node-gyp` compile or a
  `prebuild-install` download at install time fails offline in the sandbox.
  Verify before choosing this route.
- `node_engine` — the published `engines.node` constraint (use it to select
  `nodejs_<major>` in the template).
- `npm_registry_tarball_eligible` — `is_published && bin_targets_exist &&
  !bin_targets_are_typescript`.

**Decision tree — choosing among the three packaging sources:**

- **GitHub prebuilt release binaries exist** (Step 4b `has_tarballs` /
  `has_binary_releases`): use `flake-templates/prebuilt-tarball.md` — the
  preferred path. Platform-native compiled binaries beat a wrapped Node app.
  The registry route is only for projects that publish to npm but ship no
  binary release assets.
- **`npm_registry_tarball_eligible=true` AND `is_complex=true`**
  (`classify-node-complexity.sh`): use `flake-templates/npm-registry-tarball.md`.
  This is the case the route exists for — a from-source flake would have to
  replicate monorepo staging / custom build orchestration / codegen inside
  the derivation, while the published tarball already contains the result.
  (Reference: mvschwarz/openrig#1089 — the from-source build would replicate
  `build-package.sh`'s daemon → ui → tui → cli staging plus a `node-gyp`
  compile; the registry tarball is `buildNpmPackage` + `dontNpmBuild` and
  "much less to maintain.")
- **`npm_registry_tarball_eligible=true` AND `is_complex=false`**: prefer
  `source-build/node.md`. Same `buildNpmPackage` builder, but
  `src = cleanSource ./.` keeps tag-pinning working and needs no generated
  lockfile. The registry route still works — choose it only if the
  maintainer prefers tracking the released artifact over building it.
- **`force_source_build=true`**: source build, regardless of eligibility.
  A maintainer's explicit request wins.
- **Not eligible** (unpublished, `private`, src-only tarball, `.ts` bins):
  source build routing as before — this option simply doesn't exist.

**Trade-off summary (quote in the PR/issue body when recommending):**

| | npm registry tarball | source build |
|---|---|---|
| Per-release maintenance | `version` + tarball `hash` + `npmDepsHash` + regenerated `package-lock.json` (all automated by the Step 16 variant) | none — `src = ./.` or git tag |
| Tag-pinning (`github:.../vX.Y.Z`) | NO — version pinned in `flake.nix`, bumped post-release | YES — builds at every tag |
| Derivation complexity | low — `dontNpmBuild`, wrap `bin`s | replicates the project's build pipeline |
| Sandbox compile risk | only if a native dep lacks prebuilds | every native/postinstall step must be reproduced |

**What this route is NOT**: it is not a substitute for the GitHub release
check (Step 4b still runs first), and it is not a fallback when the tarball
omits the built output — `bin_targets_exist=false` means the published
artifact is not installable and only a source build can produce it.

---

## Partial Platform Coverage

> **Knowledge base**: The canonical concept page for this practice is
> [`partial-platform-coverage`](../included/knowledge/nix-build-practices/partial-platform-coverage.md)
> in the `nix-build-practices` bundle. This section is the skill-specific
> operational guidance; the bundle page is the compounding reference.

**CRITICAL**: After confirming prebuilt tarballs exist, check whether the project
ships prebuilt binaries for **all** of its `target_platforms` (from Step 4a's
`detect-platform-scope.sh`) or only **some** of them. `check-releases.sh`
reports this via `platform_coverage` (per-system true/false) and
`partial_platform_coverage` (true when some but not all of the `target_platforms`
have a prebuilt asset). The coverage is computed relative to `target_platforms`,
not the hardcoded 4-system set — so a darwin-only project that ships both
darwin binaries has `partial_platform_coverage=false` (full coverage of its
scope), even though it doesn't ship Linux binaries.

**Why this matters**: The standard prebuilt-tarball template derives its target
systems from `builtins.attrNames assets` — only platforms with a prebuilt asset
get *any* output. If a project ships binaries for `x86_64-linux`,
`aarch64-linux`, and `aarch64-darwin` but NOT `x86_64-darwin`, then `nix run
github:...` on an Intel Mac fails with "package not available for this system"
— even though the project could be built from source on that platform.

**The hybrid fallback variant** (see `references/flake-templates/prebuilt-tarball.md`
— Hybrid Fallback Variant) solves this by making `#default` fall back to a
from-source build on platforms that lack a prebuilt binary:

- `#prebuilt` = prebuilt binary, only on platforms that have a release asset
- `#source` = source build on **all** buildable platforms (the union)
- `#default` = prebuilt where available, source fallback where not
- `#<project-name>` = alias for `#default`

This means `nix run github:...` works on every buildable platform — users on
platforms with a prebuilt binary get the fast path, users on platforms the
project didn't ship a binary for get a from-source build instead of an error.

**Decision tree for partial coverage:**

- **If `partial_platform_coverage=false`** (all 4 systems have prebuilt assets,
  OR no prebuilt assets at all): Use the standard prebuilt-tarball template.
  No hybrid fallback needed.
- **If `partial_platform_coverage=true` AND source build is feasible** for the
  missing platform(s): Use the hybrid fallback variant. Set
  `hybrid_fallback=true` — it is consumed at Steps 15, 24, and 27 to select
  the correct documentation and PR/issue template clauses.
- **If `partial_platform_coverage=true` AND source build is NOT feasible** for
  the missing platform(s) (e.g. complex native addons with no nixpkgs support
  on the missing platform): Use the standard prebuilt-only template and
  document the platform gap in the PR body. The flake correctly only supports
  platforms the project ships binaries for; that is the project's release
  policy, not a flake bug. Do NOT attempt the hybrid fallback if `sourceFor`
  cannot be implemented for the missing platform(s).
- **If `force_source_build=true`**: Use a pure source-build flake. The hybrid
  fallback is for prebuilt-first flakes; a forced source build is pure source.

**How to determine source-build feasibility for the missing platform:**
Check whether the language has a source-build template
(`references/flake-templates/source-build-*.md`) and whether the project's
build process works on the missing platform. For example, a Rust project that
builds on `x86_64-darwin` in CI can use `buildRustPackage` in the hybrid
fallback's `sourceFor` for that platform. A project with a N-API addon that
only ships prebuilt `.node` files for `x86_64-linux` cannot build from source
on `x86_64-darwin` — use the standard prebuilt-only template and document the
gap.

**Hash automation interaction**: The hybrid flake's `assets` attrset only
includes platforms with prebuilt binaries. The hash automation workflow
(Step 16) only bumps hashes for platforms in `ASSET_MAP` (the prebuilt
platforms). The `#source` output on fallback platforms tracks the git tag,
not release assets — it is NOT hash-automated. This is correct: the source
build is reproducible from the git tag, so it doesn't need hash automation.
See `references/advanced/hash-automation.md`.

---

## Complex Distribution Requirements

Only if no prebuilt tarballs exist (AND the project does not ship runtime assets beside the binary — see the CRITICAL rule above), analyze the project's architecture to determine if a simple flake.nix is sufficient or if complex packaging is required.

**Check for multi-component distribution:**

```bash
find . -type d -name "runtime" -o -name "assets" -o -name "resources" 2>/dev/null | head -10
find . -name "*.node" -o -name "*.so" -o -name "*.dylib" -o -name "*.dll" 2>/dev/null | head -10
grep -r "exclude" Cargo.toml package.json 2>/dev/null | head -10
find . -name "Makefile" -o -name "*.sh" -o -name "build.js" -o -name "packaging*" 2>/dev/null | head -10
grep -r "postinstall" package.json 2>/dev/null | head -5
```

**Key architectural patterns that require complex packaging:**

1. **Runtime asset dependencies**: Binary expects sibling directories (e.g., `runtime/`, `assets/`) to function
2. **Native addons**: Separate compiled libraries (N-API addons, .node files) built independently
3. **Workspace exclusions**: Components deliberately excluded from main build but required for functionality
4. **Multi-stage builds**: Separate build processes for different components
5. **Asset copying scripts**: Build processes that copy files to specific locations
6. **Postinstall hooks**: Installation scripts that set up runtime environment

**Decision tree:**

- **If `force_source_build=true`** (maintainer or reviewer explicitly requested source-build): Skip prebuilt entirely. Proceed to source-build analysis. This overrides the "preferred" prebuilt path even when tarballs exist and the binary is self-contained. Common trigger: rejection feedback on a prebuilt-binary flake citing "maintenance liability" or "hardcoded hashes".
- **If prebuilt tarballs exist AND the binary resolves runtime assets beside itself** (vendored `runtime/`, `node_modules`, N-API `.node`, etc.): Use fetchurl approach — MANDATORY. A from-source flake is broken for this class of project, not merely suboptimal.
- **If prebuilt tarballs exist AND the binary is self-contained**: Use fetchurl approach (PREFERRED).
- **If no prebuilt tarballs AND simple single-binary project**: Continue with standard flake.nix approach.
- **If complex multi-component distribution with no prebuilt tarballs**:
  - STOP and document the architectural requirements
  - Do NOT create a minimal flake that produces non-functional software
  - Either implement full multi-component packaging OR defer as tracked follow-up
  - If deferring, still create issue but mark as requiring complex packaging work

**Why this matters:**
- A flake that builds only the binary but omits required assets produces non-functional software
- `nix flake check` validates derivation structure, not runtime behavior
- Users will install a broken tool if the README advertises a non-functional installation method

---

## Multi-Toolchain Desktop Apps

> **Knowledge base**: The canonical concept page for this practice is
> [`multi-toolchain-desktop-apps`](../included/knowledge/nix-build-practices/multi-toolchain-desktop-apps.md)
> in the `nix-build-practices` bundle. This section is the skill-specific
> operational guidance; the bundle page is the compounding reference.

**CRITICAL**: Some projects combine multiple toolchains (Rust + Node/Bun, Go +
web) coordinated by a desktop app framework. These exceed the single-language
nixify templates (`source-build/rust.md`, `source-build/node-complex.md`,
`source-build/bun.md`) and need a framework-specific template. The most common
case is **Tauri** — a Rust backend compiled with the Tauri CLI, plus a JS
frontend (Svelte, React, Vue) built with a JS package manager, and optionally a
Bun-compiled sidecar.

**How to detect**: Run `scripts/detect-multi-toolchain.sh <project-dir>`. The
script inspects for `tauri.conf.json` + Cargo.toml `tauri` dep (Tauri),
`wails.json` + go.mod `wails` dep (Wails), and Electron with native addons. It
reports:

- `is_multi_toolchain`: true when a multi-toolchain framework is detected
- `framework`: `tauri` | `wails` | `electron-native` | `none`
- `toolchains`: array of toolchain names (e.g. `["rust","node","bun"]`)
- `recommended_template`: the template to use at Step 12 (e.g.
  `source-build/tauri.md`), or empty if no dedicated template exists
- `signals`: array of `{ signal, source, detail }` for each detection signal
- `subagent_checks`: array of strings for non-deterministic checks the subagent
  must verify (build order, bun requirement, git cargo dep hashes)
- `tauri_completeness`: for Tauri projects, the authoritative bundle artifact
  inventory — every `bundle.externalBin`, every `bundle.resources` entry,
  `build.beforeBuildCommand`, and helper scripts that download, compile, or
  stage resource-tree binaries

**Decision tree:**

- **`is_multi_toolchain=true` and `framework=tauri`**: Use
  `source-build/tauri.md`. The Tauri template uses `cargo-tauri.hook` +
  `pnpm.fetchDeps` (workspace-aware) + optional `bun.fetchDeps` for the sidecar.
  Skip the Node complexity classifier — the Tauri template handles the frontend
  build internally. The subagent must confirm the exact build order (SDK → bun
  sidecar → vite frontend → cargo/tauri), whether bun is a hard requirement,
  and discover `cargoLock.outputHashes` for each git cargo dependency.
- **`is_multi_toolchain=true` and `framework=wails`**: No dedicated template
  yet. Fall through to `source-build/go.md` as a base and manually handle the
  frontend build in `preBuild`. Document the gap in the PR body.
- **`is_multi_toolchain=true` and `framework=electron-native`**: No dedicated
  template. Use `source-build/node-complex.md` with attention to native addon
  rebuilds and Electron packaging (Electron itself may need to be provided via
  `nixpkgs.electron` rather than npm-installed).
- **`is_multi_toolchain=false`**: Proceed with single-language template routing
  (Node complexity classifier, Rust, Go, etc.).

**Failure mode — single-language template on a Tauri project:**

A Tauri project routed to `source-build/rust.md` (because it has a Cargo.toml)
or `source-build/node-complex.md` (because it has a pnpm workspace) produces a
binary that is missing the frontend bundle. The Tauri `build.rs` stages the
frontend dist, sidecar, and capability specs into the Rust resources — if the
frontend was never built, `build.rs` either fails (missing `dist/` directory)
or produces a binary that crashes at runtime when the webview tries to load a
non-existent frontend. `nix flake check` passes (the derivation is structurally
valid) but `nix run` produces a broken app.

**The build-order challenge:**

Tauri projects often have a custom build script (`scripts/build.mjs` or
similar) that orchestrates the multi-toolchain build in a specific order:

1. Build SDK / shared workspace packages (`pnpm --filter <sdk> run build:all`)
2. Build Bun sidecar (`cd <ext-builder> && bun install && bun run build:js`)
3. Build frontend (`pnpm --filter <app> run build` → produces `frontendDist/`)
4. Build Rust + bundle (`pnpm tauri build` → `cargo build` with `build.rs`
   staging resources)

The Nix derivation's `preBuild` must reproduce this order before
`cargo-tauri.hook` runs `cargo build`. The subagent validation from Step 5
confirms the exact order by reading the project's build script.

**The artifact-completeness challenge:**

Build order is necessary but not sufficient. `bundle.externalBin` and
`bundle.resources` are part of the application contract: missing one sidecar or
resource tree can still produce a binary that launches while core functionality
is broken. Treat Step 5's `tauri_completeness` as an authoritative inventory.
For every item, prove how the offline Nix build produces or stages it: compile
the component in a separate derivation, replace a network download with a
fixed-output fetch, or copy a generated resource before `cargo-tauri.hook` runs.
Wrapper scripts must be inspected recursively — one `beforeBuildCommand` can
invoke several `scripts/build-*.mjs` helpers. Do not stop after the first
sidecar; enumerate the final executable/resource filenames expected in the
bundled output.

**Git cargo dependencies:**

Tauri projects often have git cargo dependencies (e.g. `tauri-nspannel`,
`monitor` from `ahkohd/tauri-toolkit`). These need explicit hashes in
`cargoLock.outputHashes`. The discovery cycle:

1. Set `hash = "sha256-AAA..."` (fake) for each git dep
2. Run `nix build .#<pname>`
3. The build fails with a hash mismatch error showing the correct hash
4. Copy the correct hash from the error output
5. Replace the fake hash in `flake.nix`
6. Rebuild — the FOD now passes

**Code signing + updater artifacts:**

`tauri.conf.json` may have `"createUpdaterArtifacts": true` and a signing
identity configured. Nix builds cannot sign (no keychain) and should not
produce updater artifacts (no signing keys). Disable both via a config override
in `prePatch`:

```bash
substituteInPlace <src-tauri>/tauri.conf.json \
  --replace '"createUpdaterArtifacts": true' '"createUpdaterArtifacts": false'
```

**Platform system libraries:**

Tauri apps need platform-specific system libraries:

- **Linux**: WebKitGTK 4.1 (`webkitgtk_4_1`), GTK3, `glib-networking`,
  `libayatana-appindicator`, `librsvg`, `xdg-utils`, `openssl`
- **macOS**: Cocoa, AppKit, CoreFoundation, Security, SystemConfiguration
  frameworks (via `darwin.apple_sdk.frameworks.*`)

The `source-build/tauri.md` template includes these conditionally via
`pkgs.lib.optionals pkgs.stdenv.isLinux` / `isDarwin`.

**Downstream consumption:**

- `is_multi_toolchain` and `framework` are consumed at Step 12 to select the
  template.
- `subagent_checks` drives the Step 5b subagent validation.
- `toolchains` is informational — the template handles the toolchain
  coordination internally.

**Examples:**

- **asyar** (Tauri 2.x, Svelte 5 frontend, pnpm workspace, Bun sidecar):
  `is_multi_toolchain=true`, `framework=tauri`,
  `toolchains=["rust","node"]`, `recommended_template="source-build/tauri.md"`.
  The flake uses `cargo-tauri.hook` with `preBuild` reproducing the
  SDK → sidecar → frontend → cargo order. Git cargo deps (`tauri-nspannel`,
  `monitor`) need `outputHashes` discovery. The vendored
  `mac-notification-sys` crate is handled by `cleanSource` including the
  `vendor/` directory.
- **Simple Rust CLI** (no frontend, no Tauri): `is_multi_toolchain=false`.
  Proceed with `source-build/rust.md` as before — no multi-toolchain handling
  needed.

---

## Success and Failure Patterns

**Example success pattern (from nubjs/nub#169):**
- Project publishes prebuilt per-platform tarballs on GitHub releases
- Flake uses fetchurl to download tarball with explicit SHA256 hash
- Extracts bin/ + runtime/ preserving exact layout
- Linux binaries use autoPatchelfHook to fix glibc linking
- No wrapper scripts — binary is real file with runtime/ as sibling
- Result: Fully functional tool with all runtime assets

**Example failure pattern (from nubjs/nub#168):**
- Project has `runtime/` directory with preload scripts
- Native addon (`nub-native.node`) built separately from main workspace
- Binary walks up from its location looking for sibling `runtime/` directory
- Simple flake builds only binary -> installed tool cannot transpile TypeScript
- Core functionality silently disabled due to missing assets

---

## Make Build Scripts Nix-Aware

For projects with custom build scripts (e.g., `build.rs` in Rust, custom Makefiles), make them support environment variable overrides for toolchain paths.

**Check for custom build scripts:**
- Rust: `build.rs` in project root
- Python: `setup.py`, `pyproject.toml` with custom build backend
- Go: `Makefile` or build scripts
- Node: Custom build scripts in `scripts/` or root

**Example for Rust build.rs:**

```rust
let zig = env::var("ZIG").unwrap_or_else(|_| "zig".into());
let mut command = Command::new(zig);

if let Ok(system_dir) = env::var("LIBGHOSTTY_VT_ZIG_SYSTEM_DIR") {
    command.arg("--system").arg(system_dir);
}

println!("cargo:rerun-if-changed=vendor/libghostty-vt/include");
println!("cargo:rerun-if-changed=vendor/libghostty-vt/pkg");
println!("cargo:rerun-if-changed=vendor/libghostty-vt/src");
```

**Key patterns:**
- Use `env::var()` to allow environment variable overrides for tool paths
- Add directory-level `cargo:rerun-if-changed` for vendored dependencies
- Support system directory paths for cross-compilation

**Skip this step if:**
- The project uses standard build tools without custom build scripts
- The build system already supports environment variable overrides

---

## Ensure Lockfiles in npm Tarballs

If the project is a Node.js package published to npm and you intend to package it with Nix's `buildNpmPackage`, ensure a lockfile is present in the published tarball.

**The problem:**
- `package-lock.json` is excluded from npm tarballs by default
- Nix's `buildNpmPackage` requires a lockfile to compute `npmDepsHash`

**The fix:**

Add `npm shrinkwrap` to the `prepublishOnly` hook in `package.json`:

```diff
- "prepublishOnly": "npm run clean && npm run build"
+ "prepublishOnly": "npm run clean && npm run build && npm shrinkwrap"
```

Unlike `package-lock.json`, `npm-shrinkwrap.json` is included in npm tarballs by default.

**Verification:**

```bash
npm pack --dry-run 2>&1 | grep shrinkwrap
```

**Workspace caveat:**
If the project uses npm workspaces, `npm shrinkwrap` cannot be run from within a workspace package. It must be run from the workspace root. For workspace packages published individually, consider building from git (`src = ./.`) where `package-lock.json` is already present.

**Skip this step if:**
- The project is not a Node.js package published to npm
- You are building from a git checkout (where `package-lock.json` exists)

---

## Inspecting Existing nixpkgs Derivations

Before writing `flake.nix` from scratch, check whether the project (or a close analog) is already packaged in nixpkgs. The existing derivation is a battle-tested reference for what it takes to deploy the project — dependencies, patches, postInstall setup, wrapper scripts, and runtime fixes that aren't obvious from the project's own build instructions. Skipping this is the most common cause of "builds but doesn't work" flakes.

**How to inspect**: Run `scripts/inspect-nixpkgs-derivation.sh <package-name>`. The script uses `nix eval nixpkgs#<pkg>.meta.position` to locate the derivation source file, fetches it from GitHub, and also resolves the dependency lists (`buildInputs`, `nativeBuildInputs`, `propagatedBuildInputs`, `runtimeDependencies`). Read the full derivation source — the dependency lists are a convenience summary, but the source file is where patches, hooks, and wrapper logic live.

**Checklist — catalog every one of these from the nixpkgs derivation and cross-check against your planned flake.nix:**

1. **`buildInputs`** — libraries and runtime dependencies the binary links against. Missing one produces a binary that crashes on startup or at first use.
2. **`nativeBuildInputs`** — build-time tools (pkg-config, cmake, autoPatchelfHook, makeWrapper). Missing one causes the build to fail or produce an unpatched binary.
3. **`propagatedBuildInputs`** — dependencies that consumers of this package also need. If your flake exposes a library or SDK, these must be propagated.
4. **`runtimeDependencies`** — packages that must be on `PATH` at runtime but aren't linked libraries (e.g. a CLI that shells out to `git` or `curl`). Missing these produces "command not found" errors during real use.
5. **`patches`** — source patches nixpkgs applies. These fix Nix-specific issues (hardcoded `/usr` paths, FHS assumptions) or upstream bugs. If nixpkgs patches the source, your from-source flake likely needs the same patches.
6. **`postInstall` / `preInstall` hooks** — install-time setup: wrapping binaries with `makeWrapper`, setting `GSETTINGS_SCHEMAS_DIR`, installing desktop entries, icons, man pages, or completion scripts. These are the most commonly missed items.
7. **`makeWrapper` args** — `--prefix PATH : ${pkgs.something}/bin`, `--set GSETTINGS_SCHEMA_DIR ...`, `--set-default ...`. These set up the runtime environment the binary expects. A bare `installPhase` that copies the binary without wrapping will produce a tool that can't find its helpers.
8. **`configureFlags` / `cmakeFlags` / `cargoBuildFlags` / `buildFlags`** — build-time feature toggles. nixpkgs may disable default features or enable ones the project's defaults don't.
9. **`dontConfigure` / `dontBuild` / `dontUnpack`** — flags that skip standard phases. If nixpkgs sets these, there's a reason (usually the build system conflicts with stdenv's defaults).
10. **`meta.platforms`** — which platforms nixpkgs builds for. If nixpkgs only supports `x86_64-linux`, trying to build on `aarch64-darwin` may fail for reasons nixpkgs already discovered.
11. **`passthru`** — optional outputs, update scripts, or tests. `passthru.updateScript` shows how nixpkgs auto-updates the version (useful for designing your own hash-bump workflow).
12. **Overlay / `callPackage` patterns** — if the derivation uses `callPackage` with overridden dependencies, those overrides may be required for the build to succeed (e.g. a pinned Rust toolchain, a patched LLVM).

**When the project isn't in nixpkgs but a similar project is:**

Run the script with the analog's name. For example, if packaging a new Chromium-based browser, inspect `brave`'s derivation — it shows the Chromium sandbox setup, the wrapper script for the sandbox helper, the `--no-sandbox` flag handling, and the icon/desktop-entry installation that all Chromium-based browsers need. Extract the patterns that apply to your project.

**Example — `brave` (nixpkgs#brave):**

The `brave` derivation in nixpkgs wraps the binary with `makeWrapper` to set up `LD_LIBRARY_DIR` for the sandbox, installs desktop entries and icons via `postInstall`, and depends on `nss`, `nspr`, `atk`, `at-spi2-atk`, `cups`, `dbus`, `expat`, `libdrm`, `mesa`, `xorg` libraries — none of which are obvious from brave-browser's own build instructions. A from-source flake that omits these produces a browser that launches but can't render pages or access the network. This is exactly the class of failure Step 11 prevents.

**Decision after inspection:**

- If the nixpkgs derivation is simple (few inputs, no patches, no postInstall) — your flake can follow the same pattern with confidence.
- If the nixpkgs derivation has patches, wrapper scripts, or many runtime deps — either replicate them in your flake, or prefer the `nixpkgs_wrapper` approach (Step 12 — `flake_type=nixpkgs_wrapper`) and let nixpkgs handle the complexity.
- If the nixpkgs derivation uses `fetchurl` on a prebuilt binary — confirms the Prebuilt Tarball Flake path (Step 12 — `flake_type=prebuilt_tarball`) and shows you the exact `buildInputs` and `installPhase` layout to replicate.

## nixpkgs Superset Comparison

> **Knowledge base**: The canonical concept page for this practice is
> [`nixpkgs-contribution`](../included/knowledge/nix-build-practices/nixpkgs-contribution.md)
> in the `nix-build-practices` bundle. This section is the skill-specific
> operational guidance; the bundle page is the compounding reference.

After inspecting the nixpkgs derivation (Step 11), determine whether the
nixpkgs packaging is a **superset** of what a from-source in-repo flake would
provide. A superset means nixpkgs includes all the features our from-source
build would have, PLUS additional patches, postInstall hooks, wrapper scripts,
or runtime dependencies that a naive from-source flake would miss.

When nixpkgs is a superset, the in-repo flake should expose a `#nixpkgs` output
(see `references/flake-templates/nixpkgs-output.md`) so users can access the
more complete packaging alongside the existing `#prebuilt` / `#source` outputs.
This gives users the choice: official release binary (`#prebuilt`), from-source
build (`#source`), or nixpkgs-packaged version with distribution patches
(`#nixpkgs`).

**How to check**: Run `scripts/check-nixpkgs-superset.sh <project-name>
<latest-release> <nixpkgs-version> [derivation-json]`. The script provides
deterministic signals — version currency, presence of patches/hooks/wrappers/
runtime deps. The agent does the full qualitative comparison by reading the
nixpkgs derivation source from Step 11.

**Superset checklist — compare the nixpkgs derivation against your planned
from-source flake:**

1. **Patches** — does nixpkgs apply source patches (Nix-specific fixes,
   upstream bug fixes, hardcoded path corrections)? If yes, a from-source
   flake without those patches may produce a broken or suboptimal binary.
2. **postInstall / preInstall hooks** — does nixpkgs run install-time setup
   (desktop entries, icons, man pages, completion scripts, schema
   compilation)? A from-source flake that skips these produces a tool that
   works but integrates poorly (no shell completion, no desktop entry).
3. **makeWrapper args** — does nixpkgs wrap the binary with `makeWrapper` to
   set PATH, GSETTINGS_SCHEMA_DIR, or other runtime environment variables?
   A from-source flake without the wrapper produces a binary that can't find
   its helpers at runtime.
4. **Runtime dependencies** — does nixpkgs declare `runtimeDependencies`
   (tools the binary shells out to at runtime — `git`, `curl`, `ffmpeg`)?
   A from-source flake that omits these produces "command not found" errors
   during real use.
5. **Extra buildInputs** — does nixpkgs link against libraries that aren't
   obvious from the project's own build instructions (platform-specific
   frameworks, optional feature dependencies)? A from-source flake that
   misses these may fail to build or crash at startup.
6. **meta.platforms** — does nixpkgs declare a narrower platform set than
   your flake targets? If nixpkgs only builds for `x86_64-linux`, the
   `#nixpkgs` output should only be exposed on that platform.

**Decision tree:**

- **nixpkgs is NOT a superset** (no patches, no hooks, no wrappers, no runtime
  deps): Do NOT add `#nixpkgs` output. A from-source flake provides equivalent
  functionality. Adding `#nixpkgs` would just duplicate `#source` with a
  different version pin.
- **nixpkgs IS a superset AND version is current** (within one minor release
  of latest upstream): Add `#nixpkgs` output. Users get the best of both
  worlds — the from-source build for auditability, and the nixpkgs version
  for the more complete packaging.
- **nixpkgs IS a superset BUT version is outdated** (multiple minor releases
  behind): Present the finding to the user. The superset packaging (patches,
  hooks, runtime deps) may outweigh the version lag for some users. Document
  the version lag in the PR body. The `#nixpkgs` output is still useful as an
  option — users who need the latest version use `#prebuilt` or `#source`,
  users who need the complete packaging use `#nixpkgs`.
- **nixpkgs IS a superset BUT version is severely outdated** (multiple major
  versions behind): Do NOT add `#nixpkgs` output unless the user explicitly
  requests it. The version lag is too large — users would get an ancient
  version with no way to tell without reading the flake. Document the finding
  in the PR body as a note for maintainers.

**Version comparison**: The script compares `nixpkgs_version` (from Step 10's
`check-nixpkgs.sh`) against `latest_release` (from Step 4b's
`check-releases.sh`). "Current" means within one minor release (e.g.,
nixpkgs has 1.2.1 and latest is 1.2.3 — same major.minor). "Outdated" means
one or more minor releases behind. "Severely outdated" means a different
major version.

**Downstream consumption:**

- `add_nixpkgs_output` (from the script) is consumed at Step 12 to add the
  `#nixpkgs` output to the flake (see `references/flake-templates/nixpkgs-output.md`).
- `version_current` and `is_superset` are consumed at Steps 24 and 27 to fill
  the conditional "nixpkgs output" section in the issue/PR templates.
- The `extra_build_inputs` array is informational — it lists buildInputs the
  agent should cross-check against the planned from-source flake to ensure
  the `#source` output also includes them (if feasible).

---

## Darwin Framework and Runtime Dependency Detection

Even when nixpkgs has no matching derivation, you can catch the two most common
Nix-Rust packaging gaps from the project source:

1. **`native-tls` / `reqwest` on Darwin**: Search `Cargo.toml` and `Cargo.lock`
   for `reqwest`, `native-tls`, `hyper-tls`, or `openssl`. If any appear, the
   Darwin build must include `Security` and `SystemConfiguration` frameworks in
   `buildInputs` (see `references/flake-templates/darwin-framework-note.md`).
   Without them, linking fails with `framework not found Security`.

2. **Runtime service dependencies**: Run
   `scripts/detect-runtime-deps.sh <project-dir>` from the nixify skill
   directory. It scans `Cargo.toml` (root + workspace members), `package.json`,
   `pyproject.toml`, `requirements.txt`, and `go.mod` for crates/packages that
   imply a runtime service — `surrealdb` → `surrealdb`, `sqlx`/`diesel`/
   `tokio-postgres` → `postgresql`, `redis`/`deadpool-redis` → `redis`,
   `lapin`/`amqp` → `rabbitmq`, `mongodb` → `mongodb`, etc. Add every detected
   nix package to both `devbox.json` `packages` and the flake
   `devShells.default.buildInputs` so `devbox shell` / `nix develop` provide a
   reproducible environment. Also check `docs/`, `README.md`, and install
   scripts for services the binary talks to that may not have a crate-level
   signal (e.g. a project that shells out to `ffmpeg` or `imagemagick`).

---

## Rust Native `-sys` Build Inputs

Rust native build inputs cannot be determined reliably from direct
`Cargo.toml` dependencies alone. Crates such as `aws-lc-sys`, `openssl-sys`,
`libgit2-sys`, and `libssh2-sys` are often transitive entries in `Cargo.lock`,
and their build scripts invoke C toolchains or library discovery inside the
offline Nix sandbox.

Run `scripts/detect-native-build-inputs.sh <project-dir>` for Rust and Tauri
projects. It scans root/workspace `Cargo.toml` files plus lockfiles and emits
`native_build_inputs`, `build_inputs`, `devbox_packages`, per-crate
`sources`, and `requires_manual_feature_check`. High-signal mappings:

- `aws-lc-sys` / `aws-lc-rs` → `cmake` in `nativeBuildInputs` (commonly
  transitive through rustls; missing it fails even when direct dependencies
  never mention CMake)
- `openssl-sys` / `openssl` → `pkg-config` + `openssl` unless the vendored
  feature is enabled
- `libgit2-sys` / `libssh2-sys` → inspect vendored features; otherwise link
  the corresponding native library plus OpenSSL/zlib
- `prost-build` / `protobuf-src` → make `protobuf`/`protoc` available at
  build time unless generated protobufs are vendored

Merge the result into the derivation, `devShells.default`, and `devbox.json`.
When `requires_manual_feature_check=true`, inspect resolved Cargo features —
the correct answer depends on whether the project chose a vendored or system
native library mode.

## Runtime dlopen'd and GUI Library Dependencies

`detect-runtime-deps.sh` catches runtime *services* (databases, queues). It
does NOT catch GUI/display libraries that the packaged binary links or
`dlopen()`s at runtime — wgpu/Vulkan, xkbcommon, wayland, X11, GTK/WebKit,
SDL, etc. These need wiring in **four** places, not one — the terminal
project (PR #41, Greptile P1) shipped `package.nix` correctly but `nix
develop` / `devbox shell` still could not launch the GUI on NixOS:

1. **`package.nix` `buildInputs`/`nativeBuildInputs`** — link-time and
   pkg-config discovery (the normal flow).
2. **`package.nix` `postFixup`/`postInstall` rpath or `makeWrapper`** —
   libraries opened via `dlopen()` are NOT `DT_NEEDED` entries, so the
   automatic rpath does not cover them. Extend the ELF rpath
   (`patchelf --set-rpath` on Linux) or wrap with `makeWrapper --set` so
   the installed binary finds them on non-NixOS Linux too.
3. **`devShells.default` runtime path** — `mkShell`'s `packages`/
   `buildInputs` only set *build* flags (`NIX_CFLAGS_COMPILE`,
   `NIX_LDFLAGS`, `PKG_CONFIG_PATH`). A `cargo run` binary still cannot
   `dlopen()` those libs at runtime — `LD_LIBRARY_PATH` is empty on
   NixOS. Mirror the Linux libs and export their lib dir:

   ```nix
   let
     linuxLibs = [ pkgs.libxkbcommon pkgs.wayland /* ... */ ];
   in
   pkgs.mkShell {
     packages = [ pkgs.rustc pkgs.cargo /* ... */ ]
       ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux linuxLibs;
     shellHook = pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
       export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath linuxLibs}:$LD_LIBRARY_PATH"
     '';
   }
   ```

   Keep the list lazy (define it in the per-system `let`, reference it only
   inside `optionals isLinux`) so darwin eval never forces nixpkgs attrs
   that don't exist on darwin.
4. **`devbox.json`** — same gap. Devbox installs packages into a nix
   profile whose `lib/` dir is not on the linker search path. Add the libs
   as **map-form packages restricted to Linux** (unrestricted entries for
   Linux-only nixpkgs attrs like `wayland`/`libGL` break `devbox install`
   on macOS), and export the profile lib dir in `init_hook`:

   ```json
   "packages": {
     "libxkbcommon": { "version": "latest",
       "platforms": ["x86_64-linux", "aarch64-linux"] }
   },
   "shell": { "init_hook": [
     "if [ \"$(uname -s)\" = \"Linux\" ]; then export LD_LIBRARY_PATH=\"$PWD/.devbox/nix/profile/default/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\"; fi"
   ]}
   ```

   Platform-restricted packages are omitted from `devbox.lock` when the
   lock is generated on a non-matching platform; the first `devbox install`
   on Linux resolves and records them — expected, not lockfile corruption.

**Detection:** scan for GUI frameworks — `eframe`/`winit`/`wgpu`,
`gtk`/`webkit2gtk`/`libsoup`, `sdl2`, `glfw`, `tao`/`wry`, `tkinter`,
`PyGObject`/`gi`. To enumerate the exact system libs, check the project's
**own CI runtime install list** (apt/dnf/apk packages installed before
running the app) — it is the most reliable signal for what the binary
dlopens at runtime, and mirrors cleanly onto nixpkgs attr names.

---

## Build-Time Network Fetches

**CRITICAL**: Nix builds run in a sandbox with **no network access**. Any
build step that fetches resources from the network at build time will fail
inside the Nix sandbox. This is distinct from runtime network access (which
is fine) — it is specifically about fetches that happen during `npm run
build`, `cargo build`, `next build`, or equivalent.

**Common offenders:**

1. **`next/font/google`** (Next.js) — fetches Google Fonts (Inter, Roboto,
   etc.) at build time. The Nix build fails with a network error during
   `next build`. This is the most common build-time network fetch in
   Next.js projects. (Reference: 9router PR #1405 — the prototype had to
   neutralize `next/font/google`'s build-time fetch of Inter, scoped to
   the Nix derivation only.)

2. **Remote asset downloads** — build scripts that `curl`/`wget` assets
   (images, fonts, binaries) during the build.

3. **API calls during build** — telemetry, analytics, or feature-flag
   calls that fire during the build step.

4. **`postinstall` scripts with network calls** — some packages fetch
   prebuilt binaries during `npm install` (e.g. `esbuild`, `sharp`,
   `@swc/core`). Nix's `fetchNpmDeps` prefetches these offline, but
   packages that bypass the npm lifecycle hooks can still fail.

**How to detect:**

```bash
# Next.js font fetches
grep -r "next/font/google" --include="*.ts" --include="*.tsx" --include="*.js" --include="*.jsx" .
grep -r "next/font" --include="*.ts" --include="*.tsx" . | grep -i "google\|inter\|roboto"

# Remote downloads in build scripts
grep -rE "curl |wget |fetch\(" scripts/ build/ Makefile 2>/dev/null
grep -rE "https?://" next.config.* webpack.config.* 2>/dev/null

# Postinstall network calls
grep -r "postinstall" package.json
```

**How to handle:**

- **Scope the fix to the Nix derivation only** — do NOT touch the
  Docker/npm build path. The project's own CI and Docker builds need
  network access; only the Nix sandbox doesn't.
- **`next/font/google`**: Use `postPatch` to replace the font import with
  a no-op stub. The Nix build falls back to the system sans-serif stack
  already in the Tailwind/base CSS; Docker/npm builds keep the real
  self-hosted Google font. Concrete pattern (from 9router PR #1405):

  ```nix
  postPatch = ''
    node -e '
      const fs = require("fs");
      const p = "src/app/layout.js";
      let s = fs.readFileSync(p, "utf8");
      s = s.replace(/import \{ Inter \} from "next\/font\/google";\n/, "");
      s = s.replace(/const inter = Inter\(\{[^}]*\}\);/, "const inter = { variable: \"\" };");
      fs.writeFileSync(p, s);
    '
  '';
  ```

  Alternatively, vendor the font files into the repo and use
  `next/font/local`.
- **Next.js telemetry**: Set `env.NEXT_TELEMETRY_DISABLED = "1";` in the
  derivation. Next.js telemetry makes a network call during `next build`
  that fails in the sandbox. This is a build-time network fetch even for
  projects that don't use `next/font/google`.
- **Remote asset downloads**: Vendor the assets into the repo, or use
  Nix's `fetchurl`/`fetchzip` to prefetch them and pass the paths via
  environment variables.
- **API calls during build**: Guard with an environment variable
  (`BUILD_OFFLINE=1`) that skips the call when set. Set it in the Nix
  derivation's `preBuild`.

**Why this matters**: A project that builds fine in Docker or CI can fail
silently in Nix because the sandbox blocks network. The failure message is
often cryptic (a hung connection or DNS error) and doesn't obviously point
to a build-time fetch. Detecting these before writing the flake saves hours
of debugging.

---

## Gitignored Lockfiles

**CRITICAL**: Nix's `fetchNpmDeps` (used by `buildNpmPackage`) requires a
`package-lock.json` to prefetch dependencies deterministically offline. If
the project gitignores `package-lock.json` — either because it uses
`pnpm-lock.yaml`/`yarn.lock` instead, or because it has no lockfile at all
— the Nix build cannot compute the dependency hash.

This is distinct from the "Lockfiles in npm Tarballs" section above, which
covers `package-lock.json` excluded from npm-published tarballs. This
section covers the case where the lockfile is absent from the git
repository entirely.

**How to detect:**

```bash
# Check if package-lock.json is gitignored
git check-ignore package-lock.json

# Check if any lockfile exists
ls package-lock.json pnpm-lock.yaml yarn.lock bun.lock 2>/dev/null

# Check .gitignore for lockfile patterns
grep -E "package-lock|yarn.lock|pnpm-lock|bun.lock" .gitignore
```

**How to handle:**

- **Generate the lockfile as a pre-build step in the Nix derivation**:
  Run `npm install --package-lock-only` (or `npm install --lock-only`) in
  the `preConfigure` phase to generate `package-lock.json` before
  `fetchNpmDeps` runs. This keeps the lockfile out of the repo but
  makes it available for the Nix build.
- **Generate and commit the lockfile**: If the maintainer is open to it,
  generate `package-lock.json` and commit it. This is the simplest fix
  but may conflict with the project's policy of not committing lockfiles
  (e.g. when using pnpm as the primary package manager).
- **Keep the lockfile Nix-only**: Generate the lockfile in a separate
  directory or as a build artifact that is not committed to the repo.
  Document this in the PR body so reviewers understand why the lockfile
  appears in the Nix build but not in the repo.
- **For monorepos with multiple lockfiles**: Some projects have separate
  `package.json` files in subdirectories (e.g. a root app and a `cli/`
  wrapper), each needing its own lockfile. Generate lockfiles for each
  subdirectory that `fetchNpmDeps` needs to prefetch. (Reference: 9router
  PR #1405 — the prototype had to generate `package-lock.json` for both
  the root app and `cli/`.)

**Tradeoff**: Committing lockfiles makes the Nix build simpler but may
conflict with the project's package manager policy. Generating them in
the Nix build keeps the repo clean but adds complexity to the flake.
Discuss with the maintainer in the PR body.

---

## Postinstall Home-Directory Writes

**CRITICAL**: Some packages have `postinstall` scripts that write to the
user's home directory at install time (e.g. `~/.<project>/runtime/`).
These scripts fail in the Nix sandbox because:

1. The Nix store is read-only — you cannot write to `~/.<project>/`
   during the build.
2. The build runs as a non-root user with no home directory access.
3. Even if the write succeeded, it would be in the builder's
   ephemeral home, not the end user's home.

This is related to but distinct from the "Runtime Asset Dependencies"
pattern in Complex Distribution Requirements above. That section covers
binaries that expect sibling directories at runtime. This section covers
install-time scripts that write outside the build tree.

**Common offenders:**

1. **`better-sqlite3`** — compiles a native SQLite addon during
   `postinstall` and may write to a runtime directory.
2. **Systray libraries** — may install tray icons or helpers to a
   runtime directory.
3. **CLIs with self-update mechanisms** — some CLIs download runtime
   assets to `~/.<project>/runtime/` during `postinstall`.

**How to detect:**

```bash
# Check package.json for postinstall scripts
grep -r "postinstall" package.json

# Check for home-directory writes in install scripts
grep -rE "HOME|~/\." scripts/ install.* postinstall.* 2>/dev/null

# Check for runtime directory patterns
grep -rE "\.9router|\.<project>|runtime/" package.json scripts/ 2>/dev/null
```

**How to handle:**

- **Set `HOME=$TMPDIR` in `buildPhase`**: This redirects any home-directory
  writes to the sandbox's temp directory. Some packages check `$HOME`
  before running postinstall logic, so this prevents the write attempt
  even if the script runs. Use this alongside `--ignore-scripts` for
  defense in depth:

  ```nix
  buildPhase = ''
    runHook preBuild
    # Prevent postinstall scripts from writing to ~/.<project>/
    export HOME=$TMPDIR
    npm ci --ignore-scripts
    # ...
  '';
  ```

- **Skip the postinstall script in the Nix build**: Use
  `npm ci --ignore-scripts` (in a `stdenv.mkDerivation`) or
  `npmFlags = [ "--ignore-scripts" ]` (in `buildNpmPackage`) to skip
  all lifecycle scripts. This prevents the postinstall from running
  during the build.
- **Fall back to bundled alternatives at runtime**: Many projects have
  fallback behavior when the postinstall assets are absent. For example,
  9router falls back from `better-sqlite3` (native addon) to `sql.js`
  (pure JS) and from systray to no-tray behavior when the runtime
  directory is missing. Document this fallback in the PR body.
- **Provide the assets via Nix**: If the project requires the
  postinstall assets and has no fallback, use a Nix derivation to
  build/place them in the correct location relative to the binary,
  then wrap the binary with `makeWrapper` to set the path.

**Why this matters**: A project that installs fine via `npm install` can
fail in Nix because the postinstall script tries to write to a
home directory that doesn't exist in the sandbox. The error is often a
permission denied or ENOENT that doesn't obviously point to the
postinstall script. (Reference: 9router PR #1405 — `better-sqlite3` /
systray postinstall was skipped during the Nix build and fell back to
bundled `sql.js` + no-tray behavior at runtime.)

---

## Prebuilt Apps with In-Place Self-Mutation

**CRITICAL**: When the flake wraps a binary the project built elsewhere
(`flake_type=prebuilt_tarball`, `flake_type=npm_registry_tarball`, or
`flake_type=nixpkgs_override_attrs` which wraps upstream binaries via
nixpkgs' packaging) and the artifact is an
*application* — not a bare library — audit the packaged code for paths that
write beside the install location. The Nix store is read-only, so any
self-updater, in-app rollback, or self-repair path fails at runtime —
always, for every user.

This is the third case in the "writes that fail under Nix" trio, and the
only one that is a *runtime* property of the shipped artifact:

- **Postinstall Home-Directory Writes** (above) — install-*time* writes
  that fail inside the *build* sandbox.
- **Tauri "updater artifacts"** (Multi-Toolchain Desktop Apps) — *build-time*
  artifacts (`createUpdaterArtifacts`, signing) the derivation must not
  produce.
- **This section** — *runtime* self-mutation paths inside a prebuilt
  artifact the flake fetches and installs verbatim.

**How to detect**: Run `scripts/detect-self-mutation.sh <project-dir>` (Step
4c). It greps the source tree for self-mutation signals — `updater`,
`auto.?update`, `sparkle`, `squirrel`, `electron-updater`, `rollback`,
`self.?replace`/`self.?updat`, `swap.*relaunch`/`relaunch`,
`bundleURL`/`Bundle.main`/`installLocation` writes, `delta.?patch`/`bsdiff`/
`bspatch`, `self.?repair`, `check.?for.?updates` — and reports
`{ file, line, snippet, signals }` hits for triage. Dependency trees,
lockfiles, and build output are excluded.

**Triage each hit — not all writes are a problem.** For every reported hit,
determine whether the write target resolves to the install prefix or a
user-writable directory:

- **Install prefix** (the bundle dir, the directory containing the
  executable, `Contents/` paths inside a `.app`): **fails in `/nix/store`.**
  Every self-update, rollback, in-place patch, or self-repair write here
  breaks for every Nix-installed user.
- **User-writable dirs** (`~/Library/Application Support`, `~/.config`,
  `%APPDATA%`, platform caches): **fine.** Downloads of models, assets, or
  state into home are NOT a problem — the store is read-only, the home
  directory is not.

**Enumerate ALL in-place mutation paths — not just the first one found.**
Update check, install/apply, rollback, self-repair, delta patchers, and
auto-update frameworks (Sparkle, Squirrel, electron-updater, bespoke
`SimpleUpdater`-style classes) are separate entry points into the same
broken behavior. Gate one funnel, not each call site. (Reference: FluidVoice
PR #1160 — the first review fix gated only `startUpdateCheck`; a second
review round found `rollbackToLatestBackup` → `performSwapAndRelaunch` had
the identical failure mode. The final fix gated `latestRollbackBackup()` —
one funnel covering `hasRollbackBackup()`, `latestRollbackVersion()`, and
the throw path.)

**When install-prefix mutation exists, the PR MUST include a minimal source
patch** adding a store-path detection guard that suppresses ALL of them:

- **macOS**:
  `Bundle.main.bundleURL.resolvingSymlinksInPath().path.hasPrefix("/nix/store/")`.
  The `resolvingSymlinksInPath()` call is load-bearing — it resolves Nix
  profile and home-manager symlinks back to the real store path.
- **Linux**: resolve `/proc/self/exe` (readlink) and check for a
  `/nix/store/` prefix.

When the guard is active, the app should no-op automatic update checks and
show a "Managed by Nix" notice on manual checks, pointing users at
`nix profile upgrade` / `nix run github:...` for updates — Nix owns the
install lifecycle, not the app.

**PR body caveat (required):** note that the guard only takes effect in the
*first release built after merge*. Already-shipped binaries the flake wraps
keep the old behavior — the wrapped artifact predates the patch. This
pre-empts the reviewer question "does this fix the binary we're shipping?"

**Skip when:** `force_source_build=true`, no prebuilt artifacts exist, or
`detect-self-mutation.sh` reports `has_hits: false` (bare CLI/library
artifacts with no updater signals). A clean scan needs no patch and no PR
note — record `self_mutation_guard_added=false`.

# Prebuilt Tarball Flake

Use when the project publishes prebuilt release tarballs. Preserves exact layout and avoids complex builds. Exposes prebuilt as `#default` and from-source as `#source` so users get the fast path by default and the reproducible-from-source path on demand.

## Contents

- Standard variant (below) — bare-binary tarballs; the default
- [Release Version Authority](#release-version-authority) — stable release tags, not drifting manifests, are authoritative for prebuilt flakes
- [Desktop Installer and App Bundle Assets](#desktop-installer-and-app-bundle-assets) — `.AppImage`, `.deb`, `.dmg`, and Tauri `.app.tar.gz` packaging guidance
- [Darwin .app Zip Variant (Signed/Notarized GUI Apps)](#darwin-app-zip-variant-signednotarized-gui-apps) — `.zip` assets containing signed `.app` bundles; `dontFixup` preserves the Developer ID signature
- [Hybrid Fallback Variant (Partial Platform Coverage)](#hybrid-fallback-variant-partial-platform-coverage) — `#default` falls back to a source build on platforms without a prebuilt asset

## Release Version Authority

For a prebuilt flake, the authoritative version is the **selected stable GitHub
release** reported by `scripts/check-releases.sh` as `latest_stable_release` /
`latest_release` — not `Cargo.toml`, `package.json`, `tauri.conf.json`, or any
other checked-in manifest. Release pipelines often inject or rewrite versions
outside the repository. A desktop app may therefore ship stable release
`v1.0.19` while `tauri.conf.json` still says `1.0.1` and the Rust crate says
`0.0.0`; using either manifest would silently pin the flake to the wrong
artifact metadata.

Rules:

- Strip only the tag decoration needed for the Nix `version` field (`v1.0.19`
  → `1.0.19`; `desktop-v1.0.19` → `1.0.19`). Keep the **full release tag** for
  download URLs. If the tag is not exactly `v${version}`, add an explicit
  `releaseTag = "<full-tag>";` binding and interpolate
  `releases/download/${releaseTag}/${asset.file}` instead of assuming
  `v${version}`.
- Never use the first entry in the GitHub releases feed as the version. Preview
  and prerelease entries are often newer than stable. `check-releases.sh`
  already filters `prerelease`, draft, and preview/nightly/canary/rc-style
  identities; consume its output rather than reimplementing the selection.
- When the manifest and stable release disagree, mention the mismatch in the
  PR body so the maintainer understands why the flake does not mirror the
  manifest. Do not "fix" the flake by copying the stale manifest value.
- The hash automation workflow must update the flake from the same stable
  release selection. If the project uses nonstandard tag prefixes, teach the
  automation to rewrite both `version` and `releaseTag`.

## Desktop Installer and App Bundle Assets

`check-releases.sh` reports desktop release shapes in `desktop_asset_support`.
These assets are installable release artifacts, but they are not interchangeable
with bare-binary tarballs:

| Asset shape | Nix packaging guidance |
| --- | --- |
| `.AppImage` | Prefer `pkgs.appimageTools.wrapType2` for the common type-2 AppImage. Do not treat the AppImage as a plain statically linked binary: it embeds a squashfs runtime and must be extracted/wrapped so its dynamic libraries resolve. Add runtime libraries with `extraPkgs`; use `appimageTools.extractType2` when the bundle layout must be inspected. If upstream still publishes a type-1 image, use the corresponding type-1 helper rather than forcing type-2. |
| `.deb` | Unpack with `dpkg-deb -x` (or `pkgs.dpkg`) in a custom unpack phase, install the payload under `$out`, keep `autoPatchelfHook`, and add the ELF/runtime libraries the package depends on. Do not copy the `.deb` itself into the store as though it were an executable. |
| `.dmg` | Unpack with `pkgs.undmg`, copy the `.app` into `$out/Applications/`, and preserve the signed bundle byte-for-byte (`dontFixup = true`) when it is Developer ID signed/notarized. Use the `nixpkgs-26.05-darwin` legacy pin for `x86_64-darwin`. |
| `.app.tar.gz` | This is usually a Tauri updater bundle containing a `.app`, not a CLI tarball. Unpack it and package it with the same signed-bundle rules as a `.zip`/`.dmg` app. Prefer a `.dmg` when upstream publishes both, because the dmg is the user-facing installer artifact. |
| `.sig` | Detached updater/signature metadata. Never count it as platform coverage and never select it as the installable asset. If the project publishes a verification key, verify the signature before pinning; otherwise document in the PR body that the hash is checksum-verified but the signature format/key is not machine-verified. |
| `SHA256SUMS` / `SHA256SUMS.txt` / `<asset>.sha256` | Verification companions, not installable artifacts. Hash automation must consume them as expected hashes before pinning. They also must not satisfy ASSET_MAP matches. |

Minimal `.AppImage` shape:

```nix
prebuiltFor = system: let
  pkgs = nixpkgs.legacyPackages.${system};
  asset = assets.${system};
  src = pkgs.fetchurl {
    url = "https://github.com/<owner>/<repo>/releases/download/v${version}/${asset.file}";
    sha256 = asset.sha256;
  };
in pkgs.appimageTools.wrapType2 {
  pname = "<project-name>";
  inherit version src;
  extraPkgs = pkgs: with pkgs; [
    # Add the libraries the upstream AppImage dlopens/links, commonly:
    openssl webkitgtk_4_1 gtk3 libayatana-appindicator librsvg xdg-utils
  ];
  meta = {
    description = "<project description>";
    homepage = "https://github.com/<owner>/<repo>";
    license = pkgs.lib.licenses.<spdx>;
    mainProgram = "<binary-name>";
    platforms = systems;
    sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
  };
};
```

For `.deb` payloads, use a `stdenv.mkDerivation` skeleton like:

```nix
nativeBuildInputs = [ pkgs.dpkg pkgs.autoPatchelfHook ];
unpackPhase = ''
  runHook preUnpack
  dpkg-deb -x "$src" .
  runHook postUnpack
'';
installPhase = ''
  runHook preInstall
  mkdir -p "$out"
  cp -R usr/share "$out/share"
  mkdir -p "$out/bin"
  cp usr/bin/<binary-name> "$out/bin/<binary-name>"
  runHook postInstall
'';
```

Adapt the installed payload layout after inspecting the actual archive —
desktop files, icons, and helper binaries may live under `usr/share` or
`usr/lib/<project>` and are part of the completeness inventory, not optional
decoration.

```nix
{
  description = "<project description>";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }: let
    version = "<version>";

    assets = {
      "x86_64-linux" = {
        file = "<project>-linux-x64.tar.gz";
        sha256 = "<sha256>";
      };
      "aarch64-linux" = {
        file = "<project>-linux-arm64.tar.gz";
        sha256 = "<sha256>";
      };
      "x86_64-darwin" = {
        file = "<project>-darwin-x64.tar.gz";
        sha256 = "<sha256>";
      };
      "aarch64-darwin" = {
        file = "<project>-darwin-arm64.tar.gz";
        sha256 = "<sha256>";
      };
    };

    systems = builtins.attrNames assets;
    forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);

    # Prebuilt binary from release tarball
    projectFor = system: let
      pkgs = nixpkgs.legacyPackages.${system};
      asset = assets.${system};
    in pkgs.stdenv.mkDerivation {
      pname = "<project-name>";
      inherit version;

      src = pkgs.fetchurl {
        url = "https://github.com/<owner>/<repo>/releases/download/v${version}/${asset.file}";
        sha256 = asset.sha256;
      };

      sourceRoot = ".";

      nativeBuildInputs = pkgs.lib.optionals pkgs.stdenv.isLinux [ pkgs.autoPatchelfHook ];
      buildInputs = pkgs.lib.optionals pkgs.stdenv.isLinux [ pkgs.stdenv.cc.cc.lib ];

      dontConfigure = true;
      dontBuild = true;

      installPhase = ''
        runHook preInstall
        mkdir -p "$out"
        cp -r bin "$out/bin"
        cp -r runtime "$out/runtime"
        chmod +x "$out/bin/<binary-name>"
        runHook postInstall
      '';

      meta = with pkgs.lib; {
        description = "<project description>";
        homepage = "https://github.com/<owner>/<repo>";
        downloadPage = "https://github.com/<owner>/<repo>/releases";
        license = licenses.<license>;
        mainProgram = "<binary-name>";
        platforms = systems;
        sourceProvenance = [ sourceTypes.binaryNativeCode ];
      };
    };

    # From-source build — fill in using the appropriate language-specific
    # template from references/flake-templates/source-build-*.md (Rust, Bun,
    # Node, Go, Python). The source build gives users a reproducible-from-source
    # path via `nix run .#source` / `nix build .#source` alongside the prebuilt
    # default. If the project cannot be built from source in Nix (e.g. complex
    # native addon setup with no nixpkgs support), remove the `source` outputs
    # from packages/apps below and document why in the PR body.
    sourceFor = system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in
      # === REPLACE THIS BLOCK with the language-specific source build ===
      # Example for Bun (see references/flake-templates/source-build/bun.md):
      #   pkgs.stdenv.mkDerivation { ... bun build --compile ... }
      # Example for Rust (see references/flake-templates/source-build/rust.md):
      #   pkgs.rustPlatform.buildRustPackage { ... }
      # Example for Go (see references/flake-templates/source-build/go.md):
      #   pkgs.buildGoModule { ... }
      throw "sourceFor not implemented — fill in from source-build-<lang>.md";
  in {
    packages = forAllSystems (system: rec {
      <project> = projectFor system;
      prebuilt = <project>;
      default = prebuilt;
      source = sourceFor system;
    });

    apps = forAllSystems (system: let
      # WARNING: do NOT replace this `let` binding with `rec` referencing the
      # `packages` attrset above. A `rec { default = { program = "${<project>}/bin/..."; }; }`
      # that names the binding `<project>` shadows the `let`-bound derivation, so
      # `${<project>}` interpolates the app attrset (a set, not a store path) and
      # throws "cannot coerce a set to a string" at `nix run` / `nix flake check`.
      # The separate `let <project>Pkg = projectFor system;` binding keeps the
      # derivation in scope as a store path. (Reference: nubjs/nub#169 fix commit.)
      <project>Pkg = projectFor system;
      sourcePkg = sourceFor system;
    in {
      <project> = {
        type = "app";
        program = "${<project>Pkg}/bin/<binary-name>";
      };
      prebuilt = {
        type = "app";
        program = "${<project>Pkg}/bin/<binary-name>";
      };
      default = {
        type = "app";
        program = "${<project>Pkg}/bin/<binary-name>";
      };
      source = {
        type = "app";
        program = "${sourcePkg}/bin/<binary-name>";
      };
    });

    checks = forAllSystems (system: {
      # CI exercises both the prebuilt and source outputs
      prebuilt = projectFor system;
      source = sourceFor system;
    });
  };
}
```

Key details:
- Explicit SHA256 hashes per platform for reproducibility
- Preserves exact layout (bin/ + runtime/ as-is from tarball)
- Uses `autoPatchelfHook` for Linux glibc linking
- No wrapper scripts — binary is real file with runtime/ as sibling
- Uses `nixpkgs-unstable` for broader platform support
- **Target set is the 4 glibc+darwin systems** (`x86_64`/`aarch64` × `linux`/`darwin`). Exclude win32 (not a Nix target) and musl tarballs (the glibc tarballs already cover Linux Nix systems). See `references/flake-templates/darwin-framework-note.md` for darwin-specific caveats.
- **Platform scope narrowing**: When Step 4a's `detect-platform-scope.sh` reports `platform_scope=darwin_only` or `linux_only`, remove the `assets` entries and `systems` for the excluded OS family. Do NOT add outputs for platforms the project doesn't support by design — a macOS menu-bar app's flake should only have `x86_64-darwin` and `aarch64-darwin` entries. The `meta.platforms` list should match `target_platforms`. See `references/architecture-analysis.md` — Inherent Platform Scope.
- **Named outputs**: The flake exposes four outputs: `#prebuilt` (prebuilt binary, fast), `#source` (from-source build, reproducible), `#default` (alias for `#prebuilt`), and `#<project-name>` (alias for `#prebuilt`). Users can `nix run .#prebuilt` or `nix run .#source` explicitly, or just `nix run .` for the default (prebuilt). Fill in `sourceFor` using the appropriate language-specific template from `references/flake-templates/source-build-*.md`. The `checks` attrset exercises both `prebuilt` and `source` so CI catches breakage in either path.
- **If source build is not feasible** (e.g. complex native addon setup with no nixpkgs support), remove the `source` outputs from `packages`, `apps`, and `checks`, and document why in the PR body. The prebuilt-only flake is still acceptable when accompanied by hash automation + CI.
- **Runtime self-mutation audit (Step 4c)**: The prebuilt artifact runs from the read-only store. If the packaged app ships an in-app updater, rollback, or self-repair path that writes beside the install location, the PR must include a source patch gating ALL such paths behind a store-path check. Run `scripts/detect-self-mutation.sh` and see `references/architecture-analysis.md` — Prebuilt Apps with In-Place Self-Mutation.

---

## Darwin .app Zip Variant (Signed/Notarized GUI Apps)

Use when the release asset is a **`.zip` containing a signed, notarized macOS
`.app` bundle** instead of a tarball of bare binaries — the common shape for
macOS GUI apps (menu-bar apps, Tauri/SwiftUI apps, Electron `.app` zips).

**When to use this variant:**
- Step 4a's `detect-platform-scope.sh` reports `platform_scope=darwin_only`
  (or the project's inherent scope is darwin-only — a macOS GUI app cannot
  run elsewhere), AND
- `check-releases.sh` finds a release asset that is a `.zip` unpacking to
  `<App>.app` (a signed Developer ID bundle), AND
- The app is signed/notarized — `xcodebuild`, signing, and entitlements
  **cannot run in the Nix sandbox** (no keychain, no Apple notarization
  service), so the prebuilt bundle is the only Gatekeeper-clean artifact.
  There is no `#source` output.

**Key differences from the standard template:**
- `.zip` src → `sourceRoot = "."` + `nativeBuildInputs = [ pkgs.unzip ]`
  (stdenv's unpackPhase needs unzip on PATH for zip archives).
- **`dontFixup = true` — required.** stdenv's fixupPhase would `strip` the
  Mach-O binaries and `patchShebangs` the bundle's scripts, rewriting bytes
  inside the bundle and **invalidating the Developer ID signature** — the
  installed app then fails Gatekeeper with "is damaged and can't be opened."
  `dontFixup` preserves the signature byte-for-byte.
- Install the bundle to `$out/Applications/<App>.app` (the canonical macOS
  app location), and expose a `$out/bin/<name>` symlink into
  `Contents/MacOS/<binary>` so `nix run github:...` and CLI invocation work.
- **Two-input structure** — `x86_64-darwin` uses the `nixpkgs-26.05-darwin`
  legacy pin (`nixpkgs-darwin-legacy` input); `aarch64-darwin` uses
  `nixpkgs-unstable`. See `darwin-legacy-pin.md` for the rationale — Intel
  Macs on older macOS break against unstable's SDK requirements.
- `meta.sourceProvenance = [ sourceTypes.binaryNativeCode ]` — the bundle is
  a prebuilt binary artifact, declared so consumers know it is not
  source-derived.
- **No `#source` / `#prebuilt` split** — only `#default` and `#<project>`
  outputs. There is no reproducible-from-source path for a signed macOS app.
- **Step 4c self-mutation audit applies doubly** — GUI apps commonly ship
  Sparkle/bespoke updaters and rollback paths; every one of them writes
  inside the `.app` bundle and fails on the read-only store. Run
  `scripts/detect-self-mutation.sh` and see
  `references/architecture-analysis.md` — Prebuilt Apps with In-Place
  Self-Mutation.

```nix
{
  description = "<project description>";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    # x86_64-darwin legacy pin — Intel Macs on older macOS break against
    # unstable's SDK requirements. See references/flake-templates/darwin-legacy-pin.md.
    nixpkgs-darwin-legacy.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
  };

  outputs = { self, nixpkgs, nixpkgs-darwin-legacy }: let
    version = "<version>";

    assets = {
      "x86_64-darwin" = {
        file = "<App>-<version>.zip";  # zip containing <App>.app
        sha256 = "<sha256>";
      };
      "aarch64-darwin" = {
        file = "<App>-<version>.zip";
        sha256 = "<sha256>";
      };
    };

    systems = builtins.attrNames assets;
    forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);

    # x86_64-darwin uses the legacy pin; aarch64-darwin uses unstable.
    pkgsFor = system:
      if system == "x86_64-darwin"
      then nixpkgs-darwin-legacy.legacyPackages.${system}
      else nixpkgs.legacyPackages.${system};

    appFor = system: let
      pkgs = pkgsFor system;
      asset = assets.${system};
    in pkgs.stdenv.mkDerivation {
      pname = "<project-name>";
      inherit version;

      src = pkgs.fetchurl {
        url = "https://github.com/<owner>/<repo>/releases/download/v${version}/${asset.file}";
        sha256 = asset.sha256;
      };

      sourceRoot = ".";
      nativeBuildInputs = [ pkgs.unzip ];

      dontConfigure = true;
      dontBuild = true;
      # CRITICAL: preserve the Developer ID signature byte-for-byte.
      # stdenv fixup (strip, patchShebangs) rewrites bytes inside the bundle
      # and invalidates the signature — the installed app then fails
      # Gatekeeper with "<App> is damaged and can't be opened."
      dontFixup = true;

      installPhase = ''
        runHook preInstall
        mkdir -p "$out/Applications" "$out/bin"
        cp -R "<App>.app" "$out/Applications/<App>.app"
        ln -s "$out/Applications/<App>.app/Contents/MacOS/<binary-name>" \
              "$out/bin/<project-name>"
        runHook postInstall
      '';

      meta = with pkgs.lib; {
        description = "<project description>";
        homepage = "https://github.com/<owner>/<repo>";
        downloadPage = "https://github.com/<owner>/<repo>/releases";
        license = licenses.<license>;
        mainProgram = "<project-name>";
        platforms = systems;
        sourceProvenance = [ sourceTypes.binaryNativeCode ];
      };
    };
  in {
    packages = forAllSystems (system: rec {
      <project> = appFor system;
      default = <project>;
    });

    apps = forAllSystems (system: let
      appPkg = appFor system;
    in {
      <project> = {
        type = "app";
        program = "${appPkg}/bin/<project-name>";
      };
      default = {
        type = "app";
        program = "${appPkg}/bin/<project-name>";
      };
    });

    checks = forAllSystems (system: {
      default = appFor system;
    });
  };
}
```

**PR body notes for this variant (pre-empt the expected reviewer questions):**
- **Why no `#source` output**: `xcodebuild`, code signing, and entitlements
  cannot run in the Nix sandbox — a source build would produce an unsigned,
  un-notarized bundle that fails Gatekeeper. The prebuilt bundle is the only
  Gatekeeper-clean artifact. Reviewers accept this when it's explained
  proactively (FluidVoice PR #1160 shipped exactly this shape).
- **Why darwin-only**: the app is inherently macOS-only (Step 4a platform
  scope) — the flake does not claim Linux support.
- **Version verification in CI**: the bundle has no `--version` flag, so
  `nix.yml` must assert `CFBundleShortVersionString` equals the flake
  `version` (and `codesign --verify --deep --strict` the installed bundle).
  See `references/advanced/github-actions-nix.md` — Version Verification for
  Artifacts Without a CLI Flag.
- **Self-mutation caveat**: if Step 4c added a store-path guard patch, note
  it only takes effect in the first release built after merge — the shipped
  binary keeps the old behavior.

---

## Hybrid Fallback Variant (Partial Platform Coverage)

Use when `check-releases.sh` reports `partial_platform_coverage: true` — the
project ships prebuilt binaries for **some** but not all 4 target Nix systems,
AND source build is feasible for the missing platforms. This variant makes
`#default` fall back to a from-source build on platforms that lack a prebuilt
binary, so `nix run github:...` works on every buildable platform instead of
failing on the ones the project didn't ship a binary for.

**When to use this variant:**
- `partial_platform_coverage=true` (at least one but fewer than 4 of the target
  systems has a prebuilt asset)
- Source build is feasible in Nix for the project's language (Rust, Go, Node,
  Bun, Python, etc. all have source-build templates)
- `force_source_build=false` (the maintainer did not request a pure source build)

**When NOT to use this variant:**
- All 4 target systems have prebuilt assets → use the standard template above
- No prebuilt assets at all → use a pure source-build flake (Step 12 source-build branch)
- Source build is infeasible for the missing platform(s) → use the standard
  prebuilt-only template and document the platform gap in the PR body. The flake
  correctly only supports platforms the project ships binaries for; that is the
  project's release policy, not a flake bug.
- `force_source_build=true` → use a pure source-build flake (the maintainer
  explicitly rejected prebuilt binaries)

**Key differences from the standard template:**
- `systems` = union of prebuilt-asset platforms and source-build-capable
  platforms (not just `builtins.attrNames assets`)
- `#prebuilt` = prebuilt binary, only on platforms that have a release asset.
  Omitted on platforms without a prebuilt asset, so `nix run .#prebuilt`
  correctly errors "package not available" on unsupported platforms instead of
  silently building from source.
- `#source` = source build on **all** buildable platforms (the union).
- `#default` = `if assets ? ${system} then prebuilt else source` — prebuilt
  where available, source fallback where not.
- `#<project-name>` = alias for `#default` (not `#prebuilt`).
- The `checks` attrset exercises `#source` on all systems and `#prebuilt` only
  on systems that have a prebuilt asset.

```nix
{
  description = "<project description>";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }: let
    version = "<version>";

    # Prebuilt release assets — ONLY for platforms the project ships a binary
    # for. Omit platforms with no release asset; they get the source fallback.
    assets = {
      "x86_64-linux" = {
        file = "<project>-linux-x64.tar.gz";
        sha256 = "<sha256>";
      };
      "aarch64-linux" = {
        file = "<project>-linux-arm64.tar.gz";
        sha256 = "<sha256>";
      };
      # x86_64-darwin OMITTED — project does not ship a prebuilt binary for it.
      "aarch64-darwin" = {
        file = "<project>-darwin-arm64.tar.gz";
        sha256 = "<sha256>";
      };
    };

    # The 4 standard Nix target systems. The flake supports all of them —
    # prebuilt where a release asset exists, source build where it doesn't.
    allSystems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
    forAllSystems = f: nixpkgs.lib.genAttrs allSystems (system: f system);

    # Prebuilt binary from release tarball — only defined for systems in `assets`.
    prebuiltFor = system: let
      pkgs = nixpkgs.legacyPackages.${system};
      asset = assets.${system};
    in pkgs.stdenv.mkDerivation {
      pname = "<project-name>";
      inherit version;

      src = pkgs.fetchurl {
        url = "https://github.com/<owner>/<repo>/releases/download/v${version}/${asset.file}";
        sha256 = asset.sha256;
      };

      sourceRoot = ".";

      nativeBuildInputs = pkgs.lib.optionals pkgs.stdenv.isLinux [ pkgs.autoPatchelfHook ];
      buildInputs = pkgs.lib.optionals pkgs.stdenv.isLinux [ pkgs.stdenv.cc.cc.lib ];

      dontConfigure = true;
      dontBuild = true;

      installPhase = ''
        runHook preInstall
        mkdir -p "$out"
        cp -r bin "$out/bin"
        cp -r runtime "$out/runtime"
        chmod +x "$out/bin/<binary-name>"
        runHook postInstall
      '';

      meta = with pkgs.lib; {
        description = "<project description>";
        homepage = "https://github.com/<owner>/<repo>";
        downloadPage = "https://github.com/<owner>/<repo>/releases";
        license = licenses.<license>;
        mainProgram = "<binary-name>";
        platforms = builtins.attrNames assets;
        sourceProvenance = [ sourceTypes.binaryNativeCode ];
      };
    };

    # From-source build — fill in using the appropriate language-specific
    # template from references/flake-templates/source-build-*.md (Rust, Bun,
    # Node, Go, Python). Defined for ALL systems in allSystems, not just the
    # ones missing a prebuilt asset — this lets users explicitly choose
    # `nix run .#source` on any platform for a reproducible-from-source path.
    sourceFor = system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in
      # === REPLACE THIS BLOCK with the language-specific source build ===
      # Example for Rust (see references/flake-templates/source-build/rust.md):
      #   pkgs.rustPlatform.buildRustPackage { ... }
      # Example for Go (see references/flake-templates/source-build/go.md):
      #   pkgs.buildGoModule { ... }
      throw "sourceFor not implemented — fill in from source-build-<lang>.md";

    # The default output: prebuilt where available, source fallback where not.
    # This is what `nix run github:...` and `nix profile add github:...` resolve
    # to. Users on platforms with a prebuilt binary get the fast path; users on
    # platforms the project doesn't ship a binary for get a from-source build
    # instead of a "package not available" error.
    defaultFor = system:
      if assets ? ${system}
      then prebuiltFor system
      else sourceFor system;
  in {
    packages = forAllSystems (system: let
      defaultPkg = defaultFor system;
    in rec {
      <project> = defaultPkg;
      default = defaultPkg;
      source = sourceFor system;
    } // nixpkgs.lib.optionalAttrs (assets ? ${system}) {
      prebuilt = prebuiltFor system;
    });

    apps = forAllSystems (system: let
      defaultPkg = defaultFor system;
      sourcePkg = sourceFor system;
    in rec {
      <project> = {
        type = "app";
        program = "${defaultPkg}/bin/<binary-name>";
      };
      default = {
        type = "app";
        program = "${defaultPkg}/bin/<binary-name>";
      };
      source = {
        type = "app";
        program = "${sourcePkg}/bin/<binary-name>";
      };
    } // nixpkgs.lib.optionalAttrs (assets ? ${system}) {
      prebuilt = {
        type = "app";
        program = "${prebuiltFor system}/bin/<binary-name>";
      };
    });

    checks = forAllSystems (system:
      { source = sourceFor system; }
      // nixpkgs.lib.optionalAttrs (assets ? ${system}) {
        prebuilt = prebuiltFor system;
      });
  };
}
```

Key details (hybrid variant):
- `allSystems` is the fixed 4-system target set, NOT `builtins.attrNames assets`.
  This ensures `#source` and `#default` are instantiated on every buildable
  platform, including ones without a prebuilt asset. **When Step 4a's
  `detect-platform-scope.sh` reports `platform_scope=darwin_only` or
  `linux_only`, replace `allSystems` with `target_platforms` from Step 4a** —
  the hybrid fallback fills gaps within the project's inherent scope, not
  beyond it. A darwin-only project with partial darwin coverage uses the
  hybrid variant with `allSystems = ["x86_64-darwin" "aarch64-darwin"]`; it
  does NOT add Linux systems. See `references/architecture-analysis.md` —
  Inherent Platform Scope.
- `assets` only contains entries for platforms with a prebuilt binary. The
  `assets ? ${system}` check gates `#prebuilt` availability per-platform.
- `defaultFor` is the per-system fallback: prebuilt if present, source otherwise.
- `#<project-name>` aliases `#default` (not `#prebuilt`) so
  `nix run .#<project-name>` works on every platform.
- `optionalAttrs` keeps `#prebuilt` out of the outputs attrset on platforms
  that don't have a prebuilt asset — `nix run .#prebuilt` on those platforms
  correctly errors "package not available" instead of silently falling back.
- The hash automation workflow (Step 16) only bumps hashes for platforms in
  `ASSET_MAP` (the prebuilt platforms). The `#source` output on fallback
  platforms tracks the git tag, not release assets — it is NOT hash-automated.
  See `references/advanced/hash-automation.md`.
- **If source build is not feasible** for the missing platform(s), do NOT use
  this variant. Use the standard prebuilt-only template and document the
  platform gap in the PR body. The flake correctly only supports platforms the
  project ships binaries for.

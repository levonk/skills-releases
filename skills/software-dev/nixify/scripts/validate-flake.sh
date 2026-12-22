#!/usr/bin/env bash
# Validate Nix flake: check, build, run, and test
# Usage: validate-flake.sh <binary-name> [project-name] [--verbose] [--skip-auxiliary]
#
# In addition to the default/source smoke checks, this script enumerates every
# packages.<host-system> output and builds auxiliary host outputs with
# `nix build --no-link`. A desktop app flake may expose outputs such as
# `prebuilt`, `appimage`, `deb`, or `dmg` whose fixed-output hashes are never
# realised when validation only builds `default` and runs `source`. Building
# every host-system package output is the deterministic catch for that class
# of stale-hash / broken-artifact bug. Use --skip-auxiliary only for a narrow
# debugging pass, never as the final pre-push validation.

set -euo pipefail

BINARY="${1:?Usage: validate-flake.sh <binary-name> [project-name] [--verbose] [--skip-auxiliary]}"
PROJECT_NAME="${2:-}"
VERBOSE=""
SKIP_AUXILIARY=""
for arg in "${@:3}"; do
  case "$arg" in
  --verbose) VERBOSE="--verbose" ;;
  --skip-auxiliary) SKIP_AUXILIARY="1" ;;
  "") ;;
  *)
    echo "Unknown flag: $arg" >&2
    exit 1
    ;;
  esac
done
# Backwards compatibility: the old third positional argument was the literal
# --verbose string and is handled by the loop above.

# Structural guard: a nixify flake MUST expose package outputs, not just
# devShells. A devShell-only flake cannot be installed via nix run / nix
# profile add / home-manager. (Reference: 9router PR #1405 review feedback.)
if ! grep -qE 'packages\.' flake.nix 2>/dev/null; then
	echo "FAILED: flake.nix has no packages output — devShell-only flakes are not installable"
	echo "  A nixify flake must expose packages.<system>.default (or a named output)"
	echo "  so users can run: nix run github:... / nix profile add github:..."
	exit 1
fi
echo "ok: flake.nix exposes package outputs"

run_step() {
	local desc="$1"
	shift
	if [ "$VERBOSE" = "--verbose" ]; then
		echo "Running: $desc"
		"$@" || {
			echo "FAILED: $desc"
			return 1
		}
		echo "PASSED: $desc"
	else
		"$@" >/dev/null 2>&1 || {
			echo "FAILED: $desc"
			return 1
		}
		echo "ok: $desc"
	fi
}

run_step "flake check --all-systems" nix flake check --all-systems --no-build
run_step "nix build" nix build .
run_step "binary --version" sh -c "result/bin/$BINARY --version"
run_step "nix run --help" nix run . -- --help

# Test the project-named output if a project name was given. Users naturally
# try .#<project-name>; a flake that only exposes `default` is reported broken.
if [ -n "$PROJECT_NAME" ] && nix flake show . 2>/dev/null | grep -q "packages\..*\.$PROJECT_NAME"; then
	run_step "nix run .#$PROJECT_NAME" nix run .#"$PROJECT_NAME" -- --help
fi

# Test named source output if it exists. The run smoke is appropriate here
# because source-build outputs are expected to expose the same CLI shape as
# default. Auxiliary non-CLI artifacts are built below but not executed.
if nix flake show . 2>/dev/null | grep -q 'source'; then
	run_step "nix run .#source" nix run .#source -- --help
fi

# Exercise every auxiliary package output for the host system. `nix flake
# check --all-systems --no-build` evaluates but does not realise fixed-output
# fetchers, and `nix build .` only realises default. Hash or installPhase bugs
# in desktop artifacts therefore survive validation unless the outputs are
# built explicitly. Aliases are cheap because Nix deduplicates the same
# derivation in the local cache.
if [ -z "$SKIP_AUXILIARY" ]; then
  HOST_SYSTEM=$(nix eval --raw --impure --expr builtins.currentSystem 2>/dev/null || echo "")
  if [ -n "$HOST_SYSTEM" ]; then
    OUTPUTS_JSON=$(nix eval --json ".#packages.$HOST_SYSTEM" --apply builtins.attrNames 2>/dev/null || echo '[]')
    if [ "$OUTPUTS_JSON" != '[]' ]; then
      while IFS= read -r output_name; do
        [ -n "$output_name" ] || continue
        case "$output_name" in
        default | source | "$PROJECT_NAME") continue ;;
        esac
        # Build only; do not execute auxiliary outputs. GUI apps, dmg/deb
        # artifacts, and installer packages often have no safe --help path.
        run_step "nix build .#$output_name (auxiliary host output)" nix build ".#$output_name" --no-link
      done < <(printf '%s' "$OUTPUTS_JSON" | jq -r '.[]' 2>/dev/null || true)
    fi
  fi
else
  echo "skip: auxiliary host package outputs (--skip-auxiliary)"
fi

echo "all checks passed"

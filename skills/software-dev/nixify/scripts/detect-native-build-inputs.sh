#!/usr/bin/env bash
# detect-native-build-inputs.sh — detect Rust native build-time inputs.
# Usage: detect-native-build-inputs.sh [project-dir] [--verbose]
#
# Rust crates ending in -sys often compile or link C libraries. Direct
# Cargo.toml entries are only half the signal: aws-lc-sys, openssl-sys,
# libgit2-sys, and similar crates are commonly TRANSITIVE dependencies that
# appear only in Cargo.lock. This script scans Cargo.toml files and Cargo.lock
# together and emits deterministic nativeBuildInputs/buildInputs guidance.
#
# Output JSON:
#   applicable: true when a Rust manifest or lockfile was found
#   rust_native_deps: array of { crate, sources, native_build_inputs,
#     build_inputs, reason }
#   native_build_inputs: deduplicated nix packages for nativeBuildInputs
#   build_inputs: deduplicated nix packages for buildInputs
#   devbox_packages: deduplicated nix packages to expose in devbox.json
#   requires_manual_feature_check: true when a dependency can switch between
#     system and vendored/bundled modes and Cargo features must be inspected
#
# The initial mapping is intentionally conservative. It exists because
# aws-lc-sys (often pulled transitively by rustls/aws-lc-rs) requires cmake in
# the offline Nix sandbox even when no direct dependency mentions aws-lc.

set -euo pipefail

DIR="${1:-.}"
VERBOSE=""
if [ "${2:-}" = "--verbose" ]; then
  VERBOSE="--verbose"
fi

if [ ! -d "$DIR" ]; then
  echo "error: directory '$DIR' not found" >&2
  exit 1
fi

manifests_file=$(mktemp)
scan_file=$(mktemp)
mapping_file=$(mktemp)
trap 'rm -f "$manifests_file" "$scan_file" "$mapping_file"' EXIT

# Root/workspace manifests and lockfiles. Keep the walk shallow and sorted so
# output is deterministic, but do not assume a fixed crates/*/ layout: Rust
# workspaces may use nested or project-specific member paths. Generated and
# vendored trees are excluded to avoid false positives from third-party code.
find "$DIR" -maxdepth 4 -type f \( -name Cargo.toml -o -name Cargo.lock \) \
  -not -path '*/target/*' \
  -not -path '*/node_modules/*' \
  -not -path '*/.git/*' \
  -not -path '*/vendor/*' \
  2>/dev/null | sort -u >"$manifests_file"

if [ ! -s "$manifests_file" ]; then
  jq -nc '{applicable:false,rust_native_deps:[],native_build_inputs:[],build_inputs:[],devbox_packages:[],requires_manual_feature_check:false,manifests_scanned:[]}'
  exit 0
fi

# crate|native csv|build csv|manual feature check (true/false)|reason
# Keep aws-lc first: it is the incident driver and is usually transitive.
cat >"$mapping_file" <<'MAPPING'
aws-lc-sys|cmake||false|aws-lc-sys compiles AWS-LC with CMake in the offline sandbox; it is usually transitive via rustls/aws-lc-rs
aws-lc-rs|cmake||false|aws-lc-rs pulls aws-lc-sys, whose C build requires CMake
openssl-sys|pkg-config|openssl|true|openssl-sys discovers system OpenSSL with pkg-config unless the vendored feature is enabled
openssl|pkg-config|openssl|true|the openssl crate normally links openssl-sys; inspect features for vendored OpenSSL
libgit2-sys|pkg-config|libgit2 openssl zlib|true|libgit2-sys links or builds libgit2 and commonly needs OpenSSL/zlib when not vendored
libssh2-sys|pkg-config|libssh2 openssl zlib|true|libssh2-sys links a native SSH/TLS stack unless its vendored feature is enabled
zlib-sys|pkg-config|zlib|false|zlib-sys links the system zlib library
libz-sys|pkg-config|zlib|false|libz-sys links the system zlib library
protobuf-src|protobuf|protobuf|false|protobuf-src compiles or locates the protobuf compiler/runtime
prost-build|protobuf||false|prost-build needs protoc available at build time unless vendored/generated protobufs are used
bindgen|clang|llvmPackages.libclang|true|bindgen needs libclang at build time; inspect whether pregenerated bindings avoid it
MAPPING

while IFS= read -r manifest; do
  [ -f "$manifest" ] || continue
  cat "$manifest" >>"$scan_file"
  printf '\n' >>"$scan_file"
done <"$manifests_file"

deps_json='[]'
while IFS='|' read -r crate native_csv build_csv manual reason; do
  # Match exact package/crate names, not substrings such as openssl-probe.
  # Read the scan file directly rather than piping a large concatenated
  # manifest/lockfile blob through grep -q. With pipefail, grep's early exit
  # can make printf die with SIGPIPE and falsely report "no match" on real
  # workspace-sized Cargo.lock files.
  if grep -Eq "(^|[^A-Za-z0-9_-])${crate}([^A-Za-z0-9_-]|$)" "$scan_file"; then
    native_json='[]'
    build_json='[]'
    if [ -n "$native_csv" ]; then
      native_json=$(printf '%s' "$native_csv" | jq -R 'split(" ")')
    fi
    if [ -n "$build_csv" ]; then
      build_json=$(printf '%s' "$build_csv" | jq -R 'split(" ")')
    fi
    sources_json='[]'
    while IFS= read -r manifest; do
      [ -f "$manifest" ] || continue
      if grep -Eq "(^|[^A-Za-z0-9_-])${crate}([^A-Za-z0-9_-]|$)" "$manifest"; then
        sources_json=$(jq -c --arg source "$manifest" '. + [$source]' <<<"$sources_json")
      fi
    done <"$manifests_file"
    deps_json=$(jq -c \
      --arg crate "$crate" \
      --arg reason "$reason" \
      --argjson sources "$sources_json" \
      --argjson native "$native_json" \
      --argjson build "$build_json" \
      --argjson manual "$([ "$manual" = true ] && echo true || echo false)" \
      '. + [{crate:$crate,sources:$sources,native_build_inputs:$native,build_inputs:$build,requires_manual_feature_check:$manual,reason:$reason}]' \
      <<<"$deps_json")
  fi
done <"$mapping_file"

native_json=$(jq -c '[.[].native_build_inputs[]] | unique' <<<"$deps_json")
build_json=$(jq -c '[.[].build_inputs[]] | unique' <<<"$deps_json")
manual_json=$(jq -c 'any(.requires_manual_feature_check)' <<<"$deps_json")
devbox_json=$(jq -c --argjson native "$native_json" --argjson build "$build_json" \
  '($native + $build) | unique | map(select(. != "llvmPackages.libclang"))' <<<"$deps_json")
manifests_json=$(jq -R . <"$manifests_file" | jq -s -c 'map(select(length > 0))')

result=$(jq -nc \
  --argjson deps "$deps_json" \
  --argjson native "$native_json" \
  --argjson build "$build_json" \
  --argjson devbox "$devbox_json" \
  --argjson manual "$manual_json" \
  --argjson manifests "$manifests_json" \
  '{applicable:true,rust_native_deps:$deps,native_build_inputs:$native,build_inputs:$build,devbox_packages:$devbox,requires_manual_feature_check:$manual,manifests_scanned:$manifests}')

if [ -n "$VERBOSE" ]; then
  jq . <<<"$result"
else
  jq -c . <<<"$result"
fi

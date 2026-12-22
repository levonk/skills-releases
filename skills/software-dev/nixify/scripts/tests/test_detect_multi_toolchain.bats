#!/usr/bin/env bats
# test_detect_multi_toolchain.bats — unit tests for detect-multi-toolchain.sh

SCRIPT_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-${BASH_SOURCE[0]}}")" && pwd)"
DETECT_SCRIPT="$SCRIPT_DIR/../detect-multi-toolchain.sh"
TEST_BASE="/tmp/skill-test/nixify-multi-toolchain"

setup_tauri_fixture() {
    local dir="$TEST_BASE/tauri-complete"
    rm -rf "$dir"
    mkdir -p "$dir/src-tauri" "$dir/scripts"
    cat > "$dir/src-tauri/Cargo.toml" <<'FIXTUREEOF'
[dependencies]
tauri = "2"
FIXTUREEOF
    cat > "$dir/src-tauri/tauri.conf.json" <<'FIXTUREEOF'
{
  "build": {"beforeBuildCommand": "node scripts/build-all.mjs"},
  "bundle": {
    "externalBin": ["bin/goose", "bin/buzz-cli"],
    "resources": {"resources/bin": "bin", "icons/icon.png": "icons/icon.png"}
  }
}
FIXTUREEOF
    cat > "$dir/package.json" <<'FIXTUREEOF'
{"scripts":{"build":"node scripts/build-all.mjs","build:goose":"node scripts/build-goose-acp.mjs"}}
FIXTUREEOF
    cat > "$dir/scripts/build-all.mjs" <<'FIXTUREEOF'
import './build-goose-acp.mjs';
FIXTUREEOF
    cat > "$dir/scripts/build-goose-acp.mjs" <<'FIXTUREEOF'
import fs from 'node:fs';
const url = 'https://example.com/goose';
fs.copyFileSync('/tmp/goose', 'resources/bin/goose');
// cargo build --release
FIXTUREEOF
    cat > "$dir/scripts/build-buzz-cli.mjs" <<'FIXTUREEOF'
// bun build ./cli.ts --outfile resources/bin/buzz-cli
FIXTUREEOF
    echo "$dir"
}

@test "inventories externalBin, resources, beforeBuildCommand, and download/compile helper scripts" {
    dir=$(setup_tauri_fixture)
    run bash "$DETECT_SCRIPT" "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r .framework)" = "tauri" ]
    [ "$(echo "$output" | jq -r '.tauri_completeness.external_bin | length')" = "2" ]
    [ "$(echo "$output" | jq -r '.tauri_completeness.resources | length')" = "2" ]
    [ "$(echo "$output" | jq -r '.tauri_completeness.before_build_command')" = "node scripts/build-all.mjs" ]
    echo "$output" | jq -e '.tauri_completeness.helper_scripts[] | select(.path == "scripts/build-goose-acp.mjs") | select((.actions | contains(["download"])) and (.actions | contains(["compile"])) and .stages_resource_directory)' >/dev/null
    echo "$output" | jq -e '.tauri_completeness.helper_scripts[] | select(.path == "scripts/build-buzz-cli.mjs") | select((.actions | contains(["compile"])) and .stages_resource_directory)' >/dev/null
    echo "$output" | jq -r '.subagent_checks[]' | grep -q 'every bundle.externalBin entry'
}

@test "helper scan does not report unrelated scripts that neither download/compile nor stage resources" {
    dir=$(setup_tauri_fixture)
    cat > "$dir/scripts/lint-docs.mjs" <<'FIXTUREEOF'
console.log('lint docs');
FIXTUREEOF
    run bash "$DETECT_SCRIPT" "$dir"
    [ "$status" -eq 0 ]
    ! echo "$output" | jq -e '.tauri_completeness.helper_scripts[] | select(.path == "scripts/lint-docs.mjs")' >/dev/null
}

@test "electron-native output is valid JSON" {
    dir="$TEST_BASE/electron-native"
    rm -rf "$dir"
    mkdir -p "$dir"
    cat > "$dir/package.json" <<'FIXTUREEOF'
{"dependencies":{"electron":"^33.0.0"}}
FIXTUREEOF
    run bash "$DETECT_SCRIPT" "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r .framework)" = "electron-native" ]
    echo "$output" | jq -e '.subagent_checks[0] | length > 0' >/dev/null
}

@test "object-shaped externalBin and resource entries are normalized to path/target and source/target" {
    dir="$TEST_BASE/tauri-object-shapes"
    rm -rf "$dir"
    mkdir -p "$dir/src-tauri"
    cat > "$dir/src-tauri/Cargo.toml" <<'FIXTUREEOF'
[dependencies]
tauri = "2"
FIXTUREEOF
    cat > "$dir/src-tauri/tauri.conf.json" <<'FIXTUREEOF'
{
  "bundle": {
    "externalBin": {"bin/goose": "bin/goose-x86_64"},
    "resources": [{"resources/bin": "bin"}]
  }
}
FIXTUREEOF
    run bash "$DETECT_SCRIPT" "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r '.tauri_completeness.external_bin[0].path')" = "bin/goose" ]
    [ "$(echo "$output" | jq -r '.tauri_completeness.external_bin[0].target')" = "bin/goose-x86_64" ]
    [ "$(echo "$output" | jq -r '.tauri_completeness.resources[0].source')" = "resources/bin" ]
    [ "$(echo "$output" | jq -r '.tauri_completeness.resources[0].target')" = "bin" ]
}

@test "multiline spawn command arrays count as compile while rustc -vV probes do not" {
    dir=$(setup_tauri_fixture)
    cat > "$dir/scripts/build-agent-command.mjs" <<'FIXTUREEOF'
import { spawnSync } from 'node:child_process';
import { copyFileSync } from 'node:fs';
const result = spawnSync(
  "cargo",
  [
    "build",
    "--locked",
  ],
);
copyFileSync('target/release/agent', 'src-tauri/resources/bin/agent');
FIXTUREEOF
    cat > "$dir/scripts/probe-only.mjs" <<'FIXTUREEOF'
const url = 'https://example.com/helper';
const version = spawnSync('rustc', ['-vV']);
copyFileSync('helper', 'src-tauri/resources/bin/helper');
FIXTUREEOF
    run bash "$DETECT_SCRIPT" "$dir"
    [ "$status" -eq 0 ]
    echo "$output" | jq -e '.tauri_completeness.helper_scripts[] | select(.path == "scripts/build-agent-command.mjs") | select(.actions | contains(["compile"]))' >/dev/null
    echo "$output" | jq -e '.tauri_completeness.helper_scripts[] | select(.path == "scripts/probe-only.mjs") | select((.actions | contains(["download"])) and ((.actions | contains(["compile"])) | not))' >/dev/null
}

#!/usr/bin/env bats
# test_detect_native_build_inputs.bats — unit tests for detect-native-build-inputs.sh

SCRIPT_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-${BASH_SOURCE[0]}}")" && pwd)"
DETECT_SCRIPT="$SCRIPT_DIR/../detect-native-build-inputs.sh"
TEST_BASE="/tmp/skill-test/nixify-native-inputs"

setup_scenario() {
    local scenario="$1"
    local dir="$TEST_BASE/$scenario"
    rm -rf "$dir"
    mkdir -p "$dir"
    echo "$dir"
}

@test "detects transitive aws-lc-sys from Cargo.lock and requires cmake" {
    dir=$(setup_scenario aws-lc)
    cat > "$dir/Cargo.toml" <<'FIXTUREEOF'
[package]
name = "fixture"
version = "0.1.0"
[dependencies]
rustls = { version = "0.23", features = ["aws-lc-rs"] }
FIXTUREEOF
    cat > "$dir/Cargo.lock" <<'FIXTUREEOF'
[[package]]
name = "aws-lc-sys"
version = "0.30.0"
FIXTUREEOF
    run bash "$DETECT_SCRIPT" "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r '.native_build_inputs | contains(["cmake"])')" = "true" ]
    echo "$output" | jq -e '.rust_native_deps[] | select(.crate == "aws-lc-sys") | select(.sources[0] | endswith("Cargo.lock"))' >/dev/null
}

@test "detects openssl-sys and reports pkg-config plus openssl with manual feature check" {
    dir=$(setup_scenario openssl)
    cat > "$dir/Cargo.lock" <<'FIXTUREEOF'
[[package]]
name = "openssl-sys"
version = "0.9.109"
FIXTUREEOF
    run bash "$DETECT_SCRIPT" "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r '.native_build_inputs | contains(["pkg-config"])')" = "true" ]
    [ "$(echo "$output" | jq -r '.build_inputs | contains(["openssl"])')" = "true" ]
    [ "$(echo "$output" | jq -r .requires_manual_feature_check)" = "true" ]
}

@test "non-Rust directory is not applicable" {
    dir=$(setup_scenario empty)
    run bash "$DETECT_SCRIPT" "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r .applicable)" = "false" ]
}

@test "large workspace lockfiles still detect transitive aws-lc-sys" {
    dir=$(setup_scenario aws-lc-large)
    cat > "$dir/Cargo.lock" <<'FIXTUREEOF'
[[package]]
name = "padding"
version = "0.1.0"
FIXTUREEOF
    for _ in $(seq 1 2000); do printf '# padding padding padding padding padding padding padding padding\n'; done >> "$dir/Cargo.lock"
    cat >> "$dir/Cargo.lock" <<'FIXTUREEOF'
[[package]]
name = "aws-lc-sys"
version = "0.30.0"
FIXTUREEOF
    run bash "$DETECT_SCRIPT" "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r '.native_build_inputs | contains(["cmake"])')" = "true" ]
}

@test "nested workspace member manifests are scanned without a lockfile" {
    dir=$(setup_scenario nested-workspace)
    mkdir -p "$dir/src/deep/member"
    cat > "$dir/src/deep/member/Cargo.toml" <<'FIXTUREEOF'
[dependencies]
openssl-sys = "0.9"
FIXTUREEOF
    run bash "$DETECT_SCRIPT" "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r '.build_inputs | contains(["openssl"])')" = "true" ]
    echo "$output" | jq -e '.manifests_scanned[] | select(endswith("src/deep/member/Cargo.toml"))' >/dev/null
}

#!/usr/bin/env bats
# Behavioral checks for the conditional Rust Anneal verification gate.

SCRIPT_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-${BASH_SOURCE[0]}}")" && pwd)"
RUST_HELPER="$SCRIPT_DIR/../rust-loop-helper.sh"

setup() {
    TEST_PROJECT="$BATS_TEST_TMPDIR/project"
    mkdir -p "$TEST_PROJECT"
    cd "$TEST_PROJECT" || return 1
    touch Cargo.toml
    # shellcheck disable=SC1090
    source "$RUST_HELPER"
    CAPTURED_COMMANDS="$BATS_TEST_TMPDIR/commands"
    : >"$CAPTURED_COMMANDS"
}

record_run_command() {
    printf '%s\n' "$*" >>"$CAPTURED_COMMANDS"
    return "${FAKE_COMMAND_EXIT:-0}"
}

@test "rust helper skips explicitly when no Anneal scope exists" {
    command_exists_in_env() { return 1; }
    run_command() { return 99; }

    run run_anneal_verification
    [ "$status" -eq 0 ]
    [[ "$output" == *"not configured; skipping"* ]]
}

@test "rust helper fails when ANNEAL_REQUIRED is set without a scope" {
    command_exists_in_env() { return 1; }
    run_command() { return 99; }

    export ANNEAL_REQUIRED=1
    run run_anneal_verification
    [ "$status" -ne 0 ]
    [[ "$output" == *"ANNEAL_REQUIRED=1"* ]]
}

@test "rust helper prefers a project formal-verify just recipe" {
    mkdir -p anneal
    printf '{}\n' >anneal/request.json
    cat >justfile <<'JUST'
formal-verify:
    @true
JUST
    command_exists_in_env() { return 0; }
    run_command() { record_run_command "$@"; }

    run run_anneal_verification
    [ "$status" -eq 0 ]
    run cat "$CAPTURED_COMMANDS"
    [ "$output" = "just formal-verify" ]
}

@test "rust helper prefers a project formal-verify recipe in uppercase Justfile" {
    mkdir -p anneal
    printf '{}\n' >anneal/request.json
    cat >Justfile <<'JUST'
formal-verify:
    @true
JUST
    command_exists_in_env() { return 0; }
    run_command() { record_run_command "$@"; }

    run run_anneal_verification
    [ "$status" -eq 0 ]
    run cat "$CAPTURED_COMMANDS"
    [ "$output" = "just formal-verify" ]
}

@test "rust helper falls back to cargo request verification" {
    mkdir -p anneal
    printf '{}\n' >anneal/request.json
    command_exists_in_env() { [[ "$1" == "cargo" ]]; }
    run_command() { record_run_command "$@"; }

    run run_anneal_verification
    [ "$status" -eq 0 ]
    run cat "$CAPTURED_COMMANDS"
    [ "$output" = "cargo anneal verify --request anneal/request.json --receipt-out target/anneal/receipt.json" ]
}

@test "rust helper falls back to cargo manifest and proof directory verification" {
    mkdir -p proof
    touch proof/Spec.lean proof/Proof.lean
    command_exists_in_env() { [[ "$1" == "cargo" ]]; }
    run_command() { record_run_command "$@"; }

    run run_anneal_verification
    [ "$status" -eq 0 ]
    run cat "$CAPTURED_COMMANDS"
    [ "$output" = "cargo anneal verify --manifest-path Cargo.toml --proof-dir proof --receipt-out target/anneal/receipt.json" ]
}

@test "rust helper treats verifier exit 3 as failure rather than proof" {
    mkdir -p anneal
    printf '{}\n' >anneal/request.json
    command_exists_in_env() { [[ "$1" == "cargo" ]]; }
    run_command() { return 3; }

    run run_anneal_verification
    [ "$status" -ne 0 ]
    [[ "$output" == *"never counts as proof"* || "$output" == *"UNVERIFIED_DEV_ONLY"* ]]
}

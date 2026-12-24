#!/usr/bin/env bats
# Behavioral checks for generated integrated Rust justfiles.

SCRIPT_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-${BASH_SOURCE[0]}}")" && pwd)"
ADOPT_SCRIPT="$SCRIPT_DIR/../adopt-project.sh"

setup() {
    TEST_PROJECT="$BATS_TEST_TMPDIR/project"
    mkdir -p "$TEST_PROJECT"
    # shellcheck disable=SC1090
    source "$ADOPT_SCRIPT"
}

@test "integrated Rust justfile parses and exposes validate plus formal-verify" {
    command -v just >/dev/null 2>&1 || skip "just not installed"

    run generate_integrated_justfile "$TEST_PROJECT" rust,cargo
    [ "$status" -eq 0 ]
    [ -f "$TEST_PROJECT/justfile" ]

    run just --summary --justfile "$TEST_PROJECT/justfile" --working-directory "$TEST_PROJECT"
    [ "$status" -eq 0 ]
    [[ "$output" == *"validate"* ]]
    [[ "$output" == *"formal-verify"* ]]
    [[ "$output" == *"formal_verify_impl"* ]]
    [[ "$output" == *"validate_impl"* ]]

    run cat "$TEST_PROJECT/justfile"
    [[ "$output" == *"ci: bootstrap validate build"* ]]
    [[ "$output" != *"|| ("* ]]
}

@test "integrated Rust formal_verify_impl fails explicitly when Anneal is unconfigured" {
    command -v just >/dev/null 2>&1 || skip "just not installed"

    run generate_integrated_justfile "$TEST_PROJECT" rust,cargo
    [ "$status" -eq 0 ]

    run just --justfile "$TEST_PROJECT/justfile" --working-directory "$TEST_PROJECT" formal_verify_impl
    [ "$status" -eq 2 ]
    [[ "$output" == *"Anneal is not configured"* ]]
}

@test "standalone Rust justfile parses and formal-verify fails explicitly when unconfigured" {
    command -v just >/dev/null 2>&1 || skip "just not installed"

    (cd "$TEST_PROJECT" && create_rust_justfile rust,cargo >/dev/null)
    [ -f "$TEST_PROJECT/justfile" ]

    run just --summary --justfile "$TEST_PROJECT/justfile" --working-directory "$TEST_PROJECT"
    [ "$status" -eq 0 ]
    [[ "$output" == *"validate"* ]]
    [[ "$output" == *"formal-verify"* ]]

    run just --justfile "$TEST_PROJECT/justfile" --working-directory "$TEST_PROJECT" formal-verify
    [ "$status" -eq 2 ]
    [[ "$output" == *"Anneal is not configured"* ]]
}

@test "generated Rust devbox.json is valid and includes validation tools" {
    command -v jq >/dev/null 2>&1 || skip "jq not installed"

    run generate_devbox_json "$TEST_PROJECT" "build_systems:rust,cargo|app_type:library|project_type:library"
    [ "$status" -eq 0 ]
    [ -f "$TEST_PROJECT/devbox.json" ]

    run jq -e '.packages | type == "array" and all(.[]; type == "string") and index("cargo-audit") != null and index("cargo-outdated") != null' "$TEST_PROJECT/devbox.json"
    [ "$status" -eq 0 ]
    [ "$output" = "true" ]

    run jq -e '.scripts.validate == "just validate_impl" and .scripts["formal-verify"] == "just formal_verify_impl"' "$TEST_PROJECT/devbox.json"
    [ "$status" -eq 0 ]
    [ "$output" = "true" ]
}

@test "integrated non-Rust justfile does not expose the Rust Anneal lane" {
    command -v just >/dev/null 2>&1 || skip "just not installed"

    run generate_integrated_justfile "$TEST_PROJECT" python,uv
    [ "$status" -eq 0 ]

    run just --summary --justfile "$TEST_PROJECT/justfile" --working-directory "$TEST_PROJECT"
    [ "$status" -eq 0 ]
    [[ "$output" != *"formal-verify"* ]]
    [[ "$output" != *"validate_impl"* ]]
}

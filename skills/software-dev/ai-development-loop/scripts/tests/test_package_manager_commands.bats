#!/usr/bin/env bats
# Behavioral checks for canonical package-manager command generation.

SCRIPT_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-${BASH_SOURCE[0]}}")" && pwd)"
NODE_HELPER="$SCRIPT_DIR/../node-loop-helper.sh"
PYTHON_HELPER="$SCRIPT_DIR/../python-loop-helper.sh"

setup() {
    TEST_PROJECT="$BATS_TEST_TMPDIR/project"
    mkdir -p "$TEST_PROJECT"
}

@test "node helper falls back to pnpm and emits pnpm script shorthand" {
    output="$(cd "$TEST_PROJECT" && bash "$NODE_HELPER" package-manager)"
    [ "$output" = "pnpm" ]

    justfile_output="$(cd "$TEST_PROJECT" && bash "$NODE_HELPER" generate-justfile)"
    [[ "$justfile_output" == *"    pnpm build"* ]]
    [[ "$justfile_output" == *"    pnpm lint"* ]]
    [[ "$justfile_output" == *"    pnpm test"* ]]
    [[ "$justfile_output" != *"pnpm run build"* ]]
}

@test "node helper keeps npm only for an explicit package-lock target project" {
    touch "$TEST_PROJECT/package.json" "$TEST_PROJECT/package-lock.json"
    output="$(cd "$TEST_PROJECT" && bash "$NODE_HELPER" package-manager)"
    [ "$output" = "npm" ]
}

@test "python helper falls back to uv for requirements-only projects" {
    touch "$TEST_PROJECT/requirements.txt"
    output="$(cd "$TEST_PROJECT" && bash "$PYTHON_HELPER" package-manager)"
    [ "$output" = "uv" ]

    install_cmd="$(cd "$TEST_PROJECT" && bash -c 'source "$1"; python_step_command uv install' _ "$PYTHON_HELPER")"
    [ "$install_cmd" = "uv venv --allow-existing .venv && uv pip install -r requirements.txt" ]
}

@test "python helper emits uv run command shapes for pyproject projects" {
    touch "$TEST_PROJECT/pyproject.toml"
    mkdir -p "$TEST_PROJECT/src"
    touch "$TEST_PROJECT/src/main.py"

    generated="$(cd "$TEST_PROJECT" && bash "$PYTHON_HELPER" generate-justfile)"
    [[ "$generated" == *"    uv sync"* ]]
    [[ "$generated" == *"    uv build"* ]]
    [[ "$generated" == *"    uv run pytest"* ]]
    [[ "$generated" == *"    uv run ruff check ."* ]]
    [[ "$generated" == *"    uv run mypy ."* ]]
    [[ "$generated" != *$'\n    pip '* ]]
}
@test "python helper entrypoint exposes accurate non-ticket commands" {
    help_output="$(bash "$PYTHON_HELPER" help)"
    [[ "$help_output" == *"  validate           Validate Python project prerequisites"* ]]
    [[ "$help_output" == *"  package-manager    Print the canonical package manager"* ]]
    [[ "$help_output" != *"next"* ]]
    [[ "$help_output" != *"reflect"* ]]
    [[ "$help_output" != *"no-tickets"* ]]
}

@test "node helper generates manager-appropriate audit commands" {
    generated="$(cd "$TEST_PROJECT" && bash "$NODE_HELPER" generate-justfile)"
    [[ "$generated" == *"    pnpm audit --audit-level moderate"* ]]
    [[ "$generated" != *"pnpm audit || pnpm audit"* ]]

    rm -f "$TEST_PROJECT/package.json"
    printf '{"name":"yarn-target"}
' > "$TEST_PROJECT/package.json"
    touch "$TEST_PROJECT/yarn.lock"
    generated="$(cd "$TEST_PROJECT" && bash "$NODE_HELPER" generate-justfile)"
    [[ "$generated" == *"    yarn audit"* ]]
    [[ "$generated" != *"yarn audit --audit-level moderate"* ]]
}

#!/usr/bin/env bats
# Behavioral checks for shared package-manager detection.

SCRIPT_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-${BASH_SOURCE[0]}}")" && pwd)"
DETECT_PM="$SCRIPT_DIR/../detect-package-manager.sh"

export DEVBOX_PROBE_TIMEOUT_SECS=2
export CLTOOL_PROBE_TIMEOUT_SECS=2
export CLTOOL_INSTALL_DISABLED=1

setup() {
    TEST_PROJECT="$BATS_TEST_TMPDIR/project"
    mkdir -p "$TEST_PROJECT"
}

run_detector() {
    (cd "$TEST_PROJECT" && env -u DEVBOX_SHELL_ENABLED -u IN_NIX_SHELL bash "$DETECT_PM" "$@") 2>/dev/null || true
}

@test "packageManager field wins and selects pnpm" {
    if [[ ! -f "$DETECT_PM" ]]; then
        skip "rendered detect-package-manager.sh not found; run just build current first"
    fi
    printf '{"packageManager":"pnpm@11.17.0"}\n' > "$TEST_PROJECT/package.json"
    output="$(run_detector .)"
    [ "$output" = "pnpm" ]
}

@test "fallback manager is pnpm rather than npm" {
    if [[ ! -f "$DETECT_PM" ]]; then
        skip "rendered detect-package-manager.sh not found; run just build current first"
    fi
    output="$(run_detector .)"
    [ "$output" = "pnpm" ]
}

@test "exec runner is the package manager operation runner not pnpm dlx" {
    if [[ ! -f "$DETECT_PM" ]]; then
        skip "rendered detect-package-manager.sh not found; run just build current first"
    fi
    output="$(run_detector . --exec)"
    [[ "$output" == *"pnpm" ]]
    [[ "$output" != *"pnpm dlx"* ]]
    [[ "$output" != *"bunx"* ]]
}

@test "package-lock remains an explicit npm target-project exception" {
    if [[ ! -f "$DETECT_PM" ]]; then
        skip "rendered detect-package-manager.sh not found; run just build current first"
    fi
    printf '{"name":"legacy"}\n' > "$TEST_PROJECT/package.json"
    touch "$TEST_PROJECT/package-lock.json"
    output="$(run_detector .)"
    [ "$output" = "npm" ]
}
@test "wrapper detection probes the target directory rather than caller cwd" {
    if [[ ! -f "$DETECT_PM" ]]; then
        skip "rendered detect-package-manager.sh not found; run just build current first"
    fi
    mkdir -p "$BATS_TEST_TMPDIR/fakebin" "$BATS_TEST_TMPDIR/caller"
    printf '#!/usr/bin/env bash
exit 0
' > "$BATS_TEST_TMPDIR/fakebin/mise"
    chmod +x "$BATS_TEST_TMPDIR/fakebin/mise"
    printf '{"name":"wrapped"}
' > "$TEST_PROJECT/package.json"
    touch "$TEST_PROJECT/.mise.toml"

    output="$(cd "$BATS_TEST_TMPDIR/caller" && env -u DEVBOX_SHELL_ENABLED -u IN_NIX_SHELL PATH="$BATS_TEST_TMPDIR/fakebin:$PATH" bash "$DETECT_PM" "$TEST_PROJECT" --json 2>/dev/null || true)"
    [[ "$output" == *'"runner":"mise exec -- pnpm"'* ]]
}

#!/usr/bin/env bats
# test_validate_flake.bats — unit tests for validate-flake.sh auxiliary output coverage

SCRIPT_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-${BASH_SOURCE[0]}}")" && pwd)"
VALIDATE_SCRIPT="$SCRIPT_DIR/../validate-flake.sh"
TEST_BASE="/tmp/skill-test/nixify-validate-flake"

setup_mock_flake() {
    local scenario="$1"
    local dir="$TEST_BASE/$scenario"
    rm -rf "$dir"
    mkdir -p "$dir/bin"
    cat > "$dir/flake.nix" <<'FIXTUREEOF'
{ outputs = { self, nixpkgs }: { packages.x86_64-darwin.default = {}; }; }
FIXTUREEOF
    cat > "$dir/bin/nix" <<'FIXTUREEOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_NIX_LOG"
case "$*" in
  "flake check --all-systems --no-build") exit 0 ;;
  "build .")
    mkdir -p result/bin
    cat > result/bin/buzz <<'BINEOF'
#!/usr/bin/env bash
echo buzz-test-version
BINEOF
    chmod +x result/bin/buzz
    exit 0
    ;;
  "run . -- --help"|"run .#buzz -- --help"|"run .#source -- --help") exit 0 ;;
  "flake show .")
    printf '%s\n' 'packages.x86_64-darwin.buzz' 'packages.x86_64-darwin.source'
    exit 0
    ;;
  "eval --raw --impure --expr builtins.currentSystem") printf 'x86_64-darwin'; exit 0 ;;
  "eval --json .#packages.x86_64-darwin --apply builtins.attrNames")
    printf '%s\n' '["default","source","buzz","appimage","deb"]'
    exit 0
    ;;
  "build .#appimage --no-link"|"build .#deb --no-link") exit 0 ;;
  *) exit 0 ;;
esac
FIXTUREEOF
    chmod +x "$dir/bin/nix"
    echo "$dir"
}

run_validate() {
    local dir="$1"
    shift
    env MOCK_NIX_LOG="$dir/nix.log" PATH="$dir/bin:$PATH" bash -c \
        'cd "$1" && shift && bash "$0" "$@"' "$VALIDATE_SCRIPT" "$dir" buzz buzz "$@"
}

@test "builds auxiliary host package outputs while skipping aliases" {
    dir=$(setup_mock_flake auxiliary)
    run run_validate "$dir"
    [ "$status" -eq 0 ]
    [[ "$output" == *"ok: nix build .#appimage (auxiliary host output)"* ]]
    [[ "$output" == *"ok: nix build .#deb (auxiliary host output)"* ]]
    [[ "$output" != *"auxiliary host output)"*".#buzz"* ]]
    [[ "$output" != *"auxiliary host output)"*".#source"* ]]
    run cat "$dir/nix.log"
    [[ "$output" == *"build .#appimage --no-link"* ]]
    [[ "$output" == *"build .#deb --no-link"* ]]
    [[ "$output" != *"build .#buzz --no-link"* ]]
    [[ "$output" != *"build .#source --no-link"* ]]
}

@test "--skip-auxiliary is explicit and does not build extra outputs" {
    dir=$(setup_mock_flake skip-auxiliary)
    run run_validate "$dir" --skip-auxiliary
    [ "$status" -eq 0 ]
    [[ "$output" == *"skip: auxiliary host package outputs (--skip-auxiliary)"* ]]
    run cat "$dir/nix.log"
    [[ "$output" != *"build .#appimage --no-link"* ]]
    [[ "$output" != *"build .#deb --no-link"* ]]
}

#!/usr/bin/env bats
# test_verify_consistency.bats — package-script extraction checks for
# verify_consistency.py. These tests exercise real command-classification
# behavior rather than reasserting literals.

SCRIPT_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-${BASH_SOURCE[0]}}")" && pwd)"
VERIFY_CONSISTENCY_PY="$SCRIPT_DIR/../verify_consistency.py"

@test "package script extraction distinguishes pnpm scripts from builtin commands" {
    if [[ ! -f "$VERIFY_CONSISTENCY_PY" ]]; then
        skip "rendered verify_consistency.py not found; run just build current first"
    fi

    python3 - "$VERIFY_CONSISTENCY_PY" <<'PY'
import importlib.util
import sys
from pathlib import Path

path = Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("verify_consistency", path)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

refs = module.extract_package_script_commands(
    "Run pnpm lint, pnpm run format:check, and npm run test:unit. "
    "Do not classify pnpm install, pnpm add eslint, pnpm exec tsc, or pnpm dlx skills."
)
scripts = {script for _display, script in refs}

assert "lint" in scripts
assert "format:check" in scripts
assert "test:unit" in scripts
for builtin in {"install", "add", "exec", "dlx"}:
    assert builtin not in scripts, builtin
assert not any(display.startswith("pnpm install") for display, _script in refs)
PY
}

@test "command existence reports only package scripts absent from package.json" {
    if [[ ! -f "$VERIFY_CONSISTENCY_PY" ]]; then
        skip "rendered verify_consistency.py not found; run just build current first"
    fi

    tmpdir="$BATS_TEST_TMPDIR/project"
    mkdir -p "$tmpdir"
    cat > "$tmpdir/package.json" <<'JSON'
{"scripts":{"lint":"eslint .","test":"vitest run"}}
JSON
    cat > "$tmpdir/AGENTS.md" <<'MD'
# AGENTS.md — fixture

Run `pnpm lint` before commit. Run `pnpm test` for verification. Never document
`pnpm missing-script` as an available command.
MD

    python3 - "$VERIFY_CONSISTENCY_PY" "$tmpdir" <<'PY'
import importlib.util
import sys
from pathlib import Path

script = Path(sys.argv[1])
root = Path(sys.argv[2])
spec = importlib.util.spec_from_file_location("verify_consistency", script)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

issues = module.check_command_existence(root / "AGENTS.md", root, verbose=False)
assert any("pnpm missing-script" in issue for issue in issues), issues
assert not any("pnpm lint" in issue for issue in issues), issues
assert not any("pnpm test" in issue for issue in issues), issues
PY
}

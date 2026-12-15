#!/usr/bin/env bats
# test_cli_tool_discovery.bats — regression tests for the shared
# cli-tool-discovery contract as materialized into shell-wrapper.

SCRIPT_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-${BASH_SOURCE[0]}}")" && pwd)"
CLI_TOOL_DISCOVERY_SH="$SCRIPT_DIR/../cli-tool-discovery.sh"
CLI_TOOL_DISCOVERY_PY="$SCRIPT_DIR/../../../../../includes/cli-tool-discovery.py"

@test "python runner reports missing uv without a pip fallback" {
    if [[ ! -f "$CLI_TOOL_DISCOVERY_SH" || ! -f "$CLI_TOOL_DISCOVERY_PY" ]]; then
        skip "rendered cli-tool-discovery files not found; run just build current first"
    fi

    python3 - "$CLI_TOOL_DISCOVERY_PY" <<'PY'
import importlib.util
import sys
from pathlib import Path
from unittest import mock

path = Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("cli_tool_discovery", path)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

with (
    mock.patch.object(module.shutil, "which", return_value=None),
    mock.patch.object(module, "_detect_wrapper", return_value=""),
    mock.patch.object(module, "_search_dirs", return_value=[]),
    mock.patch.object(module, "_get_repo_root", return_value=None),
    mock.patch.object(module, "_walk_up_find", return_value=None),
    mock.patch.object(module, "ensure_devbox_package", return_value=False) as ensure_devbox,
):
    result = module.resolve_runner("python")

ensure_devbox.assert_called_once_with("uv")
assert result["ecosystem"] == "python"
assert result["binary"] == "uv"
assert result["binary_status"] == "not_found"
assert result["script"] == "uv run --script"
assert result["package"] == "uvx"
assert result["fallback"] == ""
assert result["fallback_runner"] == ""
assert "pip" not in result["recommendation"]
assert result["recommendation"] == "uv not found; install before running python ad-hoc commands"
PY
}

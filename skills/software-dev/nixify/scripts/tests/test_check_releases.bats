#!/usr/bin/env bats
# test_check_releases.bats — unit tests for check-releases.sh
#
# Uses a mocked curl binary so release ordering, prerelease/preview filtering,
# desktop asset matching, and verification metadata are deterministic and
# network-free.

SCRIPT_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-${BASH_SOURCE[0]}}")" && pwd)"
CHECK_SCRIPT="$SCRIPT_DIR/../check-releases.sh"
TEST_BASE="/tmp/skill-test/nixify-check-releases"

setup_fixture() {
    local scenario="$1" json="$2"
    local dir="$TEST_BASE/$scenario"
    rm -rf "$dir"
    mkdir -p "$dir/bin"
    cat > "$dir/releases.json" <<JSONEOF
$json
JSONEOF
    cat > "$dir/bin/curl" <<'SHEOF'
#!/usr/bin/env bash
cat "$(dirname "$0")/../releases.json"
SHEOF
    chmod +x "$dir/bin/curl"
    echo "$dir"
}

run_with_fixture() {
    local dir="$1"
    env PATH="$dir/bin:$PATH" bash "$CHECK_SCRIPT" owner repo 2>/dev/null
}

@test "preview identity does not masquerade as stable even when prerelease flag is false" {
    dir=$(setup_fixture preview-first '[
      {"tag_name":"preview-v9.9.9","name":"Preview v9.9.9","draft":false,"prerelease":false,"assets":[{"name":"buzz_9.9.9_x86_64.AppImage","browser_download_url":"https://example/preview","size":1}]},
      {"tag_name":"v1.0.19","name":"v1.0.19","draft":false,"prerelease":false,"assets":[{"name":"buzz_1.0.19_x86_64.AppImage","browser_download_url":"https://example/stable","size":1}]}
    ]')
    run run_with_fixture "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r .latest_release)" = "v1.0.19" ]
    [ "$(echo "$output" | jq -r .release_selection)" = "stable_semver" ]
    [ "$(echo "$output" | jq -r '.asset_names | length')" = "1" ]
}

@test "desktop assets map to platforms and verification companions are metadata not installable coverage" {
    dir=$(setup_fixture desktop-assets '[
      {"tag_name":"v1.0.19","name":"v1.0.19","draft":false,"prerelease":false,"assets":[
        {"name":"Buzz_1.0.19_x86_64.AppImage","browser_download_url":"https://example/appimage","size":10},
        {"name":"Buzz_1.0.19_x86_64.AppImage.sig","browser_download_url":"https://example/appimage.sig","size":1},
        {"name":"Buzz_1.0.19_amd64.deb","browser_download_url":"https://example/deb","size":10},
        {"name":"Buzz_1.0.19_aarch64.dmg","browser_download_url":"https://example/dmg","size":10},
        {"name":"Buzz_1.0.19_x64.app.tar.gz","browser_download_url":"https://example/apptar","size":10},
        {"name":"Buzz_1.0.19_amd64.deb.sha256","browser_download_url":"https://example/deb.sha256","size":1},
        {"name":"SHA256SUMS.txt","browser_download_url":"https://example/sums","size":1}
      ]}
    ]')
    run run_with_fixture "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r '.platform_coverage["x86_64-linux"]')" = "true" ]
    [ "$(echo "$output" | jq -r '.platform_coverage["aarch64-darwin"]')" = "true" ]
    [ "$(echo "$output" | jq -r '.platform_coverage["x86_64-darwin"]')" = "true" ]
    [ "$(echo "$output" | jq -r '.desktop_asset_support.appimage')" = "true" ]
    [ "$(echo "$output" | jq -r '.desktop_asset_support.deb')" = "true" ]
    [ "$(echo "$output" | jq -r '.desktop_asset_support.dmg')" = "true" ]
    [ "$(echo "$output" | jq -r '.desktop_asset_support.app_tar_gz')" = "true" ]
    [ "$(echo "$output" | jq -r '.desktop_asset_support.detached_signatures')" = "true" ]
    [ "$(echo "$output" | jq -r '.desktop_asset_support.aggregate_sha256sums')" = "true" ]
    [ "$(echo "$output" | jq -r '.desktop_asset_support.per_file_sha256')" = "true" ]
    [ "$(echo "$output" | jq -r '.selected_assets[0].url')" = "https://example/appimage" ]
}

@test "non-semver non-prerelease release is explicit fallback rather than authoritative stable semver" {
    dir=$(setup_fixture fallback '[
      {"tag_name":"release-2026-02","name":"release-2026-02","draft":false,"prerelease":false,"assets":[{"name":"tool-linux-x86_64.tar.gz","browser_download_url":"https://example/t","size":1}]}
    ]')
    run run_with_fixture "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r .latest_release)" = "release-2026-02" ]
    [ "$(echo "$output" | jq -r .release_selection)" = "non_prerelease_fallback" ]
}

@test "updater feed identities are ignored even when they carry archive-shaped assets" {
    dir=$(setup_fixture updater-feed '[
      {"tag_name":"stable-feed","name":"stable-feed","draft":false,"prerelease":false,"assets":[{"name":"buzz-stable-feed.tar.gz","browser_download_url":"https://example/feed","size":1}]},
      {"tag_name":"v1.0.19","name":"v1.0.19","draft":false,"prerelease":false,"assets":[{"name":"buzz_1.0.19_x86_64.AppImage","browser_download_url":"https://example/stable","size":1}]}
    ]')
    run run_with_fixture "$dir"
    [ "$status" -eq 0 ]
    [ "$(echo "$output" | jq -r .latest_release)" = "v1.0.19" ]
    [ "$(echo "$output" | jq -r .release_selection)" = "stable_semver" ]
}

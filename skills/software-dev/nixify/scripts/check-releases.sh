#!/usr/bin/env bash
# Check for prebuilt release archives, desktop installers, and GitHub binary releases
# Usage: check-releases.sh <owner> <repo> [target_platforms_json] [--verbose]
#   target_platforms_json: optional JSON array of Nix systems to scope coverage
#     against (e.g. '["x86_64-darwin","aarch64-darwin"]'). When omitted, the
#     default 4-system set is used. Pass this from detect-platform-scope.sh
#     output so partial_platform_coverage is computed relative to the project's
#     inherent platform scope, not the full 4-system set.
# Output: JSON with has_tarballs, has_binary_releases, asset_names,
#         platform_coverage (per-system prebuilt asset presence),
#         partial_platform_coverage (true when some but not all target
#         systems have a prebuilt asset), latest_release (the selected stable
#         release tag), latest_stable_release (same value, explicit name),
#         latest_any_release (first non-draft release for diagnostics),
#         release_selection (stable_semver | non_prerelease_fallback | none),
#         desktop_asset_support (.AppImage/.deb/.dmg/.app.tar.gz, detached
#         signatures, aggregate SHA256SUMS, per-file .sha256), selected_assets
#         (name/url/size/digest metadata), and target_platforms.
# Use --verbose for full API responses
#
# Release selection contract:
#   - never treat the first entry in /releases as authoritative: preview and
#     prerelease entries are often newer than the stable release;
#   - prefer the newest non-draft, non-prerelease, non-preview release whose
#     tag ends in a semantic version (v1.2.3, 1.2.3, or desktop-v1.2.3) and
#     which carries an installable asset;
#   - reject preview/nightly/canary/beta/rc/dev/snapshot identities even when
#     the repository owner forgot to mark the GitHub release as a prerelease;
#   - fall back to the newest non-draft, non-prerelease, non-preview release
#     with an installable asset for projects with non-semver tags, but expose
#     release_selection=non_prerelease_fallback so the agent can inspect it;
#   - ignore updater-feed releases such as stable-feed/preview-feed because
#     they carry JSON manifests, not installable artifacts.

set -euo pipefail

OWNER="${1:?Usage: check-releases.sh <owner> <repo> [target_platforms_json] [--verbose]}"
REPO="${2:?Usage: check-releases.sh <owner> <repo> [target_platforms_json] [--verbose]}"
TARGET_PLATFORMS_JSON="${3:-}"
VERBOSE=""
if [ "${3:-}" = "--verbose" ] || [ "${4:-}" = "--verbose" ]; then
	VERBOSE="--verbose"
fi

# Default to the full 4-system set when no target_platforms is provided.
if [ -z "$TARGET_PLATFORMS_JSON" ] || [ "$TARGET_PLATFORMS_JSON" = "--verbose" ]; then
	TARGET_PLATFORMS_JSON='["x86_64-linux","aarch64-linux","x86_64-darwin","aarch64-darwin"]'
fi

if [ "$VERBOSE" = "--verbose" ]; then
	echo "Checking releases for $OWNER/$REPO..."
fi

RELEASES_JSON=$(curl -s "https://api.github.com/repos/$OWNER/$REPO/releases?per_page=100")

if [ "$VERBOSE" = "--verbose" ]; then
	echo "Releases JSON (first 200 chars): ${RELEASES_JSON:0:200}"
fi

# Select the stable release deterministically. GitHub returns releases in
# creation order, so .[0] can be a preview/prerelease even when a stable
# release exists. Feed releases (stable-feed/preview-feed) usually do not carry
# installable artifacts and therefore cannot satisfy release_candidate.
SELECTION_JSON=$(echo "$RELEASES_JSON" | jq -c '
  def installable_assets:
    [.assets[]?.name | ascii_downcase |
      select(test("\\.(tar\\.gz|tar\\.bz2|tar\\.xz|tgz|zip|dmg|deb|appimage)$"))
      | select(test("\\.sig$") | not)];
  def preview_identity:
    ([.tag_name, .name] | map(. // "" | ascii_downcase) |
      any(test("(^|[^a-z0-9])(preview|nightly|canary|alpha|beta|rc|dev|snapshot)([^a-z0-9]|$)")));
  def feed_identity:
    ([.tag_name, .name] | map(. // "" | ascii_downcase) |
      any(test("(^|[^a-z0-9])(stable-feed|preview-feed|updater-feed)([^a-z0-9]|$)")));
  def release_candidate:
    (.draft | not) and (.prerelease | not) and (preview_identity | not)
    and (feed_identity | not) and ((installable_assets | length) > 0);
  def stable_tag:
    .tag_name | test("(^|[^0-9])v?[0-9]+\\.[0-9]+\\.[0-9]+$");
  def stable_release:
    map(select(release_candidate and stable_tag)) | .[0] // null;
  def fallback_release:
    map(select(release_candidate)) | .[0] // null;
  if stable_release != null then
    {release: stable_release, selection: "stable_semver"}
  elif fallback_release != null then
    {release: fallback_release, selection: "non_prerelease_fallback"}
  else
    {release: null, selection: "none"}
  end
' 2>/dev/null || echo '{"release":null,"selection":"none"}')

LATEST_RELEASE=$(echo "$SELECTION_JSON" | jq -r '.release.tag_name // empty')
RELEASE_SELECTION=$(echo "$SELECTION_JSON" | jq -r '.selection // "none"')
LATEST_ANY_RELEASE=$(echo "$RELEASES_JSON" | jq -r 'map(select(.draft | not)) | .[0].tag_name // empty' 2>/dev/null || echo "")
SELECTED_ASSETS_JSON=$(echo "$SELECTION_JSON" | jq -c '.release.assets // []')
SELECTED_ASSET_METADATA_JSON=$(echo "$SELECTION_JSON" | jq -c '[.release.assets[]? | {name, url: .browser_download_url, size, digest: (.digest // null), content_type: (.content_type // null)}]' 2>/dev/null || echo '[]')

ASSETS=$(echo "$SELECTED_ASSETS_JSON" | jq -r '.[].name' 2>/dev/null || echo "")

if [ "$VERBOSE" = "--verbose" ]; then
  echo "Selected release: ${LATEST_RELEASE:-<none>} ($RELEASE_SELECTION)"
  echo "Selected assets: $ASSETS"
fi

# Check for tarball patterns. Tauri updater bundles use .app.tar.gz and match
# the .tar.gz suffix; detached .app.tar.gz.sig signatures do not.
TARBALLS=$(echo "$ASSETS" | grep -iE '\.(tar\.gz|tar\.bz2|tar\.xz|tgz)$' || echo "")
HAS_TARBALLS=false
if [ -n "$TARBALLS" ]; then
	HAS_TARBALLS=true
fi

# Check for platform-specific binary and desktop installer patterns.
PLATFORM_BINS=$(echo "$ASSETS" | grep -iE '(linux|darwin|windows|musl|macos|arm64|x86_64|aarch64|amd64|\.appimage$|\.deb$|\.dmg$|\.app\.tar\.gz$)' || echo "")
HAS_BINARY_RELEASES=false
if [ -n "$PLATFORM_BINS" ]; then
	HAS_BINARY_RELEASES=true
fi

if [ "$VERBOSE" = "--verbose" ]; then
	echo "Has tarballs: $HAS_TARBALLS"
	echo "Has binary releases: $HAS_BINARY_RELEASES"
fi

# Format selected asset names as JSON array. Build from the structured release
# payload rather than the newline rendering so an empty release is [] rather
# than [""].
ASSET_JSON=$(echo "$SELECTED_ASSETS_JSON" | jq -c '[.[].name]' 2>/dev/null || echo "[]")

# Detect per-platform prebuilt asset coverage. Desktop release assets often do
# not spell out the operating system in the architecture-independent way CLI
# tarballs do: Tauri commonly publishes Buzz_1.2.3_x86_64.AppImage,
# Buzz_1.2.3_amd64.deb, Buzz_1.2.3_x64.dmg, and
# Buzz_1.2.3_aarch64.app.tar.gz. The extension supplies the OS for those
# formats. Signature and checksum companions never count as installable
# platform coverage.
asset_matches_platform() {
  local name="$1"
	local system="$2"

  case "$name" in
  *.sig | *.sha256 | sha256sums | sha256sums.txt) return 1 ;;
  esac

	case "$system" in
	x86_64-linux)
    if { [[ "$name" == *linux* || "$name" == *gnu* ]]; } &&
      { [[ "$name" == *x86_64* || "$name" == *x64* || "$name" == *amd64* ]]; }; then
      return 0
    fi
    if [[ "$name" == *.appimage ]] &&
      { [[ "$name" == *x86_64* || "$name" == *x64* || "$name" == *amd64* ]]; }; then
      return 0
    fi
    if [[ "$name" == *.deb ]] &&
      { [[ "$name" == *amd64* || "$name" == *x86_64* || "$name" == *x64* ]]; }; then
      return 0
    fi
		;;
	aarch64-linux)
    if { [[ "$name" == *linux* || "$name" == *gnu* ]]; } &&
      { [[ "$name" == *aarch64* || "$name" == *arm64* ]]; }; then
      return 0
    fi
    if [[ "$name" == *.appimage ]] &&
      { [[ "$name" == *aarch64* || "$name" == *arm64* ]]; }; then
      return 0
    fi
    if [[ "$name" == *.deb ]] &&
      { [[ "$name" == *aarch64* || "$name" == *arm64* ]]; }; then
      return 0
    fi
		;;
	x86_64-darwin)
    if { [[ "$name" == *darwin* || "$name" == *macos* || "$name" == *osx* || "$name" == *apple* ]]; } &&
      { [[ "$name" == *x86_64* || "$name" == *x64* || "$name" == *amd64* || "$name" == *intel* ]]; }; then
      return 0
    fi
    if { [[ "$name" == *.dmg || "$name" == *.app.tar.gz ]]; } &&
      { [[ "$name" == *x86_64* || "$name" == *x64* || "$name" == *amd64* || "$name" == *intel* || "$name" == *universal* ]]; }; then
      return 0
    fi
		;;
	aarch64-darwin)
    if { [[ "$name" == *darwin* || "$name" == *macos* || "$name" == *osx* || "$name" == *apple* ]]; } &&
      { [[ "$name" == *aarch64* || "$name" == *arm64* || "$name" == *apple.silicon* || "$name" == *m1* ]]; }; then
      return 0
    fi
    if { [[ "$name" == *.dmg || "$name" == *.app.tar.gz ]]; } &&
      { [[ "$name" == *aarch64* || "$name" == *arm64* || "$name" == *apple.silicon* || "$name" == *m1* || "$name" == *universal* ]]; }; then
      return 0
    fi
		;;
	esac
  return 1
}

X86_64_LINUX=false
AARCH64_LINUX=false
X86_64_DARWIN=false
AARCH64_DARWIN=false

while IFS= read -r asset_name; do
  [ -n "$asset_name" ] || continue
  asset_lower=$(printf '%s' "$asset_name" | tr '[:upper:]' '[:lower:]')
  if asset_matches_platform "$asset_lower" "x86_64-linux"; then X86_64_LINUX=true; fi
  if asset_matches_platform "$asset_lower" "aarch64-linux"; then AARCH64_LINUX=true; fi
  if asset_matches_platform "$asset_lower" "x86_64-darwin"; then X86_64_DARWIN=true; fi
  if asset_matches_platform "$asset_lower" "aarch64-darwin"; then AARCH64_DARWIN=true; fi
done <<EOF
$ASSETS
EOF

PLATFORM_COVERAGE=$(
	cat <<EOF
{"x86_64-linux": $X86_64_LINUX, "aarch64-linux": $AARCH64_LINUX, "x86_64-darwin": $X86_64_DARWIN, "aarch64-darwin": $AARCH64_DARWIN}
EOF
)

# partial_platform_coverage: true when the project ships SOME prebuilt
# binaries (at least one of the target systems) but NOT all of the target
# systems. The target set is $TARGET_PLATFORMS_JSON — when detect-platform-scope.sh
# narrowed the scope (e.g. darwin_only), a project shipping both darwin
# binaries has full coverage (not partial) even though it doesn't ship
# linux binaries. This is correct: the project is darwin-only by design,
# not missing linux coverage.
TARGET_COUNT=$(echo "$TARGET_PLATFORMS_JSON" | jq 'length')
COVERED_COUNT=$(echo "$PLATFORM_COVERAGE" | jq --argjson tp "$TARGET_PLATFORMS_JSON" \
	'[.[$tp[]]] | map(select(. == true)) | length')

PARTIAL_PLATFORM_COVERAGE=false
if [ "$COVERED_COUNT" -gt 0 ] && [ "$COVERED_COUNT" -lt "$TARGET_COUNT" ]; then
	PARTIAL_PLATFORM_COVERAGE=true
fi

# Desktop asset shape and verification metadata. These are used by the agent
# when selecting the prebuilt desktop variant and when configuring hash
# automation completeness checks.
HAS_APPIMAGE=false
HAS_DEB=false
HAS_DMG=false
HAS_APP_TAR_GZ=false
HAS_DETACHED_SIGNATURES=false
HAS_AGGREGATE_SHA256SUMS=false
HAS_PER_FILE_SHA256=false

if echo "$ASSETS" | grep -qiE '\.appimage$'; then HAS_APPIMAGE=true; fi
if echo "$ASSETS" | grep -qiE '\.deb$'; then HAS_DEB=true; fi
if echo "$ASSETS" | grep -qiE '\.dmg$'; then HAS_DMG=true; fi
if echo "$ASSETS" | grep -qiE '\.app\.tar\.gz$'; then HAS_APP_TAR_GZ=true; fi
if echo "$ASSETS" | grep -qiE '\.sig$'; then HAS_DETACHED_SIGNATURES=true; fi
if echo "$ASSETS" | grep -qiE '(^|/)sha256sums(\.txt)?$'; then HAS_AGGREGATE_SHA256SUMS=true; fi
if echo "$ASSETS" | grep -qiE '\.sha256$'; then HAS_PER_FILE_SHA256=true; fi

DESKTOP_ASSET_SUPPORT=$(
  cat <<EOF
{"appimage": $HAS_APPIMAGE, "deb": $HAS_DEB, "dmg": $HAS_DMG, "app_tar_gz": $HAS_APP_TAR_GZ, "detached_signatures": $HAS_DETACHED_SIGNATURES, "aggregate_sha256sums": $HAS_AGGREGATE_SHA256SUMS, "per_file_sha256": $HAS_PER_FILE_SHA256}
EOF
)

if [ "$VERBOSE" = "--verbose" ]; then
	echo "Target platforms: $TARGET_PLATFORMS_JSON"
	echo "Platform coverage: $PLATFORM_COVERAGE"
	echo "Partial platform coverage: $PARTIAL_PLATFORM_COVERAGE"
	echo "Covered count: $COVERED_COUNT/$TARGET_COUNT"
  echo "Latest stable release tag: $LATEST_RELEASE"
  echo "Latest any release tag: $LATEST_ANY_RELEASE"
  echo "Desktop asset support: $DESKTOP_ASSET_SUPPORT"
fi

jq -nc \
  --argjson has_tarballs "$HAS_TARBALLS" \
  --argjson has_binary_releases "$HAS_BINARY_RELEASES" \
  --argjson asset_names "$ASSET_JSON" \
  --argjson platform_coverage "$PLATFORM_COVERAGE" \
  --argjson partial_platform_coverage "$PARTIAL_PLATFORM_COVERAGE" \
  --arg latest_release "$LATEST_RELEASE" \
  --arg latest_stable_release "$LATEST_RELEASE" \
  --arg latest_any_release "$LATEST_ANY_RELEASE" \
  --arg release_selection "$RELEASE_SELECTION" \
  --argjson desktop_asset_support "$DESKTOP_ASSET_SUPPORT" \
  --argjson selected_assets "$SELECTED_ASSET_METADATA_JSON" \
  --argjson target_platforms "$TARGET_PLATFORMS_JSON" \
  '{has_tarballs:$has_tarballs,has_binary_releases:$has_binary_releases,asset_names:$asset_names,platform_coverage:$platform_coverage,partial_platform_coverage:$partial_platform_coverage,latest_release:$latest_release,latest_stable_release:$latest_stable_release,latest_any_release:$latest_any_release,release_selection:$release_selection,desktop_asset_support:$desktop_asset_support,selected_assets:$selected_assets,target_platforms:$target_platforms}'

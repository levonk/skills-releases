#!/bin/bash

# Node.js Loop Helper Script
# Provides Node.js-specific logic for development loops and justfile generation

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m' # No Color

# Logging functions
log_info() {
	echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
	echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
	echo -e "${RED}[ERROR]${NC} $1" >&2
}

log_step() {
	echo -e "${BLUE}[STEP]${NC} $1"
}

# Detect if this is a Node.js project
detect_node_project() {
	[[ -f "package.json" ]] || [[ -f "package-lock.json" ]] || [[ -f "yarn.lock" ]] || [[ -f "pnpm-lock.yaml" ]] || [[ -f "bun.lock" ]] || [[ -f "bun.lockb" ]]
}

# Detect the environment management system in use (Node.js specific)
detect_environment() {
	# Priority order: direnv > devbox > mise > nix > nvm > uv > native
	if [[ -f ".envrc" ]] && command -v direnv &>/dev/null; then
		echo "direnv"
	elif [[ -f ".env" ]] && command -v direnv &>/dev/null; then
		echo "direnv"
	elif [[ -f "devbox.json" ]] && command -v devbox &>/dev/null; then
		echo "devbox"
	elif [[ -f "mise.toml" || -f ".mise.toml" ]] && command -v mise &>/dev/null; then
		echo "mise"
	elif [[ -f "flake.nix" ]] && command -v nix &>/dev/null; then
		echo "nix"
	elif [[ -f ".nvmrc" ]] && command -v nvm &>/dev/null; then
		echo "nvm"
	elif [[ -f "uv.lock" ]] && command -v uv &>/dev/null; then
		echo "uv"
	else
		echo "native"
	fi
}

# Get environment info for display
get_environment_info() {
	local env
	env=$(detect_environment)
	case "$env" in
	"direnv")
		echo "Direnv (.envrc/.env detected)"
		;;
	"devbox")
		echo "Devbox (devbox.json detected)"
		;;
	"mise")
		echo "Mise (mise.toml/.tool-versions detected)"
		;;
	"nix")
		echo "Nix (flake.nix detected)"
		;;
	"nvm")
		echo "NVM (.nvmrc detected)"
		;;
	"uv")
		echo "UV (uv.lock detected)"
		;;
	*)
		echo "Native (no environment manager detected)"
		;;
	esac
}

# Wrap command with appropriate environment manager
run_command() {
	local env
	env=$(detect_environment)
	case "$env" in
	"direnv")
		log_info "Running with direnv: $*"
		direnv exec . "$@"
		;;
	"devbox")
		log_info "Running with devbox: $*"
		devbox run -- "$@"
		;;
	"mise")
		log_info "Running with mise: $*"
		mise exec -- "$@"
		;;
	"nix")
		log_info "Running with nix: $*"
		nix develop --command "$@"
		;;
	"nvm")
		log_info "Running with NVM: $*"
		nvm exec "$@"
		;;
	"uv")
		log_info "Running with UV: $*"
		uv run "$@"
		;;
	*)
		log_info "Running natively: $*"
		"$@"
		;;
	esac
}

# Check if a command exists in the current environment
command_exists_in_env() {
	local cmd="$1"
	local env
	env=$(detect_environment)

	case "$env" in
	"direnv")
		direnv exec . command -v "$cmd" &>/dev/null
		;;
	"devbox")
		devbox run -- command -v "$cmd" &>/dev/null
		;;
	"nix")
		nix develop --command command -v "$cmd" &>/dev/null
		;;
	"nvm")
		nvm exec -- command -v "$cmd" &>/dev/null
		;;
	"uv")
		uv run -- command -v "$cmd" &>/dev/null
		;;
	*)
		command -v "$cmd" &>/dev/null
		;;
	esac
}

# Check if using preferred environment (devbox) and warn if not
check_preferred_environment() {
	local env
	env=$(detect_environment)
	if [[ "$env" != "devbox" ]]; then
		log_warn "⚠️  Preferred environment is Devbox, but detected: $env"
		log_warn "Consider using Devbox for optimal experience:"
		case "$env" in
		"direnv")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add nodejs pnpm"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"mise")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add nodejs pnpm"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"nix")
			echo "  - Create flake.nix: nix flake"
			echo "  - Run commands: nix develop --command <command>"
			;;
		"nvm")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add nodejs rust just"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"uv")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add python uv"
			echo "  - Run commands: devbox run -- <command>"
			;;
		*)
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add <package>"
			echo "  - Run commands: devbox run -- <command>"
			;;
		esac
		echo
	fi
}

# Detect package manager. Prefer the shared detector because it honors the
# packageManager field; explicit foreign lockfiles remain supported target-project
# exceptions, but the fallback is canonical pnpm rather than npm.
detect_package_manager() {
	local detector="$SCRIPT_DIR/detect-package-manager.sh"
	if [[ -x "$detector" ]]; then
		local detected
		detected="$($detector "$PWD" 2>/dev/null || true)"
		if [[ -n "$detected" ]]; then
			echo "$detected"
			return 0
		fi
	fi

	if [[ -f "pnpm-lock.yaml" ]]; then
		echo "pnpm"
	elif [[ -f "yarn.lock" ]]; then
		echo "yarn"
	elif [[ -f "bun.lock" || -f "bun.lockb" ]]; then
		echo "bun"
	elif [[ -f "package-lock.json" ]]; then
		echo "npm"
	else
		echo "pnpm" # Canonical fallback
	fi
}

# Format a package-script invocation in the target project's manager. pnpm uses
# shorthand (`pnpm build`) per the canonical command matrix; foreign managers
# keep their explicit legacy forms only when their lockfiles select them.
node_script_command() {
	local manager="$1"
	local script="$2"
	case "$manager" in
	"pnpm") printf 'pnpm %s' "$script" ;;
	"npm") printf 'npm run %s' "$script" ;;
	"yarn") printf 'yarn %s' "$script" ;;
	"bun") printf 'bun run %s' "$script" ;;
	"deno") printf 'deno task %s' "$script" ;;
	*) printf '%s run %s' "$manager" "$script" ;;
	esac
}

node_exec_command() {
	local manager="$1"
	shift
	case "$manager" in
	"pnpm" | "bun") printf '%s exec' "$manager" ;;
	"npm") printf 'npm exec --' ;;
	"yarn") printf 'yarn' ;;
	*) printf 'pnpm exec' ;;
	esac
	printf ' %s' "$@"
}

# Generate Node.js-specific justfile content
generate_node_justfile() {
	local pkg_manager
	pkg_manager=$(detect_package_manager)
	local audit_cmd="$pkg_manager audit"
	if [[ "$pkg_manager" == "pnpm" || "$pkg_manager" == "npm" ]]; then
		audit_cmd="$pkg_manager audit --audit-level moderate"
	fi
	local build_cmd lint_cmd test_cmd dev_cmd typecheck_cmd e2e_cmd
	build_cmd=$(node_script_command "$pkg_manager" build)
	lint_cmd=$(node_script_command "$pkg_manager" lint)
	test_cmd=$(node_script_command "$pkg_manager" test)
	dev_cmd=$(node_script_command "$pkg_manager" dev)
	typecheck_cmd=$(node_script_command "$pkg_manager" typecheck)
	e2e_cmd=$(node_exec_command "$pkg_manager" playwright test)

	cat <<EOF
# Node.js development targets
# Generated by node-loop-helper.sh

# Install dependencies
install:
    $pkg_manager install

# Build the project
build:
    $build_cmd

# Run linting
lint:
    $lint_cmd

# Run unit tests
test:
    $test_cmd

# Start development server
dev:
    $dev_cmd

# Run E2E tests (if Playwright is available)
e2e:
    $e2e_cmd

# Complete development loop - fails fast if any step fails
loop: || (install build lint test dev e2e)

# Individual targets for debugging
loop-build: || (install build)
loop-test: || (install build lint test)
loop-dev: || (install build lint test dev)

# Clean dependencies and artifacts
clean:
    rm -rf node_modules/
    rm -rf dist/
    rm -rf .nuxt/
    rm -rf .next/
    rm -rf .vite/
    $pkg_manager install

# Type checking (if TypeScript)
typecheck:
    $typecheck_cmd || true

# Security audit
audit:
    $audit_cmd

# Update dependencies
update:
    $pkg_manager update
    $pkg_manager install
EOF
}

# Update existing justfile with Node.js targets
update_justfile_with_node_targets() {
	local justfile="justfile"
	local pkg_manager
	pkg_manager=$(detect_package_manager)

	if [[ ! -f "$justfile" ]]; then
		log_info "Creating new justfile with Node.js targets..."
		generate_node_justfile >"$justfile"
		return 0
	fi

	# Check if Node.js targets already exist
	if grep -q "install:" "$justfile" && grep -q "$pkg_manager install" "$justfile"; then
		log_info "Node.js targets already exist in justfile"
		return 0
	fi

	log_info "Adding Node.js targets to existing justfile..."

	# Create temporary file with new content
	local temp_file
	temp_file=$(mktemp)

	# Add Node.js targets to the end
	cat "$justfile" >"$temp_file"
	echo "" >>"$temp_file"
	echo "# Node.js development targets (added by node-loop-helper.sh)" >>"$temp_file"
	generate_node_justfile >>"$temp_file"

	# Replace original
	mv "$temp_file" "$justfile"
	log_info "✓ Updated justfile with Node.js targets"
}

# Run Node.js-specific development loop
run_node_development_loop() {
	local pkg_manager
	pkg_manager=$(detect_package_manager)
	local env
	env=$(detect_environment)

	log_step "Starting Node.js development loop with $pkg_manager..."
	log_info "Environment: $(detect_environment)"
	check_preferred_environment

	local build_cmd lint_cmd test_cmd dev_cmd e2e_cmd
	build_cmd=$(node_script_command "$pkg_manager" build)
	lint_cmd=$(node_script_command "$pkg_manager" lint)
	test_cmd=$(node_script_command "$pkg_manager" test)
	dev_cmd=$(node_script_command "$pkg_manager" dev)
	e2e_cmd=$(node_exec_command "$pkg_manager" playwright test)

	local steps=(
		"install:$pkg_manager install"
		"build:$build_cmd"
		"lint:$lint_cmd"
		"test:$test_cmd"
		"dev:$dev_cmd"
		"e2e:$e2e_cmd"
	)

	for step in "${steps[@]}"; do
		local step_name="${step%%:*}"
		local step_command="${step#*:}"

		log_step "Running: $step_name"

		if run_command bash -c "$step_command"; then
			log_info "✓ $step_name completed successfully"
		else
			log_error "✗ $step_name failed"
			log_warn "Restarting development loop from install step..."
			case "$env" in
			"devbox")
				echo "  Retry with: devbox run -- $step_command"
				;;
			"mise")
				echo "  Retry with: mise exec -- $step_command"
				;;
			"nix")
				echo "  Retry with: nix develop --command $step_command"
				;;
			esac
			return 1
		fi
	done

	log_info "🎉 Node.js development loop completed successfully!"
}

# Validate Node.js project setup
validate_node_project() {
	local issues=()

	if ! detect_node_project; then
		issues+=("No Node.js project files found (package.json, lock files)")
	fi

	if [[ ! -f "package.json" ]]; then
		issues+=("Missing package.json")
	fi

	if [[ ${#issues[@]} -gt 0 ]]; then
		log_error "Node.js project validation failed:"
		for issue in "${issues[@]}"; do
			echo "  - $issue"
		done
		return 1
	fi

	log_info "✓ Node.js project validation passed"
	return 0
}

# Main execution
main() {
	local command="${1:-help}"

	case "$command" in
	"detect")
		detect_node_project && echo "Node.js project detected" || echo "Not a Node.js project"
		;;
	"package-manager")
		detect_package_manager
		;;
	"generate-justfile")
		generate_node_justfile
		;;
	"update-justfile")
		update_justfile_with_node_targets
		;;
	"run-loop")
		if ! validate_node_project; then
			exit 1
		fi
		run_node_development_loop
		;;
	"validate")
		validate_node_project
		;;
	"help" | *)
		cat <<EOF
Node.js Loop Helper

Usage: $0 <command>

Commands:
    detect           Detect if current directory is a Node.js project
    package-manager  Detect which package manager is being used
    generate-justfile  Generate Node.js justfile content to stdout
    update-justfile    Add Node.js targets to existing justfile
    run-loop         Run the complete Node.js development loop
    validate         Validate Node.js project setup
    help             Show this help message

Examples:
    $0 detect
    $0 generate-justfile > justfile
    $0 update-justfile
    $0 run-loop
EOF
		;;
	esac
}

# Run main function with all arguments
main "$@"

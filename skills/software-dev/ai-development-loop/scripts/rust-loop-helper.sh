#!/bin/bash

# Rust Development Loop Helper
# Language-specific helper for Rust projects

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Logging functions
log_info() {
	echo -e "${BLUE}[INFO]${NC} $1"
}

log_step() {
	echo -e "${GREEN}[STEP]${NC} $1"
}

log_error() {
	echo -e "${RED}[ERROR]${NC} $1" >&2
}

print_status() {
	log_info "$1"
}

print_success() {
	echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
	log_error "$1"
}

print_warn() {
	echo -e "${YELLOW}[WARN]${NC} $1" >&2
}

print_warning() {
	print_warn "$1"
}

# Detect if this is a Rust project
detect_rust_project() {
	[[ -f "Cargo.toml" ]]
}

# Detect the environment management system in use (Rust specific)
detect_environment() {
	# Priority order: direnv > devbox > mise > nix > native
	if [[ -f ".envrc" ]] && command -v direnv &>/dev/null; then
		echo "direnv"
	elif [[ -f "devbox.json" ]] && command -v devbox &>/dev/null; then
		echo "devbox"
	elif [[ -f "mise.toml" ]] || [[ -f ".mise.toml" ]] && command -v mise &>/dev/null; then
		echo "mise"
	elif [[ -f "flake.nix" ]] && command -v nix &>/dev/null; then
		echo "nix"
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
		echo "Direnv (.envrc detected)"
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
	"mise")
		mise exec -- command -v "$cmd" &>/dev/null
		;;
	"nix")
		nix develop --command command -v "$cmd" &>/dev/null
		;;
	*)
		command -v "$cmd" &>/dev/null
		;;
	esac
}

# Foundation check
foundation_check() {
	print_status "Running foundation checks..."

	# Check if rustc is available
	if ! command_exists_in_env rustc; then
		print_error "rustc command not found. Please install Rust toolchain."
		exit 1
	fi

	# Check if just is available
	if ! command_exists_in_env just; then
		print_error "just command not found. Please install just."
		exit 1
	fi

	# Check if cargo is available
	if ! command_exists_in_env cargo; then
		print_error "cargo command not found. Please install Rust toolchain."
		exit 1
	fi

	print_success "✓ Foundation checks passed"
}

# Return success when an Anneal verification scope is configured.
anneal_scope_configured() {
	[[ -f "anneal/request.json" ]] || { [[ -f "proof/Spec.lean" ]] && [[ -f "proof/Proof.lean" ]]; }
}

# Run Anneal formal verification when the project has a declared proof scope.
# Missing scope is an explicit skip; configured scope is blocking.
run_anneal_verification() {
	if ! anneal_scope_configured; then
		if [[ "${ANNEAL_REQUIRED:-0}" == "1" ]]; then
			print_error "ANNEAL_REQUIRED=1 but no Anneal request/proof configuration exists"
			return 1
		fi
		print_status "Anneal formal verification not configured; skipping"
		return 0
	fi

	local project_justfile=""
	if [[ -f "justfile" ]]; then
		project_justfile="justfile"
	elif [[ -f "Justfile" ]]; then
		project_justfile="Justfile"
	fi
	if command_exists_in_env just && [[ -n "$project_justfile" ]] && grep -Eq '^formal-verify:' "$project_justfile"; then
		log_step "Running: just formal-verify"
		if run_command just formal-verify; then
			print_success "✓ Anneal verification passed"
			print_status "Inspect receipt: cargo anneal inspect target/anneal/receipt.json --allow-anneal-unstable=capture_alpha,mir_ast,mir_semantics,refinement"
			print_status "Record receipt scope, assumptions, exclusions, sandbox, taint, unverified required items, and residual caller obligations"
			return 0
		fi
		print_error "Anneal verification failed or is unsupported in this environment"
		print_error "Do not treat --fast-check/UNVERIFIED_DEV_ONLY as proof; inspect the receipt and document fallback evidence if alpha coverage is unsupported"
		return 1
	fi

	if ! command_exists_in_env cargo; then
		print_error "cargo not available for configured Anneal verification"
		return 1
	fi

	mkdir -p target/anneal
	local anneal_args=(cargo anneal verify)
	if [[ -f "anneal/request.json" ]]; then
		anneal_args+=(--request anneal/request.json)
	else
		anneal_args+=(--manifest-path Cargo.toml --proof-dir proof)
	fi
	anneal_args+=(--receipt-out target/anneal/receipt.json)

	log_step "Running Anneal formal verification"
	if run_command "${anneal_args[@]}"; then
		print_success "✓ Anneal verification passed"
		print_status "Inspect receipt: cargo anneal inspect target/anneal/receipt.json --allow-anneal-unstable=capture_alpha,mir_ast,mir_semantics,refinement"
		print_status "Record receipt scope, assumptions, exclusions, sandbox, taint, unverified required items, and residual caller obligations"
		return 0
	fi

	print_error "Anneal verification failed or is unsupported in this environment"
	print_error "Do not treat --fast-check/UNVERIFIED_DEV_ONLY as proof; inspect the receipt and document fallback evidence if alpha coverage is unsupported"
	return 1
}

# Run iterative development loop using justfile targets
iterative_development_loop() {
	print_status "Starting iterative development loop..."

	# Check for preferred environment
	check_preferred_environment

	local steps=(
		"test"
		"build"
		"clippy"
		"check"
	)

	for step in "${steps[@]}"; do
		log_step "Running: just $step"

		if run_command just "$step"; then
			print_success "✓ $step completed successfully"
		else
			print_error "✗ $step failed"
			print_warn "Restarting development loop from test step..."
			return 1
		fi
	done

	if ! run_anneal_verification; then
		print_error "✗ formal verification failed"
		return 1
	fi

	print_success "🎉 Iterative development loop completed!"
}

# Show help
show_help() {
	echo "Rust Development Loop Helper"
	echo
	echo "Usage: $0 <command> [options]"
	echo
	echo "Commands:"
	echo "  foundation     Run foundation checks"
	echo "  next           Get next ready ticket"
	echo "  start <id>     Start work on ticket"
	echo "  complete <id>  Mark ticket as ready"
	echo "  close <id>     Mark ticket as closed"
	echo "  show <id>      Show ticket details"
	echo "  loop           Run iterative development loop"
	echo "  formal-verify  Run conditional Anneal formal verification"
	echo "  generate-justfile  Generate justfile for project type"
	echo "  env            Show detected environment information"
	echo "  validate       Validate work and run checks"
	echo "  reflect <id>   Reflection helper"
	echo "  status         Show status overview"
	echo "  no-tickets     Handle no tickets scenario"
	echo "  help           Show this help"
	echo
	echo "Examples:"
	echo "  $0 foundation"
	echo "  $0 next"
	echo "  $0 start ja-1234"
	echo "  $0 complete ja-1234"
	echo "  $0 loop"
	echo "  $0 generate-justfile"
	echo "  $0 env"
	echo "  $0 reflect ja-1234"
	echo "  $0 no-tickets"
}

# Validate Rust project prerequisites.
validate_rust_project() {
	if ! detect_rust_project; then
		print_error "No Rust project detected (missing Cargo.toml)"
		return 1
	fi
	print_success "✓ Rust project validation passed"
}

# Main execution. Ticket workflow commands are delegated to the generic helper;
# this script owns only Rust-specific environment, loop, and verification logic.
main() {
	if [[ "${1:-}" == "--verbose" || "${1:-}" == "-v" ]]; then
		shift
	fi

	local command="${1:-help}"
	if [[ $# -gt 0 ]]; then
		shift
	fi

	case "$command" in
	"detect")
		if detect_rust_project; then
			print_success "Rust project detected"
		else
			print_error "No Rust project detected"
			return 1
		fi
		;;
	"foundation")
		foundation_check
		;;
	"loop" | "run-loop" | "smart-loop")
		validate_rust_project || return 1
		iterative_development_loop
		;;
	"formal-verify")
		validate_rust_project || return 1
		run_anneal_verification
		;;
	"validate")
		validate_rust_project
		;;
	"env" | "environment")
		get_environment_info
		;;
	"next" | "start" | "complete" | "ready" | "close" | "show" | "list" | "verify" | "audit" | "generate-justfile" | "cache-clear" | "cache-info" | "reflect" | "status" | "no-tickets")
		exec "$SCRIPT_DIR/dev-loop-helper.sh" "$command" "$@"
		;;
	"help" | "--help" | "-h")
		show_help
		;;
	*)
		print_error "Unknown command: $command"
		echo
		show_help
		return 1
		;;
	esac
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
	main "$@"
fi

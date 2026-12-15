#!/bin/bash

# Python Development Loop Helper
# Language-specific helper for Python projects

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
log_info() {
	echo -e "${BLUE}[INFO]${NC} $1"
}

log_step() {
	echo -e "${GREEN}[STEP]${NC} $1"
}

log_warn() {
	echo -e "${BLUE}[WARN]${NC} $1"
}

log_error() {
	echo -e "${RED}[ERROR]${NC} $1" >&2
}

# Detect if this is a Python project
detect_python_project() {
	[[ -f "pyproject.toml" ]] || [[ -f "requirements.txt" ]] || [[ -f "setup.py" ]] || [[ -f "setup.cfg" ]]
}

# Detect the environment management system in use (Python specific)
detect_environment() {
	# Priority order: direnv > devbox > mise > nix > poetry > pipenv > uv > asdf > docker-compose > native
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
	elif [[ -f "poetry.lock" ]] && command -v poetry &>/dev/null; then
		echo "poetry"
	elif [[ -f "Pipfile" ]] && command -v pipenv &>/dev/null; then
		echo "pipenv"
	elif [[ -f "uv.lock" || -f "pyproject.toml" || -f "requirements.txt" ]]; then
		echo "uv"
	elif [[ -f ".python-version" ]] && command -v pyenv &>/dev/null; then
		echo "pyenv"
	elif [[ -f ".tool-versions" ]] && command -v mise &>/dev/null; then
		echo "mise"
	elif [[ -f ".asdf-version" ]] && command -v asdf &>/dev/null; then
		echo "asdf"
	elif [[ -f "docker-compose.yml" || -f "docker-compose.yaml" ]] && command -v docker &>/dev/null; then
		echo "docker-compose"
	elif [[ -f ".devcontainer/devcontainer.json" ]] && command -v code &>/dev/null; then
		echo "devcontainer"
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
	"poetry")
		echo "Poetry (pyproject.toml detected)"
		;;
	"pipenv")
		echo "Pipenv (Pipfile detected)"
		;;
	"uv")
		echo "UV (uv.lock, pyproject.toml, or requirements.txt detected)"
		;;
	"pyenv")
		echo "Pyenv (.python-version detected)"
		;;
	"asdf")
		echo "Asdf (.tool-versions/.asdf-version detected)"
		;;
	"docker-compose")
		echo "Docker Compose (docker-compose.yml detected)"
		;;
	"devcontainer")
		echo "Dev Container (.devcontainer/devcontainer.json detected)"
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
	"poetry")
		log_info "Running with poetry: $*"
		poetry run "$@"
		;;
	"pipenv")
		log_info "Running with pipenv: $*"
		pipenv run "$@"
		;;
	"uv")
		log_info "Running with uv: $*"
		uv run "$@"
		;;
	"pyenv")
		log_info "Running with pyenv: $*"
		pyenv exec "$@"
		;;
	"asdf")
		log_info "Running with asdf: $*"
		asdf exec "$@"
		;;
	"docker-compose")
		log_info "Running with docker-compose: $*"
		docker compose "$@"
		;;
	"devcontainer")
		log_info "Running with devcontainer: $*"
		code --new-window --folder . "$@"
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
	"poetry")
		poetry run command -v "$cmd" &>/dev/null
		;;
	"pipenv")
		pipenv run command -v "$cmd" &>/dev/null
		;;
	"uv")
		uv run -- command -v "$cmd" &>/dev/null
		;;
	"pyenv")
		pyenv exec command -v "$cmd" &>/dev/null
		;;
	"asdf")
		asdf exec -- command -v "$cmd" &>/dev/null
		;;
	"docker-compose")
		docker compose exec -- command -v "$cmd" &>/dev/null
		;;
	"devcontainer")
		command -v "$cmd" &>/dev/null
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
			echo "  - Add packages: devbox add python uv"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"mise")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add python uv"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"nix")
			echo "  - Create flake.nix: nix flake"
			echo "  - Run commands: nix develop --command <command>"
			;;
		"poetry")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add python poetry"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"pipenv")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add python pipenv"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"uv")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add python uv"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"pyenv")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add python pyenv"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"asdf")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add python asdf"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"docker-compose")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add docker docker-compose"
			echo "  - Run commands: devbox run -- <command>"
			;;
		"devcontainer")
			echo "  - Create devbox.json: devbox init"
			echo "  - Add packages: devbox add docker"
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

# Resolve the canonical Python package manager. uv is the fallback and also
# handles requirements.txt projects through `uv pip`; poetry/pipenv remain only
# for explicit foreign project layouts.
detect_package_manager() {
	if [[ -f "poetry.lock" ]]; then
		echo "poetry"
	elif [[ -f "Pipfile" ]]; then
		echo "pipenv"
	else
		echo "uv"
	fi
}

python_dev_command() {
	if [[ -f "src/main.py" ]]; then
		printf 'python src/main.py'
	else
		printf 'python main.py'
	fi
}

# Map logical development steps to valid commands for the selected manager.
# uv command shapes are explicit: `uv sync` for pyproject projects,
# `uv venv --allow-existing .venv && uv pip install -r requirements.txt` for requirements-only legacy
# layouts, and `uv run ...` for project commands. Never emit bare pip.
python_step_command() {
	local manager="$1"
	local step="$2"
	local dev_cmd
	dev_cmd=$(python_dev_command)

	case "$manager" in
	"poetry")
		case "$step" in
		install) printf 'poetry install' ;;
		build) printf 'poetry build' ;;
		test) printf 'poetry run pytest' ;;
		dev) printf 'poetry run %s' "$dev_cmd" ;;
		lint) printf 'poetry run ruff check .' ;;
		typecheck) printf 'poetry run mypy .' ;;
		esac
		;;
	"pipenv")
		case "$step" in
		install) printf 'pipenv install' ;;
		build) printf 'pipenv run python -m compileall -q .' ;;
		test) printf 'pipenv run pytest' ;;
		dev) printf 'pipenv run %s' "$dev_cmd" ;;
		lint) printf 'pipenv run ruff check .' ;;
		typecheck) printf 'pipenv run mypy .' ;;
		esac
		;;
	*)
		case "$step" in
		install)
			if [[ -f "pyproject.toml" || -f "uv.lock" ]]; then
				printf 'uv sync'
			else
				printf 'uv venv --allow-existing .venv && uv pip install -r requirements.txt'
			fi
			;;
		build)
			if [[ -f "pyproject.toml" ]]; then
				printf 'uv build'
			else
				printf 'uv run python -m compileall -q .'
			fi
			;;
		test) printf 'uv run pytest' ;;
		dev) printf 'uv run %s' "$dev_cmd" ;;
		lint) printf 'uv run ruff check .' ;;
		typecheck) printf 'uv run mypy .' ;;
		esac
		;;
	esac
}

# Generate Python-specific justfile content
generate_python_justfile() {
	local pkg_manager
	pkg_manager=$(detect_package_manager)
	local install_cmd build_cmd test_cmd dev_cmd lint_cmd typecheck_cmd
	install_cmd=$(python_step_command "$pkg_manager" install)
	build_cmd=$(python_step_command "$pkg_manager" build)
	test_cmd=$(python_step_command "$pkg_manager" test)
	dev_cmd=$(python_step_command "$pkg_manager" dev)
	lint_cmd=$(python_step_command "$pkg_manager" lint)
	typecheck_cmd=$(python_step_command "$pkg_manager" typecheck)

	cat <<EOF
# Python development targets
# Generated by python-loop-helper.sh

# Install dependencies
install:
    $install_cmd

# Build project
build:
    $build_cmd

# Run tests
test:
    $test_cmd

# Development server
dev:
    $dev_cmd

# Lint code
lint:
    $lint_cmd

# Type checking
typecheck:
    $typecheck_cmd

# Clean build artifacts
clean:
    rm -rf build/ dist/ *.egg-info/
EOF
}

# Run Python-specific development loop
run_python_development_loop() {
	local pkg_manager
	pkg_manager=$(detect_package_manager)
	local env
	env=$(detect_environment)

	log_step "Starting Python development loop with $pkg_manager..."
	log_info "Environment: $(detect_environment)"
	check_preferred_environment

	local install_cmd build_cmd lint_cmd test_cmd dev_cmd
	install_cmd=$(python_step_command "$pkg_manager" install)
	build_cmd=$(python_step_command "$pkg_manager" build)
	lint_cmd=$(python_step_command "$pkg_manager" lint)
	test_cmd=$(python_step_command "$pkg_manager" test)
	dev_cmd=$(python_step_command "$pkg_manager" dev)

	local steps=(
		"install:$install_cmd"
		"build:$build_cmd"
		"lint:$lint_cmd"
		"test:$test_cmd"
		"dev:$dev_cmd"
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
			"direnv")
				echo "  Retry with: direnv exec . $step_command"
				;;
			*)
				echo "  Retry with: $step_command"
				;;
			esac
			return 1
		fi
	done

	log_info "🎉 Python development loop completed successfully!"
}

# Validate Python project prerequisites before running the loop.
# Returns nonzero when the current directory is not a Python project or lacks a
# dependency manifest. Tool availability is a warning here because the canonical
# remediation is environment-specific (usually `devbox add uv`).
validate_python_project() {
	local issues=0

	if ! detect_python_project; then
		log_error "No Python project detected (no .py files, pyproject.toml, requirements.txt, or setup.py)"
		issues=1
	fi

	if [[ ! -f pyproject.toml && ! -f requirements.txt && ! -f setup.py && ! -f setup.cfg && ! -f Pipfile ]]; then
		log_error "No Python dependency manifest found"
		log_info "Expected one of: pyproject.toml, requirements.txt, setup.py, setup.cfg, Pipfile"
		issues=1
	fi

	if [[ -f pyproject.toml || -f requirements.txt || -f uv.lock ]] && ! command -v uv >/dev/null 2>&1; then
		log_warn "uv is not on PATH"
		log_info "Install it through the project toolchain (for example: devbox add uv); do not fall back to pip"
	fi

	if [[ "$issues" -eq 0 ]]; then
		log_info "✓ Python project validation passed"
	fi
	return "$issues"
}

# Show help
show_help() {
	echo "Python Development Loop Helper"
	echo
	echo "Usage: $0 <command>"
	echo
	echo "Commands:"
	echo "  detect             Detect whether the current directory is a Python project"
	echo "  package-manager    Print the canonical package manager (uv, poetry, or pipenv)"
	echo "  generate-justfile  Generate Python justfile content on stdout"
	echo "  loop               Validate and run install, build, lint, test, and dev steps"
	echo "  run-loop           Alias for loop"
	echo "  env                Show detected environment information"
	echo "  validate           Validate Python project prerequisites"
	echo "  help               Show this help"
	echo
	echo "Examples:"
	echo "  $0 validate"
	echo "  $0 package-manager"
	echo "  $0 generate-justfile > justfile.python"
	echo "  $0 loop"
	echo "  $0 env"
}

main() {
	local command="${1:-help}"

	case "$command" in
	detect)
		if detect_python_project; then
			log_info "Python project detected"
		else
			log_error "No Python project detected"
			return 1
		fi
		;;
	package-manager)
		detect_package_manager
		;;
	generate-justfile)
		generate_python_justfile
		;;
	loop | run-loop)
		validate_python_project || return 1
		run_python_development_loop
		;;
	env)
		get_environment_info
		;;
	validate)
		validate_python_project
		;;
	help | --help | -h)
		show_help
		;;
	*)
		log_error "Unknown command: $command"
		echo
		show_help
		return 1
		;;
	esac
}

# Allow tests and other scripts to source the helper without executing it.
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
	main "$@"
fi

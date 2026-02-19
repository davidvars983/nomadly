#!/usr/bin/env bash
# setup-env.sh — Detect OS and configure the Nomadly development environment.
# Usage: bash scripts/setup-env.sh

set -euo pipefail

# ── Detect OS ────────────────────────────────────────────────────────────────
detect_os() {
  case "$(uname -s)" in
    Linux*)  echo "linux" ;;
    Darwin*) echo "macos" ;;
    *)       echo "unsupported" ;;
  esac
}

OS=$(detect_os)

if [[ "$OS" == "unsupported" ]]; then
  echo "ERROR: Unsupported OS: $(uname -s). Only Linux and macOS are supported." >&2
  exit 1
fi

echo "Detected OS: $OS"

# ── Package manager ───────────────────────────────────────────────────────────
install_deps_linux() {
  echo "Installing dependencies via apt..."
  sudo apt-get update -qq
  sudo apt-get install -y --no-install-recommends \
    curl git build-essential
}

install_deps_macos() {
  if ! command -v brew &>/dev/null; then
    echo "Homebrew not found. Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
  echo "Installing dependencies via Homebrew..."
  brew install curl git
}

# ── Node version manager (nvm) ────────────────────────────────────────────────
install_nvm() {
  if [ -d "$HOME/.nvm" ]; then
    echo "nvm already installed — skipping."
    return
  fi
  echo "Installing nvm..."
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
}

load_nvm() {
  export NVM_DIR="$HOME/.nvm"
  # shellcheck source=/dev/null
  [ -s "$NVM_DIR/nvm.sh" ] && source "$NVM_DIR/nvm.sh"
}

# ── .env file ─────────────────────────────────────────────────────────────────
setup_env_file() {
  if [ -f ".env" ]; then
    echo ".env already exists — skipping copy."
  else
    cp .env.example .env
    echo "Copied .env.example → .env"
  fi

  # Stamp the active platform so app code can read it at runtime
  if grep -q "^NOMADLY_PLATFORM=" .env; then
    sed -i.bak "s/^NOMADLY_PLATFORM=.*/NOMADLY_PLATFORM=$OS/" .env && rm -f .env.bak
  else
    echo "NOMADLY_PLATFORM=$OS" >> .env
  fi

  echo "Set NOMADLY_PLATFORM=$OS in .env"
}

# ── Platform-specific PATH additions ─────────────────────────────────────────
configure_path_linux() {
  # Typically nothing extra needed; nvm handles Node paths
  :
}

configure_path_macos() {
  local chip
  chip=$(uname -m)
  if [[ "$chip" == "arm64" ]]; then
    # Apple Silicon: Homebrew lives in /opt/homebrew
    export PATH="/opt/homebrew/bin:$PATH"
    echo 'export PATH="/opt/homebrew/bin:$PATH"' >> "$HOME/.zshrc" 2>/dev/null || true
    echo "Configured Homebrew PATH for Apple Silicon."
  fi
}

# ── Main ──────────────────────────────────────────────────────────────────────
main() {
  echo "=== Nomadly environment setup ==="

  if [[ "$OS" == "linux" ]]; then
    install_deps_linux
    configure_path_linux
  else
    install_deps_macos
    configure_path_macos
  fi

  install_nvm
  load_nvm

  # Install the Node version pinned in .nvmrc (if present)
  if [ -f ".nvmrc" ]; then
    nvm install
    nvm use
    echo "Node version: $(node -v)"
  fi

  setup_env_file

  echo ""
  echo "=== Setup complete for $OS ==="
  echo "Next: run 'npm install' (or 'yarn') to install project dependencies."
}

main "$@"

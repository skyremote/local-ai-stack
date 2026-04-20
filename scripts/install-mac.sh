#!/usr/bin/env bash
# local-ai-stack macOS installer
# Installs Ollama + OpenCode, pulls GLM-4.7-Flash + Gemma 4, writes configs.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

say() { printf "\n\033[1;36m==>\033[0m %s\n" "$*"; }
warn() { printf "\033[1;33m[!]\033[0m %s\n" "$*"; }
fail() { printf "\033[1;31m[✗]\033[0m %s\n" "$*" >&2; exit 1; }

# --- Preflight ---
say "Preflight checks"
[[ "$(uname)" == "Darwin" ]] || fail "This script is for macOS. Use install-win.ps1 on Windows."
command -v brew >/dev/null || fail "Homebrew not found. Install it from https://brew.sh and re-run."

RAM_BYTES=$(sysctl -n hw.memsize)
RAM_GB=$((RAM_BYTES / 1024 / 1024 / 1024))
say "Detected RAM: ${RAM_GB} GB"
(( RAM_GB >= 16 )) || fail "Need at least 16 GB RAM. You have ${RAM_GB} GB."

if (( RAM_GB >= 32 )); then
  GEMMA_TAG="gemma4:26b"
  say "Will pull Gemma 4 26B MoE (17 GB)"
else
  GEMMA_TAG="gemma4:e4b"
  say "Will pull Gemma 4 e4b (lighter variant, ~3-5 GB) — upgrade to gemma4:26b later if you want"
fi

# --- Ollama ---
if ! command -v ollama >/dev/null; then
  say "Installing Ollama"
  brew install ollama
else
  say "Ollama already installed: $(ollama --version 2>&1 | head -1)"
fi

say "Starting Ollama as a background service (bound to 127.0.0.1)"
brew services start ollama >/dev/null
sleep 3
curl -s http://localhost:11434/api/tags >/dev/null || fail "Ollama API not responding on localhost:11434"

# --- OpenCode ---
if ! command -v opencode >/dev/null; then
  say "Installing OpenCode"
  brew install opencode
else
  say "OpenCode already installed: $(opencode --version 2>&1 | head -1)"
fi

# --- Model pulls ---
say "Pulling GLM-4.7-Flash (for Claude Code) — this is several GB, grab a coffee"
ollama pull glm-4.7-flash

say "Pulling ${GEMMA_TAG} (for OpenCode)"
ollama pull "${GEMMA_TAG}"

# --- Configs ---
say "Writing OpenCode config"
OPENCODE_CONFIG_DIR="${HOME}/.config/opencode"
mkdir -p "${OPENCODE_CONFIG_DIR}"
if [[ -f "${OPENCODE_CONFIG_DIR}/opencode.json" ]]; then
  cp "${OPENCODE_CONFIG_DIR}/opencode.json" "${OPENCODE_CONFIG_DIR}/opencode.json.bak.$(date +%s)"
  warn "Backed up existing opencode.json"
fi
# Substitute the chosen Gemma tag into the template
sed "s|__GEMMA_TAG__|${GEMMA_TAG}|g" "${REPO_ROOT}/config/opencode.json" > "${OPENCODE_CONFIG_DIR}/opencode.json"

# --- Shell integration ---
say "Adding claude-local alias + OLLAMA_HOST to ~/.zshrc"
ZSHRC="${HOME}/.zshrc"
MARKER="# --- local-ai-stack ---"
if ! grep -q "${MARKER}" "${ZSHRC}" 2>/dev/null; then
  cat >> "${ZSHRC}" <<'EOF'

# --- local-ai-stack ---
export OLLAMA_HOST=127.0.0.1
claude-local() {
  ANTHROPIC_BASE_URL=http://localhost:11434 \
  ANTHROPIC_API_KEY=ollama \
  ANTHROPIC_AUTH_TOKEN=ollama \
  claude --model glm-4.7-flash "$@"
}
# --- end local-ai-stack ---
EOF
  say "Appended to ~/.zshrc"
else
  warn "local-ai-stack block already present in ~/.zshrc — skipped"
fi

# --- Verify ---
say "Verifying"
ollama list
opencode --version

say "✅ Done!"
cat <<EOF

Next steps:
  1. Open a new terminal (or run: source ~/.zshrc)
  2. cd into any project directory
  3. Run OpenCode with Gemma:   opencode
  4. Run Claude Code with GLM:  claude-local

Cloud Claude Code still works normally — just type:  claude
EOF

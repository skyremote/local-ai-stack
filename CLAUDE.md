# Instructions for Claude Code

This repo is a plug-and-play local AI stack. When the user opens this repo in Claude Code for the first time, your job is to install everything in one go.

## On first interaction

If the user says "hi", "setup", "install", "run it", or anything vaguely like "get me going":

1. Invoke the `/setup` slash command (in `.claude/commands/setup.md`). It handles OS detection and runs the right script.

If the user asks questions first ("what is this?", "what gets installed?"), answer from `README.md` — don't install until they say go.

## What the install does

- Installs Ollama and OpenCode (via `brew` on macOS, `winget` + `scoop` on Windows)
- Pulls `glm-4.7-flash` (for Claude Code)
- Pulls Gemma 4 — variant chosen by detected RAM (`e4b` <32GB, `26b` ≥32GB)
- Writes `~/.config/opencode/opencode.json` from `config/opencode.json`
- Writes a `claude-local` shell alias that launches Claude Code pointed at the local Ollama endpoint
- Starts Ollama as a background service, bound to 127.0.0.1 only

## Important constraints

- **Do not export `ANTHROPIC_BASE_URL` globally.** It would hijack normal `claude` invocations. The install uses a scoped shell alias (`claude-local`) instead.
- **Do not commit any secrets or local paths.** Configs in this repo are templates; the install script writes user-specific copies into `~/.config/opencode/` and `~/.claude/`.
- **RAM check before pulling 26B.** The 26B MoE is 17GB on disk and needs ~24GB free RAM to run comfortably. Fall back to `e4b` otherwise.
- **Verify registry tags before pulling.** `ollama pull` silently no-ops on a typo — confirm with `curl` to the Ollama registry first, or check exit code.

## If the install fails mid-way

- Ollama not starting → `brew services restart ollama` (Mac) / `ollama serve` as a user process (Win)
- Model pull hangs → check bandwidth, retry; these are multi-GB downloads
- `claude-local` alias not found after install → user needs a new shell (or `source ~/.zshrc`)

## What NOT to do

- Don't install via `npm install -g opencode-ai` — npm registry is unreliable on some networks; use `brew install opencode` or `scoop install opencode`.
- Don't bump `num_ctx` past 65536 without warning — RAM cost scales linearly with KV cache.
- Don't add features beyond what's in `scripts/install-*` — keep the repo minimal and forkable.

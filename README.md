# local-ai-stack

**Plug-and-play local AI coding stack.** One install, two tools, zero cloud bills for routine work:

- **OpenCode + Gemma 4** — fast local inference for OpenCode's loop
- **Claude Code + GLM-4.7-Flash** — harness-safe local model for Claude Code's tool-calling

Both installed, configured, and wired up in a single command.

## Why two tools, two models?

The same local model doesn't work equally well in both harnesses:

| Harness | Protocol | Best local model | Why |
|---|---|---|---|
| **OpenCode** | OpenAI-compatible chat completions | Gemma 4 (26B MoE or e4b) | Loose schema; Gemma's Vertex-style tool calls round-trip fine |
| **Claude Code** | Anthropic Messages API | GLM-4.7-Flash | Post-trained for Anthropic tool-call schema; Gemma 4 has a known parser-loop bug in Claude Code |

See [`docs/glm-in-claude.md`](docs/glm-in-claude.md) for the full story.

## Quickstart

### Option A — one-hit install via Claude Code (recommended)

```bash
git clone https://github.com/skyremote/local-ai-stack.git
cd local-ai-stack
claude
```

Inside Claude Code, type `/setup`. Claude reads `CLAUDE.md`, detects your OS and RAM, runs the right install script, pulls the models, drops configs in place. Done.

### Option B — script directly

**macOS:**
```bash
./scripts/install-mac.sh
```

**Windows (PowerShell):**
```powershell
.\scripts\install-win.ps1
```

## What gets installed

- [Ollama](https://ollama.com) (via brew / winget)
- [OpenCode](https://opencode.ai) (via brew / scoop)
- `gemma4:e4b` or `gemma4:26b` (size chosen by available RAM)
- `glm-4.7-flash`
- `~/.config/opencode/opencode.json` — OpenCode provider + permission defaults
- `~/.claude/settings.json` env block — points Claude Code at local Ollama when you use `claude-local`

## After install

- **Run OpenCode with Gemma 4**: `opencode` — select Gemma from the `/` menu
- **Run Claude Code with GLM**: `claude-local` (alias added to your shell) or the normal `claude` with env vars scoped
- **Back to cloud Claude**: just `claude` as usual — the env override only activates via `claude-local`

## Hardware requirements

| RAM | What you get |
|---|---|
| 16 GB | Gemma 4 e4b + GLM-4.7-Flash (tight — close other apps) |
| 24 GB | Gemma 4 e4b + GLM-4.7-Flash (comfortable) |
| 32 GB+ | Gemma 4 26B MoE + GLM-4.7-Flash (best) |
| <16 GB | Not recommended — use cloud Claude Code |

Apple Silicon (M1 or later) or a modern Windows box with an NVIDIA GPU (16 GB VRAM+).

## Learning the tools

- [`docs/opencode-guide.md`](docs/opencode-guide.md) — how to actually use OpenCode
- [`docs/glm-in-claude.md`](docs/glm-in-claude.md) — how GLM behaves inside Claude Code, common gotchas

## License

MIT. See [LICENSE](LICENSE).

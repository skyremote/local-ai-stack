# Learning OpenCode

OpenCode is a terminal-native AI coding agent — think "Claude Code, but bring-your-own-model." It talks to Ollama via the OpenAI-compatible chat endpoint, so any Ollama model works.

## Mental model

| Layer | What it does |
|---|---|
| **OpenCode** | The harness — tool-use loop, file ops, diff engine, TUI |
| **Provider** (Ollama) | Local inference server on `localhost:11434` |
| **Model** (Gemma 4) | The brain — generates tokens in response to prompts + tool results |

You can swap the model per session without reinstalling anything.

## First session

```bash
cd ~/some-project
opencode
```

- The TUI opens. Press `/` to bring up the command menu.
- `/models` → pick **Gemma 4 (local)** (or **GLM-4.7-Flash (local)** — both are configured).
- Type a request. OpenCode reads files, edits them, runs commands, and loops.

## Core commands you'll actually use

| In the TUI | What it does |
|---|---|
| `/models` | Switch model mid-session |
| `/init` | Generate an `opencode.md` (project memory file) |
| `/compact` | Summarize session to free context |
| `/cost` | Show session token usage |
| `/help` | Everything else |

| From the shell | What it does |
|---|---|
| `opencode run "fix the failing test"` | One-shot, non-interactive |
| `opencode -m ollama/glm "..."` | One-shot against a specific model |
| `opencode --continue` | Resume the last session |
| `opencode session list` | List past sessions |

## Project memory

OpenCode reads `opencode.md` (or `AGENTS.md`) from the project root on startup — same pattern as Claude Code's `CLAUDE.md`. Use this for:

- Project overview / entry points
- Conventions ("we use pnpm, not npm")
- "Don't touch this directory"

Create it once with `/init` inside the TUI, then edit as you learn what OpenCode gets wrong.

## Permissions

Your config (`~/.config/opencode/opencode.json`) has:

```json
"permission": {
  "bash": "ask",      // confirm every shell command
  "write": "ask",     // confirm file writes
  "edit": "allow",    // silent edits
  "read": "allow",    // silent reads
  "webfetch": "deny"  // no outbound HTTP at all
}
```

Flip `bash: "allow"` once you trust your local model — it'll feel much faster. Don't do this on a cloud provider though.

## When to use OpenCode vs Claude Code

| Use OpenCode when | Use Claude Code when |
|---|---|
| You want local-only, privacy-sensitive work | You need Sonnet/Opus reasoning |
| You're doing routine edits, refactors | You're debugging gnarly bugs |
| You want to test different local models | You need prompt caching, extended thinking, skills |
| You're offline | You want the fastest, most reliable tool-use |

The two aren't competitors — they're different tools for different jobs.

## Common gotchas

- **"Model not found"** → Check `ollama list`. The model key in `opencode.json` (`gemma4`) is NOT the Ollama tag (`gemma4:26b`). OpenCode resolves the key to the tag via the config.
- **Slow first reply every session** → Ollama unloads idle models after a few minutes. First request reloads weights (~5-10s on Apple Silicon).
- **Tool call loops** → Switch models. Gemma 4 is looser than GLM on tool format — if you hit infinite loops, try `/models` → GLM.
- **Long files don't fit** → Raise `num_ctx` in a Modelfile. Default Ollama context is often 8192 — way too small for real coding.

## Going deeper

- Official docs: https://opencode.ai
- Config reference: https://opencode.ai/config.json (JSON schema)
- GitHub: https://github.com/sst/opencode

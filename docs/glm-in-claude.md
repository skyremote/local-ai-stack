# Running Claude Code against local GLM-4.7-Flash

## Why GLM and not Gemma 4?

Same model quality tier, but the **harness matters**:

- **OpenCode** talks OpenAI-compatible chat completions → forgiving schema → Gemma 4 works fine
- **Claude Code** talks Anthropic Messages API with a strict tool-call schema → Gemma 4 emits mixed XML/JSON → Claude Code can't parse it → infinite "let me do that" loops

GLM-4.x and Qwen Coder were explicitly post-trained against agent harnesses (Cline, Aider, Claude Code) — Zhipu and Alibaba targeted that exact tool-call schema. GLM-4.7-Flash is also a MoE (3B active params of ~30B total), so inference is fast even though quality is high.

There's an open bug in the vLLM repo titled *"Vllm + Gemma 4 + claude code: tool calling problems"* — confirming this isn't a theoretical concern.

## Using GLM in Claude Code

After running the install script, you have a `claude-local` wrapper:

```bash
claude-local        # scoped env vars → Claude Code talks to local Ollama
claude              # unchanged — still hits Anthropic
```

Under the hood, `claude-local` sets:
- `ANTHROPIC_BASE_URL=http://localhost:11434`
- `ANTHROPIC_API_KEY=ollama`
- `ANTHROPIC_AUTH_TOKEN=ollama`

and passes `--model glm-4.7-flash`.

**Why scoped, not global:** a global `ANTHROPIC_BASE_URL` would hijack every `claude` invocation, including ones where you want the real Anthropic API. The wrapper keeps the override limited to that one command.

## What to expect

| Task | GLM-4.7-Flash locally | Cloud Sonnet |
|---|---|---|
| Explain a file | Good | Great |
| Write a new function | Good | Great |
| Refactor across files | OK | Great |
| Debug a failing test | Hit or miss | Great |
| Deep architectural reasoning | Not recommended | Great |

Community guidance: **~70% of daily coding** is fine with local GLM. The other 30% needs cloud.

## First request is slow

Ollama unloads idle models after 5 minutes. Claude Code's system prompt + tool schemas are ~10-15k tokens, which all have to be processed on first request (prefill). Expect 10-30s before the first token streams. Subsequent turns in the same session are fast.

To keep the model hot between sessions:

```bash
# Keep GLM loaded indefinitely after startup
curl http://localhost:11434/api/generate -d '{"model":"glm-4.7-flash","keep_alive":-1,"prompt":""}'
```

Downside: it permanently holds ~18 GB of RAM.

## Context window

GLM-4.7-Flash supports 128k tokens natively. Claude Code will happily fill 32-64k in a single turn (system prompt + skills + tool schemas + conversation). If you see truncation warnings, raise Ollama's `num_ctx`:

```bash
cat > /tmp/glm-64k.Modelfile <<EOF
FROM glm-4.7-flash
PARAMETER num_ctx 65536
EOF
ollama create glm-4.7-flash-64k -f /tmp/glm-64k.Modelfile
# Then edit your claude-local wrapper to use glm-4.7-flash-64k
```

To keep RAM from ballooning when you raise context, also set:

```bash
export OLLAMA_FLASH_ATTENTION=1
export OLLAMA_KV_CACHE_TYPE=q8_0   # quantize KV cache to ~half the memory
```

(Add to `~/.zshrc` if you want it permanent.)

## Common gotchas

| Symptom | Cause | Fix |
|---|---|---|
| `claude-local: command not found` | New shell didn't load the function | `source ~/.zshrc` or open a new terminal |
| Claude Code reports "connection refused" | Ollama service not running | `brew services restart ollama` (Mac) / start Ollama tray app (Win) |
| Tool calls still loop | Model weights stale | `ollama pull glm-4.7-flash` again |
| Responses are truncated | Context too small | Raise `num_ctx` (see above) |
| Claude Code ignores `~/.claude/settings.json` on fresh install | Known bug | Add `"hasCompletedOnboarding": true` to `~/.claude.json` |

## Going deeper

- Ollama's Claude Code integration: https://docs.ollama.com/integrations/claude-code
- GLM-4.7-Flash on Ollama: https://ollama.com/library/glm-4.7-flash
- LiteLLM proxy (if you want to mix providers behind one endpoint): https://github.com/BerriAI/litellm

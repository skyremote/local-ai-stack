---
description: One-hit install of OpenCode + Gemma 4 and Claude Code + GLM-4.7-Flash
---

# /setup — install the local AI stack

Detect the user's OS and run the appropriate install script. Report progress in short sentences — this takes 10-30 minutes depending on network speed (big model downloads).

## Steps

1. **Detect platform.** Check `$OSTYPE` (via `uname`) to distinguish macOS vs Linux vs Windows-under-WSL. For native Windows, the user would be running PowerShell (not Claude Code's bash tool) — direct them to `scripts/install-win.ps1`.

2. **Run the right script.**
   - macOS → `./scripts/install-mac.sh`
   - Linux (untested, experimental) → try `./scripts/install-mac.sh` (brew on Linux works)
   - Native Windows → stop and tell the user to run `.\scripts\install-win.ps1` in PowerShell directly

3. **Stream status.** The scripts print progress; relay it to the user without dumping raw output.

4. **Post-install verification:**
   - `ollama list` shows both `gemma4:*` and `glm-4.7-flash`
   - `opencode --version` prints a version
   - `type claude-local` (Mac) or `Get-Command claude-local` (Win) resolves the alias
   - `curl -s http://localhost:11434/api/tags` returns non-empty JSON

5. **Tell the user what to do next:**
   - Open a new terminal (so `.zshrc` / `$PROFILE` reloads)
   - `cd` into any project
   - Type `opencode` for OpenCode + Gemma, or `claude-local` for Claude Code + GLM

## Safety

- Never `sudo` anything. Homebrew and scoop don't require it.
- If a command fails, stop and surface the exact error — don't retry silently.
- Don't overwrite an existing `~/.config/opencode/opencode.json` without asking. Back it up to `opencode.json.bak` first.

## If the user is on a machine with <16 GB RAM

Don't install. Tell them the stack needs 16 GB minimum and recommend staying on cloud Claude Code.

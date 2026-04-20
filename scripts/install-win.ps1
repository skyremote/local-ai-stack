# local-ai-stack Windows installer
# Installs Ollama + OpenCode, pulls GLM-4.7-Flash + Gemma 4, writes configs.
# Run from PowerShell: .\scripts\install-win.ps1

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot

function Say($msg)  { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Warn($msg) { Write-Host "[!] $msg" -ForegroundColor Yellow }
function Fail($msg) { Write-Host "[X] $msg" -ForegroundColor Red; exit 1 }

# --- Preflight ---
Say "Preflight checks"

$ramBytes = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory
$ramGB = [math]::Round($ramBytes / 1GB)
Say "Detected RAM: $ramGB GB"
if ($ramGB -lt 16) { Fail "Need at least 16 GB RAM. You have $ramGB GB." }

if ($ramGB -ge 32) {
    $gemmaTag = "gemma4:26b"
    Say "Will pull Gemma 4 26B MoE (17 GB)"
} else {
    $gemmaTag = "gemma4:e4b"
    Say "Will pull Gemma 4 e4b (lighter variant) — upgrade to gemma4:26b later if you want"
}

# --- Ollama ---
if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
    Say "Installing Ollama via winget"
    winget install --id Ollama.Ollama --silent --accept-source-agreements --accept-package-agreements
    # Refresh PATH for this session
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
} else {
    Say "Ollama already installed: $(ollama --version 2>&1 | Select-Object -First 1)"
}

Say "Starting Ollama server"
# Ollama on Windows installs a tray app/service; start it if not running
if (-not (Get-Process ollama -ErrorAction SilentlyContinue)) {
    Start-Process -FilePath "ollama" -ArgumentList "serve" -WindowStyle Hidden
    Start-Sleep -Seconds 4
}
try {
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 5 http://localhost:11434/api/tags | Out-Null
} catch {
    Fail "Ollama API not responding on localhost:11434. Open the Ollama app manually and re-run."
}

# --- OpenCode ---
if (-not (Get-Command opencode -ErrorAction SilentlyContinue)) {
    Say "Installing OpenCode via scoop"
    if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
        Warn "Scoop not installed. Installing scoop first..."
        Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
        Invoke-RestMethod get.scoop.sh | Invoke-Expression
    }
    scoop bucket add extras 2>$null
    scoop install opencode
} else {
    Say "OpenCode already installed: $(opencode --version 2>&1 | Select-Object -First 1)"
}

# --- Model pulls ---
Say "Pulling GLM-4.7-Flash (for Claude Code) — this is several GB"
ollama pull glm-4.7-flash

Say "Pulling $gemmaTag (for OpenCode)"
ollama pull $gemmaTag

# --- Configs ---
Say "Writing OpenCode config"
$opencodeDir = Join-Path $env:USERPROFILE ".config\opencode"
New-Item -ItemType Directory -Force -Path $opencodeDir | Out-Null
$destConfig = Join-Path $opencodeDir "opencode.json"
if (Test-Path $destConfig) {
    $backup = "$destConfig.bak.$([DateTimeOffset]::Now.ToUnixTimeSeconds())"
    Copy-Item $destConfig $backup
    Warn "Backed up existing opencode.json to $backup"
}
(Get-Content -Raw (Join-Path $RepoRoot "config\opencode.json")) `
    -replace '__GEMMA_TAG__', $gemmaTag | Set-Content $destConfig

# --- Shell integration ---
Say "Adding claude-local function to PowerShell profile"
if (-not (Test-Path $PROFILE)) {
    New-Item -ItemType File -Force -Path $PROFILE | Out-Null
}
$profileContent = Get-Content -Raw $PROFILE -ErrorAction SilentlyContinue
$marker = "# --- local-ai-stack ---"
if ($profileContent -notmatch [regex]::Escape($marker)) {
    Add-Content -Path $PROFILE -Value @"

# --- local-ai-stack ---
`$env:OLLAMA_HOST = "127.0.0.1"
function claude-local {
    `$env:ANTHROPIC_BASE_URL = "http://localhost:11434"
    `$env:ANTHROPIC_API_KEY = "ollama"
    `$env:ANTHROPIC_AUTH_TOKEN = "ollama"
    try {
        claude --model glm-4.7-flash @args
    } finally {
        Remove-Item Env:ANTHROPIC_BASE_URL, Env:ANTHROPIC_API_KEY, Env:ANTHROPIC_AUTH_TOKEN -ErrorAction SilentlyContinue
    }
}
# --- end local-ai-stack ---
"@
    Say "Appended to $PROFILE"
} else {
    Warn "local-ai-stack block already present in PowerShell profile — skipped"
}

# --- Verify ---
Say "Verifying"
ollama list
opencode --version

Say "Done!"
@"

Next steps:
  1. Open a new PowerShell window (so `$PROFILE reloads)
  2. cd into any project directory
  3. Run OpenCode with Gemma:   opencode
  4. Run Claude Code with GLM:  claude-local

Cloud Claude Code still works normally — just type:  claude
"@ | Write-Host

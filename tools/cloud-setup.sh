#!/usr/bin/env bash
# Setup for one unattended cloud run. Safe to run more than once. Writes no secrets.
set -euo pipefail

REPO="$(git -C "$(dirname "$0")/.." rev-parse --show-toplevel)"
SKILL_DIR="$REPO/.claude/skills/last30days"
STATE_DIR="${L30_STATE_DIR:-/tmp}"
RAW_DIR="$STATE_DIR/l30-raw"

# Python 3.12 or newer, in the same order as the skill's runtime preflight, with the uv fallback.
PY=""
for candidate in python3.14 python3.13 python3.12 python3; do
  if command -v "$candidate" >/dev/null 2>&1 \
    && "$candidate" -I -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 12) else 1)'; then
    PY="$(command -v "$candidate")"
    break
  fi
done
if [ -z "$PY" ] && command -v uv >/dev/null 2>&1; then
  UV_HTTP_TIMEOUT=30 uv python install 3.12 >/dev/null 2>&1 || true
  PY="$(uv python find '>=3.12' 2>/dev/null || true)"
fi
if [ -z "$PY" ]; then
  echo "ERROR: no Python 3.12+ available" >&2
  exit 1
fi
printf '%s\n' "$PY" > "$STATE_DIR/l30-python"

# Global last30days config for unattended runs. Keys are not written here:
# the engine reads them from the cloud environment's variables.
mkdir -p "$HOME/.config/last30days" "$RAW_DIR"
ENV_FILE="$HOME/.config/last30days/.env"
touch "$ENV_FILE"
chmod 600 "$ENV_FILE"
set_kv() {
  local key="$1" value="$2" tmp
  tmp="$(mktemp)"
  grep -v "^${key}=" "$ENV_FILE" > "$tmp" || true
  printf '%s=%s\n' "$key" "$value" >> "$tmp"
  cat "$tmp" > "$ENV_FILE"
  rm -f "$tmp"
}
set_kv FROM_BROWSER off
set_kv BROWSER_CONSENT false
set_kv REDDIT_BROWSER_CONSENT false
set_kv INCLUDE_SOURCES tiktok,instagram,linkedin
set_kv LAST30DAYS_MEMORY_DIR "$RAW_DIR"

# The engine's own setup without browser reads: installs yt-dlp and the free
# helper CLIs (Digg, arXiv, Techmeme, News RSS, Yahoo Finance) and marks setup complete.
export PATH="$HOME/.local/bin:$PATH"
if ! FROM_BROWSER=off "$PY" "$SKILL_DIR/scripts/last30days.py" setup; then
  echo "WARN: the engine's setup reported a problem; continuing with what is installed" >&2
fi
grep -q '^SETUP_COMPLETE=true' "$ENV_FILE" || printf 'SETUP_COMPLETE=true\n' >> "$ENV_FILE"

# Which keys this run has (names only, never values).
for key in XAI_API_KEY SCRAPECREATORS_API_KEY BRAVE_API_KEY EXA_API_KEY OPENAI_API_KEY; do
  if [ -n "${!key:-}" ]; then echo "key present: $key"; else echo "key missing: $key"; fi
done
echo "setup done; python: $PY"

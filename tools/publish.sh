#!/usr/bin/env bash
# Rebuild the feed from docs/, scan for keys, commit only published files, push to main.
set -euo pipefail

REPO="$(git -C "$(dirname "$0")/.." rev-parse --show-toplevel)"
cd "$REPO"
STATE_DIR="${L30_STATE_DIR:-/tmp}"
PY="$(cat "$STATE_DIR/l30-python" 2>/dev/null || true)"
if [ -z "$PY" ]; then
  echo "ERROR: run tools/cloud-setup.sh first" >&2
  exit 1
fi
SKILL_DIR="$REPO/.claude/skills/last30days"

"$PY" "$SKILL_DIR/scripts/last30days.py" library feed --save-dir="$REPO/docs"
"$PY" tools/finalize_feed.py

git add -- docs/feed.xml docs/index.html docs/briefs docs/finished docs/.last30days-library-id docs/.nojekyll
"$PY" tools/check_no_secrets.py

if git diff --cached --quiet; then
  echo "nothing new to publish"
  exit 0
fi
if [ -z "$(git config user.email || true)" ]; then
  git config user.name "vonBlasberg"
  git config user.email "6306099+vonBlasberg@users.noreply.github.com"
fi
git commit -q -m "VC weekly $(date -u +%Y-%m-%d)"
git push origin HEAD:main
git log -1 --format='published commit %h'

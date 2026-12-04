#!/usr/bin/env bash
# Rebuild one topic's feed, scan for keys, commit only published files, push to main.
# Each attempt starts from the latest origin/main plus this run's new briefs, so a
# push race with another topic's run is retried without merge conflicts.
# Usage: publish.sh <slug>
set -euo pipefail

SLUG="${1:-}"
REPO="$(git -C "$(dirname "$0")/.." rev-parse --show-toplevel)"
cd "$REPO"
if ! [[ "$SLUG" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || [ ! -f "topics/$SLUG.json" ]; then
  echo "usage: publish.sh <slug>  (needs topics/<slug>.json)" >&2
  exit 2
fi
STATE_DIR="${L30_STATE_DIR:-/tmp}"
PY="$(cat "$STATE_DIR/l30-python" 2>/dev/null || true)"
if [ -z "$PY" ]; then
  echo "ERROR: run tools/cloud-setup.sh first" >&2
  exit 1
fi
SKILL_DIR="$REPO/.claude/skills/last30days"
TOPIC_DIR="docs/$SLUG"

if [ -z "$(git config user.email || true)" ]; then
  git config user.name "vonBlasberg"
  git config user.email "6306099+vonBlasberg@users.noreply.github.com"
fi

# Carry this run's new or changed briefs across each refresh from origin.
CARRY="$(mktemp -d)"
trap 'rm -rf "$CARRY"' EXIT
git ls-files -z --others --modified --exclude-standard -- "$TOPIC_DIR/finished" \
  | while IFS= read -r -d '' path; do cp -p "$path" "$CARRY/"; done

for attempt in 1 2 3; do
  git fetch -q origin main
  git reset -q --hard origin/main
  mkdir -p "$TOPIC_DIR/finished"
  if compgen -G "$CARRY/*" >/dev/null; then cp -p "$CARRY"/* "$TOPIC_DIR/finished/"; fi

  "$PY" "$SKILL_DIR/scripts/last30days.py" library feed --save-dir="$REPO/$TOPIC_DIR"
  "$PY" tools/finalize_feed.py "$SLUG"

  git add -- docs/.nojekyll "$TOPIC_DIR/feed.xml" "$TOPIC_DIR/index.html" "$TOPIC_DIR/briefs" \
    "$TOPIC_DIR/finished" "$TOPIC_DIR/.last30days-library-id"
  "$PY" tools/check_no_secrets.py

  if git diff --cached --quiet; then
    echo "nothing new to publish for $SLUG"
    exit 0
  fi
  git commit -q -m "$SLUG: brief $(date -u +%Y-%m-%d)"
  if git push -q origin HEAD:main; then
    git log -1 --format="published commit %h for $SLUG"
    exit 0
  fi
  echo "push attempt $attempt failed (another run probably pushed first); retrying" >&2
  sleep $((attempt * 5))
done
echo "ERROR: could not push after 3 attempts" >&2
exit 1

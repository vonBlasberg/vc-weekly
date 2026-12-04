#!/usr/bin/env bash
# Adopt a newer last30days release for future runs, only if it passes the offline test.
# Never fails the run: problems are reported and the current version stays in place.
set -uo pipefail

REPO="$(git -C "$(dirname "$0")/.." rev-parse --show-toplevel)"
cd "$REPO" || exit 0
STATE_DIR="${L30_STATE_DIR:-/tmp}"
PY="$(cat "$STATE_DIR/l30-python" 2>/dev/null || command -v python3)"
SKILL=".claude/skills/last30days"
UPSTREAM="mvanhorn/last30days-skill"

current="$(sed -n 's/^version: "\(.*\)"$/\1/p' "$SKILL/SKILL.md" | head -1)"
latest_tag="$(curl -fsSL "https://api.github.com/repos/$UPSTREAM/releases/latest" \
  | "$PY" -c 'import json, sys; print(json.load(sys.stdin)["tag_name"])' 2>/dev/null)"
if [ -z "$latest_tag" ] || [ -z "$current" ]; then
  echo "update check: could not read the current or latest version; staying on ${current:-unknown}"
  exit 0
fi
latest="${latest_tag#v}"

if grep -qx "$latest" tools/skill-skip-versions.txt 2>/dev/null; then
  echo "update check: $latest is on the skip list; staying on $current"
  exit 0
fi
newer="$("$PY" -c '
import re, sys
def key(v): return tuple(int(n) for n in re.findall(r"\d+", v))
print(1 if key(sys.argv[2]) > key(sys.argv[1]) else 0)' "$current" "$latest" 2>/dev/null)"
if [ "$newer" != "1" ]; then
  echo "update check: on $current, latest is $latest; nothing to do"
  exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
# L30_UPDATE_TARBALL lets the local test feed in an archive; normal runs download the release.
if [ -n "${L30_UPDATE_TARBALL:-}" ]; then
  cp "$L30_UPDATE_TARBALL" "$WORK/release.tar.gz"
elif ! curl -fsSL -o "$WORK/release.tar.gz" "https://codeload.github.com/$UPSTREAM/tar.gz/refs/tags/$latest_tag"; then
  echo "update check: download of $latest failed; staying on $current"
  exit 0
fi
mkdir -p "$WORK/src"
tar -xzf "$WORK/release.tar.gz" -C "$WORK/src" || { echo "update check: archive of $latest is unreadable; staying on $current"; exit 0; }
NEW="$(find "$WORK/src" -mindepth 3 -maxdepth 3 -type d -path '*/skills/last30days' | head -1)"
if [ -z "$NEW" ] || ! grep -q "^version: \"$latest\"$" "$NEW/SKILL.md" 2>/dev/null; then
  echo "update check: release $latest does not contain the expected skill folder; staying on $current"
  exit 0
fi
if ! bash tools/skill_smoke_test.sh "$NEW"; then
  echo "update check: $latest FAILED the offline test; staying on $current"
  exit 0
fi

LICENSE_FILE="$(find "$WORK/src" -mindepth 2 -maxdepth 2 -name LICENSE | head -1)"
for attempt in 1 2 3; do
  git fetch -q origin main && git reset -q --hard origin/main
  if [ "$(sed -n 's/^version: "\(.*\)"$/\1/p' "$SKILL/SKILL.md" | head -1)" = "$latest" ]; then
    echo "update check: another run already adopted $latest"
    exit 0
  fi
  rm -rf "$SKILL"
  cp -R "$NEW" "$SKILL"
  [ -n "$LICENSE_FILE" ] && cp "$LICENSE_FILE" "$SKILL/LICENSE"
  git add -A -- "$SKILL"
  if ! "$PY" tools/check_no_secrets.py --values-only; then
    echo "update check: secret scan blocked the update; staying on $current"
    git reset -q --hard origin/main
    exit 0
  fi
  git commit -q -m "Update last30days to $latest (offline test passed)"
  if git push -q origin HEAD:main; then
    echo "update check: adopted $latest for future runs (was $current)"
    exit 0
  fi
  sleep $((attempt * 5))
done
echo "update check: could not push the update to $latest; staying on $current"
git reset -q --hard origin/main
exit 0

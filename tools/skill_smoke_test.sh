#!/usr/bin/env bash
# Offline test of a last30days skill folder before it is adopted.
# Runs in a throwaway home folder without any keys, so nothing is spent or changed.
# Usage: skill_smoke_test.sh <skill_dir>
set -euo pipefail

NEW="${1:?usage: skill_smoke_test.sh <skill_dir>}"
REPO="$(git -C "$(dirname "$0")/.." rev-parse --show-toplevel)"
STATE_DIR="${L30_STATE_DIR:-/tmp}"
PY="$(cat "$STATE_DIR/l30-python" 2>/dev/null || command -v python3)"
H="$(mktemp -d)"
trap 'rm -rf "$H"' EXIT
mkdir -p "$H/save" "$H/lib/finished"
fail() { echo "smoke test failed: $1" >&2; exit 1; }

# 1. A mock research run (fixtures, no network) must produce a badge and the engine footer.
env -i HOME="$H" PATH="$PATH" LANG=C.UTF-8 \
  "$PY" "$NEW/scripts/last30days.py" "smoke test" --mock --emit=compact --save-dir="$H/save" \
  > "$H/out" 2> "$H/err" || fail "mock run exited with an error"
head -1 "$H/out" | grep -q '^🌐 last30days' || fail "no badge line in the mock report"
grep -q 'All agents reported back!' "$H/out" || fail "no engine footer in the mock report"

# 2. The library feed must build from this repo's published briefs and parse as XML.
for brief in "$REPO"/docs/*/finished/*.md; do
  [ -f "$brief" ] && cp "$brief" "$H/lib/finished/"
done
env -i HOME="$H" PATH="$PATH" LANG=C.UTF-8 \
  "$PY" "$NEW/scripts/last30days.py" library feed --save-dir="$H/lib" > /dev/null 2>&1 || fail "library feed exited with an error"
"$PY" -c 'import sys, xml.etree.ElementTree as ET; ET.parse(sys.argv[1])' "$H/lib/feed.xml" || fail "feed.xml does not parse"

# 3. The brief parser that tools/save_brief.py uses must still exist.
"$PY" - "$NEW" <<'PYEOF' || fail "brief parser API changed"
import sys
sys.path.insert(0, sys.argv[1] + "/scripts")
from lib import brief_capture
assert callable(brief_capture.extract_finished_brief)
assert callable(brief_capture.save_finished_brief)
PYEOF

echo "smoke test passed"

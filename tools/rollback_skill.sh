#!/usr/bin/env bash
# After a failed run: if the skill was updated automatically and no brief has been
# published since that update, restore the previous version and skip the new one.
set -uo pipefail

REPO="$(git -C "$(dirname "$0")/.." rev-parse --show-toplevel)"
cd "$REPO" || exit 0
SKILL=".claude/skills/last30days"

for attempt in 1 2 3; do
  git fetch -q origin main && git reset -q --hard origin/main
  last_update="$(git log -1 --format=%H --grep='^Update last30days to ' -- "$SKILL")"
  if [ -z "$last_update" ]; then
    echo "rollback: the skill has no automatic update to undo"
    exit 0
  fi
  last_publish="$(git log -1 --format=%H -- docs)"
  if [ -n "$last_publish" ] && [ "$last_publish" != "$last_update" ] \
    && git merge-base --is-ancestor "$last_update" "$last_publish"; then
    echo "rollback: a brief was published with the current version, so the failure is not blamed on it"
    exit 0
  fi
  bad="$(sed -n 's/^version: "\(.*\)"$/\1/p' "$SKILL/SKILL.md" | head -1)"
  git checkout "${last_update}^" -- "$SKILL"
  good="$(sed -n 's/^version: "\(.*\)"$/\1/p' "$SKILL/SKILL.md" | head -1)"
  grep -qx "$bad" tools/skill-skip-versions.txt || printf '%s\n' "$bad" >> tools/skill-skip-versions.txt
  git add -A -- "$SKILL" tools/skill-skip-versions.txt
  git commit -q -m "Roll back last30days from $bad to $good after a failed run"
  if git push -q origin HEAD:main; then
    echo "rollback: restored $good; $bad is now on the skip list"
    exit 0
  fi
  sleep $((attempt * 5))
done
echo "rollback: could not push the rollback"
exit 1

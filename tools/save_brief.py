#!/usr/bin/env python3
"""Save the run's final report as a finished brief in docs/<slug>/finished/.

Uses the skill's own brief parser, so the saved file is exactly what the
library feed expects. Fails loudly when the text is not a finished brief
(it needs the badge line and the fenced engine footer), so nothing half-done
gets published.

Usage: save_brief.py <slug> <report.md>
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / ".claude" / "skills" / "last30days" / "scripts"))

from lib import brief_capture  # noqa: E402

SLUG = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: save_brief.py <slug> <report.md>", file=sys.stderr)
        return 2
    slug, report = sys.argv[1], Path(sys.argv[2])
    if not SLUG.match(slug) or not (REPO / "topics" / f"{slug}.json").is_file():
        print(f"ERROR: unknown topic slug {slug!r} (needs topics/{slug}.json)", file=sys.stderr)
        return 2
    brief = brief_capture.extract_finished_brief(report.read_text(encoding="utf-8"))
    if brief is None:
        print(
            "ERROR: no finished brief found (it needs the 🌐 badge line and the fenced engine footer)",
            file=sys.stderr,
        )
        return 1
    if brief.is_private:
        print("ERROR: the brief contains local private content; refusing to publish", file=sys.stderr)
        return 1
    result = brief_capture.save_finished_brief(brief, REPO / "docs" / slug)
    print(
        f"{result.status}: {result.path.relative_to(REPO)} "
        f"(topic: {brief.topic}; date: {brief.published_date.isoformat()})"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

#!/usr/bin/env python3
"""Save the run's final report as a finished brief in docs/finished/.

Uses the skill's own brief parser, so the saved file is exactly what the
library feed expects. Fails loudly when the text is not a finished brief
(it needs the badge line and the fenced engine footer), so nothing half-done
gets published.
"""

from __future__ import annotations

import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / ".claude" / "skills" / "last30days" / "scripts"))

from lib import brief_capture  # noqa: E402


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: save_brief.py <report.md>", file=sys.stderr)
        return 2
    text = Path(sys.argv[1]).read_text(encoding="utf-8")
    brief = brief_capture.extract_finished_brief(text)
    if brief is None:
        print(
            "ERROR: no finished brief found (it needs the 🌐 badge line and the fenced engine footer)",
            file=sys.stderr,
        )
        return 1
    if brief.is_private:
        print("ERROR: the brief contains local private content; refusing to publish", file=sys.stderr)
        return 1
    result = brief_capture.save_finished_brief(brief, REPO / "docs")
    print(
        f"{result.status}: {result.path.relative_to(REPO)} "
        f"(topic: {brief.topic}; date: {brief.published_date.isoformat()})"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

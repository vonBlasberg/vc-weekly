#!/usr/bin/env python3
"""Make docs/<slug>/feed.xml subscribable from GitHub Pages.

The skill writes a local Atom feed with relative links and file-time
timestamps. On a fresh clone every week those timestamps would change, so
readers could show old issues as updated. This step:
  * sets the feed title (from topics/<slug>.json) and author (from site.json),
  * adds self and alternate links,
  * turns entry links into absolute URLs,
  * sets each entry's updated time to its published date (stable across clones).

Usage: finalize_feed.py <slug>
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from xml.etree import ElementTree as ET

ATOM = "http://www.w3.org/2005/Atom"
REPO = Path(__file__).resolve().parents[1]


def q(name: str) -> str:
    return f"{{{ATOM}}}{name}"


def main() -> int:
    if len(sys.argv) != 2 or not re.match(r"^[a-z0-9]+(?:-[a-z0-9]+)*$", sys.argv[1]):
        print("usage: finalize_feed.py <slug>", file=sys.stderr)
        return 2
    slug = sys.argv[1]
    site = json.loads((REPO / "site.json").read_text(encoding="utf-8"))
    topic = json.loads((REPO / "topics" / f"{slug}.json").read_text(encoding="utf-8"))
    base = site["base_url"].rstrip("/") + f"/{slug}/"
    feed_path = REPO / "docs" / slug / "feed.xml"

    ET.register_namespace("", ATOM)
    root = ET.parse(feed_path).getroot()
    root.find(q("title")).text = topic["feed_title"]
    author = root.find(q("author"))
    if author is not None and author.find(q("name")) is not None:
        author.find(q("name")).text = site.get("feed_author", "Weekly briefs")

    for link in root.findall(q("link")):
        root.remove(link)
    position = list(root).index(root.find(q("updated"))) + 1
    root.insert(position, ET.Element(q("link"), {"rel": "self", "type": "application/atom+xml", "href": base + "feed.xml"}))
    root.insert(position + 1, ET.Element(q("link"), {"rel": "alternate", "type": "text/html", "href": base}))

    latest = ""
    entries = root.findall(q("entry"))
    for entry in entries:
        link = entry.find(q("link"))
        href = link.get("href", "")
        if not re.match(r"^https?://", href):
            link.set("href", base + href.lstrip("./"))
        published = entry.find(q("published")).text
        entry.find(q("updated")).text = published
        latest = max(latest, published)
    if latest:
        root.find(q("updated")).text = latest

    ET.indent(root, space="  ")
    feed_path.write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n' + ET.tostring(root, encoding="unicode") + "\n",
        encoding="utf-8",
    )
    print(f"feed finalized: {slug}, {len(entries)} entries, updated {latest or 'n/a'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

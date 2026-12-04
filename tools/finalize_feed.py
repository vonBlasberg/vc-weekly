#!/usr/bin/env python3
"""Make docs/feed.xml subscribable from GitHub Pages.

The skill writes a local Atom feed with relative links and file-time
timestamps. On a fresh clone every week those timestamps would change, so
readers could show old issues as updated. This step:
  * sets the feed title and author,
  * adds self and alternate links,
  * turns entry links into absolute URLs,
  * sets each entry's updated time to its published date (stable across clones).
"""

from __future__ import annotations

import re
import sys
from pathlib import Path
from xml.etree import ElementTree as ET

ATOM = "http://www.w3.org/2005/Atom"
BASE_URL = "https://vonblasberg.github.io/vc-weekly/"
TITLE = "VC weekly: what happened in venture capital"
AUTHOR = "VC weekly (last30days)"

REPO = Path(__file__).resolve().parents[1]
FEED = REPO / "docs" / "feed.xml"


def q(name: str) -> str:
    return f"{{{ATOM}}}{name}"


def main() -> int:
    ET.register_namespace("", ATOM)
    tree = ET.parse(FEED)
    root = tree.getroot()

    root.find(q("title")).text = TITLE
    author = root.find(q("author"))
    if author is not None and author.find(q("name")) is not None:
        author.find(q("name")).text = AUTHOR

    for link in root.findall(q("link")):
        root.remove(link)
    position = list(root).index(root.find(q("updated"))) + 1
    root.insert(position, ET.Element(q("link"), {"rel": "self", "type": "application/atom+xml", "href": BASE_URL + "feed.xml"}))
    root.insert(position + 1, ET.Element(q("link"), {"rel": "alternate", "type": "text/html", "href": BASE_URL}))

    latest = ""
    entries = root.findall(q("entry"))
    for entry in entries:
        link = entry.find(q("link"))
        href = link.get("href", "")
        if not re.match(r"^https?://", href):
            link.set("href", BASE_URL + href.lstrip("./"))
        published = entry.find(q("published")).text
        entry.find(q("updated")).text = published
        latest = max(latest, published)
    if latest:
        root.find(q("updated")).text = latest

    ET.indent(root, space="  ")
    FEED.write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n' + ET.tostring(root, encoding="unicode") + "\n",
        encoding="utf-8",
    )
    print(f"feed finalized: {len(entries)} entries, updated {latest or 'n/a'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

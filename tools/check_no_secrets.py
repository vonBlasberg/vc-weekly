#!/usr/bin/env python3
"""Fail closed if any staged file contains a key.

Checks the staged content of every file against the values of the run's
key variables (and any variable whose name ends in _KEY, _TOKEN, _SECRET or
_PASSWORD). Unless --values-only is given, it also rejects common key shapes.
On a hit it unstages everything and prints the variable name and file,
never the value.

--values-only is for skill updates: upstream code contains placeholder
strings that look like keys, but it can never contain this run's values.
"""

from __future__ import annotations

import os
import re
import subprocess
import sys

KEY_NAMES = {"XAI_API_KEY", "SCRAPECREATORS_API_KEY", "BRAVE_API_KEY", "EXA_API_KEY", "OPENAI_API_KEY"}
KEY_SUFFIXES = ("_KEY", "_TOKEN", "_SECRET", "_PASSWORD")
KEY_SHAPES = re.compile(rb"\b(?:sk-[A-Za-z0-9_-]{20,}|xai-[A-Za-z0-9_-]{20,}|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})")


def secret_values() -> dict[str, bytes]:
    values = {}
    for name, value in os.environ.items():
        if (name in KEY_NAMES or name.endswith(KEY_SUFFIXES)) and len(value) >= 12:
            values[name] = value.encode()
    return values


def staged_files() -> list[bytes]:
    out = subprocess.run(["git", "diff", "--cached", "--name-only", "-z"], capture_output=True, check=True).stdout
    return [name for name in out.split(b"\0") if name]


def main() -> int:
    values_only = "--values-only" in sys.argv[1:]
    secrets = secret_values()
    files = staged_files()
    hits = []
    for name in files:
        blob = subprocess.run(["git", "show", b":" + name], capture_output=True).stdout
        for var, value in secrets.items():
            if value in blob:
                hits.append((name.decode(errors="replace"), f"value of {var}"))
        if not values_only and KEY_SHAPES.search(blob):
            hits.append((name.decode(errors="replace"), "a key-shaped string"))
    if hits:
        for path, what in hits:
            print(f"SECRET FOUND: {what} in {path}", file=sys.stderr)
        subprocess.run(["git", "reset", "-q"], check=False)
        print("Nothing was committed; everything is unstaged.", file=sys.stderr)
        return 1
    print(f"secret scan ok: {len(files)} staged files, {len(secrets)} key values checked")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

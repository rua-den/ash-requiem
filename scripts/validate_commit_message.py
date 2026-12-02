#!/usr/bin/env python3
"""Validate ASH REQUIEM commit-message convention."""

from __future__ import annotations

import re
import sys
from pathlib import Path

PATTERN = re.compile(
    r"^(feat|fix|test|refactor|docs|chore|perf|build|ci|revert)"
    r"\((P[0-7]-F\d{2}|governance)\): [a-z0-9][^\n]{4,}$"
)

ALLOWED_PREFIXES = ("Merge ", "Revert ", "fixup! ", "squash! ")


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: validate_commit_message.py <commit-msg-file>", file=sys.stderr)
        return 2
    path = Path(sys.argv[1])
    try:
        message = path.read_text(encoding="utf-8").splitlines()[0].strip()
    except OSError as exc:
        print(f"cannot read commit message: {exc}", file=sys.stderr)
        return 2

    if message.startswith(ALLOWED_PREFIXES):
        return 0
    if PATTERN.fullmatch(message):
        return 0

    print(
        "Invalid commit message. Use: type(Px-Fyy): imperative summary\n"
        "Examples:\n"
        "  feat(P2-F05): add combat action validation\n"
        "  fix(P5-F02): reject Issen during active attacks\n"
        "  docs(P0-F01): record governance evidence\n"
        "Governance bootstrap may use: docs(governance): summary",
        file=sys.stderr,
    )
    return 1


if __name__ == "__main__":
    raise SystemExit(main())

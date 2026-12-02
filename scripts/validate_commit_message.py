#!/usr/bin/env python3
"""Validate ASH REQUIEM commit-message convention and feature scope."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from typing import Collection

ROOT = Path(__file__).resolve().parents[1]
STATUS_PATH = ROOT / "docs" / "PROJECT_STATUS.json"
MESSAGE_RE = re.compile(
    r"^(?P<type>feat|fix|test|refactor|docs|chore|perf|build|ci|revert)"
    r"\((?P<scope>P[0-7]-F\d{2}|governance)\): (?P<summary>[a-z0-9][^\n]{4,})$"
)
ALLOWED_PREFIXES = ("Merge ", "Revert ", "fixup! ", "squash! ")


def load_policy() -> tuple[set[str], bool]:
    try:
        status = json.loads(STATUS_PATH.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError, TypeError):
        return set(), False
    features = status.get("features")
    allowed_features = set(features) if isinstance(features, dict) else set()
    p0f01 = features.get("P0-F01") if isinstance(features, dict) else None
    governance_allowed = isinstance(p0f01, dict) and p0f01.get("status") != "PASS"
    return allowed_features, governance_allowed


def is_valid_message(
    message: str,
    allowed_features: Collection[str],
    governance_allowed: bool,
) -> bool:
    if message.startswith(ALLOWED_PREFIXES):
        return True
    match = MESSAGE_RE.fullmatch(message)
    if match is None:
        return False
    scope = match.group("scope")
    if scope == "governance":
        return governance_allowed
    return scope in allowed_features


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: validate_commit_message.py <commit-msg-file>", file=sys.stderr)
        return 2
    path = Path(sys.argv[1])
    try:
        message = path.read_text(encoding="utf-8").splitlines()[0].strip()
    except (OSError, IndexError) as exc:
        print(f"cannot read commit message: {exc}", file=sys.stderr)
        return 2

    allowed_features, governance_allowed = load_policy()
    if is_valid_message(message, allowed_features, governance_allowed):
        return 0

    governance_note = (
        "Governance bootstrap may use docs(governance): summary until P0-F01 is PASS."
        if governance_allowed
        else "The governance bootstrap scope is locked because P0-F01 is PASS."
    )
    print(
        "Invalid commit message. Use: type(Px-Fyy): imperative summary\n"
        "Examples:\n"
        "  feat(P2-F05): add combat action validation\n"
        "  fix(P5-F02): reject Issen during active attacks\n"
        "  docs(P0-F01): record governance evidence\n"
        f"{governance_note}",
        file=sys.stderr,
    )
    return 1


if __name__ == "__main__":
    raise SystemExit(main())

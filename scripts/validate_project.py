#!/usr/bin/env python3
"""Light project check: status file is sane and the locked goal still exists. Exit 1 on error."""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LANE_CAP = 4
STATES = {"PLANNED", "READY", "IN_PROGRESS", "PASS", "BLOCKED"}


def check(status: dict, charter: str) -> list[str]:
    """Pure status check, so the self-test can feed it bad data."""
    errors: list[str] = []
    if status.get("goal_id") not in charter:
        errors.append(f"goal id {status.get('goal_id')!r} not found in docs/PROJECT_CHARTER.md")
    features, phases = status.get("features", {}), status.get("phases", {})
    for kind, table in (("feature", features), ("phase", phases)):
        for key, state in table.items():
            if state not in STATES:
                errors.append(f"{kind} {key}: unknown state {state!r}")
    if status.get("active_phase") not in phases:
        errors.append("active_phase is not a known phase")
    active = status.get("active_features", [])
    if len(active) > LANE_CAP:
        errors.append(f"{len(active)} active features, max {LANE_CAP}")
    # Lanes may span phases (phases are bookkeeping): an active feature must exist and be open work.
    for key in active:
        if key not in features:
            errors.append(f"active feature {key} missing from features")
        elif features[key] in ("PLANNED", "PASS"):
            errors.append(f"active feature {key} is {features[key]}, expected READY/IN_PROGRESS/BLOCKED")
    return errors


def check_release_readme() -> list[str]:
    """The Windows zips carry a controls sheet built from the game's files; a binding it cannot read stops the build."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import build_windows

    errors: list[str] = []
    for beta in (False, True):
        try:
            text = build_windows.readme_text("0", beta)
        except SystemExit as exc:
            return [f"build_windows.py cannot write README-PLAY: {exc}"]
        for needed in ("ultimate", "R-stick up", "R-stick down", "FEEDBACK & LOGS"):
            if needed not in text:
                errors.append(f"README-PLAY (beta={beta}) does not mention {needed!r}")
    return errors


def self_test() -> int:
    good = {"goal_id": "G", "active_phase": "P1", "phases": {"P1": "IN_PROGRESS"},
            "features": {"P1-F01": "IN_PROGRESS", "P2-F01": "READY", "P1-F02": "PLANNED"},
            "active_features": ["P1-F01", "P2-F01"]}
    bad = {
        "planned": {"active_features": ["P1-F02"]},
        "done": {"features": {"P1-F01": "PASS", "P2-F01": "READY", "P1-F02": "PLANNED"}},
        "missing": {"active_features": ["P9-F01"]},
        "over cap": {"active_features": ["P1-F01"] * (LANE_CAP + 1)},
    }
    failed = [] if not check(good, "G") else ["good status rejected"]
    for name, patch in bad.items():
        if not check({**good, **patch}, "G"):
            failed.append(f"bad status accepted: {name}")
    for line in failed:
        print(f"SELF-TEST ERROR: {line}")
    print("SELF-TEST OK" if not failed else "SELF-TEST FAILED")
    return 1 if failed else 0


def main() -> int:
    if "--self-test" in sys.argv:
        return self_test()
    try:
        status = json.loads((ROOT / "docs" / "PROJECT_STATUS.json").read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        print(f"ERROR: docs/PROJECT_STATUS.json unreadable: {exc}")
        return 1
    charter = (ROOT / "docs" / "PROJECT_CHARTER.md").read_text(encoding="utf-8")
    errors = check(status, charter) + check_release_readme()
    for line in errors:
        print(f"ERROR: {line}")
    print("OK" if not errors else f"FAILED: {len(errors)} error(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())

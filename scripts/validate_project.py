#!/usr/bin/env python3
"""Light project check: status file is sane and the locked goal still exists. Exit 1 on error."""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LANE_CAP = 3
STATES = {"PLANNED", "READY", "IN_PROGRESS", "PASS", "BLOCKED"}


def main() -> int:
    errors: list[str] = []
    try:
        status = json.loads((ROOT / "docs" / "PROJECT_STATUS.json").read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        print(f"ERROR: docs/PROJECT_STATUS.json unreadable: {exc}")
        return 1
    charter = (ROOT / "docs" / "PROJECT_CHARTER.md").read_text(encoding="utf-8")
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
    for key in active:
        if key not in features:
            errors.append(f"active feature {key} missing from features")
        elif not key.startswith(status.get("active_phase", "?")):
            errors.append(f"active feature {key} is outside active phase {status['active_phase']}")
    for line in errors:
        print(f"ERROR: {line}")
    print("OK" if not errors else f"FAILED: {len(errors)} error(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())

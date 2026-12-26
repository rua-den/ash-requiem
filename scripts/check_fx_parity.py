"""Compare Low and High in isolated, fixed-seed Combat Lab runs after importing assets.

GODOT_BIN=godot python scripts/check_fx_parity.py
The two presets must agree on combat and rewards. This does not measure GPU cost.
"""
from __future__ import annotations

import os
from run_lab_bot import ROOT, run_jobs

CASES = [(weapon, habit, 1) for weapon in ("katana", "gauntlets", "chain_whip", "bow")
         for habit in ("varied", "repeat")]
FIELDS = ("outcome", "ticks", "wave_s", "kills", "hits_taken", "damage_taken", "damage_by_attack",
          "defence", "attack_outcomes", "issen", "player_falls", "health_end", "max_combo",
          "points_final", "scoring_events", "gained_by_move", "cinders", "souls_absorbed", "actions", "presses")


def main() -> int:
    snapshots = {}
    errors = []
    for level in (0, 2):
        jobs = [(case, (f"effects={level}",)) for case in CASES]
        out = ROOT / ".agent-work" / "fx-parity" / str(level)
        rows, problems = run_jobs(jobs, os.environ.get("GODOT_BIN", "godot"), out, 2)
        errors.extend(problems)
        for row in rows:
            key = (row["weapons"][0], row["habit"], row["seed"])
            if row["effects"] != level or row["outcome"] == "TIMEOUT" or row["shutdown_error_lines"]:
                errors.append(f"{key} invalid run on level {level}, see {out}")
            snapshots[level, key] = {name: row[name] for name in FIELDS}
    for case in CASES:
        if any((level, case) not in snapshots for level in (0, 2)):
            errors.append(f"{case} missing result")
            continue
        low, high = snapshots[0, case], snapshots[2, case]
        changed = [name for name in FIELDS if low[name] != high[name]]
        if changed:
            errors.append(f"{case} different fields {changed}")
        else:
            print(f"MATCH {case} {low['outcome']} ticks={low['ticks']} kills={low['kills']}")
    for error in errors:
        print("FAIL", error)
    return int(bool(errors))


if __name__ == "__main__":
    raise SystemExit(main())

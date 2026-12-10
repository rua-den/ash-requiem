"""Run the Godot test runner and every playtest smoke headless, with one summary table.

Usage:
    python scripts/run_smokes.py              # import + unit runner + all smokes
    python scripts/run_smokes.py weapon issen # only smokes whose name contains a filter
    python scripts/run_smokes.py --no-import  # skip the asset import step

Godot binary: $GODOT_BIN, else the console build under D:/stu/gd.
Exit code is non-zero when anything fails.
"""
from __future__ import annotations

import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_GODOT = "D:/stu/gd/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe"
TIMEOUT_S = 300


def run(godot: str, script: str) -> tuple[int, str, float]:
    start = time.monotonic()
    try:
        proc = subprocess.run(
            [godot, "--headless", "--path", str(ROOT), "--script", script],
            capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=TIMEOUT_S,
        )
        code, out = proc.returncode, proc.stdout + proc.stderr
    except subprocess.TimeoutExpired as exc:
        code, out = 124, (exc.stdout or "") if isinstance(exc.stdout, str) else ""
    return code, out, time.monotonic() - start


def main(argv: list[str]) -> int:
    godot = os.environ.get("GODOT_BIN", DEFAULT_GODOT)
    filters = [a for a in argv if not a.startswith("--")]
    if "--no-import" not in argv:
        subprocess.run([godot, "--headless", "--path", str(ROOT), "--import"], capture_output=True)
    jobs: list[tuple[str, str]] = []
    if not filters:
        jobs.append(("test_runner", "res://tests/test_runner.gd"))
    for path in sorted((ROOT / "tests" / "playtest").glob("*_smoke.gd")):
        name = path.stem
        if not filters or any(f in name for f in filters):
            jobs.append((name, f"res://tests/playtest/{path.name}"))
    failed = 0
    for name, script in jobs:
        code, out, secs = run(godot, script)
        errors = out.count("SCRIPT ERROR")
        ok = code == 0 and errors == 0
        if name == "test_runner":
            ok = ok and '"failed":0' in out
        failed += 0 if ok else 1
        print(f"{'PASS' if ok else 'FAIL'}  {name:<26} exit={code:<4} script_errors={errors:<3} {secs:5.1f}s", flush=True)
        if not ok and name == "test_runner":
            for failed_id, reasons in _runner_failures(out):
                print(f"      runner FAIL {failed_id}: {reasons[:300]}")
        if not ok:
            lines = [l for l in out.splitlines() if "FAIL" in l or "SCRIPT ERROR" in l or "ERROR" in l]
            for line in lines[:6]:
                print(f"      {line[:200]}")
    print(f"\n{len(jobs) - failed}/{len(jobs)} passed")
    return 1 if failed else 0


def _runner_failures(out: str) -> list[tuple[str, str]]:
    """Failing test ids and reasons from the runner's AR_TEST_SUMMARY JSON line."""
    import json
    for line in out.splitlines():
        if "AR_TEST_SUMMARY" in line:
            try:
                data = json.loads(line.split("AR_TEST_SUMMARY", 1)[1].strip())
            except ValueError:
                return []
            return [(str(r.get("id")), json.dumps(r.get("failures", []))) for r in data.get("results", [])
                    if r.get("status") != "PASS"]
    return []


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

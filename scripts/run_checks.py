#!/usr/bin/env python3
"""Run canonical ASH REQUIEM governance and available Godot checks."""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def run(command: list[str], label: str) -> bool:
    print(f"\n== {label} ==")
    print("$ " + " ".join(command))
    result = subprocess.run(command, cwd=ROOT, check=False)
    if result.returncode != 0:
        print(f"FAILED: {label} (exit {result.returncode})", file=sys.stderr)
        return False
    print(f"PASSED: {label}")
    return True


def find_godot() -> str | None:
    configured = os.environ.get("GODOT_BIN")
    if configured:
        path = shutil.which(configured) or (configured if Path(configured).is_file() else None)
        if path:
            return str(path)
    for candidate in (
        "godot4", "godot", "Godot_v4.7.2-stable_win64.exe",
        "Godot_v4.7.2-stable_mono_win64.exe", "godot.exe",
    ):
        path = shutil.which(candidate)
        if path:
            return path
    return None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--all", action="store_true", help="run all available checks (default)")
    change_mode = parser.add_mutually_exclusive_group()
    change_mode.add_argument("--staged", action="store_true", help="validate staged transitions and protected diffs")
    change_mode.add_argument("--base-ref", help="validate every commit and protected diff from BASE_REF to HEAD")
    parser.add_argument("--governance-only", action="store_true", help="skip Godot checks even when a project exists")
    parser.add_argument("--require-godot", action="store_true", help="fail when project.godot exists but Godot is unavailable")
    args = parser.parse_args()

    validator_command = [sys.executable, "scripts/validate_project.py"]
    if args.staged:
        validator_command.append("--staged")
    elif args.base_ref:
        validator_command.extend(["--base-ref", args.base_ref])
    else:
        validator_command.append("--all")

    ok = run(validator_command, "governance validation")
    ok = run(
        [sys.executable, "-m", "unittest", "discover", "-s", "scripts", "-p", "test_*.py", "-v"],
        "governance regression tests",
    ) and ok

    project_file = ROOT / "project.godot"
    if args.governance_only or not project_file.is_file():
        reason = "--governance-only" if args.governance_only else "project.godot not present yet"
        print(f"\nGodot checks skipped: {reason}.")
        return 0 if ok else 1

    godot = find_godot()
    if godot is None:
        message = "Godot project exists but no executable was found. Set GODOT_BIN to the locked Godot binary."
        if args.require_godot or os.environ.get("CI"):
            print(message, file=sys.stderr)
            return 1
        print("WARNING: " + message, file=sys.stderr)
        return 0 if ok else 1

    ok = run(
        [godot, "--headless", "--path", str(ROOT), "--editor", "--quit"],
        "Godot headless import/startup smoke",
    ) and ok

    runner = ROOT / "tests" / "test_runner.gd"
    if runner.is_file():
        ok = run(
            [godot, "--headless", "--path", str(ROOT), "--script", "res://tests/test_runner.gd"],
            "Godot automated tests",
        ) and ok
    else:
        print("\nGodot test runner not present yet; P0-F04 must add tests/test_runner.gd before its PASS.")

    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())

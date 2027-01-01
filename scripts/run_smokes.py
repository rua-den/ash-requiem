"""Run the Godot test runner and every playtest smoke headless, with one summary table.

Usage:
    python scripts/run_smokes.py              # import + unit runner + all smokes
    python scripts/run_smokes.py weapon issen # only smokes whose name contains a filter
    python scripts/run_smokes.py --no-import  # skip the asset import step
    python scripts/run_smokes.py --jobs 4     # run up to 4 Godot processes at once (default 1, serial)

Every job (except WALL_CLOCK_SMOKES) runs with `--fixed-fps 60` (deterministic frame step, no wall-clock jitter) and its own private
user:// directory (APPDATA on Windows, XDG_DATA_HOME elsewhere points at a per-job temp dir), so parallel jobs
never share skills.cfg, playtest_logs or the IsolatedUserConfig files. The summary table is always in stable
name order, whatever order jobs finish in. Parallel runs start the longest jobs first (scripts/smoke_durations.json,
seconds; a smoke missing from it starts before all others) so no long job is left running alone at the end.

Godot binary: $GODOT_BIN, else the console build under D:/stu/gd.
Exit code is non-zero when anything fails, when the import fails and when the filters match nothing.
"""
from __future__ import annotations

import json
import os
import signal
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_GODOT = "D:/stu/gd/Godot/Godot_v4.8-stable_win64_console.exe"
TIMEOUT_S = 300
# The sweep of every fighter and weapon pair took 227 s of a loaded --jobs 4 run.
LONG_TIMEOUTS_S = {"flow_sweep_smoke": 600, "weapon_skills_boss_smoke": 600}
DURATIONS_FILE = ROOT / "scripts" / "smoke_durations.json"
# Smokes that measure wall-clock time (Time.get_ticks_msec windows, real-time slow-mo/audio fades). Under
# --fixed-fps 60 headless frames run faster than real time, so these would fail; they run unpaced as before.
WALL_CLOCK_SMOKES = {"audio_smoke", "character_smoke"}


def _isolated_env(user_root: str) -> dict[str, str]:
    """Environment that makes Godot resolve user:// inside user_root (Windows: %APPDATA%, else XDG_DATA_HOME)."""
    env = dict(os.environ)
    env["APPDATA"] = user_root
    env["XDG_DATA_HOME"] = user_root
    env["HOME"] = user_root
    return env


def _kill_tree(proc: subprocess.Popen) -> None:
    """Kill the process we started and its children, by PID. On Windows the console wrapper's Godot child
    survives a plain kill(), keeping the pipes and the user:// dir open."""
    if os.name == "nt":
        subprocess.run(["taskkill", "/PID", str(proc.pid), "/T", "/F"], capture_output=True)
    else:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    proc.kill()


def run(godot: str, script: str, fixed_fps: bool = True, timeout_s: int = TIMEOUT_S) -> tuple[int, str, float]:
    start = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="ash_smoke_", ignore_cleanup_errors=True) as user_root:
        proc = subprocess.Popen(
            [godot, "--headless", *(["--fixed-fps", "60"] if fixed_fps else []), "--path", str(ROOT), "--script", script],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, encoding="utf-8", errors="replace",
            env=_isolated_env(user_root), start_new_session=os.name != "nt",
        )
        try:
            stdout, stderr = proc.communicate(timeout=timeout_s)
            code, out = proc.returncode, stdout + stderr
        except subprocess.TimeoutExpired:
            _kill_tree(proc)
            code, out = 124, f"FAIL timed out after {timeout_s} s\n"
            try:
                stdout, stderr = proc.communicate(timeout=10)
                out += stdout + stderr
            except subprocess.TimeoutExpired:
                out += "ERROR process tree did not close its output\n"
        except BaseException:
            _kill_tree(proc)
            raise
    return code, out, time.monotonic() - start


def _run_live(godot: str, job: tuple[str, str], live: bool) -> tuple[int, str, float]:
    """Run one job; with parallel jobs, print a one-line result the moment it finishes."""
    result = run(godot, job[1], job[0] not in WALL_CLOCK_SMOKES, LONG_TIMEOUTS_S.get(job[0], TIMEOUT_S))
    if live:
        print(f"done  {'PASS' if _passed(job[0], *result[:2]) else 'FAIL'}  {job[0]}", flush=True)
    return result


def _passed(name: str, code: int, out: str) -> bool:
    ok = code == 0 and out.count("SCRIPT ERROR") == 0
    return ok and '"failed":0' in out if name == "test_runner" else ok


def _longest_first(names: list[str]) -> list[int]:
    """Indexes of `names` in start order: unknown jobs first, then by recorded duration, longest first."""
    try:
        seconds = json.loads(DURATIONS_FILE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        seconds = {}
    return sorted(range(len(names)), key=lambda i: -seconds.get(names[i], float("inf")))


def main(argv: list[str]) -> int:
    # Failure lines quote game text; a cp1252 console must escape what it cannot show, not crash.
    sys.stdout.reconfigure(errors="backslashreplace")
    godot = os.environ.get("GODOT_BIN", DEFAULT_GODOT)
    workers = 1
    rest: list[str] = []
    it = iter(argv)
    for a in it:
        if a == "--jobs":
            workers = max(1, int(next(it, "1")))
        elif a.startswith("--jobs="):
            workers = max(1, int(a.split("=", 1)[1]))
        else:
            rest.append(a)
    filters = [a for a in rest if not a.startswith("--")]
    if "--no-import" not in rest:
        imported = subprocess.run([godot, "--headless", "--path", str(ROOT), "--import"], capture_output=True,
                                  text=True, encoding="utf-8", errors="replace")
        if imported.returncode != 0:
            print(f"FAIL  asset import exit={imported.returncode}")
            for line in (imported.stdout + imported.stderr).splitlines()[-20:]:
                print(f"      {line[:200]}")
            return 1
    jobs: list[tuple[str, str]] = []
    if not filters:
        jobs.append(("test_runner", "res://tests/test_runner.gd"))
    for path in sorted((ROOT / "tests" / "playtest").glob("*_smoke.gd")):
        name = path.stem
        if not filters or any(f in name for f in filters):
            jobs.append((name, f"res://tests/playtest/{path.name}"))
    if not jobs:
        print(f"FAIL  no smoke matches {' '.join(filters)}")
        return 1
    failed = 0
    wall = time.monotonic()
    order = _longest_first([name for name, _script in jobs]) if workers > 1 else list(range(len(jobs)))
    with ThreadPoolExecutor(max_workers=workers) as pool:
        futures = {i: pool.submit(_run_live, godot, jobs[i], workers > 1) for i in order}
        results = [futures[i].result() for i in range(len(jobs))]
    for (name, _script), (code, out, secs) in zip(jobs, results):
        errors = out.count("SCRIPT ERROR")
        ok = _passed(name, code, out)
        failed += 0 if ok else 1
        print(f"{'PASS' if ok else 'FAIL'}  {name:<26} exit={code:<4} script_errors={errors:<3} {secs:5.1f}s", flush=True)
        if not ok and name == "test_runner":
            for failed_id, reasons in _runner_failures(out):
                print(f"      runner FAIL {failed_id}: {reasons[:300]}")
        if not ok:
            lines = [l for l in out.splitlines() if "FAIL" in l or "SCRIPT ERROR" in l or "ERROR" in l]
            for line in lines[:6]:
                print(f"      {line[:200]}")
    print(f"\n{len(jobs) - failed}/{len(jobs)} passed  (jobs={workers}, wall {time.monotonic() - wall:.0f}s)")
    return 1 if failed else 0


def _runner_failures(out: str) -> list[tuple[str, str]]:
    """Failing test ids and reasons from the runner's AR_TEST_SUMMARY JSON line."""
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

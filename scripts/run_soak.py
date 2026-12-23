"""Run the P7-F05 soak (tests/tools/soak/soak.gd) in parallel and summarise drift and errors.

Usage:
    python scripts/run_soak.py                       # 8 minutes, project sources
    python scripts/run_soak.py --pack build/windows/AshRequiem.exe   # the exported pack, editor engine binary
    python scripts/run_soak.py --seconds 120 --jobs lab:0,endless:2  # mode:first-weapon-index
    python scripts/run_soak.py --exe build/windows/AshRequiem.exe --seconds 480   # packaged exe, idle and boots

Each job gets a private APPDATA / XDG_DATA_HOME. Logs go to .agent-work/soak/. At most 4 jobs run at once.
The release exe ignores --script, so --exe can only boot it repeatedly and leave one instance idle in the menu.

Exit code: 0 clean, 1 a soak reported a problem, a script error, an engine ERROR line before shutdown or a bad exit, 2 bad usage.
"""
from __future__ import annotations

import argparse
import ctypes
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_GODOT = "D:/stu/gd/Godot/Godot_v4.8-stable_win64_console.exe"
SCRIPT = ROOT / "tests" / "tools" / "soak" / "soak.gd"
OUT = ROOT / ".agent-work" / "soak"
KEYS = ("mem_mb", "nodes", "orphans", "objects", "resources")


def private_env(user_root: str) -> dict[str, str]:
    env = dict(os.environ)
    env["APPDATA"] = env["XDG_DATA_HOME"] = env["HOME"] = user_root
    return env


def working_set_mb(proc: subprocess.Popen) -> float | None:
    """Resident memory of a process we started (Windows only)."""
    if os.name != "nt":
        return None

    class Counters(ctypes.Structure):
        _fields_ = [("cb", ctypes.c_ulong), ("faults", ctypes.c_ulong)] + [
            (n, ctypes.c_size_t) for n in ("peak_ws", "ws", "qpp", "qp", "qnp", "qn", "pf", "peak_pf")]

    counters = Counters()
    counters.cb = ctypes.sizeof(counters)
    get = ctypes.windll.psapi.GetProcessMemoryInfo
    get.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_ulong]
    if not get(int(proc._handle), ctypes.byref(counters), counters.cb):
        return None
    return round(counters.ws / 1048576.0, 1)


def error_lines(text: str) -> list[str]:
    return [l for l in text.splitlines() if "SCRIPT ERROR" in l or l.startswith("ERROR")]


def soak(args: argparse.Namespace) -> int:
    godot = os.environ.get("GODOT_BIN", DEFAULT_GODOT)
    jobs = [j.split(":") for j in args.jobs.split(",")]
    if len(jobs) > 4:
        print("ERROR: at most 4 jobs", file=sys.stderr)
        return 2
    source = ["--main-pack", str(Path(args.pack).resolve())] if args.pack else ["--path", str(ROOT)]
    running = []
    with tempfile.TemporaryDirectory(prefix="ash_soak_", ignore_cleanup_errors=True) as tmp:
        for i, (mode, weapon) in enumerate(jobs):
            log = OUT / f"{i}_{mode}.log"
            user_root = Path(tmp) / str(i)
            user_root.mkdir()
            handle = log.open("w", encoding="utf-8")
            cmd = [godot, "--headless", "--fixed-fps", "60", *source, "--script", str(SCRIPT), "--",
                   f"mode={mode}", f"seconds={args.seconds}", f"weapon={weapon}"]
            # cwd is the scratch folder: anything a run writes relative to it stays out of the checkout.
            running.append((mode, log, handle, subprocess.Popen(
                cmd, stdout=handle, stderr=subprocess.STDOUT, cwd=OUT, env=private_env(str(user_root)))))
        deadline = time.monotonic() + args.seconds + 300
        try:
            while any(p.poll() is None for *_, p in running) and time.monotonic() < deadline:
                time.sleep(5)
        finally:
            for *_, proc in running:
                if proc.poll() is None:
                    subprocess.run(["taskkill", "/PID", str(proc.pid), "/T", "/F"], capture_output=True)
        failed = 0
        for mode, log, handle, proc in running:
            code = proc.wait()
            handle.close()
            text = log.read_text(encoding="utf-8", errors="replace")
            rows = [json.loads(l[5:]) for l in text.splitlines() if l.startswith("SOAK {")]
            # Lines after SOAK_DONE are the engine's shutdown report (RID leaks), listed but not failing.
            body, _, tail = text.partition("SOAK_DONE")
            errors, exit_errors = error_lines(body), error_lines(tail)
            done = [l for l in text.splitlines() if l.startswith("SOAK_DONE")]
            ok = code == 0 and not errors and bool(done)
            failed += not ok
            print(f"\n{'PASS' if ok else 'FAIL'} {log.name} exit={code} samples={len(rows)} errors={len(errors)} "
                  f"shutdown_error_lines={len(exit_errors)}")
            print(done[0] if done else "no SOAK_DONE line")
            for line in errors[:10]:
                print("   ", line[:200])
            for line in exit_errors[:8]:
                print("    at exit:", line[:200])
            # Compare like with like: the same moment of each cycle.
            like = [r for r in rows if r["tag"] == ("fresh" if mode == "lab" else "wave")]
            if len(like) >= 3:
                picks = [like[1], like[len(like) // 2], like[-1]]
                for label, row in zip(("warm", "mid", "end"), picks):
                    wave = f" wave={row['wave']} alive={row['alive']}" if "wave" in row else ""
                    print(f"    {label:<5} wall={row['wall']:>6}s runs={row['runs']:<3} restarts={row['restarts']:<3}{wave} "
                          + " ".join(f"{k}={row[k]}" for k in KEYS))
            for key in KEYS:
                if rows:
                    values = [r[key] for r in rows]
                    print(f"    all samples {key:<9} min={min(values)} max={max(values)}")
    return 1 if failed else 0


def exe_soak(args: argparse.Namespace) -> int:
    exe = str(Path(args.exe).resolve())
    with tempfile.TemporaryDirectory(prefix="ash_soak_", ignore_cleanup_errors=True) as tmp:
        log = (OUT / "exe_idle.log").open("w", encoding="utf-8")
        idle = subprocess.Popen([exe, "--headless"], stdout=log, stderr=subprocess.STDOUT,
                                cwd=OUT, env=private_env(tmp))
        start = time.monotonic()
        samples: list[tuple[int, float | None]] = []
        boots, bad, errors = 0, 0, []
        boot_env = private_env(str(Path(tmp) / "boots"))
        Path(boot_env["APPDATA"]).mkdir()
        try:
            while time.monotonic() - start < args.seconds and idle.poll() is None:
                if int(time.monotonic() - start) // 30 >= len(samples):
                    samples.append((int(time.monotonic() - start), working_set_mb(idle)))
                proc = subprocess.run([exe, "--headless", "--quit-after", "300"], capture_output=True, text=True,
                                      encoding="utf-8", errors="replace", cwd=OUT, env=boot_env, timeout=120)
                boots += 1
                bad += proc.returncode != 0
                errors += error_lines(proc.stdout + proc.stderr)
            samples.append((int(time.monotonic() - start), working_set_mb(idle)))
            died = idle.poll() is not None
        finally:
            if idle.poll() is None:
                idle.kill()
            idle.wait()
            log.close()
        idle_errors = error_lines((OUT / "exe_idle.log").read_text(encoding="utf-8", errors="replace"))
    print(f"packaged exe: {boots} boots, {bad} non-zero exits, {len(errors)} error lines in boots; "
          f"idle instance died early={died}, error lines={len(idle_errors)}")
    print("idle working set (second, MB):", samples)
    for line in (errors + idle_errors)[:10]:
        print("   ", line[:200])
    return 1 if bad or errors or idle_errors or died else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--seconds", type=int, default=480)
    parser.add_argument("--jobs", default="lab:0,lab:2,endless:2,endless_fast:0")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--pack", help="run the driver against this exported exe/pck with the editor binary")
    group.add_argument("--exe", help="boot and idle this packaged release exe")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    return exe_soak(args) if args.exe else soak(args)


if __name__ == "__main__":
    sys.exit(main())

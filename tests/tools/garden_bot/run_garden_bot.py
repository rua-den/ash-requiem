"""Play whole Garden runs with the bot and print one table. BOT NUMBERS, NOT HUMAN PLAY.

    python tests/tools/garden_bot/run_garden_bot.py --branches U D --seeds 1 2 3 --jobs 2 --out <dir>

Every job gets its own private user:// (the same isolation scripts/run_smokes.py uses), so the owner's saves are
never touched. N1 (the optional ledge) is walked on odd seeds and skipped on even ones unless --n1 says otherwise.
--pictures <dir> runs windowed (rendering needs it) and saves screenshots along the way.
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts"))
from run_smokes import DEFAULT_GODOT, _isolated_env, _kill_tree  # noqa: E402

TIMEOUT_S = 1200


def play(godot: str, out_dir: Path, branch: str, seed: int, n1: int, pictures: str) -> dict:
    name = f"{branch}_seed{seed}_n1{n1}"
    out = out_dir / f"{name}.json"
    out.unlink(missing_ok=True)
    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="ash_garden_bot_", ignore_cleanup_errors=True) as user_root:
        args = [godot, "--fixed-fps", "60", "--path", str(ROOT), "--script", "res://tests/tools/garden_bot/garden_bot.gd",
                "--", f"branch={branch}", f"seed={seed}", f"n1={n1}", f"out={out.as_posix()}",
                f"scratch={Path(user_root).as_posix()}"]
        if pictures:
            args.append(f"pictures={Path(pictures).as_posix()}")
        else:
            args.insert(1, "--headless")
        proc = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8",
                                errors="replace", env=_isolated_env(user_root), start_new_session=os.name != "nt")
        try:
            output, _ = proc.communicate(timeout=TIMEOUT_S)
        except subprocess.TimeoutExpired:
            _kill_tree(proc)
            output, _ = proc.communicate()
            output += "\nFAIL timed out\n"
    (out_dir / f"{name}.log").write_text(output, encoding="utf-8")
    result = json.loads(out.read_text(encoding="utf-8")) if out.exists() else {"outcome": "NO RESULT"}
    result["name"] = name
    result["wall_s"] = round(time.monotonic() - started, 1)
    result["script_errors"] = output.count("SCRIPT ERROR")
    print(f"done {name} {result['outcome']} wall={result['wall_s']}s script_errors={result['script_errors']}", flush=True)
    return result


def table(results: list[dict]) -> None:
    for r in results:
        print(f"\n== {r['name']}: {r['outcome']}  sim {r.get('sim_s')} s  deaths {r.get('deaths')}  "
              f"damage {r.get('damage_total')}  falls {r.get('falls')}  max alive {r.get('max_alive')}  "
              f"zones {r.get('zones_seen')}  used {r.get('interactions')}  {r.get('problem', '')}")
        print("   group  tries  seconds  damage  deaths")
        for g in r.get("groups", []):
            print(f"   {g['group']:<6} {g['attempts']:>5}  {g['seconds']:>7}  {g['damage']:>6}  {g['deaths']:>6}")
    names = sorted({g["group"] for r in results for g in r.get("groups", [])})
    print("\nPer group over all runs that fought it (median seconds, mean damage, total deaths):")
    for name in names:
        rows = [g for r in results for g in r.get("groups", []) if g["group"] == name]
        seconds = sorted(g["seconds"] for g in rows)
        print(f"   {name:<6} runs {len(rows)}  seconds {seconds[len(seconds) // 2]:>6}  "
              f"damage {sum(g['damage'] for g in rows) / len(rows):>6.1f}  deaths {sum(g['deaths'] for g in rows)}")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--branches", nargs="+", default=["U", "D"])
    parser.add_argument("--seeds", nargs="+", type=int, default=[1, 2, 3])
    parser.add_argument("--n1", type=int, choices=[0, 1], default=None)
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--out", default=str(ROOT / ".agent-work" / "garden_bot"))
    parser.add_argument("--pictures", default="")
    options = parser.parse_args()
    out_dir = Path(options.out).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    godot = os.environ.get("GODOT_BIN", DEFAULT_GODOT)
    jobs = [(b, s, s % 2 if options.n1 is None else options.n1) for b in options.branches for s in options.seeds]
    with ThreadPoolExecutor(max_workers=max(options.jobs, 1)) as pool:
        results = list(pool.map(lambda j: play(godot, out_dir, j[0], j[1], j[2], options.pictures), jobs))
    table(results)
    return 0 if all(r["outcome"] == "VICTORY" and r["script_errors"] == 0 for r in results) else 1


if __name__ == "__main__":
    sys.exit(main())

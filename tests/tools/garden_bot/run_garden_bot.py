"""Play whole Garden runs with the bot and print one table. BOT NUMBERS, NOT HUMAN PLAY.

    python tests/tools/garden_bot/run_garden_bot.py --branches U D --seeds 1 2 3 --jobs 2 --out <dir>
    python tests/tools/garden_bot/run_garden_bot.py --profiles standard weak --seeds 1 2 3 4 5 --jobs 3

--profiles weak is the poorer player: it attacks and never dodges, guards or jumps.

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


TAGS = {"G": "grunt", "P": "lancer", "X": "burster", "C": "caster", "A": "assassin", "R": "garden_low_arc"}


def play(godot: str, out_dir: Path, profile: str, branch: str, seed: int, n1: int, pictures: str) -> dict:
    name = f"{profile}_{branch}_seed{seed}_n1{n1}"
    out = out_dir / f"{name}.json"
    out.unlink(missing_ok=True)
    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="ash_garden_bot_", ignore_cleanup_errors=True) as user_root:
        args = [godot, "--fixed-fps", "60", "--path", str(ROOT), "--script", "res://tests/tools/garden_bot/garden_bot.gd",
                "--", f"branch={branch}", f"seed={seed}", f"n1={n1}", f"profile={profile}", f"out={out.as_posix()}",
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
    result["profile"] = profile
    result["wall_s"] = round(time.monotonic() - started, 1)
    result["script_errors"] = output.count("SCRIPT ERROR")
    print(f"done {name} {result['outcome']} wall={result['wall_s']}s script_errors={result['script_errors']}", flush=True)
    return result


def group_table(results: list[dict]) -> None:
    """One row per group and enemy kind. "hit" counts blows that damaged Kane, "answered" ones he dodged or guarded."""
    groups = [g for r in results for g in r.get("groups", [])]
    order = list(dict.fromkeys(g["group"] for g in groups))
    print("   group  runs  med s  mean dmg  deaths | kind  fielded  started  delivered  hit  answered  died silent/died")
    for name in order:
        rows = [g for g in groups if g["group"] == name]
        seconds = sorted(g["seconds"] for g in rows)
        head = (f"   {name:<6} {len(rows):>4}  {seconds[len(seconds) // 2]:>5}  "
                f"{sum(g['damage'] for g in rows) / len(rows):>8.1f}  {sum(g['deaths'] for g in rows):>6}")
        for kind in dict.fromkeys(k for g in rows for k in g["enemies"]):
            total = {key: sum(g["enemies"].get(kind, {}).get(key, 0) for g in rows)
                     for key in ("fielded", "started", "delivered", "died", "died_silent")}
            tag = TAGS.get(kind)
            hit = answered = "-"
            if tag:
                hit = sum(n for g in rows for t, n in g["hit_by"].items() if t.startswith(tag))
                answered = sum(n for g in rows for t, n in g["answered_by"].items() if t.startswith(tag))
            else:
                total["started"] = total["delivered"] = "-"  # the boss does not count its turns
            print(f"{head} | {kind:<4}  {total['fielded']:>7}  {total['started']:>7}  {total['delivered']:>9}  "
                  f"{hit:>3}  {answered:>8}  {total['died_silent']}/{total['died']}")
            head = " " * len(head)


def table(results: list[dict]) -> None:
    for r in results:
        print(f"\n== {r['name']}: {r['outcome']}  sim {r.get('sim_s')} s  deaths {r.get('deaths')}  "
              f"damage {r.get('damage_total')}  falls {r.get('falls')}  max alive {r.get('max_alive')}  "
              f"zones {r.get('zones_seen')}  used {r.get('interactions')}  {r.get('problem', '')}")
        print("   group  tries  seconds  damage  deaths")
        for g in r.get("groups", []):
            print(f"   {g['group']:<6} {g['attempts']:>5}  {g['seconds']:>7}  {g['damage']:>6}  {g['deaths']:>6}")
    for profile in dict.fromkeys(r["profile"] for r in results):
        of = [r for r in results if r["profile"] == profile]
        print(f"\n#### {profile}: per group over all {len(of)} runs. BOT NUMBERS, NOT HUMAN PLAY.")
        group_table(of)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--profiles", nargs="+", choices=["standard", "weak"], default=["standard"])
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
    jobs = [(p, b, s, s % 2 if options.n1 is None else options.n1)
            for p in options.profiles for b in options.branches for s in options.seeds]
    with ThreadPoolExecutor(max_workers=max(options.jobs, 1)) as pool:
        results = list(pool.map(lambda j: play(godot, out_dir, j[0], j[1], j[2], j[3], options.pictures), jobs))
    table(results)
    return 0 if all(r["outcome"] == "VICTORY" and r["script_errors"] == 0 for r in results) else 1


if __name__ == "__main__":
    sys.exit(main())

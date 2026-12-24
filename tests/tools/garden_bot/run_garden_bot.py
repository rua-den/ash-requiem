"""Play whole Garden runs with the bot and print one table. BOT NUMBERS, NOT HUMAN PLAY.

    python tests/tools/garden_bot/run_garden_bot.py --branches U D --seeds 1 2 3 --jobs 2 --out <dir>
    python tests/tools/garden_bot/run_garden_bot.py --profiles standard weak --seeds 1 2 3 4 5 --jobs 3

--profiles weak is the poorer player: it attacks and never dodges, guards or jumps.
--weapons picks what Kane holds (the shipped chapter only gives katana); --no-soul never absorbs; --reach overrides
how close it stands.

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


def play(godot: str, out_dir: Path, profile: str, branch: str, seed: int, n1: int, pictures: str,
         weapon: str = "katana", absorb: int = 1, reach: float = 0.0) -> dict:
    name = f"{weapon}_{profile}_{branch}_seed{seed}_n1{n1}" + ("" if absorb else "_nosoul") + (f"_reach{reach:g}" if reach else "")
    out = out_dir / f"{name}.json"
    out.unlink(missing_ok=True)
    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="ash_garden_bot_", ignore_cleanup_errors=True) as user_root:
        args = [godot, "--fixed-fps", "60", "--path", str(ROOT), "--script", "res://tests/tools/garden_bot/garden_bot.gd",
                "--", f"branch={branch}", f"seed={seed}", f"n1={n1}", f"profile={profile}", f"out={out.as_posix()}",
                f"scratch={Path(user_root).as_posix()}", f"weapon={weapon}", f"absorb={absorb}", f"reach={reach}"]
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
    result["weapon"] = weapon
    result["errors"] = output.count("\nERROR:")
    result["wall_s"] = round(time.monotonic() - started, 1)
    result["script_errors"] = output.count("SCRIPT ERROR")
    print(f"done {name} {result['outcome']} wall={result['wall_s']}s script_errors={result['script_errors']}", flush=True)
    return result


# name, branch, seed, rebirth, die_in
JOURNEYS = [("watch", "U", 1, "watch", ""), ("retry_skip", "D", 2, "skip", "08c"), ("quit_continue", "U", 3, "quit", "")]


def journey(godot: str, out_dir: Path, name: str, branch: str, seed: int, rebirth: str, die_in: str, pictures: str) -> list[dict]:
    """One whole way through the menus; a quit run is two processes on the same private folder."""
    results = []
    with tempfile.TemporaryDirectory(prefix="ash_garden_journey_", ignore_cleanup_errors=True) as user_root:
        for step in range(2 if rebirth == "quit" else 1):
            label = f"journey_{name}_{branch}_seed{seed}" + ("_reopened" if step else "")
            out = out_dir / f"{label}.json"
            out.unlink(missing_ok=True)
            args = [godot, "--fixed-fps", "60", "--path", str(ROOT), "--script", "res://tests/tools/garden_bot/journey_bot.gd",
                    "--", f"branch={branch}", f"seed={seed}", f"n1={seed % 2}", f"out={out.as_posix()}",
                    f"scratch={Path(user_root).as_posix()}", f"rebirth={'watch' if step else rebirth}",
                    f"die_in={die_in}", f"continue={step}"]
            if pictures:
                args.append(f"pictures={(Path(pictures) / name).as_posix()}")
            else:
                args.insert(1, "--headless")
            started = time.monotonic()
            proc = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8",
                                    errors="replace", env=_isolated_env(user_root), start_new_session=os.name != "nt")
            try:
                output, _ = proc.communicate(timeout=TIMEOUT_S * (3 if pictures else 1))  # windowed renders every frame
            except subprocess.TimeoutExpired:
                _kill_tree(proc)
                output, _ = proc.communicate()
                output += "\nFAIL timed out\n"
            (out_dir / f"{label}.log").write_text(output, encoding="utf-8")
            result = json.loads(out.read_text(encoding="utf-8")) if out.exists() else {"outcome": "NO RESULT"}
            result.update(name=label, wall_s=round(time.monotonic() - started, 1),
                          script_errors=output.count("SCRIPT ERROR"), errors=output.count("\nERROR:"))
            save = result.get("garden_save", {})
            print(f"done {label} {result['outcome']} sim={result.get('sim_s')} deaths={result.get('deaths')} "
                  f"damage={result.get('damage_total')} falls={result.get('falls')} veyr_same={result.get('veyr_same')} "
                  f"script_errors={result['script_errors']} errors={result['errors']} wall={result['wall_s']}s "
                  f"failures={result.get('journey_failures')} save={save} {result.get('problem', '')}", flush=True)
            results.append(result)
    return results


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
    parser.add_argument("--weapons", nargs="+", choices=["katana", "gauntlets", "bow", "chain_whip"], default=["katana"])
    parser.add_argument("--no-soul", action="store_true", help="never press absorb")
    parser.add_argument("--reach", type=float, default=0.0, help="metres the bot stands at, instead of the weapon's")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--out", default=str(ROOT / ".agent-work" / "garden_bot"))
    parser.add_argument("--pictures", default="")
    parser.add_argument("--journey", action="store_true", help="the whole way through the menus (journey_bot.gd)")
    parser.add_argument("--only", nargs="+", default=[], help="journey names to run")
    options = parser.parse_args()
    out_dir = Path(options.out).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    godot = os.environ.get("GODOT_BIN", DEFAULT_GODOT)
    if options.journey:
        chosen = [j for j in JOURNEYS if not options.only or j[0] in options.only]
        with ThreadPoolExecutor(max_workers=max(options.jobs, 1)) as pool:
            done = [r for rs in pool.map(lambda j: journey(godot, out_dir, *j, options.pictures), chosen) for r in rs]
        good = {"VICTORY", "QUIT", "CONTINUED"}
        return 0 if all(r["outcome"] in good and not r["script_errors"] and r.get("journey_failures") == []
                        and r.get("veyr_same") for r in done) else 1
    jobs = [(w, p, b, s, s % 2 if options.n1 is None else options.n1)
            for w in options.weapons for p in options.profiles for b in options.branches for s in options.seeds]
    with ThreadPoolExecutor(max_workers=max(options.jobs, 1)) as pool:
        results = list(pool.map(lambda j: play(godot, out_dir, j[1], j[2], j[3], j[4], options.pictures,
                                               j[0], 0 if options.no_soul else 1, options.reach), jobs))
    table(results)
    return 0 if all(r["outcome"] == "VICTORY" and r["script_errors"] == 0 for r in results) else 1


if __name__ == "__main__":
    sys.exit(main())

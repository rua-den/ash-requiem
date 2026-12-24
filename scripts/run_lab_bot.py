"""Play the scored Combat Lab with a bot in several attack habits and summarise Style and rewards.

THE NUMBERS ARE BOT NUMBERS, NOT HUMAN PLAY (driver: tests/tools/lab_bot/lab_bot.gd).

Usage:
    python3 scripts/run_lab_bot.py                  # katana + gauntlets, 3 seeds, then other weapons if time is left
    python3 scripts/run_lab_bot.py --smoke          # one run, to check the tool
    python3 scripts/run_lab_bot.py --weapons katana --habits varied,repeat --seeds 1,2,3,4,5 --budget 0

Endless (BOT NUMBERS too), separate from the scored run and its table:
    python3 scripts/run_lab_bot.py --endless                      # katana, gauntlets, bow x seeds 1,2,3 x variety on/off
    python3 scripts/run_lab_bot.py --endless --weapons bow --seeds 1 --variety on --limit 300 --jobs 4
    python3 scripts/run_lab_bot.py --endless --character kagari   # another fighter (default ronin, Kane)
    python3 scripts/run_lab_bot.py --endless --start-wave 12      # begins at wave 12, fresh; not a natural run
    python3 scripts/run_lab_bot.py --endless --start-wave 17 --zoom 5   # camera held at the closest zoom
    python3 scripts/run_lab_bot.py --escape                       # can Kane / Kagari leave the lancer's and burster's
                                                                  # strike, by reaction delay (tests/tools/lab_bot/escape_probe.gd)
Tables across several --endless output folders: python3 tests/tools/lab_bot/endless_report.py <folder>...
Each run plays at normal health until the bot dies or --limit seconds of simulation pass. It writes
<out>/endless-table.txt and endless-summary.json (default --out .agent-work/lab-bot-endless/) and exits 1 on the same
failures as the scored mode. --jobs may go up to 4 here.

Weapon sets are joined with "+" (katana+gauntlets carries two and lets the varied habit switch).
At most 2 runs at once. Every run gets a private HOME / APPDATA / XDG_DATA_HOME and scratch folder, so no save,
record, setting or playtest log of the player is read or written. Results go to --out (default .agent-work/lab-bot/).
The engine is $GODOT_BIN, else `godot` on PATH.

Exit code: 0 every run finished cleanly, 1 a run failed, logged a script error or broke isolation, 2 bad usage.
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import statistics
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = "res://tests/tools/lab_bot/lab_bot.gd"
ESCAPE_SCRIPT = "res://tests/tools/lab_bot/escape_probe.gd"
PROTECTED = ("input_settings.cfg", "character.cfg", "loadout.cfg", "skills.cfg", "records.cfg")
HABITS = ("varied", "normal", "repeat", "repeat_heavy")
MAX_PARALLEL = 2
RUN_TIMEOUT_S = 600


def real_config_state() -> dict[str, tuple[int, int] | None]:
    """Size and mtime of the player's real config files and repo playtest logs, to prove nothing touched them."""
    if os.name == "nt":
        base = Path(os.environ.get("APPDATA", "")) / "Godot" / "app_userdata" / "ASH REQUIEM"
    else:
        data = os.environ.get("XDG_DATA_HOME") or str(Path.home() / ".local" / "share")
        base = Path(data) / "godot" / "app_userdata" / "ASH REQUIEM"
    paths = [base / name for name in PROTECTED]
    paths += sorted((ROOT / "docs" / "playtests").glob("*"))
    return {str(p): ((p.stat().st_size, p.stat().st_mtime_ns) if p.exists() else None) for p in paths}


def start(job: tuple[str, str, int], godot: str, out: Path, tmp: Path, extra: tuple[str, ...] = (),
          script: str = SCRIPT) -> dict:
    weapons, habit, seed = job
    name = f"{weapons}_{habit}_{seed}"
    if extra:
        name += "_" + "_".join(a.partition("=")[2] for a in extra if a.startswith("variety="))
    user = tmp / name
    scratch = user / "scratch"
    scratch.mkdir(parents=True)
    env = dict(os.environ)
    env["APPDATA"] = env["XDG_DATA_HOME"] = env["HOME"] = str(user)
    result = out / "runs" / f"{name}.json"
    result.unlink(missing_ok=True)
    log = out / "logs" / f"{name}.log"
    handle = log.open("w", encoding="utf-8")
    cmd = [godot, "--headless", "--fixed-fps", "60", "--path", str(ROOT), "--script", script, "--",
           f"weapons={weapons.replace('+', ',')}", f"habit={habit}", f"seed={seed}", f"out={result}", f"scratch={scratch}", *extra]
    proc = subprocess.Popen(cmd, stdout=handle, stderr=subprocess.STDOUT, cwd=scratch, env=env)
    return {"name": name, "proc": proc, "handle": handle, "log": log, "result": result, "user": user,
            "started": time.monotonic()}


def finish(run: dict) -> tuple[dict | None, list[str]]:
    """The run's result and what went wrong with it."""
    code = run["proc"].wait()
    run["handle"].close()
    text = run["log"].read_text(encoding="utf-8", errors="replace")
    # Lines after LAB_BOT_DONE are the engine's shutdown report (leaks): counted, not failing.
    body, done, tail = text.partition("LAB_BOT_DONE")
    bad = [line for line in body.splitlines() if "SCRIPT ERROR" in line or line.startswith(("ERROR", "LAB_BOT ERROR"))]
    bad += [line for line in tail.splitlines() if "SCRIPT ERROR" in line]
    problems = [f"{run['name']}: {line[:200]}" for line in bad[:5]]
    if code != 0 or not done or not run["result"].exists():
        problems.append(f"{run['name']}: exit={code} done={bool(done)}")
        return None, problems
    row = json.loads(run["result"].read_text(encoding="utf-8"))
    row["exit_code"] = code
    row["script_errors"] = len(bad)
    row["shutdown_error_lines"] = sum(line.startswith("ERROR") for line in tail.splitlines())
    iso = row["isolation"]
    inside = Path(iso["user_data_dir"]).resolve().is_relative_to(run["user"].resolve())
    if not inside or iso["blocked_real_writes"] or iso["real_skills_exists"] or iso["real_records_exists"] or iso["repo_log"]:
        problems.append(f"{run['name']}: isolation broken {iso}")
    run["result"].write_text(json.dumps(row, indent=1), encoding="utf-8")
    return row, problems


def spread(values: list[float], digits: int = 0) -> str:
    if not values:
        return "-"
    mid = f"{statistics.median(values):.{digits}f}"
    return mid if len(values) == 1 else f"{mid} ({min(values):.{digits}f}-{max(values):.{digits}f})"


def table(rows: list[dict]) -> str:
    groups: dict[tuple[str, str], list[dict]] = {}
    for row in rows:
        groups.setdefault(("+".join(row["weapons"]), row["habit"]), []).append(row)
    lines = ["BOT NUMBERS, NOT HUMAN PLAY. Median (min-max) over the seeds.", "",
             "| weapons | habit | n | win | sim s | waves s | hits taken | gained/min | % time S+SS | peak | final "
             "| no-hit-penalty: % S+SS | Cinders | Mastery E/V/P | % looped |",
             "|" + "---|" * 15]
    for (weapons, habit), group in sorted(groups.items(), key=lambda g: (g[0][0], HABITS.index(g[0][1]))):
        high = [100 * (r["rank_share"]["S"] + r["rank_share"]["SS"]) for r in group]
        free = [100 * (r["hitless"]["rank_share"]["S"] + r["hitless"]["rank_share"]["SS"]) for r in group]
        waves = "/".join(f"{statistics.median(r['wave_s'][i] for r in group if len(r['wave_s']) > i):.0f}"
                         for i in range(max(len(r["wave_s"]) for r in group)))
        mastery = "/".join(f"{statistics.median(r['mastery'].get(k, {}).get('xp', 0) for r in group):.0f}"
                           for k in ("edge", "vigil", "pyre"))
        lines.append("| " + " | ".join([
            weapons, habit, str(len(group)), f"{sum(r['outcome'] == 'VICTORY' for r in group)}/{len(group)}",
            spread([r["sim_s"] for r in group]), waves, spread([r["hits_taken"] for r in group]),
            spread([r["gained_per_min"] for r in group]), spread(high),
            " ".join(r["peak_rank"] for r in group), " ".join(r["final_rank"] for r in group), spread(free),
            spread([r["cinders"] for r in group]), mastery,
            spread([100 * r["looped_events"] / max(r["scoring_events"], 1) for r in group], 1)]) + " |")
    lines += ["", "Varied / best single button, gained per minute (hit penalties are never part of 'gained'):", ""]
    for weapons in sorted({w for w, _ in groups}):
        medians = {h: statistics.median(r["gained_per_min"] for r in g) for (w, h), g in groups.items() if w == weapons}
        single = [medians[h] for h in ("repeat", "repeat_heavy") if h in medians]
        if "varied" in medians and single:
            lines.append(f"- {weapons}: {medians['varied'] / max(single):.2f} (normal / best single: "
                         f"{medians.get('normal', 0) / max(single):.2f})")
    return "\n".join(lines)


def endless_table(rows: list[dict]) -> str:
    groups: dict[tuple[str, bool], list[dict]] = {}
    for row in rows:
        groups.setdefault(("+".join(row["weapons"]), row["variety"]), []).append(row)
    lines = ["BOT NUMBERS, NOT HUMAN PLAY. Endless at normal health; one value per seed, in seed order.", "",
             "| weapons | variety | wave reached | time alive s | died | kills | damage by attack (sum) | bursters killed / "
             "self-burst | lancer cues (beyond Issen range) | stalls |", "|" + "---|" * 10]
    for (weapons, variety), group in sorted(groups.items()):
        group.sort(key=lambda r: r["seed"])
        damage: dict[str, float] = {}
        for row in group:
            for attack, value in row["damage_by_attack"].items():
                damage[attack] = damage.get(attack, 0.0) + value["damage"]
        lines.append("| " + " | ".join([
            weapons, "on" if variety else "off", " ".join(str(r["wave_reached"]) for r in group),
            " ".join(f"{r['sim_s']:.0f}" for r in group), f"{sum(r['outcome'] == 'DIED' for r in group)}/{len(group)}",
            " ".join(str(r["kills"]) for r in group),
            ", ".join(f"{k} {v:.0f}" for k, v in sorted(damage.items(), key=lambda kv: -kv[1])),
            f"{sum(r['deaths'].get('burster', 0) for r in group)} / {sum(r['deaths'].get('burster_self_burst', 0) for r in group)}",
            f"{sum(r['lancer_cues']['total'] for r in group)} ({sum(r['lancer_cues']['beyond_issen_range'] for r in group)})",
            str(sum(len(r["stalls"]) for r in group))]) + " |")
    lines += ["", "Damage taken per wave (seconds the wave lasted), '*' = the wave the run ended in:", ""]
    for (weapons, variety), group in sorted(groups.items()):
        for r in group:
            cells = [f"{w['wave']}:{w['damage']:.0f}({w['seconds']:.0f}s)" for w in r["waves"]]
            if cells:
                cells[-1] += "*"
            lines.append(f"- {weapons} {'on' if variety else 'off'} seed {r['seed']}: " + " ".join(cells))
    return "\n".join(lines)


def assassin_line(rows: list[dict]) -> str:
    """How many assassin wind-ups started, and struck, with the assassin's chest off the screen."""
    attacks = [a for r in rows for a in r.get("assassin_attacks", [])]
    struck = [a for a in attacks if "strike_on" in a]
    return (f"Assassin wind-ups: {len(attacks)}, off screen at the start {sum(not a['start_on'] for a in attacks)}; "
            f"strikes: {len(struck)}, off screen at the strike {sum(not a['strike_on'] for a in struck)}")


def run_endless(args: argparse.Namespace, godot: str) -> int:
    weapons = [w for w in args.weapons.split(",") if w] if args.weapons else ["katana", "gauntlets", "bow"]
    switches = ["on", "off"] if args.variety == "both" else [args.variety]
    queue = [((w, "varied", int(s)), ("mode=endless", f"variety={v}", f"limit_s={args.limit}",
                                      f"character={args.character}", f"start_wave={args.start_wave}",
                                      f"zoom={args.zoom}"))
             for s in args.seeds.split(",") for w in weapons for v in switches]
    out = Path(args.out or ROOT / ".agent-work" / "lab-bot-endless").resolve()
    rows, problems = run_jobs(queue, godot, out, args.jobs)
    text = endless_table(rows) + "\n\n" + assassin_line(rows) if rows else "no runs"
    (out / "endless-summary.json").write_text(json.dumps({"source": "BOT, not human play", "problems": problems, "runs": rows}, indent=1), encoding="utf-8")
    (out / "endless-table.txt").write_text(text + "\n", encoding="utf-8")
    print("\n" + text)
    print(f"\nruns={len(rows)} problems={len(problems)} out={out}")
    for line in problems[:20]:
        print("  ", line)
    return 1 if problems else 0


def run_escape(args: argparse.Namespace, godot: str) -> int:
    out = Path(args.out or ROOT / ".agent-work" / "lab-bot-escape").resolve()
    queue = [((c, "escape", 1), (f"character={c}",)) for c in ("ronin", "kagari")]
    rows, problems = run_jobs(queue, godot, out, args.jobs, ESCAPE_SCRIPT)
    lines = ["BOT NUMBERS, NOT HUMAN PLAY. Delay after the windup starts: . escaped, X hit.", ""]
    for row in sorted(rows, key=lambda r: r["character"], reverse=True):
        lines.append(f"{row['character']}, delays ms {row['delays_ms']}")
        for case in row["cases"]:
            lines.append(f"  {case['enemy']:8} {case['answer']:6} {''.join('X' if hit else '.' for hit in case['hit'])}")
    text = "\n".join(lines)
    (out / "escape-table.txt").write_text(text + "\n", encoding="utf-8")
    print(text)
    for line in problems[:20]:
        print("  ", line)
    return 1 if problems else 0


def run_jobs(queue: list, godot: str, out: Path, jobs: int, script: str = SCRIPT) -> tuple[list[dict], list[str]]:
    for folder in ("runs", "logs"):
        (out / folder).mkdir(parents=True, exist_ok=True)
    before = real_config_state()
    running: list[dict] = []
    rows: list[dict] = []
    problems: list[str] = []
    with tempfile.TemporaryDirectory(prefix="ash_lab_bot_", ignore_cleanup_errors=True) as tmp:
        try:
            while queue or running:
                while queue and len(running) < jobs:
                    job, extra = queue.pop(0)
                    running.append(start(job, godot, out, Path(tmp), extra, script))
                for run in list(running):
                    if run["proc"].poll() is None:
                        if time.monotonic() - run["started"] < RUN_TIMEOUT_S:
                            continue
                        run["proc"].kill()
                    running.remove(run)
                    row, bad = finish(run)
                    problems += bad
                    if row:
                        rows.append(row)
                        if "wave_reached" in row:
                            print(f"{run['name']}: {row['outcome']} wave={row['wave_reached']} sim={row['sim_s']}s", flush=True)
                time.sleep(0.5)
        finally:
            for run in running:
                if run["proc"].poll() is None:
                    run["proc"].kill()
    if before != real_config_state():
        problems.append("a real user config or docs/playtests changed during the run")
    return rows, problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--weapons", help="weapon sets always run (default katana,gauntlets; --endless adds bow)")
    parser.add_argument("--endless", action="store_true", help="Endless runs instead of the scored Combat Lab")
    parser.add_argument("--variety", choices=("on", "off", "both"), default="both", help="--endless: newer enemy kinds")
    parser.add_argument("--character", default="ronin", help="--endless: fighter id (ronin, kagari)")
    parser.add_argument("--start-wave", type=int, default=1, help="--endless: first wave played (1 = a natural run)")
    parser.add_argument("--zoom", type=float, default=0.0, help="--endless: camera ortho size held, 5-24 (0 = default)")
    parser.add_argument("--escape", action="store_true", help="the escape-by-reaction-delay probe")
    parser.add_argument("--limit", type=float, default=600.0, help="--endless: simulated seconds per run at most")
    parser.add_argument("--extra", default="katana+gauntlets:varied,twin_blades,chain_whip,bow",
                        help="sets run while --budget lasts; set[:habit]")
    parser.add_argument("--habits", default=",".join(HABITS))
    parser.add_argument("--seeds", default="1,2,3")
    parser.add_argument("--budget", type=float, default=600.0, help="no extra run starts after this many wall seconds")
    parser.add_argument("--jobs", type=int, default=MAX_PARALLEL)
    parser.add_argument("--out", help="default .agent-work/lab-bot/")
    parser.add_argument("--smoke", action="store_true", help="one katana varied run")
    args = parser.parse_args()
    godot = os.environ.get("GODOT_BIN") or shutil.which("godot")
    if args.escape:
        if not godot or not 1 <= args.jobs <= 4:
            print("ERROR: need godot and --jobs 1..4", file=sys.stderr)
            return 2
        return run_escape(args, godot)
    if args.endless:
        if not godot or not 1 <= args.jobs <= 4:
            print("ERROR: need godot and --jobs 1..4", file=sys.stderr)
            return 2
        return run_endless(args, godot)
    args.weapons = args.weapons or "katana,gauntlets"
    habits = args.habits.split(",")
    seeds = [int(s) for s in args.seeds.split(",")]
    if not godot or not 1 <= args.jobs <= MAX_PARALLEL or any(h not in HABITS for h in habits):
        print(f"ERROR: need godot, --jobs 1..{MAX_PARALLEL} and habits from {HABITS}", file=sys.stderr)
        return 2
    main_jobs = [(w, h, s) for s in seeds for w in args.weapons.split(",") if w for h in habits]
    extra_jobs = []
    for item in [e for e in args.extra.split(",") if e]:
        weapons, _, only = item.partition(":")
        extra_jobs += [(weapons, h, s) for s in seeds for h in habits if not only or h == only]
    if args.smoke:
        main_jobs, extra_jobs = [("katana", "varied", 1)], []
    if args.budget <= 0:
        extra_jobs = []
    out = Path(args.out or ROOT / ".agent-work" / "lab-bot").resolve()
    for folder in ("runs", "logs"):
        (out / folder).mkdir(parents=True, exist_ok=True)
    before = real_config_state()
    queue = [(job, False) for job in main_jobs] + [(job, True) for job in extra_jobs]
    running: list[dict] = []
    rows: list[dict] = []
    problems: list[str] = []
    skipped: list[str] = []
    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="ash_lab_bot_", ignore_cleanup_errors=True) as tmp:
        try:
            while queue or running:
                while queue and len(running) < args.jobs:
                    job, extra = queue.pop(0)
                    if extra and time.monotonic() - started > args.budget:
                        skipped.append("_".join(map(str, job)))
                        continue
                    running.append(start(job, godot, out, Path(tmp)))
                for run in list(running):
                    if run["proc"].poll() is None:
                        if time.monotonic() - run["started"] < RUN_TIMEOUT_S:
                            continue
                        run["proc"].kill()
                    running.remove(run)
                    row, bad = finish(run)
                    problems += bad
                    if row:
                        rows.append(row)
                        print(f"{run['name']}: {row['outcome']} sim={row['sim_s']}s gained/min={row['gained_per_min']}", flush=True)
                time.sleep(0.5)
        finally:
            for run in running:
                if run["proc"].poll() is None:
                    run["proc"].kill()
    if before != real_config_state():
        problems.append("a real user config or docs/playtests changed during the run")
    wall = time.monotonic() - started
    rows.sort(key=lambda r: ("+".join(r["weapons"]), r["habit"], r["seed"]))
    (out / "summary.json").write_text(json.dumps({"source": "BOT, not human play", "wall_s": round(wall, 1),
                                                  "problems": problems, "skipped": skipped, "runs": rows}, indent=1), encoding="utf-8")
    text = table(rows) if rows else "no runs"
    (out / "table.txt").write_text(text + "\n", encoding="utf-8")
    print("\n" + text)
    print(f"\nruns={len(rows)} skipped={len(skipped)} wall={wall:.0f}s problems={len(problems)} out={out}")
    for line in problems[:20]:
        print("  ", line)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())

"""Skill tree progression curve: how many runs does the tree take at the income a run really banks?

Usage:
    python scripts/progression_curve.py                  # 8 lab + 4 endless (wave 8 and 14) seeds per bot, about 5 minutes
    python scripts/progression_curve.py --quick          # 3 lab + 2 endless (wave 8) seeds per bot, about 1 minute
    python scripts/progression_curve.py --reuse          # re-simulate and re-print from the last raw samples, run no arena
    python scripts/progression_curve.py --bots baseline --lab-seeds 4 --endless-seeds 0 --runs 300

Phase 1 runs tests/tools/balance/progression_curve.gd once per (scenario, bot, seed) in child `godot --headless --fixed-fps 60`
processes on the real arena (Combat Lab encounter, and endless to a wave cap) and records what the run banked. Phase 2 runs the
same script once more (`phase=sim`) to spend those samples on the real SkillTree / SkillProfile over many runs. Same seeds give
the same numbers. Raw lines land in .agent-work/progression/ (samples.jsonl, curves.jsonl), the tables in summary.md.
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT_BIN", "D:/stu/gd/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe")
SCRIPT = "res://tests/tools/balance/progression_curve.gd"
OUT = ROOT / ".agent-work" / "progression"
BOTS = ["baseline", "guard"]
TIMEOUT_S = 900
STYLES = ["edge", "vigil", "pyre"]


def godot(args: list[str]) -> str:
    cmd = [GODOT, "--headless", "--fixed-fps", "60", "--path", str(ROOT), "--script", SCRIPT, "--", *args]
    proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=TIMEOUT_S)
    return proc.stdout + proc.stderr


def run_sample(job: dict) -> dict | None:
    out = godot(["phase=sample", f"scenario={job['scenario']}", f"seed={job['seed']}", f"bot={job['bot']}", f"waves={job['waves']}"])
    for line in out.splitlines():
        if line.startswith("PROGRESSION_SAMPLE "):
            return json.loads(line[len("PROGRESSION_SAMPLE "):])
    print(f"NO RESULT {job}\n{out[-800:]}", file=sys.stderr)
    return None


def run_sim(samples: Path, runs: int, shown: int, flat: int) -> list[dict]:
    out = godot(["phase=sim", f"samples={samples.as_posix()}", f"runs={runs}", f"shown={shown}", f"flat={flat}"])
    curves = [json.loads(line[len("PROGRESSION_CURVE "):]) for line in out.splitlines() if line.startswith("PROGRESSION_CURVE ")]
    if not curves:
        print(out[-1200:], file=sys.stderr)
    return curves


def run_label(value: int, runs: int) -> str:
    return f">{runs}" if value < 0 else str(value)


def income_table(curves: list[dict]) -> str:
    lines = ["| source | runs | wins | base soul value | Cinders mean | min / median / max | Edge xp | Vigil xp | Pyre xp |",
             "|---|---|---|---|---|---|---|---|---|"]
    for c in curves:
        i = c["income"]
        x = i["xp_mean"]
        lines.append(f"| {c['group']} | {i['samples']} | {i['wins']} | {i['base_mean']:.1f} | {i['cinders_mean']:.1f} | "
                     f"{i['cinders_min']} / {i['cinders_median']} / {i['cinders_max']} | {x['edge']:.1f} | {x['vigil']:.1f} | {x['pyre']:.1f} |")
    return "\n".join(lines)


def milestone_table(curves: list[dict], runs: int) -> str:
    lines = ["| source | strategy | first node | first fork (T2) | first T4 | Edge done | Vigil done | Pyre done | full tree | full tree, no Mastery gate | "
             "runs idle on Mastery | Mastery rank 3 (E/V/P) |",
             "|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for c in curves:
        for s in c["strategies"]:
            m, u = s["milestones"], s["milestones_ungated"]
            done = m["branch_done"]
            r3 = "/".join(run_label(m["mastery_rank"][k][2], runs) for k in STYLES)
            lines.append(f"| {c['group']} | {s['strategy']} | {run_label(m['first_node'], runs)} | {run_label(m['first_fork'], runs)} | "
                         f"{run_label(m['first_tier4'], runs)} | {run_label(done['edge'], runs)} | {run_label(done['vigil'], runs)} | "
                         f"{run_label(done['pyre'], runs)} | {run_label(m['full_tree'], runs)} | {run_label(u['full_tree'], runs)} | "
                         f"{s['stalled_runs']} | {r3} |")
    return "\n".join(lines)


def curve_table(curve: dict, strategy: str) -> str:
    strat = next(s for s in curve["strategies"] if s["strategy"] == strategy)
    lines = [f"| run | banked | balance | nodes | Edge / Vigil / Pyre owned | Mastery rank E/V/P | Mastery xp E/V/P | stalled on Mastery | bought |",
             "|---|---|---|---|---|---|---|---|---|"]
    for r in strat["rows"]:
        owned = "/".join(str(r["owned_by_style"][k]) for k in STYLES)
        ranks = "/".join(str(r["ranks"][k]) for k in STYLES)
        xp = "/".join(str(r["xp"].get(k, 0)) for k in STYLES)
        lines.append(f"| {r['run']} | {r['banked']} | {r['balance']} | {r['nodes']} | {owned} | {ranks} | {xp} | {'yes' if r['stalled'] else ''} | "
                     f"{', '.join(r['bought'])} |")
    return "\n".join(lines)


def tree_table(tree: dict) -> str:
    lines = [f"Tree: {tree['nodes']} nodes, {tree['total_cost']} Cinders in total; buyable now: {tree['buyable']} nodes, {tree['buyable_cost']} Cinders. "
             f"Mastery xp thresholds {tree['thresholds']}."]
    for style, info in tree["styles"].items():
        lines.append(f"- {style}: {info['nodes']} buyable nodes, {info['cost']} Cinders")
    if tree["not_buyable"]:
        lines.append(f"- not buyable (pending data): {', '.join(tree['not_buyable'])}")
    return "\n".join(lines)


def render(curves: list[dict], runs: int, curve_group: str) -> str:
    parts = ["## Per-run income (measured, real arena)\n", income_table(curves), "\n## Tree\n", tree_table(curves[0]["tree"]),
             f"\n## Milestones (run number after which the thing is owned; `>{runs}` = not reached in {runs} runs)\n", milestone_table(curves, runs)]
    for c in curves:
        if c["group"] == curve_group or curve_group == "all":
            for strategy in ("cheapest",):
                parts.append(f"\n## First 30 runs: {c['group']}, strategy {strategy}\n")
                parts.append(curve_table(c, strategy))
    return "\n".join(parts)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--quick", action="store_true")
    ap.add_argument("--reuse", action="store_true", help="re-simulate from the last samples.jsonl, run no arena")
    ap.add_argument("--bots", nargs="*", default=BOTS)
    ap.add_argument("--lab-seeds", type=int, default=8)
    ap.add_argument("--endless-seeds", type=int, default=4)
    ap.add_argument("--waves", type=int, nargs="*", default=[8, 14], help="endless wave caps (the bot then 'dies': a loss, banked at 50%%)")
    ap.add_argument("--runs", type=int, default=400, help="longest simulated career")
    ap.add_argument("--shown", type=int, default=30)
    ap.add_argument("--flat", type=int, default=45, help="control: the plan's flat Cinders per run (0 = off)")
    ap.add_argument("--curve", default="lab/baseline", help="group whose first-30-run table is printed (or 'all')")
    ap.add_argument("--jobs", type=int, default=4)
    args = ap.parse_args()
    if args.quick:
        args.lab_seeds, args.endless_seeds, args.waves = 3, 2, [8]
    OUT.mkdir(parents=True, exist_ok=True)
    samples_path = OUT / "samples.jsonl"
    if not args.reuse:
        jobs = [{"scenario": "lab", "seed": s, "bot": b, "waves": 0} for b in args.bots for s in range(1, args.lab_seeds + 1)]
        jobs += [{"scenario": "endless", "seed": s, "bot": b, "waves": w} for w in args.waves for b in args.bots for s in range(1, args.endless_seeds + 1)]
        print(f"{len(jobs)} arena runs, {args.jobs} at a time", flush=True)
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            results = list(pool.map(run_sample, jobs))
        rows = [r for r in results if r]
        if len(rows) != len(jobs):
            print(f"WARNING: {len(jobs) - len(rows)} runs produced no result", file=sys.stderr)
        rows.sort(key=lambda r: (r["scenario"], r["waves"], r["bot"], r["seed"]))
        samples_path.write_text("\n".join(json.dumps(r, sort_keys=True) for r in rows) + "\n", encoding="utf-8")
    curves = run_sim(samples_path, args.runs, args.shown, args.flat)
    if not curves:
        return 1
    (OUT / "curves.jsonl").write_text("\n".join(json.dumps(c, sort_keys=True) for c in curves) + "\n", encoding="utf-8")
    text = render(curves, args.runs, args.curve)
    (OUT / "summary.md").write_text(text, encoding="utf-8")
    print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())

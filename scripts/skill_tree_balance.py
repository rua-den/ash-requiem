"""Skill tree balance matrix: runs tests/tools/balance/skill_tree_balance.gd in child Godot processes and prints the ratios vs EMPTY.

Usage:
    python scripts/skill_tree_balance.py                       # full matrix (profiles x weapons x scenarios x variants)
    python scripts/skill_tree_balance.py --quick               # katana only, 3 variants
    python scripts/skill_tree_balance.py --weapons katana gauntlets --profiles EMPTY MAX_A --variants 6
    python scripts/skill_tree_balance.py --reuse               # re-print the table from the last raw results, run nothing

Each child is `godot --headless --fixed-fps 60` with scripted input and a fixed seed, so a given (profile, weapon, scenario,
variant) always yields the same numbers. Raw lines land in .agent-work/balance/results.jsonl, the table in summary.md.
"""
from __future__ import annotations

import argparse
import json
import math
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT_BIN", "D:/stu/gd/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe")
SCRIPT = "res://tests/tools/balance/skill_tree_balance.gd"
OUT = ROOT / ".agent-work" / "balance"
PROFILES = ["EMPTY", "MID", "MID4", "MAX_A", "MAX_B"]
DEFAULT_PROFILES = ["EMPTY", "MID", "MAX_A", "MAX_B"]
FIGHTS = ["dummy", "passive10", "grunts10", "elite6"]
WEAPONS = ["katana", "twin_blades", "gauntlets", "chain_whip", "bow"]
## Fights are chaotic (one tick of difference reorders the brawl), so the full-AI scenarios get more variants.
VARIANTS = {"dummy": 3, "passive10": 6, "grunts10": 8, "elite6": 8, "windows": 1}
TIMEOUT_S = 600


def run_one(job: dict) -> dict | None:
    args = [GODOT, "--headless", "--fixed-fps", "60", "--path", str(ROOT), "--script", SCRIPT, "--",
            f"profile={job['profile']}", f"weapon={job['weapon']}", f"scenario={job['scenario']}", f"variant={job['variant']}"]
    try:
        proc = subprocess.run(args, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=TIMEOUT_S)
    except subprocess.TimeoutExpired:
        print(f"TIMEOUT {job}", file=sys.stderr)
        return None
    for line in (proc.stdout + proc.stderr).splitlines():
        if line.startswith("BALANCE_RESULT "):
            return json.loads(line[len("BALANCE_RESULT "):])
    print(f"NO RESULT {job}\n{proc.stdout[-600:]}", file=sys.stderr)
    return None


def mean(values: list[float]) -> float:
    return sum(values) / len(values) if values else float("nan")


def median(values: list[float]) -> float:
    ordered = sorted(values)
    mid = len(ordered) // 2
    return ordered[mid] if len(ordered) % 2 else (ordered[mid - 1] + ordered[mid]) / 2.0


def ticks_effective(row: dict) -> float:
    """Ticks to kill everything; a run that died or timed out is scaled by its kill count so it still ranks fairly."""
    if row["scenario"] == "dummy":
        return 1.0e6 / max(row["damage_dealt"], 1.0)  # ticks needed to deal 1000 damage at the measured rate
    if row["cleared"]:
        return float(row["ticks_to_clear"])
    return float(row["ticks_run"]) * row["enemies"] / max(row["kills"], 1)


def summarize(rows: list[dict], profile: str, weapon: str, scenario: str) -> dict | None:
    sel = [r for r in rows if r["profile"] == profile and r["weapon"] == weapon and r["scenario"] == scenario]
    if not sel:
        return None
    return {
        "n": len(sel),
        "ticks": median([ticks_effective(r) for r in sel]),  # median: one wedged enemy must not decide a profile
        "dmg_taken": mean([r["damage_taken"] for r in sel]),
        "hits_taken": mean([r["hits_taken"] for r in sel]),
        "hits_landed": mean([r["hits_landed"] for r in sel]),
        "dmg_dealt": mean([r["damage_dealt"] for r in sel]),
        "souls": mean([r["souls_absorbed"] for r in sel]),
        "heal": mean([r["heal_effective"] for r in sel]),
        "style": mean([r["style_peak"] for r in sel]),
        "combo": mean([r["combo_best"] for r in sel]),
        "deaths": sum(1 for r in sel if r["died"]),
        "hp_end": mean([r["hp_end"] / r["max_hp"] for r in sel]),
        "max_hp": mean([r["max_hp"] for r in sel]),
    }


def geomean(values: list[float]) -> float:
    values = [v for v in values if v > 0 and math.isfinite(v)]
    return math.exp(sum(math.log(v) for v in values) / len(values)) if values else float("nan")


def pct(x: float) -> str:
    return f"{(x - 1.0) * 100:+.0f}%" if math.isfinite(x) else "n/a"


def table(rows: list[dict], weapons: list[str]) -> str:
    lines: list[str] = []
    profiles = [p for p in PROFILES if any(r["profile"] == p for r in rows)]
    for scenario in FIGHTS:
        if not any(r["scenario"] == scenario for r in rows):
            continue
        lines.append(f"\n### {scenario}\n")
        lines.append("| profile | weapon | kill speed | dmg taken | hits landed | souls | heal | style peak | deaths | hp left |")
        lines.append("|---|---|---|---|---|---|---|---|---|---|")
        keys = ("speed", "dmg", "hits", "souls", "heal", "style")
        # Per weapon the ratio is shown; across weapons speed is a geometric mean (with its min..max) and every other column is
        # a ratio of sums (a handful of 20-damage hits would make a mean of tiny per-weapon ratios meaningless).
        agg: dict[str, dict[str, list[float]]] = {p: {k: [] for k in keys} for p in profiles}
        sums: dict[str, dict[str, list[float]]] = {p: {k: [0.0, 0.0] for k in keys} for p in profiles}
        for weapon in weapons:
            base = summarize(rows, "EMPTY", weapon, scenario)
            for profile in profiles:
                s = summarize(rows, profile, weapon, scenario)
                if s is None or base is None:
                    continue
                pairs = {"dmg": ("dmg_taken", "dmg_taken"), "hits": ("hits_landed", "hits_landed"), "souls": ("souls", "souls"),
                         "heal": ("heal", "heal"), "style": ("style", "style")}
                ratios = {"speed": base["ticks"] / s["ticks"]}
                agg[profile]["speed"].append(ratios["speed"])
                for key, (field, _) in pairs.items():
                    ratios[key] = s[field] / base[field] if base[field] > 0 else float("nan")
                    sums[profile][key][0] += s[field]
                    sums[profile][key][1] += base[field]
                lines.append(f"| {profile} | {weapon} | {s['ticks']:.0f} t ({pct(ratios['speed'])}) | {s['dmg_taken']:.0f} ({pct(ratios['dmg'])}) | "
                             f"{s['hits_landed']:.0f} ({pct(ratios['hits'])}) | {s['souls']:.1f} ({pct(ratios['souls'])}) | {s['heal']:.1f} ({pct(ratios['heal'])}) | "
                             f"{s['style']:.0f} ({pct(ratios['style'])}) | {s['deaths']}/{s['n']} | {s['hp_end'] * 100:.0f}% |")
        lines.append(f"\nAcross weapons vs EMPTY, {scenario}:\n")
        lines.append("| profile | kill speed | (min..max weapon) | dmg taken | hits landed | souls | heal | style peak |")
        lines.append("|---|---|---|---|---|---|---|---|")
        for profile in profiles:
            speeds = agg[profile]["speed"]
            def ratio(key: str) -> float:
                num, den = sums[profile][key]
                return num / den if den > 0 else float("nan")
            spread = f"{pct(min(speeds))}..{pct(max(speeds))}" if speeds else "n/a"
            lines.append(f"| {profile} | {pct(geomean(speeds))} | {spread} | {pct(ratio('dmg'))} | {pct(ratio('hits'))} | "
                         f"{pct(ratio('souls'))} | {pct(ratio('heal'))} | {pct(ratio('style'))} |")
    wins = [r for r in rows if r["scenario"] == "windows"]
    if wins:
        lines.append("\n### success windows (ticks of 0..34 that succeed) and defensive numbers\n")
        lines.append("| profile | weapon | perfect guard | guard | dodge | Issen | PG ticks | dodge i-frames | post-hit i-frames | max hp | Issen range | slow-mo s | chip | chain window | last stand |")
        lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
        for weapon in weapons:
            for profile in profiles:
                for r in wins:
                    if r["profile"] == profile and r["weapon"] == weapon:
                        lines.append(f"| {profile} | {weapon} | {r['perfect_guard_window']} | {r['guard_window']} | {r['dodge_window']} | {r['issen_window']} | "
                                     f"{r['perfect_guard_ticks']} | {r['dodge_invuln_ticks']} | {r['post_hit_invuln_ticks']} | {r['max_hp']:.0f} | "
                                     f"{r['issen_range_m']:.1f} | {r['issen_slowmo_seconds']:.2f} | {r['guard_chip']:.2f} | {r['chain_issen_window_ticks']} | {r['last_stand_heal']:.0f} |")
    return "\n".join(lines)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--weapons", nargs="*", default=WEAPONS)
    ap.add_argument("--profiles", nargs="*", default=DEFAULT_PROFILES)
    ap.add_argument("--scenarios", nargs="*", default=FIGHTS + ["windows"])
    ap.add_argument("--variants", type=int, default=0, help="override the per-scenario variant count")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--quick", action="store_true")
    ap.add_argument("--reuse", action="store_true")
    args = ap.parse_args()
    if args.quick:
        args.weapons, args.variants = ["katana"], 3
    OUT.mkdir(parents=True, exist_ok=True)
    raw = OUT / "results.jsonl"
    if args.reuse:
        rows = [json.loads(line) for line in raw.read_text(encoding="utf-8").splitlines() if line.strip()]
    else:
        jobs = []
        for scenario in args.scenarios:
            for weapon in args.weapons:
                for profile in args.profiles:
                    for variant in range(1 if scenario == "windows" else (args.variants or VARIANTS[scenario])):
                        jobs.append({"profile": profile, "weapon": weapon, "scenario": scenario, "variant": variant})
        print(f"{len(jobs)} runs, {args.jobs} at a time", flush=True)
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            results = list(pool.map(run_one, jobs))
        rows = [r for r in results if r]
        raw.write_text("\n".join(json.dumps(r, sort_keys=True) for r in rows) + "\n", encoding="utf-8")
        if len(rows) != len(jobs):
            print(f"WARNING: {len(jobs) - len(rows)} runs produced no result", file=sys.stderr)
    text = table(rows, args.weapons if not args.reuse else [w for w in WEAPONS if any(r["weapon"] == w for r in rows)])
    (OUT / "summary.md").write_text(text, encoding="utf-8")
    print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())

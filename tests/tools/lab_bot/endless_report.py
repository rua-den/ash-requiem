"""Paired tables over `run_lab_bot.py --endless` output folders. THE NUMBERS ARE BOT NUMBERS, NOT HUMAN PLAY.

    python3 tests/tools/lab_bot/endless_report.py <folder>...     # each folder holds runs/*.json

Runs are grouped by fighter and start wave (1 = a natural run; anything else began there, fresh, and is never mixed
with natural runs). Pairs share fighter, start wave, weapon and seed: newer kinds on against off, and Kagari against
Kane. A difference is worth a look only at 20% or more of the median AND in 8 of 10 pairs the same way.
"""
from __future__ import annotations

import json
import statistics
import sys
from pathlib import Path

WEAPONS = ("katana", "gauntlets", "bow")
## Attack id -> the enemy kind that throws it.
KINDS = ("burster", "lancer", "assassin", "caster", "elite", "grunt")
ACTS = (("1-6", 1, 6), ("7-11", 7, 11), ("12-16", 12, 16), ("17-21", 17, 21), ("22+", 22, 10_000))


def load(folders: list[str]) -> list[dict]:
    rows = []
    for folder in folders:
        for path in sorted(Path(folder, "runs").glob("*.json")):
            row = json.loads(path.read_text(encoding="utf-8"))
            row["weapon"] = "+".join(row["weapons"])
            rows.append(row)
    return rows


def kind_of(attack: str) -> str:
    return next((k for k in KINDS if attack.startswith(k)), attack)


def median(values: list[float]) -> str:
    return f"{statistics.median(values):g}" if values else "-"


def paired(a: list[dict], b: list[dict], field: str) -> str:
    """'median a / median b (median difference; pairs a>b, a<b, equal)' over shared (weapon, seed)."""
    other = {(r["weapon"], r["seed"]): r for r in b}
    pairs = [(r[field], other[(r["weapon"], r["seed"])][field]) for r in a if (r["weapon"], r["seed"]) in other]
    if not pairs:
        return "-"
    diff = statistics.median(x - y for x, y in pairs)
    base = statistics.median(y for _, y in pairs)
    up, down = sum(x > y for x, y in pairs), sum(x < y for x, y in pairs)
    share = f" {100 * diff / base:+.0f}%" if base else ""
    solid = abs(diff) >= 0.2 * base and max(up, down) >= 0.8 * len(pairs)
    return (f"{statistics.median(x for x, _ in pairs):g} / {base:g} ({diff:+g}{share}; {up}>, {down}<, "
            f"{len(pairs) - up - down}=){' *' if solid else ''}")


def header(*cells: str) -> list[str]:
    return ["| " + " | ".join(cells) + " |", "|" + "---|" * len(cells)]


def line(*cells: object) -> str:
    return "| " + " | ".join(str(c) for c in cells) + " |"


def report(rows: list[dict]) -> str:
    out = ["BOT NUMBERS, NOT HUMAN PLAY.",
           f"runs={len(rows)} script_errors={sum(r.get('script_errors', 0) for r in rows)} "
           f"time_limit={sum(r['outcome'] != 'DIED' for r in rows)} stalls={sum(len(r['stalls']) for r in rows)}"]
    groups: dict[tuple[str, int], list[dict]] = {}
    for row in rows:
        groups.setdefault((row.get("character", "ronin"), row.get("start_wave", 1)), []).append(row)
    for (who, start), group in sorted(groups.items()):
        pick = lambda weapon, variety: [r for r in group if r["weapon"] == weapon and r["variety"] == variety]
        out += ["", f"## {who}, start wave {start}: newer kinds on / off (* = passes the 20% and 8/10 rule)", ""]
        out += header("weapon", "n on/off", "wave reached", "time alive s", "time limit on/off")
        for weapon in WEAPONS:
            on, off = pick(weapon, True), pick(weapon, False)
            if on or off:
                out.append(line(weapon, f"{len(on)}/{len(off)}", paired(on, off, "wave_reached"), paired(on, off, "sim_s"),
                                "/".join(str(sum(r["outcome"] != "DIED" for r in g)) for g in (on, off))))
        out += ["", "Damage taken by enemy kind: share of all damage, and damage per body of that kind sent in.", ""]
        out += header("variety", "weapon", *KINDS)
        for variety in (True, False):
            for weapon in (*WEAPONS, "all"):
                some = [r for r in group if r["variety"] == variety and (weapon == "all" or r["weapon"] == weapon)]
                if not some:
                    continue
                total = sum(v["damage"] for r in some for v in r["damage_by_attack"].values())
                cells = []
                for kind in KINDS:
                    damage = sum(v["damage"] for r in some for a, v in r["damage_by_attack"].items() if kind_of(a) == kind)
                    bodies = sum(r["spawned"].get(kind, 0) for r in some)
                    cells.append(f"{100 * damage / max(total, 1):.0f}% · {damage / bodies:.1f}" if bodies else "-")
                out.append(line("on" if variety else "off", weapon, *cells))
        unknown = {kind_of(a) for r in group for a in r["damage_by_attack"]} - set(KINDS)
        if unknown:
            out.append(f"\nunmapped attacks: {sorted(unknown)}")
        out += ["", "Deaths by act (act of the wave the run ended in) and by the attack that killed:", ""]
        out += header("variety", "weapon", *[a[0] for a in ACTS], "no death", "killed by")
        for variety in (True, False):
            for weapon in WEAPONS:
                some = pick(weapon, variety)
                if not some:
                    continue
                dead = [r for r in some if r["outcome"] == "DIED"]
                killers: dict[str, int] = {}
                for r in dead:
                    killers[kind_of(r["killed_by"])] = killers.get(kind_of(r["killed_by"]), 0) + 1
                out.append(line("on" if variety else "off", weapon,
                                *[sum(lo <= r["wave_reached"] <= hi for r in dead) for _, lo, hi in ACTS],
                                len(some) - len(dead),
                                ", ".join(f"{k} {n}" for k, n in sorted(killers.items(), key=lambda kv: -kv[1]))))
        out += ["", "By wave, all weapons: died there / reached it, median damage and seconds of that wave "
                    "(damage as % of max health).", ""]
        out += header("wave", "on: died/reached", "on: damage % · s", "off: died/reached", "off: damage % · s")
        last = max(r["wave_reached"] for r in group)
        for wave in range(start, last + 1):
            cells = []
            for variety in (True, False):
                some = [r for r in group if r["variety"] == variety]
                there = [(r, w) for r in some for w in r["waves"] if w["wave"] == wave]
                died = sum(r["outcome"] == "DIED" and r["wave_reached"] == wave for r, _ in there)
                cells += [f"{died}/{len(there)}",
                          f"{statistics.median(100 * w['damage'] / r['max_health'] for r, w in there):.0f} · "
                          f"{statistics.median(w['seconds'] for _, w in there):.0f}" if there else "-"]
            out.append(line(wave, *cells))
        out += ["", "Newer kinds: bursters killed / self-burst / landed blasts; lancer cues (beyond Issen range).", ""]
        some = [r for r in group if r["variety"]]
        out.append(f"bursters {sum(r['deaths'].get('burster', 0) for r in some)} / "
                   f"{sum(r['deaths'].get('burster_self_burst', 0) for r in some)} / "
                   f"{sum(v['count'] for r in some for a, v in r['damage_by_attack'].items() if a.startswith('burster'))}; "
                   f"cues {sum(r['lancer_cues']['total'] for r in some)} "
                   f"({sum(r['lancer_cues']['beyond_issen_range'] for r in some)})")
    naturals = {who: group for (who, start), group in groups.items() if start == 1}
    if "kagari" in naturals and "ronin" in naturals:
        out += ["", "## Kagari against Kane, natural runs, paired by weapon and seed (Kagari / Kane)", ""]
        out += header("variety", "weapon", "wave reached", "time alive s")
        for variety in (True, False):
            for weapon in WEAPONS:
                a, b = ([r for r in naturals[w] if r["weapon"] == weapon and r["variety"] == variety]
                        for w in ("kagari", "ronin"))
                out.append(line("on" if variety else "off", weapon, paired(a, b, "wave_reached"), paired(a, b, "sim_s")))
    return "\n".join(out)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    sys.stdout.reconfigure(encoding="utf-8")
    print(report(load(sys.argv[1:])))

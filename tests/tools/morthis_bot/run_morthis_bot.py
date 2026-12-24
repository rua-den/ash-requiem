"""Play chapter III whole, from the menu to the ending, with the bot. BOT NUMBERS, NOT HUMAN PLAY.

    python tests/tools/morthis_bot/run_morthis_bot.py --seeds 1 2 3 --configs base nocmd holder jjj --jobs 3

Every job has its own private user://, so no save is touched. Odd seeds cut the two at the well, even ones walk past,
the same in every config.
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

TIMEOUT_S = 1800
# name -> pattern, priority, commands
CONFIGS = {
    "base": ("JJK", "nearest", 1),
    "nocmd": ("JJK", "nearest", 0),
    "holder": ("JJK", "holder", 1),
    "holder_nocmd": ("JJK", "holder", 0),
    "jjj": ("JJJ", "nearest", 1),
    "jjj_nocmd": ("JJJ", "nearest", 0),
}
GROUPS = ["10a", "10b", "10c", "W", "10d", "10e", "10f", "10z"]


def play(godot: str, out_dir: Path, config: str, seed: int, profile: str) -> dict:
    pattern, priority, commands = CONFIGS[config]
    name = f"{config}_{profile}_seed{seed}"
    out = out_dir / f"{name}.json"
    out.unlink(missing_ok=True)
    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="ash_morthis_bot_", ignore_cleanup_errors=True) as user_root:
        args = [godot, "--headless", "--fixed-fps", "60", "--path", str(ROOT), "--script",
                "res://tests/tools/morthis_bot/morthis_bot.gd", "--", "branch=U", f"seed={seed}", f"profile={profile}",
                f"out={out.as_posix()}", f"scratch={Path(user_root).as_posix()}", f"pattern={pattern}",
                f"priority={priority}", f"commands={commands}", f"well={seed % 2}"]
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
    result.update(name=name, config=config, script_errors=output.count("SCRIPT ERROR"), errors=output.count("\nERROR:"),
                  wall_s=round(time.monotonic() - started, 1))
    print(f"done {name} {result['outcome']} sim={result.get('sim_s')} deaths={result.get('deaths')} "
          f"damage={result.get('damage_total')} seal={result.get('seal_iii')} errors={result['errors']} "
          f"script_errors={result['script_errors']} wall={result['wall_s']}s {result.get('problem', '')} "
          f"failures={result.get('journey_failures')}", flush=True)
    return result


def table(results: list[dict]) -> None:
    print("\nBOT NUMBERS, NOT HUMAN PLAY. Per group: seconds / damage taken / deaths")
    print("run                        " + "".join(f"{g:>17}" for g in GROUPS) + "   total_s  damage deaths  boss_s  outcome")
    for r in results:
        rows = {g["group"]: g for g in r.get("groups", [])}
        cells = "".join(f"{rows[g]['seconds']:>7.1f}/{rows[g]['damage']:>4.0f}/{rows[g]['deaths']}   " if g in rows else f"{'-':>17}"
                        for g in GROUPS)
        boss = [f"{f['seconds']}{'' if f['won'] else 'x'}" for f in r.get("boss_fights", [])]
        print(f"{r['name']:<27}{cells}{r.get('sim_s', 0):>8} {r.get('damage_total', 0):>7} {r.get('deaths', 0):>6}  "
              f"{','.join(boss)}  {r['outcome']} {r.get('problem', '')[:120]}")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--configs", nargs="+", choices=list(CONFIGS), default=["base"])
    parser.add_argument("--seeds", nargs="+", type=int, default=[1, 2, 3])
    parser.add_argument("--profile", choices=["standard", "weak"], default="standard")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--out", default=str(ROOT / ".agent-work" / "morthis_bot"))
    options = parser.parse_args()
    out_dir = Path(options.out).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    godot = os.environ.get("GODOT_BIN", DEFAULT_GODOT)
    jobs = [(c, s) for c in options.configs for s in options.seeds]
    with ThreadPoolExecutor(max_workers=max(options.jobs, 1)) as pool:
        results = list(pool.map(lambda j: play(godot, out_dir, j[0], j[1], options.profile), jobs))
    table(results)
    return 0 if all(r["outcome"] == "VICTORY" and not r["script_errors"] and r.get("journey_failures") == []
                    for r in results) else 1


if __name__ == "__main__":
    sys.exit(main())

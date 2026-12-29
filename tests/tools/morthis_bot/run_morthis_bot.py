"""Play chapter III whole, from the menu to the ending, with the bot. BOT NUMBERS, NOT HUMAN PLAY.

    python tests/tools/morthis_bot/run_morthis_bot.py --seeds 1 2 3 --configs base nocmd holder jjj --jobs 3

Native rendered profiling, one game process at a time:
    python tests/tools/morthis_bot/run_morthis_bot.py --performance
    python tests/tools/morthis_bot/run_morthis_bot.py --performance --perf-preset reference uncapped scale85 normal auto
    python tests/tools/morthis_bot/run_morthis_bot.py --performance --quick
Reference is Forward+ Vulkan, 1920x1080, High, native scale, VSync on, cap 120. Quick is a partial run through
the first encounter, defaults to GL Compatibility, 640x360, Normal, VSync off, uncapped, and saves a combat image.
Performance output includes per-frame CSVs, game logs, and profile-summary.json. Use --gpu-telemetry for optional
NVIDIA counters. Linux needs an active desktop or software display. Set GODOT_BIN to the Godot executable if needed.

Every job has its own private user://, so no save is touched. Odd seeds cut the two at the well, even ones walk past,
the same in every config.
"""
from __future__ import annotations

import argparse
import csv
import json
import math
import os
import re
import shutil
import statistics
import subprocess
import sys
import tempfile
import threading
import time
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from datetime import datetime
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
FRAME_THRESHOLDS_MS = {"16_67": 16.67, "33_33": 33.33, "50": 50.0}


@dataclass(frozen=True)
class Preset:
    scale: float = 1.0
    effects: int = 2
    vsync: bool = True
    fps_cap: int = 120


PRESETS = {
    "reference": Preset(),
    "uncapped": Preset(vsync=False, fps_cap=0),
    "scale85": Preset(scale=0.85),
    "normal": Preset(effects=1),
    "auto": Preset(scale=0.0),
    "quick": Preset(effects=1, vsync=False, fps_cap=0),
}
GPU_FIELDS = {"index": "gpu_index", "clocks.current.graphics": "graphics_clock_mhz",
              "clocks.current.memory": "memory_clock_mhz", "utilization.gpu": "gpu_util_pct",
              "utilization.memory": "memory_util_pct", "temperature.gpu": "temperature_c",
              "power.draw": "power_w", "memory.used": "memory_used_mib", "memory.total": "memory_total_mib"}


def read_gpu_samples(pipe, samples: list[tuple[float, list[str]]]) -> None:
    for line in pipe:
        clock, _, counters = line.partition(",")
        fields = [field.strip() for field in counters.split(",")]
        if len(fields) == len(GPU_FIELDS) and fields[0].isdigit():
            try:
                timestamp = datetime.strptime(clock.strip(), "%Y/%m/%d %H:%M:%S.%f").timestamp()
            except ValueError:
                timestamp = time.time()
            samples.append((timestamp, fields))


def start_gpu_telemetry() -> tuple[subprocess.Popen, threading.Thread, list] | None:
    executable = shutil.which("nvidia-smi")
    if not executable:
        return None
    try:
        proc = subprocess.Popen([executable, "--query-gpu=timestamp," + ",".join(GPU_FIELDS), "--format=csv,noheader,nounits",
                                 "--loop-ms=1000"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True,
                                encoding="utf-8", errors="replace")
    except OSError:
        return None
    samples: list[tuple[float, list[str]]] = []
    worker = threading.Thread(target=read_gpu_samples, args=(proc.stdout, samples), daemon=True)
    worker.start()
    return proc, worker, samples


def stop_gpu_telemetry(telemetry: tuple[subprocess.Popen, threading.Thread, list]) -> list:
    proc, worker, samples = telemetry
    if proc.poll() is None:
        proc.terminate()
    try:
        proc.wait(timeout=3)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait()
    worker.join(timeout=3)
    proc.stdout.close()
    return samples


def stats(values: list[float]) -> dict:
    values = sorted(values)
    n = len(values)
    return {"sample_frames": n, "p50_ms": round(statistics.median(values), 3) if n else None,
            "p95_ms": values[math.ceil(n * 0.95) - 1] if n else None,
            "p99_ms": values[math.ceil(n * 0.99) - 1] if n else None}


def count_stats(values: list[int]) -> dict:
    ordered = sorted(values)
    return {"sample_frames": len(ordered), "min": ordered[0], "p50": statistics.median(ordered),
            "p95": ordered[math.ceil(len(ordered) * 0.95) - 1], "max": ordered[-1]}


def summarize_frames(path: Path) -> dict:
    groups: dict[str, list[dict]] = defaultdict(list)
    with path.open(encoding="utf-8", newline="") as handle:
        for row in csv.DictReader(handle):
            groups[row["group"]].append(row)
    summary = {}
    for group, rows in groups.items():
        frame = [float(row["frame_ms"]) for row in rows]
        gpu = [float(row["viewport_gpu_ms"]) for row in rows if row["viewport_gpu_ms"]]
        cpu = [float(row["viewport_render_cpu_ms"]) for row in rows if row["viewport_render_cpu_ms"]]
        scales: dict[str, int] = defaultdict(int)
        for row in rows:
            scales[row["render_scale"]] += 1
        summary[group] = {**stats(frame), "viewport_gpu": stats(gpu), "viewport_render_cpu": stats(cpu),
                          "samples_by_render_scale": dict(scales),
                          "highest_reported_physics_peak_ms": max(float(row["last_physics_peak_ms"]) for row in rows),
                          "highest_reported_process_peak_incl_draw_ms": max(
                              float(row["last_process_peak_incl_draw_ms"]) for row in rows)}
        primitives = [int(row["render_primitives"]) for row in rows if row.get("render_primitives")]
        if primitives:
            summary[group]["render_primitives"] = count_stats(primitives)
        tick_gaps = [int(row["physics_ticks_since_previous_draw"]) for row in rows
                     if row.get("physics_ticks_since_previous_draw")]
        if tick_gaps:
            summary[group]["physics_ticks_since_previous_draw"] = {
                **count_stats(tick_gaps), "zero_tick_frames": tick_gaps.count(0),
                "one_tick_frames": tick_gaps.count(1), "multi_tick_frames": sum(gap > 1 for gap in tick_gaps),
            }
        for label, threshold in FRAME_THRESHOLDS_MS.items():
            over_budget = sum(ms > threshold for ms in frame)
            summary[group][f"over_{label}_ms_frames"] = over_budget
            summary[group][f"over_{label}_ms_pct"] = round(100.0 * over_budget / len(frame), 3)
    return summary


def assess_performance(result: dict, frames: Path, options: argparse.Namespace, preset: Preset,
                       output: str, inside: bool) -> float:
    perf = result.get("performance", {})
    result["performance"] = perf
    origin = perf.pop("first_frame_unix_s", 0.0)
    problems = []
    if result["outcome"] != ("PROFILED" if options.quick else "VICTORY"):
        problems.append("the requested campaign journey did not finish")
    if not inside or result.get("isolation", {}).get("blocked_real_writes") != 0 or "PLAYTEST_REPO_LOG " in output:
        problems.append("isolated user data and logging checks failed")
    if not perf.get("variable_process_delta"):
        problems.append("real-time process pacing was unavailable")
    if perf.get("window_resized"):
        problems.append("the window was resized during measurement")
    expected = {"renderer_method": options.rendering_method, "renderer_driver": options.rendering_driver,
                "window_px": [int(size) for size in options.resolution.split("x")], "fps_cap": preset.fps_cap,
                "effects_level": preset.effects, "vsync_mode": int(preset.vsync)}
    if preset.scale:
        expected["render_scale"] = preset.scale
    for label in ("first_display", "last_display"):
        display = perf.get(label, {})
        for key, value in expected.items():
            if display.get(key) != value:
                problems.append(f"{label}.{key} expected {value}, got {display.get(key)}")
    groups = summarize_frames(frames) if frames.exists() else {}
    count = sum(group["sample_frames"] for group in groups.values())
    if not origin or not count or count != perf.get("sample_frames"):
        problems.append("frame samples are missing or incomplete")
    required = {"10a"} if options.quick else set(GROUPS) - ({"W"} if not result.get("well") else set())
    if missing := required - groups.keys():
        problems.append("no rendered samples for " + ", ".join(sorted(missing)))
    if preset.scale and any(set(group["samples_by_render_scale"]) != {f"{preset.scale:.3f}"} for group in groups.values()):
        problems.append("the fixed rendering scale changed during sampling")
    if result["returncode"] != 0 or any(line.startswith("ERROR:") for line in output.partition("GARDEN_BOT_DONE")[0].splitlines()):
        problems.append("engine reported an error during the requested run")
    perf.update(groups=groups, problems=problems, frame_csv=frames.name,
                requested={**expected, "render_scale": preset.scale if preset.scale else "auto"},
                screenshot=frames.with_suffix(".png").name if options.quick and frames.with_suffix(".png").exists() else None,
                frame_clock="wall time between consecutive completed draws within a group attempt",
                monitor_clock="Periodic Godot peaks may span group boundaries. Process includes draw. Not per-frame CPU times.",
                gpu_clock="Godot viewport GPU time as reported at draw completion, blank when unavailable",
                render_primitives_scope="Global RenderingServer primitive count reported at draw completion, including render passes. Workload count, not GPU time.",
                physics_tick_gap_clock="Engine physics frames elapsed between the same draws used for frame_ms. Tick count, not physics time or evidence of a CPU bottleneck. Unavailable in legacy CSVs.")
    return origin


def play(godot: str, out_dir: Path, config: str, seed: int, profile: str,
         options: argparse.Namespace | None = None, preset_name: str = "") -> dict:
    pattern, priority, commands = CONFIGS[config]
    name = f"{config}_{profile}_seed{seed}" + (f"_{preset_name}" if options else "")
    out = out_dir / f"{name}.json"
    out.unlink(missing_ok=True)
    started = time.monotonic()
    launch = ["--headless", "--fixed-fps", "60"]
    settings = []
    frames = out_dir / f"{name}_frames.csv"
    telemetry_path = out_dir / f"{name}_gpu.csv"
    telemetry = None
    gpu_samples = []
    if options:
        for path in (frames, frames.with_suffix(".png"), telemetry_path):
            path.unlink(missing_ok=True)
        preset = PRESETS[preset_name]
        launch = ["--windowed", "--resolution", options.resolution, "--rendering-method", options.rendering_method,
                  "--rendering-driver", options.rendering_driver, "--max-fps", str(preset.fps_cap)]
        if not preset.vsync:
            launch.append("--disable-vsync")
        if options.audio_driver:
            launch.extend(["--audio-driver", options.audio_driver])
        settings = [f"perf_csv={frames.as_posix()}", f"perf_window={options.resolution}", f"perf_scale={preset.scale}",
                    f"perf_effects={preset.effects}", f"perf_vsync={int(preset.vsync)}", f"perf_cap={preset.fps_cap}",
                    f"perf_quick={int(options.quick)}"]
        if options.gpu_telemetry:
            telemetry = start_gpu_telemetry()
    with tempfile.TemporaryDirectory(prefix="ash_morthis_bot_", ignore_cleanup_errors=True) as user_root:
        args = [godot, *launch, "--path", str(ROOT), "--script",
                "res://tests/tools/morthis_bot/morthis_bot.gd", "--", "branch=U", f"seed={seed}", f"profile={profile}",
                f"out={out.as_posix()}", f"scratch={Path(user_root).as_posix()}", f"pattern={pattern}",
                f"priority={priority}", f"commands={commands}", f"well={seed % 2}", *settings]
        env = _isolated_env(user_root)
        if options and env.get("DISPLAY") and not env.get("XAUTHORITY"):
            authority = Path.home() / ".Xauthority"
            if authority.is_file():
                env["XAUTHORITY"] = str(authority)
        try:
            proc = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8",
                                    errors="replace", env=env, start_new_session=os.name != "nt")
            try:
                output, _ = proc.communicate(timeout=TIMEOUT_S)
            except subprocess.TimeoutExpired:
                _kill_tree(proc)
                output, _ = proc.communicate()
                output += "\nFAIL timed out\n"
        finally:
            if telemetry is not None:
                gpu_samples = stop_gpu_telemetry(telemetry)
        result = json.loads(out.read_text(encoding="utf-8")) if out.exists() else {"outcome": "NO RESULT"}
        isolation = result.get("isolation", {}).get("user_data_dir")
        inside = bool(isolation and Path(isolation).resolve().is_relative_to(Path(user_root).resolve()))
    (out_dir / f"{name}.log").write_text(output, encoding="utf-8")
    result.update(name=name, config=config, script_errors=output.count("SCRIPT ERROR"), errors=output.count("\nERROR:"),
                  wall_s=round(time.monotonic() - started, 1))
    if options:
        result.update(preset=preset_name, returncode=proc.returncode, audio_driver_requested=options.audio_driver or "default")
        origin = assess_performance(result, frames, options, preset, output, inside)
        perf = result["performance"]
        if options.gpu_telemetry:
            perf["gpu_telemetry"] = "unavailable"
            if gpu_samples and origin:
                with telemetry_path.open("w", newline="", encoding="utf-8") as handle:
                    writer = csv.writer(handle)
                    writer.writerow(["relative_s", *GPU_FIELDS.values()])
                    writer.writerows([round(timestamp - origin, 3), *fields] for timestamp, fields in gpu_samples)
                perf["gpu_telemetry"] = telemetry_path.name
        if out.exists():
            out.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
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
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--configs", nargs="+", choices=list(CONFIGS), default=["base"])
    parser.add_argument("--seeds", nargs="+", type=int)
    parser.add_argument("--profile", choices=["standard", "weak"], default="standard")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--out")
    parser.add_argument("--performance", action="store_true", help="profile the real rendered Morthis journey")
    parser.add_argument("--perf-preset", nargs="+", choices=[name for name in PRESETS if name != "quick"])
    parser.add_argument("--quick", action="store_true", help="profile the opening and first active fight on a software display")
    parser.add_argument("--resolution", help="native window size in pixels, WIDTHxHEIGHT")
    parser.add_argument("--rendering-method", choices=("forward_plus", "gl_compatibility"))
    parser.add_argument("--audio-driver", help="Godot audio driver override, e.g. Dummy on a host without audio")
    parser.add_argument("--gpu-telemetry", action="store_true", help="collect optional NVIDIA GPU metrics with nvidia-smi")
    options = parser.parse_args()
    if not options.performance and any((options.quick, options.gpu_telemetry, options.perf_preset, options.resolution,
                                        options.rendering_method, options.audio_driver)):
        parser.error("rendered profiling options require --performance")
    if options.quick and options.perf_preset:
        parser.error("--quick uses its own preset")
    default_dir = "morthis_performance" if options.performance else "morthis_bot"
    out_dir = Path(options.out or ROOT / ".agent-work" / default_dir).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    godot = os.environ.get("GODOT_BIN") or (DEFAULT_GODOT if Path(DEFAULT_GODOT).is_file() else shutil.which("godot"))
    if not godot:
        parser.error("set GODOT_BIN or put godot on PATH")
    seeds = options.seeds or ([1] if options.performance else [1, 2, 3])
    jobs = [(c, s) for c in options.configs for s in seeds]
    if options.performance:
        if any(not 0 <= seed <= 2**63 - 1 for seed in seeds):
            parser.error("performance seeds must be nonnegative 64-bit integers")
        options.resolution = options.resolution or ("640x360" if options.quick else "1920x1080")
        if not re.fullmatch(r"[1-9][0-9]{0,4}x[1-9][0-9]{0,4}", options.resolution):
            parser.error("--resolution must be WIDTHxHEIGHT in pixels")
        options.rendering_method = options.rendering_method or ("gl_compatibility" if options.quick else "forward_plus")
        options.rendering_driver = "opengl3" if options.rendering_method == "gl_compatibility" else "vulkan"
        if options.quick and not options.audio_driver:
            options.audio_driver = "Dummy"
        presets = ["quick"] if options.quick else options.perf_preset or ["reference"]
        results = [play(godot, out_dir, config, seed, options.profile, options, preset)
                   for preset in dict.fromkeys(presets) for config, seed in dict.fromkeys(jobs)]
        for result in results:
            perf = result["performance"]
            for group, row in perf["groups"].items():
                diagnostics = ""
                if primitives := row.get("render_primitives"):
                    diagnostics += f", render primitives p50/p95 {primitives['p50']}/{primitives['p95']}"
                if gaps := row.get("physics_ticks_since_previous_draw"):
                    diagnostics += (f", 0/1/2+ physics ticks across {gaps['zero_tick_frames']}/"
                                    f"{gaps['one_tick_frames']}/{gaps['multi_tick_frames']} draw intervals"
                                    f" (max {gaps['max']})")
                print(f"{result['name']} {group}: {row['sample_frames']} frames, "
                      f"p50/p95/p99 {row['p50_ms']}/{row['p95_ms']}/{row['p99_ms']} ms, "
                      f"{row['over_16_67_ms_frames']} >16.67 ms{diagnostics}")
            for problem in perf["problems"]:
                print(f"{result['name']}: {problem}", file=sys.stderr)
        summary = {"source": "BOT, not human play", "runs": results}
        (out_dir / "profile-summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
        return 0 if all(not r["script_errors"] and r.get("journey_failures") == [] and not r["performance"]["problems"]
                        for r in results) else 1
    with ThreadPoolExecutor(max_workers=max(options.jobs, 1)) as pool:
        results = list(pool.map(lambda j: play(godot, out_dir, j[0], j[1], options.profile), jobs))
    table(results)
    return 0 if all(r["outcome"] == "VICTORY" and not r["script_errors"] and r.get("journey_failures") == []
                    for r in results) else 1


if __name__ == "__main__":
    sys.exit(main())

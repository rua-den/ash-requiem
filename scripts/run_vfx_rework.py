#!/usr/bin/env python3
"""Serial actual-gameplay A/B probe and rendered 12-foe stress, one Godot process.

The caller provides independent checkouts at exact baseline/candidate SHAs.
Only the identical harness is copied into the older baseline; no game edits.
Run capture/perf on actual X11/llvmpipe (e.g. externally under xvfb-run), not
headless. Output is a private asset folder, never committed by this script.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parent.parent
HARNESS = Path("tests/tools/capture/vfx_rework_gameplay.gd")
CASES = ("mars-center", "mars-flank", "jupiter-center", "jupiter-flank",
         "slam-hit", "slam-miss")
PARITY_KEYS = ("case", "seed", "effects", "ticks_observed", "driver_actions",
               "edges", "events", "enemy_confirmed_hits", "player_damage_events",
               "slam_landings", "hp", "kills", "elapsed", "weapon", "fighter",
               "camera_zoom", "render_scale")


def sha(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def git(root: Path, *args: str) -> str:
    return subprocess.check_output(["git", "-C", str(root), *args], text=True).strip()


def private_env(home: Path, cache: Path) -> dict[str, str]:
    home.mkdir(parents=True)
    (home / ".ash-vfx-test").touch()
    (home / "config").mkdir()
    return {**os.environ, "HOME": str(home), "XDG_DATA_HOME": str(home),
            "XDG_CONFIG_HOME": str(home / "config"), "XDG_CACHE_HOME": str(cache),
            "ASH_VFX_TEST_HOME": str(home), "APPDATA": str(home)}


def run_checked(command: list[str], env: dict[str, str], log: Path,
                timeout: int = 1200) -> float:
    started = time.monotonic()
    with log.open("w", encoding="utf-8") as f:
        run = subprocess.run(command, env=env, stdout=f, stderr=subprocess.STDOUT,
                             timeout=timeout, check=False)
    contents = log.read_text(errors="replace")
    if run.returncode or "SCRIPT ERROR" in contents:
        raise RuntimeError(f"exit={run.returncode} SCRIPT_ERRORS={contents.count('SCRIPT ERROR')} log={log}")
    return time.monotonic() - started


def import_project(root: Path, godot: str, out: Path) -> None:
    env = private_env(out / "import-home", out / "cache")
    # Some legacy optional assets are authored warnings; script errors are fatal.
    run_checked([godot, "--headless", "--path", str(root), "--import"],
                env, out / "import.log")


def encode_frames(run_dir: Path, manifest: dict, width: int, height: int) -> dict:
    frames = sorted((run_dir / "frames").glob("*.jpg"))
    n = int(manifest["ticks_observed"])
    expected = [f"{i:06d}.jpg" for i in range(n)]
    if [p.name for p in frames] != expected or n != manifest["ticks_requested"]:
        raise RuntimeError(f"missing/noncontiguous actual frames in {run_dir}")
    movie = run_dir / "take.mp4"
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-framerate", "60",
                    "-start_number", "0", "-i", str(run_dir / "frames/%06d.jpg"),
                    "-c:v", "libx264", "-crf", "17", "-pix_fmt", "yuv420p",
                    "-movflags", "+faststart", "-an", str(movie)], check=True)
    raw = subprocess.check_output(["ffprobe", "-v", "error", "-count_frames",
                                   "-select_streams", "v:0", "-show_entries",
                                   "stream=width,height,r_frame_rate,nb_read_frames,duration",
                                   "-of", "json", str(movie)], text=True)
    info = json.loads(raw)["streams"][0]
    if (info["width"], info["height"], info["r_frame_rate"], int(info["nb_read_frames"])) != (width, height, "60/1", n):
        raise RuntimeError(f"invalid playback size/rate/count {info}")
    return {**info, "video_sha256": sha(movie), "source_frames": n,
            "frames_sha256": {p.name: sha(p) for p in frames},
            "silent": True, "rate_note": "60 source render frames, no interpolation or crop"}


def run_case(root: Path, godot: str, case: str, mode: str, effects: int,
             size: tuple[int, int], seed: int, run_dir: Path, rendering_method: str | None) -> dict:
    run_dir.mkdir()
    env = private_env(run_dir / "home", run_dir / "cache")
    width, height = size
    cmd = [godot, "--path", str(root), "--single-threaded-scene",
           "--audio-driver", "Dummy", "--fixed-fps", "60"]
    if mode == "trace":
        cmd.append("--headless")
    else:
        cmd += ["--resolution", f"{width}x{height}"]
        if rendering_method:
            cmd += ["--rendering-method", rendering_method]
    cmd += ["--script", "res://" + HARNESS.as_posix(), "--",
            f"out={run_dir}", f"case={case}", f"effects={effects}",
            f"width={width}", f"height={height}", f"seed={seed}",
            f"capture={int(mode == 'capture')}"]
    elapsed = run_checked(cmd, env, run_dir / "native.log", timeout=1800)
    manifest = json.loads((run_dir / "manifest.json").read_text())
    if manifest["failures"] or manifest["ticks_observed"] != manifest["ticks_requested"]:
        raise RuntimeError(f"incomplete case {run_dir}: {manifest['failures']}")
    if mode != "trace" and (manifest["display"] == "headless" or manifest["rendering_driver"] == "dummy"):
        raise RuntimeError("not a rendered take")
    if mode != "trace" and rendering_method and manifest["rendering_method"] != rendering_method:
        raise RuntimeError(f"renderer mismatch: requested {rendering_method}, actual {manifest['rendering_method']}")
    manifest["rendering_status"] = ("headless_trace" if mode == "trace" else
                                    "project_native" if manifest["rendering_method"] == "forward_plus" else
                                    "explicit_non_native_preliminary")
    manifest["source_revision"] = git(root, "rev-parse", "HEAD")
    manifest["harness_sha256"] = sha(root / HARNESS)
    manifest["native_args"] = cmd
    manifest["native_log_sha256"] = sha(run_dir / "native.log")
    manifest["trace_sha256"] = sha(run_dir / "trace.jsonl")
    manifest["invocation_wall_s"] = elapsed
    if mode == "capture":
        manifest["movie"] = encode_frames(run_dir, manifest, width, height)
    (run_dir / "receipt.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"DONE {manifest['source_revision'][:8]} {case} fx{effects} "
          f"hits={manifest['enemy_confirmed_hits']} slam={manifest['slam_landings']} "
          f"wall={elapsed:.1f}s", flush=True)
    return manifest


def compare(a: dict, b: dict, a_dir: Path, b_dir: Path, *, effects_pair: bool) -> dict:
    keys = set(PARITY_KEYS)
    if effects_pair:
        keys.remove("effects")
    differences = [key for key in sorted(keys) if a.get(key) != b.get(key)]
    first_trace = None
    a_lines = (a_dir / "trace.jsonl").read_text().splitlines()
    b_lines = (b_dir / "trace.jsonl").read_text().splitlines()
    for i, (x, y) in enumerate(zip(a_lines, b_lines)):
        if json.loads(x) != json.loads(y):
            first_trace = i
            break
    if first_trace is None and len(a_lines) != len(b_lines):
        first_trace = min(len(a_lines), len(b_lines))
    return {"equal": not differences and first_trace is None,
            "different_manifest_fields": differences, "first_different_trace_row": first_trace,
            "a_trace_rows": len(a_lines), "b_trace_rows": len(b_lines),
            "a": str(a_dir), "b": str(b_dir)}


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--baseline", type=Path, required=True)
    p.add_argument("--baseline-sha", default="770aa120")
    p.add_argument("--candidate", type=Path, default=ROOT)
    p.add_argument("--candidate-sha", required=True)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--mode", choices=["trace", "capture", "perf"], required=True)
    p.add_argument("--cases", nargs="+", choices=CASES, default=list(CASES))
    p.add_argument("--effects", type=int, nargs="+", choices=[0, 1, 2])
    p.add_argument("--size", default="1280x720")
    p.add_argument("--seed", type=int, default=43)
    p.add_argument("--rendering-method", choices=["forward_plus", "gl_compatibility", "mobile"],
                   help="omit for project-native Forward Plus; fallback is explicitly preliminary")
    p.add_argument("--repeat", type=int, default=1)
    p.add_argument("--import", dest="import_assets", action="store_true")
    p.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    args = p.parse_args()
    roots = {"base": args.baseline.resolve(), "candidate": args.candidate.resolve()}
    if roots["base"] == roots["candidate"]:
        p.error("independent baseline and candidate checkouts required")
    for name, expected in [("base", args.baseline_sha), ("candidate", args.candidate_sha)]:
        root = roots[name]
        if git(root, "rev-parse", "HEAD") != git(root, "rev-parse", expected):
            p.error(f"unexpected {name} HEAD")
        # The older tree may get this one diagnostics source; game/runtime must be clean.
        changes = git(root, "diff", "--name-only", "HEAD", "--", "game", "project.godot").splitlines()
        if any(not x.endswith(".import") for x in changes):
            p.error(f"{name} has actual runtime edits: {changes}")
    candidate_harness = roots["candidate"] / HARNESS
    baseline_harness = roots["base"] / HARNESS
    if not candidate_harness.is_file():
        p.error("candidate does not contain harness")
    baseline_harness.parent.mkdir(parents=True, exist_ok=True)
    if not baseline_harness.exists():
        shutil.copyfile(candidate_harness, baseline_harness)
    elif sha(baseline_harness) != sha(candidate_harness):
        p.error("baseline harness differs; use a clean detached baseline checkout")
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=False)
    size = tuple(int(x) for x in args.size.split("x"))
    if len(size) != 2:
        p.error("expected WxH")
    effects = args.effects if args.effects else ([0, 2] if args.mode == "perf" else [1])
    cases = ("perf",) if args.mode == "perf" else tuple(args.cases)
    receipts: dict[tuple, tuple[dict, Path]] = {}
    parity = []
    for label, root in roots.items():
        stage = out / label
        stage.mkdir()
        if args.import_assets:
            import_project(root, args.godot, stage)
    # Interleave exact A/B one at a time to reduce machine load drift.
    for rep in range(args.repeat):
        for case in cases:
            for quality in effects:
                for label, root in roots.items():
                    d = out / label / f"{case}-fx{quality}-r{rep}"
                    rec = run_case(root, args.godot, case, args.mode, quality, size,
                                   args.seed, d, args.rendering_method)
                    receipts[label, case, quality, rep] = (rec, d)
                a, ad = receipts["base", case, quality, rep]
                b, bd = receipts["candidate", case, quality, rep]
                parity.append({"kind": "same_effects_ab", "case": case,
                               "effects": quality, "repeat": rep,
                               **compare(a, b, ad, bd, effects_pair=False)})
            if 0 in effects and 2 in effects:
                for label in roots:
                    a, ad = receipts[label, case, 0, rep]
                    b, bd = receipts[label, case, 2, rep]
                    parity.append({"kind": "low_high", "source": label, "case": case,
                                   "repeat": rep, **compare(a, b, ad, bd, effects_pair=True)})
    proof = {"baseline": git(roots["base"], "rev-parse", "HEAD"),
             "candidate": git(roots["candidate"], "rev-parse", "HEAD"),
             "harness_sha256": sha(candidate_harness), "mode": args.mode, "parity": parity,
             "receipts": [{"key": list(key), "path": str(d / "receipt.json"),
                           "sha256": sha(d / "receipt.json"),
                           "perf": rec.get("perf")} for key, (rec, d) in receipts.items()]}
    (out / "comparison.json").write_text(json.dumps(proof, indent=2) + "\n")
    print(f"VFX_PARITY {sum(x['equal'] for x in parity)}/{len(parity)} exact comparisons, {out}")
    return 0 if all(x["equal"] for x in parity) else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (RuntimeError, subprocess.SubprocessError, OSError) as e:
        print(f"FAIL: {e}", file=sys.stderr)
        sys.exit(1)

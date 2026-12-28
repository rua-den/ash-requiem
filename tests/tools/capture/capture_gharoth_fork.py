"""Capture the direct, repaired/read, and cold repaired Gharoth routes.

Import the checkout first. Supply the five earned test-only I–V saves and the
matching journey CSV. Each native run has a fresh isolated profile. The cold
run receives only the repair checkpoint earned by the preceding run.
"""

import argparse
import csv
import json
import os
from pathlib import Path
import shutil
import subprocess
from uuid import uuid4
from zipfile import ZipFile

from capture_gharoth_loam import (
    BUNDLE,
    DRIVER_HASHES,
    ROOT,
    SAVES,
    digest,
    isolated_environment,
    replace_once,
    run_godot,
)

VI_SAVE = "gharoth_r01.cfg"


def install_driver(directory: Path, width: int, height: int) -> str:
    directory.mkdir(parents=True, exist_ok=False)
    resource = "res://" + directory.relative_to(ROOT).as_posix()
    with ZipFile(BUNDLE) as archive:
        for name, expected in DRIVER_HASHES.items():
            original = archive.read("harness/" + name)
            if digest(original) != expected:
                raise ValueError(f"Archived journey driver SHA changed: {name}")
            source = original.decode().replace("res://.agent-work/independent", resource)
            if name == "qa_ration_observer.gd":
                source = add_observations(source, width, height)
            (directory / name).write_text(source, encoding="utf-8")
    return resource + "/qa_ration_observer.gd"


def add_observations(source: str, width: int, height: int) -> str:
    source = replace_once(
        source,
        '\tPlaytestLogger.log_dir="user://qa_playtests"',
        '\tIsolatedUserConfig.begin("gharoth_fork")\n'
        f'\tGameSettings.set_display({{"window_mode": GameSettings.MODE_WINDOWED, "resolution": "{width}x{height}", "render_scale": 1.0, "vsync": false}})\n'
        '\tPlaytestLogger.log_dir="user://qa_playtests"',
    )
    source = replace_once(
        source,
        "var last_attempt := -1",
        "var observed_fork := false\nvar observed_cart := false\nvar observed_keeper := false\nvar last_attempt := -1",
    )
    source = replace_once(
        source,
        "\t\tif room!=last_rooms:",
        '\t\tif room == 2 and rr.run.guard_bits == 3 and not rr.run.road and not rr.cart_running and not observed_fork:\n'
        '\t\t\tobserved_fork = true\n'
        '\t\t\tchk(rr._hint.text == rr.ROAD_CHOICE, "the quiet Supply Road offers repair and bypass")\n'
        '\t\t\tawait ration_pair("fork")\n'
        '\t\tif room == 2 and rr.cart_running and not observed_cart:\n'
        '\t\t\tobserved_cart = true\n'
        '\t\t\tawait ration_pair("cart-entry")\n'
        '\t\tif room == 3 and not observed_keeper:\n'
        '\t\t\tobserved_keeper = true\n'
        '\t\t\tawait ration_pair("keeper")\n'
        "\t\tif room!=last_rooms:",
    )
    source = replace_once(
        source,
        '\tchk(await ration_walk(SHELF),"physical shared repair/shelf approach")',
        '\tchk(await ration_walk(SHELF),"physical shared repair/shelf approach")\n'
        '\tchk(rr._hint.text == rr.REPAIR_PROMPT % AshCampaignInteract.label(), "the quiet repair shows the actual binding")\n'
        '\tawait ration_pair("repair-prompt")',
    )
    source = replace_once(
        source,
        "\troot.size=expected\n",
        "\tfor frame: int in 30:\n"
        "\t\tif not _loading_cover(): break\n"
        "\t\tawait process_frame\n"
        '\tchk(not _loading_cover(), "native view is clear of the arena warmup screen")\n',
    )
    source = replace_once(
        source,
        "func ration_frame(tag:String, expected:Vector2i) -> void:",
        "func _loading_cover() -> bool:\n"
        "\tfor layer: Node in ar.get_children():\n"
        "\t\tif layer is CanvasLayer:\n"
        "\t\t\tfor child: Node in layer.get_children():\n"
        "\t\t\t\tif child is AshLoadingScreen and not child.done: return true\n"
        "\treturn false\n\n"
        "func ration_frame(tag:String, expected:Vector2i) -> void:",
    )
    source = replace_once(source, '\tprint("RATION_COLD_DENIED ', '\tawait ration_pair("cold-return")\n\tprint("RATION_COLD_DENIED ')
    source = replace_once(
        source,
        'img!=null and img.get_size()==expected and img.save_png',
        'img!=null and img.get_size()==expected and is_equal_approx(root.scaling_3d_scale, 1.0) and img.save_png',
    )
    return replace_once(
        source,
        '\tawait ration_frame(tag+"-720",Vector2i(1280,720))\n'
        '\tawait ration_frame(tag+"-1080",Vector2i(1920,1080))\n'
        '\troot.size=Vector2i(1280,720)',
        f'\tawait ration_frame(tag+"-{height}", Vector2i({width}, {height}))',
    )


def capture(args: argparse.Namespace) -> None:
    donor = args.saves.resolve(strict=True)
    with args.receipt.open(encoding="utf-8-sig", newline="") as stream:
        earned = {row["Path"].replace("\\", "/").rsplit("/", 1)[-1]: row["Hash"].lower() for row in csv.DictReader(stream)}
    hashes = {name: digest((donor / name).read_bytes()) for name in SAVES}
    if any(earned.get(name) != value for name, value in hashes.items()):
        raise ValueError("The I–V inputs must match the earned journey receipt")

    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    width = 1280 if args.height == 720 else 1920
    driver = install_driver(ROOT / ".agent-work" / ("gharoth-fork-" + uuid4().hex), width, args.height)
    checkpoint = None
    results = {}
    for mode in ("direct", "optional", "cold-active"):
        trial = output / mode
        profile = trial / "profile"
        data = profile / ("Godot" if os.name == "nt" else "godot") / "app_userdata" / "ASH REQUIEM"
        data.mkdir(parents=True)
        (profile / ".ash-part1-test").touch()
        for name in SAVES:
            shutil.copyfile(donor / name, data / name)
        if mode == "cold-active":
            if checkpoint is None:
                raise RuntimeError("The repaired route did not earn its checkpoint")
            shutil.copyfile(checkpoint, data / VI_SAVE)
        log = run_godot(
            [args.godot, "--path", str(ROOT), "--rendering-method", "gl_compatibility", "--audio-driver", "Dummy",
             "--single-threaded-scene", "--fixed-fps", "60", "--resolution", f"{width}x{args.height}",
             "--script", driver, "--", f"mode={mode}", "seed=1", f"pics={trial.as_posix()}"],
            isolated_environment(profile), trial / "run.log",
        )
        if "VI_VII_HANDOFF " not in log or "VI_DONE " not in log:
            raise RuntimeError(f"Gharoth did not complete and hand off to VII in {mode}")
        if any(digest((data / name).read_bytes()) != value for name, value in hashes.items()):
            raise RuntimeError(f"The {mode} run modified an earned predecessor save")
        expected = ["cart-entry", "keeper"]
        if mode != "cold-active":
            expected.append("fork")
        else:
            expected.append("cold-return")
        if mode == "optional":
            expected += ["repair-prompt", "prompt", "line1", "line2"]
            checkpoint = profile / "earned-road.cfg"
            if not checkpoint.is_file() or "RATION_REAL_CHECKPOINT " not in log:
                raise RuntimeError("The repaired run did not write its earned checkpoint")
        if any(not (trial / f"{frame}-{args.height}.png").is_file() for frame in expected):
            raise RuntimeError(f"The {mode} run lacks a required native frame")
        results[mode] = {"run_sha256": digest((trial / "run.log").read_bytes()), "vi_save_sha256": digest((data / VI_SAVE).read_bytes())}
    (output / "receipt.json").write_text(json.dumps({
        "head": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
        "predecessors": hashes, "driver_origins": DRIVER_HASHES, "runs": results,
    }, indent=2), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, help="Godot 4.8 console executable")
    parser.add_argument("--saves", required=True, type=Path, help="Test-only directory containing earned I–V saves")
    parser.add_argument("--receipt", required=True, type=Path, help="Native journey SHA-256 CSV (Path,Hash)")
    parser.add_argument("--output", required=True, type=Path, help="New scratch capture directory")
    parser.add_argument("--height", type=int, choices=(720, 1080), default=720)
    capture(parser.parse_args())

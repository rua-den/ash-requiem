"""Compare R05 with an explicitly selected loam revision in real Gharoth frames.

Supply a test-only profile with five previously earned, acknowledged I–V saves
and its journey receipt. The runner copies only those five saves into a new
profile. It imports the worktree, uses the archived native input driver and
finishes the ordinary VI route. Outputs and imported assets stay local.
"""

import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
from uuid import uuid4
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[3]
SHADER = "game/campaign/gharoth/art/loam.gdshader"
R05 = "97299b34f723973cf6462b4f1dcf2e3d396f84f0"
BUNDLE = ROOT / "docs/campaign/endgame-r01/evidence/gharoth-ration-r03-independent/independent-native-ration.zip"
DRIVER_HASHES = {
    "menu_probe.gd": "0975565393f7ca5fc370ea09880ac36e0966dba114e41e5fe162581ed972b088",
    "bragor_journey.gd": "64bb27930796c925aed328d6e705a34c24c3ab1b99b38d09f1fb03d7a21e3d12",
    "qa_ration_observer.gd": "0495298f0bcd2aabdac358df7cfc59a67b1ec2e3435cd4c4fdd2784ef5c886b1",
}
SAVES = (
    "veyr_r03.cfg", "garden_r01.cfg", "morthis_r01.cfg", "bragor_r01.cfg", "nerissa_r01.cfg",
)


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def load_shader(commit: str) -> bytes:
    return subprocess.check_output(["git", "show", f"{commit}:{SHADER}"], cwd=ROOT)


def replace_once(source: str, needle: str, replacement: str) -> str:
    if source.count(needle) != 1:
        raise ValueError(f"Archived harness changed at {needle!r}")
    return source.replace(needle, replacement, 1)


def install_driver(directory: Path) -> str:
    harness_path = "res://" + directory.relative_to(ROOT).as_posix()
    directory.mkdir(parents=True, exist_ok=False)
    with ZipFile(BUNDLE) as archive:
        for name, expected in DRIVER_HASHES.items():
            original = archive.read("harness/" + name)
            if digest(original) != expected:
                raise ValueError(f"Independent driver SHA changed: {name}")
            source = original.decode().replace("res://.agent-work/independent", harness_path)
            if name == "qa_ration_observer.gd":
                source = add_capture_hooks(source)
            (directory / name).write_text(source, encoding="utf-8")
    return harness_path + "/qa_ration_observer.gd"


def add_capture_hooks(source: str) -> str:
    source = replace_once(
        source,
        "const Grove :=",
        'const Frames := preload("res://tests/tools/capture/gharoth_loam_frames.gd")\n'
        "var frames := Frames.new()\nconst Grove :=",
    )
    source = replace_once(
        source,
        '\tPlaytestLogger.log_dir="user://qa_playtests"',
        '\tchk(not FileAccess.file_exists(GharothChapter.save_path), "fresh VI without an existing VI save")\n'
        '\tif errors:\n\t\tquit(1)\n\t\treturn\n'
        '\tIsolatedUserConfig.begin("gharoth_loam")\n'
        '\tGameSettings.set_display({"render_scale": 1.0})\n'
        '\tGameSettings.set_camera_zoom(AshCombatCamera.ZOOM_DEFAULT)\n'
        '\tPlaytestLogger.log_dir="user://qa_playtests"',
    )
    source = replace_once(
        source,
        "\t\tvar room:int=rr.run.rooms",
        "\t\tawait frames.observe(self, ar, rr, t, args)\n\t\tvar room:int=rr.run.rooms",
    )
    source = replace_once(
        source,
        "var miss_count := 0",
        'var miss_count := 0\nvar last_objective := ""',
    )
    source = replace_once(
        source,
        "\t\tif rr.flights!=last_flights:",
        '\t\tif rr._hint.text != last_objective:\n'
        '\t\t\tlast_objective = rr._hint.text\n'
        '\t\t\tprint("VI_OBJECTIVE tick=", t, " cuts=", rr.cuts.keys(), " hint=", last_objective)\n'
        "\t\tif rr.flights!=last_flights:",
    )
    return replace_once(
        source,
        "\t\t\tawait handoff_to_vii()",
        '\t\t\tchk(not frames.failed and frames.captures.size() == 2,"both requested live snapshots")\n'
        '\t\t\tvar metadata := FileAccess.open(str(args.pics).path_join("frames.json"), FileAccess.WRITE)\n'
        '\t\t\tmetadata.store_string(JSON.stringify(frames.captures, "\\t"))\n'
        "\t\t\tmetadata.close()\n\t\t\tawait handoff_to_vii()",
    )


def isolated_environment(home: Path) -> dict:
    env = os.environ.copy()
    env.update({key: home.as_posix() for key in ("HOME", "APPDATA", "XDG_DATA_HOME", "ASH_PART1_TEST_HOME")})
    return env


def run_godot(argv: list, env: dict, log: Path, *, editor: bool = False) -> str:
    with log.open("w", encoding="utf-8") as out:
        result = subprocess.run(argv, env=env, cwd=ROOT, stdout=out, stderr=subprocess.STDOUT, timeout=480)
    output = log.read_text(encoding="utf-8", errors="replace")
    error_pattern = r"^SCRIPT ERROR:" if editor else r"^(?:SCRIPT )?ERROR:"
    if result.returncode or re.search(error_pattern, output, re.MULTILINE):
        raise RuntimeError(f"Godot failed ({result.returncode}), see {log}")
    return output


def capture(args: argparse.Namespace) -> None:
    donor = args.saves.resolve(strict=True)
    lineage = args.receipt.resolve(strict=True)
    if not all((donor / name).is_file() for name in SAVES):
        raise ValueError("The donor must contain all five earned test-only I–V saves")
    hashes = {name: digest((donor / name).read_bytes()) for name in SAVES}
    with lineage.open(encoding="utf-8-sig", newline="") as stream:
        earned = {Path(row["Path"]).name: row["Hash"].lower() for row in csv.DictReader(stream)}
    if any(earned.get(name) != value for name, value in hashes.items()):
        raise ValueError("The donor saves do not match the earned journey manifest")
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    candidate = subprocess.check_output(["git", "rev-parse", "--verify", args.candidate + "^{commit}"], cwd=ROOT, text=True).strip()
    before, current = load_shader(R05), load_shader(candidate)
    candidate_label = digest(current)[:12]
    live = (ROOT / SHADER).read_bytes()
    if live.replace(b"\r\n", b"\n") != current:
        raise ValueError("Worktree loam does not match the exact candidate Git blob")
    before_path = output / "r05.gdshader"
    before_path.write_bytes(before)
    home = output / "profile"
    data = home / ("Godot" if os.name == "nt" else "godot") / "app_userdata" / "ASH REQUIEM"
    data.mkdir(parents=True)
    (home / ".ash-part1-test").touch()
    for name in SAVES:
        shutil.copyfile(donor / name, data / name)
    manifest = {
        "revision": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
        "r05_sha256": digest(before),
        "candidate_revision": candidate,
        "candidate_sha256": digest(current),
        "candidate_label": candidate_label,
        "engine": subprocess.check_output([args.godot, "--version"], text=True).strip(),
        "donor": str(donor),
        "lineage": str(lineage),
        "lineage_sha256": digest(lineage.read_bytes()),
        "predecessor_sha256": hashes,
        "driver_origins": DRIVER_HASHES,
    }
    receipt = output / "capture-receipt.json"
    receipt.write_text(json.dumps(manifest, indent=2))
    driver = install_driver(ROOT / ".agent-work" / ("gharoth-loam-" + uuid4().hex))
    argv = [args.godot, "--path", str(ROOT), "--audio-driver", "Dummy"]
    run_godot(argv + ["--headless", "--editor", "--import"], isolated_environment(output / "editor"), output / "import.log", editor=True)
    route = run_godot(
        argv + [
            "--rendering-method", "gl_compatibility", "--fixed-fps", "60", "--single-threaded-scene",
            "--resolution", "1280x720", "--position", "0,0", "--script", driver, "--",
            "mode=direct", "seed=1", f"pics={output.as_posix()}", f"baseline_loam={before_path.as_posix()}",
            f"candidate_label={candidate_label}",
        ],
        isolated_environment(home), output / "route.log",
    )
    if not re.search(r"^VI_VII_HANDOFF .* errors=0$", route, re.MULTILINE):
        raise RuntimeError("The real VI Results never confirmed the VII handoff")
    if {name: digest((data / name).read_bytes()) for name in SAVES} != hashes:
        raise RuntimeError("Capture modified a predecessor save")
    frames = sorted(output.glob("*.png"))
    if len(frames) != 24 or not (output / "frames.json").is_file() or not (data / "gharoth_r01.cfg").is_file():
        raise RuntimeError("Capture is incomplete: expected 24 native images and actual VI completion")
    manifest["result"] = "VI_TO_VII_WITH_MATCHED_CAPTURES"
    manifest["frames_sha256"] = {path.name: digest(path.read_bytes()) for path in frames}
    manifest["route_sha256"] = digest((output / "route.log").read_bytes())
    manifest["gharoth_sha256"] = digest((data / "gharoth_r01.cfg").read_bytes())
    receipt.write_text(json.dumps(manifest, indent=2))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, help="Godot 4.8 console executable")
    parser.add_argument("--candidate", required=True, help="Git revision of the live candidate shader")
    parser.add_argument("--saves", required=True, type=Path, help="Test-only directory containing earned I–V saves")
    parser.add_argument("--receipt", required=True, type=Path, help="Native journey SHA-256 CSV (Path,Hash)")
    parser.add_argument("--output", required=True, type=Path, help="New scratch output directory")
    capture(parser.parse_args())

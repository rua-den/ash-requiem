"""Build the Windows release and zip it for playtesters.

Usage:
    python scripts/build_windows.py            # export + README-PLAY + zip
    python scripts/build_windows.py --no-zip   # export only

Output: build/windows/AshRequiem.exe and build/AshRequiem-<version>-win64.zip.
Version is `config/version` in project.godot. Godot binary: $GODOT_BIN, else the console build under D:/stu/gd.
Exit code is non-zero when templates are missing or the export fails.
"""
from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_GODOT = "D:/stu/gd/Godot/Godot_v4.8-stable_win64_console.exe"
PRESET = "Windows Release"
# Licence files that ship beside the exe. The engine one comes from scripts/generate_engine_notices.gd.
NOTICE_FILES = ("THIRD_PARTY_NOTICES.md", "GODOT_ENGINE_NOTICES.txt")
OUT_DIR = ROOT / "build" / "windows"
EXE = OUT_DIR / "AshRequiem.exe"
TEMPLATE_VERSION = "4.8.stable"
KEY_NAMES = {32: "Space", 4194305: "Esc", 4194306: "Tab", 4194309: "Enter", 4194325: "Shift", 4194326: "Ctrl",
             4194327: "Alt", 4194319: "Left", 4194320: "Up", 4194321: "Right", 4194322: "Down"}
PAD_BUTTONS = {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "L-stick", 8: "R-stick",
               9: "LB", 10: "RB", 11: "D-up", 12: "D-down", 13: "D-left", 14: "D-right"}
PAD_AXES = {0: "L-stick X", 1: "L-stick Y", 2: "R-stick X", 3: "R-stick Y", 4: "LT", 5: "RT"}
ACTION_LABELS = {"absorb_souls": "absorb souls", "target_lock": "target lock", "target_switch": "target switch",
                 "weapon_switch": "weapon switch", "character_ability": "character ability",
                 "heavy_attack": "heavy attack"}


def project_version() -> str:
    m = re.search(r'^config/version="([^"]+)"', (ROOT / "project.godot").read_text(encoding="utf-8"), re.M)
    if not m:
        sys.exit("project.godot has no config/version")
    return m.group(1)


def templates_dir() -> Path:
    appdata = os.environ.get("APPDATA")
    base = Path(appdata) / "Godot" if appdata else Path.home() / ".local/share/godot"
    return base / "export_templates" / TEMPLATE_VERSION


def keycode_name(code: int) -> str:
    if code in KEY_NAMES:
        return KEY_NAMES[code]
    if 32 <= code < 127:
        return chr(code).upper()
    return f"key {code}"


def prop(props: str, key: str) -> str | None:
    m = re.search(rf'"{key}":(-?[\d.]+)', props)
    return m.group(1) if m else None


def parse_controls() -> list[tuple[str, str]]:
    text = (ROOT / "project.godot").read_text(encoding="utf-8")
    sec = re.search(r"^\[input\]\n(.*?)(?=^\[)", text, re.M | re.S)
    rows = []
    for m in re.finditer(r"^(\w+)=\{(.*?)^\}", sec.group(1) if sec else "", re.M | re.S):
        name, body = m.groups()
        inputs = []
        for kind, props in re.findall(r"Object\((\w+),(.*?)\)", body, re.S):
            if kind == "InputEventKey":
                code = int(prop(props, "physical_keycode") or 0) or int(prop(props, "keycode") or 0)
                inputs.append(keycode_name(code))
            elif kind == "InputEventJoypadButton":
                idx = int(prop(props, "button_index") or 0)
                inputs.append("Pad " + PAD_BUTTONS.get(idx, f"button {idx}"))
            elif kind == "InputEventJoypadMotion":
                sign = "+" if float(prop(props, "axis_value") or 0) > 0 else "-"
                inputs.append(f"Pad {PAD_AXES.get(int(prop(props, 'axis') or 0), 'axis')} {sign}")
            elif kind == "InputEventMouseButton":
                inputs.append("Mouse " + (prop(props, "button_index") or "?"))
        rows.append((ACTION_LABELS.get(name, name.replace("_", " ")), ", ".join(inputs)))
    return rows


def readme_text(version: str) -> str:
    controls = "\n".join(f"  {a:<20}{k}" for a, k in parse_controls())
    return f"""ASH REQUIEM - Combat Lab {version}

HOW TO START
  Double-click AshRequiem.exe (Windows 10/11, 64-bit). No install needed.
  Pick the combat lab from the main menu. Keyboard or gamepad both work.
  Campaign: finishing Veyr unlocks Chapter II, the Garden.

CONTROLS (defaults)
{controls}

NOTES
  This is a playtest build. Please report anything that feels unfair or unreadable.
  Third-party licenses: THIRD_PARTY_NOTICES.md, GODOT_ENGINE_NOTICES.txt
"""


def main(argv: list[str]) -> int:
    godot = os.environ.get("GODOT_BIN", DEFAULT_GODOT)
    version = project_version()
    tdir = templates_dir()
    if not (tdir / "windows_release_x86_64.exe").exists():
        print(f"ERROR: Godot export templates {TEMPLATE_VERSION} not found in {tdir}", file=sys.stderr)
        print("Install: open the Godot editor > Editor > Manage Export Templates > Download and Install,\n"
              "or download Godot_v4.8-stable_export_templates.tpz from godotengine.org and use 'Install from File'.",
              file=sys.stderr)
        return 2
    if f'file_version="{version}"' not in (ROOT / "export_presets.cfg").read_text(encoding="utf-8"):
        print(f"warning: export_presets.cfg file_version differs from project.godot {version}", file=sys.stderr)

    shutil.rmtree(OUT_DIR, ignore_errors=True)
    OUT_DIR.mkdir(parents=True)
    # Import first so a fresh checkout has its .godot cache.
    subprocess.run([godot, "--headless", "--path", str(ROOT), "--import"], capture_output=True)
    proc = subprocess.run([godot, "--headless", "--path", str(ROOT), "--export-release", PRESET, str(EXE)],
                          capture_output=True, text=True, encoding="utf-8", errors="replace")
    out = proc.stdout + proc.stderr
    print("\n".join(l for l in out.splitlines() if "ERROR" in l or "WARNING" in l))
    if proc.returncode != 0 or not EXE.exists() or "ERROR" in out:
        print("ERROR: export failed", file=sys.stderr)
        return 1

    for name in NOTICE_FILES:
        shutil.copy(ROOT / name, OUT_DIR / name)
    (OUT_DIR / "README-PLAY.txt").write_text(readme_text(version), encoding="utf-8")
    print(f"exported {EXE} ({EXE.stat().st_size / 1e6:.1f} MB)")
    if "--no-zip" in argv:
        return 0
    zip_path = ROOT / "build" / f"AshRequiem-{version}-win64.zip"
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(OUT_DIR.iterdir()):
            z.write(f, f"AshRequiem/{f.name}")
    print(f"zip {zip_path} ({zip_path.stat().st_size / 1e6:.1f} MB)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

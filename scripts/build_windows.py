"""Build the Windows release and zip it for playtesters.

Usage:
    python scripts/build_windows.py            # export + README-PLAY + zip
    python scripts/build_windows.py --no-zip   # export only
    python scripts/build_windows.py --beta     # closed beta: no dev_roster, Kagari is earned in the campaign

Output: build/windows/AshRequiem.exe and build/AshRequiem-<version>-win64.zip
(--beta: build/windows-beta/ and build/AshRequiem-<version>-beta-win64.zip).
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
BETA_PRESET = "Windows Beta"
# The export feature that opens the whole roster (CharacterRegistry.dev_roster_enabled). Never in a beta build.
DEV_FEATURE = "dev_roster"
# Licence files that ship beside the exe. The engine one comes from scripts/generate_engine_notices.gd.
NOTICE_FILES = ("THIRD_PARTY_NOTICES.md", "GODOT_ENGINE_NOTICES.txt")
TEMPLATE_VERSION = "4.8.stable"
KEY_NAMES = {32: "Space", 4194305: "Esc", 4194306: "Tab", 4194309: "Enter", 4194325: "Shift", 4194326: "Ctrl",
             4194327: "Alt", 4194319: "Left", 4194320: "Up", 4194321: "Right", 4194322: "Down"}
PAD_BUTTONS = {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "L-stick", 8: "R-stick",
               9: "LB", 10: "RB", 11: "D-up", 12: "D-down", 13: "D-left", 14: "D-right"}
PAD_AXES = {0: "L-stick X", 1: "L-stick Y", 2: "R-stick X", 3: "R-stick Y", 4: "LT", 5: "RT"}
ACTION_LABELS = {"absorb_souls": "absorb souls", "target_lock": "target lock", "target_switch": "target switch",
                 "weapon_switch": "weapon switch", "character_ability": "ability / companion",
                 "heavy_attack": "heavy attack", "ultimate": "ultimate", "skill_1": "weapon skill 1", "skill_2": "weapon skill 2", "camera_zoom_in": "camera zoom in",
                 "camera_zoom_out": "camera zoom out", "ui_campaign_interact": "campaign interact"}
# Named constants of the actions game/settings/input_settings.gd registers at runtime (not in project.godot).
GODOT_KEYS = {"KEY_MINUS": "-", "KEY_EQUAL": "=", "KEY_G": "G"}
GODOT_PAD = {"JOY_BUTTON_DPAD_DOWN": 12}
# Stick directions that table gives as strings: "a<axis><sign>" (the game's pad_name_for).
GODOT_AXES = {'"a3-"': "R-stick up", '"a3+"': "R-stick down"}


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
    m = re.search(rf'"{key}":\s*(-?[\d.]+)', props)
    return m.group(1) if m else None


def parse_controls() -> list[tuple[str, str]]:
    text = (ROOT / "project.godot").read_text(encoding="utf-8")
    sec = re.search(r"^\[input\]\n(.*?)(?=^\[)", text, re.M | re.S)
    rows = []
    for m in re.finditer(r"^(\w+)=\{(.*?)^\}", sec.group(1) if sec else "", re.M | re.S):
        name, body = m.groups()
        if name.startswith("ui_"):  # menu navigation, not a control to learn
            continue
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
                axis = int(prop(props, "axis") or 0)
                if axis == 2:
                    inputs.append("Pad R-stick " + ("right" if sign == "+" else "left"))
                else:
                    inputs.append(f"Pad {PAD_AXES.get(axis, 'axis')} {sign}")
            elif kind == "InputEventMouseButton":
                inputs.append("Mouse " + (prop(props, "button_index") or "?"))
        rows.append((ACTION_LABELS.get(name, name.replace("_", " ")), ", ".join(inputs)))
    return rows + runtime_controls()


def runtime_controls() -> list[tuple[str, str]]:
    """Camera zoom and campaign interact, read from the RUNTIME_ACTIONS table so the sheet follows the game."""
    text = (ROOT / "game" / "settings" / "input_settings.gd").read_text(encoding="utf-8")
    table = re.search(r"^const RUNTIME_ACTIONS := \{\n(.*?)^\}", text, re.M | re.S)
    interact = re.search(r'^const CAMPAIGN_INTERACT_ACTION := "(\w+)"', text, re.M)
    rows = []
    for name, key, pad in re.findall(r'^\s*("\w+"|\w+): \[(\w+), ("a\d+[+-]"|\w+)\]', table.group(1) if table else "", re.M):
        action = name.strip('"') if name.startswith('"') else interact.group(1)
        pad_name = GODOT_AXES.get(pad) or PAD_BUTTONS.get(GODOT_PAD.get(pad, -1))
        if key not in GODOT_KEYS or pad_name is None:
            sys.exit(f"build_windows.py has no name for {action}'s default {key} / {pad}")
        rows.append((ACTION_LABELS.get(action, action), f"{GODOT_KEYS[key]}, Pad {pad_name}"))
    if len(rows) != 3:
        sys.exit("build_windows.py could not read RUNTIME_ACTIONS from input_settings.gd")
    return rows


def preset_features(name: str) -> list[str]:
    """custom_features of the named preset in export_presets.cfg; exits when there is no such preset."""
    text = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    for block in re.split(r"^\[preset\.\d+\]$", text, flags=re.M)[1:]:
        if re.search(rf'^name="{re.escape(name)}"$', block, re.M):
            found = re.search(r'^custom_features="([^"]*)"$', block, re.M)
            return [f.strip() for f in found.group(1).split(",") if f.strip()] if found else []
    sys.exit(f"export_presets.cfg has no preset named {name}")


def readme_text(version: str, beta: bool = False) -> str:
    controls = "\n".join(f"  {a:<22}{k}" for a, k in parse_controls())
    build = "Closed Beta" if beta else "Playtest"
    kagari = ("  Kagari becomes playable after chapter VIII." if beta else
              "  Kagari is open in this playtest build. Until chapter VIII is cleared, her runs\n"
              "  do not count towards Cinders, Mastery or records.")
    return f"""ASH REQUIEM - {build} {version}

HOW TO START
  Double-click AshRequiem.exe (Windows 10/11, 64-bit). No install needed.
  Keyboard or gamepad both work. Esc pauses; F1 shows the controls in game.
  There is no restart key: in the Tutorial and the Lab, restart from the pause menu (Esc / Pad Start).

WHAT TO PLAY
  CAMPAIGN is Part I, start to end: I Veyr, II The Garden, III Morthis, IV The Foundry,
  V The Forgetting Sea, VI The Flesh Forest, VII The Night Kingdom, VIII The First Abyss
  and the Finale, The Ash Throne. Each chapter opens when the one before it is finished.
  After the Finale, New Game+ starts Part I again.
  TUTORIAL teaches the buttons. ENTER LAB, 3-WAVE CHALLENGE and ENDLESS are pure combat.
{kagari}

CONTROLS (defaults)
{controls}

ULTIMATE
  Varied attacks, Issen and absorbed souls fill Demon Energy. When it is full, the ultimate
  button (V, Pad D-left) strikes everything around you once.

WEAPON SKILLS
  Each weapon has two skills on their own cooldowns (; and P, Pad right stick left / right).
  Switching weapon switches the pair, and a stowed weapon's cooldown keeps running.

LOGS AND FEEDBACK
  Please report anything that feels unfair or unreadable, and attach the logs.
  The FEEDBACK & LOGS page on the title screen opens both folders:
    %APPDATA%\\Godot\\app_userdata\\ASH REQUIEM\\playtest_logs   (user://playtest_logs)
    %APPDATA%\\Godot\\app_userdata\\ASH REQUIEM\\logs\\godot.log (user://logs/godot.log)
  Paste %APPDATA% into the Explorer address bar to get there.
  Before sending, open the files and check them: paths in them can contain your Windows account name.

NOTES
  Third-party licenses: THIRD_PARTY_NOTICES.md, GODOT_ENGINE_NOTICES.txt
"""


def main(argv: list[str]) -> int:
    godot = os.environ.get("GODOT_BIN", DEFAULT_GODOT)
    version = project_version()
    beta = "--beta" in argv
    preset = BETA_PRESET if beta else PRESET
    if beta and DEV_FEATURE in preset_features(BETA_PRESET):
        print(f"ERROR: the {BETA_PRESET} preset carries {DEV_FEATURE}; a beta build must not", file=sys.stderr)
        return 1
    out_dir = ROOT / "build" / ("windows-beta" if beta else "windows")
    exe = out_dir / "AshRequiem.exe"
    tdir = templates_dir()
    if not (tdir / "windows_release_x86_64.exe").exists():
        print(f"ERROR: Godot export templates {TEMPLATE_VERSION} not found in {tdir}", file=sys.stderr)
        print("Install: open the Godot editor > Editor > Manage Export Templates > Download and Install,\n"
              "or download Godot_v4.8-stable_export_templates.tpz from godotengine.org and use 'Install from File'.",
              file=sys.stderr)
        return 2
    if f'file_version="{version}"' not in (ROOT / "export_presets.cfg").read_text(encoding="utf-8"):
        print(f"warning: export_presets.cfg file_version differs from project.godot {version}", file=sys.stderr)

    shutil.rmtree(out_dir, ignore_errors=True)
    out_dir.mkdir(parents=True)
    # Import first so a fresh checkout has its .godot cache.
    subprocess.run([godot, "--headless", "--path", str(ROOT), "--import"], capture_output=True)
    proc = subprocess.run([godot, "--headless", "--path", str(ROOT), "--export-release", preset, str(exe)],
                          capture_output=True, text=True, encoding="utf-8", errors="replace")
    out = proc.stdout + proc.stderr
    print("\n".join(l for l in out.splitlines() if "ERROR" in l or "WARNING" in l))
    if proc.returncode != 0 or not exe.exists() or "ERROR" in out:
        print("ERROR: export failed", file=sys.stderr)
        return 1

    for name in NOTICE_FILES:
        shutil.copy(ROOT / name, out_dir / name)
    (out_dir / "README-PLAY.txt").write_text(readme_text(version, beta), encoding="utf-8")
    print(f"exported {exe} ({exe.stat().st_size / 1e6:.1f} MB)")
    if "--no-zip" in argv:
        return 0
    zip_path = ROOT / "build" / f"AshRequiem-{version}{'-beta' if beta else ''}-win64.zip"
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(out_dir.iterdir()):
            z.write(f, f"AshRequiem/{f.name}")
    print(f"zip {zip_path} ({zip_path.stat().st_size / 1e6:.1f} MB)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

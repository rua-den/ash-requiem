"""Provenance scan of what actually ships: list the assets inside the exported pack and match each one to a record.

Usage:
    python scripts/scan_provenance.py build/AshRequiem-<version>-win64.zip     # release zip (also checks notices)
    python scripts/scan_provenance.py build/windows/AshRequiem.exe            # or an exe / pck
    python scripts/scan_provenance.py <path> --list                            # print every asset with its record

A record is a row with a licence in docs/asset_manifest.csv, or an entry in RECORDS below whose document still
says so. The script never guesses a licence: an asset that matches neither is UNRECORDED.

Exit code: 0 everything has a record and the required notices ship, 1 findings, 2 unreadable input.
"""
from __future__ import annotations

import csv
import fnmatch
import struct
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NOTICES = "THIRD_PARTY_NOTICES.md"
ENGINE_NOTICES = "GODOT_ENGINE_NOTICES.txt"  # written by scripts/generate_engine_notices.gd
# Compiled project code and scenes; everything else in the pack counts as an asset.
NOT_ASSETS = (".gd", ".gdc", ".uid", ".tscn", ".tres", ".scn", ".gdshader", ".gdshaderinc")
# pattern, document that records it, text that must be in that document, short basis
RECORDS = [
    ("game/audio/*.wav", "game/audio/tools/generate_audio.py", "no third-party audio", "project generator"),
    ("game/campaign/plates/*", "image/PROVENANCE.md", "ChatGPT ImageGen", "generated; not in notices or manifest"),
    ("game/campaign/veyr/terrain/modules/*", "game/campaign/veyr/terrain/README.md",
     "original Veyr assets", "project Blender source; not in notices or manifest"),
    ("game/characters/models/kane_r4/*", NOTICES, "Kane R4", "notices + PROVENANCE.md"),
    ("game/characters/models/kagari_r34/*", NOTICES, "Kagari R34", "notices"),
    ("game/enemy/models/baked/*", NOTICES, "game/enemy/models/baked/", "notices (merged CC0 outfits)"),
    ("game/ui/art/ash_menu_background.webp", "tests/tools/capture/menu_background_capture.gd",
     "ash_menu_background.webp", "render of project scene"),
    ("game/ui/art/loadout/*", "tests/tools/capture/weapon_icon_capture.gd",
     "res://game/ui/art/loadout", "render of project rigs"),
    ("game/ui/branding/ash_requiem_icon.png", NOTICES, "ash_requiem_icon.png", "notices (provider terms)"),
    ("game/weapons/katana/vesper.glb", NOTICES, "Vesper", "notices + licence file"),
    ("game/weapons/gauntlets/moon.glb", NOTICES, "MOON", "notices + licence file"),
    ("game/weapons/bow/jupiter/*", NOTICES, "Jupiter", "notices (project use)"),
    ("game/weapons/chain_whip/mars/*", NOTICES, "Mars", "notices (project use)"),
    ("game/weapons/twin_blades/ember_rime_v5.glb", NOTICES, "Ember & Rime", "notices + licence file"),
    ("game/weapons/twin_blades/kane_ember_rime_blade_native.res",
     "game/weapons/twin_blades/kane_ember_rime_blade_native.PROVENANCE.md",
     "Original ASH game artwork", "project animation; not in notices or manifest"),
]


def read_pack(path: Path) -> tuple[list[str], dict[str, str]]:
    """Source paths in the pack, and the notices texts the zip carries (empty when the input is not a zip)."""
    notices: dict[str, str] = {}
    if path.suffix == ".zip":
        with zipfile.ZipFile(path) as archive:
            names = {Path(n).name: n for n in archive.namelist()}
            exe = next(n for n in archive.namelist() if n.endswith(".exe"))
            data = archive.read(exe)
            for name in (NOTICES, ENGINE_NOTICES):
                if name in names:
                    notices[name] = archive.read(names[name]).decode("utf-8")
    else:
        data = path.read_bytes()
    if data[-4:] == b"GDPC":  # embedded in an exe
        start = len(data) - 12 - struct.unpack_from("<Q", data, len(data) - 12)[0]
    else:
        start = 0
    magic, version = struct.unpack_from("<4sI", data, start)
    if magic != b"GDPC" or version < 3:
        raise ValueError(f"no Godot 4.5+ pack found (magic {magic!r}, format {version})")
    _file_base, directory = struct.unpack_from("<QQ", data, start + 24)
    at = start + directory
    count = struct.unpack_from("<I", data, at)[0]
    at += 4
    found = set()
    for _ in range(count):
        length = struct.unpack_from("<I", data, at)[0]
        name = data[at + 4:at + 4 + length].rstrip(b"\0").decode("utf-8")
        at += 4 + length + 8 + 8 + 16 + 4  # offset, size, md5, flags
        found.add(name.removeprefix("res://").removesuffix(".import").removesuffix(".remap"))
    assets = sorted(n for n in found
                    if not n.startswith(".godot/") and n != "project.binary" and not n.endswith(NOT_ASSETS))
    return assets, notices


def main(argv: list[str]) -> int:
    paths = [a for a in argv if not a.startswith("--")]
    if len(paths) != 1:
        print(__doc__, file=sys.stderr)
        return 2
    path = Path(paths[0])
    try:
        assets, shipped = read_pack(path)
    except (OSError, ValueError, StopIteration, struct.error, zipfile.BadZipFile) as error:
        print(f"ERROR: cannot read {path.name}: {error}", file=sys.stderr)
        return 2
    with (ROOT / "docs" / "asset_manifest.csv").open(encoding="utf-8", newline="") as handle:
        manifest = {row["path"]: row["license"].strip() for row in csv.DictReader(handle)}

    records: dict[str, str] = {}
    unrecorded = []
    for asset in assets:
        if manifest.get(asset):
            records[asset] = f"manifest: {manifest[asset]}"
            continue
        for pattern, document, needle, basis in RECORDS:
            source = ROOT / document
            if fnmatch.fnmatch(asset, pattern) and source.is_file() and needle in source.read_text(encoding="utf-8"):
                records[asset] = f"{document}: {basis}"
                break
        else:
            unrecorded.append(asset)

    findings = len(unrecorded)
    print(f"{path.name}: {len(assets)} assets, {len(records)} with a record, {len(unrecorded)} UNRECORDED")
    for asset in unrecorded:
        print(f"  UNRECORDED  {asset}")
    if "--list" in argv:
        for asset, basis in records.items():
            print(f"  ok  {asset}  [{basis}]")
    weak = [a for a, basis in records.items() if "not in notices or manifest" in basis]
    print(f"{len(weak)} recorded outside THIRD_PARTY_NOTICES.md and the manifest")

    in_checkout = {name: (ROOT / name).read_text(encoding="utf-8").replace("\r\n", "\n")
                   for name in (NOTICES, ENGINE_NOTICES) if (ROOT / name).is_file()}
    if path.suffix == ".zip":
        for name in (NOTICES, ENGINE_NOTICES):
            if name not in shipped:
                print(f"FINDING: {name} is not in the zip")
                findings += 1
            else:
                same = shipped[name].replace("\r\n", "\n") == in_checkout.get(name)
                print(f"{name} is in the zip; matches the checkout: {same}")
                findings += 0 if same else 1
    engine = (shipped if path.suffix == ".zip" else in_checkout).get(ENGINE_NOTICES, "")
    if "Godot Engine" not in engine or "Permission is hereby granted" not in engine:
        print("FINDING: the notices carry no Godot Engine (MIT) licence text")
        findings += 1
    notices = shipped.get(NOTICES) or in_checkout.get(NOTICES, "")
    if "docs/provenance.md" in notices and not (ROOT / "docs" / "provenance.md").is_file():
        print("FINDING: the notices point to docs/provenance.md, which does not exist")
        findings += 1
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

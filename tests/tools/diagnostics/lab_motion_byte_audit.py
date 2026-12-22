"""Verify the repacked R34 animation source against the owner-approved Lab increment.

Usage: python tests/tools/diagnostics/lab_motion_byte_audit.py /path/to/r34_motion_v1.bin
The referenced increment is in ash-asset-lab, not a second copy of the asset in this repo.
"""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import struct
import sys
import zlib

MODEL = Path(__file__).resolve().parents[3] / "game/characters/models/kagari_r34"
APPROVED_GLB = "0c07428c82648e6fa5b2177da16c06bed9ad05f1e9f8db625602e55422ba4aa9"


def audit(increment: Path) -> None:
    data = zlib.decompress(increment.read_bytes())
    (prefix_len,) = struct.unpack_from("<I", data)
    prefix = data[4 : 4 + prefix_len]
    (json_len,) = struct.unpack_from("<I", prefix, offset=12)
    lab = json.loads(prefix[20 : 20 + json_len])
    game = json.loads((MODEL / "motion.gltf").read_text(encoding="utf-8"))
    if len(lab["animations"]) != 55 or lab["animations"] != game["animations"] or lab["accessors"] != game["accessors"]:
        raise ValueError("Animation channels, samplers or accessors differ from the 55 source clips")
    parts = [(MODEL / buf["uri"]).read_bytes() for buf in game["buffers"]]
    scene_payload = bytearray(lab["buffers"][0]["byteLength"])
    for src, dst in zip(lab["bufferViews"], game["bufferViews"], strict=True):
        old = src.get("byteOffset", 0)
        new = dst.get("byteOffset", 0)
        size = src["byteLength"]
        part = parts[dst["buffer"]]
        if dst["byteLength"] != size or new + size > len(part) or old + size > len(scene_payload):
            raise ValueError("Buffer view does not fit original Lab byte layout")
        scene_payload[old : old + size] = part[new : new + size]
    added_tracks = data[4 + prefix_len :]
    digest = hashlib.sha256(prefix + scene_payload).hexdigest()
    if not added_tracks or scene_payload[-len(added_tracks) :] != added_tracks or digest != APPROVED_GLB:
        raise ValueError(f"Binary data differs from the Lab master (reconstructed SHA-256: {digest})")
    print(f"55 Lab animations, including new R34 motions, match byte for byte. GLB SHA-256: {digest}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    audit(Path(sys.argv[1]))

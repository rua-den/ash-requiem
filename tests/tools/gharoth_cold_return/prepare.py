#!/usr/bin/env python3
"""Copy observers to ignored scratch and authenticate existing IV/V adapters. Never copy any archive save."""
from pathlib import Path
import hashlib
import json
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[3]
HERE = Path(__file__).resolve().parent
W = ROOT / ".agent-work"
for d in [W / "10c", W / "cart", W / "cart/focus", W / "independent"]:
    d.mkdir(parents=True, exist_ok=True)
(W / ".gdignore").touch()
for f in ["cold_return.gd", "cart-prep.gd", "run_focus.sh", "run_prep.sh"]:
    shutil.copyfile(HERE / f, W / "cart/focus" / f)
shutil.copyfile(HERE / "prefix_i_ii.sh", W / "10c/prefix.sh")
shutil.copyfile(HERE / "prefix_iii_v.sh", W / "cart/prefix.sh")
spec = json.loads((ROOT / "tests/tools/part1_journey/frozen_chain.json").read_text())
for name in ["menu_probe.gd", "bragor_journey.gd", "iv_v_handoff.gd", "v_vi_handoff.gd"]:
    path, expected = spec["bundle_members"][name]
    with zipfile.ZipFile(ROOT / path) as z:
        data = z.read("harness/" + name)
    assert hashlib.sha256(data).hexdigest() == expected, name
    if name in spec["world_interact_sha256"]:
        data = data.replace(b"tap(KEY_ENTER)", b"tap(KEY_G)").replace(b"input_edge(KEY_ENTER,", b"input_edge(KEY_G,")
        assert hashlib.sha256(data).hexdigest() == spec["world_interact_sha256"][name], name
    if name == "iv_v_handoff.gd":
        old = b"\t\t\tvar goal:=Vector3(0,0,-9 if rz==0 else -22 if rz==1 else -32 if not rr.run.mark_seen else -44)\n"
        new = old + b"\t\t\tif rz == 1: goal = Vector3(-3,0,-16) if pos.x > -2.3 else Vector3(-3,0,-23)\n"
        assert data.count(old) == 1
        data = data.replace(old, new)
        assert hashlib.sha256(data).hexdigest() == spec["billet_cradle_route_sha256"], name
    (W / "independent" / name).write_bytes(data)

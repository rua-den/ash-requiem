"""Verify actual native frames, distinct grayscale glyphs, and produce review contact sheets."""
from collections import Counter
from hashlib import sha256
from itertools import combinations
from pathlib import Path
import json
import os

from PIL import Image, ImageDraw

out = Path(os.environ["ASH_CAPTURE_DIR"])
d = json.loads((out / "frames.json").read_text())
assert d["sha"] == os.environ["PRODUCT_SHA"] and d["phase"] == os.environ["ASH_PHASE"]
assert d["display"] == "X11" and d["protected_saves_unchanged"] and d["godot"].startswith("4.8")
assert "llvmpipe" in (out / "x11-renderer.txt").read_text().lower()
frames = d["frames"]
expected = {"armory": 5, "picker": 10, "hud": 11, "story": 1}
dims = [(1024, 576), (1280, 720), (1920, 1080)]
assert Counter((f["surface"], f["width"], f["height"]) for f in frames) == Counter({
    (s, w, h): n for s, n in expected.items() for w, h in dims
})
assert len({f["name"] for f in frames}) == 81
for frame in frames:
    p = out / frame["name"]
    with Image.open(p) as img:
        assert img.format == "PNG" and img.size == (frame["width"], frame["height"]) and p.stat().st_size > 12000, p
        assert len(img.convert("RGB").resize((24, 24)).getcolors(576)) > 28, p
    frame["sha256"] = sha256(p.read_bytes()).hexdigest()
    g = frame["glyphs"]
    if d["phase"] == "before":
        assert not g, p
    else:
        assert len(g) >= 2, p
        for meta in g.values():
            x, y, w, h = meta["bounds_px"]
            assert w >= 10 and h >= 10 and 0 <= x < frame["width"] and 0 <= y < frame["height"], (p, meta)
for surface in expected:
    selection = [f for f in frames if f["surface"] == surface and f["height"] == 720]
    sheet = Image.new("RGB", (320 * min(3, len(selection)), 204 * ((len(selection) + 2) // 3)), "#211d24")
    draw = ImageDraw.Draw(sheet)
    for i, f in enumerate(selection):
        x, y = (i % 3) * 320, (i // 3) * 204
        with Image.open(out / f["name"]) as img:
            sheet.paste(img.convert("RGB").resize((320, 180), Image.Resampling.LANCZOS), (x, y))
        draw.text((x + 5, y + 184), f["state"], fill="white")
    sheet.save(out / ("review-" + surface + "-720.png"))
if d["phase"] == "after":
    ids = json.loads((out / "neutral-glyphs-order.json").read_text())
    assert len(ids) == len(set(ids)) == 16
    pic = Image.open(out / "neutral-glyphs-24u.png").convert("RGBA")
    assert pic.size == (96, 96)
    glyphs = [pic.crop((i % 4 * 24, i // 4 * 24, i % 4 * 24 + 24, i // 4 * 24 + 24)) for i in range(16)]
    silhouettes = {}
    for size in (16, 24):
        masks = []
        for tile in glyphs:
            data = tile.resize((size, size), Image.Resampling.LANCZOS).getdata()
            masks.append({i for i, (r, g, b, a) in enumerate(data) if a > 100 and min(r, g, b) > 100})
        assert all(len(mask) >= 12 for mask in masks)
        near = max((len(a & b) / len(a | b), i, j) for (i, a), (j, b) in combinations(enumerate(masks), 2))
        assert near[0] < 0.90, (size, ids[near[1]], ids[near[2]], near[0])
        silhouettes[str(size)] = {"nearest_iou": near[0], "pair": [ids[near[1]], ids[near[2]]], "ink_pixels": list(map(len, masks))}
    (out / "glyph-silhouette-proof.json").write_text(json.dumps(silhouettes, indent=2))
(out / "frames-verified.json").write_text(json.dumps(d, indent=2))
print("W5 NATIVE VERIFIED", d["phase"], d["sha"], len(frames), d["display"], d["renderer"])

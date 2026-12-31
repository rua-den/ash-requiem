"""Rebuild the combat VFX textures in game/vfx/textures from their downloaded sources.

Usage:
    python3 -I scripts/build_vfx_textures.py <folder holding unity/, xsxb/ and dino-brushstrokes/>

The sources and their licences are listed in the PROVENANCE.md beside each output folder. Needs Pillow and numpy.
The cracks in project/decal_2x2.png have no source: they are drawn here from a fixed seed.
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "game" / "vfx" / "textures"


def smooth(edge0: float, edge1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def radial(size: int) -> np.ndarray:
    y, x = np.mgrid[0:size, 0:size]
    return np.hypot(x - (size - 1) / 2, y - (size - 1) / 2) / (size / 2)


def flipbook(path: Path, grid: int, cell: int) -> Image.Image:
    """Lit smoke frames as grey + alpha. Grey is levelled to a mid value and bled under the transparent rim."""
    src = Image.open(path).convert("RGBA")
    out = Image.new("LA", (grid * cell, grid * cell), (0, 0))
    step = src.width / grid
    frames = []
    for row in range(grid):
        for col in range(grid):
            box = (round(col * step), round(row * step), round((col + 1) * step), round((row + 1) * step))
            rgba = np.asarray(src.crop(box).resize((cell, cell), Image.Resampling.LANCZOS)).astype(np.float32) / 255.0
            grey = rgba[..., :3] @ np.array([0.299, 0.587, 0.114], np.float32)
            frames.append((col, row, grey, rgba[..., 3]))
    weight = sum(a.sum() for *_, a in frames)
    mean = sum((g * a).sum() for _, _, g, a in frames) / weight
    for col, row, grey, alpha in frames:
        grey = np.clip(0.5 + (grey - mean) * 1.15, 0.0, 1.0)
        solid = Image.fromarray((grey * alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))
        cover = Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))
        bled = np.asarray(solid).astype(np.float32) / np.maximum(np.asarray(cover).astype(np.float32), 1.0)
        grey = np.where(alpha > 0.04, grey, np.clip(bled, 0.0, 1.0))
        alpha = alpha * smooth(1.0, 0.86, radial(cell))  # nothing touches a cell's border
        tile = np.dstack([grey, alpha])
        out.paste(Image.fromarray((tile * 255 + 0.5).astype(np.uint8), "LA"), (col * cell, row * cell))
    return out


def mask(path: Path, size: int, black: float, gamma: float, fade: bool) -> Image.Image:
    im = Image.open(path)
    if im.mode == "RGBA":
        flat = Image.new("RGBA", im.size, (0, 0, 0, 255))
        flat.alpha_composite(im)
        im = flat
    a = np.asarray(im.convert("L").resize((size, size), Image.Resampling.LANCZOS)).astype(np.float32) / 255.0
    a = np.clip((a - black) / (1.0 - black), 0.0, 1.0) ** gamma
    if fade:
        a *= smooth(0.99, 0.88, radial(size))
    return Image.fromarray((a * 255 + 0.5).astype(np.uint8), "L")


def brush(folder: Path, number: int, turn: float, size: tuple[int, int], pad: float) -> Image.Image:
    """A scanned ink stroke's alpha, turned to run along +x, trimmed and fitted into `size`."""
    im = Image.open(folder / f"brush{number:03d}.png").convert("RGBA").getchannel("A")
    im = im.rotate(turn, Image.Resampling.BICUBIC, expand=True)
    im = im.crop(im.point(lambda v: 255 if v > 24 else 0).getbbox())
    inner = (int(size[0] * (1.0 - pad * 2)), int(size[1] * (1.0 - pad * 2)))
    out = Image.new("L", size, 0)
    out.paste(im.resize(inner, Image.Resampling.LANCZOS), ((size[0] - inner[0]) // 2, (size[1] - inner[1]) // 2))
    return out


def square_brush(folder: Path, number: int, turn: float, size: int) -> Image.Image:
    """The same, keeping the stroke's proportions inside a square."""
    im = Image.open(folder / f"brush{number:03d}.png").convert("RGBA").getchannel("A")
    im = im.rotate(turn, Image.Resampling.BICUBIC, expand=True)
    im = im.crop(im.point(lambda v: 255 if v > 24 else 0).getbbox())
    scale = size * 0.94 / max(im.size)
    im = im.resize((max(int(im.width * scale), 1), max(int(im.height * scale), 1)), Image.Resampling.LANCZOS)
    out = Image.new("L", (size, size), 0)
    out.paste(im, ((size - im.width) // 2, (size - im.height) // 2))
    return out


def fbm(rng: np.random.Generator, size: int, base: int, octaves: int) -> np.ndarray:
    total = np.zeros((size, size), np.float32)
    amp, norm = 1.0, 0.0
    for o in range(octaves):
        cells = base << o
        grid = Image.fromarray((rng.random((cells, cells)) * 255).astype(np.uint8), "L")
        total += amp * np.asarray(grid.resize((size, size), Image.Resampling.BICUBIC)).astype(np.float32) / 255.0
        norm += amp
        amp *= 0.55
    return total / norm


def cracks(seed: int, size: int = 512) -> Image.Image:
    """One broken-floor decal: R crack lines, G scorch, B the heat left inside the cracks."""
    rnd = random.Random(seed)
    big = size * 3
    img = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(img)
    centre = big / 2

    def walk(x: float, y: float, heading: float, reach: float, width: float, depth: int) -> None:
        travelled = 0.0
        while travelled < reach:
            step = rnd.uniform(0.025, 0.06) * big
            heading += rnd.uniform(-0.55, 0.55)
            # Pull back toward the outward direction so a crack runs away from the blow.
            outward = math.atan2(y - centre, x - centre) if (x, y) != (centre, centre) else heading
            heading += math.remainder(outward - heading, math.tau) * 0.45
            nx, ny = x + math.cos(heading) * step, y + math.sin(heading) * step
            if math.hypot(nx - centre, ny - centre) > big * 0.47:
                return
            w = max(2.0, width * (1.0 - travelled / reach) ** 0.8)
            draw.line((x, y, nx, ny), fill=255, width=int(w))
            draw.ellipse((nx - w / 2, ny - w / 2, nx + w / 2, ny + w / 2), fill=255)
            x, y = nx, ny
            travelled += step
            if depth < 2 and rnd.random() < 0.34:
                walk(x, y, heading + rnd.choice((-1, 1)) * rnd.uniform(0.6, 1.3),
                     (reach - travelled) * rnd.uniform(0.35, 0.7), w * 0.6, depth + 1)

    spokes = 8
    for i in range(spokes):
        a = math.tau * i / spokes + rnd.uniform(-0.28, 0.28)
        walk(centre, centre, a, rnd.uniform(0.22, 0.5) * big, rnd.uniform(14, 24), 0)
    # Short broken chords around the middle: slabs that lifted.
    for _ in range(9):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.07, 0.19) * big
        span = rnd.uniform(0.35, 0.8)
        pts = [(centre + math.cos(a + span * k / 3) * r * rnd.uniform(0.88, 1.12),
                centre + math.sin(a + span * k / 3) * r * rnd.uniform(0.88, 1.12)) for k in range(4)]
        draw.line(pts, fill=230, width=rnd.randint(4, 8), joint="curve")

    lines = np.asarray(img.resize((size, size), Image.Resampling.LANCZOS)).astype(np.float32) / 255.0
    glow = np.asarray(img.resize((size, size), Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(5))).astype(np.float32) / 255.0
    r = radial(size)
    heat = np.clip(lines * 0.85 + glow * 0.45, 0.0, 1.0) * smooth(0.66, 0.04, r)
    rng = np.random.default_rng(seed)
    noise = fbm(rng, size, 8, 4)
    y, x = np.mgrid[0:size, 0:size]
    ang = (np.arctan2(y - size / 2, x - size / 2) / math.tau + 0.5) % 1.0
    ray_strip = fbm(rng, size, 24, 2)[3]
    rays = ray_strip[(ang * (size - 1)).astype(int)]
    edge = 0.34 + (rays - 0.5) * 0.9 + (noise - 0.5) * 0.55
    scorch = smooth(0.2, -0.22, r - edge) * np.clip(0.25 + noise * 1.2, 0.0, 1.0)
    scorch *= smooth(0.98, 0.8, r)
    rgb = np.dstack([lines * smooth(0.98, 0.85, r), scorch, heat])
    return Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    src = Path(sys.argv[1])
    unity, xsxb = src / "unity", src / "xsxb"
    (OUT / "unity").mkdir(parents=True, exist_ok=True)
    (OUT / "xsxb").mkdir(parents=True, exist_ok=True)
    (OUT / "project").mkdir(parents=True, exist_ok=True)
    (OUT / "mixed").mkdir(parents=True, exist_ok=True)
    (OUT / "dino").mkdir(parents=True, exist_ok=True)
    flipbook(unity / "Explosion01-light-nofire-flipbooks" / "Explosion01-light-nofire_5x5.tga", 5, 192).save(
        OUT / "unity" / "puff_5x5.png", optimize=True)
    flipbook(unity / "WispySmoke01-flipbooks" / "WispySmoke01_8x8.tga", 8, 128).save(
        OUT / "unity" / "wisp_8x8.png", optimize=True)

    strokes = src / "dino-brushstrokes" / "x" / "grunge_brushes" / "grunge_brushes" / "increased_opacity"
    built = xsxb / "assets" / "parry" / "builtin_src"
    # Cells: thrown splash (+x), torn ash wisps, body burst, spatter (+x).
    atlas = Image.new("L", (1024, 1024), 0)
    atlas.paste(square_brush(strokes, 60, -18.0, 512), (0, 0))
    atlas.paste(mask(built / "smoke_ash_wisps.jpg", 512, 0.11, 1.1, True), (512, 0))
    atlas.paste(square_brush(strokes, 68, 0.0, 512), (0, 512))
    atlas.paste(square_brush(strokes, 100, -42.0, 512), (512, 512))
    atlas.save(OUT / "mixed" / "ink_2x2.png", optimize=True)
    pair = Image.new("L", (1024, 512), 0)
    pair.paste(brush(strokes, 43, -41.0, (1024, 256), 0.02), (0, 0))
    pair.paste(brush(strokes, 41, -3.0, (1024, 256), 0.02), (0, 256))
    pair.save(OUT / "dino" / "strokes_1x2.png", optimize=True)
    mask(xsxb / "examples" / "parry_fable" / "textures" / "star.png", 256, 0.015, 1.0, True).save(
        OUT / "xsxb" / "star.png", optimize=True)
    mask(xsxb / "test_bundle" / "textures" / "mask.png", 512, 0.0, 1.0, False).save(
        OUT / "xsxb" / "thread.png", optimize=True)
    mask(xsxb / "examples" / "fable" / "textures" / "mask.png", 256, 0.0, 1.0, False).save(
        OUT / "xsxb" / "noise.png", optimize=True)

    # Cells: two cracked floors (R lines, G scorch, B heat) and two ink stains (G only).
    sheet = Image.new("RGB", (1024, 1024))
    sheet.paste(cracks(5), (0, 0))
    sheet.paste(cracks(23), (512, 0))
    for x, (number, turn) in enumerate([(100, -42.0), (91, 40.0)]):
        blank = Image.new("L", (512, 512), 0)
        sheet.paste(Image.merge("RGB", (blank, square_brush(strokes, number, turn, 512), blank)), (x * 512, 512))
    sheet.save(OUT / "project" / "decal_2x2.png", optimize=True)
    for f in sorted(OUT.rglob("*.png")):
        print(f"{f.relative_to(OUT.parent.parent.parent).as_posix()}  {f.stat().st_size} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())

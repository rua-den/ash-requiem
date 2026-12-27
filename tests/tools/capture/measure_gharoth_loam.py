"""Measure matching Gharoth frames using Pillow 12+ and inspected 720p ROIs.

The regions JSON maps a snapshot name to named rectangles [x0,y0,x1,y1].
Names starting with floor are measured for spread. An optional hero and nearby
box measure separation. A bank box tests the unchanged surface. Coordinates
are scaled to the 1080p frame, and are only used at the 16.5 gameplay zoom.
"""

import argparse
import json
from pathlib import Path
from statistics import median

from PIL import Image, ImageChops


def luma(pixel: tuple[float, float, float]) -> float:
    red, green, blue = pixel
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue


def linear(value: int) -> float:
    channel = value / 255
    return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4


def linear_luma(pixel: tuple[int, int, int]) -> float:
    return luma(tuple(linear(channel) for channel in pixel))


def box_stats(image: Image.Image, box: tuple) -> dict:
    values = sorted(map(luma, image.crop(box).get_flattened_data()))
    lo, hi = (values[round((len(values) - 1) * q)] for q in (0.10, 0.90))
    return {"median": median(values), "p90_p10": hi - lo}


def measure_frame(image: Image.Image, boxes: dict, points: dict) -> dict:
    scale = image.height / 720
    result = {}
    for name, rect in boxes.items():
        box = tuple(round(edge * scale) for edge in rect)
        if not (0 <= box[0] < box[2] <= image.width and 0 <= box[1] < box[3] <= image.height):
            raise ValueError(f"Invalid {name} rectangle {box} for {image.size}")
        result[name] = box_stats(image, box)
    if "hero" in result and "nearby" in result:
        result["hero_separation"] = abs(result["hero"]["median"] - result["nearby"]["median"])
    if "guard" in result and "guard_ground" in result:
        result["guard_separation"] = abs(result["guard"]["median"] - result["guard_ground"]["median"])
    for label in ("wheel", "flank"):
        if label not in points:
            continue
        px, py = map(round, points[label]["pulse"])
        wx, wy = map(round, points[label]["wood"])
        radius = round(8 * scale)
        if not (radius <= px < image.width - radius and radius <= py < image.height - radius):
            continue
        if not (0 <= wx < image.width and 0 <= wy < image.height):
            continue
        sample = image.crop((px - radius, py - radius, px + radius + 1, py + radius + 1))
        peak = max(sample.get_flattened_data(), key=linear_luma)
        body = image.getpixel((wx, wy))
        result[label] = {
            "peak_rgb": peak, "wood_rgb": body,
            "contrast": (linear_luma(peak) + 0.05) / (linear_luma(body) + 0.05),
        }
    return result


def report(directory: Path, regions: dict) -> dict:
    frames = json.loads((directory / "frames.json").read_text())
    receipt = json.loads((directory / "capture-receipt.json").read_text())
    label = receipt.get("candidate_label", "r06")
    output = {}
    for tag, scene in frames.items():
        for key, points in scene["frames"].items():
            if not key.endswith("-z16.5"):
                continue
            with (
                Image.open(directory / f"{key}-r05.png") as original,
                Image.open(directory / f"{key}-{label}.png") as candidate,
            ):
                r05, r06 = original.convert("RGB"), candidate.convert("RGB")
            boxes = regions[tag]
            pair = {"r05": measure_frame(r05, boxes, points), label: measure_frame(r06, boxes, points)}
            if "bank" in boxes:
                box = tuple(round(edge * r05.height / 720) for edge in boxes["bank"])
                bank_difference = ImageChops.difference(r05.crop(box), r06.crop(box))
                pair["bank_changed_pixels"] = sum(any(pixel) for pixel in bank_difference.get_flattened_data())
            before, after = pair["r05"], pair[label]
            pair["floor_spread_reduction"] = {
                name: 1 - after[name]["p90_p10"] / value["p90_p10"]
                for name, value in before.items() if name.startswith("floor") and value["p90_p10"] > 0
            }
            if before.get("hero_separation", 0) > 0:
                pair["hero_separation_gain"] = after["hero_separation"] / before["hero_separation"] - 1
            pair["pulse_contrast_retained"] = {
                label: after[label]["contrast"] / before[label]["contrast"]
                for label in ("wheel", "flank") if label in before and label in after
            }
            output[key] = pair
    return output


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("regions", type=Path, help="JSON rectangles confirmed on both matched images")
    args = parser.parse_args()
    print(json.dumps(report(args.directory, json.loads(args.regions.read_text())), indent=2))

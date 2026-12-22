"""Offline consistency check for the Veyr R03 design packet. Python 3, stdlib only."""
import json
import re
from collections import Counter
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parent


def read(name):
    return (ROOT / name).read_text(encoding="utf-8")


def check():
    page = read("ASH_Veyr_R03.html")
    svg = read("ASH_Veyr_R03.svg")
    assert svg in page, "The GitHub preview differs from the HTML map"
    info = json.JSONDecoder().raw_decode(page.split("const info=", 1)[1])[0]
    xml = ET.fromstring(svg)
    data = json.loads(read("encounters.json"))
    groups = data["groups"]
    assert list(groups) == list(info) and len(groups) == 22
    actors = []
    for code, group in groups.items():
        node = xml.find(".//*[@id='m%s']" % code)
        circles = node.findall("{*}circle")
        kinds = [item.text for item in node.findall("{*}text")] or ["V"]
        assert len(group["actors"]) == len(circles) == len(kinds) == info[code][3] <= 3
        assert group["action"] == info[code][2]
        for actor, circle, kind in zip(group["actors"], circles, kinds):
            assert actor["kind"] == kind
            assert actor["uv"] == [int(circle.get(k)) for k in ("cx", "cy")]
            actors.append(actor)
    assert len(set(a["id"] for a in actors)) == len(actors) == 45
    assert Counter(a["kind"] for a in actors) == dict(G=31, C=7, S=5, H=1, V=1)
    for name, marker in data["landmarks"].items():
        u, v = marker["uv"]
        if name.startswith("CP"):
            assert f'M{u} {v-21}l20 21 -20 21 -20 -21Z' in svg
        else:
            assert f'x="{u-21}" y="{v-15}" width="42" height="31"' in svg
    assert len(data["landmarks"]) == 9
    seq = data["segments"]
    assert Counter(c for part in seq.values() for c in part) == Counter(groups.keys())
    for branch in ("A", "B", "AB", "BA"):
        for vault in (False, True):
            order = seq["start"] + seq[branch[0]] + seq["court"]
            if len(branch) > 1:
                order += seq[branch[1]][::-1]
            order += seq["forge"] + (seq["vault"] if vault else []) + seq["exit"]
            count = sum(len(groups[c]["actors"]) for c in order)
            assert count == 34 + (len(branch)-1)*8 + 3*int(vault)
            print(branch, "vault" if vault else "direct", count, "including boss")
    print("PASS: 22 packs / 45 unique actors / 5 checkpoints / 4 chests")


if __name__ == "__main__":
    check()

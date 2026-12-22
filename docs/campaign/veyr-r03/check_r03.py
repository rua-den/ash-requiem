"""Offline consistency check for the Veyr R03 design packet. Python 3, stdlib only."""
import json
from collections import Counter
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parent


def read(name):
    return (ROOT / name).read_text(encoding="utf-8")


def check():
    if not __debug__:
        raise RuntimeError("Run this checker without -O or PYTHONOPTIMIZE")
    page = read("ASH_Veyr_R03.html")
    svg = read("ASH_Veyr_R03.svg")
    assert svg in page, "The GitHub preview differs from the HTML map"
    info = json.JSONDecoder().raw_decode(page.split("const info=", 1)[1])[0]
    xml = ET.fromstring(svg)
    data = json.loads(read("encounters.json"))
    assert data["revision"] == "Veyr R03"
    assert data["legend"] == dict(G="grunt", C="caster", S="shield", H="heavy", V="varkhan", A="assassin"), "Roster mismatch"
    assert data["segments"] == {
        "start": ["01a", "01b", "02a", "02b"],
        "A": ["A1", "A2", "A3", "A4"],
        "B": ["B1", "B2", "B3", "B4"],
        "court": ["04a", "04b", "04c"],
        "forge": ["05a", "05b", "05c", "05d"],
        "vault": ["K"],
        "exit": ["05e", "06"],
    }, "Segment membership or order differs from R03"
    assert {k: v["requires"] for k, v in data["landmarks"].items()} == {
        "CP0": "opening complete or skipped", "CPR": "02b clear",
        "CP1": "04c clear", "CPX": "05b clear and machine stopped", "CP2": "05e clear",
        "T01": "Aqueduct accessible", "T02": "North Weir accessible", "T03": "K clear",
        "T04": "R05 ally and wheel latched",
    }, "Checkpoint or treasure gate mismatch"
    groups = data["groups"]
    assert list(groups) == list(info) and len(groups) == 22
    actors = []
    for code, group in groups.items():
        node = xml.find(".//*[@id='m%s']" % code)
        circles = node.findall("{*}circle")
        kinds = [item.text for item in node.findall("{*}text")] or ["V"]
        assert len(group["actors"]) == len(circles) == len(kinds) == info[code][3] <= 3
        assert group["action"] == info[code][2]
        assert group["label"] == info[code][0], code
        for index, (actor, circle, kind) in enumerate(zip(group["actors"], circles, kinds), 1):
            assert actor["id"] == f"Veyr.{code}.{index:02d}", (code, actor["id"])
            assert actor["kind"] == kind
            assert actor["uv"] == [int(circle.get(k)) for k in ("cx", "cy")]
            actors.append(actor)
    assert len(set(a["id"] for a in actors)) == len(actors) == 45
    assert Counter(a["kind"] for a in actors) == dict(G=28, A=3, C=7, S=5, H=1, V=1)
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

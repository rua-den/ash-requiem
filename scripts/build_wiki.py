"""Regenerate the data-driven regions of docs/wiki/index.html.

    python scripts/build_wiki.py

Replaces only text between <!--auto:NAME--> and <!--/auto:NAME--> markers
(timeline, numbers, smokes). Hand-written narrative is left untouched.
Uses commit subjects and dates only (no author data). Stdlib only.
"""
from __future__ import annotations

import html
import re
import subprocess
import sys
from collections import OrderedDict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PAGE = ROOT / "docs" / "wiki" / "index.html"
NOTABLE = re.compile(r"^(feat|merge|tune|perf)\b", re.I)
MAX_PER_DAY = 14


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True,
                          encoding="utf-8", check=True).stdout


def commits() -> list[tuple[str, str]]:
    out = git("log", "--reverse", "--format=%ad\t%s", "--date=short")
    rows = []
    for line in out.splitlines():
        date, _, subj = line.partition("\t")
        rows.append((date, subj.strip()))
    return rows


def timeline(rows: list[tuple[str, str]]) -> str:
    days: "OrderedDict[str, list[str]]" = OrderedDict()
    for d, s in rows:
        days.setdefault(d, []).append(s)
    parts = []
    for d, subs in days.items():
        notable = [s for s in subs if NOTABLE.match(s)] or subs[:6]
        shown = notable[:MAX_PER_DAY]
        lis = "".join(f"<li>{html.escape(s[:140])}</li>" for s in shown)
        more = len(notable) - len(shown)
        if more > 0:
            lis += f"<li class=dim>... và {more} commit đáng chú ý khác</li>"
        parts.append(
            f"<details class=day><summary><b>{d}</b> <span class=badge>{len(subs)} commit</span></summary><ul>{lis}</ul></details>")
    return "\n".join(parts)


def smokes() -> list[str]:
    return sorted(p.stem for p in (ROOT / "tests" / "playtest").glob("*_smoke.gd"))


def gd_lines() -> tuple[int, int]:
    files = [f for f in git("ls-files", "*.gd").splitlines() if f]
    total = tests = 0
    for f in files:
        try:
            n = sum(1 for _ in (ROOT / f).open(encoding="utf-8", errors="ignore"))
        except OSError:
            continue
        total += n
        if f.startswith("tests/"):
            tests += n
    return total, tests


def version() -> str:
    m = re.search(r'config/version="([^"]+)"', (ROOT / "project.godot").read_text(encoding="utf-8"))
    return m.group(1) if m else "?"


def godot_feature() -> str:
    m = re.search(r'config/features=PackedStringArray\("([^"]+)"', (ROOT / "project.godot").read_text(encoding="utf-8"))
    return m.group(1) if m else "?"


def numbers(rows: list[tuple[str, str]]) -> str:
    total, tests = gd_lines()
    days = len({d for d, _ in rows})
    items = [
        (str(len(rows)), "commit"),
        (f"{rows[0][0]} → {rows[-1][0]}", f"{days} ngày làm việc"),
        (str(len(smokes())), "playtest smoke (tests/playtest)"),
        (f"{total:,}", f"dòng GDScript ({tests:,} trong tests/)"),
        (version(), "phiên bản game (project.godot)"),
        (godot_feature(), "Godot engine"),
    ]
    cells = "".join(f"<div class=box><h4>{html.escape(a)}</h4><p>{html.escape(b)}</p></div>" for a, b in items)
    return f"<div class=grid4>{cells}</div>"


def smoke_list() -> str:
    names = smokes()
    return "<p class=dim>" + " · ".join(f"<code>{html.escape(n)}</code>" for n in names) + "</p>"


def replace(text: str, name: str, body: str) -> str:
    pat = re.compile(rf"(<!--auto:{name}-->).*?(<!--/auto:{name}-->)", re.S)
    if not pat.search(text):
        sys.exit(f"missing markers for {name}")
    return pat.sub(lambda m: f"{m.group(1)}\n{body}\n{m.group(2)}", text)


def main() -> None:
    rows = commits()
    text = PAGE.read_text(encoding="utf-8")
    text = replace(text, "timeline", timeline(rows))
    text = replace(text, "numbers", numbers(rows))
    text = replace(text, "smokes", smoke_list())
    PAGE.write_text(text, encoding="utf-8", newline="\n")
    print(f"wiki updated: {len(rows)} commits, {len(smokes())} smokes, {PAGE.stat().st_size} bytes")


if __name__ == "__main__":
    main()

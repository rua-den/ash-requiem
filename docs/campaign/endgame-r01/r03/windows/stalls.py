"""Summarize recorded A1000 combat stalls without running or modifying the game."""

import csv
import io
from itertools import groupby, pairwise
from pathlib import Path
from statistics import median
import tarfile

ROOT = Path(__file__).resolve().parent


def read_rows(archive, run, kind):
    name = f"{run}-live/base_standard_seed1_uncapped_{kind}.csv"
    with archive.extractfile(name) as raw:
        return list(csv.DictReader(io.TextIOWrapper(raw, encoding="utf-8-sig")))


def summarize(archive, run):
    frames = read_rows(archive, run, "frames")
    gpu = read_rows(archive, run, "gpu")
    for (group, attempt), batch in groupby(frames, lambda f: (f["group"], f["attempt"])):
        if group not in {"10d", "10e", "10f"}:
            continue
        rows = list(batch)
        start, end = (float(row["relative_s"]) for row in (rows[0], rows[-1]))
        load = [float(g["gpu_util_pct"]) for g in gpu if start <= float(g["relative_s"]) <= end]
        ms = [float(r["frame_ms"]) for r in rows]
        ticks = [int(r["physics_tick"]) for r in rows]
        peaks = [max(float(r[key]) for r in rows)
                 for key in ("last_physics_peak_ms", "last_process_peak_incl_draw_ms")]
        print(run, group, attempt, len(ms), f"{1000 * len(ms) / sum(ms):.2f}",
              sum(x >= 50 for x in ms), sum(x >= 100 for x in ms), f"{max(ms):.2f}",
              sum(b - a >= 4 for a, b in pairwise(ticks)), *(f"{p:.2f}" for p in peaks),
              len(load), median(load) if load else "n/a")


if __name__ == "__main__":
    print("run group attempt N fps >=50ms >=100ms max_ms tick_gaps>=4 physics_peak_ms process_peak_ms gpu_n load_pct")
    for file, order in (("measurements", "AC"), ("reverse", "CA")):
        print(file)
        with tarfile.open(ROOT / f"{file}.tar.gz") as source:
            for variant in order:
                summarize(source, variant)

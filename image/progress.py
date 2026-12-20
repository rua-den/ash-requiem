"""Count ready shots at the fetched production commit. Python 3, no dependencies."""
import argparse
from collections import Counter
from hashlib import sha256
import json
from pathlib import PurePosixPath
import subprocess


def read(ref, path):
    return subprocess.check_output(["git", "show", ref + ":" + path], stderr=subprocess.PIPE)


def verify(ref, shot):
    active = shot["active"]
    path = active["path"]
    expected = shot["target"].replace("_r01.webp", "_" + active["revision"] + ".webp")
    if path != expected or ".." in PurePosixPath(path).parts or active not in shot["history"]:
        return False
    data = read(ref, path)
    if data[:4] != b"RIFF" or data[8:12] != b"WEBP":
        return False
    record = json.loads(read(ref, active["record"]))
    return bool(record) and sha256(data).hexdigest() == active["sha256"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ref", nargs="?", default="origin/art/ash-story-p1")
    args = parser.parse_args()
    ref = subprocess.check_output(["git", "rev-parse", "--verify", args.ref + "^{commit}"], text=True).strip()
    shots = json.loads(read(ref, "image/manifest.json"))["shots"]
    if len(shots) != 61 or len({s["id"] for s in shots}) != 61:
        raise SystemExit("Expected 61 distinct IDs. Check manifest before reporting.")
    counts, groups = Counter(), Counter()
    invalid, remaining = [], []
    for s in shots:
        state = s["status"]
        if state == "ready":
            try:
                ok = verify(ref, s)
            except (KeyError, TypeError, ValueError, subprocess.CalledProcessError):
                ok = False
            if ok:
                groups[s["group"]] += 1
            else:
                invalid.append(s["id"])
                state = "invalid"
        counts[state] += 1
        if state != "ready":
            remaining.append(s["id"])
    n = counts["ready"]
    print(f"{ref} | {n}/61 ({n/61:.1%}) | remaining {61-n}")
    print(f"locks {groups['locks']}/6 | intro {groups['intro']}/12 | other {n-groups['locks']-groups['intro']}/43")
    print(dict(counts), "| next pending", remaining[:3], "| invalid", invalid)
    if invalid:
        raise SystemExit(1)


if __name__ == "__main__":
    main()

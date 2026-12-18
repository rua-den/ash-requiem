"""Export the experimental desktop-browser build without changing Windows.

Defaults to the checked-in Web Experimental preset and Godot 4.8 stable.
The selected Git commit is exported from a private temporary source snapshot,
not the invoking checkout. The output directory must not already exist. Serve the output over HTTP:
    python -m http.server --bind 127.0.0.1 --directory build/web 8080
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
PRESET = "Web Experimental"
ENGINE_VERSION = "4.8.stable"
REQUIRED = ("index.html", "index.js", "index.wasm", "index.pck")


def digest(path: Path) -> str:
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def git(*args: str) -> list[str]:
    return ["git", "-C", str(ROOT), *args]


def git_value(*args: str) -> str:
    return subprocess.check_output(git(*args), text=True).strip()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.getenv("GODOT_BIN", "godot"))
    parser.add_argument("--ref", default="HEAD", help="Git commit/ref to build; working-tree edits are not exported")
    parser.add_argument("--output", type=Path, default=ROOT / "build" / "web")
    args = parser.parse_args()
    binary = shutil.which(args.godot)
    if not binary:
        parser.error("Godot not found; set GODOT_BIN or pass --godot")
    output = args.output.resolve()
    if output.exists():
        parser.error(f"output already exists: {output}; choose a new output directory")

    probe = subprocess.check_output([binary, "--version"], text=True).strip()
    if not probe.startswith(ENGINE_VERSION + "."):
        parser.error(f"expected Godot {ENGINE_VERSION}, found {probe}")
    source_commit = git_value("rev-parse", "--verify", "--end-of-options", f"{args.ref}^{{commit}}")
    source_tree = git_value("rev-parse", f"{source_commit}^{{tree}}")
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".ash-web-", dir=output.parent) as temp_name:
        temp = Path(temp_name)
        archive = temp / "source.zip"
        source = temp / "source"
        staging = temp / "output"
        staging.mkdir()
        subprocess.run(git("archive", "--format=zip", "-o", str(archive), source_commit), check=True)
        with zipfile.ZipFile(archive) as zipped_source:
            zipped_source.extractall(source)
        if not ((source / "project.godot").is_file() and (source / "export_presets.cfg").is_file()):
            raise SystemExit(f"Git snapshot {source_commit} is missing the Godot project or export presets")
        base = [binary, "--headless", "--path", str(source)]
        subprocess.run([*base, "--import"], check=True)
        subprocess.run([*base, "--export-release", PRESET, str(staging / "index.html")], check=True)
        missing = [name for name in REQUIRED if not (staging / name).is_file() or not (staging / name).stat().st_size]
        if missing:
            raise SystemExit(f"Godot did not produce nonempty required files: {', '.join(missing)}")
        with (staging / "index.wasm").open("rb") as stream:
            if stream.read(8) != bytes.fromhex("0061736d01000000"):
                raise SystemExit("index.wasm is not a WebAssembly v1 module")
        with (staging / "index.pck").open("rb") as stream:
            if stream.read(4) != b"GDPC":
                raise SystemExit("index.pck is not a Godot resource pack")
        shutil.copyfile(source / "THIRD_PARTY_NOTICES.md", staging / "THIRD_PARTY_NOTICES.md")
        (staging / "GODOT-NOTICES.txt").write_text(
            "This build uses Godot Engine 4.8. License: https://godotengine.org/license\n"
            "Third-party copyright and license inventory for this engine release:\n"
            "https://github.com/godotengine/godot/blob/4.8-stable/COPYRIGHT.txt\n",
            encoding="utf-8",
        )
        files = {
            path.name: {"bytes": path.stat().st_size, "sha256": digest(path)}
            for path in sorted(staging.iterdir())
            if path.is_file()
        }
        (staging / "build-manifest.json").write_text(
            json.dumps(
                {
                    "engine": probe,
                    "preset": PRESET,
                    "source_mode": "git-archive",
                    "source_commit": source_commit,
                    "source_tree": source_tree,
                    "files": files,
                },
                indent=2,
            )
            + "\n",
            encoding="utf-8",
        )
        if output.exists():
            raise SystemExit(f"output appeared during export: {output}")
        staging.rename(output)
    print(f"Exported Web Experimental from {source_commit}: {output}")


if __name__ == "__main__":
    main()

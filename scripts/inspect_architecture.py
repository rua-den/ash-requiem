#!/usr/bin/env python3
"""Inventory tracked source and observable Godot dependencies for a Git revision."""
from __future__ import annotations

import argparse
import json
import re
import subprocess
from collections import Counter, defaultdict
from itertools import islice
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE_SUFFIXES = {".gd", ".gdshader", ".gdshaderinc", ".py", ".tscn", ".tres"}
ROOT_SOURCES = {"project.godot", "export_presets.cfg"}
GODOT_SUFFIXES = SOURCE_SUFFIXES - {".py"}
TOKEN = re.compile(
    r"""(?P<string>"{3}(?:\\.|(?!"{3})[\s\S])*"{3}|'{3}
            (?:\\.|(?!'{3})[\s\S])*'{3}|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*')
        |(?P<comment>\#[^\n]*)|(?P<name>[A-Za-z_]\w*)|(?P<newline>\n)""",
    re.VERBOSE,
)
GD_CLASS = re.compile(r"^class_name\s+(\w+)", re.MULTILINE)
RESOURCE_PATH = re.compile(r"""["']\*?res://([^"'\r\n]+)["']""")
AUTOLOAD = re.compile(r'^\s*(\w+)\s*=\s*"\*?res://([^"]+)"', re.MULTILINE)
RUNTIME_CALLS = re.compile(
    r"\b(?:call|callv|call_deferred|call_group|call_group_flags|has_method|Callable|"
    r"get_node|get_node_or_null|get_nodes_in_group|get_first_node_in_group|"
    r"load|preload|NodePath|connect|disconnect|emit_signal)\s*\("
    r"""|\.emit\s*\(|[$%][\w"']"""
)
LIMITS = (
    "Source scope: tracked Godot scripts, shaders, scenes, resources, Python tools, "
    "project/export configuration and GitHub workflow YAML. LOC counts physical lines.",
    "Edges use literal res:// references and lexical GDScript references to project "
    "class_name and autoload symbols. Shadowing can affect symbol matches.",
    "Fan-in/out counts distinct source files. Asset references and dependencies of "
    "Python or workflow code are outside the Godot graph.",
    "Signal hookups/emissions, lookups and dynamic calls are reported as sites. "
    "Their receivers, UID-only references and computed paths require runtime or manual analysis.",
)


def git(*args: str) -> bytes:
    return subprocess.check_output(["git", *args], cwd=ROOT)


def is_source(path: str) -> bool:
    suffix = Path(path).suffix
    return (
        suffix in SOURCE_SUFFIXES
        or path in ROOT_SOURCES
        or (path.startswith(".github/workflows/") and suffix in {".yaml", ".yml"})
    )


def module_of(path: str) -> str:
    parts = path.split("/")
    if len(parts) == 1:
        return "."
    if len(parts) > 2 and parts[0] in {"game", "tests", "spikes"}:
        return "/".join(parts[:2])
    return parts[0]


def source_texts(revision: str) -> dict[str, str]:
    paths = git("ls-tree", "-rz", "--name-only", revision).decode("utf-8").split("\0")
    return {path: git("show", f"{revision}:{path}").decode("utf-8")
            for path in paths if is_source(path)}


def mask_non_code(match: re.Match[str]) -> str:
    value = match.group()
    if match.lastgroup == "comment":
        return ""
    if match.lastgroup == "string":
        return value[0] + "\n" * value.count("\n") + value[-1]
    return value


def godot_dependencies(
    texts: dict[str, str],
) -> tuple[dict[tuple[str, str, str], set[int]], dict[str, list[dict[str, int | str]]]]:
    symbols: dict[str, set[str]] = defaultdict(set)
    for path, content in texts.items():
        if path.endswith(".gd"):
            for symbol in GD_CLASS.findall(content):
                symbols[symbol].add(path)
    project = texts.get("project.godot", "")
    autoload = project.partition("[autoload]")[2].partition("\n[")[0]
    for symbol, target in AUTOLOAD.findall(autoload):
        if target in texts:
            symbols[symbol].add(target)

    edges: dict[tuple[str, str, str], set[int]] = defaultdict(set)
    sites: dict[str, list[dict[str, int | str]]] = {}
    for path, content in texts.items():
        suffix = Path(path).suffix
        if suffix not in GODOT_SUFFIXES and path != "project.godot":
            continue
        if suffix == ".gd":
            line = 1
            for token in TOKEN.finditer(content):
                value = token.group()
                if token.lastgroup == "name":
                    for target in symbols.get(value, ()):
                        if target != path:
                            edges[path, target, "symbol"].add(line)
                elif token.lastgroup == "string":
                    for target in RESOURCE_PATH.findall(value):
                        if target in texts and target != path:
                            edges[path, target, "res_path"].add(line)
                line += value.count("\n")
            # Keep line numbers and quote markers while ignoring comment and string contents.
            code_lines = TOKEN.sub(mask_non_code, content).splitlines()
        else:
            code_lines = content.splitlines()
            for line, value in enumerate(code_lines, 1):
                for target in RESOURCE_PATH.findall(value):
                    if target in texts and target != path:
                        edges[path, target, "res_path"].add(line)

        path_sites = []
        for line, (code, original) in enumerate(zip(code_lines, content.splitlines()), 1):
            if code.lstrip().startswith("[connection") or RUNTIME_CALLS.search(code):
                path_sites.append({"line": line, "code": original.strip()})
        if path_sites:
            sites[path] = path_sites
    return edges, sites


def inventory(ref: str, summary: bool) -> dict:
    revision = git("rev-parse", "--verify", "--end-of-options", f"{ref}^{{commit}}").decode().strip()
    texts = source_texts(revision)
    edges, sites = godot_dependencies(texts)
    incoming: dict[str, set[str]] = defaultdict(set)
    outgoing: dict[str, set[str]] = defaultdict(set)
    for origin, target, _ in edges:
        incoming[target].add(origin)
        outgoing[origin].add(target)

    modules: dict[str, Counter] = defaultdict(Counter)
    files = {}
    for path, content in texts.items():
        loc = len(content.splitlines())
        module = module_of(path)
        modules[module].update(files=1, loc=loc)
        files[path] = {"loc": loc, "fan_in": len(incoming[path]), "fan_out": len(outgoing[path])}

    ranked = sorted(files.items(), key=lambda item: -item[1]["loc"])
    game_scripts = ((path, metrics) for path, metrics in ranked
                    if path.startswith("game/") and path.endswith(".gd"))
    report = {
        "revision": revision,
        "limits": LIMITS,
        "totals": {"files": len(files), "loc": sum(m["loc"] for m in modules.values()),
                   "dependency_pairs": sum(map(len, outgoing.values())),
                   "runtime_sites": sum(map(len, sites.values()))},
        "modules": dict(modules),
        "largest_files": dict(ranked[:10]),
        "largest_game_scripts": dict(islice(game_scripts, 10)),
    }
    if not summary:
        report["files"] = files
        report["dependencies"] = [
            {"from": origin, "to": target, "kind": kind, "lines": sorted(lines)}
            for (origin, target, kind), lines in sorted(edges.items())
        ]
        report["runtime_sites"] = sites
    return report


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ref", default="HEAD", help="Git branch, tag or commit to inspect")
    parser.add_argument("--summary", action="store_true", help="omit files, edges and runtime sites")
    args = parser.parse_args()
    try:
        report = inventory(args.ref, args.summary)
    except subprocess.CalledProcessError:
        parser.exit(1, "Could not read the requested Git revision. Fetch it and try again.\n")
    print(json.dumps(report, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()

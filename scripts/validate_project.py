#!/usr/bin/env python3
"""Validate ASH REQUIEM governance, status, provenance, and change history."""

from __future__ import annotations

import argparse
import csv
import json
import re
import subprocess
import sys
from pathlib import Path
from typing import Any, Callable, Iterable

ROOT = Path(__file__).resolve().parents[1]
STATUS_PATH = ROOT / "docs" / "PROJECT_STATUS.json"

GOAL_ID = "AR-CLV1"
GOAL_REVISION = 1
GOAL_STATEMENT = (
    "Build a replayable 5–10 minute Windows Combat Lab vertical slice where one "
    "playable character with one weapon fights two normal enemy archetypes and one "
    "elite across a three-wave arena encounter, proving readable 2.5D spatial combat, "
    "expressive ground/aerial offense, precision Issen defense, risky manual soul "
    "absorption, style mastery, and deterministic behavior."
)

FEATURE_STATUSES = {
    "PLANNED", "READY", "IN_PROGRESS", "TESTING", "REVIEW", "FIXING",
    "PASS", "BLOCKED", "DEFERRED",
}
PHASE_STATUSES = {"PLANNED", "READY", "IN_PROGRESS", "REVIEW", "PASS", "BLOCKED", "DEFERRED"}
EXECUTION_ACTIVE = {"IN_PROGRESS", "TESTING", "REVIEW", "FIXING"}
STARTABLE_OR_LATER = {"READY", "IN_PROGRESS", "TESTING", "REVIEW", "FIXING", "PASS"}
COMMIT_RE = re.compile(r"^[0-9a-f]{7,40}$")
DIFF_FILTER = "ACMRD"

PHASE_FEATURES: dict[str, list[str]] = {
    "P0": ["P0-F01", "P0-F02", "P0-F03", "P0-F04", "P0-F05", "P0-F06"],
    "P1": ["P1-F01", "P1-F02", "P1-F03", "P1-F04", "P1-F05"],
    "P2": [
        "P2-F01", "P2-F02", "P2-F03", "P2-F04", "P2-F05", "P2-F06",
        "P2-F07", "P2-F08", "P2-F09", "P2-F10", "P2-F11",
    ],
    "P3": ["P3-F01", "P3-F02", "P3-F03", "P3-F04", "P3-F05", "P3-F06", "P3-F07", "P3-F08"],
    "P4": ["P4-F01", "P4-F02", "P4-F03", "P4-F04", "P4-F05", "P4-F06"],
    "P5": ["P5-F01", "P5-F02", "P5-F03", "P5-F04", "P5-F05", "P5-F06", "P5-F07"],
    "P6": ["P6-F01", "P6-F02", "P6-F03", "P6-F04", "P6-F05", "P6-F06"],
    "P7": ["P7-F01", "P7-F02", "P7-F03", "P7-F04", "P7-F05", "P7-F06"],
}

FEATURE_DEPENDENCIES: dict[str, list[str]] = {
    "P0-F01": [],
    "P0-F02": ["P0-F01"],
    "P0-F03": ["P0-F02"],
    "P0-F04": ["P0-F02", "P0-F03"],
    "P0-F05": ["P0-F01"],
    "P0-F06": ["P0-F02", "P0-F04", "P0-F05"],
    "P1-F01": ["P0-F06"],
    "P1-F02": ["P1-F01"],
    "P1-F03": ["P0-F04"],
    "P1-F04": ["P1-F03"],
    "P1-F05": ["P1-F01", "P1-F02", "P1-F03", "P1-F04"],
    "P2-F01": ["P1-F05"],
    "P2-F02": ["P2-F01"],
    "P2-F03": ["P2-F02"],
    "P2-F04": ["P2-F02", "P2-F03"],
    "P2-F05": ["P1-F05"],
    "P2-F06": ["P2-F01", "P2-F05"],
    "P2-F07": ["P2-F05", "P2-F06"],
    "P2-F08": ["P2-F05", "P2-F06"],
    "P2-F09": ["P2-F06", "P2-F07", "P2-F08"],
    "P2-F10": [
        "P2-F01", "P2-F02", "P2-F03", "P2-F04", "P2-F05",
        "P2-F06", "P2-F07", "P2-F08", "P2-F09",
    ],
    "P2-F11": [
        "P2-F01", "P2-F02", "P2-F03", "P2-F04", "P2-F05", "P2-F06",
        "P2-F07", "P2-F08", "P2-F09", "P2-F10",
    ],
    "P3-F01": ["P2-F11"],
    "P3-F02": ["P3-F01"],
    "P3-F03": ["P2-F02", "P2-F04", "P3-F01"],
    "P3-F04": ["P2-F02", "P2-F06"],
    "P3-F05": ["P2-F06", "P2-F09", "P3-F04"],
    "P3-F06": ["P3-F01", "P3-F04", "P3-F05"],
    "P3-F07": ["P3-F03", "P3-F06"],
    "P3-F08": ["P3-F01", "P3-F02", "P3-F03", "P3-F04", "P3-F05", "P3-F06", "P3-F07"],
    "P4-F01": ["P3-F08"],
    "P4-F02": ["P4-F01"],
    "P4-F03": ["P4-F02"],
    "P4-F04": ["P4-F02", "P4-F03"],
    "P4-F05": ["P4-F01", "P4-F02", "P4-F03", "P4-F04"],
    "P4-F06": ["P4-F01", "P4-F02", "P4-F03", "P4-F04", "P4-F05"],
    "P5-F01": ["P4-F06"],
    "P5-F02": ["P5-F01"],
    "P5-F03": ["P3-F05", "P5-F01"],
    "P5-F04": ["P5-F02", "P5-F03", "P2-F04"],
    "P5-F05": ["P5-F02", "P5-F03", "P5-F04"],
    "P5-F06": ["P5-F02", "P5-F05"],
    "P5-F07": ["P5-F01", "P5-F02", "P5-F03", "P5-F04", "P5-F05", "P5-F06"],
    "P6-F01": ["P5-F07"],
    "P6-F02": ["P6-F01"],
    "P6-F03": ["P6-F01"],
    "P6-F04": ["P5-F07"],
    "P6-F05": ["P6-F03", "P6-F04"],
    "P6-F06": ["P6-F01", "P6-F02", "P6-F03", "P6-F04", "P6-F05"],
    "P7-F01": ["P6-F06"],
    "P7-F02": ["P7-F01"],
    "P7-F03": ["P7-F02", "P6-F01"],
    "P7-F04": ["P7-F03", "P0-F06"],
    "P7-F05": ["P7-F04"],
    "P7-F06": ["P7-F05"],
}

MANUAL_EVIDENCE_FEATURES = {
    "P1-F01", "P1-F02", "P1-F03", "P1-F04",
    "P2-F02", "P2-F03", "P2-F04", "P2-F09",
    *PHASE_FEATURES["P3"], *PHASE_FEATURES["P4"], *PHASE_FEATURES["P5"],
    "P6-F03", "P6-F04", "P6-F05", "P6-F06",
    "P7-F02", "P7-F03", "P7-F04", "P7-F05", "P7-F06",
}

PROTECTED_PATHS = {
    "AGENTS.md",
    "CLAUDE.md",
    "docs/PROJECT_CHARTER.md",
    "docs/GAMEPLAY_CONTRACT.md",
    "docs/ROADMAP.md",
    "docs/FEATURE_CATALOG.md",
    "docs/ARCHITECTURE.md",
    "docs/EXECUTION_PROTOCOL.md",
    "docs/TEST_STRATEGY.md",
    "docs/REVIEW_PROTOCOL.md",
    "docs/THIRD_PARTY_POLICY.md",
    "scripts/validate_project.py",
    ".githooks/pre-commit",
    ".githooks/commit-msg",
    ".githooks/pre-push",
}

FEATURE_TRANSITIONS = {
    "PLANNED": {"PLANNED", "READY", "BLOCKED", "DEFERRED"},
    "READY": {"READY", "IN_PROGRESS", "PLANNED", "BLOCKED", "DEFERRED"},
    "IN_PROGRESS": {"IN_PROGRESS", "TESTING", "BLOCKED"},
    "TESTING": {"TESTING", "IN_PROGRESS", "REVIEW", "FIXING", "BLOCKED"},
    "REVIEW": {"REVIEW", "FIXING", "PASS", "BLOCKED"},
    "FIXING": {"FIXING", "TESTING", "BLOCKED"},
    "PASS": {"PASS"},
    "BLOCKED": {"BLOCKED", "PLANNED", "READY", "IN_PROGRESS", "DEFERRED"},
    "DEFERRED": {"DEFERRED", "PLANNED"},
}
PHASE_TRANSITIONS = {
    "PLANNED": {"PLANNED", "READY", "BLOCKED", "DEFERRED"},
    "READY": {"READY", "IN_PROGRESS", "BLOCKED", "DEFERRED"},
    "IN_PROGRESS": {"IN_PROGRESS", "REVIEW", "BLOCKED"},
    "REVIEW": {"REVIEW", "IN_PROGRESS", "PASS", "BLOCKED"},
    "PASS": {"PASS"},
    "BLOCKED": {"BLOCKED", "PLANNED", "READY", "IN_PROGRESS", "DEFERRED"},
    "DEFERRED": {"DEFERRED", "PLANNED"},
}

ASSET_EXTENSIONS = {
    ".glb", ".gltf", ".fbx", ".obj", ".dae", ".png", ".jpg", ".jpeg",
    ".webp", ".svg", ".wav", ".ogg", ".mp3", ".flac", ".ttf", ".otf",
    ".woff", ".woff2",
}

REQUIRED_FILES = {
    "README.md", "AGENTS.md", "CLAUDE.md", "THIRD_PARTY_NOTICES.md",
    ".github/pull_request_template.md", ".github/workflows/governance.yml",
    ".githooks/pre-commit", ".githooks/commit-msg", ".githooks/pre-push",
    "scripts/validate_project.py", "scripts/validate_commit_message.py",
    "scripts/test_governance.py", "scripts/run_checks.py",
    "scripts/install-hooks.sh", "scripts/install-hooks.ps1",
    "docs/INDEX.md", "docs/PROJECT_CHARTER.md", "docs/GAMEPLAY_CONTRACT.md",
    "docs/ROADMAP.md", "docs/FEATURE_CATALOG.md", "docs/ARCHITECTURE.md",
    "docs/EXECUTION_PROTOCOL.md", "docs/TEST_STRATEGY.md",
    "docs/REVIEW_PROTOCOL.md", "docs/THIRD_PARTY_POLICY.md",
    "docs/PROJECT_STATUS.json", "docs/BACKLOG.md", "docs/provenance.md",
    "docs/asset_manifest.csv", "docs/decisions/README.md",
    "docs/decisions/ADR-0001-governance-and-clean-project.md",
    "docs/features/README.md", "docs/features/P0-F01-governance-and-goal-lock.md",
    "docs/templates/ADR.md", "docs/templates/FEATURE_SPEC.md",
    "docs/templates/TEST_REPORT.md", "docs/templates/REVIEW_REPORT.md",
    "docs/templates/PLAYTEST_REPORT.md", "docs/templates/PHASE_GATE_REPORT.md",
}


def path_label(path: Path) -> str:
    try:
        return path.relative_to(ROOT).as_posix()
    except ValueError:
        return str(path)


def read_json(path: Path, errors: list[str]) -> dict[str, Any] | None:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        errors.append(f"missing JSON file: {path_label(path)}")
        return None
    except json.JSONDecodeError as exc:
        errors.append(f"invalid JSON in {path_label(path)}: {exc}")
        return None
    if not isinstance(value, dict):
        errors.append(f"JSON root must be an object: {path_label(path)}")
        return None
    return value


def rel_path_exists(value: Any) -> bool:
    return isinstance(value, str) and bool(value.strip()) and (ROOT / value).is_file()


def require_evidence_paths(feature_id: str, entry: dict[str, Any], key: str, errors: list[str]) -> None:
    values = entry.get(key)
    if not isinstance(values, list) or not values:
        errors.append(f"{feature_id} PASS requires non-empty {key}")
        return
    for value in values:
        if not rel_path_exists(value):
            errors.append(f"{feature_id} references missing {key} file: {value!r}")


def extract_markdown_ids(path: Path, pattern: re.Pattern[str], errors: list[str]) -> set[str]:
    try:
        text = path.read_text(encoding="utf-8")
    except FileNotFoundError:
        errors.append(f"missing canonical file: {path_label(path)}")
        return set()
    return set(pattern.findall(text))


def read_spec_status(path_value: str, errors: list[str]) -> str | None:
    path = ROOT / path_value
    try:
        text = path.read_text(encoding="utf-8")
    except FileNotFoundError:
        errors.append(f"missing feature spec: {path_value}")
        return None
    match = re.search(r"^- \*\*Status:\*\*\s+([A-Z_]+)\s*$", text, re.MULTILINE)
    if not match:
        errors.append(f"feature spec has no canonical status line: {path_value}")
        return None
    return match.group(1)


def validate_required_files(errors: list[str]) -> None:
    for value in sorted(REQUIRED_FILES):
        if not (ROOT / value).is_file():
            errors.append(f"missing required file: {value}")


def validate_catalog(errors: list[str]) -> None:
    catalog_ids = extract_markdown_ids(
        ROOT / "docs" / "FEATURE_CATALOG.md",
        re.compile(r"^##\s+(P\d-F\d{2})\s+—", re.MULTILINE), errors,
    )
    expected_features = set(FEATURE_DEPENDENCIES)
    if catalog_ids != expected_features:
        errors.append(
            "FEATURE_CATALOG.md IDs mismatch: "
            f"missing={sorted(expected_features - catalog_ids)}, "
            f"extra={sorted(catalog_ids - expected_features)}"
        )
    roadmap_ids = extract_markdown_ids(
        ROOT / "docs" / "ROADMAP.md",
        re.compile(r"^##\s+(P\d)\s+—", re.MULTILINE), errors,
    )
    expected_phases = set(PHASE_FEATURES)
    if roadmap_ids != expected_phases:
        errors.append(
            "ROADMAP.md phase IDs mismatch: "
            f"missing={sorted(expected_phases - roadmap_ids)}, "
            f"extra={sorted(roadmap_ids - expected_phases)}"
        )


def adr_text_is_accepted(text: str | None) -> bool:
    if not text:
        return False
    return bool(re.search(r"^- \*\*Status:\*\*\s+ACCEPTED\s*$", text, re.MULTILINE)) and bool(
        re.search(r"^- Decision:\s+ACCEPTED\s*$", text, re.MULTILINE)
    )


def adr_is_accepted(path: Path) -> bool:
    try:
        return adr_text_is_accepted(path.read_text(encoding="utf-8"))
    except OSError:
        return False


def validate_status(status: dict[str, Any], errors: list[str], warnings: list[str]) -> None:
    if status.get("schema_version") != 1:
        errors.append("PROJECT_STATUS.json schema_version must be 1")

    goal = status.get("goal_lock")
    if not isinstance(goal, dict):
        errors.append("PROJECT_STATUS.json goal_lock must be an object")
    else:
        if goal.get("id") != GOAL_ID:
            errors.append(f"goal_lock.id must remain {GOAL_ID}")
        if goal.get("revision") != GOAL_REVISION:
            errors.append(f"goal_lock.revision must remain {GOAL_REVISION} unless an accepted ADR updates it")
        if goal.get("statement") != GOAL_STATEMENT:
            errors.append("goal_lock.statement differs from the protected AR-CLV1 statement")

    phases = status.get("phases")
    features = status.get("features")
    if not isinstance(phases, dict):
        errors.append("PROJECT_STATUS.json phases must be an object")
        return
    if not isinstance(features, dict):
        errors.append("PROJECT_STATUS.json features must be an object")
        return

    expected_phases = set(PHASE_FEATURES)
    expected_features = set(FEATURE_DEPENDENCIES)
    if set(phases) != expected_phases:
        errors.append(
            f"status phase keys mismatch: missing={sorted(expected_phases - set(phases))}, "
            f"extra={sorted(set(phases) - expected_phases)}"
        )
    if set(features) != expected_features:
        errors.append(
            f"status feature keys mismatch: missing={sorted(expected_features - set(features))}, "
            f"extra={sorted(set(features) - expected_features)}"
        )

    phase_order = list(PHASE_FEATURES)
    for index, phase_id in enumerate(phase_order):
        entry = phases.get(phase_id)
        if not isinstance(entry, dict):
            errors.append(f"{phase_id} status entry must be an object")
            continue
        phase_status = entry.get("status")
        if phase_status not in PHASE_STATUSES:
            errors.append(f"{phase_id} has invalid phase status {phase_status!r}")
            continue
        if index > 0 and phase_status in {"READY", "IN_PROGRESS", "REVIEW", "PASS"}:
            previous = phases.get(phase_order[index - 1])
            previous_status = previous.get("status") if isinstance(previous, dict) else None
            if previous_status != "PASS":
                errors.append(f"{phase_id} cannot be {phase_status} before {phase_order[index - 1]} is PASS")
        if phase_status == "PASS":
            for feature_id in PHASE_FEATURES[phase_id]:
                feature_entry = features.get(feature_id)
                feature_status = feature_entry.get("status") if isinstance(feature_entry, dict) else None
                if feature_status not in {"PASS", "DEFERRED"}:
                    errors.append(
                        f"{phase_id} PASS requires {feature_id} PASS or DEFERRED, found {feature_status!r}"
                    )
            evidence = entry.get("gate_evidence")
            if not isinstance(evidence, list) or not evidence:
                errors.append(f"{phase_id} PASS requires gate_evidence")
            else:
                for value in evidence:
                    if not rel_path_exists(value):
                        errors.append(f"{phase_id} references missing gate evidence: {value!r}")
            verified = entry.get("verified_commit")
            if not isinstance(verified, str) or not COMMIT_RE.fullmatch(verified):
                errors.append(f"{phase_id} PASS requires a verified_commit SHA")
        if phase_status == "BLOCKED" and not entry.get("notes"):
            warnings.append(f"{phase_id} is BLOCKED without explanatory notes")

    execution_active: list[str] = []
    for feature_id, dependencies in FEATURE_DEPENDENCIES.items():
        entry = features.get(feature_id)
        if not isinstance(entry, dict):
            errors.append(f"{feature_id} status entry must be an object")
            continue
        feature_status = entry.get("status")
        if feature_status not in FEATURE_STATUSES:
            errors.append(f"{feature_id} has invalid feature status {feature_status!r}")
            continue
        phase_id = feature_id.split("-")[0]
        phase_entry = phases.get(phase_id)
        phase_status = phase_entry.get("status") if isinstance(phase_entry, dict) else None
        if feature_status in EXECUTION_ACTIVE:
            execution_active.append(feature_id)
        if feature_status in STARTABLE_OR_LATER:
            for dependency in dependencies:
                dep_entry = features.get(dependency)
                dep_status = dep_entry.get("status") if isinstance(dep_entry, dict) else None
                if dep_status != "PASS":
                    errors.append(
                        f"{feature_id} cannot be {feature_status}; dependency {dependency} is {dep_status!r}, not PASS"
                    )
            if phase_status not in {"READY", "IN_PROGRESS", "REVIEW", "PASS"}:
                errors.append(f"{feature_id} is {feature_status} while phase {phase_id} is {phase_status!r}")

        spec = entry.get("spec")
        if feature_status != "PLANNED":
            if not isinstance(spec, str) or not spec:
                errors.append(f"{feature_id} {feature_status} requires a spec path")
            elif not rel_path_exists(spec):
                errors.append(f"{feature_id} references missing spec: {spec!r}")
            else:
                spec_status = read_spec_status(spec, errors)
                if spec_status is not None and spec_status != feature_status:
                    errors.append(
                        f"{feature_id} status mismatch: PROJECT_STATUS={feature_status}, spec={spec_status} ({spec})"
                    )

        if feature_status == "PASS":
            require_evidence_paths(feature_id, entry, "test_evidence", errors)
            require_evidence_paths(feature_id, entry, "review_evidence", errors)
            if feature_id in MANUAL_EVIDENCE_FEATURES:
                require_evidence_paths(feature_id, entry, "playtest_evidence", errors)
            verified = entry.get("verified_commit")
            if not isinstance(verified, str) or not COMMIT_RE.fullmatch(verified):
                errors.append(f"{feature_id} PASS requires a verified_commit SHA")
            if entry.get("blockers", []):
                errors.append(f"{feature_id} PASS cannot retain blockers: {entry.get('blockers')!r}")
        elif feature_status == "BLOCKED":
            if not isinstance(entry.get("blockers"), list) or not entry.get("blockers"):
                errors.append(f"{feature_id} BLOCKED requires a non-empty blockers list")
        elif feature_status == "DEFERRED":
            adr = entry.get("defer_adr")
            if not rel_path_exists(adr):
                errors.append(f"{feature_id} DEFERRED requires an existing defer_adr")
            elif not adr_is_accepted(ROOT / str(adr)):
                errors.append(f"{feature_id} defer_adr is not owner-accepted: {adr}")

    if len(execution_active) > 1:
        errors.append(f"only one execution-active feature is allowed by default, found: {execution_active}")

    active_phase = status.get("active_phase")
    active_feature = status.get("active_feature")
    if active_phase not in PHASE_FEATURES:
        errors.append(f"active_phase is invalid: {active_phase!r}")
    if active_feature not in FEATURE_DEPENDENCIES:
        errors.append(f"active_feature is invalid: {active_feature!r}")
    else:
        if active_phase != active_feature.split("-")[0]:
            errors.append(f"active_feature {active_feature} does not belong to active_phase {active_phase}")
        entry = features.get(active_feature)
        active_status = entry.get("status") if isinstance(entry, dict) else None
        if active_status not in {"READY", "IN_PROGRESS", "TESTING", "REVIEW", "FIXING", "BLOCKED"}:
            errors.append(f"active_feature {active_feature} has non-active status {active_status!r}")
        if execution_active and active_feature not in execution_active:
            errors.append(f"execution-active feature {execution_active[0]} is not active_feature {active_feature}")


def validate_asset_manifest(errors: list[str]) -> None:
    path = ROOT / "docs" / "asset_manifest.csv"
    if not path.is_file():
        errors.append("missing docs/asset_manifest.csv")
        return
    required_columns = {
        "id", "local_path", "kind", "title", "author", "source_url", "source_version",
        "license", "license_proof", "commercial_use", "modification_allowed",
        "attribution_required", "share_alike_or_copyleft", "imported_or_created_date",
        "feature_id", "status", "notes",
    }
    with path.open("r", encoding="utf-8", newline="") as handle:
        reader = csv.DictReader(handle)
        fieldnames = set(reader.fieldnames or [])
        if fieldnames != required_columns:
            errors.append(
                "asset_manifest.csv columns mismatch: "
                f"missing={sorted(required_columns - fieldnames)}, extra={sorted(fieldnames - required_columns)}"
            )
            return
        rows = list(reader)

    known_ids: set[str] = set()
    known_paths: set[str] = set()
    for row_number, row in enumerate(rows, start=2):
        item_id = row.get("id", "").strip()
        local_path = row.get("local_path", "").strip().replace("\\", "/")
        item_status = row.get("status", "").strip()
        if not item_id:
            errors.append(f"asset_manifest.csv:{row_number} missing id")
        elif item_id in known_ids:
            errors.append(f"asset_manifest.csv:{row_number} duplicate id {item_id}")
        known_ids.add(item_id)
        if local_path:
            if local_path in known_paths:
                errors.append(f"asset_manifest.csv:{row_number} duplicate local_path {local_path}")
            known_paths.add(local_path)
        if item_status not in {"APPROVED", "PROJECT_OWNED", "REJECTED", "REMOVED"}:
            errors.append(f"asset_manifest.csv:{row_number} invalid status {item_status!r}")
            continue
        file_exists = bool(local_path) and (ROOT / local_path).is_file()
        if item_status in {"APPROVED", "PROJECT_OWNED"}:
            if not file_exists:
                errors.append(f"asset_manifest.csv:{row_number} active item path does not exist: {local_path!r}")
            for field in ("title", "author", "license", "imported_or_created_date", "feature_id"):
                if not row.get(field, "").strip():
                    errors.append(f"asset_manifest.csv:{row_number} active item missing {field}")
            if item_status == "APPROVED":
                for field in ("source_url", "license_proof", "commercial_use", "modification_allowed"):
                    if not row.get(field, "").strip():
                        errors.append(f"asset_manifest.csv:{row_number} approved item missing {field}")
                if row.get("commercial_use", "").strip().upper() not in {"YES", "TRUE"}:
                    errors.append(f"asset_manifest.csv:{row_number} approved item is not confirmed for commercial use")
        elif file_exists:
            errors.append(f"asset_manifest.csv:{row_number} {item_status} item still exists: {local_path}")

    excluded_roots = {".git", ".godot", "docs", ".github"}
    for candidate in ROOT.rglob("*"):
        if not candidate.is_file() or candidate.suffix.lower() not in ASSET_EXTENSIONS:
            continue
        relative = candidate.relative_to(ROOT).as_posix()
        if candidate.relative_to(ROOT).parts[0] in excluded_roots or relative.endswith(".import"):
            continue
        if relative not in known_paths:
            errors.append(f"asset-like file is missing from asset_manifest.csv: {relative}")

    third_party_root = ROOT / "third_party"
    if third_party_root.is_dir():
        for candidate in third_party_root.rglob("*"):
            if not candidate.is_file():
                continue
            relative = candidate.relative_to(ROOT).as_posix()
            if relative not in known_paths and candidate.name.lower() not in {"readme.md", "license", "license.md"}:
                errors.append(f"third_party file is missing from asset_manifest.csv: {relative}")


def validate_spike_isolation(errors: list[str]) -> None:
    for base_name in ("game", "addons"):
        base = ROOT / base_name
        if not base.is_dir():
            continue
        for path in base.rglob("*"):
            if not path.is_file() or path.suffix.lower() not in {".gd", ".tscn", ".tres", ".gdshader", ".cs"}:
                continue
            try:
                text = path.read_text(encoding="utf-8")
            except UnicodeDecodeError:
                continue
            if "res://spikes/" in text or re.search(r"(?:^|[\"'])\.\.?/spikes/", text):
                errors.append(f"production file references disposable spike code: {path_label(path)}")


def git_output(args: list[str]) -> str | None:
    try:
        result = subprocess.run(
            ["git", *args], cwd=ROOT, text=True, stdout=subprocess.PIPE,
            stderr=subprocess.PIPE, check=False,
        )
    except OSError:
        return None
    return result.stdout if result.returncode == 0 else None


def parse_paths(output: str | None) -> list[str]:
    return [line.strip().replace("\\", "/") for line in (output or "").splitlines() if line.strip()]


def staged_files() -> list[str]:
    return parse_paths(git_output(["diff", "--cached", "--name-only", f"--diff-filter={DIFF_FILTER}"]))


def changed_files_between(base_ref: str, head_ref: str) -> list[str]:
    return parse_paths(git_output(["diff", "--name-only", f"--diff-filter={DIFF_FILTER}", base_ref, head_ref]))


def changed_files_for_commit(parent_ref: str, commit_ref: str) -> list[str]:
    return changed_files_between(parent_ref, commit_ref)


def load_status_from_ref(ref: str) -> dict[str, Any] | None:
    output = git_output(["show", f"{ref}:docs/PROJECT_STATUS.json"])
    if not output:
        return None
    try:
        value = json.loads(output)
    except json.JSONDecodeError:
        return None
    return value if isinstance(value, dict) else None


def text_from_ref(ref: str, path: str) -> str | None:
    return git_output(["show", f"{ref}:{path}"])


def validate_transitions(old: dict[str, Any], new: dict[str, Any], errors: list[str]) -> None:
    old_features = old.get("features", {})
    new_features = new.get("features", {})
    if isinstance(old_features, dict) and isinstance(new_features, dict):
        for feature_id in set(old_features).intersection(new_features):
            old_entry = old_features.get(feature_id)
            new_entry = new_features.get(feature_id)
            if not isinstance(old_entry, dict) or not isinstance(new_entry, dict):
                continue
            before = old_entry.get("status")
            after = new_entry.get("status")
            if before in FEATURE_TRANSITIONS and after not in FEATURE_TRANSITIONS[before]:
                errors.append(f"illegal feature transition {feature_id}: {before} -> {after}")
    old_phases = old.get("phases", {})
    new_phases = new.get("phases", {})
    if isinstance(old_phases, dict) and isinstance(new_phases, dict):
        for phase_id in set(old_phases).intersection(new_phases):
            old_entry = old_phases.get(phase_id)
            new_entry = new_phases.get(phase_id)
            if not isinstance(old_entry, dict) or not isinstance(new_entry, dict):
                continue
            before = old_entry.get("status")
            after = new_entry.get("status")
            if before in PHASE_TRANSITIONS and after not in PHASE_TRANSITIONS[before]:
                errors.append(f"illegal phase transition {phase_id}: {before} -> {after}")


def bootstrap_is_locked(base_status: dict[str, Any] | None) -> bool:
    if not isinstance(base_status, dict):
        return False
    features = base_status.get("features")
    entry = features.get("P0-F01") if isinstance(features, dict) else None
    return isinstance(entry, dict) and entry.get("status") == "PASS"


def accepted_changed_adrs(
    changed: Iterable[str],
    reader: Callable[[str], str | None],
) -> list[str]:
    accepted: list[str] = []
    for path in changed:
        if not re.fullmatch(r"docs/decisions/ADR-\d{4}-.+\.md", path):
            continue
        if adr_text_is_accepted(reader(path)):
            accepted.append(path)
    return accepted


def validate_change_policy(
    base_status: dict[str, Any] | None,
    current_status: dict[str, Any],
    changed: list[str],
    errors: list[str],
    adr_reader: Callable[[str], str | None],
    label: str,
) -> None:
    if base_status is not None:
        validate_transitions(base_status, current_status, errors)
    if not bootstrap_is_locked(base_status):
        return
    protected_changed = sorted(set(changed).intersection(PROTECTED_PATHS))
    if protected_changed and not accepted_changed_adrs(changed, adr_reader):
        errors.append(
            f"{label}: protected files changed or deleted without a changed owner-accepted ADR: "
            + ", ".join(protected_changed)
        )


def validate_staged_policy(status: dict[str, Any], errors: list[str]) -> None:
    changed = staged_files()
    if not changed:
        return
    base_status = load_status_from_ref("HEAD")
    validate_change_policy(
        base_status,
        status,
        changed,
        errors,
        lambda path: (ROOT / path).read_text(encoding="utf-8") if (ROOT / path).is_file() else None,
        "staged change",
    )


def validate_ref_range(base_ref: str, head_ref: str, errors: list[str]) -> None:
    if not git_output(["rev-parse", "--verify", f"{base_ref}^{{commit}}"]):
        errors.append(f"base ref is not a valid commit: {base_ref}")
        return
    if not git_output(["rev-parse", "--verify", f"{head_ref}^{{commit}}"]):
        errors.append(f"head ref is not a valid commit: {head_ref}")
        return
    ancestor = subprocess.run(
        ["git", "merge-base", "--is-ancestor", base_ref, head_ref],
        cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False,
    )
    if ancestor.returncode != 0:
        errors.append(f"base ref {base_ref} is not an ancestor of {head_ref}; refusing an unsafe range check")
        return

    commits = parse_paths(git_output(["rev-list", "--reverse", f"{base_ref}..{head_ref}"]))
    previous_ref = base_ref
    previous_status = load_status_from_ref(base_ref)
    if previous_status is None:
        errors.append(f"cannot load docs/PROJECT_STATUS.json from base ref {base_ref}")
        return

    for commit_ref in commits:
        current_status = load_status_from_ref(commit_ref)
        if current_status is None:
            errors.append(f"cannot load docs/PROJECT_STATUS.json from commit {commit_ref}")
            previous_ref = commit_ref
            continue
        changed = changed_files_for_commit(previous_ref, commit_ref)
        validate_change_policy(
            previous_status,
            current_status,
            changed,
            errors,
            lambda path, ref=commit_ref: text_from_ref(ref, path),
            f"commit {commit_ref[:12]}",
        )
        previous_ref = commit_ref
        previous_status = current_status


def format_report(errors: Iterable[str], warnings: Iterable[str]) -> str:
    error_list = list(errors)
    warning_list = list(warnings)
    lines: list[str] = []
    if error_list:
        lines.append(f"Governance validation FAILED with {len(error_list)} error(s):")
        lines.extend(f"  ERROR: {value}" for value in error_list)
    else:
        lines.append("Governance validation PASSED.")
    if warning_list:
        lines.append(f"Warnings ({len(warning_list)}):")
        lines.extend(f"  WARN: {value}" for value in warning_list)
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--all", action="store_true", help="validate the complete working tree (default)")
    mode.add_argument("--staged", action="store_true", help="also validate staged transitions and protected diffs")
    mode.add_argument("--base-ref", help="validate every commit and protected diff from BASE_REF to HEAD")
    parser.add_argument("--json", action="store_true", help="emit machine-readable result")
    args = parser.parse_args()

    errors: list[str] = []
    warnings: list[str] = []
    validate_required_files(errors)
    validate_catalog(errors)
    status = read_json(STATUS_PATH, errors)
    if status is not None:
        validate_status(status, errors, warnings)
        if args.staged:
            validate_staged_policy(status, errors)
        elif args.base_ref:
            validate_ref_range(args.base_ref, "HEAD", errors)
    validate_asset_manifest(errors)
    validate_spike_isolation(errors)

    if args.json:
        print(json.dumps({"ok": not errors, "errors": errors, "warnings": warnings}, indent=2))
    else:
        print(format_report(errors, warnings))
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())

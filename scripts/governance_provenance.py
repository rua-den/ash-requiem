from __future__ import annotations

import csv
import io
import os
import re
import subprocess
from dataclasses import dataclass
from pathlib import Path, PurePosixPath
from typing import Callable
from urllib.parse import urlsplit

from governance_config import ASSET_EXTENSIONS, FEATURE_DEPENDENCIES, ROOT

MANIFEST_PATH = "docs/asset_manifest.csv"
LEDGER_PATH = "docs/provenance.md"
NOTICES_PATH = "THIRD_PARTY_NOTICES.md"
SCANNER_PATH = "scripts/governance_provenance.py"

MANIFEST_FIELDS = [
    "id", "local_path", "kind", "title", "author", "source_url",
    "source_version", "license", "license_proof", "commercial_use",
    "modification_allowed", "attribution_required",
    "share_alike_or_copyleft", "imported_or_created_date", "feature_id",
    "status", "notes",
]
ACTIVE_STATUSES = {"APPROVED", "PROJECT_OWNED"}
INACTIVE_STATUSES = {"REJECTED", "REMOVED"}
SOURCE_EXTENSIONS = {
    ".gd", ".gdshader", ".gdshaderinc", ".tscn", ".tres", ".cs",
    ".gdextension", ".py", ".ps1", ".sh",
}
DIRECT_CODE_EXTENSIONS = {".gd", ".gdshader", ".gdshaderinc", ".cs", ".py", ".ps1", ".sh"}
INTAKE_ROOTS = ("external/", "third_party/", "addons/")
ALLOWED_LICENSES = {
    "MIT", "BSD-2-CLAUSE", "BSD-3-CLAUSE", "APACHE-2.0", "ZLIB", "ISC",
    "CC0", "CC0-1.0", "CC-BY-4.0", "CC BY 4.0", "OFL-1.1",
    "SIL OPEN FONT LICENSE 1.1",
}
REVIEW_LICENSE_MARKERS = (
    "GPL", "LGPL", "AGPL", "MPL", "EULA", "MARKETPLACE", "SOURCE-AVAILABLE",
    "SOURCE AVAILABLE", "SHAREALIKE", "SHARE-ALIKE", "CC-BY-SA", "CC BY-SA",
)
RESTRICTED_LICENSE_MARKERS = (
    "NONCOMMERCIAL", "NON-COMMERCIAL", "CC-BY-NC", "CC BY-NC",
    "NODERIVATIVES", "NO-DERIVATIVES", "CC-BY-ND", "CC BY-ND",
)
ARCHIVE_EXCLUDED_DIRS = {".git", ".godot", "build", "dist", "__pycache__"}
REGULAR_MODES = {"100644", "100755"}
PROJECT_OWNED_LEDGER_PATHS = {"bootstrap/bootstrap.gd", "bootstrap/main.tscn"}
MANIFEST_ID_RE = re.compile(r"^[A-Za-z0-9_.:-]+$")
UNPINNED_VERSION_RE = re.compile(r"(?i)(?:^|[^A-Za-z0-9])(?:latest|current|head|main|master|trunk|default|unpinned|unknown|none|n/?a)(?:$|[^A-Za-z0-9])")
NOTICE_REQUIRED_LICENSES = {
    "MIT", "BSD-2-CLAUSE", "BSD-3-CLAUSE", "APACHE-2.0", "ZLIB", "ISC",
    "CC-BY-4.0", "CC BY 4.0", "OFL-1.1", "SIL OPEN FONT LICENSE 1.1",
}

TextReader = Callable[[str], str | None]


@dataclass
class Snapshot:
    label: str
    paths: dict[str, str]
    reader: TextReader


def _add(errors: list[str], code: str, subject: str, detail: str) -> None:
    errors.append(f"{code} {subject}: {detail}")


def _git(args: list[str], cwd: Path | None = None) -> subprocess.CompletedProcess[bytes] | None:
    try:
        return subprocess.run(
            ["git", *args],
            cwd=cwd or ROOT,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )
    except OSError:
        return None


def _decode(data: bytes) -> str | None:
    try:
        return data.decode("utf-8")
    except UnicodeDecodeError:
        return None


def _split_z(data: bytes) -> list[str]:
    return [item.decode("utf-8", "surrogateescape") for item in data.split(b"\0") if item]


def _parse_ls_files_stage(data: bytes) -> dict[str, str]:
    result: dict[str, str] = {}
    for entry in _split_z(data):
        meta, sep, path = entry.partition("\t")
        if not sep:
            continue
        mode = meta.split(" ", 1)[0]
        result[path.replace("\\", "/")] = mode
    return result


def _parse_ls_tree(data: bytes) -> dict[str, str]:
    result: dict[str, str] = {}
    for entry in _split_z(data):
        meta, sep, path = entry.partition("\t")
        if not sep:
            continue
        mode = meta.split(" ", 1)[0]
        result[path.replace("\\", "/")] = mode
    return result


def _fs_reader(path: str) -> str | None:
    target = ROOT / path
    if not target.is_file():
        return None
    try:
        return target.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return None


def _git_reader(spec_prefix: str) -> TextReader:
    def read(path: str) -> str | None:
        result = _git(["show", f"{spec_prefix}{path}"])
        if result is None or result.returncode != 0:
            return None
        return _decode(result.stdout)
    return read


def _worktree_snapshot(errors: list[str]) -> Snapshot | None:
    tracked = _git(["ls-files", "-s", "-z"])
    candidates = _git(["ls-files", "-co", "--exclude-standard", "-z"])
    if tracked is not None and candidates is not None and tracked.returncode == 0 and candidates.returncode == 0:
        modes = _parse_ls_files_stage(tracked.stdout)
        paths: dict[str, str] = {}
        for path in _split_z(candidates.stdout):
            path = path.replace("\\", "/")
            target = ROOT / path
            if not os.path.lexists(target):
                continue
            try:
                if path in modes and modes[path] == "160000":
                    paths[path] = "160000"
                elif target.is_symlink():
                    paths[path] = "120000"
                elif target.is_file():
                    paths[path] = "100644"
            except OSError:
                continue
        return Snapshot("working tree", paths, _fs_reader)

    if (ROOT / ".git").exists():
        _add(errors, "PROV_SNAPSHOT_UNREADABLE", "working tree", "git inventory could not be read")
        return None

    paths = {}
    for target in ROOT.rglob("*"):
        try:
            rel = target.relative_to(ROOT)
        except ValueError:
            continue
        if any(part in ARCHIVE_EXCLUDED_DIRS for part in rel.parts):
            continue
        if target.is_file() or target.is_symlink():
            paths[rel.as_posix()] = "120000" if target.is_symlink() else "100644"
    return Snapshot("archive working tree", paths, _fs_reader)


def _index_snapshot(errors: list[str]) -> Snapshot | None:
    result = _git(["ls-files", "-s", "-z"])
    if result is None or result.returncode != 0:
        _add(errors, "PROV_SNAPSHOT_UNREADABLE", "index", "git index could not be read")
        return None
    return Snapshot("index", _parse_ls_files_stage(result.stdout), _git_reader(":"))


def _ref_snapshot(ref: str, errors: list[str]) -> Snapshot | None:
    result = _git(["ls-tree", "-rz", "--full-tree", ref])
    if result is None or result.returncode != 0:
        _add(errors, "PROV_SNAPSHOT_UNREADABLE", ref, "git tree could not be read")
        return None
    return Snapshot(f"ref {ref}", _parse_ls_tree(result.stdout), _git_reader(f"{ref}:"))


def ref_has_provenance_scanner(ref: str) -> bool:
    result = _git(["cat-file", "-e", f"{ref}:{SCANNER_PATH}"])
    return bool(result is not None and result.returncode == 0)


def _canonical_repo_path(raw: str) -> str | None:
    if not raw or raw != raw.strip() or "\\" in raw or ":" in raw or raw.startswith("/"):
        return None
    path = PurePosixPath(raw)
    if path.is_absolute() or any(part in {"", ".", ".."} for part in path.parts):
        return None
    canonical = path.as_posix()
    if canonical != raw or raw.startswith("./") or "//" in raw:
        return None
    return canonical


def _is_scoped(path: str) -> bool:
    lower = path.lower()
    suffix = PurePosixPath(lower).suffix
    return suffix in SOURCE_EXTENSIONS or suffix in ASSET_EXTENSIONS or lower.startswith(INTAKE_ROOTS)


def _unregistered_code(path: str) -> str:
    return "PROV_UNREGISTERED_ASSET" if PurePosixPath(path.lower()).suffix in ASSET_EXTENSIONS else "PROV_UNREGISTERED_SOURCE"


def _truthy(value: str) -> bool:
    return value.strip().upper() in {"YES", "TRUE"}


def _explicit_bool(value: str) -> bool:
    return value.strip().upper() in {"YES", "NO", "TRUE", "FALSE"}


def _is_http_url(value: str) -> bool:
    if any(ch.isspace() for ch in value):
        return False
    try:
        parsed = urlsplit(value)
    except ValueError:
        return False
    return parsed.scheme.lower() in {"http", "https"} and bool(parsed.netloc)


def _is_regular_snapshot_path(snapshot: Snapshot, path: str) -> bool:
    return snapshot.paths.get(path) in REGULAR_MODES


def _read_metadata(snapshot: Snapshot, path: str, errors: list[str]) -> str | None:
    mode = snapshot.paths.get(path)
    if mode is None:
        _add(errors, "PROV_SNAPSHOT_UNREADABLE", path, f"missing from {snapshot.label}")
        return None
    if mode not in REGULAR_MODES:
        _add(errors, "PROV_PATH_INVALID", path, f"metadata path uses unsupported mode {mode}")
        return None
    text = snapshot.reader(path)
    if text is None:
        _add(errors, "PROV_SNAPSHOT_UNREADABLE", path, f"cannot read UTF-8 content from {snapshot.label}")
    return text


def _validate_source_reference(snapshot: Snapshot, item_id: str, value: str, errors: list[str]) -> None:
    if _is_http_url(value):
        return
    if re.match(r"^https?://", value, re.IGNORECASE):
        _add(errors, "PROV_RECORD_INVALID", item_id, f"source_url is not a valid http(s) URL: {value!r}")
        return
    path = _canonical_repo_path(value)
    if path is None or path not in snapshot.paths:
        _add(errors, "PROV_RECORD_INVALID", item_id, f"source_url must be an http(s) URL or present canonical repository path: {value!r}")
    elif not _is_regular_snapshot_path(snapshot, path):
        _add(errors, "PROV_PATH_INVALID", item_id, f"local source reference uses unsupported mode {snapshot.paths.get(path)}: {path}")


def _license_requires_notice(value: str) -> bool:
    return value.strip().upper() in NOTICE_REQUIRED_LICENSES


def _license_class(value: str) -> str:
    normalized = value.strip().upper()
    if not normalized:
        return "missing"
    if any(marker in normalized for marker in RESTRICTED_LICENSE_MARKERS):
        return "restricted"
    if any(marker in normalized for marker in REVIEW_LICENSE_MARKERS):
        return "review"
    if normalized in ALLOWED_LICENSES:
        return "allowed"
    return "unknown"


def _parse_manifest(snapshot: Snapshot, errors: list[str]) -> list[dict[str, str]]:
    text = _read_metadata(snapshot, MANIFEST_PATH, errors)
    if text is None:
        return []
    try:
        reader = csv.DictReader(io.StringIO(text))
        fields = list(reader.fieldnames or [])
        rows = list(reader)
    except (csv.Error, UnicodeError) as exc:
        _add(errors, "PROV_RECORD_INVALID", MANIFEST_PATH, f"cannot parse CSV: {exc}")
        return []
    if set(fields) != set(MANIFEST_FIELDS):
        _add(
            errors,
            "PROV_RECORD_INVALID",
            MANIFEST_PATH,
            f"columns mismatch missing={sorted(set(MANIFEST_FIELDS)-set(fields))} extra={sorted(set(fields)-set(MANIFEST_FIELDS))}",
        )
        return []
    return [{key: (row.get(key) or "").strip() for key in MANIFEST_FIELDS} for row in rows]


def _block_for_manifest_id(text: str, item_id: str) -> str | None:
    for block in re.split(r"(?m)^##\s+", text):
        for line in block.splitlines():
            if not re.search(r"(?i)Manifest ID", line):
                continue
            _, sep, tail = line.partition(":")
            if sep and item_id in re.findall(r"[A-Za-z0-9_.:-]+", tail):
                return block
    return None


def _ledger_block(text: str, item_id: str) -> str | None:
    return _block_for_manifest_id(text, item_id)


def _notice_block(text: str, item_id: str) -> str | None:
    return _block_for_manifest_id(text, item_id)


def _ledger_field_value(block: str, label: str) -> str | None:
    match = re.search(
        rf"(?im)^\s*-\s*(?:\*\*)?{re.escape(label)}:(?:\*\*)?\s*(.*?)\s*$",
        block,
    )
    return match.group(1).strip() if match else None


def _validate_approved_relations(
    row: dict[str, str],
    snapshot: Snapshot,
    ledger: str,
    notices: str,
    errors: list[str],
) -> None:
    item_id = row["id"]
    local_path = row["local_path"]
    block = _ledger_block(ledger, item_id)
    if block is None:
        _add(errors, "PROV_LEDGER_MISMATCH", item_id, f"no active ledger record for {local_path}")
    else:
        for field in ("local_path", "author", "source_url", "source_version", "license", "license_proof"):
            value = row[field]
            if value and value not in block:
                _add(errors, "PROV_LEDGER_MISMATCH", item_id, f"ledger does not match {field}={value!r}")
        ledger_status = _ledger_field_value(block, "Status")
        if ledger_status is None or ledger_status.strip("`* ").upper() != "APPROVED":
            _add(errors, "PROV_LEDGER_MISMATCH", item_id, "ledger status must be APPROVED")
        modifications = _ledger_field_value(block, "Modifications")
        if not modifications:
            _add(errors, "PROV_LEDGER_MISMATCH", item_id, "ledger is missing a non-empty Modifications field")
        required_notices = _ledger_field_value(block, "Required notices")
        if not required_notices:
            _add(errors, "PROV_LEDGER_MISMATCH", item_id, "ledger is missing a non-empty Required notices field")
        elif _truthy(row["attribution_required"]) and required_notices.strip("`* .").lower() in {"none", "no", "n/a", "not required"}:
            _add(errors, "PROV_LEDGER_MISMATCH", item_id, "ledger contradicts required notice treatment")

    if _truthy(row["attribution_required"]):
        notice = _notice_block(notices, item_id)
        if notice is None:
            _add(errors, "PROV_NOTICE_MISMATCH", item_id, "required notice section is absent")
        else:
            lines = [line.strip() for line in notice.splitlines()]
            body = [
                line for line in lines[1:]
                if line and not re.search(r"(?i)Manifest ID", line)
            ]
            if not body:
                _add(errors, "PROV_NOTICE_MISMATCH", item_id, "required notice section has no actual notice text")

    suffix = PurePosixPath(local_path.lower()).suffix
    if suffix in DIRECT_CODE_EXTENSIONS:
        text = snapshot.reader(local_path)
        if text is None:
            _add(errors, "PROV_SNAPSHOT_UNREADABLE", local_path, "direct source cannot be read as UTF-8")
            return
        header = "\n".join(text.splitlines()[:40])
        ids = re.findall(r"(?im)Provenance-ID:\s*([A-Za-z0-9_.:-]+)", header)
        if ids != [item_id]:
            _add(errors, "PROV_HEADER_MISMATCH", local_path, f"expected Provenance-ID: {item_id}; found {ids}")


def _validate_snapshot(snapshot: Snapshot, errors: list[str]) -> None:
    rows = _parse_manifest(snapshot, errors)
    ledger = _read_metadata(snapshot, LEDGER_PATH, errors) or ""
    notices = _read_metadata(snapshot, NOTICES_PATH, errors) or ""

    ids: set[str] = set()
    manifest_paths: set[str] = set()

    for index, row in enumerate(rows, start=2):
        item_id = row["id"]
        raw_path = row["local_path"]
        status = row["status"]

        if not item_id:
            _add(errors, "PROV_RECORD_INVALID", f"{MANIFEST_PATH}:{index}", "missing id")
        elif not MANIFEST_ID_RE.fullmatch(item_id):
            _add(errors, "PROV_RECORD_INVALID", item_id, "manifest id must use only letters, digits, dot, underscore, colon or hyphen")
        elif item_id in ids:
            _add(errors, "PROV_RECORD_DUPLICATE", item_id, "duplicate manifest id")
        ids.add(item_id)

        local_path = _canonical_repo_path(raw_path)
        if local_path is None:
            _add(errors, "PROV_PATH_INVALID", item_id or f"row {index}", f"invalid local_path {raw_path!r}")
            continue
        if local_path in manifest_paths:
            _add(errors, "PROV_RECORD_DUPLICATE", local_path, "duplicate manifest local_path")
        manifest_paths.add(local_path)

        if status not in ACTIVE_STATUSES | INACTIVE_STATUSES:
            _add(errors, "PROV_RECORD_INVALID", item_id, f"invalid status {status!r}")
            continue

        mode = snapshot.paths.get(local_path)
        present = mode is not None
        if present and mode in {"120000", "160000"} and _is_scoped(local_path):
            _add(errors, "PROV_PATH_INVALID", local_path, f"scoped material uses unsupported git mode {mode}")

        if status in ACTIVE_STATUSES and not present:
            _add(errors, "PROV_ACTIVE_MISSING", item_id, f"active path is absent: {local_path}")
        if status in INACTIVE_STATUSES and present:
            _add(errors, "PROV_INACTIVE_PRESENT", item_id, f"{status} path is still present: {local_path}")

        for field in ("kind", "title", "author", "imported_or_created_date", "feature_id"):
            if status in ACTIVE_STATUSES and not row[field]:
                _add(errors, "PROV_RECORD_INVALID", item_id, f"active record missing {field}")
        if status in ACTIVE_STATUSES and row["feature_id"] and row["feature_id"] not in FEATURE_DEPENDENCIES:
            _add(errors, "PROV_RECORD_INVALID", item_id, f"unknown feature_id {row['feature_id']!r}")

        if status == "PROJECT_OWNED":
            if row["license"] != "PROJECT_OWNED":
                _add(errors, "PROV_RECORD_INVALID", item_id, "PROJECT_OWNED record must use license PROJECT_OWNED")
            if local_path in PROJECT_OWNED_LEDGER_PATHS:
                block = _ledger_block(ledger, item_id)
                if block is None or local_path not in block or "PROJECT_OWNED" not in block:
                    _add(errors, "PROV_LEDGER_MISMATCH", item_id, f"project-owned bootstrap ledger does not match {local_path}")
            continue

        if status != "APPROVED":
            continue

        for field in ("source_url", "source_version"):
            if not row[field]:
                _add(errors, "PROV_RECORD_INVALID", item_id, f"approved record missing {field}")
        if row["source_version"] and UNPINNED_VERSION_RE.search(row["source_version"]):
            _add(errors, "PROV_RECORD_INVALID", item_id, f"source_version is not pinned: {row['source_version']!r}")
        if row["source_url"]:
            _validate_source_reference(snapshot, item_id, row["source_url"], errors)
        for field in ("commercial_use", "modification_allowed", "attribution_required"):
            if not _explicit_bool(row[field]):
                _add(errors, "PROV_RECORD_INVALID", item_id, f"{field} must explicitly be YES/NO or TRUE/FALSE")

        license_kind = _license_class(row["license"])
        if license_kind == "missing":
            _add(errors, "PROV_LICENSE_MISSING", item_id, "approved record has no license")
        elif license_kind == "restricted":
            _add(errors, "PROV_LICENSE_RESTRICTED", item_id, f"license is rejected for this product direction: {row['license']}")
        elif license_kind == "review":
            _add(errors, "PROV_LICENSE_REVIEW_REQUIRED", item_id, f"license requires owner/legal-risk review: {row['license']}")
        elif license_kind == "unknown":
            _add(errors, "PROV_LICENSE_UNKNOWN", item_id, f"license is not in the machine allow-list: {row['license']}")

        if _license_requires_notice(row["license"]) and not _truthy(row["attribution_required"]):
            _add(errors, "PROV_NOTICE_MISMATCH", item_id, f"{row['license']} requires retained attribution/notice treatment")

        proof = row["license_proof"]
        if not proof:
            _add(errors, "PROV_PROOF_MISSING", item_id, "approved record has no license proof")
        elif _is_http_url(proof):
            pass
        elif re.match(r"^https?://", proof, re.IGNORECASE):
            _add(errors, "PROV_PROOF_MISSING", item_id, f"license proof URL is invalid: {proof!r}")
        else:
            proof_path = _canonical_repo_path(proof)
            if proof_path is None:
                _add(errors, "PROV_PATH_INVALID", item_id, f"invalid license_proof path {proof!r}")
            elif proof_path not in snapshot.paths:
                _add(errors, "PROV_PROOF_MISSING", item_id, f"local license proof is absent: {proof_path}")
            elif not _is_regular_snapshot_path(snapshot, proof_path):
                _add(errors, "PROV_PATH_INVALID", item_id, f"local license proof uses unsupported mode {snapshot.paths.get(proof_path)}: {proof_path}")

        if not _truthy(row["commercial_use"]) or not _truthy(row["modification_allowed"]):
            _add(errors, "PROV_LICENSE_RESTRICTED", item_id, "commercial use and modification must both be affirmatively allowed")

        if present and mode not in {"120000", "160000"}:
            _validate_approved_relations(row, snapshot, ledger, notices, errors)

    for path, mode in sorted(snapshot.paths.items()):
        canonical = _canonical_repo_path(path)
        if canonical is None:
            if _is_scoped(path):
                _add(errors, "PROV_PATH_INVALID", path, "scoped repository path is not canonical")
            continue
        if not _is_scoped(canonical):
            continue
        if mode in {"120000", "160000"}:
            if canonical not in manifest_paths:
                _add(errors, "PROV_PATH_INVALID", canonical, f"unregistered scoped link/submodule mode {mode}")
            continue
        if canonical not in manifest_paths:
            _add(errors, _unregistered_code(canonical), canonical, f"scoped material is absent from {MANIFEST_PATH}")


def validate_provenance_worktree(errors: list[str]) -> None:
    snapshot = _worktree_snapshot(errors)
    if snapshot is not None:
        _validate_snapshot(snapshot, errors)


def validate_provenance_index(errors: list[str]) -> None:
    snapshot = _index_snapshot(errors)
    if snapshot is not None:
        _validate_snapshot(snapshot, errors)


def validate_provenance_ref(ref: str, errors: list[str]) -> None:
    snapshot = _ref_snapshot(ref, errors)
    if snapshot is not None:
        if SCANNER_PATH not in snapshot.paths:
            _add(errors, "PROV_SNAPSHOT_UNREADABLE", ref, f"activated snapshot is missing {SCANNER_PATH}")
        _validate_snapshot(snapshot, errors)

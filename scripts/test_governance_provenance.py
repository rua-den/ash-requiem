from __future__ import annotations

import csv
import json
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import governance_provenance as provenance

ROOT = Path(__file__).resolve().parents[1]


def _write_manifest(root: Path, rows: list[dict[str, str]]) -> None:
    path = root / provenance.MANIFEST_PATH
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=provenance.MANIFEST_FIELDS)
        writer.writeheader()
        writer.writerows(rows)


def _read_manifest(root: Path) -> list[dict[str, str]]:
    with (root / provenance.MANIFEST_PATH).open("r", encoding="utf-8", newline="") as handle:
        return list(csv.DictReader(handle))


def _row(
    item_id: str,
    path: str,
    *,
    kind: str = "source",
    license_name: str = "MIT",
    proof: str = "https://example.invalid/license",
    commercial: str = "YES",
    modification: str = "YES",
    attribution: str = "NO",
    status: str = "APPROVED",
) -> dict[str, str]:
    return {
        "id": item_id,
        "local_path": path,
        "kind": kind,
        "title": item_id,
        "author": "Synthetic QA Author",
        "source_url": "https://example.invalid/source",
        "source_version": "1.0",
        "license": license_name,
        "license_proof": proof,
        "commercial_use": commercial,
        "modification_allowed": modification,
        "attribution_required": attribution,
        "share_alike_or_copyleft": "",
        "imported_or_created_date": "2026-12-02",
        "feature_id": "P0-F05",
        "status": status,
        "notes": "Original synthetic QA fixture.",
    }


def _append_ledger(root: Path, row: dict[str, str], *, override: str | None = None) -> None:
    path = root / provenance.LEDGER_PATH
    existing = path.read_text(encoding="utf-8") if path.exists() else "# Provenance Ledger\n"
    body = override if override is not None else (
        f"\n## QA record {row['id']}\n"
        f"- Manifest ID: {row['id']}\n"
        f"- Local paths: {row['local_path']}\n"
        f"- Original author: {row['author']}\n"
        f"- Authoritative source: {row['source_url']}\n"
        f"- Source version/commit: {row['source_version']}\n"
        f"- License and proof: {row['license']} {row['license_proof']}\n"
        f"- Modifications: synthetic QA only\n"
        f"- Required notices: {'synthetic notice' if row['attribution_required'] == 'YES' else 'none'}\n"
        f"- Status: {row['status']}\n"
    )
    path.write_text(existing + body, encoding="utf-8")


def _append_notice(root: Path, row: dict[str, str], *, good: bool = True) -> None:
    path = root / provenance.NOTICES_PATH
    existing = path.read_text(encoding="utf-8") if path.exists() else "# Third-Party Notices\n"
    marker = row["id"] if good else "WRONG-ID"
    path.write_text(
        existing
        + f"\n## QA notice {marker}\n- Manifest ID: {marker}\n- Synthetic required notice text for QA.\n",
        encoding="utf-8",
    )


def _add_approved_material(
    root: Path,
    rel: str,
    item_id: str,
    *,
    license_name: str = "MIT",
    proof: str = "https://example.invalid/license",
    attribution: str | None = None,
    header_id: str | None = None,
    ledger_override: str | None = None,
    notice_good: bool = True,
) -> dict[str, str]:
    target = root / rel
    target.parent.mkdir(parents=True, exist_ok=True)
    suffix = target.suffix.lower()
    if suffix in provenance.DIRECT_CODE_EXTENSIONS:
        target.write_text(
            f"# Provenance-ID: {header_id or item_id}\nprint('synthetic qa')\n",
            encoding="utf-8",
        )
        kind = "source"
    else:
        target.write_bytes(b"synthetic-qa")
        kind = "asset"
    rows = _read_manifest(root)
    if attribution is None:
        attribution = "YES" if provenance._license_requires_notice(license_name) else "NO"
    row = _row(
        item_id,
        rel,
        kind=kind,
        license_name=license_name,
        proof=proof,
        attribution=attribution,
    )
    rows.append(row)
    _write_manifest(root, rows)
    _append_ledger(root, row, override=ledger_override)
    if attribution == "YES":
        _append_notice(root, row, good=notice_good)
    return row


def _git(root: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", *args],
        cwd=root,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )


def _seed_repo(root: Path) -> str:
    for args in (
        ("init",),
        ("config", "user.name", "ASH QA"),
        ("config", "user.email", "qa@example.invalid"),
        ("add", "-A"),
        ("commit", "-m", "chore(P0-F05): seed provenance QA snapshot"),
    ):
        result = _git(root, *args)
        if result.returncode != 0:
            raise RuntimeError(f"git {' '.join(args)} failed: {result.stderr}")
    return _git(root, "rev-parse", "HEAD").stdout.strip()


def _copy_candidate(parent: Path, name: str) -> tuple[Path, str]:
    dest = parent / name
    shutil.copytree(
        ROOT,
        dest,
        ignore=shutil.ignore_patterns(".git", ".godot", "build", "dist", "__pycache__"),
    )
    return dest, _seed_repo(dest)


def _validator(root: Path, *args: str) -> tuple[int, dict, str]:
    result = subprocess.run(
        [sys.executable, "scripts/validate_project.py", *args, "--json"],
        cwd=root,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    try:
        payload = json.loads(result.stdout)
    except json.JSONDecodeError as exc:
        raise AssertionError(f"validator did not return JSON: {exc}\nstdout={result.stdout}\nstderr={result.stderr}")
    return result.returncode, payload, result.stderr


def _codes(payload: dict) -> set[str]:
    return set(re.findall(r"\bPROV_[A-Z_]+\b", "\n".join(payload.get("errors", []))))


def _expect_reject(root: Path, args: tuple[str, ...], expected: set[str], label: str) -> None:
    rc, payload, stderr = _validator(root, *args)
    actual = _codes(payload)
    if rc != 1 or payload.get("ok") is not False or actual != expected:
        raise AssertionError(
            f"{label}: expected rc=1 codes={sorted(expected)}, got rc={rc} codes={sorted(actual)} "
            f"errors={payload.get('errors')} stderr={stderr}"
        )


class ProvenanceUnitTests(unittest.TestCase):
    def _archive_root(self) -> tempfile.TemporaryDirectory[str]:
        return tempfile.TemporaryDirectory()

    def test_project_owned_archive_passes(self) -> None:
        with self._archive_root() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / "scripts").mkdir()
            (root / "scripts/owned.py").write_text("print('owned')\n", encoding="utf-8")
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
            row = _row("OWNED-1", "scripts/owned.py", license_name="PROJECT_OWNED", status="PROJECT_OWNED")
            row["author"] = "ASH REQUIEM project"
            row["source_url"] = ""
            row["source_version"] = ""
            row["license_proof"] = ""
            _write_manifest(root, [row])
            errors: list[str] = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(errors)
            self.assertEqual(errors, [])

    def test_approved_source_and_asset_pass(self) -> None:
        with self._archive_root() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
            _write_manifest(root, [])
            _add_approved_material(root, "external/tool.py", "QA-SOURCE")
            _add_approved_material(root, "external/icon.png", "QA-ASSET", license_name="CC0-1.0")
            errors: list[str] = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(errors)
            self.assertEqual(errors, [])

    def test_fail_closed_license_classes(self) -> None:
        cases = [
            ("", "PROV_LICENSE_MISSING"),
            ("Unknown", "PROV_LICENSE_UNKNOWN"),
            ("CC-BY-NC-4.0", "PROV_LICENSE_RESTRICTED"),
            ("GPL-3.0-only", "PROV_LICENSE_REVIEW_REQUIRED"),
        ]
        for value, expected in cases:
            with self.subTest(value=value), self._archive_root() as tmp:
                root = Path(tmp)
                (root / "docs").mkdir()
                (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
                (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
                _write_manifest(root, [])
                _add_approved_material(root, "external/item.png", "QA-LICENSE", license_name=value)
                errors: list[str] = []
                with patch.object(provenance, "ROOT", root):
                    provenance.validate_provenance_worktree(errors)
                self.assertTrue(any(expected in item for item in errors), errors)

    def test_worktree_presence_and_type_are_independent_from_index(self) -> None:
        with self._archive_root() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / "scripts").mkdir()
            tracked = root / "scripts/owned.py"
            tracked.write_text("print('owned')\n", encoding="utf-8")
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
            row = _row("OWNED-WT", "scripts/owned.py", license_name="PROJECT_OWNED", status="PROJECT_OWNED")
            row["author"] = "ASH REQUIEM project"
            row["source_url"] = ""
            row["source_version"] = ""
            row["license_proof"] = ""
            _write_manifest(root, [row])
            _seed_repo(root)

            tracked.unlink()
            work_errors: list[str] = []
            index_errors: list[str] = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(work_errors)
                provenance.validate_provenance_index(index_errors)
            self.assertTrue(any("PROV_ACTIVE_MISSING" in item for item in work_errors), work_errors)
            self.assertEqual(index_errors, [])

            checkout = _git(root, "checkout", "--", "scripts/owned.py")
            self.assertEqual(checkout.returncode, 0, checkout.stderr)
            tracked.unlink()
            tracked.symlink_to("../docs/provenance.md")
            work_errors = []
            index_errors = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(work_errors)
                provenance.validate_provenance_index(index_errors)
            self.assertTrue(any("PROV_PATH_INVALID" in item for item in work_errors), work_errors)
            self.assertEqual(index_errors, [])

    def test_project_owned_requires_kind_feature_and_bootstrap_ledger(self) -> None:
        with self._archive_root() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / "bootstrap").mkdir()
            (root / "bootstrap/bootstrap.gd").write_text("extends Node\n", encoding="utf-8")
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
            row = _row("OWNED-BAD", "bootstrap/bootstrap.gd", kind="", license_name="PROJECT_OWNED", status="PROJECT_OWNED")
            row["author"] = "ASH REQUIEM project"
            row["source_url"] = ""
            row["source_version"] = ""
            row["license_proof"] = ""
            row["feature_id"] = "P9-F99"
            _write_manifest(root, [row])
            errors: list[str] = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(errors)
            joined = "\n".join(errors)
            self.assertIn("PROV_RECORD_INVALID", joined)
            self.assertIn("PROV_LEDGER_MISMATCH", joined)

    def test_metadata_and_local_proof_symlinks_are_rejected(self) -> None:
        with self._archive_root() as tmp, self._archive_root() as outside_tmp:
            root = Path(tmp)
            outside = Path(outside_tmp)
            (root / "docs").mkdir()
            (root / "external").mkdir()
            (root / "external/x.png").write_bytes(b"x")
            outside_manifest = outside / "manifest.csv"
            row = _row("QA-META", "external/x.png", kind="asset", license_name="CC0-1.0", status="APPROVED")
            with outside_manifest.open("w", encoding="utf-8", newline="") as handle:
                writer = csv.DictWriter(handle, fieldnames=provenance.MANIFEST_FIELDS)
                writer.writeheader(); writer.writerow(row)
            (root / provenance.MANIFEST_PATH).symlink_to(outside_manifest)
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
            errors: list[str] = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(errors)
            self.assertTrue(any("PROV_PATH_INVALID docs/asset_manifest.csv" in item for item in errors), errors)

        with self._archive_root() as tmp, self._archive_root() as outside_tmp:
            root = Path(tmp)
            outside = Path(outside_tmp)
            (root / "docs").mkdir()
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
            _write_manifest(root, [])
            proof = root / "docs/proof.txt"
            outside_proof = outside / "proof.txt"
            outside_proof.write_text("MIT", encoding="utf-8")
            proof.symlink_to(outside_proof)
            _add_approved_material(root, "external/x.png", "QA-PROOF-LINK", license_name="CC0-1.0", proof="docs/proof.txt")
            errors = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(errors)
            self.assertTrue(any("PROV_PATH_INVALID" in item and "QA-PROOF-LINK" in item for item in errors), errors)

    def test_notice_obligation_and_actual_text_are_required(self) -> None:
        with self._archive_root() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
            _write_manifest(root, [])
            _add_approved_material(root, "external/mit.py", "QA-MIT-NOTICE", license_name="MIT", attribution="NO")
            errors: list[str] = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(errors)
            self.assertTrue(any("PROV_NOTICE_MISMATCH" in item for item in errors), errors)

        with self._archive_root() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
            _write_manifest(root, [])
            row = _add_approved_material(root, "external/ccby.png", "QA-NOTICE-TEXT", license_name="CC-BY-4.0", attribution="YES")
            (root / provenance.NOTICES_PATH).write_text(
                f"# notices\n\n## QA notice {row['id']}\n- Manifest ID: {row['id']}\n",
                encoding="utf-8",
            )
            errors = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(errors)
            self.assertTrue(any("PROV_NOTICE_MISMATCH" in item for item in errors), errors)

    def test_exact_manifest_id_and_pinned_source_metadata(self) -> None:
        with self._archive_root() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text(
                "# notices\n\n## other\n- Manifest ID: QA-ID-EXTRA\n- Wrong block text.\n",
                encoding="utf-8",
            )
            _write_manifest(root, [])
            row = _add_approved_material(root, "external/id.png", "QA-ID", license_name="CC-BY-4.0", attribution="YES")
            # Replace the correct notice with a prefix-collision-only block.
            (root / provenance.NOTICES_PATH).write_text(
                "# notices\n\n## other\n- Manifest ID: QA-ID-EXTRA\n- Wrong block text.\n",
                encoding="utf-8",
            )
            rows = _read_manifest(root)
            rows[-1]["source_url"] = "https://"
            rows[-1]["source_version"] = "latest"
            _write_manifest(root, rows)
            errors: list[str] = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(errors)
            joined = "\n".join(errors)
            self.assertIn("PROV_NOTICE_MISMATCH", joined)
            self.assertIn("PROV_RECORD_INVALID", joined)

    def test_approved_ledger_requires_status_author_modifications_and_notice_treatment(self) -> None:
        with self._archive_root() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
            _write_manifest(root, [])
            _add_approved_material(
                root,
                "external/ledger_fields.py",
                "QA-LEDGER-FIELDS",
                license_name="MIT",
                attribution="YES",
                ledger_override=(
                    "\n## QA bad ledger\n"
                    "- Manifest ID: QA-LEDGER-FIELDS\n"
                    "- Local paths: external/ledger_fields.py\n"
                    "- Original author: WRONG\n"
                    "- Authoritative source: https://example.invalid/source\n"
                    "- Source version/commit: 1.0\n"
                    "- License and proof: MIT https://example.invalid/license\n"
                    "- Required notices: none\n"
                    "- Status: REJECTED\n"
                ),
            )
            errors: list[str] = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(errors)
            self.assertTrue(any("PROV_LEDGER_MISMATCH" in item for item in errors), errors)

    def test_unregistered_inactive_duplicate_and_path_rejected(self) -> None:
        with self._archive_root() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / "external").mkdir()
            (root / "external/unregistered.gd").write_text("extends Node\n", encoding="utf-8")
            (root / "external/inactive.png").write_bytes(b"x")
            (root / provenance.LEDGER_PATH).write_text("# ledger\n", encoding="utf-8")
            (root / provenance.NOTICES_PATH).write_text("# notices\n", encoding="utf-8")
            first = _row("DUP", "external/inactive.png", status="REMOVED")
            second = _row("DUP", "../escape.gd", status="REJECTED")
            _write_manifest(root, [first, second])
            errors: list[str] = []
            with patch.object(provenance, "ROOT", root):
                provenance.validate_provenance_worktree(errors)
            joined = "\n".join(errors)
            self.assertIn("PROV_UNREGISTERED_SOURCE", joined)
            self.assertIn("PROV_INACTIVE_PRESENT", joined)
            self.assertIn("PROV_RECORD_DUPLICATE", joined)
            self.assertIn("PROV_PATH_INVALID", joined)


def run_qa_negative() -> int:
    failures: list[str] = []
    with tempfile.TemporaryDirectory(prefix="ar-p0-f05-qa-") as tmp:
        parent = Path(tmp)

        try:
            root, _ = _copy_candidate(parent, "positive-approved-intake")
            _add_approved_material(root, "external/allowed.py", "QA-ALLOW-SOURCE", license_name="MIT", attribution="YES")
            _add_approved_material(root, "external/allowed.png", "QA-ALLOW-ASSET", license_name="CC0-1.0")
            rc, payload, stderr = _validator(root, "--all")
            if rc != 0 or payload.get("ok") is not True:
                raise AssertionError(f"approved synthetic intake did not pass: {payload.get('errors')} {stderr}")
            print("AR_P0_F05_POSITIVE_CASE approved-intake PASS")
        except Exception as exc:
            failures.append(f"positive-approved-intake: {exc}")
            print(f"AR_P0_F05_POSITIVE_CASE approved-intake FAIL {exc}", file=sys.stderr)

        def case(name: str, mutate, expected: set[str], args: tuple[str, ...] = ("--all",)) -> None:
            try:
                root, _ = _copy_candidate(parent, name)
                mutate(root)
                _expect_reject(root, args, expected, name)
                print(f"AR_P0_F05_NEGATIVE_CASE {name} PASS codes={','.join(sorted(expected))}")
            except Exception as exc:
                failures.append(f"{name}: {exc}")
                print(f"AR_P0_F05_NEGATIVE_CASE {name} FAIL {exc}", file=sys.stderr)

        case(
            "license-missing",
            lambda root: _add_approved_material(root, "external/missing.png", "QA-MISSING", license_name=""),
            {"PROV_LICENSE_MISSING"},
        )
        case(
            "license-unknown",
            lambda root: _add_approved_material(root, "external/unknown.png", "QA-UNKNOWN", license_name="Unknown"),
            {"PROV_LICENSE_UNKNOWN"},
        )
        case(
            "proof-missing",
            lambda root: _add_approved_material(root, "external/proof.png", "QA-PROOF", proof=""),
            {"PROV_PROOF_MISSING"},
        )

        case(
            "mit-notice-required",
            lambda root: _add_approved_material(root, "external/mit_notice.py", "QA-MIT-NOTICE", license_name="MIT", attribution="NO"),
            {"PROV_NOTICE_MISMATCH"},
        )

        def notice_text_missing(root: Path) -> None:
            row = _add_approved_material(root, "external/notice_text.png", "QA-NOTICE-TEXT", license_name="CC-BY-4.0", attribution="YES")
            (root / provenance.NOTICES_PATH).write_text(
                f"# notices\n\n## QA notice {row['id']}\n- Manifest ID: {row['id']}\n",
                encoding="utf-8",
            )
        case("notice-text-missing", notice_text_missing, {"PROV_NOTICE_MISMATCH"})

        def invalid_source(root: Path) -> None:
            row = _add_approved_material(root, "external/source.png", "QA-SOURCE-REF")
            rows = _read_manifest(root)
            for item in rows:
                if item["id"] == row["id"]:
                    item["source_url"] = "missing/upstream/source"
            _write_manifest(root, rows)
        case("source-reference-invalid", invalid_source, {"PROV_RECORD_INVALID", "PROV_LEDGER_MISMATCH"})

        def invalid_attribution(root: Path) -> None:
            row = _add_approved_material(root, "external/attr.png", "QA-ATTR")
            rows = _read_manifest(root)
            for item in rows:
                if item["id"] == row["id"]:
                    item["attribution_required"] = "MAYBE"
            _write_manifest(root, rows)
        case("attribution-treatment-invalid", invalid_attribution, {"PROV_RECORD_INVALID", "PROV_NOTICE_MISMATCH"})
        def unpinned_version(root: Path) -> None:
            row = _add_approved_material(root, "external/version.png", "QA-VERSION", license_name="CC0-1.0")
            rows = _read_manifest(root)
            for item in rows:
                if item["id"] == row["id"]:
                    item["source_version"] = "latest"
            _write_manifest(root, rows)
        case("source-version-unpinned", unpinned_version, {"PROV_LEDGER_MISMATCH", "PROV_RECORD_INVALID"})

        def local_proof_symlink(root: Path) -> None:
            outside = root.parent / "outside-proof.txt"
            outside.write_text("MIT", encoding="utf-8")
            proof = root / "docs/qa-proof.txt"
            proof.symlink_to(outside)
            _add_approved_material(root, "external/proof_link.png", "QA-PROOF-LINK", license_name="CC0-1.0", proof="docs/qa-proof.txt")
        case("local-proof-symlink", local_proof_symlink, {"PROV_PATH_INVALID"})

        def metadata_symlink(root: Path) -> None:
            outside = root.parent / "outside-notices.md"
            outside.write_text("# outside notices\n", encoding="utf-8")
            path = root / provenance.NOTICES_PATH
            path.unlink()
            path.symlink_to(outside)
        case("metadata-symlink", metadata_symlink, {"PROV_PATH_INVALID"})

        def project_owned_malformed(root: Path) -> None:
            rows = _read_manifest(root)
            rows[0]["kind"] = ""
            rows[0]["feature_id"] = "P9-F99"
            _write_manifest(root, rows)
        case("project-owned-malformed", project_owned_malformed, {"PROV_RECORD_INVALID"})

        def bootstrap_ledger_missing(root: Path) -> None:
            ledger = root / provenance.LEDGER_PATH
            text = ledger.read_text(encoding="utf-8")
            start = text.find("## PROV-0003")
            end = text.find("## PROV-0004")
            if start < 0 or end < 0:
                raise AssertionError("bootstrap ledger blocks not found")
            ledger.write_text(text[:start] + text[end:], encoding="utf-8")
        case("bootstrap-ledger-missing", bootstrap_ledger_missing, {"PROV_LEDGER_MISMATCH"})

        case(
            "license-nc",
            lambda root: _add_approved_material(root, "external/nc.png", "QA-NC", license_name="CC-BY-NC-4.0"),
            {"PROV_LICENSE_RESTRICTED"},
        )
        case(
            "license-nd",
            lambda root: _add_approved_material(root, "external/nd.png", "QA-ND", license_name="CC-BY-ND-4.0"),
            {"PROV_LICENSE_RESTRICTED"},
        )
        case(
            "license-review",
            lambda root: _add_approved_material(root, "external/gpl.py", "QA-GPL", license_name="GPL-3.0-only"),
            {"PROV_LICENSE_REVIEW_REQUIRED"},
        )

        def unregistered_asset(root: Path) -> None:
            path = root / "external/unregistered.png"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b"x")
        case("unregistered-asset", unregistered_asset, {"PROV_UNREGISTERED_ASSET"})

        def unregistered_source(root: Path) -> None:
            path = root / "external/unregistered.gd"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("extends Node\n", encoding="utf-8")
        case("unregistered-source", unregistered_source, {"PROV_UNREGISTERED_SOURCE"})

        case(
            "header-mismatch",
            lambda root: _add_approved_material(root, "external/header.py", "QA-HEADER", header_id="WRONG"),
            {"PROV_HEADER_MISMATCH"},
        )

        def ledger_mismatch(root: Path) -> None:
            _add_approved_material(
                root,
                "external/ledger.py",
                "QA-LEDGER",
                ledger_override="\n## QA bad ledger\n- Manifest ID: QA-LEDGER\n- Local paths: wrong.py\n",
            )
        case("ledger-mismatch", ledger_mismatch, {"PROV_LEDGER_MISMATCH"})

        case(
            "notice-mismatch",
            lambda root: _add_approved_material(
                root, "external/notice.py", "QA-NOTICE", attribution="YES", notice_good=False
            ),
            {"PROV_NOTICE_MISMATCH"},
        )

        def duplicate(root: Path) -> None:
            rows = _read_manifest(root)
            row = dict(rows[0])
            row["local_path"] = "external/duplicate.py"
            (root / "external").mkdir(exist_ok=True)
            (root / "external/duplicate.py").write_text("print('x')\n", encoding="utf-8")
            rows.append(row)
            _write_manifest(root, rows)
        case("duplicate-id", duplicate, {"PROV_RECORD_DUPLICATE"})

        def malformed(root: Path) -> None:
            rows = _read_manifest(root)
            rows[0]["title"] = ""
            _write_manifest(root, rows)
        case("record-invalid", malformed, {"PROV_RECORD_INVALID"})

        def traversal(root: Path) -> None:
            rows = _read_manifest(root)
            rows[0]["local_path"] = "../escape.py"
            _write_manifest(root, rows)
        case("path-traversal", traversal, {"PROV_PATH_INVALID", "PROV_UNREGISTERED_SOURCE"})

        def symlink(root: Path) -> None:
            target = root / "external/link.gd"
            target.parent.mkdir(parents=True, exist_ok=True)
            target.symlink_to("../scripts/validate_project.py")
            _git(root, "add", "external/link.gd")
        case("scoped-symlink", symlink, {"PROV_PATH_INVALID"})

        def tracked_ignored(root: Path) -> None:
            (root / ".gitignore").write_text(".godot/\n", encoding="utf-8")
            path = root / ".godot/tracked.gd"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("extends Node\n", encoding="utf-8")
            _git(root, "add", "-f", ".godot/tracked.gd")
        case("tracked-ignored-source", tracked_ignored, {"PROV_UNREGISTERED_SOURCE"})

        try:
            root, _ = _copy_candidate(parent, "staged-snapshot")
            _add_approved_material(root, "external/staged.png", "QA-STAGED", license_name="Unknown", attribution="YES")
            _git(root, "add", "external/staged.png", provenance.MANIFEST_PATH, provenance.LEDGER_PATH, provenance.NOTICES_PATH)
            rows = _read_manifest(root)
            for row in rows:
                if row["id"] == "QA-STAGED":
                    row["license"] = "MIT"
            _write_manifest(root, rows)
            _expect_reject(root, ("--staged",), {"PROV_LICENSE_UNKNOWN"}, "staged-snapshot")
            print("AR_P0_F05_NEGATIVE_CASE staged-snapshot PASS codes=PROV_LICENSE_UNKNOWN")
            ledger_path = root / provenance.LEDGER_PATH
            ledger_text = ledger_path.read_text(encoding="utf-8").replace(
                "Unknown https://example.invalid/license",
                "MIT https://example.invalid/license",
            )
            ledger_path.write_text(ledger_text, encoding="utf-8")
            _git(root, "add", provenance.MANIFEST_PATH, provenance.LEDGER_PATH)
            rc, payload, stderr = _validator(root, "--staged")
            if rc != 0 or payload.get("ok") is not True:
                raise AssertionError(f"repaired staged snapshot did not pass: {payload.get('errors')} {stderr}")
            print("AR_P0_F05_POSITIVE_CASE staged-repair PASS")
        except Exception as exc:
            failures.append(f"staged-snapshot: {exc}")
            print(f"AR_P0_F05_NEGATIVE_CASE staged-snapshot FAIL {exc}", file=sys.stderr)

        try:
            root, base = _copy_candidate(parent, "range-unsafe-then-removed")
            path = root / "external/range.png"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b"x")
            _git(root, "add", "external/range.png")
            _git(root, "commit", "-m", "test(P0-F05): introduce unsafe range fixture")
            path.unlink()
            _git(root, "add", "-A")
            _git(root, "commit", "-m", "test(P0-F05): remove unsafe range fixture")
            _expect_reject(root, ("--base-ref", base), {"PROV_UNREGISTERED_ASSET"}, "range-unsafe-then-removed")
            print("AR_P0_F05_NEGATIVE_CASE range-unsafe-then-removed PASS codes=PROV_UNREGISTERED_ASSET")
        except Exception as exc:
            failures.append(f"range-unsafe-then-removed: {exc}")
            print(f"AR_P0_F05_NEGATIVE_CASE range-unsafe-then-removed FAIL {exc}", file=sys.stderr)

        try:
            root, base = _copy_candidate(parent, "range-clean-approved")
            _add_approved_material(root, "external/range_ok.py", "QA-RANGE-OK", license_name="MIT")
            _git(root, "add", "-A")
            commit = _git(root, "commit", "-m", "test(P0-F05): add approved range fixture")
            if commit.returncode != 0:
                raise AssertionError(f"clean range commit failed: {commit.stderr}")
            rc, payload, stderr = _validator(root, "--base-ref", base)
            if rc != 0 or payload.get("ok") is not True:
                raise AssertionError(f"clean approved range did not pass: {payload.get('errors')} {stderr}")
            print("AR_P0_F05_POSITIVE_CASE clean-range PASS")
        except Exception as exc:
            failures.append(f"range-clean-approved: {exc}")
            print(f"AR_P0_F05_POSITIVE_CASE clean-range FAIL {exc}", file=sys.stderr)

        try:
            root, _ = _copy_candidate(parent, "worktree-delete-vs-index")
            tracked = root / "tests/unit/intentional_failure.gd"
            tracked.unlink()
            _expect_reject(root, ("--all",), {"PROV_ACTIVE_MISSING"}, "worktree-delete-vs-index")
            rc, payload, stderr = _validator(root, "--staged")
            if rc != 0 or payload.get("ok") is not True:
                raise AssertionError(f"index snapshot changed after unstaged deletion: {payload.get('errors')} {stderr}")
            print("AR_P0_F05_NEGATIVE_CASE worktree-delete PASS codes=PROV_ACTIVE_MISSING")
            print("AR_P0_F05_POSITIVE_CASE index-retains-deleted PASS")
        except Exception as exc:
            failures.append(f"worktree-delete-vs-index: {exc}")
            print(f"AR_P0_F05_NEGATIVE_CASE worktree-delete-vs-index FAIL {exc}", file=sys.stderr)

        try:
            root, _ = _copy_candidate(parent, "worktree-symlink-vs-index")
            tracked = root / "tests/unit/intentional_failure.gd"
            tracked.unlink()
            tracked.symlink_to("../../bootstrap/bootstrap.gd")
            _expect_reject(root, ("--all",), {"PROV_PATH_INVALID"}, "worktree-symlink-vs-index")
            rc, payload, stderr = _validator(root, "--staged")
            if rc != 0 or payload.get("ok") is not True:
                raise AssertionError(f"index snapshot changed after unstaged type mutation: {payload.get('errors')} {stderr}")
            print("AR_P0_F05_NEGATIVE_CASE worktree-symlink PASS codes=PROV_PATH_INVALID")
            print("AR_P0_F05_POSITIVE_CASE index-retains-regular-type PASS")
        except Exception as exc:
            failures.append(f"worktree-symlink-vs-index: {exc}")
            print(f"AR_P0_F05_NEGATIVE_CASE worktree-symlink-vs-index FAIL {exc}", file=sys.stderr)

        try:
            root, _ = _copy_candidate(parent, "inactive-present")
            path = root / "external/inactive.png"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b"x")
            rows = _read_manifest(root)
            row = _row("QA-INACTIVE", "external/inactive.png", kind="asset", status="REMOVED")
            rows.append(row)
            _write_manifest(root, rows)
            _expect_reject(root, ("--all",), {"PROV_INACTIVE_PRESENT"}, "inactive-present")
            path.unlink()
            rc, payload, stderr = _validator(root, "--all")
            if rc != 0 or payload.get("ok") is not True:
                raise AssertionError(f"clean removal did not pass: {payload.get('errors')} {stderr}")
            print("AR_P0_F05_NEGATIVE_CASE inactive-removal PASS")
        except Exception as exc:
            failures.append(f"inactive-removal: {exc}")
            print(f"AR_P0_F05_NEGATIVE_CASE inactive-removal FAIL {exc}", file=sys.stderr)

    if failures:
        print("AR_P0_F05_NEGATIVE_INVALID " + " | ".join(failures), file=sys.stderr)
        return 2
    print("AR_P0_F05_NEGATIVE_VERIFIED")
    return 1


if __name__ == "__main__":
    if "--qa-negative" in sys.argv:
        raise SystemExit(run_qa_negative())
    unittest.main(verbosity=2)

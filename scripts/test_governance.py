#!/usr/bin/env python3
"""Regression tests for the ASH REQUIEM governance layer."""

from __future__ import annotations

import copy
import csv
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import validate_commit_message as commit_validator
import validate_project as validator


class GovernanceValidatorTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.baseline = json.loads(validator.STATUS_PATH.read_text(encoding="utf-8"))

    def validate(self, status: dict) -> list[str]:
        errors: list[str] = []
        warnings: list[str] = []
        validator.validate_status(status, errors, warnings)
        return errors

    def test_baseline_status_is_valid(self) -> None:
        self.assertEqual(self.validate(copy.deepcopy(self.baseline)), [])

    def test_malformed_json_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            path = root / "bad.json"
            path.write_text("{not valid", encoding="utf-8")
            errors: list[str] = []
            with patch.object(validator, "ROOT", root):
                self.assertIsNone(validator.read_json(path, errors))
            self.assertTrue(any("invalid JSON" in value for value in errors), errors)

    def test_path_label_handles_external_file(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "outside.json"
            self.assertEqual(validator.path_label(path), str(path))

    def test_goal_statement_is_hard_locked(self) -> None:
        status = copy.deepcopy(self.baseline)
        status["goal_lock"]["statement"] = "Build anything the current agent prefers."
        errors = self.validate(status)
        self.assertTrue(any("protected AR-CLV1" in value for value in errors), errors)

    def test_unknown_feature_is_rejected(self) -> None:
        status = copy.deepcopy(self.baseline)
        status["features"]["P9-F99"] = {"status": "PLANNED"}
        errors = self.validate(status)
        self.assertTrue(any("feature keys mismatch" in value for value in errors), errors)

    def test_dependency_must_pass_before_ready(self) -> None:
        status = copy.deepcopy(self.baseline)
        status["features"]["P0-F02"] = {
            "status": "READY",
            "spec": "docs/features/P0-F01-governance-and-goal-lock.md",
        }
        status["active_feature"] = "P0-F02"
        errors = self.validate(status)
        self.assertTrue(any("dependency P0-F01" in value for value in errors), errors)

    def test_feature_pass_requires_evidence(self) -> None:
        status = copy.deepcopy(self.baseline)
        entry = status["features"]["P0-F01"]
        entry["status"] = "PASS"
        entry["test_evidence"] = []
        entry["review_evidence"] = []
        entry["playtest_evidence"] = []
        entry["verified_commit"] = "1234567"
        entry["blockers"] = []
        errors = self.validate(status)
        self.assertTrue(any("test_evidence" in value for value in errors), errors)
        self.assertTrue(any("review_evidence" in value for value in errors), errors)

    def test_phase_pass_requires_all_features(self) -> None:
        status = copy.deepcopy(self.baseline)
        status["phases"]["P0"]["status"] = "PASS"
        status["phases"]["P0"]["gate_evidence"] = ["docs/INDEX.md"]
        status["phases"]["P0"]["verified_commit"] = "1234567"
        errors = self.validate(status)
        self.assertTrue(any("P0 PASS requires P0-F01" in value for value in errors), errors)

    def test_only_one_execution_active_feature(self) -> None:
        status = copy.deepcopy(self.baseline)
        status["features"]["P0-F02"] = {
            "status": "IN_PROGRESS",
            "spec": "docs/features/P0-F01-governance-and-goal-lock.md",
        }
        errors = self.validate(status)
        self.assertTrue(any("only one execution-active feature" in value for value in errors), errors)

    def test_illegal_transition_is_rejected(self) -> None:
        old = copy.deepcopy(self.baseline)
        new = copy.deepcopy(self.baseline)
        old["features"]["P0-F01"]["status"] = "IN_PROGRESS"
        new["features"]["P0-F01"]["status"] = "PASS"
        errors: list[str] = []
        validator.validate_transitions(old, new, errors)
        self.assertTrue(any("illegal feature transition" in value for value in errors), errors)

    def test_deferred_requires_accepted_adr(self) -> None:
        status = copy.deepcopy(self.baseline)
        status["features"]["P0-F02"] = {
            "status": "DEFERRED",
            "defer_adr": "docs/INDEX.md",
        }
        errors = self.validate(status)
        self.assertTrue(any("not owner-accepted" in value for value in errors), errors)

    def test_adr_acceptance_requires_status_and_owner_decision(self) -> None:
        pending = "- **Status:** ACCEPTED\n- Decision: PENDING\n"
        accepted = "- **Status:** ACCEPTED\n- Decision: ACCEPTED\n"
        self.assertFalse(validator.adr_text_is_accepted(pending))
        self.assertTrue(validator.adr_text_is_accepted(accepted))

    def test_enforcement_files_are_required(self) -> None:
        critical = {
            ".github/workflows/governance.yml",
            ".githooks/pre-commit",
            ".githooks/commit-msg",
            ".githooks/pre-push",
            "scripts/validate_project.py",
            "scripts/validate_commit_message.py",
            "scripts/test_governance.py",
            "scripts/run_checks.py",
            "scripts/install-hooks.sh",
            "scripts/install-hooks.ps1",
        }
        self.assertTrue(critical.issubset(validator.REQUIRED_FILES))

    def test_missing_required_file_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            errors: list[str] = []
            with patch.object(validator, "ROOT", Path(tmp)), patch.object(
                validator, "REQUIRED_FILES", {"critical.txt"}
            ):
                validator.validate_required_files(errors)
            self.assertEqual(errors, ["missing required file: critical.txt"])

    def test_diff_filter_includes_deletions(self) -> None:
        self.assertIn("D", validator.DIFF_FILTER)

    def test_local_protected_change_requires_accepted_adr_after_bootstrap(self) -> None:
        base = copy.deepcopy(self.baseline)
        current = copy.deepcopy(self.baseline)
        base["features"]["P0-F01"]["status"] = "PASS"
        current["features"]["P0-F01"]["status"] = "PASS"
        errors: list[str] = []
        validator.validate_change_policy(
            base, current, ["AGENTS.md"], errors, lambda _path: None, "test change"
        )
        self.assertTrue(any("owner-accepted ADR" in value for value in errors), errors)

    def test_remote_policy_rejects_illegal_transition(self) -> None:
        base = copy.deepcopy(self.baseline)
        current = copy.deepcopy(self.baseline)
        base["features"]["P0-F01"]["status"] = "IN_PROGRESS"
        current["features"]["P0-F01"]["status"] = "PASS"
        errors: list[str] = []
        validator.validate_change_policy(base, current, [], errors, lambda _path: None, "remote commit")
        self.assertTrue(any("illegal feature transition" in value for value in errors), errors)

    def test_remote_policy_accepts_changed_owner_accepted_adr(self) -> None:
        base = copy.deepcopy(self.baseline)
        current = copy.deepcopy(self.baseline)
        base["features"]["P0-F01"]["status"] = "PASS"
        current["features"]["P0-F01"]["status"] = "PASS"
        adr = "docs/decisions/ADR-9999-change-policy.md"
        accepted_text = "- **Status:** ACCEPTED\n- Decision: ACCEPTED\n"
        errors: list[str] = []
        validator.validate_change_policy(
            base,
            current,
            ["AGENTS.md", adr],
            errors,
            lambda path: accepted_text if path == adr else None,
            "remote commit",
        )
        self.assertEqual(errors, [])

    def test_invalid_asset_provenance_is_rejected(self) -> None:
        headers = [
            "id", "local_path", "kind", "title", "author", "source_url", "source_version",
            "license", "license_proof", "commercial_use", "modification_allowed",
            "attribution_required", "share_alike_or_copyleft", "imported_or_created_date",
            "feature_id", "status", "notes",
        ]
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / "external").mkdir()
            (root / "external" / "unsafe.png").write_bytes(b"not-a-real-png")
            with (root / "docs" / "asset_manifest.csv").open("w", encoding="utf-8", newline="") as handle:
                writer = csv.DictWriter(handle, fieldnames=headers)
                writer.writeheader()
                writer.writerow({
                    "id": "ASSET-1", "local_path": "external/unsafe.png", "kind": "texture",
                    "title": "Unsafe", "author": "Unknown", "source_url": "https://example.invalid/unsafe",
                    "source_version": "1", "license": "Unknown", "license_proof": "",
                    "commercial_use": "NO", "modification_allowed": "", "attribution_required": "UNKNOWN",
                    "share_alike_or_copyleft": "UNKNOWN", "imported_or_created_date": "2026-12-02",
                    "feature_id": "P0-F01", "status": "APPROVED", "notes": "negative fixture",
                })
            errors: list[str] = []
            with patch.object(validator, "ROOT", root):
                validator.validate_asset_manifest(errors)
            self.assertTrue(any("missing license_proof" in value for value in errors), errors)
            self.assertTrue(any("not confirmed for commercial use" in value for value in errors), errors)

    def test_production_to_spike_reference_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "game").mkdir()
            (root / "game" / "bad.gd").write_text(
                'const SPIKE = preload("res://spikes/test.gd")\n', encoding="utf-8"
            )
            errors: list[str] = []
            with patch.object(validator, "ROOT", root):
                validator.validate_spike_isolation(errors)
            self.assertTrue(any("disposable spike code" in value for value in errors), errors)

    def test_commit_message_policy(self) -> None:
        features = set(validator.FEATURE_DEPENDENCIES)
        self.assertTrue(commit_validator.is_valid_message(
            "feat(P2-F05): add combat action validation", features, False
        ))
        self.assertFalse(commit_validator.is_valid_message(
            "feat(P9-F99): invent an unknown feature", features, False
        ))
        self.assertFalse(commit_validator.is_valid_message("update things", features, False))
        self.assertTrue(commit_validator.is_valid_message(
            "docs(governance): bootstrap repository rules", features, True
        ))
        self.assertFalse(commit_validator.is_valid_message(
            "docs(governance): bypass a passed bootstrap", features, False
        ))


if __name__ == "__main__":
    unittest.main(verbosity=2)

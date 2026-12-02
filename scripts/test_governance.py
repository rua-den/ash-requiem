#!/usr/bin/env python3
"""Regression tests for the governance validator."""

from __future__ import annotations

import copy
import json
import tempfile
import unittest
from pathlib import Path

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
        status["features"]["P0-F01"]["status"] = "PASS"
        status["features"]["P0-F01"]["verified_commit"] = "1234567"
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
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "ADR-9999-test.md"
            path.write_text("- **Status:** ACCEPTED\n- Decision: PENDING\n", encoding="utf-8")
            self.assertFalse(validator.adr_is_accepted(path))
            path.write_text("- **Status:** ACCEPTED\n- Decision: ACCEPTED\n", encoding="utf-8")
            self.assertTrue(validator.adr_is_accepted(path))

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

    def test_staged_diff_includes_deletions(self) -> None:
        self.assertIn("D", validator.STAGED_DIFF_FILTER)


if __name__ == "__main__":
    unittest.main(verbosity=2)

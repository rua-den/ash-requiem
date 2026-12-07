from __future__ import annotations
import re
from pathlib import Path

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
FEATURE_STATUSES = {"PLANNED","READY","IN_PROGRESS","TESTING","REVIEW","FIXING","PASS","BLOCKED","DEFERRED"}
PHASE_STATUSES = {"PLANNED","READY","IN_PROGRESS","REVIEW","PASS","BLOCKED","DEFERRED"}
EXECUTION_ACTIVE = {"IN_PROGRESS","TESTING","REVIEW","FIXING"}
STARTABLE_OR_LATER = {"READY","IN_PROGRESS","TESTING","REVIEW","FIXING","PASS"}
BATCHABLE_PASS_SOURCES = {"READY","IN_PROGRESS","TESTING","REVIEW","FIXING"}
COMMIT_RE = re.compile(r"^[0-9a-f]{7,40}$")
ADR_PATH_RE = re.compile(r"docs/decisions/ADR-\d{4}-.+\.md$")
SPEC_TEST_ID_RE = re.compile(r"\b(P\d-F\d{2}-T\d{2})\b")
DIFF_FILTER = "ACMRD"
PHASE_FEATURES = {
 "P0":["P0-F01","P0-F02","P0-F03","P0-F04","P0-F05","P0-F06"],
 "P1":["P1-F01","P1-F02","P1-F03","P1-F04","P1-F05"],
 "P2":["P2-F01","P2-F02","P2-F03","P2-F04","P2-F05","P2-F06","P2-F07","P2-F08","P2-F09","P2-F10","P2-F11"],
 "P3":["P3-F01","P3-F02","P3-F03","P3-F04","P3-F05","P3-F06","P3-F07","P3-F08"],
 "P4":["P4-F01","P4-F02","P4-F03","P4-F04","P4-F05","P4-F06"],
 "P5":["P5-F01","P5-F02","P5-F03","P5-F04","P5-F05","P5-F06","P5-F07"],
 "P6":["P6-F01","P6-F02","P6-F03","P6-F04","P6-F05","P6-F06"],
 "P7":["P7-F01","P7-F02","P7-F03","P7-F04","P7-F05","P7-F06"],
}
FEATURE_DEPENDENCIES = {
 "P0-F01":[],"P0-F02":["P0-F01"],"P0-F03":["P0-F02"],"P0-F04":["P0-F02","P0-F03"],"P0-F05":["P0-F01"],"P0-F06":["P0-F02","P0-F04","P0-F05"],
 "P1-F01":["P0-F06"],"P1-F02":["P1-F01"],"P1-F03":["P0-F04"],"P1-F04":["P1-F03"],"P1-F05":["P1-F01","P1-F02","P1-F03","P1-F04"],
 "P2-F01":["P1-F05"],"P2-F02":["P2-F01"],"P2-F03":["P2-F02"],"P2-F04":["P2-F02","P2-F03"],"P2-F05":["P1-F05"],"P2-F06":["P2-F01","P2-F05"],"P2-F07":["P2-F05","P2-F06"],"P2-F08":["P2-F05","P2-F06"],"P2-F09":["P2-F06","P2-F07","P2-F08"],"P2-F10":["P2-F01","P2-F02","P2-F03","P2-F04","P2-F05","P2-F06","P2-F07","P2-F08","P2-F09"],"P2-F11":["P2-F01","P2-F02","P2-F03","P2-F04","P2-F05","P2-F06","P2-F07","P2-F08","P2-F09","P2-F10"],
 "P3-F01":["P2-F11"],"P3-F02":["P3-F01"],"P3-F03":["P2-F02","P2-F04","P3-F01"],"P3-F04":["P2-F02","P2-F06"],"P3-F05":["P2-F06","P2-F09","P3-F04"],"P3-F06":["P3-F01","P3-F04","P3-F05"],"P3-F07":["P3-F03","P3-F06"],"P3-F08":["P3-F01","P3-F02","P3-F03","P3-F04","P3-F05","P3-F06","P3-F07"],
 "P4-F01":["P3-F08"],"P4-F02":["P4-F01"],"P4-F03":["P4-F02"],"P4-F04":["P4-F02","P4-F03"],"P4-F05":["P4-F01","P4-F02","P4-F03","P4-F04"],"P4-F06":["P4-F01","P4-F02","P4-F03","P4-F04","P4-F05"],
 "P5-F01":["P4-F06"],"P5-F02":["P5-F01"],"P5-F03":["P3-F05","P5-F01"],"P5-F04":["P5-F02","P5-F03","P2-F04"],"P5-F05":["P5-F02","P5-F03","P5-F04"],"P5-F06":["P5-F02","P5-F05"],"P5-F07":["P5-F01","P5-F02","P5-F03","P5-F04","P5-F05","P5-F06"],
 "P6-F01":["P5-F07"],"P6-F02":["P6-F01"],"P6-F03":["P6-F01"],"P6-F04":["P5-F07"],"P6-F05":["P6-F03","P6-F04"],"P6-F06":["P6-F01","P6-F02","P6-F03","P6-F04","P6-F05"],
 "P7-F01":["P6-F06"],"P7-F02":["P7-F01"],"P7-F03":["P7-F02","P6-F01"],"P7-F04":["P7-F03","P0-F06"],"P7-F05":["P7-F04"],"P7-F06":["P7-F05"],
}
MANUAL_EVIDENCE_FEATURES = {"P1-F01","P1-F02","P1-F03","P1-F04","P2-F02","P2-F03","P2-F04","P2-F09",*PHASE_FEATURES["P3"],*PHASE_FEATURES["P4"],*PHASE_FEATURES["P5"],"P6-F03","P6-F04","P6-F05","P6-F06","P7-F02","P7-F03","P7-F04","P7-F05","P7-F06"}
PROTECTED_PATTERNS = {
 "AGENTS.md","CLAUDE.md","docs/CODEX_PROJECT_INSTRUCTION.md","docs/INDEX.md","docs/PROJECT_CHARTER.md","docs/GAMEPLAY_CONTRACT.md","docs/PLAN_REVIEW.md","docs/ROADMAP.md","docs/FEATURE_CATALOG.md","docs/ARCHITECTURE.md","docs/FEATURE_WORKFLOW.md","docs/GOVERNANCE_ENFORCEMENT.md","docs/decisions/README.md","docs/EXECUTION_PROTOCOL.md","docs/TEST_STRATEGY.md","docs/REVIEW_PROTOCOL.md","docs/THIRD_PARTY_POLICY.md","docs/templates/**","scripts/validate_project.py","scripts/governance_*.py","scripts/validate_commit_message.py","scripts/test_governance*.py","scripts/run_checks.py",".github/workflows/**",".githooks/pre-commit",".githooks/commit-msg",".githooks/pre-push",
}
FEATURE_TRANSITIONS = {
 "PLANNED":{"PLANNED","READY","BLOCKED","DEFERRED"},"READY":{"READY","IN_PROGRESS","PLANNED","BLOCKED","DEFERRED"},"IN_PROGRESS":{"IN_PROGRESS","TESTING","BLOCKED"},"TESTING":{"TESTING","IN_PROGRESS","REVIEW","FIXING","BLOCKED"},"REVIEW":{"REVIEW","FIXING","PASS","BLOCKED"},"FIXING":{"FIXING","TESTING","BLOCKED"},"PASS":{"PASS"},"BLOCKED":{"BLOCKED","PLANNED","READY","IN_PROGRESS","DEFERRED"},"DEFERRED":{"DEFERRED","PLANNED"},
}
PHASE_TRANSITIONS = {"PLANNED":{"PLANNED","READY","BLOCKED","DEFERRED"},"READY":{"READY","IN_PROGRESS","BLOCKED","DEFERRED"},"IN_PROGRESS":{"IN_PROGRESS","REVIEW","BLOCKED"},"REVIEW":{"REVIEW","IN_PROGRESS","PASS","BLOCKED"},"PASS":{"PASS"},"BLOCKED":{"BLOCKED","PLANNED","READY","IN_PROGRESS","DEFERRED"},"DEFERRED":{"DEFERRED","PLANNED"}}
ASSET_EXTENSIONS = {".glb",".gltf",".fbx",".obj",".dae",".png",".jpg",".jpeg",".webp",".svg",".wav",".ogg",".mp3",".flac",".ttf",".otf",".woff",".woff2"}
REQUIRED_FILES = {
 "README.md","AGENTS.md","CLAUDE.md","THIRD_PARTY_NOTICES.md",".github/pull_request_template.md",".github/workflows/governance.yml",".githooks/pre-commit",".githooks/commit-msg",".githooks/pre-push","scripts/validate_project.py","scripts/governance_config.py","scripts/governance_io.py","scripts/governance_gate.py","scripts/governance_status.py","scripts/governance_history.py","scripts/validate_commit_message.py","scripts/test_governance.py","scripts/test_governance_hardening.py","scripts/run_checks.py","scripts/install-hooks.sh","scripts/install-hooks.ps1","docs/INDEX.md","docs/PROJECT_CHARTER.md","docs/GAMEPLAY_CONTRACT.md","docs/PLAN_REVIEW.md","docs/CODEX_PROJECT_INSTRUCTION.md","docs/ROADMAP.md","docs/FEATURE_CATALOG.md","docs/ARCHITECTURE.md","docs/FEATURE_WORKFLOW.md","docs/GOVERNANCE_ENFORCEMENT.md","docs/EXECUTION_PROTOCOL.md","docs/TEST_STRATEGY.md","docs/REVIEW_PROTOCOL.md","docs/THIRD_PARTY_POLICY.md","docs/PROJECT_STATUS.json","docs/BACKLOG.md","docs/provenance.md","docs/asset_manifest.csv","docs/decisions/README.md","docs/decisions/ADR-0001-governance-and-clean-project.md","docs/decisions/ADR-0002-batched-delivery.md","docs/decisions/ADR-0003-feature-contract-workflow.md","docs/decisions/ADR-0004-governance-hardening-and-scope-boundary.md","docs/features/README.md","docs/features/P0-F01-governance-and-goal-lock.md","docs/features/P0-F02-clean-godot-bootstrap.md","docs/features/P0-F05-provenance-enforcement.md","docs/templates/ADR.md","docs/templates/FEATURE_SPEC.md","docs/templates/FEATURE_GATE.json","docs/templates/TEST_REPORT.md","docs/templates/REVIEW_REPORT.md","docs/templates/PLAYTEST_REPORT.md","docs/templates/PHASE_GATE_REPORT.md",
}

# ADR-0015: exact, maintenance-only procedure inventory. These roots must not
# be authorized by an old ordinary feature wildcard.
SKILL_NAMES = ('ash-governance', 'ash-feature-development', 'ash-quality-assurance',
               'ash-independent-review', 'ash-release-gate', 'ash-handoff')
SKILL_ROOTS = ('.agents/skills', '.claude/skills', 'docs/skills')
SKILL_FILES = frozenset({f'{root}/{name}/SKILL.md' for root in SKILL_ROOTS[:2] for name in SKILL_NAMES}
                        | {'docs/skills/INDEX.md'})
SKILL_TOOL_FILES = frozenset({'scripts/governance_skills.py', 'scripts/test_governance_skills.py'})
SKILL_AUTH_BASE = 'ab7dac833690c72c1437ee64aeff53aaa265f981'
REQUIRED_FILES.update(SKILL_FILES | SKILL_TOOL_FILES)
PROTECTED_PATTERNS.update({root + '/**' for root in SKILL_ROOTS} | set(SKILL_ROOTS) | SKILL_TOOL_FILES)


def skill_protected(path: str) -> bool:
    lower = path.casefold()
    return lower in SKILL_TOOL_FILES or any(lower == root or lower.startswith(root + '/') for root in SKILL_ROOTS)

# ADR-0032: bounded parallel lanes inside the active phase. The status file may
# only lower this cap. Hub files are edited by at most one lane at a time, by
# claim; owned lane paths may not include hubs or protected paths.
MAX_PARALLEL_LANES = 3
SHARED_HUB_FILES = frozenset({
    'game/player/player.gd', 'game/combat/action_runner.gd', 'game/player/player_motor.gd',
    'game/player/player_input.gd', 'tests/test_runner.gd', 'project.godot',
})
LANE_SHARED_LEDGERS = frozenset({'docs/PROJECT_STATUS.json', 'docs/asset_manifest.csv'})
LANE_PATH_RE = re.compile(r'[A-Za-z0-9_.@-]+(?:/[A-Za-z0-9_.@-]+)*(?:/\*\*)?')


def lane_path_overlaps(a: str, b: str) -> bool:
    """Owned lane paths are exact files or `dir/**`, so overlap is decidable."""
    da, db = a.endswith('/**'), b.endswith('/**')
    pa, pb = a[:-3] if da else a, b[:-3] if db else b
    if da and db:
        return pa == pb or pa.startswith(pb + '/') or pb.startswith(pa + '/')
    if da:
        return pb.startswith(pa + '/')
    if db:
        return pa.startswith(pb + '/')
    return pa == pb


def lane_path_covers(pattern: str, path: str) -> bool:
    return path.startswith(pattern[:-3] + '/') if pattern.endswith('/**') else path == pattern

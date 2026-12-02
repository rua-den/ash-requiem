# P0-F02 — Clean Godot bootstrap

- **Phase:** P0
- **Status:** PASS
- **Owner/builder:** OpenAI implementation agent
- **Reviewer:** clean-context implementation/DoD review
- **Dependencies:** `P0-F01` — PASS
- **Referenced ADRs:** ADR-0001, ADR-0002, ADR-0003, ADR-0004, ADR-0005
- **Gate evidence:** `docs/evidence/P0-F02/gate.json`
- **Candidate:** `b11a7e97202015f92300e22b0db2b2e73fee938a`
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## 1. Outcome

The repository is now a minimal, original Godot project that:

- uses official Godot `4.7.2-stable`;
- imports and starts without project-actionable Godot warnings/errors;
- launches one project-owned primitive diagnostic scene;
- supports a bounded startup smoke;
- builds and launches a Windows x86_64 development export;
- contains no copied demo tree or gameplay architecture.

This feature proves only the engine/toolchain/export foundation.

## 2. Toolchain contract

- Engine identity: `4.7.2.stable.official.ed1daf0bf`
- Standard GDScript build, not .NET
- Linux artifact: `Godot_v4.7.2-stable_linux.x86_64.zip`
- Windows artifact: `Godot_v4.7.2-stable_win64.exe.zip`
- Export templates: `Godot_v4.7.2-stable_export_templates.tpz`
- Checksum source: official `SHA512-SUMS.txt`
- Windows template directory: `%APPDATA%\Godot\export_templates\4.7.2.stable\`

The feature workflow downloads official tools outside tracked content, verifies SHA-512, validates exact engine identity, and stops on mismatch. Engine binaries, archives, templates, build output, and `.godot/` cache are not committed.

## 3. Scope Contract

### In-scope behavior

- Godot recognizes the repository as a new 4.7.2 project.
- The configured main scene uses only Godot-native/project-owned primitives.
- Startup logs `ASH_REQUIEM_BOOTSTRAP_READY` and engine identity.
- Smoke mode processes multiple frames, logs `ASH_REQUIEM_BOOTSTRAP_FRAME_READY`, and exits 0.
- Cache-free import/startup succeeds.
- Import/startup succeeds from a repository path containing spaces.
- Windows development export builds and launches outside the editor.
- Governance documentation is excluded from Godot resource scanning/export.
- Project Godot logs contain no actionable `ERROR:` or `WARNING:` entry.

### Deliverables

- `project.godot`
- `export_presets.cfg`
- `.gitignore`
- `.gitattributes`
- `docs/.gdignore`
- `bootstrap/main.tscn`
- `bootstrap/bootstrap.gd`
- `.github/workflows/p0-f02-bootstrap.yml`, authorized by ADR-0005
- complete P0-F02 evidence and machine gate

### Allowed paths

- `project.godot`
- `export_presets.cfg`
- `.gitignore`
- `.gitattributes`
- `bootstrap/**`
- `assets/project_owned/bootstrap/**`
- `docs/.gdignore`
- `docs/features/P0-F02-clean-godot-bootstrap.md`
- `docs/evidence/P0-F02/**`
- `docs/PROJECT_STATUS.json`
- `docs/asset_manifest.csv`
- `docs/provenance.md`
- `THIRD_PARTY_NOTICES.md`

### Conditional path used

`.github/workflows/p0-f02-bootstrap.yml` is narrowly authorized by ADR-0005 for official toolchain verification and P0-F02 Linux/Windows smoke only. It is not the general CI owned by P0-F06.

### Forbidden scope preserved

No `game/**`, `spikes/**`, `addons/**`, `third_party/**`, reusable test harness, player, input convention, combat, camera system, targeting, enemy, animation system, UI, audio content, style, soul, external plugin, external asset pack, GDQuest file, or Axis material was introduced.

## 4. Architecture and state ownership

- `project.godot` owns engine/project settings.
- `bootstrap/**` owns diagnostic presentation and bounded smoke exit only.
- `export_presets.cfg` owns one Windows development preset.
- `docs/.gdignore` keeps governance files outside Godot’s resource universe.
- The P0-F02 workflow owns temporary tool acquisition and acceptance proof only.

The bootstrap scene is not the future player, arena, UI root, service root, or combat composition root.

Locked settings:

- project name `ASH REQUIEM`;
- main scene `res://bootstrap/main.tscn`;
- Forward+;
- Jolt Physics;
- 60 Hz physics;
- 60 FPS development cap;
- no autoload;
- no network/service dependency.

## 5. Data and provenance

- Godot source resources are text-based where practical.
- Generated `.godot/`, builds, and local tool downloads are ignored.
- No generated import cache is committed.
- The scene uses only built-in meshes/materials/lights/environment.
- No asset-like distributable file was added, so the manifest remains unchanged.
- No direct third-party source was imported.

## 6. Stable test IDs and results

| ID | Requirement | Result |
|---|---|---|
| P0-F02-T01 | Locked project and export-preset settings | PASS |
| P0-F02-T02 | Clean Linux/Windows import | PASS |
| P0-F02-T03 | Main-scene startup markers and exit 0 | PASS |
| P0-F02-T04 | Windows export build | PASS |
| P0-F02-T05 | Scope, provenance, docs exclusion | PASS |
| P0-F02-T06 | Cache independence | PASS |
| P0-F02-T07 | Exported Windows launch outside editor | PASS |
| P0-F02-T08 | Path containing spaces | PASS |

Evidence:

- Governance: `https://github.com/rua-den/ash-requiem/actions/runs/46826217399`
- Bootstrap smoke: `https://github.com/rua-den/ash-requiem/actions/runs/46826217267`
- `docs/evidence/P0-F02/test-report.md`
- `docs/evidence/P0-F02/operational-smoke-report.md`
- `docs/evidence/P0-F02/review-report.md`

## 7. Findings and fixes

Initial candidate `aa82c104…` revealed two MAJOR findings:

1. `docs/asset_manifest.csv` was treated as translation data and governance files entered the export.
2. Hosted Windows Vulkan/audio fallbacks polluted launch logs.

Final candidate `b11a7e97…` fixed both through `docs/.gdignore`, export leakage detection, strict Godot log assertions, and explicit D3D12/Dummy-audio launch arguments. The complete matrix was rerun and passed.

## 8. Definition of Done

### Universal

- [x] Dependency remains PASS.
- [x] Intended outcome and all deliverables are demonstrated.
- [x] Full diff passes path and semantic scope audit.
- [x] Non-goals and forbidden scope remain absent.
- [x] P0-F02-T01 through T08 pass.
- [x] Required Linux and Windows operational smoke passes.
- [x] Architecture remains diagnostic-only.
- [x] Startup observability exists.
- [x] Provenance/manifest/notices are complete.
- [x] Evidence identifies the reviewed candidate.
- [x] Zero open BLOCKER/MAJOR.
- [x] Blocking fixes were retested and verified.
- [x] Status, spec, gate, evidence, and handoff are synchronized.
- [x] Governance and required remote workflows pass.

### Feature-specific

- [x] Project was created from scratch.
- [x] Exact Godot 4.7.2 stable identity captured.
- [x] Forward+ and Jolt configured.
- [x] 60 Hz and 60 FPS development cap configured.
- [x] Primitive main scene imports and starts cleanly.
- [x] Headless clean-cache and path-with-spaces smoke pass.
- [x] Windows development export builds and launches.
- [x] Governance docs are excluded from scan/export.
- [x] No gameplay system, reusable test framework, plugin, or external asset was introduced.

**DoD verdict: COMPLETE**

## 9. Rollback

Remove the P0-F02 project/export/bootstrap/root-hygiene/workflow files to return to the governance-only repository. Later features may rely on the locked engine/toolchain settings, not on diagnostic-scene implementation details.

## 10. Work log

### Initial candidate

Created the clean project, primitive scene, bounded smoke mode, Windows preset, Git hygiene, and feature-specific smoke workflow.

### Review and fix

The initial green run still contained project-quality defects. They were classified MAJOR, fixed, and the complete Linux/Windows/Governance matrix was rerun.

### Closure

- Candidate: `b11a7e97202015f92300e22b0db2b2e73fee938a`
- Scope audit: PASS
- Test report: PASS
- Operational smoke: PASS
- Review: PASS
- Open BLOCKER/MAJOR: 0
- Final state: PASS

**Exact next action:** resolve the P0-F03 reference-machine/gamepad blocker and complete its readiness packet before editing input or collision settings.

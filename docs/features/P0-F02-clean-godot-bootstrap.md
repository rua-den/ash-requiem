# P0-F02 — Clean Godot bootstrap

- **Phase:** P0
- **Status:** READY
- **Owner/builder:** next authorized implementation agent
- **Reviewer:** Advisor strict pass plus main adversarial pass
- **Dependencies:** `P0-F01` — PASS
- **Referenced ADRs:** ADR-0001, ADR-0002, ADR-0003, ADR-0004
- **Gate evidence:** `docs/evidence/P0-F02/gate.json`
- **Readiness evidence:** `docs/evidence/P0-F02/readiness-review.md`
- **Last updated:** 2026-12-02

## 1. Outcome

A clean clone becomes a minimal original Godot project that:

- opens with Godot 4.7.2 stable;
- imports without actionable engine errors;
- launches one project-owned primitive diagnostic scene;
- runs through a bounded headless smoke;
- builds and launches a Windows development export;
- contains no copied demo tree and no gameplay architecture.

This feature proves only the engine/toolchain/export foundation.

## 2. Definition of Ready

- [x] P0-F01 is PASS.
- [x] Godot 4.7.2 stable is an official available release.
- [x] Matching standard export templates are officially available.
- [x] The `GODOT_BIN` resolution and version-verification contract is documented below.
- [x] Windows x86_64 is identified as the reference export/launch environment.
- [x] Catalog contract is reconciled.
- [x] Outcome, scope, paths, non-goals, architecture, tests, provenance, rollback, and DoD are defined.
- [x] No external runtime asset or plugin is required.
- [x] Clean-context readiness review has zero open BLOCKER or MAJOR findings.
- [x] Spec and `PROJECT_STATUS.json` both say READY.

**Readiness verdict:** READY

READY authorizes only this feature’s implementation. It does not authorize gameplay work. The owner must still issue the implementation signal.

## 3. Toolchain contract

Use the official standard GDScript release, not the .NET build.

- Version: Godot `4.7.2-stable`
- Expected identity: `4.7.2.stable.official.ed1daf0bf`
- Windows editor artifact: `Godot_v4.7.2-stable_win64.exe.zip`
- Export-template artifact: `Godot_v4.7.2-stable_export_templates.tpz`
- Checksum source: official `SHA512-SUMS.txt`
- Template directory: `%APPDATA%\Godot\export_templates\4.7.2.stable\`

Before the first repository edit, the builder must:

1. obtain the official files outside tracked repository content;
2. verify them against the official checksum list;
3. set `GODOT_BIN` to the absolute extracted editor path;
4. run `"%GODOT_BIN%" --version` and confirm the expected identity;
5. verify the matching template directory and `version.txt`;
6. stop and mark the feature BLOCKED if any check fails.

Engine binaries, template archives, installed templates, and `.godot/` cache must not be committed.

## 4. Scope Contract

### In-scope behavior

- Godot recognizes the repository as a new 4.7.2 project.
- The project launches one visibly diagnostic scene made from Godot-native/project-owned primitives.
- Startup logs the exact engine version and `ASH_REQUIEM_BOOTSTRAP_READY`.
- Headless import/startup exits successfully.
- Deleting `.godot/` and repeating import/startup succeeds.
- A Windows development export builds and launches outside the editor.
- Project closes normally without startup/runtime errors.

### Concrete deliverables

- `project.godot` created from scratch.
- `export_presets.cfg` containing one Windows development preset.
- `.gitignore` and `.gitattributes` suitable for Godot text resources and untracked local tooling/cache.
- One main diagnostic scene under `bootstrap/`.
- Minimal bootstrap script only for startup marker and bounded smoke exit when necessary.
- Godot-native primitive mesh/material/light/camera/environment resources.
- Manifest/provenance rows for any persistent project-owned asset.
- P0-F02 evidence and truthful status updates.

### Allowed paths

- `project.godot`
- `export_presets.cfg`
- `.gitignore`
- `.gitattributes`
- `bootstrap/**`
- `assets/project_owned/bootstrap/**`
- `docs/features/P0-F02-clean-godot-bootstrap.md`
- `docs/evidence/P0-F02/**`
- `docs/PROJECT_STATUS.json`
- `docs/asset_manifest.csv`
- `docs/provenance.md`
- `THIRD_PARTY_NOTICES.md`

### Conditional paths

| Path/glob | Allowed only when | Required proof |
|---|---|---|
| `.github/workflows/**` | a bounded bootstrap smoke cannot otherwise be recorded, without implementing P0-F06 | spec/work-log update and review justification |
| `scripts/run_checks.py` | existing wrapper cannot invoke an already-defined bootstrap smoke | regression proof; no P0-F04 test framework |
| `README.md` | exact open/run command must be documented | scope review confirms no expansion |

### Forbidden paths and subsystems

- `game/**`
- `spikes/**`
- `addons/**`
- `third_party/**`
- new `tests/**` harness work; P0-F04 owns it
- player/controller/input/combat/camera-system/enemy/animation/UI/audio/style/soul code
- copied GDQuest project/player/shared/enemy/level/model/texture/icon files
- Axis material
- external plugin or asset pack

### Explicit non-goals

- No playable character or player controller.
- No stable input-map convention; P0-F03 owns it.
- No combat camera or targeting.
- No collision-layer convention beyond minimal diagnostic needs; P0-F03 owns it.
- No reusable test framework; P0-F04 owns it.
- No production folder architecture or service/autoload layer.
- No arena, enemy, animation system, UI, audio, style, soul, final art, or optimization pass.

### Change budget

- one diagnostic scene;
- zero external runtime dependencies;
- zero generic systems/frameworks;
- zero gameplay actions;
- zero autoloads unless a reviewed, unavoidable bootstrap need is demonstrated;
- minimal script surface for startup observability and bounded smoke behavior only.

## 5. Architecture and state ownership

- `project.godot` owns locked engine/project settings.
- `bootstrap/**` owns only diagnostic presentation and optional bounded smoke exit.
- `export_presets.cfg` owns the Windows development export preset.
- The bootstrap scene must not become the future player, arena, UI root, service root, or combat composition root.

Required settings:

- project name `ASH REQUIEM`;
- main scene under `bootstrap/`;
- Forward+ renderer;
- Jolt Physics;
- 60 Hz physics baseline;
- 60 FPS development cap;
- no autoload by default;
- no network/service dependency;
- deterministic startup without editor-only state.

## 6. Data, provenance, and cleanup

- Prefer text Godot resources where practical.
- Ignore generated `.godot/` and local tool downloads.
- Do not commit generated import cache.
- Register every committed image/audio/model/font/icon before commit.
- Use project-owned or Godot-native content only.
- No GDQuest or Axis file may enter the tree.

Rollback removes bootstrap project/export/root text files and returns to the governance-only repository. Later features may depend on the locked engine/toolchain settings, not on diagnostic-scene implementation details.

## 7. Implementation sequence

1. Run the fail-fast toolchain verification.
2. Create a blank project from scratch.
3. Apply the locked project settings.
4. Create one primitive diagnostic scene.
5. Add only the minimal startup marker/bounded smoke behavior needed.
6. Add the Windows development export preset.
7. Add Git ignore/attribute rules.
8. Register any persistent project-owned assets.
9. Freeze the candidate and audit the full diff.
10. Run static, headless, clean-cache, editor, export-build, and export-launch smoke.
11. Review for copied, undeclared, or gameplay material.
12. Complete evidence and DoD before PASS.

## 8. Candidate freeze and scope audit

- [ ] Feature additions frozen.
- [ ] Candidate identity recorded.
- [ ] Complete changed-file list captured.
- [ ] Every path is allowed or conditionally justified.
- [ ] Forbidden paths/subsystems are untouched.
- [ ] No player, input convention, test framework, or gameplay code exists.
- [ ] No external or copy-derived material exists.

## 9. Test matrix

| Case ID | Requirement | Setup/action | Expected result |
|---|---|---|---|
| P0-F02-T01 | Locked settings | inspect `project.godot` | version/renderer/physics/tick/cap/main scene match spec |
| P0-F02-T02 | Clean import | clean clone/cache; headless editor import/quit | exit 0; no engine error |
| P0-F02-T03 | Main scene startup | run main scene headlessly with bounded exit | marker present; exit 0 |
| P0-F02-T04 | Windows export build | export development preset | artifact produced; no export error |
| P0-F02-T05 | Provenance and scope | scan tracked files, manifest, and full diff | no undeclared/prohibited material or forbidden path |
| P0-F02-T06 | Cache independence | remove `.godot/`; repeat import/startup | exit 0; same marker |
| P0-F02-T07 | Export launch | launch exported build outside editor | scene starts, marker/log valid, normal close |
| P0-F02-T08 | Path with spaces | import/run from a path containing spaces where environment permits | no path-dependent failure, or justified N/A |

## 10. Manual operational smoke

- Open with Godot 4.7.2 stable.
- Confirm no actionable import errors or warnings.
- Run the diagnostic scene and verify primitive rendering.
- Launch the exported Windows build outside the editor.
- Verify startup marker and normal close.
- Confirm no player movement, input, combat, arena, or future-phase system exists.

## 11. Definition of Done

### Universal

- [ ] Dependency remains PASS.
- [ ] Intended outcome demonstrated.
- [ ] Every deliverable complete.
- [ ] Full diff passes path/scope audit.
- [ ] Non-goals and forbidden scope remain absent.
- [ ] All P0-F02 tests pass.
- [ ] Manual editor/export operational smoke passes.
- [ ] Architecture remains diagnostic-only.
- [ ] Startup observability exists.
- [ ] Provenance, manifest, and notices pass.
- [ ] Test/review evidence identifies the reviewed candidate.
- [ ] Zero open BLOCKER or MAJOR findings.
- [ ] Fixes, if any, are retested and verified.
- [ ] Status, docs, evidence, and handoff are synchronized.
- [ ] Required governance and remote CI pass.

### Feature-specific

- [ ] Project was created from scratch.
- [ ] Exact Godot 4.7.2 identity was captured.
- [ ] Forward+ and Jolt are configured.
- [ ] 60 Hz baseline and development cap are configured.
- [ ] Primitive main scene launches.
- [ ] Headless clean-cache smoke passes.
- [ ] Windows development export builds and launches.
- [ ] No gameplay system, test framework, plugin, or external asset was introduced.

## 12. Evidence and handoff

- Readiness review: `docs/evidence/P0-F02/readiness-review.md`
- Machine gate: `docs/evidence/P0-F02/gate.json`
- Test report: pending
- Operational smoke report: pending
- Implementation review: pending
- Candidate: pending

P0-F02 is READY but not started. The exact next action is the fail-fast toolchain check after the owner instructs the agent to begin implementation.

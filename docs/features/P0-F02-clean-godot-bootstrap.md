# P0-F02 — Clean Godot bootstrap

- **Phase:** P0
- **Status:** PLANNED
- **Owner/builder:** unassigned
- **Reviewer:** independent/clean-context reviewer
- **Dependencies:** `P0-F01`
- **Referenced ADRs:** `ADR-0001`, `ADR-0002`, `ADR-0003`
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## 1. Outcome and purpose

### Intended outcome

A clean clone opens in Godot 4.7.2 stable, imports without errors, launches a project-owned primitive diagnostic scene, runs headlessly, and produces a launchable Windows development export—without importing any demo project tree or beginning gameplay architecture.

### Why now

This is the first legal implementation feature after governance. It proves the engine/toolchain/export foundation before input, tests, camera, or combat work begins.

### Acceptance summary

The repository becomes a minimal, original, legally clean Godot project with locked engine settings, one diagnostic scene, and verified startup/export behavior. No player or gameplay system exists.

## 2. Definition of Ready

- [ ] `P0-F01` is PASS.
- [ ] Godot 4.7.2 stable and matching export templates are available.
- [ ] `GODOT_BIN` is documented/resolved on the builder machine.
- [ ] Reference Windows test environment is available for export launch smoke.
- [x] Catalog contract is reconciled below.
- [x] Outcome, scope, paths, non-goals, architecture, tests, provenance, rollback, and DoD are defined.
- [x] No external asset/plugin is required.
- [ ] Clean-context readiness review has zero open BLOCKER/MAJOR.
- [ ] Spec and `PROJECT_STATUS.json` both say READY.

### Readiness review

- **Reviewer:** pending
- **Review date:** pending
- **Verdict:** BLOCKED by dependency (`P0-F01` not PASS)
- **Open findings:** dependency only; no implementation authorized
- **Evidence/report:** pending

## 3. Catalog contract

- **Deliverables:** new Godot 4.7.2 project, Forward+ configuration, Jolt physics, 60 Hz baseline, primitive bootstrap scene, Windows development export preset, repository ignore/text settings, no copied demo tree.
- **Mandatory proof:** editor import smoke, headless startup, clean-cache repeat, Windows development export launch, captured engine version, provenance scan.
- **PASS when:** project opens without error, launches its primitive diagnostic scene, exports/launches on Windows, and contains no undeclared third-party content or gameplay implementation.

## 4. Scope Contract

### 4.1 In-scope behavior

- Godot recognizes the repository as an original 4.7.2 project.
- Project launches one clearly visible diagnostic scene.
- Debug startup logs engine version and one deterministic startup marker.
- Headless import/startup exits successfully.
- Removing generated `.godot/` cache and repeating import/startup succeeds.
- Windows development export builds and launches outside the editor.
- Project closes normally without startup/runtime errors.

### 4.2 Concrete deliverables

- `project.godot` created from scratch.
- `export_presets.cfg` with Windows development preset.
- `.gitignore` and `.gitattributes` suitable for Godot text resources.
- One main diagnostic scene under `bootstrap/`.
- Minimal bootstrap script only when required for bounded startup marker/quit behavior.
- Godot-native primitive mesh/material/light/camera/environment resources.
- Any persistent project-owned icon/asset registered in manifest.
- P0-F02 test/review evidence and status updates.

### 4.3 Path contract

#### Allowed paths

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

#### Conditional paths

| Path/glob | Allowed only when | Required evidence/approval |
|---|---|---|
| `.github/workflows/**` | Minimal change is required to execute bootstrap smoke without implementing P0-F06 | Spec update, readiness acknowledgement, review explanation |
| `scripts/run_checks.py` | Existing wrapper cannot invoke an already-defined bootstrap smoke | Spec update and regression proof; no test-framework implementation |
| `README.md` | Only to document exact bootstrap/open/run command | Review confirms no scope expansion |

#### Forbidden paths/subsystems

- `game/**`
- `spikes/**`
- `addons/**`
- `third_party/**`
- `tests/**` except existing governance tests; P0-F04 owns the Godot test harness
- player/controller/input/combat/camera-system/enemy/animation/UI/audio/style/soul code
- copied GDQuest project/player/shared/enemy/level/model/texture/icon files
- Axis material
- external plugins and asset packs

### 4.4 Explicit non-goals

- No player controller or playable character.
- No input-map conventions beyond unavoidable engine defaults; P0-F03 owns input.
- No combat camera or targeting.
- No collision-layer convention beyond minimal diagnostic scene needs; P0-F03 owns conventions.
- No test framework; P0-F04 owns it.
- No production folder architecture.
- No arena, enemy, animation, UI, audio, style, soul, or gameplay resource.
- No optimization or final performance target.
- No final art, branding package, or content.

### 4.5 Change budget

- One diagnostic scene.
- Zero runtime autoloads unless a readiness-review-approved necessity is demonstrated.
- Zero external runtime dependencies.
- Zero generic systems/frameworks.
- Zero gameplay actions.
- Minimal scripts only for startup observability/bounded headless smoke.

### 4.6 Architecture touch points

| Component/path | Responsibility changed | Why it belongs here | New dependency/interface |
|---|---|---|---|
| `project.godot` | Engine/project settings | Bootstrap source of truth | Godot 4.7.2 |
| `bootstrap/**` | Diagnostic launch scene | Proves startup only | Godot-native nodes/resources |
| `export_presets.cfg` | Windows development export | Required bootstrap proof | Matching export templates |
| repository root text settings | Ignore/merge-friendly project files | Foundation hygiene | Git only |

### 4.7 Scope-change rule

- A wording/setting clarification inside this outcome may update the spec before implementation continues.
- A new shared helper/path requires spec update and readiness acknowledgement.
- Any player, input convention, test framework, production architecture, plugin, external asset, or gameplay behavior is material/out-of-scope and must not be added in P0-F02.

## 5. Preconditions and environment

- Dependency: P0-F01 PASS.
- Godot: exactly 4.7.2 stable.
- Export templates: matching 4.7.2 stable.
- Renderer: Forward+.
- Physics engine: Jolt.
- Physics baseline: 60 Hz.
- Development FPS cap: 60 unless a documented bootstrap diagnostic reason requires otherwise.
- Windows environment capable of launching exported development build.

## 6. Design and behavior contract

Required configuration:

- project name `ASH REQUIEM`;
- main scene under `bootstrap/`;
- Forward+ renderer;
- Jolt Physics;
- 60 Hz physics baseline;
- 60 FPS development cap;
- no autoload by default;
- no network/service dependency;
- deterministic startup without editor-only state.

The diagnostic scene must visibly prove successful rendering but must not resemble a gameplay arena. It should contain only simple project-owned/Godot-native primitives, light, camera, and environment.

## 7. State ownership

The bootstrap scene owns only diagnostic presentation and optional bounded smoke-exit behavior. It must not become the future player, arena, UI, service root, or combat composition root.

## 8. Data contract

- Prefer text-based Godot resources where practical.
- Ignore generated `.godot/` cache.
- Track source/import files required by the project; do not manually commit generated import cache.
- Register every committed image/audio/model/font/icon in `asset_manifest.csv` before commit.
- Use project-owned or Godot-native data only.

## 9. Edge and failure cases

- wrong Godot version;
- missing export templates;
- clean clone without `.godot` cache;
- repository path containing spaces;
- missing/corrupt main scene;
- headless renderer startup;
- export to directory outside repository;
- launch exported build outside editor;
- no editor metadata present;
- undeclared asset accidentally added;
- unexpected warnings/errors in startup logs.

## 10. Debug and observability

Debug startup records:

- exact engine version;
- one clear `ASH_REQUIEM_BOOTSTRAP_READY` marker;
- actionable error when main scene/config is invalid.

Do not add a persistent debug framework in this feature.

## 11. Implementation plan

1. Verify toolchain and templates.
2. Create blank project from scratch.
3. Apply engine/project settings.
4. Create one primitive diagnostic scene.
5. Add minimal startup marker/bounded smoke behavior only if needed.
6. Add Windows development export preset.
7. Add ignore/attribute files.
8. Register persistent project-owned assets if any.
9. Freeze candidate and audit full diff against path contract.
10. Run static, headless, clean-cache, editor, export, and launch smoke.
11. Review for copied/undeclared/gameplay material.
12. Complete DoD/evidence before PASS.

## 12. Candidate freeze and scope audit

- [ ] Feature additions frozen.
- [ ] Candidate identity recorded.
- [ ] Complete changed-file list captured.
- [ ] Every changed path allowed or conditionally justified.
- [ ] Forbidden paths/subsystems untouched.
- [ ] No player/input/test-framework/gameplay code exists.
- [ ] No external/copy-derived material exists.

## 13. Automated test matrix

| Case ID | Acceptance/DoD item | Layer | Setup/action | Expected result | Evidence |
|---|---|---|---|---|---|
| P0-F02-T01 | Locked project settings | static | inspect `project.godot` | version/renderer/physics/tick/cap/main-scene values match spec | test report |
| P0-F02-T02 | Clean import | smoke | clean clone/cache, headless editor import/quit | exit 0; no engine error | log |
| P0-F02-T03 | Main scene startup | smoke | run main scene headlessly with bounded exit | startup marker; exit 0 | log |
| P0-F02-T04 | Windows export build | build | export development preset | artifact produced; no export error | build log/artifact |
| P0-F02-T05 | Provenance/scope | governance | scan tracked files/manifest/full diff | no undeclared/prohibited material or forbidden path | report |
| P0-F02-T06 | Cache independence | smoke | remove `.godot/`, repeat import/startup | exit 0; same startup marker | log |
| P0-F02-T07 | Export launch | operational | launch exported build outside editor | scene renders, marker/log valid, normal close | smoke report |
| P0-F02-T08 | Path with spaces | smoke | run/import from path containing spaces where environment permits | no path-dependent failure | log or justified N/A |

## 14. Manual operational smoke

- Open in Godot 4.7.2 stable.
- Confirm no import errors/warnings requiring action.
- Run the diagnostic scene and verify primitive rendering.
- Launch exported Windows build outside editor.
- Verify startup marker/log and normal close.
- Confirm no player movement, input, combat, arena, or future-phase system exists.

## 15. Performance/resource budget

The diagnostic scene should have negligible cost. Capture obvious startup/frame/log anomalies only. Do not set or optimize final combat thresholds.

## 16. Provenance

All persistent files must be project-owned or Godot-native. No GDQuest or Axis file. No external plugin/asset pack.

## 17. Rollback

Remove bootstrap project/export/root text files and return to the governance-only repository. No later feature may depend on bootstrap diagnostic implementation details beyond locked engine/toolchain settings.

## 18. Definition of Done

### Universal

- [ ] Dependency remains PASS.
- [ ] Intended outcome demonstrated.
- [ ] Every deliverable complete.
- [ ] Full diff passes path/scope audit.
- [ ] Non-goals/forbidden scope absent.
- [ ] All P0-F02 mandatory tests pass.
- [ ] Manual editor/export operational smoke passes.
- [ ] Architecture remains diagnostic-only.
- [ ] Startup observability exists.
- [ ] Provenance/manifest/notices pass.
- [ ] Test/review evidence identifies reviewed candidate.
- [ ] Zero open BLOCKER/MAJOR.
- [ ] Fixes, if any, retested and verified.
- [ ] Status/docs/handoff synchronized.
- [ ] Governance and required remote CI pass.

### Feature-specific

- [ ] Project was created from scratch.
- [ ] Exact Godot 4.7.2 stable captured.
- [ ] Forward+ and Jolt configured.
- [ ] 60 Hz baseline and development cap configured.
- [ ] Primitive main scene launches.
- [ ] Headless clean-cache smoke passes.
- [ ] Windows development export builds and launches.
- [ ] No gameplay system, test framework, plugin, or external asset introduced.

## 19. Evidence

- Test report: pending
- Operational smoke report: pending
- Review report: pending
- Scope-audit evidence: pending
- Candidate/tested commit: pending
- Remote CI: pending

## 20. Review sign-off

Pending readiness review after P0-F01 PASS. Implementation is currently prohibited.

## 21. Work log

### 2026-12-02 — Documentation preparation

- **Task mode/state:** planning; PLANNED
- **Changes:** expanded P0-F02 into a complete readiness/scope/DoD contract.
- **Risk/blocker:** P0-F01 is not PASS.
- **Exact next action:** close P0-F01 honestly, then perform P0-F02 readiness review; do not code before READY.

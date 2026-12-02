# P0-F02 — Clean Godot bootstrap

- **Phase:** P0
- **Status:** READY
- **Owner/builder:** active implementation agent
- **Reviewer:** independent/clean-context reviewer
- **Dependencies:** `P0-F01` — PASS
- **Referenced ADRs:** ADR-0001, ADR-0002, ADR-0003, ADR-0004, ADR-0005
- **Gate evidence:** `docs/evidence/P0-F02/gate.json`
- **Readiness evidence:** `docs/evidence/P0-F02/readiness-review.md`
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## 1. Outcome

Create a minimal, original Godot project that opens with Godot 4.7.2 stable, imports cleanly, launches one project-owned primitive diagnostic scene, passes bounded headless smoke checks, and builds/launches a Windows development export.

This feature proves only the engine/toolchain/export foundation. It does not begin gameplay architecture.

## 2. Definition of Ready

- [x] `P0-F01` is PASS.
- [x] Official Godot `4.7.2-stable` and matching standard export templates are available.
- [x] The expected engine identity and checksum source are locked.
- [x] Windows x86_64 is the reference export/launch environment.
- [x] Outcome, scope, paths, non-goals, tests, provenance, rollback, and DoD are explicit.
- [x] No external runtime asset/plugin is required.
- [x] Clean-context readiness review has zero open BLOCKER/MAJOR.
- [x] Spec and `PROJECT_STATUS.json` both say READY.

**Readiness verdict:** READY

READY authorizes only P0-F02. The owner’s `Start!` message authorizes implementation; it does not authorize later features.

## 3. Toolchain contract

Use the official standard GDScript build, not .NET.

- Release: Godot `4.7.2-stable`
- Expected identity: `4.7.2.stable.official.ed1daf0bf`
- Linux artifact: `Godot_v4.7.2-stable_linux.x86_64.zip`
- Windows artifact: `Godot_v4.7.2-stable_win64.exe.zip`
- Export templates: `Godot_v4.7.2-stable_export_templates.tpz`
- Checksum source: official `SHA512-SUMS.txt`
- Windows template directory: `%APPDATA%\Godot\export_templates\4.7.2.stable\`

Before invoking the engine, the smoke workflow must download official files outside tracked content, verify SHA-512, resolve `GODOT_BIN`, verify the exact version identity, and stop on mismatch. Engine binaries, archives, installed templates, build output, and `.godot/` cache are never committed.

## 4. Catalog contract

- **Deliverables:** clean Godot project, Forward+ configuration, Jolt, 60 Hz baseline, primitive bootstrap scene, Windows development export preset, Git text/ignore rules, bounded P0-F02 smoke workflow and evidence.
- **Mandatory proof:** locked-setting validation, clean import, headless startup, cache-independence, path-with-spaces, Windows export, Windows exported-build launch, exact engine identity, provenance/scope review.
- **PASS when:** the project opens/imports without project-actionable warnings/errors, runs the primitive scene, builds/launches on Windows, and includes no undeclared third-party content or gameplay implementation.

## 5. Scope Contract

### 5.1 In-scope behavior

- Godot recognizes the repository as a new 4.7.2 project.
- One visible diagnostic scene uses only Godot-native/project-owned primitives.
- Startup logs the engine version and `ASH_REQUIEM_BOOTSTRAP_READY`.
- A bounded smoke mode renders several process frames, logs `ASH_REQUIEM_BOOTSTRAP_FRAME_READY`, and exits 0.
- Removing `.godot/` and repeating import/startup succeeds.
- Repository paths containing spaces do not break import/startup.
- A Windows x86_64 development export builds and launches outside the editor.
- Project logs contain no project-actionable `ERROR:` or `WARNING:` entries.
- Governance documentation is excluded from Godot resource scanning/export.

### 5.2 Concrete deliverables

- `project.godot`, created from scratch.
- `export_presets.cfg` with one Windows development preset.
- `.gitignore` and `.gitattributes`.
- `docs/.gdignore`, preventing governance documents/CSV from being imported or packaged.
- `bootstrap/main.tscn` and minimal `bootstrap/bootstrap.gd`.
- `.github/workflows/p0-f02-bootstrap.yml`, narrowly authorized by ADR-0005.
- P0-F02 test, operational smoke, review, gate, and status evidence.

### 5.3 Allowed paths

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

### 5.4 Conditional paths

| Path/glob | Condition | Required proof |
|---|---|---|
| `.github/workflows/p0-f02-bootstrap.yml` | Only the bounded P0-F02 toolchain/import/export/launch smoke authorized by ADR-0005 | Workflow diff and smoke run evidence |
| `scripts/run_checks.py` | Only if the existing wrapper must invoke an already-defined bootstrap smoke; no test framework | Spec update and regression proof |
| `README.md` | Only exact bootstrap open/run instructions | Scope-review justification |

### 5.5 Forbidden paths/subsystems

- `game/**`
- `spikes/**`
- `addons/**`
- `third_party/**`
- a new reusable `tests/**` harness; P0-F04 owns it
- player/controller/input/combat/camera-system/targeting/enemy/animation/UI/audio/style/soul code
- copied GDQuest project/player/shared/enemy/level/model/texture/icon files
- Axis material
- external plugins or asset packs

### 5.6 Explicit non-goals

- No playable character or player controller.
- No stable input-map or collision-layer convention; P0-F03 owns those.
- No combat camera, targeting, arena, enemy, attack, or action state.
- No reusable test framework; P0-F04 owns it.
- No production service/autoload architecture.
- No final art, audio, UI, progression, style, souls, or optimization pass.

### 5.7 Change budget

- one diagnostic scene;
- zero gameplay actions;
- zero external runtime dependencies;
- zero generic systems/frameworks;
- zero autoloads unless a separately reviewed unavoidable need appears;
- one minimal script for startup observability and bounded smoke exit;
- one feature-specific workflow, not the general CI owned by P0-F06.

### 5.8 Scope-change rule

Clarifications and bounded implementation corrections may update this spec before implementation continues. Any new gameplay system, shared framework, plugin, external asset, production architecture, or broader CI responsibility is material and prohibited in P0-F02.

## 6. Architecture and state ownership

- `project.godot` owns engine/project settings.
- `bootstrap/**` owns diagnostic presentation and bounded smoke exit only.
- `export_presets.cfg` owns the Windows development preset.
- `docs/.gdignore` keeps non-game governance material outside Godot’s resource universe.
- The P0-F02 workflow owns temporary official toolchain acquisition and smoke proof only.

The bootstrap scene must never become the future player, arena, UI root, service root, or combat composition root.

Required settings:

- project name `ASH REQUIEM`;
- main scene `res://bootstrap/main.tscn`;
- Forward+;
- Jolt Physics;
- physics 60 Hz;
- development cap 60 FPS;
- no autoload;
- no network/service dependency.

## 7. Data and provenance

- Prefer text Godot resources.
- Ignore `.godot/`, build output, and local tool downloads.
- Do not commit generated import cache.
- Register any committed image/audio/model/font/icon before commit.
- Use only Godot-native or project-owned primitives.
- No GDQuest or Axis file enters the tree.
- Downloads in CI are verified official tools, not distributed project dependencies.

## 8. Edge/failure cases

The feature must fail clearly for wrong Godot version, checksum mismatch, missing export templates, corrupt main scene, cache-free import failure, path-with-spaces failure, undeclared asset, forbidden path, export failure, launch timeout, nonzero exported-build exit, missing markers, governance-doc leakage, or project-actionable Godot warning/error.

The Windows CI host may lack Vulkan/audio hardware. The exported smoke explicitly selects D3D12 and Dummy audio so environment fallback noise does not hide project errors while still exercising a non-headless Forward+ launch.

## 9. Implementation sequence

1. Verify official toolchain/checksums.
2. Create blank project and locked settings.
3. Create one primitive diagnostic scene.
4. Add the two startup/frame markers and bounded smoke mode.
5. Add Windows export preset and Git hygiene.
6. Keep governance docs outside Godot scan/export with `docs/.gdignore`.
7. Run static scope/settings checks.
8. Run Linux import/startup, cache-independence, and path-with-spaces smoke.
9. Run Windows import/export and exported-build launch smoke.
10. Freeze candidate, audit complete diff, review logs, fix blocking findings, retest.
11. Record evidence/status and PASS only after required CI succeeds.

## 10. Candidate freeze and scope audit

- [ ] Candidate SHA recorded.
- [ ] Complete changed-file range captured.
- [ ] Every path is allowed or conditionally justified.
- [ ] Forbidden paths/subsystems are absent.
- [ ] Governance docs do not leak into Godot imports/exports.
- [ ] No external/copy-derived content exists.
- [ ] No gameplay or future-phase architecture exists.

## 11. Test matrix

| ID | Requirement | Proof |
|---|---|---|
| P0-F02-T01 | Locked project/preset settings | static workflow validation |
| P0-F02-T02 | Clean import | Linux and Windows import logs, exit 0, clean Godot log |
| P0-F02-T03 | Main-scene startup | both bootstrap markers and exit 0 |
| P0-F02-T04 | Windows export build | export log and `.exe` artifact |
| P0-F02-T05 | Scope/provenance | forbidden-path, docs-leak, manifest and full-diff audit |
| P0-F02-T06 | Cache independence | delete `.godot/`, repeat import/startup |
| P0-F02-T07 | Exported Windows launch | outside-editor process, markers, exit 0, clean log |
| P0-F02-T08 | Path with spaces | copied clean tree under spaced path imports/runs |

## 12. Operational validation

Required operational proof:

- exact Godot version/checksum verification;
- Linux clean import and bounded scene startup;
- Windows editor import and export;
- exported Windows build launches outside the editor using D3D12 and Dummy audio on the runner;
- scene processes frames and exits normally;
- no player/input/combat/future-phase behavior exists.

A later owner-machine visual check may supplement evidence but is not allowed to replace the automated Windows launch proof.

## 13. Definition of Done

### Universal

- [ ] Dependency remains PASS.
- [ ] Intended outcome and all deliverables are demonstrated.
- [ ] Full diff passes path and semantic scope audit.
- [ ] Non-goals and forbidden scope remain absent.
- [ ] P0-F02-T01 through T08 pass.
- [ ] Required operational smoke passes on Linux and Windows.
- [ ] Architecture remains diagnostic-only.
- [ ] Startup observability exists.
- [ ] Provenance/manifest/notices are complete.
- [ ] Evidence identifies the reviewed candidate.
- [ ] Zero open BLOCKER/MAJOR.
- [ ] Any fixes are retested and verified.
- [ ] Status/docs/gate/handoff are synchronized.
- [ ] Governance and required remote workflows pass.

### Feature-specific

- [ ] Project was created from scratch.
- [ ] Exact Godot 4.7.2 stable identity captured.
- [ ] Forward+ and Jolt configured.
- [ ] 60 Hz and 60 FPS development cap configured.
- [ ] Primitive main scene imports and starts cleanly.
- [ ] Headless clean-cache and path-with-spaces smoke pass.
- [ ] Windows development export builds and launches.
- [ ] Governance docs are excluded from resource scan/export.
- [ ] No gameplay system, reusable test framework, plugin, or external asset was introduced.

## 14. Evidence

- Gate: `docs/evidence/P0-F02/gate.json`
- Test report: pending candidate freeze
- Operational smoke report: pending candidate freeze
- Review/scope audit: pending candidate freeze
- Candidate SHA: pending final fix/retest
- Remote workflows: pending final fix/retest

## 15. Rollback

Remove the P0-F02 project/export/bootstrap/root hygiene/workflow files and return to the governance-only repository. Later features may rely on locked engine/toolchain settings, not diagnostic-scene implementation details.

## 16. Work log

### 2026-12-02 — Initial implementation candidate

Created the clean project, primitive scene, bounded smoke mode, Windows preset, Git hygiene, and a Windows/Linux smoke workflow. Initial run proved import/startup/export/launch but exposed Godot importing `docs/asset_manifest.csv` as a translation CSV and packaging governance docs.

### 2026-12-02 — Review fix

Classified the warning/docs leakage as MAJOR rather than accepting a superficially green workflow. Added `docs/.gdignore`, explicit clean-log assertions, export leakage detection, and deterministic D3D12/Dummy-audio launch arguments. No gameplay scope was added.

**Exact next action:** run the fixed candidate workflows, freeze the passing SHA, perform full-diff/DoD review, record evidence, and only then mark P0-F02 PASS.

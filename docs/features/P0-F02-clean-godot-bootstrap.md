# P0-F02 — Clean Godot bootstrap

- **Phase:** P0
- **Status:** PLANNED
- **Owner/builder:** unassigned
- **Reviewer:** independent/clean-context reviewer
- **Dependencies:** P0-F01
- **Referenced ADRs:** ADR-0001
- **Allowed paths:** `project.godot`, `export_presets.cfg`, `.gitignore`, `.gitattributes`, `bootstrap/**`, `assets/project_owned/**`, `docs/asset_manifest.csv`, feature/evidence/status files, minimal build/CI adjustments required to run the bootstrap
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## 1. Purpose

Create the first real Godot project as an original, minimal, legally clean foundation. It must prove the locked engine/toolchain and export path without importing GDQuest's project tree or starting gameplay architecture.

## 2. Acceptance summary

A clean clone opens with Godot 4.7.2 stable, imports without errors, launches a project-owned primitive bootstrap scene, runs headlessly, and produces a launchable Windows development export. The repository contains no undeclared third-party content and no gameplay implementation.

## 3. In scope

- `project.godot` created from scratch.
- Godot 4.7.2-stable feature marker.
- Forward+ renderer.
- Jolt physics.
- 60 Hz gameplay/physics baseline and 60 FPS development cap where appropriate.
- One primitive project-owned bootstrap scene with camera/light/environment sufficient to verify startup.
- Window/reference resolution baseline documented without final UI decisions.
- Windows development export preset.
- Godot `.gitignore` and text-resource-friendly repository settings.
- Project-owned manifest entries for any persistent icon or generated placeholder asset.
- Headless import/startup and Windows export smoke evidence.

## 4. Explicit non-goals

- No player controller.
- No input actions beyond engine/default requirements.
- No collision-layer convention beyond what the bootstrap itself minimally requires.
- No combat, camera system, enemy, animation, UI, audio, style, soul, or test framework implementation.
- No copied GDQuest `project.godot`, scene, player, shared, enemy, level, model, texture, or icon.
- No external asset pack or plugin.

## 5. Preconditions

- P0-F01 is PASS.
- Hooks are installed in the implementation worktree.
- Godot 4.7.2-stable and export templates are available on the builder machine.
- `GODOT_BIN` points to the locked executable when it is not discoverable on PATH.

## 6. Design and behavior contract

On launch, the project displays a simple project-owned scene that makes startup failure obvious. The scene is a bootstrap diagnostic, not an arena or gameplay prototype.

Required configuration:

- project name `ASH REQUIEM`;
- main scene under `bootstrap/`;
- renderer `Forward Plus`;
- physics engine `Jolt Physics`;
- 60 Hz physics baseline;
- development max FPS of 60 unless evidence requires a different bootstrap diagnostic setting;
- no autoload unless strictly required for bootstrap, which should normally be none;
- no external network/service dependency;
- deterministic project startup without editor-only state.

## 7. State ownership and architecture

The bootstrap scene owns only its test presentation. It must not become the future player, arena, UI, or service composition root. Production folders remain absent or empty until their features begin.

## 8. Data contract

- Text-based Godot resources are preferred where practical.
- Generated `.godot/` import cache is ignored.
- Source/import files required by the project are tracked; generated import artifacts are not manually committed unless Godot requires a source metadata file.
- Any image/audio/model/icon committed must be in `asset_manifest.csv` before commit.

## 9. Edge and failure cases

- wrong Godot version;
- missing export templates;
- headless renderer startup;
- project path containing spaces;
- clean clone with no `.godot` cache;
- Windows export launched outside the repository;
- missing main scene;
- unsupported/accidentally copied external asset;
- debug startup with no editor metadata.

## 10. Debug and observability

Bootstrap logs engine version and a single clear startup marker in debug mode. Errors/warnings are captured by the test report. Do not add a persistent debug framework in this feature.

## 11. Implementation plan

1. Install/verify Godot 4.7.2-stable and export templates.
2. Create a blank project from scratch.
3. Apply renderer, physics, tick, window, and project-name settings.
4. Create a primitive bootstrap scene from Godot-native resources.
5. Add a Windows development export preset.
6. Add/verify ignore and attributes files.
7. Register persistent project-owned asset files.
8. Run local governance, headless startup, editor launch, and Windows export smoke.
9. Review repository diff for copied/undeclared material.
10. Record evidence and PASS only after clean-clone verification.

## 12. Automated test matrix

| Case ID | Layer | Setup/action | Expected result |
|---|---|---|---|
| P0-F02-T01 | static | inspect `project.godot` feature/version and renderer/physics settings | locked values present |
| P0-F02-T02 | smoke | clean clone, run headless editor/import/quit | exit 0, no engine error |
| P0-F02-T03 | smoke | run main scene headlessly with bounded quit mechanism | startup marker and exit 0 |
| P0-F02-T04 | export | build Windows development export | artifact produced, no export error |
| P0-F02-T05 | governance | scan tracked assets/provenance | all persistent assets registered; no prohibited source |
| P0-F02-T06 | clean-state | remove generated cache and repeat import | exit 0 |

## 13. Manual playtest plan

Not a combat playtest. Manual smoke:

- open in locked editor;
- run scene;
- verify primitive diagnostic scene renders correctly;
- launch exported Windows build outside editor;
- check logs for errors;
- close normally.

## 14. Performance and resource budget

The empty diagnostic scene should have negligible cost. Capture startup time and obvious frame/log anomalies, but do not optimize or set final combat performance thresholds here.

## 15. Provenance

All persistent bootstrap assets must be project-owned or Godot-native. No GDQuest or Axis file may be present.

## 16. Rollback plan

Remove the bootstrap project files and return to the P0-F01 governance-only repository. No later feature should depend on bootstrap implementation details beyond the locked engine/toolchain.

## 17. Acceptance checklist

- [ ] P0-F01 is PASS.
- [ ] Project was created from scratch, not copied/forked.
- [ ] Godot 4.7.2-stable opens/imports cleanly.
- [ ] Forward+ and Jolt are configured.
- [ ] 60 Hz baseline is configured.
- [ ] Primitive main scene runs.
- [ ] Headless smoke passes from clean cache.
- [ ] Windows development export builds and launches.
- [ ] No gameplay system was introduced.
- [ ] Asset/provenance validation passes.
- [ ] Test report exists.
- [ ] Review report exists with zero open BLOCKER/MAJOR.
- [ ] Status/evidence identify the same verified commit.

## 18. Evidence

- Test report: pending
- Review report: pending
- Verified commit: pending

## 19. Work log

No implementation started. Transition this spec to `READY` only after P0-F01 PASS and update `PROJECT_STATUS.json` in the same change.

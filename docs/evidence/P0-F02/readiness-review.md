# P0-F02 Readiness Review — Clean Godot Bootstrap

- **Feature:** P0-F02 — Clean Godot bootstrap
- **Review stage:** READINESS
- **Review method:** Advisor strict cold read plus main adversarial pass
- **Date:** 2026-12-02
- **Dependency:** P0-F01 PASS

## Readiness question

Can an implementation agent begin a clean Godot bootstrap without making an unresolved product decision, importing unsafe material, crossing into gameplay work, or inventing its own test and completion rules?

## Advisor pass

The strict pass verified:

- P0-F02 is the next dependency-safe feature after governance.
- The outcome is operational and independently demonstrable.
- Allowed, conditional, and forbidden paths are explicit.
- Player, input conventions, combat, camera systems, enemies, animations, UI, audio, style, souls, plugins, and copied demo material are excluded.
- Eight stable test IDs cover project settings, clean import, startup, export build, provenance/scope, cache independence, exported launch, and path-with-spaces behavior.
- Manual editor/export smoke, rollback, provenance, and DoD are defined.
- The diagnostic scene cannot become the future player, arena, UI root, service root, or combat composition root.

**Advisor verdict:** READY, subject to a fail-fast toolchain check before the first repository edit.

## Main adversarial pass

The second pass challenged whether READY was being granted merely to make progress.

### Concern: the executable is not committed or globally assumed

Resolution:

- Engine binaries and export templates are workstation/CI tools and must not be committed.
- The official Godot archive identifies `4.7.2-stable` as a stable release.
- The official release provides the standard Windows x86_64 editor and matching export-template package.
- The expected engine identity is `4.7.2.stable.official.ed1daf0bf`.
- The implementation agent must verify the executable and templates before changing `project.godot` or any repository file. A failure immediately returns the feature to BLOCKED; it is not worked around with another version.

### Toolchain resolution contract

Official source roots:

- `https://godotengine.org/download/archive/4.7.2-stable/`
- `https://github.com/godotengine/godot/releases/tag/4.7.2-stable`

Required official artifacts:

- `Godot_v4.7.2-stable_win64.exe.zip`
- `Godot_v4.7.2-stable_export_templates.tpz`
- `SHA512-SUMS.txt`

Local/agent contract:

- use the standard GDScript build, not the .NET build;
- extract tools outside tracked repository content;
- set `GODOT_BIN` to the absolute `Godot_v4.7.2-stable_win64.exe` path;
- verify `"%GODOT_BIN%" --version` reports `4.7.2.stable.official.ed1daf0bf` before editing;
- install templates under `%APPDATA%\Godot\export_templates\4.7.2.stable\` and verify `version.txt`;
- verify downloaded artifacts against the official checksum file;
- do not commit engine binaries, template packages, or generated editor cache.

Reference Windows evidence path:

- Windows x86_64 is the required export/launch environment.
- The actual editor, exported-build, and normal-close smoke evidence is due during P0-F02 testing, not during readiness review.
- If a Windows environment is unavailable at implementation time, mark P0-F02 BLOCKED before repository edits.

### Scope overlap challenge

- P0-F02 owns one-time project/bootstrap and export viability.
- P0-F03 owns input/collision/debug/reference conventions.
- P0-F04 owns the reusable Godot test harness.
- P0-F06 owns permanent CI and Windows export-smoke jobs.

P0-F02 may use bounded commands and evidence, but must not pre-build those later systems.

**Main verdict:** READY. The fail-fast environment check preserves rather than weakens Definition of Ready because official acquisition, exact version, expected paths, and failure behavior are fully resolved.

## Finding counts

- Open BLOCKER: 0
- Open MAJOR: 0
- Open MINOR: 0 blocking

## Accepted scope summary

Only the following implementation class is authorized:

- blank original Godot project;
- locked 4.7.2/Forward+/Jolt/60 Hz settings;
- one project-owned primitive diagnostic scene;
- startup marker and bounded smoke behavior;
- Windows development export preset;
- root Git hygiene files;
- P0-F02 evidence, status, and provenance updates.

No gameplay architecture is authorized.

**Readiness verdict:** READY

## Exact next action

Await the owner’s implementation signal. On that signal, run the fail-fast toolchain verification first. Only after it passes may the agent create `project.godot` and the narrow bootstrap files defined by the P0-F02 scope contract.

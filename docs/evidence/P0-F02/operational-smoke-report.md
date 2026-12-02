# P0-F02 Operational Smoke Report

- **Feature:** P0-F02 — Clean Godot bootstrap
- **Candidate:** `b11a7e97202015f92300e22b0db2b2e73fee938a`
- **Date:** 2026-12-02
- **Validation type:** cross-platform operational smoke
- **Verdict:** PASS

## Environments

### Linux import/startup environment

- GitHub-hosted Ubuntu 26.04 runner
- Official standard Godot `4.7.2.stable.official.ed1daf0bf`
- Official archive verified using the release `SHA512-SUMS.txt`

### Windows export/launch environment

- GitHub-hosted Microsoft Windows Server 2025 runner
- Official standard Windows Godot `4.7.2.stable.official.ed1daf0bf`
- Matching official 4.7.2 standard export templates
- Editor and template archives verified using the official SHA-512 list
- Exported build launched outside the editor with D3D12 and Dummy audio to avoid unsupported runner-device fallbacks

## Scenarios

### 1. Clean import and bounded startup

1. Removed generated `.godot/` state.
2. Opened the project through the Godot editor in headless import mode.
3. Started the configured main scene with `--smoke-test`.
4. Observed:

```text
ASH_REQUIEM_BOOTSTRAP_READY engine=4.7.2-stable (official)
ASH_REQUIEM_BOOTSTRAP_FRAME_READY
```

5. Process exited 0.
6. Godot import/startup logs contained no `ERROR:` or `WARNING:` entry.

**Result:** PASS

### 2. Cache independence

Repeated the import and startup sequence after deleting `.godot/` again. Both markers appeared and the process exited 0 without Godot warnings/errors.

**Result:** PASS

### 3. Repository path containing spaces

Copied the clean repository tree to a path named `ash requiem bootstrap`, imported it, and ran the bounded scene. Both markers appeared and the process exited 0 without Godot warnings/errors.

**Result:** PASS

### 4. Windows development export

1. Installed only the matching official Windows debug/release templates and `version.txt` in the runner’s standard template directory.
2. Imported the clean project.
3. Exported `Windows Development` to `build/windows/ASH_REQUIEM.exe`.
4. Confirmed the executable exists.
5. Confirmed the export log contains no `res://docs/` entry and no Godot warning/error.

**Result:** PASS

### 5. Exported-build launch outside editor

1. Launched the exported console wrapper/executable outside Godot editor.
2. Selected D3D12 Forward+ rendering and Dummy audio for the hosted environment.
3. Passed the bounded smoke arguments.
4. The executable reported D3D12 Forward+, emitted both bootstrap markers, processed frames, and exited 0 before timeout.
5. Launch stdout/stderr contained no Godot `ERROR:` or `WARNING:` entry.

**Result:** PASS

## Scene/readability observation

The exported application successfully created a non-headless Forward+ rendering context and processed the diagnostic scene for multiple frames. The scene consists only of a camera, environment, two lights, a ground box, a capsule, a sphere, and a cylinder with simple project-owned Godot-native materials.

No owner-machine visual inspection or game-feel judgment was performed. That is not a P0-F02 combat/readability acceptance requirement; an owner-machine visual check may supplement this evidence later without reopening the feature unless it reveals a defect.

## Scope observation

The candidate contains no player, input convention, combat camera, targeting, enemy, animation system, UI, audio content, style, soul system, plugin, external asset, `game/`, `spikes/`, `addons/`, or `third_party/` tree.

## Final verdict

- Engine/toolchain verification: PASS
- Linux operational smoke: PASS
- Cache independence: PASS
- Path-with-spaces: PASS
- Windows export: PASS
- Exported Windows launch: PASS
- Project log cleanliness: PASS
- **Operational smoke verdict: PASS**

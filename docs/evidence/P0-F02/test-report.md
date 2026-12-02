# P0-F02 Test Report — Clean Godot Bootstrap

- **Feature:** P0-F02 — Clean Godot bootstrap
- **Report status:** PASS
- **Tested candidate:** `b11a7e97202015f92300e22b0db2b2e73fee938a`
- **Date:** 2026-12-02
- **Tester:** OpenAI implementation agent using GitHub-hosted Linux and Windows runners
- **Scope:** clean Godot bootstrap only; no gameplay implementation

## Commands and remote runs

The feature-specific workflow acquired the official Godot binaries/templates outside the repository, verified SHA-512, and executed the smoke matrix.

- Governance workflow: `https://github.com/rua-den/ash-requiem/actions/runs/46826217399` — **PASS**
- P0-F02 Bootstrap Smoke: `https://github.com/rua-den/ash-requiem/actions/runs/46826217267` — **PASS**
- Linux job: `143271827526` — **PASS**
- Windows job: `143271827949` — **PASS**

Locked engine identity observed on both runners:

```text
4.7.2.stable.official.ed1daf0bf
```

## Required case results

| Case ID | Result | Evidence |
|---|---|---|
| P0-F02-T01 | PASS | Workflow static validation found the required project name, main scene, Forward+, Jolt, 60 Hz, 60 FPS cap, Windows x86_64 preset, `docs/.gdignore`, and no forbidden directory. |
| P0-F02-T02 | PASS | Clean Linux and Windows editor import exited 0; fixed-candidate Godot logs contained no `ERROR:` or `WARNING:` entry. |
| P0-F02-T03 | PASS | Main scene emitted `ASH_REQUIEM_BOOTSTRAP_READY` and `ASH_REQUIEM_BOOTSTRAP_FRAME_READY`, then exited 0. |
| P0-F02-T04 | PASS | Windows development export produced `build/windows/ASH_REQUIEM.exe` with matching 4.7.2 templates. |
| P0-F02-T05 | PASS | Full diff contains only allowed/authorized paths; forbidden paths are absent; export log contains no `res://docs/`; governance validation passed. |
| P0-F02-T06 | PASS | `.godot/` was removed and clean import/startup repeated successfully with both markers and clean logs. |
| P0-F02-T07 | PASS | Exported Windows build launched outside the editor under D3D12 + Dummy audio, processed frames, emitted both markers, and exited 0. |
| P0-F02-T08 | PASS | A clean copy under a path containing spaces imported and ran successfully with both markers and clean logs. |

## Build and log artifacts

### Linux smoke artifact

- Artifact ID: `15576534966`
- URL: `https://github.com/rua-den/ash-requiem/actions/runs/46826217267/artifacts/15576534966`
- Uploaded artifact SHA-256: `ae731f01c643e3d0831402ca72f02bfd6329695254e164349d94f40cca55b28e`

### Windows export/smoke artifact

- Artifact ID: `15576159423`
- URL: `https://github.com/rua-den/ash-requiem/actions/runs/46826217267/artifacts/15576159423`
- Uploaded artifact SHA-256: `fd377905c2b8540b8d2b8113e47748e3444c8c35d507cb8311e9290a4c89d552`

## Failure, fix, and retest history

Initial candidate `aa82c1046caa4ef6653a35a073a353abebb01b22` built and launched, but log review found two blocking quality issues:

1. Godot interpreted `docs/asset_manifest.csv` as translation input and emitted warnings; governance documents were also packaged.
2. The Windows runner produced Vulkan and WASAPI fallback errors/warnings during exported launch.

Fix candidate `b11a7e97202015f92300e22b0db2b2e73fee938a` added `docs/.gdignore`, docs-leak assertions, strict Godot-log checks, and explicit D3D12/Dummy-audio launch arguments. The complete Linux/Windows matrix and Governance workflow were rerun and passed.

## Non-project infrastructure notes

- 7-Zip reports that the `.tpz` is not gzip before correctly opening it as zip; extraction succeeds and the required templates are validated.
- GitHub’s artifact action emits Node runtime deprecation notices. These are runner/action notices, not Godot project logs.

Neither note affects the project candidate or acceptance results.

## Verdict

- **Report status:** PASS
- **Candidate:** `b11a7e97202015f92300e22b0db2b2e73fee938a`
- **Required cases passed:** 8/8
- **Project-actionable warnings/errors:** 0 on the fixed candidate

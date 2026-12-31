# ASH-WEB · status and evidence ledger

**Discovery checkpoint, 2026-12-18.** Source baseline `590816d0c590e4d9df6975ffd0bbb9bd885858b1` confirmed by remote main and an isolated Git checkout. Integration branch `spike/web-export` is an experiment. Do not merge to main or publish. A reproducible source commit is not yet an accepted artifact.

| Gate | Disposition at discovery | Evidence or next proof |
|---|---|---|
| W0 discovery | Source audit performed; practical engine path identified. | Real Windows-only presets, real title entry, Godot 4.8-stable, exact Jolt/render/audio/files listed in [audit](WEB_COMPATIBILITY_AUDIT.md). Repo CI is Linux. |
| W1 first boot | IN PROGRESS; not a runtime pass at this checkpoint. | Stock menu export being prepared. Require matching WASM/PCK 200, rendered title or arena, retained console and screenshot. Record actual user traversal to gameplay separately. |
| W2 gameplay | UNVERIFIED on Web. | A stock Windows build or native headless green is only a reference. |
| W3 optimization | UNMEASURED on Web. | GPU and CPU backend, game FPS vs rAF, p95 frame time, memory, transfer and startup needed. 60 FPS at 1280×720 is a target, not a result. |
| W4 QA | Matrix prepared by independent QA lane; runtime records pending. | [test matrix](WEB_TEST_MATRIX.md); 10 restarts, 30m ongoing play, full canonical suite, exact Windows regression and multi-browser checks. |
| W5 review | Not yet eligible; no frozen reviewed candidate. | Independent full-diff review, verdict and recheck any fixes. |
| W6 delivery | No deployment; private archive/evidence handoff pending. | Fresh ZIP run, source/bundle identity, screenshots, logs, native limitations. |

**Boundaries:** Git inventory found no existing matching Web remote branch at initial scan; recheck immediately before any push. Existing PRs are unrelated and untouched. No new gameplay, Windows defaults, protected roadmap or production infrastructure. No pre-existing quarantine issue matched the checked query and no exact-base Actions run was returned in the initial check; no CI success/failure is inferred. Artifacts are private until owner explicitly approves public deployment.

**Metrics / native status:** before a traceable candidate, fields for average FPS, 1% low, frame-time p95, startup and peak memory are *unmeasured*. Git source bytes are not transfer metrics. Physical Windows and hardware-GPU testing are **unverified**, independently of Linux desktop/Chrome software rendering or cross-export. A passing sample is not a continuous soak.

Update before release: candidate SHA, artifact SHA-256/size/manifest, platform/browser/build version/renderer/backend, URL (if private loopback for tester), exact test counts by status, errors with reproduction, screenshot index, status of native Windows, reviewer verdict and unresolved owner decisions. Keep artifacts and raw logs outside Git source history; do not replace the recorded baseline SHA after drift.

## W1 discovery run (worker build, before integrated freeze)

- Source commit `4f67fee1c987e3fef2b5cdbfe4c2059cd66ba17c`, direct parent = recorded base. Godot 4.8-stable actual WASM + PCK loaded from private HTTP, with status 200 and MIME `application/wasm` / `application/octet-stream`. Engine printed WebGL 2 Compatibility and single-threaded, no GDExtension. Chrome 159.0.8154.112, software SwiftShader, effective canvas 1280×720, crossOriginIsolated=false. No page errors in the title sample. Screenshot visibly shows TUTORIAL/ENTER LAB/TRAINING/ENDLESS/ARMORY/CONTROLS & SETTINGS; title runtime **observed**, not a claim of all controls/combat/QA.
- Title capture SHA-256 `de7232243bbf954c240a72c4d8c41cd0a1ac18ef4ed190f962aba57f3bef7e16`; console/boot JSON `8c54cc641aa849334c99ff5228c467e047786becc46a137f04d9b86f25071d30`. One local sample recorded 4.35 s. This is not a hardware performance benchmark or network download estimate.
- First actual output: WASM 32,012,415 bytes (`ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0`); PCK 107,009,732 bytes (`a1ae63c666764b76a3af80eed0dcd2dd62f5135d79f9edc1d548a4b64d5a3a2b`). File sizes are not transport sizes; per-build resource imports can change bytes.
- Follow-up build helper `eea0e73f1e8272b9dbd7a45f8aaad700cb217bce` uses a Git archive to avoid Godot modifying the user's tracked .import descriptors during export, and writes an exact source+tree manifest. QA also found a normal-preset screen-space AA warning in Web arena. The isolated rendering worker is testing a web-only guard; do not call it fixed or validated on the integrated tree without retest.
- Linux headless visual baseline on original base: 42 passes, 0 failures; six pre-existing missing texture imports documented in [graphics](WEB_GRAPHICS.md). Physical Windows, reference GPU, multi-browser/30-minute soak and independent verdict are still separate gates. For running a delivered ZIP or building a new source candidate, see [owner handoff](WEB_HANDOFF.md). No public deployment or main integration.

# ASH-WEB: isolated desktop-browser spike

**Integration base:** [`590816d0c590e4d9df6975ffd0bbb9bd885858b1`](https://github.com/rua-den/ash-requiem/commit/590816d0c590e4d9df6975ffd0bbb9bd885858b1) from `origin/main`. **Scope:** prove the *existing* game, not a remake, through its real title-screen entry point. Windows remains the production target. Running a server on someone else's machine, network multiplayer, public deployment, P7 acceptance and merging to main are not part of this spike.

## Compatibility decision

Use the official Godot **4.8-stable** editor and exact-version Web templates, **WebAssembly + WebGL 2 Compatibility**, single-thread first, local static HTTP. The checked-in 4.8 project and CI pin, not an older charter's 4.7.2 reference, define what can be exported without changing gameplay. The 4.8 engine's Web renderer default already selects Compatibility: verify the actual browser log before adding an explicit `.web` override. Do not lower global/native quality, switch physics engines, alter 60 Hz simulation, or drop a fighter to make a demo boot. Test the stock shell before proposing a custom shell. Optional compression, alternate shadow/material settings or threads need evidence before adoption.

Single-thread avoids cross-origin isolation as a deployment dependency; it does **not** guarantee all features (subthread loaders, Web Audio routing, Chrome background behavior) work unchanged. For a genuinely necessary threaded candidate, record baseline/candidate deltas and require a secure origin, cross-origin isolation, SharedArrayBuffer, correct COOP/COEP and allowed subresource policies before measuring. Never change live hosting to run the experiment.

## Gate sequence

| ID | Entry → exit | Owner / evidence |
|---|---|---|
| W0 discovery | Pin exact main, branch inventory, governance, tree/runtime inventory, branch boundaries, reproducible test matrix. Confirm plausible browser path; no automated pass by paper review. | Architect + Graphics/Platform/QA; this plan, compatibility audit, test matrix and status. |
| W1 first Web boot | From stock title scene build actual `.html/.js/.wasm/.pck`; serve loopback, assert successful requests, real Godot startup, menu pixels and no fatal startup error. Separately traverse via visible controls to a loaded arena and collect a screenshot/console. | Platform builds, Performance/Graphics discover, QA reproduces. Report first working slice immediately, without implying parity. |
| W2 functional/visual parity | Check existing features through real user routes, including movement, camera, ground/aerial chain, dodging, defense/Issen, hit/knockback/hitstop, souls/style, waves, pause/death/retry/HUD, audio. Test heavy skins and native-looking previews separately. Capture differences; no feature additions; only source-proven absent behavior is N/A. | Gameplay immutable; Platform owns web adaptations, Graphics assesses readability, QA verifies. Opaque screenshots or synthetic unit tests alone are not combat proof. |
| W3 measured performance | Profile menu cold/warm, entry loading and heavy combat at effective 1280×720. Record precise browser binary/version, OS, CPU, GPU/renderer, resolution/DPR/focus, run lengths, frame-time p50/p95/p99, average and 1% low FPS if derivable, memory scope/peak, transfer/encoding, uncached and warm startup, errors. | Performance. Compare same scene/inputs/skin/settings. Browser rAF is not automatically rendered game FPS; software renderer is not player hardware. |
| W4 independent QA | Frozen candidate SHA plus artifact hash to exact regression and T01–T22 matrix. Ten restarts, full thirty-minute continuous soak, meaningful combat under keyboard, fresh/warm profile, focus/background/resize, browser/Windows crosschecks. | Independent QA; do not redefine a fail as not applicable. Per-device ticket/checklist when physical environment unavailable. |
| W5 cold review | Read full diff against the exact recorded base, scope, host security/options, selected renderer/physics, regressions, QA evidence, executable packaging. PASS / REQUEST CHANGES / BLOCKED with bounded severities. | Independent Reviewer only. BLOCKER/MAJOR stays open; fixes produce a new immutable SHA, affected tests + regressions and re-review. |
| W6 private handoff | Verify ZIP in a fresh folder, report artifact SHA-256/manifest plus matching source SHA externally, README to run loopback without Godot, reproducible export, MIME/encoding/conditional headers, screenshots and limitations. No infrastructure or publication. | Platform packages; QA checks; Architect integrates; Milo reports. Host options: existing Portal under separate path, static VPS, Pages if compatible. All are proposals. |

Dependency graph: W0 → W1 browser proof → W2 actual parity → W3 evidence-driven changes. QA defines matrix now, not after fixes; W2 and W3 evidence may overlap, but W4 is bound to a *frozen* configuration. W5 and W6 require the W4 coverage/limitations and a traceable exact artifact. A web export can be BUILT even with RUNTIME UNVERIFIED.

## File ownership and branch discipline

| Role (team selector) | Exclusive lane | Dependencies and boundaries |
|---|---|---|
| Architect / Astra 6.2 Max | `spike/web-export`; plan, compatibility audit, status and integration | Recheck remote pointers before creating each branch. Merge worker content only into the spike, with no wholesale pulls from later main. Do not self-approve. |
| Platform / Sol 6.2 xHigh | `web/platform`: `export_presets.cfg`, any needed Web-only `project.godot` setting, shared Web shell/build/bootstrap/helpers | Sole writer of shared config; preserve both Windows presets and default entry scene. No edits to existing Windows CI or production services. |
| Graphics / Sol 6.2 xHigh | `web/rendering`: `docs/web/WEB_GRAPHICS.md`, optional dedicated Web presentation helpers | Source audit first. Evidence required for Web-only fallbacks; send shared-setting requests to Platform. |
| Performance / Sol 6.2 xHigh | `web/performance`: browser metrics, perf/lifecycle diagnostics under its own test/tool path | No replacement simulation or injected path sold as parity; compare exact package hashes and relative URL root. |
| Independent QA / Astra 6.2 xHigh | `web/qa`: test matrix and isolated test/evidence harness | No changes to the production behavior it accepts. Mark missing physical Windows/GPU/browsers as UNVERIFIED. |
| Independent Reviewer / Astra 6.2 Max | Read-only on frozen integration candidate | Do not implement production fixes. Verdict always names SHA, base and evidence. |

A single integration writer and no simultaneous edits to shared paths. Six named roles do not imply six production writers. For worktree/machine limits, stage workers in waves. Normal `AGENTS.md` directs four disjoint lanes and an owner-push Windows/main workflow. The owner's narrower ASH-WEB instruction authorizes independent experimental branches only and explicitly forbids touching main, active gameplay PRs, roadmap, public infrastructure or paid services. It does not amend the protected charter or authorize owners' approvals/public distribution. No force-push, deleting others' refs, adding dependencies with unknown licenses, checking in WASM/PCK/current logs or downloading from third-party mirrors. Preserve refs and earlier results on retest.

## Build and verification contract

1. Record exact fetched base, role owners, local worktree status and feature branches. Retain the same base for QA/review; if main advances, log the drift instead of rebasing the frozen candidate silently.
2. Use the `run/main_scene` route: menu → normal game selection/loadout/tutorial or Training → visible arena. A special test scene, headless engine start, HTML canvas element or non-black shader test is not an end-to-end boot.
3. Build by exact preset (record spelling/command and template source/checksums), expose only the export folder on 127.0.0.1. Verify `.wasm` MIME `application/wasm`, JS as JavaScript, PCK as binary; 404 must not return the HTML fallback; precompressed responses need matching Content-Encoding. Test from a nested relative URL as well as root before proposing Portal.
4. Run `python scripts/validate_project.py` and the official `python scripts/run_smokes.py` with `GODOT_BIN` pointing to the actual 4.8 binary. These native logs complement actual browser testing; neither proves the other. Keep Windows CI settings/presets byte-identical where possible. Cross-export is not physical Windows gameplay.
5. Freeze complete source SHA and artifact hash; store raw evidence separately, not as committed build outputs. Keep release notices/credits. No deployment/promotion implied by a successful boot.

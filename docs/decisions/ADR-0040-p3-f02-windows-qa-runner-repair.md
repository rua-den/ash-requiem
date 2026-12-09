# ADR-0040 — Repair the P3-F02 Windows evidence runner

- **Status:** ACCEPTED
- **Date:** 2026-12-09 ICT
- **Authorization kind:** maintenance
- **Authorized feature:** P3-F02
- **Authorized paths:** `.github/workflows/p3-f02-windows-evidence-qa.yml`
- **Authorized repository:** 1479629739
- **Authorized source ref:** refs/heads/codex/p3-f02-windows-evidence-runner-fix
- **Authorized destination ref:** refs/heads/main
- **Authorization planning base:** f5be347311096b6261f8344afdfb9209f1eb1225
- **Authorized review mode:** solo-advisor
- Decision: ACCEPTED
- Accepted by: Repository owner `rua-den` in the Codex conversation

## Scope

The first native dispatch, run 48229391068, found two runner setup failures. T04 could not find FFmpeg. T05's official Windows template rejected the command-line scene override before gameplay started. Keep those diagnostics in the original run.

Authorize FFmpeg 8.0.1 from the GyanD/codexffmpeg release asset `ffmpeg-8.0.1-essentials_build.zip` on the T04 runner only. Verify the archive SHA-256 `e2aaeaa0fdbc397d4794828086424d4aaa2102cef1fb6874f6ffd29c0b88b673` and execute the pinned copy. Record its version. For each native lab launch, place an adjacent `override.cfg` setting `application/run/main_scene` and retain a copy alongside the raw evidence. The exported executable stays byte-identical.

ADR-0039 continues to bind the candidate, baseline and evidence rubric. The PR #52 executable remains artifact `16241524981`, source `50d072186bd57344f7a00f6f8639de6075ff403e`, SHA-256 `2f1b88ba5fc6ac2f2bf5829b8eb0a4b26ff21950e71eb6b0ea3bb7cf03643a6a`. Preserve permissions, separate T04/T05 jobs, thresholds, and evidence retention. Only the named workflow file may change.

## Delivery

Publish this ADR alone on its declared planning base. Use a single-child workflow PR under this exact grant. After independent review, the separate exact-head owner attestation and green required PR CI, the operator may dispatch the workflow from the reviewed source ref before merge to verify the repair. The dispatch run must report that exact head. Verify successful FFmpeg preflight and scene startup from the real Windows jobs before treating the two setup failures as repaired. Merge through the preserving maintenance delivery route and verify exact integrated main CI and receipt. Keep QA results, feature review and any PASS evidence tied to their actual product bytes and run IDs.

## Owner decision

The repository owner directed the two runner repairs in this Codex conversation on 2026-12-09 ICT, with rerun on the same CI build, feature PASS only on complete evidence, and merge followed by a main CI check.

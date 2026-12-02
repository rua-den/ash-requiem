# P0-F06 Operational Smoke Report

- **Candidate:** `9edc5b48e4c94d19523ced117a371f8349f07c39`
- **Delivered main merge:** `605893028ec4233e82ab6db82b6a2736ed25fc0c`
- **Status:** PASS
- **Date:** 2026-12-02 ICT
- **Player-facing playtest:** not applicable
- **Candidate permanent CI:** https://github.com/rua-den/ash-requiem/actions/runs/46896895719
- **Controlled-failure QA:** https://github.com/rua-den/ash-requiem/actions/runs/46897224856
- **Main permanent CI:** https://github.com/rua-den/ash-requiem/actions/runs/46898200793

## Candidate operation

Both permanent CI jobs checked out exact candidate `9edc5b48e4c94d19523ced117a371f8349f07c39`.

Linux reproduced the canonical full local-equivalent path on verified Godot 4.7.2 and passed governance, 35 Python tests, P0-F04 harness, P0-F02 bootstrap and P0-F03 convention regression.

Windows checksum-verified the official editor/templates, clean-imported, exported the existing Windows Development preset and launched the exported build outside the editor with both bootstrap markers.

Captured Godot logs contain no unexpected `ERROR:` or `WARNING:`. A 7-Zip archive-probing warning occurred in the tool extraction step only and is not a Godot diagnostic.

## Controlled negative operation

The isolated QA branch pinned the same product candidate. With only `AR_TEST_INCLUDE_FAILURE=1` changed at invocation time, the canonical wrapper failed exactly at the intentional fixture, emitted the exact expected summary and then `AR_P0_F06_NEGATIVE_VERIFIED`. This proves the normal hosted path blocks a real test failure without contaminating permanent CI.

## Main operation

Merge commit `605893028ec4233e82ab6db82b6a2736ed25fc0c` triggered permanent CI with no path filter:

- main Governance 46898200826 PASS;
- P0-F06 CI 46898200793 PASS;
- Linux exact-main check PASS;
- Windows exact-main export/launch PASS;
- artifacts retained for 3 days.

This closes the mandatory main-push observation.

## Product/QA history audit

Product history contains the permanent P0-F06 workflow, the retirement of historical P0-F02 workflow, local-equivalence docs and evidence/status only. The controlled-failure workflow remains isolated on `qa/p0-f06-ci` and never entered the product branch or main.

**Operational verdict: PASS**

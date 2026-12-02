# P0-F03 Operational Smoke Report — Windows handoff

- **Feature:** P0-F03
- **Candidate:** `756927ef897b6d27a2c10b4c7638fa0fe8266950`
- **Status:** PENDING_PHYSICAL_WINDOWS
- **Tester:** @milo / owner-provided Windows tester
- **Date:** to be recorded by tester

## Required physical environment

- Windows x86_64 desktop/laptop.
- Standard Godot `4.7.2.stable.official.ed1daf0bf`.
- Matching official 4.7.2 export templates.
- Physical attached keyboard; no virtual/synthetic input used as T10 evidence.
- Foreground non-headless 1280×720 probe window.
- No gamepad required or claimed.

## Session A

Record PASS/FAIL and relevant console markers for every step.

1. Launch with both flags and verify exactly one `AR_P0_F03_PROBE_READY`.
2. Tap each mapped physical key in order: W, S, A, D, J, K, F, L, U, I, C, Q, E, R.
3. Verify one DOWN and one UP for the expected action, no extra mapped action.
4. Hold W and J independently for about one second; verify OS repeat does not produce duplicate DOWN.
5. Press Z; verify no mapped input marker.
6. Press/release W+D, W+S, W+J and W+L; verify only the expected independent action markers.
7. Hold W, focus another application, release W while unfocused, return focus. Verify one `AR_P0_F03_RESET focus_lost`, no fabricated/unmatched UP, then a fresh W tap produces one DOWN/UP.
8. Repeat the focus-loss sequence with J.
9. From a fresh focus epoch, press Shift+W and an unrelated key; verify no mapped marker.
10. Close normally.

**Session A result:** PENDING

## Session B

Repeat the complete Session A procedure after closing and relaunching the probe.

**Session B result:** PENDING

## Debug-disabled launches

Run the probe separately with:

- no flags;
- only `--ar-debug`;
- only `--ar-debug-input`.

Each must print `AR_P0_F03_PROBE_DISABLED`, emit no input marker and exit nonzero without hanging.

**Disabled-launch result:** PENDING

## Bootstrap/export regression

Run clean import and bounded bootstrap, delete generated `.godot/` and repeat, repeat from a clean path containing spaces, then build and launch the unchanged Windows Development export using matching templates. Require:

- `ASH_REQUIEM_BOOTSTRAP_READY`;
- `ASH_REQUIEM_BOOTSTRAP_FRAME_READY`;
- exit 0 for bounded bootstrap/exported smoke;
- no unexpected Godot `ERROR:` or `WARNING:`;
- no `res://docs/` export leakage.

**Regression result:** PENDING

## Final operational verdict

**PENDING_PHYSICAL_WINDOWS**

Do not change this to PASS unless both physical sessions, disabled launches, reference-environment record, convention validator and bootstrap/export regression are complete on the recorded candidate/fix candidate.

# P2-F02 physical keyboard playtest report

- **Feature:** P2-F02
- **Tested commit/build:** 52679df774b0b7d7ea2950d70df30d6a7833a464
- **Tester:** Repository owner, physical Windows keyboard, 2026-12-06 ICT
- **Hardware/display:** Windows 11 Enterprise, NVIDIA RTX A1000 Laptop GPU, 1280×720
- **Engine/build configuration:** Godot 4.7.2.stable.official.ed1daf0bf, Windows Development export SHA-256 `CF42EB4F4B02FEB97A23FEA2225C1647D335A5D8B2327AA3C3A24AB59D0DD234`, Forward+, Jolt, 60 Hz physics
- **Scenario/spec:** Corrected motor lab and exact-build T12 under [ADR-0027](../../decisions/ADR-0027-p2-f02-exact-build-keyboard-evidence.md)

## Observations

These are the actual sessions on the corrected package, separate from injected tests. At 60 FPS, 51.998 seconds produced 15 grounded ramp samples and three departures followed by three landings. Peak Y was 2.236 m. At 30 FPS, 107.000 seconds produced nine grounded ramp samples and two departures followed by two landings. Peak Y was 2.249 m. The owner observed that the walkable ramp could be climbed and the steep ramp could not, and asked about the absence of a visual falling effect. The physics traces capture the takeoffs and landings; the prototype lab has no falling animation or effect.

| File | SHA-256 |
| --- | --- |
| `manual-fixed-60.jsonl` | `BCF8B79E1260137C4758B0FAA6D146FDD50B2C7BC1FA06AB71AAE30AEA776476` |
| `manual-fixed-30.jsonl` | `BB17F0447207FE887EC0A4156A43EC68E2D434F89E6CB3101A7F7D468891E8E9` |

Both files are preserved in `D:/stu/repo/ash/ash-requiem-artifacts/P2-F02/dca80b1`. The combined time was 158.998 seconds. No matching video was found and the remaining manual repetitions were unobserved. ADR-0027 governs this candidate and preserves the full requirement for a different product tree or build.

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P2-F02-T12 | Native physical keyboard retest at 60 and 30 FPS under ADR-0027 | Two actual physical runs confirm corrected ramp ascent, steep-ramp rejection observed by the owner, and five takeoff/landing pairs; automated corroboration recorded separately | PASS | manual-fixed-30.jsonl |

## Decision

- **Verdict:** PASS

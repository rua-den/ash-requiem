# P0-F03 operational smoke report

- **Verdict:** PASS
- **Delivery candidate:** `e05f88e3109dad4f336265f31a44c5e2134dc742`
- **Physical test checkout:** `97ad25d4c49fd7e2e764859a5c9361874924b4af`
- **Identical Git tree:** `b2ebd4799baad9e13cabca856e61eb79f1045438`
- **Operator and date:** Repository owner on physical Windows, 2026-12-02 ICT
- **Keyboard:** Royal Kludge RK-H81, 81-key physical layout, USB, Windows US English in both sessions
- **Probe:** Official Godot `4.7.2.stable.official.ed1daf0bf`, foreground 1280×720, Vulkan Forward+

Each session launched a fresh process with `--ar-debug --ar-debug-input` and exactly one `AR_P0_F03_PROBE_READY`. The final session A retried the guided A attempt. Both accepted sessions used the same frozen Git tree.

| Observation | A rerun, 17:38 ICT | B, 17:36 ICT |
| --- | --- | --- |
| All 14 keys in order, one DOWN/UP per action | PASS, lines 61–88 | PASS, lines 6–33 |
| Separate W and J holds, no repeated DOWN | PASS, lines 89–90 and 91–92 | PASS, lines 34–35 and 36–37 |
| W+D, W+S, W+J, W+L | PASS, lines 93–96, 97–100, 101–104, 105–108 | PASS, lines 38–41, 42–45, 46–49, 50–53 |
| Focus loss with W and J held, reset and fresh DOWN/UP | PASS, lines 109–112 and 113–116 | PASS, lines 56–59 and 60–63 |
| Z and initial Shift+W produce no mapped marker | PASS, owner confirmed | PASS, owner confirmed |
| W pressed cleanly and released during Shift, then clean W tap | PASS, lines 117–120 | PASS, lines 64–67 |
| Normal window closure and empty stderr | PASS, exit 0 | PASS, operator confirmed normal closure. The wrapper left the numeric exit field blank. |

The owner confirmed the holds, silent negative inputs, Shift held during the W release, and the USB keyboard in both sessions. The earlier guided A accepted individual pairs despite intervening events. The final A rerun used a contiguous 14-action check. Earlier partial runs remain historical observations.

Three separate disabled probe invocations (neither flag and each flag alone) exited 2, printed `AR_P0_F03_PROBE_DISABLED`, and emitted no input, ready or reset marker. After the physical runs, the default bounded bootstrap ran in Vulkan Forward+ with both bootstrap markers, exit 0, and no diagnostic markers, errors or warnings. The host and the idle measurement appear in the [reference record](reference-environment.md). Export/cache/path regression appears in the [test report](test-report.md).

## Retained local evidence

| Log | SHA-256 |
| --- | --- |
| `keyboard-97ad25d-guided-A-retry.log` | `CE792DC6DF60E1E4E35EC1A99DFD547A491F3E08E28E6AE784FF310C761064AE` |
| `keyboard-97ad25d-guided-B.log` | `9EC0A8350019031A9F575FFA77ED55778AF6ABD4A5C4B0A9692A94F510705A3D` |

**P0-F03-T10:** PASS.

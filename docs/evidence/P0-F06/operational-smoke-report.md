# P0-F06 Operational Smoke Report

- **Final candidate:** `5cc20b6cc123f629f057e67965776f7cd284fecc`
- **Delivered main merge:** `0e517909fcd08ba568111ba1a640324d61349c14`
- **Status:** PASS
- **Date:** 2026-12-02 ICT
- **Player-facing playtest:** not applicable

## Permanent candidate operation

Final candidate PR runs 46900165179 and 46900165222 passed. Both P0-F06 permanent jobs checked out exact `5cc20b6cc123f629f057e67965776f7cd284fecc`.

Linux passed governance, the repaired full regression suite, Godot import, default P0-F04 harness, bounded bootstrap and P0-F03 conventions on locked Godot 4.7.2.

Windows checksum-verified the official editor/templates, clean-imported, exported the existing Windows Development preset and launched the executable outside the editor with both READY markers.

## Controlled failure operation

Final isolated QA 46900692968 validated the exact candidate from ADR-0010 base. It accepted only the intended wrapper exit 1 with prior governance/Python/import PASS and exact sentinel payload, emitted `AR_P0_F06_NEGATIVE_VERIFIED`, then remained red by design.

The earlier invalid QA attempt 46900486446 emitted no qualifying marker because product range validation correctly rejected a base that predated ADR-0010.

## Main operation

Final main merge `0e517909fcd08ba568111ba1a640324d61349c14` triggered:

- Governance 46900922078 — PASS;
- permanent P0-F06 CI 46900922433 — PASS;
- exact-main Linux runtime/tests — PASS;
- exact-main Windows export/launch — PASS.

No unexpected Godot error/warning appears in the captured runtime/import/export/launch logs.

## Product/QA history

Product history contains the permanent CI, durable execution docs, ADR-0010 and its one-test regression repair, plus feature evidence/status. The controlled-failure workflow remains isolated on `qa/p0-f06-ci`.

**Operational verdict: PASS**

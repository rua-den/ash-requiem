# P1-F01 Camera Decision Brief

- **Candidate:** `092f5001ca6fb1ff2df953fece6672663b54e423`
- **Status:** EVIDENCE_PENDING
- **Purpose:** input to P1-F05 synthesis; not a binding ADR

## Decision fields that P1-F01 must support

The eventual synthesis must have evidence for:

- projection: orthographic versus low-FOV perspective;
- pitch;
- yaw policy and maximum correction;
- distance/FOV or ortho size;
- static versus dynamic framing;
- collision direction;
- rejected alternative and tradeoffs.

## Current evidence

- Candidate is isolated/disposable and passes P0 regressions.
- Manual diagnostics found and fixed readability/test-instrumentation defects.
- No final 56-case metric run or two-order manual rubric is yet recorded.

## Current decision

**No winner selected.**

Choosing projection/framing now would violate the P1-F01 contract by turning implementation preference or screenshots into a binding design choice. Populate this brief only after T02–T09 are complete.

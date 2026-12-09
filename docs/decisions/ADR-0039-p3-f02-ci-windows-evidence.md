# ADR-0039 — Windows CI evidence for the Heavy branch fix

- **Status:** ACCEPTED
- **Date:** 2026-12-09 ICT
- **Authorization kind:** maintenance
- **Authorized feature:** P3-F02
- **Authorized paths:** `.github/workflows/p3-f02-windows-evidence-qa.yml`
- **Authorized repository:** 1479629739
- **Authorized source ref:** refs/heads/codex/p3-f02-windows-evidence-qa
- **Authorized destination ref:** refs/heads/main
- **Authorization planning base:** 6f92e8ccb548426638696bbc01cf0864d5a76f6b
- **Authorized review mode:** solo-advisor
- Decision: ACCEPTED
- Accepted by: Repository owner `rua-den` in the Codex conversation
- **Supersedes:** ADR-0038 for this Windows QA delivery
- **Planning base:** `6f92e8ccb548426638696bbc01cf0864d5a76f6b`
- **Feature:** P3-F02
- **Frozen candidate:** `50d072186bd57344f7a00f6f8639de6075ff403e` (PR #52)
- **Candidate tree:** `b79326477815c474f485b62fdb7084b29a0b90b9`

Pin the P3-F02 T04 Windows fallback and T05 candidate runs to the existing Windows Development executable from GitHub Actions run 48215706534 and artifact 16241524981. Verify the artifact archive SHA-256 `e4ac883adfcce0553c979f7cc8a023ef4d693059086e98ba45f6361f4712e4b2`, recorded source SHA, and executable SHA-256 `2f1b88ba5fc6ac2f2bf5829b8eb0a4b26ff21950e71eb6b0ea3bb7cf03643a6a`. This replaces the ADR-0036 executable binding for this delivery following the T03 dummy-removal fix. Preserve the archived executable for reproducible review.

The protected QA change is one manually dispatched workflow, `.github/workflows/p3-f02-windows-evidence-qa.yml`, with read-only repository and artifact access plus evidence upload. Publish this decision alone after independent review. Deliver the single workflow file in one atomic commit and preserving PR merge under the maintenance grant above. Independently review its exact diff and verify required PR and main CI before dispatch. Keep the candidate and QA transport separate. Permanent CI checks continue to apply.

T04 requires the native Heavy lab from the pinned build, real Windows keyboard events, readable video synchronized to raw input and action telemetry, three successful light and three successful Heavy attempts, hidden diagnostic display controls, late K, reset and attribution of the agent operator. Preflight interactive desktop and video capture before counting evidence. Internal replay is reserved for T05.

T05 requires the native branch-lab launch and separate light, Heavy and P3-F01 baseline launches at 30, 60 and 120 render FPS, fixed 60 Hz physics and 480 rows each. Check measured mean and five consecutive intervals within ten percent and compare authoritative traces. Store the executable, runtime metadata, logs, recorded commands, raw traces, video and digest manifest. Any failed requirement remains open.

Update P3-F02 to PASS only after T01–T05 and the required independent feature review apply to the exact delivered product, with green PR and main CI. Recheck file bytes if the delivery carries a later main commit.

## Owner decision

On 2026-12-09 ICT, the repository owner approved the ADR-0038 direction and directed independent review, Windows QA using the exact PR #52 CI artifact, and delivery after the required evidence. This publication records that approval in the validator's canonical acceptance fields. The product and QA scope match ADR-0038.

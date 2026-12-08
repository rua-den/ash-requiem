# ADR-0036 — Solo Windows playtest fallback

- **Status:** ACCEPTED
- **Date:** 2026-12-08 ICT
- **Owner/authority:** Repository owner
- **Planning base:** `3ea21550369c669dfd20cbb49c668c380cf2ae7c`

## Context

An independent human playtest currently supplies subjective evidence alongside the native Windows trace for some feature cases. P3-F02-T04 requires that tester even though the mandatory automated and native regression cases already exercise both routes. A solo maintainer may lack a second available operator. ADR-0028 permitted exact-build agent evidence for one camera case under a narrowly recorded exception.

## Proposed decision

For a solo-maintainer delivery with no available independent human operator, allow an independently operated agent session to satisfy a Windows playtest case when its criteria can be verified from observed native video and matched input/action telemetry. The owner can select this fallback in the feature's decision record. A case that expressly requires a human perception or physical-device result stays blocked unless a later accepted ADR states which observable proxy replaces the criterion. Keep any other device, usability or human-perception requirement until its own authorized evidence exists.

The fallback uses the exact frozen Windows Development export, matching toolchain, normal gameplay scene and intended input path. Use agent-directed key or controller events through the Windows input path. The operator may automate timing and repetitions and must identify that method and session. A prerecorded route, built-in replay or headless simulation may corroborate runtime behavior. It cannot supply the fallback's independent input attempts. Keep the original capture, timestamps, raw telemetry, executable and recording hashes, full candidate/tree, toolchain, environment and actual operator identity. Record failed or uncertain attempts alongside successful attempts.

A separate clean-context reviewer must reconcile the recording and trace against every case criterion, including misses, resets, overlay visibility and visible differences in the resulting actions. Do not claim human-perceived feel or attribute generated observations to a person. An unreadable recording, missing sequence, stale binary, ambiguous visual transition or failed criterion blocks the case. Stage B, required regression, scope checks, owner authority and hosted CI continue to apply.

## Initial application

Select this fallback for P3-F02-T04 on the following exact product:

| Binding | Value |
| --- | --- |
| Commit | `7be485083579c8d36ca548eed524986e998b9b1e` |
| Tree | `97a467739af6ab780d67ec2ada024cc21e18f0d1` |
| Windows Development executable SHA-256 | `70d44e5f0661754eb5a837ebfe8f7c6822efa589d9efed430491c425008d803c` |
| Scene | `res://tests/scenarios/p3_f02_heavy_branch_lab.tscn` |

For this exact build, ADR-0036 replaces the T04 requirement for independent human operation and the T04-specific DoD phrase “native human observations” with independent agent operation and timestamped visual observations on Windows. Keep the rest of the existing T04 rubric. Against dummy 101, capture three successful J/J/J attempts and three successful J/J/K attempts, including at least one of each with both diagnostic displays hidden. Record one late K and one reset after Heavy starts. Match visible strikes, Heavy wind-up and recovery, reaction, selection and reset to the recorded input/action sequence and outcome. The light and heavy routes leave 62 and 54 HP respectively. Attribute observations to the recording and the agent session. The recording can substantiate visible readability without measuring a human player's experience.

## Publication and delivery

Obtain owner acceptance of this exact proposal and publish the accepted ADR alone on main. The fallback takes effect after that standalone publication. Diagnostics collected before publication can qualify after the reviewer verifies the same frozen executable and all conditions above. Keep the exact tested gameplay bytes through integration. Recheck comparison scope and required CI against the actual release and integrated refs. Any changed executable requires fresh exact-build evidence. No protected-file changes, gameplay changes, workflow bypass or review/CI waiver are authorized by this decision.

## Owner decision

- Decision: ACCEPTED
- Accepted by: Repository owner `rua-den`, in the ASH REQUIEM Codex session
- Date: 2026-12-08 ICT
- Evidence: The owner answered “Duyệt đúng bản này” to the prompt identifying proposal `246957b4f9fda06457acc3f22e1d9d30e384894b` and authorizing publication of the solo playtest fallback for P3-F02-T04 on the bound Windows build.

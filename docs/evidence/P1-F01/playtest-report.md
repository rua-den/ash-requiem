# P1-F01 Playtest / Manual A-B Report

- **Feature:** P1-F01 — Camera projection and framing spike
- **Candidate for final rubric:** `092f5001ca6fb1ff2df953fece6672663b54e423`
- **Status:** IN_PROGRESS
- **Date:** 2026-12-02
- **Manual evaluator:** repository owner for diagnostic observations; final rubric still pending
- **Viewport target:** 1280×720
- **Required engine:** Godot `4.7.2.stable.official.ed1daf0bf`

## Diagnostic manual findings already observed

These observations came from earlier P1-F01 heads and are retained as fix/retest history, not final T09 acceptance:

1. The first visible spike build rendered the arena/player/subject nearly black. Root cause: debug StandardMaterial3D surfaces depended on lighting but the disposable scene intentionally had no production light/environment. Resolution: candidate uses unshaded debug materials.
2. After visibility was fixed, the evaluator could see the gray arena, blue player and orange subject but reported that the purpose of the motion scene was unclear. Resolution: candidate HUD now labels PLAYER/SUBJECT, expands scenario names, states WHAT TO WATCH, shows controls and exposes the required camera/frame-bound diagnostics.

Those findings directly improved testability. They do **not** select a camera projection/framing winner.

## Final rubric still required on frozen candidate

Run all six scenarios twice:

- pass A: ORTHO → PERSPECTIVE;
- pass B: PERSPECTIVE → ORTHO.

For S01–S04 compare all eight base variants. For S05 compare OFF and BOOM_SHORTEN. For S06 observe at least two complete four-second loops per compared variant.

Score 1–5:

| Dimension | ORTHO notes/score | PERSPECTIVE notes/score |
| --- | --- | --- |
| player ground-position readability | PENDING | PENDING |
| player↔subject distance/depth readability | PENDING | PENDING |
| airborne-height readability | PENDING | PENDING |
| arena-edge framing | PENDING | PENDING |
| occlusion recovery | PENDING | PENDING |
| motion comfort/stability | PENDING | PENDING |

Stop and record FAIL for severe nausea/disorientation, invalid/clipping camera position, or inability to identify player ground position.

## Performance capture

For S06 on the final manual environment record at least 10 loops:

- average frame time: PENDING;
- p95 frame time: PENDING;
- unexplained camera-attributable spike >50 ms: PENDING.

## Manual verdict

**IN_PROGRESS.** Visibility and comprehension defects have been fixed, but the required two-order A/B rubric and performance capture have not yet been completed on the frozen candidate.

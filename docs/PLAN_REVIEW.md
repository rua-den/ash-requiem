# Plan Review — Governance Hardening

**Date:** 2026-12-02  
**Scope:** whole repository, docs-first readiness before any Godot/gameplay code.  
**Verdict:** eight-phase product plan remains approved; governance required hardening before P0-F01 may PASS.

## Product direction retained

- Combat Lab before story/progression/content.
- Clean project, not a GDQuest fork.
- GDQuest MIT code is reference/import-with-provenance only; excluded art is prohibited.
- Axis is black-box inspiration only.
- Camera, targeting, one-hit/motion, and Issen are spike-first decisions.
- Ground combat precedes aerial combat; ordinary offense precedes Issen/souls; mechanics precede presentation.
- V1 remains one character, one weapon, two normal archetypes, one elite, one arena, and three waves.

## Governance findings fixed by the current candidate

1. **Batched delivery versus state transitions:** a direct transition to PASS is now accepted only when a complete machine gate proves the omitted local stages.
2. **Stale evidence:** the final evidence commit must identify the new candidate; old reports cannot authorize PASS.
3. **Canonical-file protection:** instructions, workflow contracts, templates, governance scripts, hooks, and CI are required/protected.
4. **Verdict integrity:** READY/PASS now use a JSON gate that checks reports, candidate identity, test IDs, finding counts, scope verdict, and DoD verdict.
5. **ADR self-approval:** after bootstrap, protected changes require an accepted authorization ADR already present in the push base; accepted ADRs are immutable.
6. **P0-F01/P0-F05 overlap:** P0-F01 owns conservative policy/skeleton; P0-F05 owns hardening against the real project tree.
7. **Remote commit policy:** CI checks commit subjects in the pushed range, not only local hooks.
8. **Goal wording:** the charter exposes the exact machine-locked statement rather than claiming a different paragraph is verbatim.

## Deliberate automation boundary

The validator checks gate identity and declared verdicts. It does not replace judgment. Full semantic scope, actual evidence quality, license interpretation, and subjective combat qualities remain clean-context review duties.

## P0 provenance boundary

P0-F01 may create policy, empty ledgers, research-only records, and baseline rejection rules because unsafe material must be blocked before code exists.

P0-F05 remains meaningful and must prove the policy against real project-owned/imported files, notice consistency, unknown-file scanning, direct-source records, and positive/negative fixtures in local and CI checks.

## P1 fixture ownership

P0-F04 owns reusable deterministic primitive test-fixture support. P1 spike features own their disposable comparison scenes built from those project-owned primitives. No external motion/asset pack is implied.

## Docs gate before code

Code may start only after:

1. P0-F01 final candidate and evidence are reviewed with zero open BLOCKER/MAJOR;
2. gate JSON is completion-valid;
3. remote governance CI succeeds;
4. P0-F01 is honestly marked PASS;
5. P0-F02 separately passes Definition of Ready, including toolchain/export-template/Windows-smoke availability;
6. repository owner signals implementation start.

No Godot or gameplay implementation is authorized by this review alone.

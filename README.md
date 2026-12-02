# ASH REQUIEM

A dark-fantasy 2.5D stylish action game built with Godot 4. The v1 milestone is a narrow Combat Lab combining:

- Bastion-like battlefield readability;
- Devil May Cry-like expressive ground/aerial offense;
- Onimusha 3-like precision defense, Issen, and risky soul absorption.

## Current state

The repository is still **documentation/governance only**. No Godot or gameplay implementation is authorized yet. Active work is `P0-F01 — Governance and goal lock`.

## Goal lock

Build a replayable 5–10 minute Windows Combat Lab with one character, one weapon, two normal enemy archetypes, one elite, and three waves. It must prove readable spatial combat, grounded/aerial expression, deliberate precision defense, manual soul risk/reward, style mastery, deterministic behavior, and stable Windows execution.

Campaign, loot/progression, roguelite, multiplayer, ports, multiple characters, second production weapon, generic framework, and final-art production remain out of scope before P7 PASS.

## Start here

1. `AGENTS.md` or `CLAUDE.md`
2. `docs/INDEX.md`
3. charter/gameplay contract/plan review/status
4. `docs/FEATURE_WORKFLOW.md`
5. `docs/GOVERNANCE_ENFORCEMENT.md`
6. roadmap/catalog
7. active feature spec, `gate.json`, ADRs, and evidence

## Feature gates

Every feature uses:

- **Definition of Ready** before code;
- **Scope Contract** during implementation;
- **Definition of Done** before PASS;
- machine-readable `docs/evidence/<feature-id>/gate.json` for identity and verdict checks;
- mandatory clean-context semantic review for scope/evidence quality and player-facing judgment.

Canonical loop:

> Read plan → verify readiness → lock scope → implement narrowly → freeze candidate → test → review → fix/retest → audit DoD → deliver once → verify CI → PASS.

Logical states do not require one commit each. Gate-backed batched delivery is supported.

## Protected changes

After P0-F01 PASS, protected contracts can change only under an owner-accepted ADR already present in the push base. Same-push ADR approval cannot authorize protected changes. Accepted ADRs are immutable and are superseded by new ADRs.

## Third-party policy

This is not a GDQuest fork. GDQuest excluded art is prohibited. Axis is black-box inspiration only. Unknown/ambiguous license means reject. External files require manifest, provenance, and notices before entry.

## Hooks

```bash
bash scripts/install-hooks.sh
```

or PowerShell:

```powershell
./scripts/install-hooks.ps1
```

Governance CI validates every commit in the pushed range, not only the final tree.

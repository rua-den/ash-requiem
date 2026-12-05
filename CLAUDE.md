# CLAUDE.md — ASH REQUIEM Claude Code Entry Point

Follow `AGENTS.md` in full.

At session start read the repository index, charter, gameplay contract, plan review, status, feature workflow, governance enforcement contract, roadmap/catalog, active feature spec/gate, relevant ADRs, and execution protocol. Then run:

```bash
python scripts/validate_project.py --all
```

Before editing, report task mode, active feature, dependencies, readiness result, scope/path contract, expected files, tests, review plan, and risks.

- Planning/review/docs-first requests do not authorize gameplay code.
- Implementation requires a dependency-safe `READY` feature and readiness gate.
- Work only inside the active scope; backlog useful extras.
- Freeze a candidate before formal testing.
- Review the full diff and explicit DoD, not only selected files.
- Fix and retest every BLOCKER/MAJOR.
- Use machine-readable `gate.json` for readiness/completion identity and verdicts.
- Do not treat manual semantic scope or game-feel judgment as automated.
- Do not push intermediate states; batch delivery and normally push once.
- After P0-F01 PASS, protected changes need a pre-existing owner-accepted ADR; same-push ADR approval is invalid.
- Before integration, failed required CI blocks release and returns the unmerged candidate to its legal fixing/retest loop. After integration, follow ADR-0015 section 6: quarantine the exact integrated SHA, block ordinary starts/releases and dependents, preserve historical status/evidence, and require independently verified recovery plus recorded owner clearance. Only proven infrastructure-only recovery on the unchanged SHA may use an identical-SHA rerun without a follow-up push; code/evidence repair requires a fresh prior-base owner decision and reviewed delivery. Unknown or unavailable evidence is not PASS.

Never copy GDQuest art or Axis material, accept unknown-license files, build future-phase systems, or claim completion with stale/missing evidence.

End with the exact candidate, scope audit, test/review/DoD results, risks, state, and next legal action.

## Repository development Skills (ADR-0015)

Use [docs/skills/INDEX.md](docs/skills/INDEX.md) for task routing and explicit exact-ref fallback. The six procedures supplement, never replace, the canonical startup read sequence, authority order, readiness/DoD checks, and full-diff review. Start with `ash-governance`; use development, QA, independent review, release gate and handoff only for their respective authorized roles. Missing native selection is not a waiver: read the canonical Skill from the verified repository ref and execute the permitted steps. Check live CI and all quarantine issues before scheduling or releasing. No gameplay restart while the separate Skill delivery is incomplete.

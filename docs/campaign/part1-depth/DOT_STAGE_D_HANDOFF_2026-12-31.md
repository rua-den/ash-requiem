# ASH REQUIEM · Part I Stage D · Dot handoff (31 Dec 2026)

## Decision

**Close the bounded automated Stage D batch.** OC and independent Advisor exercised the remaining material candidate choices and identified no further reproducible problem warranting production changes. This is scoped delegated acceptance of the tested fixes, not personal owner approval, a complete release, Stage E GO or proof of the target 3–5-hour first play. Do not extend the campaign through padding or speculative coordinate/VFX edits.

The production baseline on main is `1aa6bce06cdfff116d9c2a59acb7fe4b86d22204` (tree `3e3138e7826ad6b594c8f905f9ae14c6306b8912`), after Throne `8106f00c059716cda045b58737dd8760cce80e0b`. Main push [CI 52951770384](https://github.com/rua-den/ash-requiem/actions/runs/52951770384) passed in full on 31 December (status check, unit runner and all smokes). The subsequent final handoff is docs-only; verify the latest main HEAD and its push CI before continuing. No Bellfoundry or Garden runtime edit. Pull latest main, inspect this handoff and [progress ledger](CODEX_PART_I_PROGRESS.md), do not merge historical branches or reapply the held source trials.

## What is now verified

| Scope | Decision | Evidence |
|---|---|---|
| V Nerissa tower and returning blade (prior Codex) | GO within scope | [Tower](evidence/nerissa-tower/README.md), [wake](evidence/nerissa-wake/README.md), canonical 268 and 269 |
| Throne sheltered approach | GO, on main; post-push CI PASS | [RED/GREEN + native + QA](evidence/throne-ward/README.md); independent 270/270, journey 15/15, 96 raw PNG hashes, Win64 export |
| VI unrepaired Gharoth cold Continue | GO, on main; post-push CI PASS | [Independent QA](evidence/gharoth-cold-return/independent/README.md) canonical 271/271, focused 27/27, real cold→VII, fresh journey15/15; [native](evidence/gharoth-cold-return/native/README.md), [first visible](evidence/gharoth-cold-return/native/first-visible/README.md), [Win64 export](evidence/gharoth-cold-return/native/windows-export/README.md) |
| III Morthis 10c | KEEP | [Actual distinct choices](evidence/morthis-10c/README.md): holder-first one credit, separately cut puppets three |
| VI first cart | KEEP | [Direct/one/both guard routes](evidence/gharoth-first-cart/README.md), timeout and retry |
| VIII paired-hand combat | KEEP | [Native pressure/retreat/flank controls](evidence/azrakar-fight-lanes/README.md), three seeds |
| II Garden optional exploration | KEEP | [Authentic direct U and D, winch loop and T06 exactly once](evidence/garden-optional-loop/README.md) |
| II Garden U2 projectile teaching | KEEP | [Caster-first no shot vs lancer-first actual held/released bolt](evidence/garden-u2-baseline/README.md) |
| I Bellfoundry vault | KEEP | [10/10 actual A/B direct, optional T03, partial retreat, cold re-entry and duplicate-credit controls](evidence/veyr-bellfoundry-stage-d/README.md); 34 vs 37 paid IDs, actual Garden arrival |

Nine regional pilots are implemented, with Stage C's VIII and VI follow-ups already delivered. Since takeover, the two runtime fixes were deliberately narrow: Throne invalid same-bank retreat credit and Gharoth missing living uncredited guards. All game-design locks, camera, core combat, progression/save contracts and ADRs retained. No R06, Part II, new reward tiers, NG+/Hub/rematch/resistance systems, standalone economy or speculative cosmetic work.

## Separate HOLDs — not failed scoped technical gates

- **Human discovery and duration:** an automated native driver is not a first-time player. The 195–285-minute hypothesis and 3–5-hour owner target remain unmeasured. Do not report this target as achieved or extrapolate from accelerated native runs.
- **UX and visual direction:** existing weak Gharoth repair/bypass/command-ledge scene cues, ground/tree quality, Nerissa held-arrow damage-source identification and broader visual concept fit. Scoped native Designer GO does not approve all artwork. The blind simulated User reviewed only real screenshots, not hands-on human input.
- **Hardware/Windows:** Linux cross-export archive and PE integrity PASS; actual Windows 1080p High, RTX A1000/iGPU FPS/frametimes, normal audio listening, physical controller/resize and human acceptance are unverified (native Linux resize tested separately). No new code-art or ImageGen needed for this scoped batch. Broader art polish and BL-011 remain outstanding.
- **Stage E/release**: not approved and not entered. R06 and Part II remain excluded.

## Next owner/playtest packet

Use the existing [PILOT_PLAYTEST.md](PILOT_PLAYTEST.md) and [first-play.csv](first-play.csv). Recruit 3–5 first-time humans and at least one replay on the same pinned main. Do not coach the first pass or reveal the optional outcomes; observe whether players discover the return, see threats, choose routes and recognize rewards/cues. Record active traversal, combat, decisions, retries, voluntary story watching, optional exploration and boss time; separate menus, idle, pause, external interruptions and repeated practice. Preserve per-person raw logs and route choices, not only an aggregate. Test Windows exported build at 1080p High with real hardware diagnostics and physical controller separately; record hardware and exact build SHA, don't use software rendering as GPU evidence. If human data demonstrates insufficient depth or unclear decisions, select a substantive one-chapter expansion or precise usability packet with OC+Advisor; do not arbitrarily slow combat, raise HP, spam foes or extend empty paths. Do not implement new Stage E mechanics before its own approved scope.

The historical repository handoffs are superseded by this ledger and the latest main; preserve actual evidence and branch hygiene. No active runtime implementation is justified after these findings without new evidence.

# W5 final independent QA release receipt — PASS

**Exact tested product/main:** `aef6ff1114feecfa23bbc7cff279a3ea5d87d9a0`  
**Git tree:** `0dc925c856f1df052e3f2bd857498c34e92759f9`  
**Scope baseline:** `674f9bfe22c71cc7f93c878542a9c00c49692e38`  
**Independent QA:** GPT-6.2 Astra Ultra; Linux headless Godot `4.8.stable.official.6b1d9928d`, synthetic isolated user data. Main independently read back at the exact tested commit after completion. No Windows execution, human feel acceptance or hardware FPS claim.

### Canonical gate (final corrected snapshot only)

**338/338 PASS**, process exit **0**, 338 names in manifest, 338 unique live and final rows, every row exit 0, zero script errors, no missing, unexpected or duplicate jobs. Unit runner and all seven W5-prefixed smokes passed. No filtered tests, runner changes, disabled assertions, cache reuse or test substitutions.

- Command: `python3 scripts/run_smokes.py --jobs 2` (original repo runner), fresh import from pristine worktree.
- Started 12:39:19 ICT; completed 13:04:41 ICT, Jan 2 2027. Runner-reported wall 1,501 seconds.
- Validator OK, baseline/product `git diff --check` clean; final tracked source exact. Only deterministic native importer metadata was generated (32 tracked and 15 new .import files), verified, then archived/restored after exit. Never committed.
- Raw canonical log SHA-256: `3d7dd270ed01ad1286ca83a09bd32f37da28f50874aae177d67d09a9c002f63f`.
- Manifest SHA-256: `404bd2fd681c72c26c0b81f11742476ed25ff9c1ca190c856d5314868c7a9461` (same 338 names as original).
- Runner SHA-256: `257c94b87d40f1679e60729a83f42c96f0bda1a4c1a5b3d7307c9d579b2cb05b`.
- Evidence: [raw canonical output](canonical.log), [manifest](manifest.txt), [gate metadata](gate.json), [validator](validator.log), [post-run import isolation](import-cleanup.json), [original seven-point independent lane review](../conformance.md).

### Earlier run remains separate

The first full run on `b8120a7d87b2a66919a729e6b186bce995b23a6b` was **334/338, exit 1**, not a green run. Its [original HOLD report and raw evidence](https://github.com/rua-den/ash-requiem/blob/a7546ce7f7e52ee7baa0798941f5e50c3dc49adb/docs/qa/w5-t9/original-result.md) remain durably preserved. Four failures were investigated; each passed in the second exact full gate:

| First run failure | Verified correction | Final canonical |
|---|---|---|
| `part1_carry_smoke` | [b274df06](https://github.com/rua-den/ash-requiem/commit/b274df069d323c0ed9cb9c3e64e0dc6223ec3293): test-only, real second Continue through earned Progression, unchanged saves during receipt, all five late legs and Finale retained; targeted 91/91. | PASS |
| `causeway_fork_smoke` | [1968f673](https://github.com/rua-den/ash-requiem/commit/1968f673b69cf4ca0e94cc0a100eac8e16543929): test-only, checks same live A2 actors/HP/attempt, gate/credit; explicit Retry before alternative branch, prior route/no-lore checks retained; targeted 216/216. | PASS |
| `garden_book_smoke` | [4110b4b](https://github.com/rua-den/ash-requiem/commit/4110b4bbf77a39cac7d9f3a1ece882afa26d166c): genuine direct retry bug fixed, only synchronous route failure releases grace while held-input latch stays; real no-duplicate rapid retry, 160/160 and 6/6 focused. | PASS |
| `weapon_containment_smoke` | [aef6ff11](https://github.com/rua-den/ash-requiem/commit/aef6ff1114feecfa23bbc7cff279a3ea5d87d9a0): genuine eight-literal guard failures removed by registry/committed Story rules and generic authored gesture resources. Guard unchanged, independent 494-script scan zero violations, 6 runtime mesh fingerprints identical, fresh focused 5/5. | PASS |

### User feedback disposition

1. **Encounter persistence:** real connected-map pursuit in Veyr/Garden/Morthis, no ordinary walk-away reset or duplicate credit, explicit death/retry/transition still teardown. Not a global rewrite of later optional maps.
2. **Veyr enemies:** local guard, shield and heavy demonic-looking authored silhouettes. Varkhan/caster/assassin/other-region behavior preserved. Actual native lane route pairs documented.
3. **Moon:** earned from first durable Varkhan/Seal I; the campaign notification resolves committed unlock and registry identity, not current ownership. No new unlock from replay, Training or practice Lab.
4. **Mastery/updates:** immutable committed receipt in a separate Progression page, real Continue/Back/no-delta/save-failure routes. Existing [native T3b capture run](https://github.com/rua-den/ash-requiem/actions/runs/53249522292) includes actual 576/720/1080 screenshots and reached states.
5. **Skills:** 15 glyphs covering ordinary/Training skills across all five weapons, name/binding/status retained. No diagnostic player hitbox footprints; weapon/hand/contact cues retained. Native before/after hit/whiff traces byte-identical; Hook-specific capture retry [53251004053](https://github.com/rua-den/ash-requiem/actions/runs/53251004053) and containment mesh fingerprints corroborate the final data-driven representation.
6. **Ground visibility:** confirmed optical fixes for Veyr Aqueduct A1Cover and Bellfoundry ForgeCover (colliders unchanged). Prior A4 control retained. The owner's exact unidentified terrain event and other maps **remain unverified**; not all possible ground glitches declared fixed.
7. **Kagari:** actual Campaign/Rematch FLYING contact witnesses hit once for 13.8 HP, lawful avoidance/defense and harmless intro/held states retained. New distinction from pale held arrows to nock/release and clearly active flight; targetless story art unchanged. Native matched [boss cue evidence](https://github.com/rua-den/ash-requiem/actions/runs/53250869361). **Kagari still easy on unguarded rush; T8 KEEP, no experimental pressure tuning merged.** Actual press baseline 23.3s/87.8 HP and the candidate's 117/110 frame cautious gaps missed the ≤96 predeclared target, lost measured Deflect and prolonged cautious fights. [T8 measured KEEP report](https://github.com/rua-den/ash-requiem/blob/ce038045d492b8e9a1a733d1f3d1617358de1136/docs/qa/W5_T8_PRESSURE_KEEP.md).

Native images/measurements refer to their explicit earlier scoped product SHAs. The fresh final canonical and exact independent merge/blob reviews verify the intervening integration; no fabricated final screenshot/FPS run. W5 final regression is green on Linux; human Windows replay/logs, broad terrain attribution and separately approved anti-rush design remain future work.

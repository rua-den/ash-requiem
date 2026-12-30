# Part I handoff · 31 December 2026 ICT

Check origin/main, the [release ledger](CODEX_PART_I_PROGRESS.md) and active worktrees first. This work branch carries pending candidates. Integrate each separately. Do not merge the entire handoff as one release. Preserve any later changes. Continue Stage A under the existing owner delegation. Read AGENTS.md and [the incoming handoff](CODEX_HANDOFF_2026-12-30.md) for references. Code and visuals require independent checks. No owner image viewing is implied.

## Released

IV d1fe12c8, VII c9921cdc (258/258), IV waypoint 14a58835 (258/258), V 931ebccd (259/259) and I 73f9ec53 (260/260) are on main. The first four pilots are IV, VII, V, I. Linux native simulated-input journey passed 15/15 on I a96d972d, from fresh title through final cold launch with eight seals. I QA SHIP, Designer GO and delegated OC + Advisor GO. Minor contact between the short Winch label and Kane at the winch. See [I evidence](evidence/veyr-i/README.md). Human timing and discovery, physical gamepad and Windows execution remain unmeasured.

## Pending at the checkpoint

1. [II packet](GARDEN_II_PILOT_PACKET.md). HOLD bare layout 094ee201. The hostile rim is intentionally invisible. No overlays. Corrective candidate de0dcd33e7518b89a6db3015ef24549b24249421 (tree 1fd01c56ac0da2f1bda2efd514ff5b3c857ec9f7) adds only local D2 objective wording to the placement change. Real first-contact comparison on the ACTIVE field used stock Vesper, no idle time or spawn fallback. Old east 0.5× at tick 340, new east 1× at tick 329, new interior 0.5× at tick 315. Corrective smoke RED then GREEN, all field phases, repeated cycle and retry. Confirm exact independent QA, canonical and delegated visual review before merge. Merge candidate into main, keep I release docs, verify a clean diff outside docs against de0dcd33. Verify main push.
2. [III packet](MORTHIS_III_PILOT_PACKET.md). Dev f1b755ba RED then GREEN. Combined candidate 4c463262d89a2c4a8745917d6ad0b730405793cb incorporates II. Baseline W two summons, direct four summons with two retries, both watched fourteen beats and actually reached IV. Check if both bits of cloth read at ordinary camera distance. Hold or tune locally if indistinct. No changes to camera, core, saves, boss tags, ADRs or enemy overlays. Do not release III before II. Recheck the exact candidate after any fix.
3. Then assess VI, VIII and Throne with Advisor, independent packets and gates. Preserve rescue, order and withdrawal semantics. No R06, Part II or 3–5 hour claim.

## Local recovery

Cloud checkout /workspace/ash-requiem. Use source .agent-work/env for official Godot 4.8. Check Xvfb and display before native captures. Local scratch can disappear between instances. Canonical Linux runs on git archive of an exact SHA with python scripts/validate_project.py and python scripts/run_smokes.py. For native input use the real tests/tools/part1_journey drivers. Scratch adapters ii.py, observe.gd, ux2.gd and iii-real.py capture on the unchanged camera from real earned predecessor saves. Never infer PASS from an unfinished process. Check the number of running agents and engine jobs before scheduling any more. At most two of each. Report in Vietnamese every 30 minutes, commit a handoff at 3% remaining quota if telemetry allows. Hourly limits and elapsed time are separate. Do not duplicate an active OC.

## Delegated review checkpoint · 00:52 ICT

Main 73f9ec53 [push CI passed](https://github.com/rua-den/ash-requiem/actions/runs/52802920477). Exact SHIP and delegated GO on [II](evidence/garden-ii/README.md) and [III](evidence/morthis-iii/README.md) supersede the earlier visual holds. Both remain separate pending releases until their own canonical results pass. II archive .agent-work/ii-de0dcd33 and log ii-full.log. III archive .agent-work/canonical-iii and log iii-full.log. These are scratch paths in the main checkout. If interrupted without a final result, rerun the missing suite. Both earned prior saves and native play traces are summarized in the linked receipts. Preserve each gallery in its respective main release. Next [VI investigation](GHAROTH_VI_PILOT_PACKET.md) requires native baseline first. No VI production edits so far.

## Release delta · 01:09 ICT

II merged and pushed to main at 2b61b8e20d5e788bf4d6b748129923ff658dde71. Canonical Linux 261/261 in 1,926 seconds with Windows export on Linux. Branch sync kept the main copy of the evidence README, which adds the pass line. Five pilots released. III code and test candidate 4c463262 verified byte-identical outside docs on this work branch. Its Linux export succeeded. The serial canonical started around 00:52 ICT on a clean archive, with progress in the running Godot process and final summary in .agent-work/iii-full.log. Confirm 262/262 before merging III, then run the validator, git diff --cached --check and git diff --cached --exit-code 4c463262 -- ':!docs'. Copy the gallery from this work branch when merging the exact candidate. Verify the next push and CI. No production changes for VI.

## Continuation · 01:13 ICT

The [VI packet](GHAROTH_VI_PILOT_PACKET.md) now includes baseline evidence and the approved bounded prototype, with no VI implementation. Native driver in the current checkout is .agent-work/vi-base.py. It uses a play copy of the integrated III archive and the frozen vi_vii_handoff driver. Run with unique output names to avoid existing scratch saves. Repaired orders use play, flank or ledge. East bypass uses checkpoint-branch then skip-road with a shared output prefix. Any later III release receipt on main supersedes this snapshot. If its suite is still running, attach to the live log rather than starting a duplicate. The schedule is fixed in ICT, not derived from measured usage. Do not run two OCs.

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

## Release delta · 01:36 ICT

Main verified on origin at ddb5ce88dab302f16558e213782fc92a0cebf85e after [II push CI passed](https://github.com/rua-den/ash-requiem/actions/runs/52809753491). Six of nine pilot releases. III exact 4c463262d89a2c4a8745917d6ad0b730405793cb passed Linux canonical 262/262 in 1,902 s and Windows export on Linux. [Delegated review](evidence/morthis-iii/README.md) and independent QA passed. No recorded personal owner viewing. On the merge a further fresh-profile 15/15 journey ended in FINAL_VERIFIED, eight seals at cold title. Scratch receipt in .agent-work/part1-frozen/run-qtva30xj/receipt.json, log journey-iii.log. Check III push CI before next release.

VI developer on detached .agent-work/gharoth from efc35598 confirmed focused RED. Wait for the actual commit, then qualify it independently. Native control vi-neg uses vi-check.py with checkpoint-road resume-meadow retry-boss ledge and unchanged prior bytes. Driver uses a separate export of the runtime, never the canonical test checkout. VIII [interrupted rescue packet](AZRAKAR_VIII_PILOT_PACKET.md) approved on native evidence. No VIII production change yet. Work branch carries planning material, so release individual candidates with their own evidence only. Continue VI then VIII then Throne. No R06, human duration or broad art approval inferred.

## VI candidate checkpoint · 01:37 ICT

The work branch now includes be56ef3385476dbd163347ca7f31acfcc2e76246. This exact revision has all III runtime and tests through 4c463262 and differs from ddb5ce88 outside docs by just the four VI lease files. Merge it into main only after GO and canonical. Do not merge the whole continuity branch. Dev RED then GREEN 1/1. Candidate QA, visual, canonical and export remain pending. OC launched .agent-work/vi-suite.sh (serial, vi-full.log) and vi-native.sh (native-vi, vi-new and vi-altnew cases, vi-export.log) on separate archives. If resuming, check processes before starting anything. Preserve at most two Godot processes. [III push CI](https://github.com/rua-den/ash-requiem/actions/runs/52814484962) started.

## Release delta · 05:26 ICT

Seven of nine pilots now released. GitHub main verified at 72226ee48b718129c6fbddfd1ee4c965012d9baf. [III push CI passed](https://github.com/rua-den/ash-requiem/actions/runs/52814484962). [VI receipts](evidence/gharoth-vi/README.md) include the focused rerun, exact independent QA and delegated visual GO. Owner personal viewing unrecorded. Original serial suite was interrupted by environment shutdown. Clean exact rerun with two workers passed 263/263 in 917 s. The Windows export ran on Linux. [VI push CI](https://github.com/rua-den/ash-requiem/actions/runs/52852641406) pending.

VIII Dev in .agent-work/azrakar from 7e54670f (main plus approved VIII packet and baseline). Save focused logs, require independent QA and native recheck on exact code, canonical, Windows export and delegated GO. Driver .agent-work/viii-check.py takes an imported candidate archive and unique output prefix, optional guide. Xvfb display :90 per .agent-work/env. OC parallel investigation .agent-work/throne-audit.py follows the two actual road choices from VI through VII and VIII to the order. No Throne product change approved. Inspect both sides before deciding. Respect footage and timing limits. No new clock-based quota inference.

## VIII and Throne · 05:33 ICT

Exact VIII cb97feb164600d7d3349b629a481e3b19edf706f is preserved here with main 72226ee4. Focused RED 20 failures then GREEN 106 checks. Check independent QA, actual native replay, delegated visual review, export and canonical before merging the exact VIII commit alone. Control runs viii-pre and viii-uxpre. New runs viii-new and viii-guide. Resumption helpers under .agent-work are viii-native.sh, viii-proof.py and viii-suite.sh. Verify logs and avoid duplicate jobs. Use only fresh archives for canonical.

[Throne packet](THRONE_PILOT_PACKET.md) approved after observing both road reports and actual withdrawal in the native VI release. Preserve the objective while withholding its key prefix until ready. Driver throne-audit.py with arguments imported-project, unique prefix ending in -west, 1280x720 and ledge. Repeat for -east, 1920x1080 and skip-road. The archived VI inputs are vi-new-ledge and vi-new-skip-road. Re-earn VII and VIII on the new candidate. Baseline uses the VI runtime. No finale implementation before VIII release.

## Release delta · 05:55 ICT

Main 9818bb55b3463529e343d8dbb9f4508590a7a73e verified on origin. Eight of nine pilots released. [VI push CI passed](https://github.com/rua-den/ash-requiem/actions/runs/52852641406), and its cold full journey passed 15/15 with FINAL_VERIFIED in .agent-work/part1-frozen/run-v21iz078. [VIII evidence](evidence/azrakar-viii/README.md) records 106/106 focused, exact QA SHIP, delegated GO, 264/264 canonical and Linux Windows export. Check push CI before next release.

Throne Dev in detached .agent-work/throne starts from b18efc1c. OC uses .agent-work/throne-check.py for the latest control and candidate, including a private failed-write retry on a fresh copy of the earned cold crown. Controls th0-west 1280x720 ledge and th0-east 1920x1080 skip-road on native-viii archive. Repeat on exact integrated candidate. Require separate review, canonical, build and final journey. Only then close the nine scoped pilots. Human duration and wider production holds remain independent.

## Last pilot candidate · 05:59 ICT

Throne exact ccbf0aa46f532a47761cf2e08fca97c12c4ff786, Linux focused smoke RED 7/31 failures, GREEN 31/31. Native controls th0-{west,east} and candidates th1-{west,east} with a separate -retry directory for failed storage. Both use freshly earned VII and VIII after the two VI road saves. The test worktree uses isolated predecessor and crown fixtures. Do not confuse it with the native runs. Scripts under .agent-work include throne-native.sh, throne-check.py and throne-suite.sh. Confirm QA, Designer, OC and Advisor and exact canonical plus export before merge. Final cold journey and main push CI are separate checks. The fixed resume schedule was already paused when inspected at 05:55 ICT. Quota telemetry unavailable.

## Nine scoped pilots delivered · 06:27 ICT

Origin main a07cd92230b0673ccbdd12a1e852f03b8cbf4355 verified. [VIII push CI passed](https://github.com/rua-den/ash-requiem/actions/runs/52857083127). [Throne evidence](evidence/throne/README.md) records exact ccbf0aa46f532a47761cf2e08fca97c12c4ff786, QA SHIP, delegated GO and canonical Linux 265/265. The merger preserved all files outside docs byte for byte. Separate [main cold journey receipt](evidence/throne/main-journey.json) reached FINAL_VERIFIED. Each of its 15 engine logs matched the pinned digest and required markers. Eight owners, separate order and withdrawal, five plates, silent apples, completed cold title. The Windows export was created on Linux from the reviewed candidate and its ZIP integrity verified. Windows execution has no claim.

All nine pilots in the [ledger](CODEX_PART_I_PROGRESS.md) have landed. The scope of the delegated decisions is chapter-local and does not imply personal image viewing by the owner. Do not restart these pilots or merge this branch wholesale. It contains handoff records. Stage A human acceptance is separate. Use the [observation sheet](PILOT_PLAYTEST.md) and fresh anonymous logs for first-time players, with replay tracked separately. No 3–5h result. No broader visual, audio, performance or device acceptance. R06 and Part II remain deferred. Keep the resume schedule paused after completing this assignment.

[Final main push CI passed](https://github.com/rua-den/ash-requiem/actions/runs/52861435138) on a07cd92230b0673ccbdd12a1e852f03b8cbf4355. Verified 06:47 ICT. All assigned pilot gates are closed.

## Stage C continuation · 09:53 ICT

The owner requested continuation after the first nine pilots. [Review and resource audit](STAGE_C_CAMPAIGN_REVIEW.md) covers the main a07cd922 run and [VIII first-pair packet](AZRAKAR_PILLARS_PACKET.md) authorizes one isolated trial with OC and Advisor. Exact candidate 04fd1b444716822bbfa156919d0443949a9060fd is now reachable here. The release base remains main. Do not merge this whole work branch into main. Focused RED 3 direct failures, GREEN 75/75. Native and independent gates pending. OC helper scripts in .agent-work include fossil.py, cross-native.sh, cross-proof.py and cross-suite.sh. Current X11 display is :91. Do not overlap more than two Godot jobs.

VI investigation after VIII compares first command and first wheel from both roads. Control scripts road.py and marks.py use real guard play, an earned station and physical arrows. Test a single west command mark position only if it buys an observable difference in feeder order or civilian commitment. The earlier 9/9 status concerns the first pilot batch. Timing, R06, core, broader systems and other owner holds remain unchanged.

## Stage C checkpoint · 10:34 ICT

VIII 04fd1b44 passed independent QA, Designer and delegated OC + Advisor visual review, Linux 266/266 on a complete restart, fresh journey 15/15 and Windows export. Pushed main 77528e2705e3efe4718b0740692fcb99d03ab26e. See [paired evidence](evidence/azrakar-pillars/README.md). No owner viewing implied. Next trial is VI, moving only COMMAND_LEDGE in a detached road-lane after RED. No other chapter or lock changes approved. OC scripts in .agent-work are road-native.sh, road-more.sh, road-proof.py and road-suite.sh. Display :92 in .agent-work/env. Recheck running jobs and actual branch status on resume.

## Stage C checkpoint · 10:45 ICT

Keep d730a306 on HOLD. A single press on approach could miss. [VI packet](GHAROTH_ROAD_PACKET.md) now includes the delegated correction. Candidate cf04d07100cce72dfb05cbb63b0302dee576989e passed the stronger 42/42 and prior 2/2. Release gates still pending. Linux scripts road-final.sh and road-journey.sh each take one Godot slot. Use road-proof.py with the revision and 2. Then run road-suite.sh with two free slots. Require no lost routes, exact independent QA, visual GO, OC and Advisor review, journey, export, canonical before release.

## Stage C · Released pair, 31 December 2026

Continue from main 5454f59c370e737b1b397de4c2243445a22282fd. The earlier pending notes above are historical. Both releases are on origin/main. No implementation worktree remains. Keep this work branch for continuity. Do not merge it wholesale.

- VIII 77528e27 from 04fd1b44. Linux canonical 266/266 and [CI success](https://github.com/rua-den/ash-requiem/actions/runs/52894765534). A diagonal after the lift avoids the direct 8 HP hit without waiting.
- VI 5454f59c from cf04d071. The first trial d730a306 remains rejected. One press on the corrected marks now lands before wheel release in live and cold west play. East rescue still finishes at tick 167. The return to the flank takes longer. [Native frames and cuts](evidence/gharoth-road/README.md). Linux canonical 267/267, focused 42/42, prior 2/2, exact [15-step journey after merge](evidence/gharoth-road/main-journey.json) through Throne including final cold launch. The tested candidate and release agree on all non-document files.
- Independent QA SHIP, Designer GO and delegated OC + Advisor GO for both. No claim of owner image viewing. The cf04d071 ZIP was exported on Linux and checked for archive integrity. SHA-256 a17e8f60c9edf8e0ec645b66808b3da7c5e0e3517d54a68ca3a85969d013fd0f. No Windows execution, human first-play timing or physical pad acceptance.

[Release ledger](CODEX_PART_I_PROGRESS.md) · [Campaign review](STAGE_C_CAMPAIGN_REVIEW.md) · [Observation sheet](PILOT_PLAYTEST.md). Nine pilots and the two scoped follow-ups are released. Duration and broader acceptance remain open. Keep the timing and discovery evidence separate from bot measurements. Do not expand R06, Part II, progression or save contracts.

[VI push CI](https://github.com/rua-den/ash-requiem/actions/runs/52899608057) completed successfully on main 5454f59c.

## Stage D · Tower trial

The owner delegated selection of the next Part I increment to OC and Advisor. [Nerissa tower packet](NERISSA_TOWER_PACKET.md) proposes converting a practiced sidestep into one immediate return. Candidate 5cd54de31224c3c9a056665bd194bd0fb38036ce from main 5454f59c. RED failed only west contact, GREEN 29/29 and 5/5 focused. Independent code QA SHIP. Native work uses .agent-work/d-pairs.sh, d-final.py, d-proof.py, d-verify.sh and d-suite.sh. The first capture launched during import and a redundant lane render were excluded. Keep only two Godot jobs and check actual active processes before starting. Visual, journey and canonical gates remain pending at this checkpoint. The User agent is a screenshot-based simulation. Do not place it in the blank human session log.

## Stage D · Nerissa tower released · 12:31 ICT

Start from main e6f4de9ede9c0cd127d524c77b72a71df98817e1 or newer. First Stage D increment released. The previous pending entry is historical. [Ledger](CODEX_PART_I_PROGRESS.md) · [Gallery and traces](evidence/nerissa-tower/README.md) · [15-step post-merge journey](evidence/nerissa-tower/main-journey.json).

- 5cd54de3 and the merge agree outside documentation. Independent QA SHIP, Designer GO, delegated OC and Advisor GO. No personal owner viewing. RED isolated a west miss, GREEN 29/29, focused 5/5, canonical 268/268 on Linux, FINAL_VERIFIED on both revisions.
- Only the archer anchor changed. The west step can buy an immediate 12-damage return. The east step keeps separation. The original line still costs 9 HP. Pressing later on the old build could already land both attacks. The native read supports a specific spacing choice.
- Separate User agent viewed actual frame sequences, picked actions and read outcomes. A separate simulated controller approximated the choices. It was difficult to identify the damage source in stills. Preserve the blank human log. No first-play duration, Windows execution, physical controller, performance or owner taste acceptance. Keep R06, Part II, shared systems, saves, ADRs and locked decisions untouched.
- Process correction for future sessions. During candidate preparation an optional Dev render overlapped the control and an import for about six seconds. OC stopped the extra render. Its output and the earlier launch during import were excluded. Confirm actual running jobs and release each slot before starting more. The clean canonical used two jobs.
- Linux-exported Win64 ZIP 5cd54de3 integrity checked. SHA-256 11269600dccc18b0c24065b7ce90385c157539fdac57e0c06c1a984b81851e0b. No detached implementation worktree remains.

[Stage D Nerissa push CI](https://github.com/rua-den/ash-requiem/actions/runs/52908670062) succeeded on main e6f4de9e.

## Stage D · Water response trial

OC and Advisor chose [a response to confirmed echo damage](NERISSA_WAKE_PACKET.md) after the tower review. Candidate 33a4a653f3128218fb67d2d4830806593cde37f5 from e6f4de9e. RED missing hit response, GREEN 3/3 focused. Await blind sample, native review, QA, journey and canonical before release. Use the two-slot locked wrapper by sourcing .agent-work/env. OC scripts wake-build.sh, wake-native.sh, wake-extras.sh, wake-proof.py, blind-wake.py, wake-suite.sh. Do not merge the entire handoff branch.

## Stage D · Wake retest

Hold 33a4a653 and 705479bf. The [updated trial](NERISSA_WAKE_PACKET.md) records lifecycle and misleading hazard findings. Candidate 622ceba3a3876b015a0a5b17f766395c2dbb2ca0 passed the four focused checks. Await new native, reader, QA, journey and suite verdicts. OC scripts wake-end.sh, wake-extras.sh, wake-proof.py and wake-suite.sh. Both active slots are locked via .agent-work/env. Base e6f4de9e remains released.

## Baseline pushed · 31 December 2026, 15:52 ICT

Resume from main 814f941d9a234f875ea30cfa7707db95f9183d78 or newer. [Release ledger](CODEX_PART_I_PROGRESS.md) and [native evidence](evidence/nerissa-wake/README.md). Candidate 622ceba3 supersedes previous holds and matches all non-document files on main. Independent QA SHIP and delegated baseline visual GO. Linux 269/269, 15/15 journey and 9/9 matched pairs on the candidate. Check GitHub push CI on resume. No further milestone started given the reported 6% weekly balance. Human play and arrow readability remain open. Win64 ZIP SHA-256 5b20f80c03cf4dc22ac390159bc739c0911c56874d45895344678d3fecbb799a.

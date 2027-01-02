# ASH REQUIEM — Handoff to Codex Cloud (2027-01-02, 10:05 ICT)

This is the current handoff and supersedes the "next/open" section of [the overnight final handoff](HANDOFF_2027-01-02_FINAL.md). The owner is moving to Codex Cloud. All approved implementation lanes are closed and published; do not restart already completed work.

## 1. Start from the right baseline

- **Product baseline:** remote main at `31591d2725526860c23b33d06fd9fe375ae98cbc`, tree `47d607b365385477404ceab3b013114e345d4789` immediately before this documentation-only handoff. [Commit](https://github.com/rua-den/ash-requiem/commit/31591d2725526860c23b33d06fd9fe375ae98cbc). Fetch latest origin/main; the handoff itself is docs-only. Fresh checkout/worktree recommended; never reset an owner's dirty worktree or resurrect the old R2 local SHA history.
- **CI:** RC `fd835d47` [#295 green](https://github.com/rua-den/ash-requiem/actions/runs/53171008282); overnight main `54964f4` [#299 green](https://github.com/rua-den/ash-requiem/actions/runs/53196580857). Latest product [CI #301](https://github.com/rua-den/ash-requiem/actions/runs/53238495831) was in progress at this handoff; no claim of full CI completion for the latest SHA. Do not block on a blind rerun: local/scoped and native evidence below are independently verified.
- **Capture-only baseline:** keep [qa/ash-ui-capture-20270102](https://github.com/rua-den/ash-requiem/tree/qa/ash-ui-capture-20270102) at `78ec8cf4441551189eb13c51c28559471c29fa1d`. **Do not merge this experimental workflow branch into main.** The product fixes already are on main. The temporary workflow pins specific product revisions and inserts capture observers into a disposable checkout.

## 2. Completed product work

| Scope | Status and evidence |
| --- | --- |
| Part I closed-beta RC W0–W4 | 307/307 canonical local, 0 script errors, independent QA SHIP; fresh beta/dev Windows cross-export + ZIP verification. RC is frozen separately, not latest main. [RC report](qa/PART_I_CLOSE_BETA_RC_REPORT.md) |
| Combat R2 | Five original alternate skills (all five weapons), 15 available prototype skills, two equipped per weapon. Training-only, unscored/RAM-only, no persistent loadout/power progression or Story/Lab/Armory changes. Corrected accepted-swap skill intent + Twin Heavy VFX. Full 324/324 on corrected R2 source `8d609f5e`; independent QA SHIP. [R2 report](qa/COMBAT_DEPTH_R2_PROTOTYPE_REPORT.md) |
| UI/telemetry and R3 | Skill Tree selected detail, cost/requirements and focus, HUD contrast/device prompts, Results readability, actual skill and denial log; evidence-only progression/encounter/boss audit. KEEP existing positions/economy/boss tuning, no unjustified buffs; separate measurement fixes. [UI](qa/POST_R2_UI_TELEMETRY_REPORT.md) · [R3](qa/COMBAT_DEPTH_R3_EVIDENCE.md) |
| Training discovery | CURRENT A/B + AVAILABLE REPLACEMENT with descriptions from actual authored resources, no new input/equip/save changes. Independent exact integrated 4/4. [Report](qa/R2_TRAINING_SKILL_DISCOVERY_REPORT.md) |
| Morning Linux visual self-review #1 | `05af27a085416a92750fd902cef3d4797b58db06`: Skill Tree unowned nodes no longer advertise misleading positive refund; owned Open Hand retains +7 (70%). 2 files, no purchase/economy/save change. RED 3/29 -> GREEN 29/29; Dev 11/11 scoped; independent QA 1412/1412 UI + 139/139 economy, SHIP. Native before/after at 576p/720p/1080p. |
| Morning Linux visual self-review #2 | `31591d2`: Lab full controls strip compacts after first accepted positive damage to one of the five Lab targets to "Esc / Pad Start → 3-Wave Challenge"; whiff or player damage does not trigger. Existing 15s timer never extended, full F1/H guide and Pad Start remain. Diagnostic internal attack ID deliberately retained in dev/Lab state (campaign already hides it). RED 2/76 -> GREEN 76/76 + related 7/7, independent real-input witness of hit/whiff/timer/guide, SHIP. Native 1280×720 before-hit and post-hit frames, exact 240/240 before/after gameplay tick/event parity (6 hits, 3 actions, position/HP/camera). No input, combat, save, economy, telemetry or other mode change. |

## 3. Native capture baseline and atlas

Real Godot 4.8 Linux X11 + Xvfb + Mesa llvmpipe/OpenGL Compatibility on hosted Ubuntu, with a clean synthetic QA profile, actual authored scenes/input paths, exact product SHA and verified PNG dimensions. Compatibility is suitable for menu/hierarchy and local UX review; it is **not** intended-renderer VFX acceptance, physical GPU performance or Windows boot. Dot's own cloud X11 socket was denied, so the isolated GitHub Linux runner was used successfully.

| Product SHA | Native capture run / artifact | What it proves |
| --- | --- | --- |
| 54964f4 | [#2 PASS](https://github.com/rua-den/ash-requiem/actions/runs/53235441269), [artifact 18439998985](https://github.com/rua-den/ash-requiem/actions/runs/53235441269/artifacts/18439998985) | Four native 720p frames: gated/available Skill Tree, Training original/alternate. |
| 05af27a | [#3 PASS](https://github.com/rua-den/ash-requiem/actions/runs/53236365436), [artifact 18441001164](https://github.com/rua-den/ash-requiem/actions/runs/53236365436/artifacts/18441001164) | After refund fix, three Skill Tree states, 576p/1080p resizing, Training, actual Lab combat HUD. |
| 31591d2 | [#4 PASS](https://github.com/rua-den/ash-requiem/actions/runs/53237696041), [artifact 18441836019](https://github.com/rua-den/ash-requiem/actions/runs/53237696041/artifacts/18441836019) | Real pre-hit, tick114 and tick232 HUD frames; 240-tick parity. |

The three artifact archives expire 2027-01-09 UTC. SHA-256 respectively `923ebbf56c6a669ab94e7388afa9a58469dd57a7424eff4fb26896be40dfb355`, `ce2006ee3f78eb3de9b194fa194676d685afe6ec967952688c87c44e37a3b202`, `97b56bf1ad97f714c663dd687debd049ae66403e73a5aa934f40633b4c705b5f`. A single portable HTML atlas v2 (51 frames: 37 historical + 14 source-labeled live Linux captures, including before/after) has already been delivered privately to the owner via Dot/Library; it is not a repo artifact or an editable Figma design. Figma draft remained unpopulated because of quota/WebGL restrictions. Actual screenshots of the whole **current** campaign have not yet been captured; historical frames are labeled as such.

If the next Codex task needs recurring UI captures, **extract and standardize** the workflow rather than merge the temporary branch. Prefer a separate manually dispatched QA workflow taking an explicit revision and bounded scene list, with isolated profile, actual frame-post-draw PNGs, actual dimensions, renderer/product SHA, synthetic input/fixture label and receipt hashes. Preserve the existing narrow guard for Godot-generated .import defaults (restore only allowed metadata and verify tracked product diff empty). Keep capture observers out of production, output evidence under ignored .agent-work. A full smoke run per visual iteration is unnecessary for UI-only changes under AGENTS.md. Use one/two Godot processes, review actual images before calling it done, and compare small/large/resized screens. Avoid a long video capture or calling software render wall-time hardware FPS.

## 4. Builds and open acceptance

- Owner W5 campaign: frozen RC source `dcaed712d20d1fc1148a3e3596a08b7ae7f73539`; remote reference `fd835d47`. Correct beta ZIP SHA-256 `6f461d55378c25ac40caa7b428e41ff4be40b4529efd52a72d2da7eefb8e302f` (262,900,447 B). Earlier broken 0.9.0 ZIP is not eligible.
- R2 separate Training experiment: `R2-prototype-8d609f5e-win64.zip`, exact corrected R2 source; predates later HUD/telemetry/Training detail and morning UI fixes. Do not treat it as latest main or W5 RC. No new final ZIP commissioned; use latest source for current UI.
- Windows native launch, physical gamepad, **hardware FPS** and human W5/campaign acceptance remain unverified. Linux UI and local QA gates are real PASS, not human play. The owner explicitly retained W5.
- D4 persistent sidegrade system, save migration, additional economy/boss tuning, expanded encounters are not yet approved for implementation; use W5/prototype evidence before deciding. Design inspirations: Devil May Cry, Onimusha 3, Bastion (inherit principles, not copying).

## 5. Codex Cloud handoff instructions

Read [AGENTS.md](../AGENTS.md), charter/contract and relevant QA handoff. The initiating host now changes from Dot to **Codex**: use the Codex team column in AGENTS.md, verify actual model/effort/capacity before dispatch, do not pretend unsupported models worked, do not spawn a second OC, and do not carry Dot model assignments over. Dot last lane was actual Dev/UI GPT-6.2 Astra Max and independent QA GPT-6.2 Astra Ultra; no active team work remains.

The owner wants autonomous local coding/test, visual self-check, focused regression tests, separate independent QA, and tested main integration as explicitly authorized in the current session. Follow the owner and AGENTS.md on push permissions in the new session. Report in Vietnamese with exact verified model/effort:
```
[<actual model + effort> - Report]
[<actual model + effort> - Code/Test/Orchestrator]
[Next (who - Model?):]
[Need (who - Model?):]
```
Immediate action: load latest main and this handoff. If requested, build the reusable capture baseline as a separate bounded sprint (not a merge of the experimental branch). Otherwise await/assist W5 feedback, then use it to prioritize next combat and UX changes. No known blocking bug from this morning's UI scope; do not reopen it without evidence.

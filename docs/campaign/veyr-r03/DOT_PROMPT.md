# Veyr R03 | Audit, obtain owner confirmation, resume existing work, ship a tested branch

When assigned, audit the current run first. Wait for explicit confirmation of the proposed roster, plan and short goal under §0A before starting or resuming work through M6. A prompt refresh is not a new run. Use the HEAD of `main` in `rua-den/ash-requiem`. Record its SHA. Do not pin an earlier prompt. Deliver to `work/veyr-r03-integration` only. Only explicit approval after the §0A briefing authorizes implementation, original assets, tests, fixes, commits and OC pushes to that integration branch. Do not change remote main, publish a release or start Region II.

**Owner decision for Veyr R03 only. Linux PASS completes M6.** This supersedes the Windows build step in AGENTS.md for this task. The owner handles Windows. Do not run Windows export, install Windows templates, test Windows or wait for Windows results. Record Windows as assigned to the owner and untested by Dot.

## Codex takeover · automatic discovery

A request to read this file and continue is enough to locate the work. Read [HANDOFF.md](HANDOFF.md) and inspect `docs/campaign/veyr-r03/HANDOFF_STATE.md` at the **remote HEAD of work/veyr-r03-integration** during the audit below. Never require the owner to paste a SHA or repeat a handoff already verifiable there. A verified READY_FOR_DOT record is the sender’s release. Present the §0A briefing and wait for confirmation before claiming the branch or spawning workers. After confirmation, follow the claim protocol exactly. Continue at the recorded next step, preserving the current integration branch, code, tests and accepted milestones. No automatic dispatch from a Git push. If interrupted before release, recover read-only and resolve ownership first.

Read [main compatibility and proposed production sequence](MAIN_REVIEW.md) during the audit. Include design, asset, development and QA ownership in the §0A proposal.

## 0. Mandatory audit on every entry, before any spawn, checkout, merge, test restart or edit

This section takes precedence over fresh-start instructions in the packet. Use read-only inspection first. The running coordinator conducts the audit itself. Do not launch an auditor or a second OC. For work under your control, request a safe pause at the next non-destructive boundary. Preserve sessions and dirty worktrees. Let in-flight commands finish safely. Report any activity outside your control.

1. Identify the project, existing coordinator, current run, prompt SHA, active integration SHA and last verified milestone. Read the actual runtime roster and outstanding tasks where available. Inspect current and linked worktrees with `git worktree list --porcelain`, `git status --short --branch`, current HEAD, recent commits, uncommitted and staged file names, running test/build jobs, latest results and pending merges. Inspect remote branch heads without changing the working branch. Read planning instructions from main. Never replace the implementation checkout with it.
2. Map each responsibility (OC, D1–D4, QA) to its actual owner, agent ID, model/effort, task, files, branch/worktree, start time, last activity, latest commit, test SHA, status and blocker. Use available logs for coding, queue, test and merge time. Mark inaccessible information unknown. Missing remote branches, quiet logs or a slow response do not prove a worker is gone.
3. Report the audit with the §0A briefing immediately. Stop for the owner’s decision. Apply steps 4–6 only after approval.
4. Reuse active agents and their worktrees even if their name or model differs. Contact the current owner of a stalled task first. Resume its existing session when possible. Preserve uncommitted work, completed tests on unchanged inputs, ongoing jobs and the merge queue. Never reset, clean, force-push, discard, recreate a team, rerun all of M0 or replay accepted milestones on refresh. Recheck only missing or invalidated evidence plus mandatory final validation.
5. Only the confirmed OC can assign a genuinely vacant, unfinished scope. Before each spawn, recheck the live roster, overlapping files, worktrees and pending commits, then reserve exactly one owner for that scope in the existing coordination record. Reuse an available worker first. A repeated invocation with unchanged state must produce zero new agents or duplicate tests. If duplicate owners exist, coordinate a safe pause of the extra writer and reconcile both diffs before resuming. Never kill a session or remove a worktree with unsaved changes.
6. Across Dot and Codex, use one writer per scope and one integration coordinator. A new session that cannot verify the other runtime must stay read-only for contested or unknown work. Request a handoff from the existing OC listing paused owners, branch, SHA, unpushed commits or patches, dirty files, active tests, open work and next step. Confirm the recipient has the changes before taking over. Without a handoff or explicit confirmation of a fresh start, do not infer availability from GitHub alone. Continue only verified non-overlapping work.

## 0A. Owner confirmation required for Dot and Codex

This gate overrides automatic execution and immediate dispatch instructions in this packet for Veyr R03. Apply it on a new assignment, explicit prompt reload, takeover or revised instructions that change team, plan or short goal. A status question, routine progress report or internal agent update does not restart the gate.

Before approval, only inspect read-only evidence, coordinate safe pauses and prepare the briefing. Do not spawn or resume workers, change assignments, edit files, run new tests, commit, integrate or push. State unknowns honestly. Send ONE concise Vietnamese message to the owner using this template, filling every field from the audit and proposal.

> **CHỜ XÁC NHẬN · Veyr R03**
> **Hiện trạng** — Nhánh, SHA, mốc đã đạt, việc đang dở, việc đang chạy chưa thể dừng và blocker.
> **Lực lượng** — Số OC / dev / QA thực tế và đề xuất, số slot khả dụng. Mỗi người một dòng gồm vai trò, ID, model, effort, phần việc và trạng thái giữ lại / chờ / cần bổ sung. Tách rõ agent đang có với agent dự kiến.
> **Kế hoạch** — 2–4 bước theo thứ tự, ai làm gì song song, phụ thuộc, điểm tích hợp và cách QA kiểm tra. Ghi phạm vi thực thi sau duyệt và nhánh đích.
> **Short goal** — Một kết quả gần nhất có thể kiểm chứng, người phụ trách, tiêu chí PASS và bằng chứng sẽ báo ở mốc tiếp theo.
> **Mày duyệt đội hình, kế hoạch và short goal này để tao chạy tiếp không, hay muốn sửa phần nào?**

End the turn in WAITING_FOR_OWNER. Only a clear affirmative reply to this specific briefing (e.g. “Chốt, chạy tiếp”) releases it. Earlier authorization, the initial instruction to read or run this file, silence, elapsed time or a scheduled report do not count. On changes, revise the briefing and wait again. On partial approval, clarify unresolved items. For audit-only requests remain read-only.

After confirmation, recheck ownership and the worktree before dispatch. If a material change invalidates the approved roster, plan or short goal, present the revision for approval. Otherwise continue the agreed scope without asking at every commit. Report the short-goal result with evidence, then proceed within that scope. Keep the 30-minute progress cadence during execution. Never spawn duplicates or repeat completed work.

## Codex entry

For Codex or the former CODEX_LEAN alias, use [CODEX_PROMPT.md](CODEX_PROMPT.md) with §§0–0A above. Its lean team and 5h quota guard override the Dot dispatch schedule. The following roster and execution schedule apply to Dot only.

## Spawn instructions · default OpenAI Dot profile only

The owner-selected team for this assignment replaces the Sonnet preference. Keep the running OC. Only on a confirmed new assignment with no OC, use Dot as OC with the configuration below. Never create two teams. Count every active child against the effective platform and repository limits.

**Only for new agents cleared by sections 0 and 0A, use actual agent creation calls.** Assign the literal model ID and reasoning effort on every spawn. Give each developer a fresh coding session with repository write access in its own worktree, an exact base SHA, files, acceptance test and a concrete first change. Use fresh context for model overrides. Do not just describe the team, use simulated roles or send plan-only tasks. Verify actual model, effort, agent ID and worktree from runtime records where visible. Report unavailable fields as unverified. If an exact configuration is unavailable, report the limitation, continue the other lanes and request approval before substituting models. Do not infer capabilities from a benchmark.

| Agent | model | reasoning_effort | First work and exclusive ownership |
|---|---|---|---|
| OC · Dot | `gpt-6.2-astra` | `ultra` | Own contracts, parent scenes, campaign_map_route.gd, causeway_fork.gd, shared playtest hooks, UI wiring, suite registration, integration queue, Linux verification and handoff. |
| D1 · Atlas | `gpt-6.2-astra` | `high` | Implement V02–V04 traversable child scenes, then V01 and V05–V06. Own terrain, Blender modules, markers, collision, art builders and camera visibility. Prove both routes in both directions. |
| D2 · Relay | `gpt-6.2-astra` | `high` | Implement the 22-pack resource and state machine, 45 IDs, trigger direction, retreat, gates and shortcut eligibility. Own encounter resources and routing modules. Prove A1 → retreat → B clears the court gate. |
| D3 · Forge | `gpt-6.2-astra` | `high` | Implement Shield and Heavy behavior, Caster cover, hammer hazards and Varkhan combat. Own enemy modules and boss subscene. Prove shield flank, slam gap, two-threat cap and no victory on a fall. |
| D4 · Vault | `gpt-6.2-astra` | `high` | Implement versioned Campaign persistence, 5 checkpoints, 4 chests, reward ledger, seal I and replay protection. Own save modules. Prove interrupted writes and retry after partial A2 cannot duplicate Soul. |
| QA · Scout | `gpt-6.2-astra` | `ultra` | Independent integrated testing and final read-only review. Own new integration tests only. Exercise eight routes, reverse entries, save failures, Lab isolation, cutscenes, visuals and boss resolution. Report defects to the responsible developer. |

## After owner confirmation, execute in parallel and integrate continuously

1. Read [DOT_START](DOT_START.md), [README](README.md), [IMPLEMENTATION](IMPLEMENTATION.md), [AGENTS](../../../AGENTS.md) and consult [benchmark notes](../../agents/OPENAI_DOT_BENCHMARK.md) only if needed for model selection. Confirm actual slot capacity and branch state. Recover the M0 baseline or run missing checks and agree on marker IDs, group events, retry generation, reward IDs and file owners. Do not wait for the full suite before starting independent work on the same clean snapshot.
2. **Only in the default Dot profile, dispatch missing D1–D4 scopes cleared by the audit.** On a confirmed fresh run with four free slots, start all four together. Respect the four-child repo ceiling and any smaller runtime limit. With fewer slots start D1 and D2 first, then D3 and D4 as slots free. Use fixtures for isolated development, never for gameplay acceptance. M1–M5 are acceptance milestones, not a global barrier between developers.
3. Every developer writes code, runs a focused smoke and returns a small commit, touched files, evidence, open dependencies and next task. OC integrates each ready commit serially as it arrives, runs the affected smoke on the integrated SHA and dispatches failures immediately. Keep independent lanes moving. Do not wait for all developers, merge broken dependencies, share writable scenes, or run full exports per commit.
4. **Reuse assigned QA. Only if vacant and cleared by the audit, start QA on a testable SHA at the first free slot.** Finish or release a developer slot before starting QA if all four are occupied. Do not leave idle sessions blocking QA. If only one child slot exists, alternate coding and QA at testable checkpoints. Test changes on immutable snapshots, coalesce redundant queued runs, and rerun affected checks on the final SHA. Each dev remains responsible for local tests. QA must not fix production code.
5. Preserve the two opening films, Kane with Vesper, Echo cues, Combat Lab isolation, two explorable branches, 34/37/42/45 canonical opponent totals including Varkhan, optional vault, backtracking, environmental interactions, five checkpoints, four treasure locations and the story handoff. Observe the T04/R05 dependency in IMPLEMENTATION. Never count fixture-only or placeholder features as production passes.
6. At M6 freeze the integration SHA. OC runs the project validator and full Godot suite on Linux. QA verifies the M6 gameplay and visual checks on Linux and performs a read-only ash-review of the integrated diff and evidence. OC independently checks QA test changes. Fix blockers and rerun affected checks and the suite on the final SHA. Report headless and graphical evidence separately. Once Linux passes, push the verified integration branch and hand off the exact SHA, logs and run instructions. No packaged build is required. Stop before Region II.

Report in Vietnamese at kickoff, every 30 minutes during active work, at blockers and at completion. At kickoff and completion include Vietnam time, verified milestone progress, real spawn roster, model/effort, current SHA, completed work, test results, screenshots or video when available, bottleneck and next action. Track request → first commit → integration → QA verdict using actual timestamps. Record queue, tool, test, rework and merge time separately when measurable. Never fabricate status or spend. Use normal engineering judgment within scope.

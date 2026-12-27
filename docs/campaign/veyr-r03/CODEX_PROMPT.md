# Codex · Veyr R03 | Primary run

Use this file on the latest `main` in `rua-den/ash-requiem`. Treat CODEX_LEAN as an alias for this profile. Follow the audit and owner approval in [DOT_PROMPT §§0–0A](DOT_PROMPT.md) before implementation, including on takeover. Do not run Dot’s staffing instructions. Read [coordination](DOT_START.md), [scope](README.md), [M0–M6](IMPLEMENTATION.md) and [handoff](HANDOFF.md). Only one coordinator owns `work/veyr-r03-integration`. Never push remote main or start Region II.

Read [main compatibility and proposed production sequence](MAIN_REVIEW.md) during the audit. Include design, asset, development and QA ownership in the §0A proposal.

## First response

Inspect actual roster, worktrees, branch heads, unpushed work, previous handoff, baseline and 5-hour quota read-only. If a Dot team might be active, confirm transfer and protect its work before taking ownership. Report in Vietnamese the actual versus proposed team, 2–4 steps, short goal, PASS evidence, quota visibility and the right to push integration checkpoints including clearly labeled WIP for handoff. Wait for explicit confirmation of that briefing. No worker, test, commit or push before approval. If already at the threshold and work exists, propose handoff only.

## Approved staffing profile · dispatch only after §0A confirmation

Use the [Codex column in AGENTS.md](../../../AGENTS.md#team-routing) for all Codex dispatches. Consult Advisor before assigning implementation work.

| Role | Model | Effort | Task |
|---|---|---|---|
| Codex OC | `gpt-6.3-astra` | `medium` | Existing main session, Standard speed where available. Own decisions, shared hooks, integration, targeted reviews, Linux validation, quota and transfer. No second OC. |
| Advisor | `gpt-6.2-sol` | `high` | Read-only review of plan, canon and risks with OC. Release the slot before parallel production. Consult again in a free slot when needed. Independent QA remains separate. |
| Designer · D1 | `gpt-6.2-sol` | `medium` | Own level design, blockout, child scenes, terrain, collision, marker placement, camera checks and modular Blender assets. Hand off traversal evidence and anchor IDs before final art. |
| Developer · D2–D4 | `gpt-6.2-sol` | `high` | Own encounter state, gates, enemy behavior, hazards, checkpoints, saves and rewards. Implement in tested slices using the agreed IDs. |
| Independent QA · rotating | `gpt-6.2-sol` | `medium` | Review and test the integrated SHA read-only at testable milestones and M6. Report reproducible defects and evidence to OC. Do not review your own implementation. |

Keep at most two children active in addition to the OC. After approval, reuse current owners and dispatch only vacant Designer and Developer roles in parallel, with separate worktrees and disjoint files. OC owns parent scenes, shared hooks and integration. Confirm actual models, efforts and capacity. If unavailable, propose a fallback for approval. Never silently substitute models.

For the first unfinished V02–V04 slice, agree on IDs and geometry constraints. Designer proves both routes and shortcut while Developer builds route logic and tests against the same IDs. Design the next area while gameplay catches up. Replace blockout meshes only after traversal checks. Treat M1–M5 as acceptance milestones, not serial staffing barriers.

Rotate QA into the first freed slot after a safe handoff from either worker. Use an independent reviewer, never a third concurrent child. Keep the other worker moving on disjoint work. Return the slot after review and resume only unfinished work. Both producers run their own focused checks. Use concise briefs with scope, paths, base SHA, test and deliverable. No repeated full transcript, bulk HTML, screenshots or long log dumps. Send only changed status in Vietnamese every 30 minutes during execution and when blocked.

1. Recover valid previous work. Run missing M0 checks and use [encounters.json](encounters.json) for IDs. Create the integration branch from the reviewed main HEAD containing this packet only on a confirmed fresh start.
2. M1 map blockout and camera → M2 routing and encounter state → M3 enemies and hazards → M4 save and reward safety → M5 story and visual integration. Skip verified work on unchanged inputs. OC integrates ready commits immediately, runs affected tests and pushes small safe checkpoints. No duplicate owners or repeated full suite per slice.
3. M6 needs validator, full suite, gameplay and visual checks on Linux and independent review of the final candidate. Record SHA and gaps. No Windows builds. The quota rule below overrides continued execution at any milestone. If all acceptance checks already passed, report completion instead of assigning duplicate work.

## Mandatory Codex 5-hour guard

Use only supported telemetry for the current account and applicable Codex/model quota. Where exposed, use [app-server rate limits](https://developers.openai.com/codex/app-server/) via `account/rateLimits/read` and `account/rateLimits/updated`, or an explicit remaining 5h percentage from the client. Select the applicable window with `windowDurationMins == 300`, not a fixed primary/secondary position. Compute `remaining = 100 - usedPercent`. If multiple applicable 5h limits constrain this run, use the smallest remaining. Ignore context percent, elapsed session time, weekly balance and unrelated buckets. Never consume resets or buy credits.

Check on entry, on limit updates, before a new task, worker, heavy test or merge, after each result and before each status report. Do not wait for the next 30-minute report.

- **Above 5%** — continue approved work. Keep resumable checkpoints on the integration branch. Record latest tested SHA, outstanding work and next command after each slice.
- **Above 3% through 5%** — prepare the transfer now. Stop launching long tasks, capture WIP, gather worker commits, prefill the handoff and verify checkpoint availability. Keep state IN_PROGRESS until release. Do not idle to burn the balance.
- **At or below 3%** (usedPercent ≥ 97) — immediately stop new implementation, spawns, builds and new test runs. Follow [HANDOFF.md](HANDOFF.md), commit and push the transfer, verify the remote SHA, report and stop. A jump from 7% to 2% triggers the same action. Do not resume automatically after a reset.
- **Unknown, stale or inaccessible** — report “Không đọc được hạn mức 5h” before proceeding. Never estimate the percentage. Keep a pushed IN_PROGRESS checkpoint at each safe slice and provide a manual trigger “Bàn giao Dot ngay”. When a reliable reading returns, evaluate it immediately. The manual trigger follows the same release procedure for an approved run.

This is an execution instruction, not a background monitor. A hard cutoff before a new observation can prevent the final commit. Never claim the handoff succeeded without remote verification.

# Veyr R03 · Codex → Dot

This file is the protocol. The **live record** is `docs/campaign/veyr-r03/HANDOFF_STATE.md` only on `work/veyr-r03-integration`. Never use an example or a planning-branch file as proof of transfer. Keep one current record, with history in Git.

## Sender · Codex

1. Under the approved integration scope, prepare checkpoints continuously. At the trigger stop dispatch. Ask workers to pause safely, collect their commits and check all owned worktrees, staged changes and running writers. Keep existing files and jobs safe. Do not wait for full regression at the threshold.
2. Save only authorized Veyr paths. Check the staged diff for secrets, unrelated edits, generated caches and large artifacts. Preserve recoverable work in small commits, marking unverified changes `WIP`. Never mark incomplete work green. Do not merge unresolved changes, use force push or discard work. If changes cannot safely be transferred, preserve them locally and report BLOCKED with exact missing steps. Do not advertise release.
3. On the integration branch, record the actual code HEAD before the metadata commit. Fill every field below. Use IN_PROGRESS for live checkpoints. Use READY_FOR_DOT only when all implementation writers have paused, all needed changes are included, and Codex relinquishes writing after this commit. A touched file list alone cannot transfer local changes.
4. Stage only the record for the final commit. Commit `docs(veyr): handoff Codex to Dot [READY_FOR_DOT]`. Its sole parent must be the recorded code HEAD. Push normally to the integration branch only. Verify remote branch HEAD equals local handoff HEAD, the record is readable and its code SHA equals the handoff parent. Report both SHAs, remaining quota observation, pending tests and first next action in Vietnamese. Stop. Do not wake Dot yourself or resume without a new confirmed transfer.
5. If blocked by push failure, divergence or lost access, report HANDOFF_UNVERIFIED with local SHA, remote SHA if known, dirty files and recovery steps. Do not overwrite remote work. If the session dies, the last verified checkpoint is recovery evidence only.

## Record template

```text
status = IN_PROGRESS | READY_FOR_DOT | DOT_ACTIVE | COMPLETE | BLOCKED
owner = Codex | released | Dot
run_id = <stable ID>
updated_at = <ISO time with offset>
planning_sha = <full docs SHA>
code_sha = <full parent SHA before metadata commit>
last_verified_sha = <SHA or none>
quota = <5h remaining %, source, observation time, reset if known, or unknown>
reason = <quota | manual | checkpoint | completion>
writers = <agent IDs, files, final commits, paused state and remaining jobs>
milestones = <M0–M6 done, partial and missing>
tests = <commands, SHA, pass/fail/not run and evidence paths available to recipient>
wip_and_blockers = <untested parts, remaining dependencies, failed tests>
next = <first file, exact next task, command and PASS condition>
```

## Receiver · Dot

Read the live record at the remote integration HEAD during §0 audit, before any change. Verify repository, run ID, parent SHA, release status, clean transfer of required code, owners and remaining jobs. Report the handoff SHA and untested gaps with the §0A briefing.

- **READY_FOR_DOT + released** — after owner approval, re-read the remote ref, require the same HEAD, then claim by changing the record to DOT_ACTIVE with owner Dot on top of that exact commit. Include the prior handoff SHA and coordinator ID. Push fast-forward only and verify your claim on the remote before assigning writers. If another writer moved the ref, stop and re-audit. Do not merge competing claims.
- **DOT_ACTIVE** — reuse the existing coordinator and workers. A new session must first establish ownership. **COMPLETE** — report the verified result without restarting.
- **IN_PROGRESS, BLOCKED, missing, stale or conflicting state** — do not assume release. Inspect available changes read-only and request confirmation of paused writers and any missing work. A fresh run requires explicit owner confirmation that no other work exists.
- Resume from the first unfinished action, run targeted checks on WIP before further changes, and keep valid test evidence. Verify the final candidate under the Linux requirements. Preserve the original handoff in Git history. No restart, duplicate team, Windows export or remote main merge.

---
name: ash-review
description: Fast single-pass review of an ASH REQUIEM change (diff, branch or PR). Use when the owner asks for a review or when a change touches combat timing, determinism, input or replay data. Reports only what must be fixed.
---

# ash-review — one pass, ten minutes

Reviewer reads, never edits. Use a clean context (sub-agent) when possible; otherwise label it self-review.

## Steps

1. `git diff <base>...<head>` (default base `main`). Read the whole diff once.
2. Run `python scripts/run_smokes.py` and `python scripts/validate_project.py`. Red tests are an automatic BLOCKER.
3. Check only these:
   - **Correct**: does it do what the commit says, with no crash or null path?
   - **Scope**: no non-goal from `AGENTS.md`, no unrelated files.
   - **Determinism**: combat logic on sim ticks, no wall-clock or global time-scale in authoritative state, presentation does not write combat state.
   - **House style**: follows `ash-dev` code rules, tuning in data, `.uid` committed, no debug leftovers.
   - **License**: new third-party asset or code has a permissive license and a notice.
4. Report.

## Report format

```
Verdict: SHIP | FIX FIRST
BLOCKER: <file:line — problem — fix>   (crash, failing test, wrong behaviour, non-goal, bad license)
MINOR:   <one line each; do not block>
```

Only BLOCKER items must be fixed before delivery. MINOR items go to `docs/BACKLOG.md` or are ignored. No second review round unless a BLOCKER fix changed combat timing; then re-check just that fix.

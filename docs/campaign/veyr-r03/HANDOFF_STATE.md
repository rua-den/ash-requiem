# Veyr R03 · IN_PROGRESS

    status = IN_PROGRESS
    owner = Codex
    run_id = veyr-r03-6c35c85-codex
    updated_at = 2026-12-22T09:31:17Z
    planning_sha = 6c35c852750801cb7bd9d85a433c58ed4bd5f079
    code_sha = f0203ab9f24dfffe04a27dc34470bec631b6c913
    last_verified_sha = f0203ab9f24dfffe04a27dc34470bec631b6c913
    quota = unknown, account/rateLimits/read unavailable
    reason = checkpoint
    writers = /root integration f0203ab, /root/designer polishing, /root/developer paused at eee8cac, /root/qa eight-route verification
    milestones = M0 baseline, M1–5 integrated first pass. M6 pending.
    tests = f0203ab Linux causeway_fork_smoke 205 checks and veyr_campaign_smoke 157 checks PASS via godot --headless --fixed-fps 60 --script tests/playtest/<name>.gd. Standalone M1–4 checks PASS.
    wip_and_blockers = WIP review and all-orders verification pending. No full-suite verdict yet.
    next = Run python scripts/run_smokes.py --no-import veyr_orders and verify camera evidence in tests/tools/capture/veyr_r03_capture.gd before M6.

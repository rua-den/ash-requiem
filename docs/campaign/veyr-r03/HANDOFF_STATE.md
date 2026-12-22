# Veyr R03 · IN_PROGRESS

    status = IN_PROGRESS
    owner = Codex
    run_id = veyr-r03-6c35c85-codex
    updated_at = 2026-12-22T09:44:43Z
    planning_sha = 6c35c852750801cb7bd9d85a433c58ed4bd5f079
    code_sha = 656cb0d5c45f7d1362f2c5f1ed04bfca1ba0521b
    last_verified_sha = 656cb0d5c45f7d1362f2c5f1ed04bfca1ba0521b
    quota = unknown, account/rateLimits/read unavailable
    reason = checkpoint
    writers = OC validating, designer 9ac5843 + developer eee8cac done, independent QA SHIP 656cb0d
    milestones = M0-M5 integrated, M6 targeted review passed
    tests = scripts/validate_project.py and check_r03.py OK, 12/12 Campaign previously passed, 656cb0d aerial_framing and aerial_route_20 PASS after audio fix
    wip_and_blockers = Full Linux suite restarted on 656cb0d. Final capture pending after adjusting dodge timing. Placeholder outro and reward entitlements.
    next = python scripts/run_smokes.py and godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --script tests/tools/capture/veyr_r03_capture.gd expect zero failures

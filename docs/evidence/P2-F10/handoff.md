# P2-F10 delivery handoff

- **State:** T01–T07, independent Stage B, scope audit and local DoD complete. Required remote CI governs delivery.
- **Verified base:** `0757847844e302ae8a8b0bfd440015e5691c066b`, [F09 PR #38](https://github.com/rua-den/ash-requiem/pull/38). [Main Governance](https://github.com/rua-den/ash-requiem/actions/runs/47751095945) and [main Runtime/Windows](https://github.com/rua-den/ash-requiem/actions/runs/47751095940) green. No open quarantine.
- **Frozen candidate:** `77de5b88791a7e44eac49981d6d5e9801c68adc6`, tree `e1cf3ada27d92090ed192e3b2ba7757abd2b1dd8`. Stage A READY and independent Stage B PASS. [Scope and fixes](review-report.md)
- **Checks:** T01–T07 passed. Measured 30/60/120 cap results 28.903 / 60.001 / 120.037 FPS with matching 480-tick gameplay and overlay traces. Overlay off matched the same hit and hold. [Exact tests](test-report.md)
- **Windows development:** `D:/stu/repo/ash/ash-requiem-artifacts/P2-F10/77de5b88791a7e44eac49981d6d5e9801c68adc6/hit-lab/ASH-Requiem-P2-F10.exe` opens the inherited lab with its adjacent `override.cfg`. WASD moves, J hits the dummy, F1 shows or hides debug and R resets the lab. Software replay verified one 10 damage hit and the F09 three-tick hold. [Native visual verification](playtest-report.md)
- **Windows release:** `D:/stu/repo/ash/ash-requiem-artifacts/P2-F10/77de5b88791a7e44eac49981d6d5e9801c68adc6/release-lab/ASH-Requiem-P2-F10.exe` with its adjacent override. The exact release rejects overlay and recorder activation, while independently injected W/J hits normally. [Release witness and hashes](verified-artifacts.json)
- **Next legal action:** Verify exact PR CI, authorized merge, exact main CI and write `delivery-ci.json` beside the tested builds. F11 remains queued for its own readiness.

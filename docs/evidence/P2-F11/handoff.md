# P2-F11 delivery handoff

- **State:** All seven cases, Stage B and local DoD complete. Exact PR and resulting main CI control delivery.
- **Verified base:** `a1917c82acf00dfe90bbf37701aa7208eceac979`, F10 [PR #39](https://github.com/rua-den/ash-requiem/pull/39). [Main Governance](https://github.com/rua-den/ash-requiem/actions/runs/47757340204) and [main Windows](https://github.com/rua-den/ash-requiem/actions/runs/47757340115) green.
- **Product:** `74c5273fd20b619a23b80e9af218cff06b93eb99`, tree `b4c4b1beab4c2fdddfd54bcaffd046147d699909`. Test-only scope. Three identical headless summaries and a disposable damage mutation proved exit 1 and named failure. [Tests](test-report.md) · [Review](review-report.md)
- **Windows:** `D:/stu/repo/ash/ash-requiem-artifacts/P2-F11/74c5273fd20b619a23b80e9af218cff06b93eb99/hit-lab/ASH-Requiem-P2-F11.exe`, with adjacent `override.cfg`. WASD moves, J hits, F1 toggles debug and R resets. Software replay confirmed one hit for 10 and three held ticks. [Native witness](playtest-report.md)
- **Next legal action:** Verify exact PR CI, merge and verify exact main CI. Save workflow evidence in `delivery-ci.json` beside the build. Then perform separate P2 phase review before P3-F01 readiness; the F07 formatting minor remains recorded for that phase gate.

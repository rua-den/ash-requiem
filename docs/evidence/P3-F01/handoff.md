# P3-F01 delivery handoff

- **Feature:** P3-F01
- **Candidate:** `2589f184ba55767f303d542c00a0e7852f35600d`
- **Tree:** `c616d655e2095d63d3812793a2956ebc25b23487`
- **Base:** `bf869f648a3dafaa1c4051d43a9bc43437b47903`
- **State:** Local T01–T07 and independent Stage B passed. Delivery requires exact PR and main CI.
- **Authorization:** ADR-0029 via [PR #42](https://github.com/rua-den/ash-requiem/pull/42), exact main `bf869f648a3dafaa1c4051d43a9bc43437b47903`. [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47764094345) · [Windows](https://github.com/rua-den/ash-requiem/actions/runs/47764094366)
- **Windows:** `D:/stu/repo/ash/ash-requiem-artifacts/P3-F01/2589f184ba55767f303d542c00a0e7852f35600d/hit-lab/ASH-Requiem-P3-F01.exe` with adjacent `override.cfg`. WASD moves; press J once, then tap J at each J NOW prompt; R resets; F1 toggles the overlay. Software replay landed all three hits on dummy 101. [Native witness](playtest-report.md)
- **Next legal action:** Verify exact PR CI, merge and verify exact main CI. Save workflow evidence in `delivery-ci.json` beside the build. P3-F02 requires separate Stage A. [Tests](test-report.md) · [Review](review-report.md)

## Prior diagnostic and resolved findings

Earlier diagnostic `dd23127e143d1efebf99464147b3389072977e12` reproduced the two-hit outcome. The corresponding archive remains at `D:/stu/repo/ash/ash-requiem-artifacts/P3-F01-diagnostic/dd23127e143d1efebf99464147b3389072977e12`. The owner accepted the narrow ADR and exact PR #42/main CI passed before the runner changed. The failed diagnostic does not constitute release evidence. The final build described above is the verified replacement.
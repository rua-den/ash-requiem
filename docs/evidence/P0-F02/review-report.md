# P0-F02 Review Report — Clean Godot Bootstrap

- **Feature:** P0-F02 — Clean Godot bootstrap
- **Review stage:** IMPLEMENTATION / FIX_VERIFICATION / DoD
- **Review type:** SELF-REVIEW, clean contract-first pass after remote smoke
- **Reviewed candidate:** `b11a7e97202015f92300e22b0db2b2e73fee938a`
- **Base:** `2b0a4cf404845d95b1d5d5ed35c49bffcdb8aa26`
- **Date:** 2026-12-02
- **Test report:** `docs/evidence/P0-F02/test-report.md`
- **Operational report:** `docs/evidence/P0-F02/operational-smoke-report.md`
- **Referenced ADRs:** ADR-0001 through ADR-0005

## 1. Review scope

Reviewed the complete six-commit candidate range from the pre-implementation ADR checkpoint to the final fix candidate. The implementation diff contains exactly nine changed paths.

| Changed path | Classification | Contract basis |
|---|---|---|
| `.gitattributes` | ALLOWED | Godot text/binary repository hygiene |
| `.gitignore` | ALLOWED | Generated cache, build, and local-tool exclusions |
| `project.godot` | ALLOWED | Clean project and locked engine settings |
| `export_presets.cfg` | ALLOWED | Windows development export preset |
| `bootstrap/bootstrap.gd` | ALLOWED | Minimal startup markers and bounded smoke exit |
| `bootstrap/main.tscn` | ALLOWED | One primitive diagnostic scene |
| `docs/.gdignore` | ALLOWED | Excludes governance material from Godot scan/export |
| `docs/features/P0-F02-clean-godot-bootstrap.md` | ALLOWED | Active feature contract/work log |
| `.github/workflows/p0-f02-bootstrap.yml` | CONDITIONAL_JUSTIFIED | Narrow Windows/Linux operational proof, explicitly authorized by base-preexisting ADR-0005 |

No `OUT_OF_SCOPE` or `FORBIDDEN` path exists.

### Semantic scope audit

- No player, controller, input map, combat, camera system, targeting, enemy, animation system, UI, audio content, style, soul, arena gameplay, autoload/service layer, plugin, or reusable test framework was introduced.
- No `game/`, `spikes/`, `addons/`, or `third_party/` directory exists.
- The scene is diagnostic-only and owns no future gameplay responsibility.
- The workflow is feature-bounded and does not replace the general P0-F06 CI feature.
- No GDQuest or Axis file, data, art, animation, or unidentified value entered the repository.
- No external runtime asset entered the project.

**Scope-audit verdict: PASS**

## 2. Acceptance reproduction

The final candidate was imported and run using official checksum-verified Godot 4.7.2 binaries. Linux clean/cache/path-space smoke passed. A Windows development export was built and launched outside the editor, created a D3D12 Forward+ context, emitted the two required markers, processed multiple frames, and exited 0. Governance and feature workflows both passed.

Primary acceptance outcome is demonstrated.

## 3. Findings and fix verification

### P0-F02-R01 — Governance CSV imported and packaged

- **Severity:** MAJOR
- **Stage:** IMPLEMENTATION
- **Area:** correctness / scope / packaging
- **Candidate found:** `aa82c1046caa4ef6653a35a073a353abebb01b22`
- **Expected:** governance documents are not Godot resources and import/export logs are clean.
- **Actual:** Godot interpreted `docs/asset_manifest.csv` as translation data, emitted locale warnings, and packaged files under `res://docs/`.
- **Risk:** false-clean import evidence, noisy startup, and non-game governance data distributed in builds.
- **Resolution:** added `docs/.gdignore`, static requirement check, export-log docs-leak assertion, and strict Godot warning/error checks.
- **Retest:** complete Linux/Windows workflow rerun at `b11a7e97202015f92300e22b0db2b2e73fee938a`.
- **Status:** VERIFIED

### P0-F02-R02 — Hosted Windows device fallback noise

- **Severity:** MAJOR
- **Stage:** IMPLEMENTATION
- **Area:** operational correctness / evidence quality
- **Candidate found:** `aa82c1046caa4ef6653a35a073a353abebb01b22`
- **Expected:** exported-build launch evidence is clean and does not normalize engine errors/warnings.
- **Actual:** the hosted machine lacked a usable Vulkan surface and WASAPI device, causing renderer/audio fallback errors/warnings despite eventual startup.
- **Risk:** a permissive smoke could hide project defects among environment fallback noise.
- **Resolution:** launch explicitly selects D3D12 and Dummy audio, while the workflow fails on any remaining Godot `ERROR:` or `WARNING:` entry.
- **Retest:** exported Windows build launched cleanly with D3D12 Forward+, both markers, exit 0, no Godot warning/error.
- **Status:** VERIFIED

### P0-F02-R03 — Delivery history is noisier than preferred

- **Severity:** MINOR
- **Stage:** IMPLEMENTATION
- **Area:** delivery hygiene
- **Actual:** connector-based writes produced several small commits before the batched candidate/fix commits.
- **Risk:** noisier history and extra CI runs; no product correctness impact.
- **Resolution:** recorded as a process lesson. Future features should stage locally or use a single Git-tree commit per candidate whenever possible.
- **Status:** ACCEPTED_KNOWN_ISSUE

### P0-F02-N01 — External action/tool notices

- **Severity:** NOTE
- 7-Zip probes `.tpz` as gzip before opening it correctly as zip; required files extract successfully.
- GitHub artifact upload reports Node runtime deprecation notices.
- These are infrastructure notices outside Godot logs and do not affect the project candidate.

## 4. Correctness and architecture review

- Project main scene resolves correctly.
- Exact engine identity is asserted on both operating systems.
- Forward+, Jolt, 60 Hz, and 60 FPS cap are explicit.
- The startup script has one bounded optional smoke path and no persistent state/service behavior.
- The scene contains only primitive render nodes and lights.
- Cache-free import and path-with-spaces behavior are verified.
- Export and executable startup fail hard on nonzero exit, timeout, missing file, missing marker, docs leakage, or project warning/error.
- Generated cache/build/tool files are ignored.
- Governance material is excluded from Godot resource scanning.

**Architecture verdict: PASS**

## 5. Definition of Done audit

| DoD item | Evidence | Result |
|---|---|---|
| P0-F01 dependency remains PASS | `PROJECT_STATUS.json` | PASS |
| Intended outcome demonstrated | Linux/Windows run `46826217267` | PASS |
| Deliverables complete | Full diff audit | PASS |
| Scope/non-goals preserved | Nine-path audit above | PASS |
| P0-F02-T01–T08 pass | Test report | PASS |
| Operational smoke passes | Operational report | PASS |
| Diagnostic-only architecture | Code/scene review | PASS |
| Startup observability | Two marker assertions | PASS |
| Provenance complete | No external runtime content; governance scan PASS | PASS |
| Evidence identifies candidate | All reports reference `b11a7e97…` | PASS |
| Blocking findings fixed/retested | R01 and R02 VERIFIED | PASS |
| Governance passes | Run `46826217399` | PASS |
| Required feature workflow passes | Run `46826217267` | PASS |
| Remote Windows build launches | Windows job `143271827949` | PASS |

**DoD verdict: COMPLETE**

## 6. Remaining risks

- No owner-machine visual inspection was performed. The hosted Windows executable did create a non-headless D3D12 Forward+ context and processed frames, which satisfies the P0-F02 operational gate; later visual inspection may supplement it.
- The P0-F02 workflow downloads the complete template archive. P0-F06 may optimize caching/artifact policy; that optimization is outside P0-F02.
- Hosted-runner hardware is not the future combat reference machine.

None of these risks invalidates the clean-bootstrap acceptance contract.

## 7. Verdict

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Open MINOR count:** 0 open; one accepted delivery-history issue
- **Scope-audit verdict:** PASS
- **DoD verdict:** COMPLETE
- **Overall verdict:** PASS
- **Reviewed candidate:** `b11a7e97202015f92300e22b0db2b2e73fee938a`
- **Recommended next state:** P0-F02 PASS

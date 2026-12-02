# P0-F03 test report

- **Feature:** P0-F03 — Input, collision, debug, and reference conventions
- **Candidate:** `e05f88e3109dad4f336265f31a44c5e2134dc742`
- **Date:** 2026-12-02
- **Report status:** PASS
- **Builder:** OpenAI GPT-5.6 Sol
- **Runtime testers:** Milo QA, repository owner and Codex
- **Engine required:** `4.7.2.stable.official.ed1daf0bf`

## Candidate freeze

Changed implementation paths:

- `project.godot`
- `tests/p0_f03/validate_conventions.gd`
- `tests/p0_f03/keyboard_probe.gd`
- `tests/p0_f03/keyboard_probe.tscn`
- P0-F03 feature/status documentation only

Preliminary full-diff audit: ALLOWED. No `game/`, `spikes/`, `addons/`, plugin, gameplay, generic input framework, gamepad mapping, CI workflow, asset, player motor, input buffer, camera, targeting, combat, enemy, UI, audio, style or soul implementation is present.

## Required cases

| Case | Current result | Required proof |
|---|---|---|
| P0-F03-T01 | PASS | Exact 14-action InputMap and physical-key configuration |
| P0-F03-T02 | PASS | Mapping positive/negative, modifiers, logical-only key, unmatched release |
| P0-F03-T03 | PASS | Deadzones and radial-policy boundary fixture |
| P0-F03-T04 | PASS | Exact 3D collision names/bits; 2D and layers 8–32 untouched |
| P0-F03-T05 | PASS | Debug flag truth table plus disabled/enabled launches |
| P0-F03-T06 | PASS | Locked Godot/display/renderer/physics/export configuration |
| P0-F03-T07 | PASS | Deterministic seed repeat/reset/negative boundaries |
| P0-F03-T08 | PASS | P0-F02 clean import/bootstrap/path-with-spaces/Windows export regression |
| P0-F03-T09 | PASS | Full path and semantic audit, canonical checks and final review |
| P0-F03-T10 | PASS | Two real physical-keyboard smoke sessions |

Current-candidate results are summarized in the final Windows retest below. Earlier runtime reports are retained for the history of both fixes.

## Commands for the Windows tester

From a clean checkout of the candidate branch, with `GODOT_BIN` pointing to the verified standard 4.7.2 editor/console binary:

```powershell
python scripts/validate_project.py --all
python scripts/run_checks.py --all --require-godot
& $env:GODOT_BIN --version
& $env:GODOT_BIN --headless --path . --editor --quit
& $env:GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
& $env:GODOT_BIN --headless --path . -- --smoke-test
```

The convention validator must print PASS for P0-F03-T01 through P0-F03-T07 and `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7`, exit 0, and produce no unexpected Godot parser/runtime error.

For T05 disabled launches:

```powershell
& $env:GODOT_BIN --path . res://tests/p0_f03/keyboard_probe.tscn
& $env:GODOT_BIN --path . res://tests/p0_f03/keyboard_probe.tscn -- --ar-debug
& $env:GODOT_BIN --path . res://tests/p0_f03/keyboard_probe.tscn -- --ar-debug-input
```

Each must print `AR_P0_F03_PROBE_DISABLED`, produce no input marker, and exit nonzero in a bounded way.

Enabled physical smoke:

```powershell
& $env:GODOT_BIN --path . res://tests/p0_f03/keyboard_probe.tscn -- --ar-debug --ar-debug-input
```

Follow `docs/features/P0-F03-input-collision-debug-conventions.md` §11 twice from fresh launches. Record raw console logs and observed-versus-expected results in `operational-smoke-report.md`.

T08 also repeats the P0-F02 clean-cache and path-with-spaces bootstrap checks, creates the unchanged `Windows Development` export using the matching templates, launches it outside the editor, and verifies both bootstrap markers with no Godot `ERROR:` or `WARNING:`.

## Current limitations

This builder environment has GitHub repository access but no runnable Godot binary and no physical Windows keyboard session. Therefore no Godot-runtime or physical-input PASS is claimed here. The next meaningful test step is the Windows session rather than additional speculative code.

## Milo runtime evidence (Linux x86_64)

**Frozen candidate: FAIL to load the standalone convention validator.** At `tests/p0_f03/validate_conventions.gd:267`, Godot treats inferred `Variant` as a parse error (exit 1), so T01–T07 did not execute on the candidate. An uncommitted diagnostic copy with an explicit `Variant` type produced 7/7 PASS on Linux only. Governance, Linux bootstrap and Windows cross-export ran on the frozen candidate; physical Windows validation remains incomplete. No implementation, status, or gate changes in this evidence commit.

<details>
<summary>Command results and captured output</summary>

````text
ASH REQUIEM — PR #2 / P0-F03 | Runtime test evidence | 2026-12-02 UTC
PR: https://github.com/rua-den/ash-requiem/pull/2
Frozen implementation: 756927ef897b6d27a2c10b4c7638fa0fe8266950
Handoff / PR head at inspection: 5932cc91da8ac53767af3d929cd3cb0632d7f207 (only feature documentation/evidence changes after the candidate)
Environment: Linux x86_64 cloud, NOT physical Windows; repository checkout path contains spaces.
Engine: 4.7.2.stable.official.ed1daf0bf, installed binary compared byte-for-byte with the Linux ZIP from the official GitHub release, SHA-512 verified.
During this test run, no GitHub changes, PR merge, or feature verdict changes were made.

BLOCKER: on frozen candidate, standalone validator fails to parse at validate_conventions.gd:267 (Variant inference treated as an error); T01–T07 did not run on that candidate. The general run_checks.py skips the feature-local script, so its green status is not equivalent.
DIAGNOSTIC ONLY: exact candidate source copied separately; replace line 267 with:
  var actual: Variant = ProjectSettings.get_setting(key, null)
After this single change the standalone Linux validator exited 0 with seven PASS markers. No commit or proof of Windows-only requirements.
Linux import/bootstrap with regenerated cache and a path containing spaces passed. Three headless disabled launches correctly exited 2; enabled headless probe printed READY once. None of those are keyboard evidence.
Not done: Windows external launch, physical Windows reference-environment capture and both keyboard sessions (T10), full acceptance review/status closure.

COMMAND EXIT CODES
version exit=0
governance exit=0
checks exit=0
standalone_import exit=0
conventions exit=1
bootstrap exit=0
disabled-no-flags exit=2
disabled-ar-debug exit=2
disabled-ar-debug-input exit=2
enabled-nonphysical exit=0
fresh_cache_import exit=0
fresh_cache_bootstrap exit=0
windows-cross-export exit=0
Cross-export log: no res://docs/ entry, ERROR or WARNING; no Windows launch performed.
PE32+ x86_64 ASH_REQUIEM.exe SHA256=9c948ef20cb40d5977c46ea397b93e635bf3b826cf8f773642d6c6ea1e860703

=== version ===
4.7.2.stable.official.ed1daf0bf

=== governance ===
Governance validation PASSED.

=== checks ===
Governance validation PASSED.
test_asset_rejection (test_governance.CoreGovernanceTests.test_asset_rejection) ... ok
test_baseline (test_governance.CoreGovernanceTests.test_baseline) ... ok
test_commit_messages (test_governance.CoreGovernanceTests.test_commit_messages) ... ok
test_deferred_needs_accepted_adr (test_governance.CoreGovernanceTests.test_deferred_needs_accepted_adr) ... ok
test_dependency (test_governance.CoreGovernanceTests.test_dependency) ... ok
test_goal_lock (test_governance.CoreGovernanceTests.test_goal_lock) ... ok
test_malformed_json (test_governance.CoreGovernanceTests.test_malformed_json) ... ok
test_one_active (test_governance.CoreGovernanceTests.test_one_active) ... ok
test_phase_pass_requires_features (test_governance.CoreGovernanceTests.test_phase_pass_requires_features) ... ok
test_ready_needs_gate (test_governance.CoreGovernanceTests.test_ready_needs_gate) ... ok
test_required_file_deletion (test_governance.CoreGovernanceTests.test_required_file_deletion) ... ok
test_spike_isolation (test_governance.CoreGovernanceTests.test_spike_isolation) ... ok
test_unknown_feature (test_governance.CoreGovernanceTests.test_unknown_feature) ... ok
test_accepted_adr_immutable (test_governance_hardening.HardeningTests.test_accepted_adr_immutable) ... ok
test_authorization_parser (test_governance_hardening.HardeningTests.test_authorization_parser) ... ok
test_batched_pass_invalid (test_governance_hardening.HardeningTests.test_batched_pass_invalid) ... ok
test_batched_pass_valid (test_governance_hardening.HardeningTests.test_batched_pass_valid) ... ok
test_completion_gate_valid (test_governance_hardening.HardeningTests.test_completion_gate_valid) ... ok
test_contracts_required_and_protected (test_governance_hardening.HardeningTests.test_contracts_required_and_protected) ... ok
test_failed_review (test_governance_hardening.HardeningTests.test_failed_review) ... ok
test_missing_passed_case (test_governance_hardening.HardeningTests.test_missing_passed_case) ... ok
test_owner_record_required (test_governance_hardening.HardeningTests.test_owner_record_required) ... ok
test_preexisting_authorization (test_governance_hardening.HardeningTests.test_preexisting_authorization) ... ok
test_remote_commit_message_checked (test_governance_hardening.HardeningTests.test_remote_commit_message_checked) ... ok
test_same_push_adr_cannot_authorize (test_governance_hardening.HardeningTests.test_same_push_adr_cannot_authorize) ... ok

----------------------------------------------------------------------
Ran 25 tests in 0.027s

OK
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

[   0% ] first_scan_filesystem | Started Project initialization (5 steps)
[   0% ] first_scan_filesystem | Scanning file structure...
[  16% ] first_scan_filesystem | Loading global class names...
[  33% ] first_scan_filesystem | Verifying GDExtensions...
[  50% ] first_scan_filesystem | Creating autoload scripts...
[  66% ] first_scan_filesystem | Initializing plugins...
[  83% ] first_scan_filesystem | Starting file scan...
[ DONE ] first_scan_filesystem

[   0% ] update_scripts_classes | Started Registering global classes... (3 steps)
[   0% ] update_scripts_classes |
[  25% ] update_scripts_classes |
[  50% ] update_scripts_classes |
[ DONE ] update_scripts_classes

[   0% ] loading_editor_layout | Started Loading editor (5 steps)
[   0% ] loading_editor_layout | Loading editor layout...
[  16% ] loading_editor_layout | Loading docks...
[ DONE ] loading_editor_layout


== governance validation ==
$ /opt/codex/runtimes/codex-primary-runtime/dependencies/python/bin/python scripts/validate_project.py --all
PASSED: governance validation

== governance regression tests ==
$ /opt/codex/runtimes/codex-primary-runtime/dependencies/python/bin/python -m unittest discover -s scripts -p test_*.py -v
PASSED: governance regression tests

== Godot headless import/startup smoke ==
$ /usr/local/bin/godot4 --headless --path <test-workspace>/Ash PR2 Candidate --editor --quit
PASSED: Godot headless import/startup smoke

Godot test runner not present yet; P0-F04 must add tests/test_runner.gd before its PASS.

=== standalone_import ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

[   0% ] first_scan_filesystem | Started Project initialization (5 steps)
[   0% ] first_scan_filesystem | Scanning file structure...
[  16% ] first_scan_filesystem | Loading global class names...
[  33% ] first_scan_filesystem | Verifying GDExtensions...
[  50% ] first_scan_filesystem | Creating autoload scripts...
[  66% ] first_scan_filesystem | Initializing plugins...
[  83% ] first_scan_filesystem | Starting file scan...
[ DONE ] first_scan_filesystem

[   0% ] loading_editor_layout | Started Loading editor (5 steps)
[   0% ] loading_editor_layout | Loading editor layout...
[  16% ] loading_editor_layout | Loading docks...
[ DONE ] loading_editor_layout


=== conventions ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

SCRIPT ERROR: Parse Error: The variable type is being inferred from a Variant value, so it will be typed as Variant. (Warning treated as error.)
          at: GDScript::reload (res://tests/p0_f03/validate_conventions.gd:267)
ERROR: Failed to load script "res://tests/p0_f03/validate_conventions.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:46)

=== bootstrap ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

ASH_REQUIEM_BOOTSTRAP_READY engine=4.7.2-stable (official)
ASH_REQUIEM_BOOTSTRAP_FRAME_READY

=== disabled- ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

AR_P0_F03_PROBE_DISABLED

=== disabled-ar-debug ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

AR_P0_F03_PROBE_DISABLED

=== disabled-ar-debug-input ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

AR_P0_F03_PROBE_DISABLED

=== enabled-nonphysical ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

AR_P0_F03_PROBE_READY

=== fresh_cache_import ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

[   0% ] first_scan_filesystem | Started Project initialization (5 steps)
[   0% ] first_scan_filesystem | Scanning file structure...
[  16% ] first_scan_filesystem | Loading global class names...
[  33% ] first_scan_filesystem | Verifying GDExtensions...
[  50% ] first_scan_filesystem | Creating autoload scripts...
[  66% ] first_scan_filesystem | Initializing plugins...
[  83% ] first_scan_filesystem | Starting file scan...
[ DONE ] first_scan_filesystem

[   0% ] update_scripts_classes | Started Registering global classes... (3 steps)
[   0% ] update_scripts_classes |
[  25% ] update_scripts_classes |
[  50% ] update_scripts_classes |
[ DONE ] update_scripts_classes

[   0% ] loading_editor_layout | Started Loading editor (5 steps)
[   0% ] loading_editor_layout | Loading editor layout...
[  16% ] loading_editor_layout | Loading docks...
[ DONE ] loading_editor_layout


=== fresh_cache_bootstrap ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

ASH_REQUIEM_BOOTSTRAP_READY engine=4.7.2-stable (official)
ASH_REQUIEM_BOOTSTRAP_FRAME_READY

=== diagnostic-import ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

[   0% ] first_scan_filesystem | Started Project initialization (5 steps)
[   0% ] first_scan_filesystem | Scanning file structure...
[  16% ] first_scan_filesystem | Loading global class names...
[  33% ] first_scan_filesystem | Verifying GDExtensions...
[  50% ] first_scan_filesystem | Creating autoload scripts...
[  66% ] first_scan_filesystem | Initializing plugins...
[  83% ] first_scan_filesystem | Starting file scan...
[ DONE ] first_scan_filesystem

[   0% ] update_scripts_classes | Started Registering global classes... (3 steps)
[   0% ] update_scripts_classes |
[  25% ] update_scripts_classes |
[  50% ] update_scripts_classes |
[ DONE ] update_scripts_classes

[   0% ] loading_editor_layout | Started Loading editor (5 steps)
[   0% ] loading_editor_layout | Loading editor layout...
[  16% ] loading_editor_layout | Loading docks...
[ DONE ] loading_editor_layout


=== diagnostic-explicit-type ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

P0-F03-T01 PASS
P0-F03-T02 PASS
P0-F03-T03 PASS
P0-F03-T04 PASS
P0-F03-T05 PASS
P0-F03-T06 PASS
P0-F03-T07 PASS
AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7

=== templates-checksum ===
Godot_v4.7.2-stable_export_templates.tpz: OK

=== windows-cross-export ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

[   0% ] first_scan_filesystem | Started Project initialization (5 steps)
[   0% ] first_scan_filesystem | Scanning file structure...
[  16% ] first_scan_filesystem | Loading global class names...
[  33% ] first_scan_filesystem | Verifying GDExtensions...
[  50% ] first_scan_filesystem | Creating autoload scripts...
[  66% ] first_scan_filesystem | Initializing plugins...
[  83% ] first_scan_filesystem | Starting file scan...
[ DONE ] first_scan_filesystem

[   0% ] savepack | Started Packing (102 steps)
[   1% ] savepack | Storing File: res://bootstrap/bootstrap.gdc
[  21% ] savepack | Storing File: res://.godot/exported/133200997/export-8e84a11855840aafb97a4fa5f47986b9-main.scn
[  40% ] savepack | Storing File: res://tests/p0_f03/keyboard_probe.gdc
[  60% ] savepack | Storing File: res://.godot/exported/133200997/export-fee4dbe26c6b4f2f72e7b3469d605f86-keyboard_probe.scn
[  79% ] savepack | Storing File: res://tests/p0_f03/validate_conventions.gdc
[  79% ] savepack | Storing File: res://bootstrap/bootstrap.gd.remap
[  79% ] savepack | Storing File: res://bootstrap/main.tscn.remap
[  79% ] savepack | Storing File: res://tests/p0_f03/keyboard_probe.gd.remap
[  79% ] savepack | Storing File: res://tests/p0_f03/keyboard_probe.tscn.remap
[  79% ] savepack | Storing File: res://tests/p0_f03/validate_conventions.gd.remap
[  79% ] savepack | Storing File: res://.godot/global_script_class_cache.cfg
[  79% ] savepack | Storing File: res://.godot/uid_cache.bin
[  79% ] savepack | Storing File: res://project.binary
[ DONE ] savepack
````

</details>


## Fix candidate after Milo finding

Milo's Linux run on the original frozen candidate `756927ef897b6d27a2c10b4c7638fa0fe8266950` found a real parse blocker at `validate_conventions.gd:267`: Godot 4.7.2 treats Variant inference there as a warning promoted to a parse error. The diagnostic one-line explicit type annotation made T01–T07 pass in Milo's isolated copy.

The same one-line fix is now committed as implementation candidate `50226cf9b0895344163c1eae5742b7b2c1005e87`:

```gdscript
var actual: Variant = ProjectSettings.get_setting(key, null)
```

No acceptance case is promoted to PASS from the diagnostic copy. The committed fix candidate must be rerun. Linux evidence already established governance, clean import/bootstrap, disabled probe exits, enabled probe readiness, clean-cache/path-with-spaces behavior, official template checksum, and Windows cross-export on the preceding candidate; all affected runtime checks must be repeated or explicitly confirmed against the fix candidate before closure. Physical Windows launch/reference capture and T10 remain mandatory.

## Repair candidate and final Windows retest

- **Delivery candidate:** `e05f88e3109dad4f336265f31a44c5e2134dc742`.
- **Tested checkout:** `97ad25d4c49fd7e2e764859a5c9361874924b4af`, with the same parent and Git tree `b2ebd4799baad9e13cabca856e61eb79f1045438` as the delivery candidate. The tree diff is empty.
- **Report status:** PASS.
- **Runtime:** Windows x64 and SHA-512-verified official Godot `4.7.2.stable.official.ed1daf0bf`. All 35 installed templates matched the verified archive.
- **T01–T07:** The added T02 regression failed on the original probe on the missing modified UP and next clean DOWN. All seven cases pass on the repair, `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7`, exit 0. The deterministic default seed is `20261202` and alternate seed is `20261203`.
- **T05:** Three foreground-capable disabled invocations with neither flag or either flag alone printed `AR_P0_F03_PROBE_DISABLED`, exited 2, and emitted no input, ready or reset markers. An enabled non-headless launch printed READY. The validator exercised the release-build predicate.
- **T06:** The complete Windows reference record and fresh 30-second idle baseline passed. See [reference evidence](reference-environment.md).
- **T08:** Fresh candidate archive, regenerated cache and separate checkout in a path with spaces passed. Windows Development export and external Vulkan Forward+ launch passed with both bootstrap markers, exit 0, and warning/error-free logs. No `res://docs/` appeared in export output. Executable SHA-256 `56C4170A45CA6104F0F1B5930ED4FB05D6251C4DDCE4E70975C2B81543F110EE`.
- **T09:** `python scripts/validate_project.py --all`, `python scripts/run_checks.py --all --require-godot`, `python scripts/run_checks.py --base-ref 55f3be19fb489e2fd6f3b25b719a3be4db060374 --require-godot`, and `git diff --check` verify the snapshot and full range. On Windows use `PYTHONUTF8=1` for Git subprocess output. The final [review](review-report.md) records path, semantic and provenance review.
- **T10:** The replacement A and B physical sessions passed every required step in the [operational report](operational-smoke-report.md). Post-T10 bounded default bootstrap passed on the candidate with Vulkan Forward+, both markers, and exit 0.

The earlier [hosted Windows result](https://github.com/rua-den/ash-requiem/actions/runs/46842279147) and [physical proof](https://github.com/rua-den/ash-requiem/pull/2#issuecomment-7341301708) are retained for the original PR head. The results above apply to the repaired delivery tree.

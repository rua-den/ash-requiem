# ASH REQUIEM development Skills

ADR-0015 defines a single canonical six-Skill inventory. Follow the existing `AGENTS.md` authority/startup order first; these procedures do not authorize work or replace evidence. The canonical source is `.agents/skills/<name>/SKILL.md`; `.claude/skills/<name>/SKILL.md` is an exact byte-for-byte adapter, not an independent edit target.

## Routes

| Skill | Trigger / route |
|---|---|
| ash-governance | Every task startup; resolve scope, pause, dependencies and next legal action. |
| ash-feature-development | Authorized readiness or feature implementation only. |
| ash-quality-assurance | Frozen candidate; test, physical evidence and regression. |
| ash-independent-review | Separate read-only readiness, implementation or fix verification. |
| ash-release-gate | Verify release eligibility, exact review/attestation, CI and integration. |
| ash-handoff | Session change, pause, recovery or durable transfer. |

## Structure and references

Use UTF-8 LF, a frontmatter block with exactly `name` and a JSON-quoted single-line `description`, and six ordered nonempty level-two headings: When to use; Required inputs and tools; Procedure; Scope and stop conditions; Validation and Definition of Done; Deliverable and handoff. Use backticked `repo:docs/INDEX.md`-style exact repository-relative references and `pkg:SKILL.md` for a package-local file. Resolve against the verified ref; reject traversal, external paths, missing/irregular files, unexpected resources and duplicate headings. URLs are informational, not local authority. Keep each package minimal. Do not embed live status, full policies, local paths or credentials.

Run `python scripts/validate_project.py --all --json` for the current checkout, `--staged` for the staged policy and `--base-ref <full-sha>` for committed history under the existing trusted-delivery rules. Byte parity is verified on Git snapshots; a converted worktree is not proof. Regenerate the adapter from the canonical bytes, never edit it separately.

## Export and install

From an authorized frozen commit run `python scripts/governance_skills.py --export --ref <full-sha> --output-dir <empty-directory-outside-repository>`. Six ZIPs, each named after the Skill, contain exactly `<name>/SKILL.md` with canonical Git bytes. Record the exact ref and all SHA-256 digests; rerun independently and compare. ZIP outputs are not tracked. Upload each ZIP individually on the actual eligible ChatGPT workspace; use repository discovery in Codex and Claude Code. A client that cannot select the Skill must explicitly read the canonical file at the exact verified ref and perform the authorized procedure, recording actual result. Fallback is not native invocation.

## Acceptance and release

Record explicit invocations for all six Skills separately in Codex, Claude Code and ChatGPT, with client/version, exact ref, archive checksum where relevant, scan/install evidence, intended prompts, near misses, and real per-surface fallback reads/results. Report misses and unavailable clients; no inferred compatibility or token savings. Use S01-S12 from the audit and ADR-0015; retain existing suite, historical replay, Windows/Godot evidence and exact-head independent review. Keep builder/reviewer separate. Follow ADR-0015 section 6 for live quarantine discovery and owner-controlled recovery, and section 7.4 for actual REST/GraphQL review-integrity observations before attestation and merge. No release or gameplay restart until all required proof and integrated main CI are verified.

The Routes section uses the same visible-table grammar as forward evidence: count every row regardless of leading whitespace or optional outer pipes; require exactly one contiguous six-row table in the declared order. Escaped pipes or ambiguous extra rows are denied; place additional explanations in a different section.

Required route/section proof uses the restricted top-level evidence syntax. Do not wrap it in raw HTML, nested Markdown containers or indented code. Use a top-level fenced example for literal output; the six actual route rows and section contents must remain visible outside examples.

# Governance Enforcement Contract

**Status:** canonical enforcement contract

This document defines which feature gates are machine-checked, which remain human review duties, and how protected changes are authorized after the governance bootstrap.

## 1. Machine-readable feature gate

Every feature at `READY` or later must reference:

```text
docs/evidence/<feature-id>/gate.json
```

The gate follows `docs/templates/FEATURE_GATE.json` and contains:

- feature/spec identity;
- readiness verdict and readiness report;
- planned and passed test case IDs;
- manual validation verdict;
- candidate commit;
- scope-audit verdict;
- implementation-review verdict and open finding counts;
- Definition of Done verdict;
- remote-CI state.

Markdown reports contain the detailed reasoning. The JSON gate provides the verdicts and identity links that the validator can verify.

## 2. READY enforcement

`READY` or any later execution state requires:

- a gate file exists;
- feature and spec identity match `PROJECT_STATUS.json`;
- readiness verdict is `READY`;
- readiness report exists and declares `READY`;
- open readiness BLOCKER and MAJOR counts are zero;
- every stable test ID written in the feature spec is present in the gate’s required test list;
- dependencies are already `PASS`.

This does not automate semantic readiness judgment. A reviewer still decides whether the outcome, scope, tests, and DoD are good enough.

## 3. PASS enforcement

Feature `PASS` additionally requires:

- a valid candidate commit SHA;
- `PROJECT_STATUS.json.verified_commit` equals that candidate;
- test verdict `PASS`;
- every required case appears in the passed-case set;
- test report exists, identifies the candidate, and declares PASS;
- required manual validation is PASS, or explicitly `NOT_REQUIRED` with a reason for non-player-facing features;
- scope audit is PASS and identifies the candidate;
- implementation review is PASS, identifies the candidate, and has zero open BLOCKER/MAJOR findings;
- DoD verdict is COMPLETE;
- all referenced reports exist and are linked from project status;
- remote CI is either `PENDING_AT_PUSH` or `PASS`.

`PENDING_AT_PUSH` exists because the repository cannot record the result of the CI run that has not started yet. Before integration, failed required CI blocks release and returns the unmerged candidate to its legal fixing/retest loop. After integration, follow ADR-0015 section 6: quarantine the exact integrated SHA, block ordinary starts/releases and dependents, preserve historical status/evidence, and require independently verified recovery plus recorded owner clearance. Only proven infrastructure-only recovery on the unchanged SHA may use an identical-SHA rerun without a follow-up push; code/evidence repair requires a fresh prior-base owner decision and reviewed delivery. Unknown or unavailable evidence is not PASS. Branch/ruleset enforcement remains an administrative trust boundary.

## 4. Batched completion

The local workflow still executes all stages:

```text
READY → IN_PROGRESS → TESTING → REVIEW → FIXING as needed → PASS
```

Those logical stages do not need one Git commit each.

A delivered commit may transition from `READY`, `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING` directly to `PASS` only when its machine-readable completion gate is valid. This permits one batched delivery while preserving proof of the omitted intermediate working states in the reports and work log.

## 5. Protected changes after P0-F01

After `P0-F01` is PASS:

- protected files may change only for a feature listed in `active_features`, and a grant serves only its own lane;
- authorization must come from an owner-accepted ADR that already existed in the **base commit of the push or staged change**;
- an ADR added or marked accepted in the same push cannot authorize that push;
- accepted ADR files are immutable; corrections or supersession require a new ADR;
- an authorization ADR declares:

```text
- **Authorized feature:** Px-Fyy
- **Authorized paths:** `exact/path`; `narrow/glob/**`
```

This creates an owner-visible decision checkpoint before protected contracts are changed. It does not cryptographically prove who typed the approval; repository administration and owner review remain the outer trust boundary.

## 6. Protected and required material

The validator protects the product contracts, AI instructions, workflow/test/review contracts, templates, governance scripts, hooks, and CI workflows. It also requires the current canonical documents, accepted bootstrap ADRs, first implementation specs, and gate template to exist.

Deleting a protected file is treated the same as editing it.

## 7. Remote range validation

CI validates every commit from the push/PR base to `HEAD`:

- status/dependency correctness at each commit;
- legal or gate-backed batched transitions;
- lane cap, owned-path overlap, hub claims and one-lane-per-change (ADR-0032);
- protected-file authorization;
- accepted-ADR immutability;
- commit-message policy;
- final-tree required files, provenance, and spike isolation;
- governance regression tests.

A later commit cannot hide an invalid earlier commit in the same push.

## 8. Manual gates that remain mandatory

The validator does not understand player experience or arbitrary code semantics. Builder and reviewer must still perform:

- complete diff versus allowed/conditional/forbidden paths;
- semantic detection of future-phase work hidden under an allowed path;
- evidence-backed DoD audit rather than checkbox theater;
- gameplay feel, camera comfort, readability, fairness, and tuning judgment;
- license/source review beyond manifest field presence.

Agents must never claim these checks are automated.

## 9. P0 provenance boundary

`P0-F01` owns the conservative policy, empty ledgers, research-only records, and bootstrap validation needed to prevent unsafe files before implementation.

`P0-F05` owns production hardening against the real Godot tree: project-owned asset intake, unknown-file rejection, direct-source reuse records, notice consistency, allow/reject fixtures, and proof that local/CI checks block unsafe material.

Existing policy files created during P0-F01 are foundations, not evidence that P0-F05 is already complete.

## 10. Individually scoped maintenance authorization (ADR-0013 / ADR-0014)

ADR-0013 and ADR-0014 represent **one** immutable maintenance grant, not two permissions. It is tied to the exact authorization base `c94475aa0cc10e4a92aa577d5b6443638cbfdcdf`, repository ID `1479629739`, source `codex/skill-auth-bootstrap`, destination `main`, and exactly the three paths named in those ADRs. The P1-F03 header is a legacy lookup key, not gameplay authorization. The first authorized integration consumes the grant. No Skill or gameplay changes, accepted ADR edits, CI/hook changes, extra files, or rollback authority are included. Existing product decisions retain only their own permissions. Historical branch-only QA paths never become ordinary product permissions; the immutable historical QA wrapper and its independently pinned product candidate are separate objects. The ADR-0011 diagnostic repins cannot authorize final evidence. Replaying recognized historical deliveries is not permission to publish new QA work under an already closed feature. For a multi-commit QA replay, validate each wrapper against its own parent, exact commit and product pin; eligible grants still come only from the outer range base.

### Prior-base and local checks

The checker retains individually scoped records rather than pooling restricted path patterns. It reads authorization only from the range base, validates every commit and the complete changed-path set (including changes later reverted), and refuses unreadable Git evidence. It protects the exact owner-accepted ADR-0013 despite its legacy noncanonical decision line. Local `--staged` checks on the named maintenance branch are **provisional authoring eligibility only**. Stage from the exact accepted base and freeze one atomic candidate commit. Local `--all` and manual dispatch are non-authorizing tree checks; a hosted PR/main push must use exactly one canonical `--base-ref SHA` or `--base-ref=SHA` with a nonzero full SHA and optionally one `--json`. Reject abbreviated options, mixed spellings, duplicate options, empty values and other modes; the unchanged CLI dispatcher otherwise accepts abbreviations and can skip history. A local `--base-ref` maintenance check without trusted PR/push context fails closed. The original base checker must separately accept the exact scope, and independent review must inspect its full diff.

For later separately accepted maintenance decisions, explicitly name the scope with the following header fields (example syntax, not authorization):

```text
- **Authorization kind:** maintenance
- **Authorized feature:** Px-Fyy
- **Authorized paths:** `exact/path`; `another/exact/path`
- **Authorized repository:** 1479629739
- **Authorized source ref:** refs/heads/codex/unique-maintenance-ref
- **Authorized destination ref:** refs/heads/main
- **Authorization planning base:** <full planning SHA>
```

Publish the accepted ADR alone as a direct commit on the declared planning base. The resulting authorization base must be verified on main. The checker binds the new grant to its immutable ADR path and blob, the publication base, exact paths and unique source. No reused source or overlapping authorization base, ambiguous fields, wildcard maintenance paths, or unsupported kinds are accepted. New ordinary feature-path authorization records explicitly declare `Authorization kind: feature` alongside their authorized feature and paths (the older examples in the decision guide require this additional field for new grants). Validate new or newly accepted declarations in the staged index and at each publishing commit, even if the delivery changes no protected files. An accepted maintenance grant must be a new file published alone on its declared planning base. The introducing first-parent commit must have exactly that planning parent and contain the exact accepted ADR blob that is present at the evaluated ref. A previously added proposal cannot be accepted in place as a maintenance grant, and a two-parent merge cannot serve as its publication, even when its tree matches a valid side-parent publication. Every merge is checked against its actual resulting publication history, independently of the effective delta optimization. Later unrelated commits and merges may retain a valid direct publication unchanged. Invalid or ambiguous declarations must be refused before publication; prospective grants never authorize the publishing range. Additional kinds or restrictions require a separate decision rather than silently dropping restrictions. This representation is not itself an authorization for the future Skill package.

### Trusted PR, approval, and integration evidence

No new workflow permission is granted. The existing GitHub Actions event file and repository/ref/SHA environment are checked against the public repository's read-only REST records. Both runtime exact-head and Governance synthetic-merge checkouts must bind the same PR number, repository ID, source/destination, prior base and exact head; verify the synthetic merge's parent and tree identity independently. Missing context, unavailable API, stale base/head, unrelated PR, wrong fork/ref, duplicate or closed delivery, and unknown merge mapping deny. The proposed release route is a **merge commit preserving the reviewed candidate**, never squash/rebase, direct push, or force push. Main integration validates exact before/after and the matching merged PR. The full source-ref PR history (including closed PRs) must contain exactly that one delivery, not merely an open PR; a later PR or changed base cannot reuse the grant.

For **bootstrap PR #19 only**, the owner accepted a single-owner clarification in [decision record #7374257365](https://github.com/rua-den/ash-requiem/pull/19#issuecomment-7374257365). The checker binds that record's authenticated owner ID, unedited body hash and PR identity; it is not candidate approval. An independent AI Advisor in a separate session must review the full exact-head diff, scope, tests, historical compatibility and integration security, with zero open BLOCKER/MAJOR. The owner may transport its complete report through the same GitHub account, but must verify the actual independent session and report, not a builder self-review. The complete PR comment includes one marker with the following fields (placeholders are examples only):

```text
AR_ADVISOR_REVIEW {"grant":"ADR-0013/0014","repo":1479629739,"pr":19,"base":"<full authorization base>","head":"<full reviewed head>","advisor_session":"<ChatGPT conversation/share URL or Codex thread URI>","verdict":"PASS","scope_audit":"PASS","open_blocker":0,"open_major":0}
```

After checking the actual separate session, complete review and diff, the owner explicitly confirms them in a new, later unedited PR comment, with the SHA-256 of the entire Advisor comment body as returned by GitHub's API (UTF-8, no normalization):

```text
AR_OWNER_APPROVAL {"grant":"ADR-0013/0014","repo":1479629739,"pr":19,"base":"<full authorization base>","head":"<full reviewed head>","decision_id":7374257365,"advisor_comment_id":<report comment ID>,"advisor_session":"<same session URI>","advisor_report_sha256":"<64 hex digits>","independent":true,"full_diff_reviewed":true}
```

These are separate records, not two markers in one comment. Only one current-head report and approval pair is accepted; missing, edited, duplicate, non-PASS or mismatched evidence denies release. A new head requires new evidence. The receipt's `review` field identifies the Advisor comment for this PR. CI authenticates owner identity, chronology, binding and report bytes; it cannot independently prove the AI's session provenance or the report's quality. The owner explicitly bears that external trust obligation. The builder may not generate its own independent approval or post an owner approval absent explicit exact-head authorization. This exception is limited to this unspent bootstrap and does not extend to future grants. Future single-owner mechanisms need their own explicit authorization.

For other maintenance deliveries, the distinct-account human route remains the default. It requires an eligible distinct-account GitHub `APPROVED` PullRequestReview with `AR_INDEPENDENT_REVIEW`; at attestation and immediately before merge, reconcile that REST review with its authenticated GraphQL PullRequestReview node (identity, body hash, commit, submission time, null `lastEditedAt`, false `includesCreatedEdit`, zero edits), then bind the separate owner REST comment with `AR_OWNER_APPROVAL`.

An accepted new maintenance ADR may explicitly include the exact header `- **Authorized review mode:** solo-advisor`. This value is accepted only once per newly published owner-accepted maintenance grant; omission keeps the human default, duplicate or unknown values are denied, and the mode is invalid on feature grants or historical grants. The solo route has no PullRequestReview requirement: it uses two separate owner-authenticated REST IssueComments, `AR_ADVISOR_REVIEW` followed by `AR_OWNER_APPROVAL`. At attestation and immediately before merge, reconcile both comment IDs with authenticated GraphQL IssueComment nodes, requiring matching author/body/timestamps, explicit null `lastEditedAt`, false `includesCreatedEdit`, zero `userContentEdits.totalCount`, exact grant/repository/PR/base/head/tree binding, and either a valid advisor session or reviewer/artifact SHA-256 identity. It does not relax scope, prior-base, review-integrity, CI, merge, or one-use checks. The bootstrap grant in ADR-0035 is the sole one-use compatibility exception for its own immutable path@blob identity; future grants must opt in explicitly after that bootstrap integrates.

Every solo report marker includes nonempty `reviewer`, exact `model` `gpt-6.2-sol`, UTC `review_started_at`/`review_finished_at` with started <= finished before the owner report timestamp, and `advisor_artifact_sha256`; the complete UTF-8 artifact bytes must appear exactly once after `AR_ADVISOR_ARTIFACT_BEGIN` plus an LF and before a final LF plus `AR_ADVISOR_ARTIFACT_END`, with the marker hash equal to those raw bytes. Add the separator LF before the end delimiter so a terminal newline in the artifact remains part of the hashed content. The artifact must contain `Scope`, `Checks` and `Findings` headings, each followed by non-whitespace section content (a concise `None.` is valid for Findings); padding outside the artifact does not count. A shareable session URI may supplement the artifact and is bound into both markers, but never replaces artifact verification. Missing, duplicate, edited, empty, filler-only, timestamp-invalid or digest-mismatched content denies the pair.

The independent reviewer must submit an exact-head GitHub APPROVED review from a distinct human GitHub account, not the owner/PR author or a bot. The body must include one line with these fields (replace placeholders with real IDs/SHAs):

```text
AR_INDEPENDENT_REVIEW {"grant":"ADR-0013/0014","repo":1479629739,"pr":<number>,"base":"<full authorization base>","head":"<full reviewed head>"}
```

After independent review and the owner reviews the full diff, the authenticated owner must make a new, unedited PR conversation comment referencing that exact review and reviewer:

```text
AR_OWNER_APPROVAL {"grant":"ADR-0013/0014","repo":1479629739,"pr":<number>,"base":"<full authorization base>","head":"<full reviewed head>","review_id":<review ID>,"reviewer_id":<GitHub user ID>}
```

For a later maintenance grant, use the reported `ADR-path@blob-SHA` identity instead of `ADR-0013/0014`. A dismissed/stale review, owner comment edit, wrong identity, duplicate or mismatched binding cannot approve. For both attestation routes, GitHub REST timestamps must be valid UTC seconds, with review before owner approval and both strictly before the merged PR's `merged_at` at main integration. Missing, malformed, equal-second or late approval chronology denies the receipt; a post-merge approval cannot certify a past integration. Re-run the required CI on the exact unchanged, non-draft PR after attestations. Outside the explicitly authorized single-owner route above, a review or approval under the same account cannot impersonate two roles. Candidate text or local mock evidence cannot establish approval. The checker emits `AR_AUTH_RECEIPT` with the exact repository, grant, PR, base, head, checked-out commit, independent review ID and owner comment ID only on verified hosted delivery. Attach the actual PR, review/owner comment URLs, both CI runs, and final integrated main SHA and main-run receipt to the PR after integration. The remote merged-PR mapping and immutable Git history, not the candidate's receipt text, are authoritative for one-use prevention. Candidate review, local tests, exact-head CI and the post-integration receipt are separate mandatory evidence. If the hosted read-only route or exact-head approval is unavailable, stop without release.

The repository's administrative trust boundary still applies: green checks are not owner permission or an enforcement of branch protection. The owner must enforce the external release gate; no branch protection, workflow permission, or workflow changes belong to this bootstrap. Independent implementation review and real hosted CI are mandatory before merge. Obtain a separate prior-base owner decision for the six Skills only after this bootstrap's verified integration.

## ADR-0015 Skill and forward evidence enforcement

Use [skills/INDEX.md](skills/INDEX.md) for task routing and explicit exact-ref fallback. The six procedures supplement the canonical startup read set, authority order, readiness/DoD checks and full-diff review, and never replace them. Start with `ash-governance`. Use the development, QA, independent review, release gate and handoff procedures only in their own authorized roles. A missing native selection is not a waiver: read the canonical Skill from the verified repository ref and execute the permitted steps. Check live CI and all quarantine issues before scheduling or releasing. No gameplay restart while the separate Skill delivery is incomplete. This paragraph is the single copy of the rule; other documents link here.

The six canonical `.agents/skills/<name>/SKILL.md` files, their byte-identical `.claude/skills` adapters and `docs/skills/INDEX.md` are protected; an ordinary feature path grant cannot authorize their changes. The exact maintenance grant and existing trusted delivery/one-use checks still apply. Validate inventory, regular modes, metadata, required headings, safe references and byte parity independently in worktree, index and committed snapshots. Exports derive from exact Git blobs, not working-copy normalization. See [Skills index](skills/INDEX.md).

For new completion evidence use the canonical templates, one exact feature/phase ID, full candidate SHA, unique explicit verdict fields, complete mandatory case table, canonical evidence paths, matching status links, manual evidence where required and consistent phase member inventory. Legacy replay recognizes the independently inventoried exact tuples only on verified historical refs; later snapshots may carry forward unchanged current tuples, not restore older variants. Missing, conflicting, stale, substituted or edited proof blocks closure. Static checks do not prove actual execution, human judgment, native Skill behavior or remote identity. Independent review verifies raw evidence and candidate-to-delivery product diff.

ADR-0015 section 6 controls CI quarantine and two recovery routes. The authoritative issue title is `AR-CI-QUARANTINE <full-integrated-SHA>`; enumerate all pages, reconcile actual required runs since the last verified integration, retain original evidence, and require owner clearance before ordinary work. The external release gate also reconciles exact REST and GraphQL review identity/body/edit metadata and repeats the check immediately before integration; unedited owner attestation and fresh required CI are mandatory. These operational gates do not pretend to be enforced by an offline validator or branch protection.

Forward report fields are visible canonical bullets: identity and build metadata in the preamble; final verdict/counts in the exact template verdict section (`15. Verdict`, `10. Verdict`, `Decision`, or `Verdict`). Fenced examples, HTML comments and other headings cannot supply proof. New status evidence lists match the gate report roles exactly. Phase findings use the canonical findings table; a BLOCKER/MAJOR not VERIFIED contradicts zero open findings. The claimed phase build must contain every PASS member candidate in Git ancestry. The CLI chooses one worktree/index/ref reader for required inventory, catalog, status, package and spike checks; historical pre-installation ranges are not required to contain future Skills. For review integrity retain the full observation binding (grant, repository, PR, base/head, numeric review/reviewer IDs, GraphQL node/login/databaseId, submission time and body hash); enumerate actual reviews and verify latest. At the second observation require the same identity and exact owner binding, not only identical text. Structural checks do not authenticate or replace the live owner and independent approval gates.

Canonical evidence preserves visible text beside same-line HTML comments. A visible conflicting verdict, open finding or extra route still counts. Standalone comments and fenced examples are excluded. Ambiguous placements (a comment splitting a token, interrupting visible evidence across lines, or leaving visible text after a standalone comment) deny validation rather than constructing or dropping a proof token. Comment-only Skill sections remain invalid. Manual case IDs and layers are read from declared table headers; a missing, duplicate or malformed declaration cannot waive required proof.

The forward evidence grammar discovers noncanonical rendered field labels (including alternate/ordered/list and quote markers) before checking the exact canonical field spelling: an alternate visible conflicting field is an error, never silently ignored or counted as positive proof. All required report tables and the Skill routing table share one visible-row parser; indentation and optional outer pipes do not hide rows. A required table must be contiguous with exact column names and widths; no visible continuation, second table or non-table content may follow it within that named section. Put supplemental prose under another heading. Escaped pipes in required evidence cells are unsupported; use separate prose/artifact references instead. The manual-case matrix uses the same cell grammar and must cover exactly the nonempty gate IDs in visible rows, regardless of hidden raw Markdown identifiers. The legacy evidence tuple route remains unchanged.

Indented code samples and fenced examples cannot establish required report fields or tables. Four visual columns (including tab stops) at a block boundary introduce indented code; a required pipe table's header and separator must not use code indentation. Actual continuation rows of a contiguous table remain counted even if indented. Field discovery strips Markdown link destinations and reference IDs while retaining labels, so a linked conflicting field is still denied; only exact canonical bullets establish positive proof. Keep explanatory text before required tables or under a separate heading, as in the supplied phase report template.

Preserve Markdown block boundaries when ignoring fenced/indented examples or standalone HTML comments: they cannot concatenate table fragments. Required tables start at a real block boundary, with uninterrupted header, separator and body; a sample outside a table remains harmless. Report-field discovery inspects rendered continuations (including wrapped link destinations) while accepting only exact canonical single-line fields. Standalone well-formed link reference definitions at a block boundary are metadata, not rendered fields; a definition-looking continuation of visible text or a wrapped/conflicting field must not create a PASS.

The forward evidence format deliberately supports a restricted top-level Markdown profile, not arbitrary rendered GFM. Reports, Skill routing and Skill sections reject raw HTML (including literal `<pre>`/`<textarea>` blocks), visible blockquotes, nested list containers, indented standalone code and multiline inline code. Use top-level fenced examples or complete same-line code spans for literal output, top-level bullets for fields, and contiguous pipe tables for case results. Normal links/reference definitions remain supported. A backtick fence's info string cannot contain backticks; a complete same-line span remains inline text, and an unbalanced span is rejected in proof mode. Only ASCII space or tab may follow a closing fence; Unicode whitespace does not end the code block. Non-Markdown line separators are unsupported in proof mode rather than being normalized into line breaks. Reference-definition-shaped paragraphs (including wrapped metadata) cannot satisfy a required Skill section; place substantive instructions in a separate blank-delimited paragraph. Multiple placeholder-only lines, paragraphs or list items (including simple formatting) cannot collectively satisfy a required section; at least one nonplaceholder instruction must remain. Semantic content quality still requires review. Indented continuation rows of an already-real table remain counted; no indentation or literal block can supply a positive header or verdict. Feature-spec narrative may retain simple quoted/sublists of plain prose and existing inline notation; these cannot supply evidence fields, headings or case rows. Use the actual report identity in template titles, replacing placeholders. This is a fail-closed syntax choice, not a general-purpose Markdown renderer. Historical exact-tuple compatibility is unchanged.

Forward feature review discovers rendered top-level ATX and Setext headings before enforcing the canonical Findings section; noncanonical or duplicate Findings headings and finding fields outside that section cannot supply or hide proof. Skill packages require exactly the six canonical level-two ATX headings, including rejection of extra rendered variants. Forward readiness and completion obtain required IDs from the visible declaration matrix, not prose or supplementary regression references; historical exact evidence replay retains its original lexical check. A manual PASS requires substantive actual observations, not explicit non-results, and a concrete Artifact/log reference: use a relative file path or HTTP(S) artifact URL, optionally a single inline link or code span. Empty links, bare labels and unresolved reference links do not prove a destination in this profile. The independent reviewer must still inspect the actual artifact and observation.

## 11. Parallel lanes and risk tiers (ADR-0032)

Machine-checked by `validate_lanes` and `validate_lane_ownership` (`scripts/governance_status.py`) and by `validate_lane_block` (`scripts/governance_gate.py`):

- `active_features` is a non-empty, duplicate-free list within `min(MAX_PARALLEL_LANES, max_parallel_lanes)`. Every entry belongs to `active_phase` and has an active status. Every execution-active feature is listed. The legacy scalar `active_feature` is read as a one-item list, and both keys at once are an error.
- With more than one lane:
  - every lane's dependencies are PASS;
  - every lane gate has `lane.owned_paths`, `lane.hub_claims` and an owner `lane.start` record;
  - owned paths are exact files or `dir/**` without `.` or `..` segments;
  - owned paths never cover a hub file or a protected path, even through a glob;
  - owned paths never overlap, compared case-insensitively;
  - each hub file is claimed by at most one lane.
- At commit or staged time, lanes come from the prior status. The changed set must be one of these, otherwise it is rejected:
  - exactly one lane's allowance. That lane edits only its own status entry, and widening a running lane needs a new owner start record.
  - status bookkeeping only;
  - planning-only work, never touching another running lane's docs or evidence;
  - an ADR-only publication;
  - a Tier L patch: a spec-declared `.tres`, `.tscn` or `.res` file of a PASS, non-running feature, outside every lane, with no embedded GDScript, and with a patch record.

  Protected paths additionally keep the prior-base grant rule. Grants are looked up only for listed lanes, and they never cover an unclaimed hub.
- `adr_text_is_accepted` accepts `- **Decision:** ACCEPTED` only for ADR-0032 and later. Earlier ADRs keep their recorded acceptance state, so the superseded ADR-0030 is not revived.

Not machine-checked, so review must verify them:

- that a lane's work semantically belongs to its feature;
- rebase-and-retest after each integration;
- authoritative replay identity for Tier L;
- the owner identity behind a start record.


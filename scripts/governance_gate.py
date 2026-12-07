from __future__ import annotations
import html
import re
from urllib.parse import urlsplit
from typing import Any
import fnmatch
from governance_config import (COMMIT_RE, MANUAL_EVIDENCE_FEATURES, SPEC_TEST_ID_RE, SHARED_HUB_FILES,
                               LANE_PATH_RE, PROTECTED_PATTERNS, skill_protected)
from governance_io import TextReader, fs_reader, parse_json_text, reader_path_exists, report_contains

def spec_test_ids(path:str,reader:TextReader)->set[str]: return set(SPEC_TEST_ID_RE.findall(reader(path) or ''))
def lane_path_protected(path:str)->bool:
    if not path.endswith('/**'):
        return skill_protected(path) or any(fnmatch.fnmatchcase(path,p) for p in PROTECTED_PATTERNS)
    root=path[:-3]
    return (skill_protected(root) or any(fnmatch.fnmatchcase(root+'/x',p) or p==root or p.startswith(root+'/')
                                        for p in PROTECTED_PATTERNS))
def validate_lane_block(feature_id:str,gate:Any,errors:list[str],multi_lane:bool)->dict[str,Any]|None:
    """ADR-0032 lane metadata. Optional while one lane runs; mandatory per lane when several run."""
    lane=gate.get('lane') if isinstance(gate,dict) else None
    if lane is None:
        if multi_lane: errors.append(f"{feature_id} runs in parallel and its gate requires a lane object")
        return None
    if not isinstance(lane,dict): errors.append(f"{feature_id} gate lane must be an object"); return None
    owned=lane.get('owned_paths'); claims=lane.get('hub_claims',[]); start=lane.get('start')
    if not isinstance(owned,list) or not owned or not all(isinstance(x,str) for x in owned):
        errors.append(f"{feature_id} lane.owned_paths must be a non-empty string list"); owned=[]
    for path in owned:
        root=path[:-3] if path.endswith('/**') else path
        hubs=[h for h in SHARED_HUB_FILES if h.casefold()==root.casefold() or (path.endswith('/**') and h.casefold().startswith(root.casefold()+'/'))]
        if not LANE_PATH_RE.fullmatch(path) or any(part in ('.','..') for part in path.split('/')): errors.append(f"{feature_id} lane path must be an exact file or dir/**: {path!r}")
        elif hubs: errors.append(f"{feature_id} lane may not own shared hub file {', '.join(sorted(hubs))} (via {path}); use hub_claims")
        elif lane_path_protected(path): errors.append(f"{feature_id} lane may not own protected path {path}")
    if not isinstance(claims,list) or not all(isinstance(x,str) for x in claims) or len(set(claims))!=len(claims):
        errors.append(f"{feature_id} lane.hub_claims must be a unique string list"); claims=[]
    for path in claims:
        if path not in SHARED_HUB_FILES: errors.append(f"{feature_id} lane hub claim is not a shared hub file: {path!r}")
    if multi_lane:
        if not isinstance(start,dict) or not all(isinstance(start.get(k),str) and start.get(k).strip() and start.get(k).strip().lower() not in {'pending','none','unassigned'} for k in ('approved_by','date','reference')):
            errors.append(f"{feature_id} parallel lane requires an owner start record (approved_by, date, reference)")
    return {'owned_paths':list(owned),'hub_claims':list(claims)}

def validate_feature_gate(feature_id:str,entry:dict[str,Any],errors:list[str],reader:TextReader=fs_reader,require_completion:bool=False)->None:
    gate_path=entry.get('gate_evidence')
    if not isinstance(gate_path,str) or not gate_path: errors.append(f"{feature_id} requires gate_evidence for READY or later"); return
    gate=parse_json_text(reader(gate_path),gate_path,errors)
    if gate is None: return
    if gate.get('schema_version')!=1: errors.append(f"{feature_id} gate schema_version must be 1")
    if gate.get('feature_id')!=feature_id: errors.append(f"{feature_id} gate feature_id mismatch: {gate.get('feature_id')!r}")
    spec=entry.get('spec')
    if gate.get('spec')!=spec: errors.append(f"{feature_id} gate spec mismatch: {gate.get('spec')!r} != {spec!r}")
    ready=gate.get('readiness')
    if not isinstance(ready,dict): errors.append(f"{feature_id} gate requires readiness object")
    else:
        if ready.get('verdict')!='READY': errors.append(f"{feature_id} readiness verdict must be READY")
        if ready.get('open_blocker')!=0 or ready.get('open_major')!=0: errors.append(f"{feature_id} readiness requires zero open BLOCKER/MAJOR")
        report=ready.get('report')
        if not reader_path_exists(reader,report): errors.append(f"{feature_id} readiness report is missing: {report!r}")
        elif isinstance(report,str): report_contains(reader,report,['Readiness verdict','READY'],errors,f"{feature_id} readiness")
    tests=gate.get('tests')
    if not isinstance(tests,dict): errors.append(f"{feature_id} gate requires tests object"); tests={}
    required=tests.get('required_case_ids')
    if not isinstance(required,list) or not required or not all(isinstance(x,str) and x for x in required): errors.append(f"{feature_id} gate tests.required_case_ids must be a non-empty string list"); required_set=set()
    else: required_set=set(required)
    legacy = require_completion and legacy_evidence_allowed(feature_id, entry, reader)
    snapshot = as_snapshot(reader)
    if isinstance(spec,str):
        # Retain the original lexical inventory on exact historical replay.
        # New readiness/completion uses only the declared visible case matrix.
        if legacy or (not require_completion and isinstance(snapshot, SnapshotReader)
                      and snapshot.historical(HISTORICAL_ROOTS)):
            missing=spec_test_ids(spec,reader)-required_set
            if missing: errors.append(f"{feature_id} gate is missing spec test IDs: {sorted(missing)}")
        elif not require_completion:
            manual_policy(feature_id, reader(spec) or '', errors, required_set)
    if not require_completion: return
    candidate=gate.get('candidate_commit')
    if not isinstance(candidate,str) or not COMMIT_RE.fullmatch(candidate): errors.append(f"{feature_id} completion gate requires candidate_commit SHA"); candidate=''
    if entry.get('verified_commit')!=candidate: errors.append(f"{feature_id} verified_commit must equal gate candidate_commit")
    if tests.get('verdict')!='PASS': errors.append(f"{feature_id} tests verdict must be PASS")
    passed=tests.get('passed_case_ids'); passed_set={x for x in passed if isinstance(x,str)} if isinstance(passed,list) else set()
    if not isinstance(passed,list): errors.append(f"{feature_id} tests.passed_case_ids must be a list")
    missing=required_set-passed_set
    if missing: errors.append(f"{feature_id} required test cases not passed: {sorted(missing)}")
    test_report=tests.get('report')
    if not reader_path_exists(reader,test_report): errors.append(f"{feature_id} test report is missing: {test_report!r}")
    elif isinstance(test_report,str): report_contains(reader,test_report,[candidate,'Report status','PASS'],errors,f"{feature_id} tests")
    manual=gate.get('manual_validation')
    if not isinstance(manual,dict): errors.append(f"{feature_id} gate requires manual_validation object")
    else:
        verdict=manual.get('verdict')
        if feature_id in MANUAL_EVIDENCE_FEATURES:
            if verdict!='PASS': errors.append(f"{feature_id} manual validation verdict must be PASS")
            if not reader_path_exists(reader,manual.get('report')): errors.append(f"{feature_id} manual validation report is missing: {manual.get('report')!r}")
        elif verdict=='NOT_REQUIRED':
            if not isinstance(manual.get('reason'),str) or not manual.get('reason','').strip(): errors.append(f"{feature_id} NOT_REQUIRED manual validation needs a reason")
        elif verdict!='PASS': errors.append(f"{feature_id} manual validation verdict must be PASS or NOT_REQUIRED")
    scope=gate.get('scope_audit')
    if not isinstance(scope,dict) or scope.get('verdict')!='PASS': errors.append(f"{feature_id} scope audit verdict must be PASS")
    else:
        if scope.get('candidate_commit')!=candidate: errors.append(f"{feature_id} scope audit candidate must equal gate candidate_commit")
        report=scope.get('report')
        if not reader_path_exists(reader,report): errors.append(f"{feature_id} scope audit report is missing: {report!r}")
        elif isinstance(report,str): report_contains(reader,report,[candidate,'Scope-audit verdict','PASS'],errors,f"{feature_id} scope")
    review=gate.get('review')
    if not isinstance(review,dict) or review.get('verdict')!='PASS': errors.append(f"{feature_id} review verdict must be PASS")
    else:
        if review.get('open_blocker')!=0 or review.get('open_major')!=0: errors.append(f"{feature_id} review requires zero open BLOCKER/MAJOR")
        if review.get('reviewed_commit')!=candidate: errors.append(f"{feature_id} review reviewed_commit must equal candidate_commit")
        report=review.get('report')
        if not reader_path_exists(reader,report): errors.append(f"{feature_id} review report is missing: {report!r}")
        elif isinstance(report,str): report_contains(reader,report,[candidate,'Overall verdict','PASS'],errors,f"{feature_id} review")
    dod=gate.get('dod')
    if not isinstance(dod,dict) or dod.get('verdict')!='COMPLETE': errors.append(f"{feature_id} DoD verdict must be COMPLETE")
    else:
        report=dod.get('report')
        if not reader_path_exists(reader,report): errors.append(f"{feature_id} DoD report is missing: {report!r}")
        elif isinstance(report,str): report_contains(reader,report,['DoD verdict','COMPLETE'],errors,f"{feature_id} DoD")
    remote=gate.get('remote_ci')
    if not isinstance(remote,dict) or remote.get('verdict') not in {'PENDING_AT_PUSH','PASS'}: errors.append(f"{feature_id} remote_ci verdict must be PENDING_AT_PUSH or PASS")
    elif remote.get('verdict')=='PASS' and not remote.get('run_url'): errors.append(f"{feature_id} remote_ci PASS requires run_url")
    if isinstance(test_report,str) and test_report not in entry.get('test_evidence',[]): errors.append(f"{feature_id} test report must be listed in test_evidence")
    review_report=review.get('report') if isinstance(review,dict) else None
    if isinstance(review_report,str) and review_report not in entry.get('review_evidence',[]): errors.append(f"{feature_id} review report must be listed in review_evidence")
    if not legacy:
        forward_feature_evidence(feature_id, entry, gate, reader, errors)

# ADR-0015 independently inventoried exact legacy evidence tuples. The first
# eight are the planning-base current records; the final two are only legal
# on their verified preinstallation history, not new restorations.
from governance_config import PHASE_FEATURES
from governance_io import (FULL_SHA, SnapshotReader, SnapshotError, as_snapshot,
                           blob_sha, canonical_json_sha, canonical_path,
                           exact_fields, outside_fences, reader_bytes, unquote_code,
                           markdown_table_cells, evidence_table, code_indented, markdown_heading, link_labels, visible_field_label,
                           visible_headings, field_sources)

HISTORICAL_ROOTS = (
    'dff97285ff53e1da466a5011f999f9a816548384',
    'ddb067e29638457cb481d91017bdf9cea017d689',
    '17d77769431061bd63f048300a8bf6a7127fd126',
    '6741c8e7bd5d0e072b667980ee2c94ea1c3fe927',
    '5e3024fa47340b2ea11ffb4f332cd15421cc34a0',
    '2f210d1495d71352094e86d362b26e66aca12db9',
)
# id, full tuple SHA-256, exact witness, current-at-planning-base
LEGACY_EVIDENCE = (
    ('P0', 'ef7080be76666927d84c22c84ab335b9c0340d114eea2cd315c335653a1513ec', '7d46908dce4581a183af6c273e7182d22f84ab07', True),
    ('P0-F01', '4ca02b51b56a6f31a5e5bc742154082b868e23fa042223c5bcdb73c6303d0388', '6403d9009735eab949e32f094496f04b9f479164', True),
    ('P0-F02', '2a5f637cad862a750acbde58665d65345b3839b8e281a8836901ac68258ca65b', '3e75ac998cba1bd80272258f7f1cc8ceab7be80c', True),
    ('P0-F03', '73b11ea0ca530b04db61724db15122a5693c36f6bfcd0ad75e6e4bd0d8d70361', '145174f7cbbc52e372e522a7f5ad64d83a0439a5', True),
    ('P0-F04', 'c86cad1a28c15d2ad67596074488b1ec8d8a06f90b72e192b6d56f6b93574f5c', 'a0e91b778306e8c90262363c977f64a1df8e72ec', True),
    ('P0-F05', '5937bcb9faf99358fe8ce564d056279d1a2d9512e1f1af067f43c38d80febe3e', '6e63463f98d38b2baa6b65ffe59ba3f0536ff6ac', True),
    ('P0-F06', 'b6005e686d9f636a9636235b4920e56613b59c2810ca34bbdd78637159c10a0c', '87874d3f2827e471a5833f47f7ac96b6ede4c230', True),
    ('P1-F01', 'd7565fb17220fe525fc414577ec6a31920a45b655f863121d285214663a04aff', '4af251ac74fb37550e3d8687f034ec232501669b', True),
    ('P1-F01', '19fa5a5f7212e2ce020e80107dcc4a15c227fba3dcba8344cb774694c632d25f', '6429dc82d19bfbd9b3f26a79b1466b79ba5b6c06', False),
    ('P1-F01', '1339fd63c32dde62cb0e1ef95ddc76bb61877a26c7718ef10265505117ac8934', 'cc59c215a76667aa938efa561190c84e6eea4ecf', False),
)


def evidence_tuple(identity: str, entry: dict, reader: TextReader) -> str | None:
    if not isinstance(entry, dict) or entry.get('status') != 'PASS':
        return None
    files = set()
    for key, value in entry.items():
        if not key.endswith('_evidence'):
            continue
        if isinstance(value, str):
            files.add(value)
        elif isinstance(value, list) and all(isinstance(v, str) for v in value):
            files.update(value)
        else:
            return None
    if '-' in identity:
        gate_path = entry.get('gate_evidence')
        if not canonical_path(gate_path):
            return None
        gate = parse_json_text(reader(gate_path), gate_path, [])
        if gate is None:
            return None
        for section in gate.values():
            if isinstance(section, dict) and section.get('report') is not None:
                if not canonical_path(section['report']):
                    return None
                files.add(section['report'])
    hashes = {}
    for path in files:
        raw = reader_bytes(reader, path)
        if raw is None:
            return None
        hashes[path] = blob_sha(raw)
    return canonical_json_sha({'id': identity, 'entry_sha256': canonical_json_sha(entry),
                               'candidate': entry.get('verified_commit'), 'files': hashes})


def legacy_evidence_allowed(identity: str, entry: dict, reader: TextReader) -> bool:
    reader = as_snapshot(reader)
    if not isinstance(reader, SnapshotReader):
        return False
    digest = evidence_tuple(identity, entry, reader)
    matches = [r for r in LEGACY_EVIDENCE if r[0] == identity and r[1] == digest]
    if len(matches) != 1:
        return False
    if reader.historical(HISTORICAL_ROOTS):
        return True
    # New snapshots may only carry the exact current tuple unchanged from
    # their actual parent/index HEAD; an earlier variant is never a loophole.
    if not matches[0][3]:
        return False
    prior = reader.prior()
    if prior is None:
        return False
    previous_status = parse_json_text(prior('docs/PROJECT_STATUS.json'), 'prior status', [])
    if previous_status is None:
        return False
    section = 'features' if '-' in identity else 'phases'
    old = previous_status.get(section, {}).get(identity)
    return evidence_tuple(identity, old, prior) == digest


def report_fields(path: Any, identity: str, reader: TextReader, errors: list[str], expected: dict[str, str],
                  extra: tuple[str, ...] = (), verdict_section: str = '10. Verdict') -> tuple[str, dict[str, str]]:
    label = f'{identity} forward report {path!r}'
    if not canonical_path(path) or not path.startswith(f'docs/evidence/{identity}/'):
        errors.append(f'{label}: report outside canonical evidence directory'); return '', {}
    text = reader(path)
    if text is None or reader_bytes(reader, path) is None:
        errors.append(f'{label}: missing or nonregular report'); return '', {}
    metadata = {'Feature', 'Phase', 'Tested candidate/commit', 'Reviewed candidate/commit', 'Tested commit/build', 'Verified commit/build', 'Report status', 'Gate status', *extra}
    sections = {key: None if key in metadata else verdict_section for key in (*expected, *extra)}
    fields = exact_fields(text, (*expected, *extra), errors, label, sections)
    for key, value in expected.items():
        if unquote_code(fields.get(key, '')) != value:
            errors.append(f'{label}: {key} must equal {value!r}')
    for key in extra:
        value = fields.get(key, '').strip()
        if not value or value.casefold() in {'pending', 'unknown', 'todo', 'tbd', 'n/a', 'not run'}:
            errors.append(f'{label}: {key} requires actual evidence')
    return text, fields


def table_rows(text: str, heading: str, columns: tuple[str, ...], errors: list[str], label: str) -> list[list[str]]:
    return evidence_table(text, heading, columns, errors, label)


def case_rows(text: str, heading: str, columns: tuple[str, ...], required: set[str], result_col: int,
              errors: list[str], label: str, exact: bool = True) -> list[list[str]]:
    rows = table_rows(text, heading, columns, errors, label)
    seen = set()
    for row in rows:
        case = row[0]
        if case in seen or case not in required or row[result_col] != 'PASS' or any(not cell for cell in row):
            errors.append(f'{label}: invalid/duplicate/non-PASS case {case!r}')
        seen.add(case)
    if not seen or (exact and seen != required):
        errors.append(f'{label}: mandatory case coverage mismatch')
    return rows


_PLACEHOLDER_ATOMS = {'todo', 'tbd', 'pending', 'unknown', 'placeholder',
                      'n', 'a', 'na', 'none', 'not', 'run', 'available', 'applicable'}
_PLACEHOLDER_PHRASES = {'todo', 'tbd', 'pending', 'unknown', 'placeholder',
                        'n a', 'na', 'none', 'not run', 'not available', 'not applicable',
                        'not observed', 'no result', 'no observation', 'no evidence',
                        'untested', 'unexecuted', 'unverified', 'skipped', 'inconclusive'}


def unresolved_placeholder(value: str) -> bool:
    """Required evidence cells need visible content beyond unresolved placeholders."""
    plain = link_labels(html.unescape(unquote_code(value))).casefold()
    tokens = re.findall(r'[^\W_]+', plain, flags=re.UNICODE)
    if not tokens:
        return True
    phrase = ' '.join(tokens)
    collapsed = ''.join(tokens)
    return (phrase in _PLACEHOLDER_PHRASES
            or bool(re.match(r'^(?:(?:was|were) )?not (?:yet )?(?:tested|executed|run|performed|verified|checked)\b', phrase))
            or collapsed in {'todo', 'tbd', 'placeholder', 'na', 'none', 'pending',
                             'unknown', 'notrun', 'notavailable', 'notapplicable', 'nottested'}
            or all(token in _PLACEHOLDER_ATOMS for token in tokens))


def concrete_artifact(value: str) -> bool:
    """Require a concrete reference, not merely a displayed Markdown label.

    This is structural proof only: the reviewer still inspects the artifact.
    Accept a relative file path or HTTP(S) artifact URL, optionally as an
    inline link or code span. Reference definitions and prose labels alone
    cannot prove a destination under this restricted evidence profile.
    """
    if unresolved_placeholder(value):
        return False
    target = html.unescape(unquote_code(value)).strip()
    match = re.fullmatch(r'\[[^\[\]]+\]\((\S+)\)', target)
    if match:
        target = match[1]
    if not target or unresolved_placeholder(target) or re.search(r'[\s\x00-\x1f\x7f<>\[\]]', target):
        return False
    if target.startswith(('https://', 'http://')):
        try:
            parsed = urlsplit(target)
            return bool(parsed.hostname and (parsed.path not in ('', '/') or parsed.query))
        except ValueError:
            return False
    return (canonical_path(target) and bool(re.fullmatch(r'[A-Za-z0-9_.@+%/-]+', target))
            and ('/' in target or bool(re.search(r'\.[A-Za-z0-9]{1,16}$', target))))


def evidence_links(identity: str, entry: dict, reader: TextReader, errors: list[str],
                   roles: dict[str, list[Any]]) -> None:
    """Status links must match the declared gate roles, not merely exist nearby."""
    for key, value in entry.items():
        if key.endswith('_evidence') and key not in roles:
            errors.append(f'{identity}: unexpected evidence role {key}')
    for key, expected in roles.items():
        value = entry.get(key, [])
        paths = [value] if isinstance(value, str) and key == 'gate_evidence' else value
        if (not isinstance(paths, list) or not all(isinstance(p, str) for p in paths)
                or len(paths) != len(set(paths)) or not all(isinstance(p, str) for p in expected)
                or set(paths) != set(expected)):
            errors.append(f'{identity}: {key} does not match canonical evidence roles'); continue
        for path in paths:
            if not canonical_path(path) or not path.startswith(f'docs/evidence/{identity}/') or reader_bytes(reader, path) is None:
                errors.append(f'{identity}: unrelated or missing {key} path {path!r}')


def manual_case_ids(feature: str, lines: list[str], errors: list[str],
                    required: set[str] | None = None) -> set[str]:
    """Classify manual cases from the one visible declaration matrix."""
    manual_ids: set[str] = set()
    seen: set[str] = set()
    declarations = 0
    i = 0
    while i < len(lines):
        if '|' not in lines[i]:
            i += 1
            continue
        start = i
        while i < len(lines) and '|' in lines[i]:
            i += 1
        block = lines[start:i]
        try:
            cells = [markdown_table_cells(line) for line in block]
        except SnapshotError as exc:
            # Only a declaration-shaped header is relevant here. A
            # supplementary evidence table may cite a Case ID legitimately.
            if 'Case ID' in block[0] and 'Layer' in block[0]:
                errors.append(f'{feature}: malformed manual-case table: {exc}')
            continue
        header = cells[0]
        setup_names = {'Setup/action', 'Setup', 'Action'}
        expected_names = {'Expected', 'Expected result'}
        declaration = ('Case ID' in header and 'Layer' in header
                       and bool(set(header) & setup_names)
                       and bool(set(header) & expected_names))
        if not declaration:
            continue
        declarations += 1
        if ((start > 0 and lines[start-1].strip() and not markdown_heading(lines[start-1]))
                or code_indented(block[0]) or (len(block)>1 and code_indented(block[1]))
                or len(set(header)) != len(header) or len(cells) < 3
                or any(len(row) != len(header) for row in cells)
                or not all(re.fullmatch(r':?-{3,}:?', c) for c in cells[1])):
            errors.append(f'{feature}: malformed or ambiguous manual-case table header/rows')
            continue
        case_col, layer_col = header.index('Case ID'), header.index('Layer')
        mode_col = header.index('Automated/manual') if 'Automated/manual' in header else None
        setup_cols = [header.index(name) for name in ('Setup/action', 'Setup', 'Action') if name in header]
        for row in cells[2:]:
            case, layer = row[case_col], row[layer_col]
            if (not SPEC_TEST_ID_RE.fullmatch(case) or not case.startswith(feature+'-')
                    or case in seen or not layer or layer.casefold() in {'n/a','todo','tbd','unknown','placeholder','...'}):
                errors.append(f'{feature}: missing, duplicate or invalid case/layer {case!r}')
                continue
            seen.add(case)
            setup = ' '.join(row[col] for col in setup_cols)
            layer_text = re.sub(r'[\x60*_~\\]', '', link_labels(html.unescape(unquote_code(layer))))
            layer_e = bool(re.search(r'(?<![A-Za-z0-9])E(?![A-Za-z0-9])', layer_text, re.I))
            mode = row[mode_col] if mode_col is not None else ''
            if mode_col is not None and unresolved_placeholder(mode):
                errors.append(f'{feature}: missing or placeholder Automated/manual value for {case}')
            mode_text = re.sub(r'[\x60*_~\\]', '', link_labels(html.unescape(unquote_code(mode))))
            explicit_manual = bool(re.search(r'\b(manual|physical|playtest|human|both)\b', mode_text, re.I))
            if (layer_e or explicit_manual
                    or re.search(r'\b(manual|physical|playtest|human)\b', layer_text, re.I)
                    or re.match(r'^(?:physical|manual|human playtest)\b', setup, re.I)):
                manual_ids.add(case)
    if required is not None:
        if declarations != 1:
            errors.append(f'{feature}: expected exactly one visible case matrix declaration, found {declarations}')
        if seen != required or not seen:
            errors.append(f'{feature}: case matrix forward required IDs must equal declared IDs exactly; missing={sorted(required-seen)}, extra={sorted(seen-required)}')
    return manual_ids


def manual_policy(feature: str, spec: str, errors: list[str],
                  required: set[str] | None = None) -> tuple[bool, set[str], str | None]:
    """Fail closed on manual exemptions; only a specific spec opt-out can waive optional work."""
    try:
        lines = outside_fences(spec, proof=True, spec_prose=True)
    except SnapshotError as exc:
        errors.append(f'{feature}: manual policy/case matrix unreadable: {exc}'); return True, set(), None
    count = len(errors)
    manual_ids = manual_case_ids(feature, lines, errors, required)
    mandatory = (len(errors) != count or feature in MANUAL_EVIDENCE_FEATURES or feature == 'P0-F03' or bool(manual_ids)
                 or any(re.match(r'^\s*## .*manual.*(?:mandatory|required)\b', line, re.I) for line in lines))
    positions = [i for i, line in enumerate(lines) if re.fullmatch(r'## (?:\d+\. )?Manual validation', line)]
    justification = None
    if len(positions) == 1:
        i = positions[0] + 1
        stop = next((j for j in range(i, len(lines)) if re.match(r'^\s*#{1,6}\s+', lines[j])), len(lines))
        block = lines[i:stop]
        if '- **Manual validation:** NOT_REQUIRED' in block:
            fields = exact_fields('\n'.join(block), ('Manual validation','Manual justification'), errors, feature)
            reason = fields.get('Manual justification','')
            if (fields.get('Manual validation') == 'NOT_REQUIRED' and reason and
                    reason.casefold() not in {'n/a','none','todo','tbd','pending','unknown','not required'}):
                justification = reason
    return mandatory, manual_ids, justification


def phase_findings(text: str, errors: list[str], phase: str) -> None:
    rows = table_rows(text, 'Open findings and known issues',
                      ('ID', 'Severity', 'Status', 'Impact', 'Tracking/reference'), errors, phase)
    seen = set()
    for row in rows:
        identity, severity, status, impact, tracking = row
        if (not all(row) or identity in seen or severity not in {'BLOCKER','MAJOR','MINOR','NOTE'}
                or status not in {'OPEN','FIXED_PENDING_RETEST','VERIFIED','ACCEPTED_KNOWN_ISSUE'}):
            errors.append(f'{phase}: invalid/duplicate phase finding {identity!r}')
        elif severity in {'BLOCKER','MAJOR'} and status != 'VERIFIED':
            errors.append(f'{phase}: blocking finding {identity} contradicts zero open findings')
        seen.add(identity)


def feature_review_findings(text: str, fields: dict[str, str], errors: list[str], feature: str) -> None:
    """Discover rendered Findings headings, then require canonical proof."""
    try:
        lines = outside_fences(text, proof=True)
    except SnapshotError:
        # report_fields/exact_fields already records the structural failure.
        return
    headings = visible_headings(lines)

    def heading_label(title: str) -> str:
        plain = re.sub(r'[\x60*_~\\]', '', link_labels(html.unescape(title)))
        return ' '.join(plain.split()).casefold()

    def has_finding_fields(block: list[str]) -> bool:
        return any(visible_field_label(value) in {'severity', 'status'}
                   for line, logical in field_sources(block) for value in (line, logical))

    sections = [h for h in headings if heading_label(h[2]) == '7. findings']
    if len(sections) > 1 or (sections and sections[0][1:] != (2, '7. Findings', True)):
        errors.append(f'{feature}: duplicate or noncanonical review Findings section')
        return
    if not sections:
        if has_finding_fields(lines):
            errors.append(f'{feature}: review finding fields require the canonical Findings section')
        return
    start = sections[0][0] + 1
    end = next((i for i, level, _, _ in headings if i >= start and level <= 2), len(lines))
    if has_finding_fields(lines[:start]) or has_finding_fields(lines[end:]):
        errors.append(f'{feature}: review finding fields outside canonical Findings section')
    items = [h for h in headings if start <= h[0] < end and h[1] == 3]
    if any(not h[3] for h in items):
        errors.append(f'{feature}: review finding requires a canonical level-three finding heading')
        return
    starts = [h[0] for h in items]
    if has_finding_fields(lines[start:(starts[0] if starts else end)]):
        errors.append(f'{feature}: review finding fields require a canonical level-three finding heading')
    open_counts = {'BLOCKER': 0, 'MAJOR': 0}
    seen: set[str] = set()
    for index, item_start in enumerate(starts):
        item_end = starts[index+1] if index+1 < len(starts) else end
        title = lines[item_start][4:].strip()
        identity = title.split(' — ', 1)[0].strip()
        if not identity or identity.startswith('<') or identity in seen:
            errors.append(f'{feature}: invalid or duplicate review finding {identity!r}')
            continue
        seen.add(identity)
        block = '\n'.join(lines[item_start:item_end])
        values = exact_fields(block, ('Severity', 'Status'), errors, f'{feature} review finding {identity}')
        severity = values.get('Severity', '')
        status = values.get('Status', '')
        if severity not in {'BLOCKER','MAJOR','MINOR','NOTE'} or status not in {'OPEN','FIXED_PENDING_RETEST','VERIFIED','ACCEPTED_KNOWN_ISSUE'}:
            errors.append(f'{feature}: invalid severity/status for review finding {identity}')
            continue
        if severity in open_counts and status != 'VERIFIED':
            open_counts[severity] += 1
    for severity, key in (('BLOCKER', 'Open BLOCKER count'), ('MAJOR', 'Open MAJOR count')):
        raw = unquote_code(fields.get(key, ''))
        if raw.isdigit() and int(raw) != open_counts[severity]:
            errors.append(f'{feature}: {key} does not match declared finding statuses')


def forward_feature_evidence(feature: str, entry: dict, gate: dict, reader: TextReader, errors: list[str]) -> None:
    reader = as_snapshot(reader)
    candidate = gate.get('candidate_commit')
    if not isinstance(candidate, str) or not FULL_SHA.fullmatch(candidate) or candidate == '0' * 40:
        errors.append(f'{feature}: forward completion requires full nonzero candidate SHA'); return
    if isinstance(reader, SnapshotReader) and not reader.candidate_exists(candidate):
        errors.append(f'{feature}: candidate is not a verified ancestor of snapshot')
    if not isinstance(entry.get('gate_evidence'), str) or entry['gate_evidence'] != f'docs/evidence/{feature}/gate.json':
        errors.append(f'{feature}: noncanonical gate path')
    tests = gate.get('tests') or {}; review = gate.get('review') or {}; scope = gate.get('scope_audit') or {}; dod = gate.get('dod') or {}; manual = gate.get('manual_validation') or {}
    if not all(isinstance(x, dict) for x in (tests, review, scope, dod, manual)):
        return
    expected_manual = [manual.get('report')] if manual.get('verdict') == 'PASS' else []
    evidence_links(feature, entry, reader, errors, {
        'gate_evidence': [f'docs/evidence/{feature}/gate.json'],
        'test_evidence': [tests.get('report')],
        'review_evidence': [review.get('report'), scope.get('report'), dod.get('report')],
        'playtest_evidence': expected_manual})
    required = tests.get('required_case_ids', [])
    passed = tests.get('passed_case_ids', [])
    if (not isinstance(required, list) or not all(isinstance(x, str) for x in required) or not required
            or len(required) != len(set(required))):
        errors.append(f'{feature}: forward required IDs must be a nonempty unique list'); return
    # manual_policy below binds the complete required inventory to the
    # actual visible declaration matrix, not prose references to old tests.
    if not isinstance(passed, list) or not all(isinstance(x, str) for x in passed) or len(passed) != len(set(passed)) or set(passed) != set(required):
        errors.append(f'{feature}: forward passed IDs must equal required IDs exactly')
    test, _ = report_fields(tests.get('report'), feature, reader, errors,
                            {'Feature': feature, 'Tested candidate/commit': candidate, 'Report status': 'PASS', 'Verdict': 'PASS'}, verdict_section='15. Verdict')
    case_rows(test, '5. Mandatory case results', ('Case ID', 'Layer', 'Expected result', 'Actual result', 'Result', 'Repetitions/duration', 'Artifact/log'),
              set(required), 4, errors, f'{feature} test report')
    review_path = review.get('report')
    review_text, review_fields = report_fields(review_path, feature, reader, errors,
                  {'Feature': feature, 'Reviewed candidate/commit': candidate, 'Scope-audit verdict': 'PASS',
                   'Overall verdict': 'PASS', 'DoD verdict': 'COMPLETE', 'Open BLOCKER count': '0', 'Open MAJOR count': '0'})
    feature_review_findings(review_text, review_fields, errors, feature)
    for section, label, value in ((scope, 'Scope-audit verdict', 'PASS'), (dod, 'DoD verdict', 'COMPLETE')):
        path = section.get('report')
        if path != review_path:
            report_fields(path, feature, reader, errors, {'Feature': feature, 'Reviewed candidate/commit': candidate, label: value})
        if path not in entry.get('review_evidence', []):
            errors.append(f'{feature}: {label} report must be listed in review_evidence')
    for section in gate.values():
        if isinstance(section, dict) and section.get('report') is not None:
            path = section['report']
            if not canonical_path(path) or not path.startswith(f'docs/evidence/{feature}/') or reader_bytes(reader, path) is None:
                errors.append(f'{feature}: gate report outside canonical evidence directory or missing: {path!r}')
    spec = reader(str(entry.get('spec', ''))) or ''
    mandatory, expected_manual_ids, justification = manual_policy(feature, spec, errors, set(required))
    if manual.get('verdict') == 'PASS':
        path = manual.get('report')
        text, _ = report_fields(path, feature, reader, errors, {'Feature': feature, 'Tested commit/build': candidate, 'Verdict': 'PASS'},
                                ('Tester', 'Engine/build configuration', 'Hardware/display', 'Scenario/spec'), verdict_section='Decision')
        if path not in entry.get('playtest_evidence', []):
            errors.append(f'{feature}: manual report must be listed in playtest_evidence')
        columns = ('Case ID', 'Scenario', 'Observed', 'Result', 'Artifact/log')
        manual_rows = case_rows(text, 'Required manual cases', columns, set(required), 3, errors, f'{feature} manual report', exact=False)
        for row in manual_rows:
            if unresolved_placeholder(row[2]) or not concrete_artifact(row[4]):
                errors.append(f'{feature} manual report: PASS case {row[0]!r} requires substantive Observed and Artifact/log evidence')
        seen = {r[0] for r in manual_rows}
        if not expected_manual_ids <= seen:
            errors.append(f'{feature}: missing explicit manual spec cases: {sorted(expected_manual_ids-seen)}')
    elif manual.get('verdict') == 'NOT_REQUIRED':
        if mandatory or justification is None or manual.get('reason') != justification:
            errors.append(f'{feature}: manual NOT_REQUIRED violates spec/policy or lacks matching explicit justification')
        if manual.get('report') is not None or entry.get('playtest_evidence', []):
            errors.append(f'{feature}: NOT_REQUIRED cannot retain conflicting manual evidence')



def validate_phase_evidence(phase: str, entry: dict, features: dict, reader: TextReader, errors: list[str]) -> None:
    reader = as_snapshot(reader)
    if legacy_evidence_allowed(phase, entry, reader):
        return
    candidate = entry.get('verified_commit')
    if not isinstance(candidate, str) or not FULL_SHA.fullmatch(candidate) or candidate == '0' * 40:
        errors.append(f'{phase}: forward phase requires full nonzero candidate SHA'); return
    if isinstance(reader, SnapshotReader) and not reader.candidate_exists(candidate):
        errors.append(f'{phase}: phase candidate is not a verified ancestor of snapshot')
    path = f'docs/evidence/{phase}/phase-gate-report.md'
    evidence_links(phase, entry, reader, errors, {'gate_evidence': [path]})
    if path not in (entry.get('gate_evidence') or []):
        errors.append(f'{phase}: canonical phase report must be listed in gate_evidence')
    text, _ = report_fields(path, phase, reader, errors, {'Phase': phase, 'Verified commit/build': candidate,
                          'Gate status': 'PASS', 'Verdict': 'PASS', 'Open BLOCKER count': '0', 'Open MAJOR count': '0'}, verdict_section='Verdict')
    phase_findings(text, errors, phase)
    rows = table_rows(text, 'Feature status', ('Feature', 'Status', 'Test evidence', 'Review evidence', 'Verified commit'), errors, phase)
    seen = set()
    for row in rows:
        fid, status, tests, review, verified = [unquote_code(x) for x in row]
        feature = features.get(fid) or {}
        if fid in seen or fid not in PHASE_FEATURES[phase] or status != feature.get('status') or status not in {'PASS', 'DEFERRED'}:
            errors.append(f'{phase}: invalid or duplicate member {fid!r}')
        elif status == 'PASS' and (verified != feature.get('verified_commit') or not FULL_SHA.fullmatch(verified)
                                   or tests not in feature.get('test_evidence', []) or review not in feature.get('review_evidence', [])):
            errors.append(f'{phase}: inconsistent evidence/candidate for {fid}')
        elif status == 'PASS' and isinstance(reader, SnapshotReader) and not reader.ancestor(verified, candidate):
            errors.append(f'{phase}: phase candidate does not contain verified member {fid}')
        elif status == 'DEFERRED' and (verified != 'N/A' or review != feature.get('defer_adr')):
            errors.append(f'{phase}: deferred member requires accepted ADR and N/A candidate: {fid}')
        seen.add(fid)
    if seen != set(PHASE_FEATURES[phase]):
        errors.append(f'{phase}: phase report member inventory mismatch')

from __future__ import annotations
from typing import Any
from governance_config import COMMIT_RE, MANUAL_EVIDENCE_FEATURES, SPEC_TEST_ID_RE
from governance_io import TextReader, fs_reader, parse_json_text, reader_path_exists, report_contains

def spec_test_ids(path:str,reader:TextReader)->set[str]: return set(SPEC_TEST_ID_RE.findall(reader(path) or ''))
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
    if isinstance(spec,str):
        missing=spec_test_ids(spec,reader)-required_set
        if missing: errors.append(f"{feature_id} gate is missing spec test IDs: {sorted(missing)}")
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

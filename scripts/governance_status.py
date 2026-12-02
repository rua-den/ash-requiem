from __future__ import annotations
import csv,re
from pathlib import Path
from typing import Any
from governance_config import *
from governance_io import TextReader,fs_reader,reader_path_exists,path_label
from governance_gate import validate_feature_gate

def read_spec_status(path:str,errors:list[str],reader:TextReader=fs_reader)->str|None:
    text=reader(path)
    if text is None: errors.append(f"missing feature spec: {path}"); return None
    m=re.search(r"^- \*\*Status:\*\*\s+([A-Z_]+)\s*$",text,re.MULTILINE)
    if not m: errors.append(f"feature spec has no canonical status line: {path}"); return None
    return m.group(1)
def require_evidence_paths(feature_id:str,entry:dict[str,Any],key:str,errors:list[str],reader:TextReader)->None:
    values=entry.get(key)
    if not isinstance(values,list) or not values: errors.append(f"{feature_id} PASS requires non-empty {key}"); return
    for value in values:
        if not reader_path_exists(reader,value): errors.append(f"{feature_id} references missing {key} file: {value!r}")
def validate_required_files(errors:list[str])->None:
    for value in sorted(REQUIRED_FILES):
        if not (ROOT/value).is_file(): errors.append(f"missing required file: {value}")
def extract_markdown_ids(path:Path,pattern:re.Pattern[str],errors:list[str])->set[str]:
    try: text=path.read_text(encoding='utf-8')
    except FileNotFoundError: errors.append(f"missing canonical file: {path_label(path)}"); return set()
    return set(pattern.findall(text))
def validate_catalog(errors:list[str])->None:
    catalog=extract_markdown_ids(ROOT/'docs/FEATURE_CATALOG.md',re.compile(r"^##\s+(P\d-F\d{2})\s+—",re.MULTILINE),errors)
    expected=set(FEATURE_DEPENDENCIES)
    if catalog!=expected: errors.append(f"FEATURE_CATALOG.md IDs mismatch: missing={sorted(expected-catalog)}, extra={sorted(catalog-expected)}")
    roadmap=extract_markdown_ids(ROOT/'docs/ROADMAP.md',re.compile(r"^##\s+(P\d)\s+—",re.MULTILINE),errors)
    phases=set(PHASE_FEATURES)
    if roadmap!=phases: errors.append(f"ROADMAP.md phase IDs mismatch: missing={sorted(phases-roadmap)}, extra={sorted(roadmap-phases)}")
def adr_text_is_accepted(text:str|None)->bool:
    if not text: return False
    status=bool(re.search(r"^- \*\*Status:\*\*\s+ACCEPTED\s*$",text,re.MULTILINE))
    decision=bool(re.search(r"^- Decision:\s+ACCEPTED\s*$",text,re.MULTILINE))
    owner=re.search(r"^- (?:Accepted by|Accepted/rejected by):\s+(.+?)\s*$",text,re.MULTILINE)
    return status and decision and bool(owner and owner.group(1).strip().lower() not in {'pending','unassigned','none'})
def validate_status(status:dict[str,Any],errors:list[str],warnings:list[str],reader:TextReader=fs_reader)->None:
    if status.get('schema_version')!=1: errors.append('PROJECT_STATUS.json schema_version must be 1')
    goal=status.get('goal_lock')
    if not isinstance(goal,dict): errors.append('PROJECT_STATUS.json goal_lock must be an object')
    else:
        if goal.get('id')!=GOAL_ID: errors.append(f"goal_lock.id must remain {GOAL_ID}")
        if goal.get('revision')!=GOAL_REVISION: errors.append(f"goal_lock.revision must remain {GOAL_REVISION} unless an accepted ADR updates it")
        if goal.get('statement')!=GOAL_STATEMENT: errors.append('goal_lock.statement differs from the protected AR-CLV1 statement')
    phases=status.get('phases'); features=status.get('features')
    if not isinstance(phases,dict): errors.append('PROJECT_STATUS.json phases must be an object'); return
    if not isinstance(features,dict): errors.append('PROJECT_STATUS.json features must be an object'); return
    if set(phases)!=set(PHASE_FEATURES): errors.append(f"status phase keys mismatch: missing={sorted(set(PHASE_FEATURES)-set(phases))}, extra={sorted(set(phases)-set(PHASE_FEATURES))}")
    if set(features)!=set(FEATURE_DEPENDENCIES): errors.append(f"status feature keys mismatch: missing={sorted(set(FEATURE_DEPENDENCIES)-set(features))}, extra={sorted(set(features)-set(FEATURE_DEPENDENCIES))}")
    order=list(PHASE_FEATURES)
    for i,pid in enumerate(order):
        entry=phases.get(pid)
        if not isinstance(entry,dict): errors.append(f"{pid} status entry must be an object"); continue
        st=entry.get('status')
        if st not in PHASE_STATUSES: errors.append(f"{pid} has invalid phase status {st!r}"); continue
        if i and st in {'READY','IN_PROGRESS','REVIEW','PASS'}:
            prev=phases.get(order[i-1]); prevst=prev.get('status') if isinstance(prev,dict) else None
            if prevst!='PASS': errors.append(f"{pid} cannot be {st} before {order[i-1]} is PASS")
        if st=='PASS':
            for fid in PHASE_FEATURES[pid]:
                fe=features.get(fid); fst=fe.get('status') if isinstance(fe,dict) else None
                if fst not in {'PASS','DEFERRED'}: errors.append(f"{pid} PASS requires {fid} PASS or DEFERRED, found {fst!r}")
            gate=entry.get('gate_evidence')
            if not isinstance(gate,list) or not gate: errors.append(f"{pid} PASS requires gate_evidence")
            else:
                for path in gate:
                    if not reader_path_exists(reader,path): errors.append(f"{pid} references missing gate evidence: {path!r}")
            if not isinstance(entry.get('verified_commit'),str) or not COMMIT_RE.fullmatch(entry.get('verified_commit','')): errors.append(f"{pid} PASS requires a verified_commit SHA")
        if st=='BLOCKED' and not entry.get('notes'): warnings.append(f"{pid} is BLOCKED without explanatory notes")
    active=[]
    for fid,deps in FEATURE_DEPENDENCIES.items():
        entry=features.get(fid)
        if not isinstance(entry,dict): errors.append(f"{fid} status entry must be an object"); continue
        st=entry.get('status')
        if st not in FEATURE_STATUSES: errors.append(f"{fid} has invalid feature status {st!r}"); continue
        if st in EXECUTION_ACTIVE: active.append(fid)
        phase=fid.split('-')[0]; pe=phases.get(phase); pst=pe.get('status') if isinstance(pe,dict) else None
        if st in STARTABLE_OR_LATER:
            for dep in deps:
                de=features.get(dep); dst=de.get('status') if isinstance(de,dict) else None
                if dst!='PASS': errors.append(f"{fid} cannot be {st}; dependency {dep} is {dst!r}, not PASS")
            if pst not in {'READY','IN_PROGRESS','REVIEW','PASS'}: errors.append(f"{fid} is {st} while phase {phase} is {pst!r}")
        spec=entry.get('spec')
        if st!='PLANNED':
            if not isinstance(spec,str) or not spec: errors.append(f"{fid} {st} requires a spec path")
            elif not reader_path_exists(reader,spec): errors.append(f"{fid} references missing spec: {spec!r}")
            else:
                ss=read_spec_status(spec,errors,reader)
                if ss is not None and ss!=st: errors.append(f"{fid} status mismatch: PROJECT_STATUS={st}, spec={ss} ({spec})")
        if st in STARTABLE_OR_LATER: validate_feature_gate(fid,entry,errors,reader,st=='PASS')
        if st=='PASS':
            require_evidence_paths(fid,entry,'test_evidence',errors,reader); require_evidence_paths(fid,entry,'review_evidence',errors,reader)
            if fid in MANUAL_EVIDENCE_FEATURES: require_evidence_paths(fid,entry,'playtest_evidence',errors,reader)
            if entry.get('blockers',[]): errors.append(f"{fid} PASS cannot retain blockers: {entry.get('blockers')!r}")
        elif st=='BLOCKED':
            if not isinstance(entry.get('blockers'),list) or not entry.get('blockers'): errors.append(f"{fid} BLOCKED requires a non-empty blockers list")
        elif st=='DEFERRED':
            adr=entry.get('defer_adr')
            if not reader_path_exists(reader,adr): errors.append(f"{fid} DEFERRED requires an existing defer_adr")
            elif not adr_text_is_accepted(reader(str(adr))): errors.append(f"{fid} defer_adr is not owner-accepted: {adr}")
    if len(active)>1: errors.append(f"only one execution-active feature is allowed by default, found: {active}")
    ap=status.get('active_phase'); af=status.get('active_feature')
    if ap not in PHASE_FEATURES: errors.append(f"active_phase is invalid: {ap!r}")
    if af not in FEATURE_DEPENDENCIES: errors.append(f"active_feature is invalid: {af!r}")
    else:
        if ap!=af.split('-')[0]: errors.append(f"active_feature {af} does not belong to active_phase {ap}")
        ae=features.get(af); ast=ae.get('status') if isinstance(ae,dict) else None
        if ast not in {'READY','IN_PROGRESS','TESTING','REVIEW','FIXING','BLOCKED'}: errors.append(f"active_feature {af} has non-active status {ast!r}")
        if active and af not in active: errors.append(f"execution-active feature {active[0]} is not active_feature {af}")
def validate_asset_manifest(errors:list[str])->None:
    path=ROOT/'docs/asset_manifest.csv'
    if not path.is_file(): errors.append('missing docs/asset_manifest.csv'); return
    required={"id","local_path","kind","title","author","source_url","source_version","license","license_proof","commercial_use","modification_allowed","attribution_required","share_alike_or_copyleft","imported_or_created_date","feature_id","status","notes"}
    with path.open('r',encoding='utf-8',newline='') as h: reader=csv.DictReader(h); fields=set(reader.fieldnames or []); rows=list(reader)
    if fields!=required: errors.append(f"asset_manifest.csv columns mismatch: missing={sorted(required-fields)}, extra={sorted(fields-required)}"); return
    ids=set(); paths=set()
    for n,row in enumerate(rows,2):
        iid=row.get('id','').strip(); local=row.get('local_path','').strip().replace('\\','/'); st=row.get('status','').strip()
        if not iid: errors.append(f"asset_manifest.csv:{n} missing id")
        elif iid in ids: errors.append(f"asset_manifest.csv:{n} duplicate id {iid}")
        ids.add(iid)
        if local in paths and local: errors.append(f"asset_manifest.csv:{n} duplicate local_path {local}")
        if local: paths.add(local)
        if st not in {'APPROVED','PROJECT_OWNED','REJECTED','REMOVED'}: errors.append(f"asset_manifest.csv:{n} invalid status {st!r}"); continue
        exists=bool(local) and (ROOT/local).is_file()
        if st in {'APPROVED','PROJECT_OWNED'}:
            if not exists: errors.append(f"asset_manifest.csv:{n} active item path does not exist: {local!r}")
            for field in ('title','author','license','imported_or_created_date','feature_id'):
                if not row.get(field,'').strip(): errors.append(f"asset_manifest.csv:{n} active item missing {field}")
            if st=='APPROVED':
                for field in ('source_url','license_proof','commercial_use','modification_allowed'):
                    if not row.get(field,'').strip(): errors.append(f"asset_manifest.csv:{n} approved item missing {field}")
                if row.get('commercial_use','').strip().upper() not in {'YES','TRUE'}: errors.append(f"asset_manifest.csv:{n} approved item is not confirmed for commercial use")
        elif exists: errors.append(f"asset_manifest.csv:{n} {st} item still exists: {local}")
    excluded={'.git','.godot','docs','.github'}
    for p in ROOT.rglob('*'):
        if not p.is_file() or p.suffix.lower() not in ASSET_EXTENSIONS: continue
        rel=p.relative_to(ROOT).as_posix()
        if p.relative_to(ROOT).parts[0] in excluded or rel.endswith('.import'): continue
        if rel not in paths: errors.append(f"asset-like file is missing from asset_manifest.csv: {rel}")
def validate_spike_isolation(errors:list[str])->None:
    for base_name in ('game','addons'):
        base=ROOT/base_name
        if not base.is_dir(): continue
        for p in base.rglob('*'):
            if not p.is_file() or p.suffix.lower() not in {'.gd','.tscn','.tres','.gdshader','.cs'}: continue
            try: text=p.read_text(encoding='utf-8')
            except UnicodeDecodeError: continue
            if 'res://spikes/' in text or re.search(r'(?:^|[\"\'])\.\.?/spikes/',text): errors.append(f"production file references disposable spike code: {path_label(p)}")

from __future__ import annotations
import fnmatch
import json
import re
from pathlib import Path
from typing import Any
from governance_config import *
from governance_io import TextReader,fs_reader,reader_path_exists,path_label,as_snapshot,SnapshotReader
from governance_gate import validate_feature_gate, validate_phase_evidence, validate_lane_block
from governance_io import parse_json_text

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
def validate_required_files(errors:list[str], reader:TextReader|None=None, skills_required:bool=True)->None:
    required = REQUIRED_FILES if skills_required else REQUIRED_FILES - SKILL_FILES - SKILL_TOOL_FILES
    for value in sorted(required):
        present = (ROOT/value).is_file() if reader is None else reader_path_exists(reader, value)
        if not present: errors.append(f"missing required file: {value}")

def extract_markdown_ids(path:Path,pattern:re.Pattern[str],errors:list[str],reader:TextReader|None=None)->set[str]:
    if reader is not None:
        text=reader(path.relative_to(ROOT).as_posix())
    else:
        try: text=path.read_text(encoding='utf-8')
        except (FileNotFoundError,UnicodeDecodeError): text=None
    if text is None:
        errors.append(f"missing canonical file: {path_label(path)}"); return set()
    return set(pattern.findall(text))

def validate_catalog(errors:list[str],reader:TextReader|None=None)->None:
    catalog=extract_markdown_ids(ROOT/'docs/FEATURE_CATALOG.md',re.compile(r"^##\s+(P\d-F\d{2})\s+—",re.MULTILINE),errors,reader)
    expected=set(FEATURE_DEPENDENCIES)
    if catalog!=expected: errors.append(f"FEATURE_CATALOG.md IDs mismatch: missing={sorted(expected-catalog)}, extra={sorted(catalog-expected)}")
    roadmap=extract_markdown_ids(ROOT/'docs/ROADMAP.md',re.compile(r"^##\s+(P\d)\s+—",re.MULTILINE),errors,reader)
    phases=set(PHASE_FEATURES)
    if roadmap!=phases: errors.append(f"ROADMAP.md phase IDs mismatch: missing={sorted(phases-roadmap)}, extra={sorted(roadmap-phases)}")
# ADR-0032: bold `Decision` markup is accepted only for ADR-0032 and later.
# Earlier ADRs keep their recorded meaning; e.g. ADR-0030 stays unaccepted.
RELAXED_ADR_FROM = 32
def adr_relaxed(path:str|None)->bool:
    m=re.search(r'(?:^|/)ADR-(\d{4})-[^/]+\.md$',path or '')
    return bool(m) and int(m.group(1))>=RELAXED_ADR_FROM
def adr_text_is_accepted(text:str|None,path:str|None=None)->bool:
    if not text: return False
    status_re=r"^- (?:Status:|\*\*Status:\*\*)\s+ACCEPTED\s*$" if adr_relaxed(path) else r"^- \*\*Status:\*\*\s+ACCEPTED\s*$"
    status=bool(re.search(status_re,text,re.MULTILINE))
    decision_re=r"^- (?:Decision:|\*\*Decision:\*\*)\s+ACCEPTED\s*$" if adr_relaxed(path) else r"^- Decision:\s+ACCEPTED\s*$"
    decision=bool(re.search(decision_re,text,re.MULTILINE))
    owner=re.search(r"^- (?:Accepted by|Accepted/rejected by):\s+(.+?)\s*$",text,re.MULTILINE)
    return status and decision and bool(owner and owner.group(1).strip().lower() not in {'pending','unassigned','none'})
def validate_status(status:dict[str,Any],errors:list[str],warnings:list[str],reader:TextReader=fs_reader)->None:
    reader = as_snapshot(reader)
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
            validate_phase_evidence(pid, entry, features, reader, errors)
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
            elif not adr_text_is_accepted(reader(str(adr)),str(adr)): errors.append(f"{fid} defer_adr is not owner-accepted: {adr}")
    validate_lanes(status,features,active,errors,reader)
def active_features_of(status:dict[str,Any]|None)->list[str]:
    """ADR-0032 lanes. The legacy scalar `active_feature` is read as a one-lane list."""
    status=status or {}
    value=status.get('active_features')
    if value is None and 'active_feature' in status: value=[status.get('active_feature')]
    return list(value) if isinstance(value,list) else []
def lane_cap(status:dict[str,Any])->int:
    requested=status.get('max_parallel_lanes',MAX_PARALLEL_LANES)
    return min(MAX_PARALLEL_LANES,requested) if isinstance(requested,int) and not isinstance(requested,bool) and requested>=1 else 0
def read_lane(fid:str,status:dict[str,Any],reader:TextReader|None,errors:list[str],multi:bool)->dict[str,Any]|None:
    features=status.get('features') if isinstance(status.get('features'),dict) else {}
    entry=features.get(fid) if isinstance(fid,str) else None
    gate_path=entry.get('gate_evidence') if isinstance(entry,dict) else None
    if reader is None or not isinstance(gate_path,str) or not reader_path_exists(reader,gate_path):
        if multi: errors.append(f"{fid} runs in parallel and requires gate_evidence with a lane object")
        return None
    gate=parse_json_text(reader(gate_path),gate_path,errors)
    return validate_lane_block(fid,gate,errors,multi)
def load_lanes(status:dict[str,Any],reader:TextReader,errors:list[str])->dict[str,dict[str,Any]]:
    lanes=active_features_of(status); multi=len(lanes)>1; result={}
    for fid in lanes:
        lane=read_lane(fid,status,reader,errors,multi)
        if lane is not None: result[fid]=lane
    return result
def validate_lanes(status:dict[str,Any],features:dict[str,Any],active:list[str],errors:list[str],reader:TextReader)->None:
    if 'active_features' in status and 'active_feature' in status: errors.append('use active_features only; remove legacy active_feature')
    if 'active_features' not in status and 'active_feature' not in status: errors.append('PROJECT_STATUS.json requires active_features')
    lanes=active_features_of(status); ap=status.get('active_phase'); cap=lane_cap(status)
    if ap not in PHASE_FEATURES: errors.append(f"active_phase is invalid: {ap!r}")
    if cap<1: errors.append(f"max_parallel_lanes must be an integer from 1 to {MAX_PARALLEL_LANES}")
    if not lanes or not all(isinstance(x,str) for x in lanes): errors.append('active_features must be a non-empty list of feature IDs'); return
    if len(set(lanes))!=len(lanes): errors.append(f"active_features contains duplicates: {lanes}")
    if cap and len(lanes)>cap: errors.append(f"at most {cap} parallel lanes are allowed, found: {lanes}")
    for af in lanes:
        if af not in FEATURE_DEPENDENCIES: errors.append(f"active feature is invalid: {af!r}"); continue
        if ap!=af.split('-')[0]: errors.append(f"active feature {af} does not belong to active_phase {ap}")
        ae=features.get(af); ast=ae.get('status') if isinstance(ae,dict) else None
        if ast not in {'READY','IN_PROGRESS','TESTING','REVIEW','FIXING','BLOCKED'}: errors.append(f"active feature {af} has non-active status {ast!r}")
        if len(lanes)>1:
            # A parallel lane may never run ahead of its dependency graph, even while BLOCKED.
            for dep in FEATURE_DEPENDENCIES[af]:
                de=features.get(dep); dst=de.get('status') if isinstance(de,dict) else None
                if dst!='PASS': errors.append(f"parallel lane {af} requires dependency {dep} PASS, found {dst!r}")
    for fid in active:
        if fid not in lanes: errors.append(f"execution-active feature {fid} is not listed in active_features {lanes}")
    owned=load_lanes(status,reader,errors); ids=sorted(owned)
    for i,a in enumerate(ids):
        for b in ids[i+1:]:
            for pa in owned[a]['owned_paths']:
                for pb in owned[b]['owned_paths']:
                    if lane_path_overlaps(pa.casefold(),pb.casefold()): errors.append(f"lanes {a} and {b} own overlapping paths: {pa} / {pb}")
            claimed={h.casefold() for h in owned[a]['hub_claims']}
            for hub in owned[b]['hub_claims']:
                if hub.casefold() in claimed: errors.append(f"hub file {hub} is claimed by both {a} and {b}")
    known_features=set(FEATURE_DEPENDENCIES)
    for fid in ids:
        for other in known_features:
            if fid == other: continue
            for claim in owned[fid].get('owned_paths',[]):
                for reserved in reserved_feature_path(other,status):
                    root=reserved.rstrip('/')
                    if lane_path_overlaps(claim.casefold(), (root+'/**').casefold() if reserved.endswith('/') else root.casefold()):
                        errors.append(f"{fid} lane may not claim reserved path for {other}: {claim} / {reserved}")
def _norm(path:str)->str:
    return (path[:-4] if path.endswith('.uid') else path).casefold()
def lane_owns(lane:dict[str,Any]|None,path:str)->bool:
    """Owned paths and claimed hubs only. An unclaimed hub is never owned, whatever glob covers it."""
    target=_norm(path); lane=lane or {}
    if target in {h.casefold() for h in SHARED_HUB_FILES}:
        return target in {h.casefold() for h in lane.get('hub_claims',[])}
    return any(lane_path_covers(p.casefold(),target) for p in lane.get('owned_paths',[]))
def reserved_feature_path(fid:str,status:dict[str,Any])->set[str]:
    """Every lane reserves its own spec and evidence tree for classification."""
    entry=(status.get('features') or {}).get(fid)
    spec=entry.get('spec') if isinstance(entry,dict) else None
    return ({spec} if isinstance(spec,str) else set()) | {f'docs/evidence/{fid}/'}
def lane_covers(fid:str,lane:dict[str,Any]|None,grant_patterns:set[str],path:str)->bool:
    folded=path.casefold()
    return (lane_owns(lane,path) or path in LANE_SHARED_LEDGERS
            or folded.startswith(f'docs/evidence/{fid}/'.casefold())
            or re.fullmatch(rf'docs/features/{re.escape(fid)}-[^/]+\.md',path) is not None
            or (_norm(path) not in {h.casefold() for h in SHARED_HUB_FILES} and any(fnmatch.fnmatchcase(path,g) for g in grant_patterns)))
def changed_feature_entries(prior:dict[str,Any]|None,current:dict[str,Any]|None)->set[str]:
    pf=(prior or {}).get('features') or {}; cf=(current or {}).get('features') or {}
    if not isinstance(pf,dict) or not isinstance(cf,dict): return set()
    return {fid for fid in set(pf)|set(cf) if pf.get(fid)!=cf.get(fid)}
def is_adr_publication(changed:list[str])->bool:
    return all(re.fullmatch(r'docs/decisions/ADR-\d{4}-[^/]+\.md',p) for p in changed)
def validate_lane_ownership(status:dict[str,Any],changed:list[str]|set[str],reader:TextReader,
                            grant_patterns:dict[str,set[str]],errors:list[str],label:str,
                            current_status:dict[str,Any]|None=None,current_reader:TextReader|None=None)->str|None:
    """ADR-0032: with lanes on, one change belongs to exactly one lane, is planning-only,
    an ADR publication, or a Tier L patch. Lanes come from the PRIOR status and reader."""
    lanes=active_features_of(status); local=[]
    owned=load_lanes(status,reader,local)
    if len(lanes)<2 and not owned: return None
    changed=sorted(changed)
    if not changed or is_adr_publication(changed): return None
    entries=changed_feature_entries(status,current_status) if current_status is not None else set()
    def fits(fid:str)->bool:
        for p in changed:
            if not lane_covers(fid,owned.get(fid),grant_patterns.get(fid,set()),p): return False
            for other in FEATURE_DEPENDENCIES:
                if other == fid: continue
                if any(p.casefold()==r.casefold() or (r.endswith('/') and p.casefold().startswith(r.casefold()))
                       for r in reserved_feature_path(other,status)):
                    return False
        return True
    fitting=[fid for fid in lanes if fits(fid)]
    if len(fitting)>1 and not all(p in LANE_SHARED_LEDGERS for p in changed):
        errors.append(f"{label}: change is ambiguous between lanes {fitting}; deliver each lane separately"); return None
    if len(fitting)==1:
        fid=fitting[0]
        if entries-{fid}: errors.append(f"{label}: lane {fid} may edit only its own PROJECT_STATUS entry, also changed: {sorted(entries-{fid})}")
        validate_lane_metadata_change(fid,status,current_status,reader,current_reader,errors,label)
        return fid
    phase=status.get('active_phase')
    if fitting:  # ledger-only integration bookkeeping
        if len(entries)>1:
            errors.append(f"{label}: shared-ledger bookkeeping may change only one feature entry, found: {sorted(entries)}")
        if any(f.split('-')[0]!=phase for f in entries): errors.append(f"{label}: status bookkeeping may change only active-phase entries")
        return None
    patch=tier_l_feature(status,changed,reader,current_reader,owned,errors,label)
    if patch:
        if entries: errors.append(f"{label}: Tier L patch for {patch} may not change feature status entries: {sorted(entries)}")
        return patch
    if planning_only(status,changed,lanes if len(lanes)>1 else []):
        if any(f.split('-')[0]!=phase for f in entries): errors.append(f"{label}: planning change may touch only active-phase status entries")
        return None
    outside=[p for p in changed if not any(lane_covers(fid,owned.get(fid),grant_patterns.get(fid,set()),p) for fid in lanes)]
    errors.append(f"{label}: change spans lanes or falls outside every active lane {lanes}: "+', '.join(outside or changed))
    return None
def validate_lane_metadata_change(fid:str,prior:dict[str,Any],current:dict[str,Any]|None,prior_reader:TextReader,
                                  current_reader:TextReader|None,errors:list[str],label:str)->None:
    """Widening a running lane needs a fresh owner start record (new date or reference)."""
    if current is None or current_reader is None or len(active_features_of(prior))<2: return
    if fid not in active_features_of(current): return
    def raw(reader:TextReader,status:dict[str,Any])->dict[str,Any]|None:
        entry=(status.get('features') or {}).get(fid); path=entry.get('gate_evidence') if isinstance(entry,dict) else None
        text=reader(path) if isinstance(path,str) else None
        try: lane=json.loads(text).get('lane') if text else None
        except (ValueError,AttributeError): return None
        return lane if isinstance(lane,dict) else None
    before,after=raw(prior_reader,prior),raw(current_reader,current)
    if before is None or after is None: return
    if (before.get('owned_paths'),before.get('hub_claims'))!=(after.get('owned_paths'),after.get('hub_claims')):
        old,new=before.get('start') or {},after.get('start') or {}
        if not isinstance(new,dict) or (old.get('date'),old.get('reference'))==(new.get('date'),new.get('reference')):
            errors.append(f"{label}: lane {fid} changed owned_paths/hub_claims without a new owner start record")
def planning_only(status:dict[str,Any],changed:list[str],running:list[str])->bool:
    """Readiness packets and lane starts touch only ledgers and feature docs of the active phase,
    never the docs or evidence of another running parallel lane."""
    phase=status.get('active_phase')
    def doc_feature(path:str)->str|None:
        m=re.fullmatch(r'docs/features/(P\d-F\d{2})-[^/]+\.md',path) or re.fullmatch(r'docs/evidence/(P\d-F\d{2})/.+',path)
        return m.group(1) if m else None
    return all(p in LANE_SHARED_LEDGERS or ((doc_feature(p) or '').split('-')[0]==phase and doc_feature(p) not in running)
               for p in changed)
def brace_expand(token:str)->list[str]:
    m=re.search(r'\{([^{}]*)\}',token)
    if not m: return [token]
    return [x for part in m.group(1).split(',') for x in brace_expand(token[:m.start()]+part+token[m.end():])]
def spec_declared_paths(fid:str,status:dict[str,Any],reader:TextReader)->set[str]:
    entry=(status.get('features') or {}).get(fid); spec=entry.get('spec') if isinstance(entry,dict) else None
    text=reader(spec) if isinstance(spec,str) else None
    return {p for tok in re.findall(r'`([^`\s]+)`',text or '') for p in brace_expand(tok) if '/' in p}
TIER_L_SUFFIXES=('.tres','.tscn','.res')
def tier_l_feature(status:dict[str,Any],changed:list[str],reader:TextReader,current_reader:TextReader|None,
                   owned:dict[str,dict[str,Any]],errors:list[str],label:str)->str|None:
    """A Tier L patch adds one record under docs/evidence/<PASS feature>/patches/ and changes only
    presentation/data resources the PASS feature's spec declares, outside every running lane, with no
    embedded script. Authoritative replay identity stays reviewed evidence, not parsed here."""
    features=status.get('features') if isinstance(status.get('features'),dict) else {}
    records={m.group(1) for p in changed for m in [re.fullmatch(r'docs/evidence/(P\d-F\d{2})/patches/[^/]+\.md',p)] if m}
    if len(records)!=1: return None
    fid=next(iter(records)); entry=features.get(fid)
    if not isinstance(entry,dict) or entry.get('status')!='PASS' or fid in active_features_of(status): return None
    declared=spec_declared_paths(fid,status,reader)
    for p in changed:
        if p.startswith(f'docs/evidence/{fid}/patches/') or p in LANE_SHARED_LEDGERS: continue
        if (not p.endswith(TIER_L_SUFFIXES) or p not in declared or _norm(p) in {h.casefold() for h in SHARED_HUB_FILES}
                or any(lane_owns(lane,p) for lane in owned.values())):
            return None
        text=current_reader(p) if current_reader is not None else None
        if text is not None and re.search(r'type="GDScript"|script/source',text):
            errors.append(f"{label}: Tier L resource embeds script source: {p}"); return None
    return fid
def validate_spike_isolation(errors:list[str],reader:SnapshotReader|None=None)->None:
    # Index and committed ranges must not inspect mutable working-copy files.
    if reader is not None and reader.kind != 'worktree':
        paths=(p for p in reader.modes if p.startswith(('game/','addons/')) and Path(p).suffix.lower() in {'.gd','.tscn','.tres','.gdshader','.cs'})
        for path in paths:
            text=reader(path)
            if text is None:
                errors.append(f"production snapshot file unreadable: {path}")
            elif 'res://spikes/' in text or re.search(r'(?:^|[\"\'])\.\.?/spikes/',text):
                errors.append(f"production file references disposable spike code: {path}")
        return
    for base_name in ('game','addons'):
        base=ROOT/base_name
        if not base.is_dir(): continue
        for p in base.rglob('*'):
            if not p.is_file() or p.suffix.lower() not in {'.gd','.tscn','.tres','.gdshader','.cs'}: continue
            try: text=p.read_text(encoding='utf-8')
            except UnicodeDecodeError: continue
            if 'res://spikes/' in text or re.search(r'(?:^|[\"\'])\.\.?/spikes/',text): errors.append(f"production file references disposable spike code: {path_label(p)}")

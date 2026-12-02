from __future__ import annotations
import fnmatch,json,re,subprocess
from typing import Any,Iterable
import validate_commit_message as commit_policy
from governance_config import *
from governance_io import TextReader,fs_reader
from governance_gate import validate_feature_gate
from governance_status import adr_text_is_accepted,validate_status
from governance_provenance import ref_has_provenance_scanner,validate_provenance_ref

def git_output(args:list[str])->str|None:
    try: result=subprocess.run(['git',*args],cwd=ROOT,text=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE,check=False)
    except OSError: return None
    return result.stdout if result.returncode==0 else None
def parse_paths(output:str|None)->list[str]: return [x.strip().replace('\\','/') for x in (output or '').splitlines() if x.strip()]
def staged_files()->list[str]: return parse_paths(git_output(['diff','--cached','--name-only',f'--diff-filter={DIFF_FILTER}']))
def changed_files_between(base:str,head:str)->list[str]: return parse_paths(git_output(['diff','--name-only',f'--diff-filter={DIFF_FILTER}',base,head]))
def changed_files_for_commit(parent:str,commit:str)->list[str]: return changed_files_between(parent,commit)
def load_status_from_ref(ref:str)->dict[str,Any]|None:
    output=git_output(['show',f'{ref}:docs/PROJECT_STATUS.json'])
    if not output: return None
    try: value=json.loads(output)
    except json.JSONDecodeError: return None
    return value if isinstance(value,dict) else None
def text_from_ref(ref:str,path:str)->str|None: return git_output(['show',f'{ref}:{path}'])
def reader_for_ref(ref:str)->TextReader: return lambda path:text_from_ref(ref,path)
def path_is_protected(path:str)->bool: return any(fnmatch.fnmatchcase(path,p) for p in PROTECTED_PATTERNS)
def bootstrap_is_locked(status:dict[str,Any]|None)->bool:
    if not isinstance(status,dict): return False
    features=status.get('features'); entry=features.get('P0-F01') if isinstance(features,dict) else None
    return isinstance(entry,dict) and entry.get('status')=='PASS'
def parse_adr_authorization(text:str|None)->tuple[str|None,set[str]]:
    if not adr_text_is_accepted(text): return None,set()
    feature=re.search(r"^- \*\*Authorized feature:\*\*\s+([A-Z0-9-]+)\s*$",text or '',re.MULTILINE)
    paths=re.search(r"^- \*\*Authorized paths:\*\*\s+(.+?)\s*$",text or '',re.MULTILINE)
    if not feature or not paths: return None,set()
    tokens=re.findall(r'`([^`]+)`',paths.group(1)) or [x.strip() for x in paths.group(1).split(';') if x.strip()]
    return feature.group(1),set(tokens)
def adr_paths_at_ref(ref:str)->list[str]: return parse_paths(git_output(['ls-tree','-r','--name-only',ref,'docs/decisions']))
def authorization_patterns_at_ref(ref:str,feature_id:str)->set[str]:
    result=set()
    for path in adr_paths_at_ref(ref):
        if not ADR_PATH_RE.fullmatch(path): continue
        feature,patterns=parse_adr_authorization(text_from_ref(ref,path))
        if feature==feature_id: result.update(patterns)
    return result
def validate_transitions(old:dict[str,Any],new:dict[str,Any],errors:list[str],reader:TextReader=fs_reader)->None:
    of=old.get('features',{}); nf=new.get('features',{})
    if isinstance(of,dict) and isinstance(nf,dict):
        for fid in set(of).intersection(nf):
            oe,ne=of.get(fid),nf.get(fid)
            if not isinstance(oe,dict) or not isinstance(ne,dict): continue
            before,after=oe.get('status'),ne.get('status')
            if before in FEATURE_TRANSITIONS and after not in FEATURE_TRANSITIONS[before]:
                if after=='PASS' and before in BATCHABLE_PASS_SOURCES:
                    gate_errors=[]; validate_feature_gate(fid,ne,gate_errors,reader,True)
                    if gate_errors: errors.append(f"invalid batched feature transition {fid}: {before} -> PASS"); errors.extend(gate_errors)
                else: errors.append(f"illegal feature transition {fid}: {before} -> {after}")
    op=old.get('phases',{}); np=new.get('phases',{})
    if isinstance(op,dict) and isinstance(np,dict):
        for pid in set(op).intersection(np):
            oe,ne=op.get(pid),np.get(pid)
            if not isinstance(oe,dict) or not isinstance(ne,dict): continue
            before,after=oe.get('status'),ne.get('status')
            if before in PHASE_TRANSITIONS and after not in PHASE_TRANSITIONS[before]:
                if after=='PASS' and before in {'READY','IN_PROGRESS','REVIEW'}: continue
                errors.append(f"illegal phase transition {pid}: {before} -> {after}")
def validate_accepted_adr_immutability(changed:Iterable[str],previous_reader:TextReader,current_reader:TextReader,errors:list[str],label:str)->None:
    for path in changed:
        if not ADR_PATH_RE.fullmatch(path): continue
        previous=previous_reader(path)
        if adr_text_is_accepted(previous) and current_reader(path)!=previous: errors.append(f"{label}: accepted ADR is immutable; supersede it with a new ADR: {path}")
def validate_change_policy(previous_status:dict[str,Any]|None,current_status:dict[str,Any],changed:list[str],errors:list[str],previous_reader:TextReader,current_reader:TextReader,authorization_patterns:set[str],label:str)->None:
    if previous_status is not None: validate_transitions(previous_status,current_status,errors,current_reader)
    if not bootstrap_is_locked(previous_status): return
    validate_accepted_adr_immutability(changed,previous_reader,current_reader,errors,label)
    protected=sorted(path for path in changed if path_is_protected(path))
    unauthorized=[path for path in protected if not any(fnmatch.fnmatchcase(path,p) for p in authorization_patterns)]
    if unauthorized: errors.append(f"{label}: protected files changed without a pre-existing owner-accepted ADR authorized for {current_status.get('active_feature')}: "+', '.join(unauthorized))
def validate_staged_policy(status:dict[str,Any],errors:list[str])->None:
    changed=staged_files()
    if not changed: return
    previous=load_status_from_ref('HEAD'); active=status.get('active_feature')
    patterns=authorization_patterns_at_ref('HEAD',active) if isinstance(active,str) else set()
    validate_change_policy(previous,status,changed,errors,reader_for_ref('HEAD'),fs_reader,patterns,'staged change')
def validate_remote_commit_message(commit_ref:str,previous_status:dict[str,Any],errors:list[str])->None:
    subject=(git_output(['show','-s','--format=%s',commit_ref]) or '').strip()
    features=set(FEATURE_DEPENDENCIES); pf=previous_status.get('features',{}); p0=pf.get('P0-F01') if isinstance(pf,dict) else None
    allowed=isinstance(p0,dict) and p0.get('status')!='PASS'
    if not commit_policy.is_valid_message(subject,features,allowed): errors.append(f"commit {commit_ref[:12]} has invalid commit message: {subject!r}")
def validate_ref_range(base_ref:str,head_ref:str,errors:list[str])->None:
    if not git_output(['rev-parse','--verify',f'{base_ref}^{{commit}}']): errors.append(f"base ref is not a valid commit: {base_ref}"); return
    if not git_output(['rev-parse','--verify',f'{head_ref}^{{commit}}']): errors.append(f"head ref is not a valid commit: {head_ref}"); return
    ancestor=subprocess.run(['git','merge-base','--is-ancestor',base_ref,head_ref],cwd=ROOT,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,check=False)
    if ancestor.returncode!=0: errors.append(f"base ref {base_ref} is not an ancestor of {head_ref}; refusing an unsafe range check"); return
    commits=parse_paths(git_output(['rev-list','--reverse',f'{base_ref}..{head_ref}']))
    previous_ref=base_ref; previous_status=load_status_from_ref(base_ref)
    if previous_status is None: errors.append(f"cannot load docs/PROJECT_STATUS.json from base ref {base_ref}"); return
    activated=ref_has_provenance_scanner(base_ref); last_scanned=None
    for commit in commits:
        current=load_status_from_ref(commit)
        if current is None: errors.append(f"cannot load docs/PROJECT_STATUS.json from commit {commit}"); previous_ref=commit; continue
        reader=reader_for_ref(commit); validate_status(current,errors,[],reader)
        changed=changed_files_for_commit(previous_ref,commit); active=current.get('active_feature')
        patterns=authorization_patterns_at_ref(base_ref,active) if isinstance(active,str) else set()
        validate_change_policy(previous_status,current,changed,errors,reader_for_ref(previous_ref),reader,patterns,f"commit {commit[:12]}")
        validate_remote_commit_message(commit,previous_status,errors)
        scanner_now=ref_has_provenance_scanner(commit)
        if activated or scanner_now:
            validate_provenance_ref(commit,errors); activated=True; last_scanned=commit
        previous_ref,previous_status=commit,current
    head_sha=(git_output(['rev-parse',head_ref]) or '').strip()
    if activated and head_sha and last_scanned!=head_sha:
        validate_provenance_ref(head_ref,errors)

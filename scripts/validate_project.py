#!/usr/bin/env python3
"""Validate ASH REQUIEM governance, status, provenance, and change history."""
from __future__ import annotations
import argparse,json
from typing import Iterable
from governance_config import *
from governance_io import *
from governance_gate import *
from governance_status import *
from governance_history import *
from governance_provenance import *
from governance_skills import validate_skill_snapshot, installed_required
from governance_io import SnapshotReader, SnapshotError
def format_report(errors:Iterable[str],warnings:Iterable[str])->str:
    e=list(errors); w=list(warnings); lines=[]
    if e: lines.append(f"Governance validation FAILED with {len(e)} error(s):"); lines.extend(f"  ERROR: {x}" for x in e)
    else: lines.append('Governance validation PASSED.')
    if w: lines.append(f"Warnings ({len(w)}):"); lines.extend(f"  WARN: {x}" for x in w)
    return '\n'.join(lines)
def main()->int:
    parser=argparse.ArgumentParser(description=__doc__); mode=parser.add_mutually_exclusive_group()
    mode.add_argument('--all',action='store_true'); mode.add_argument('--staged',action='store_true'); mode.add_argument('--base-ref')
    parser.add_argument('--json',action='store_true'); args=parser.parse_args()
    errors=[]; warnings=[]
    try:
        validate_hosted_range_cli(errors)
        head = commit_oid('HEAD')
        if args.staged:
            reader = SnapshotReader(ROOT, 'index', previous=head)
        elif args.base_ref:
            base = commit_oid(args.base_ref)
            reader = SnapshotReader(ROOT, 'ref', head, previous=base)
        else:
            reader = SnapshotReader(ROOT, 'worktree')
        skills_required = installed_required(reader, reader.prior())
        validate_required_files(errors, reader, skills_required)
        validate_catalog(errors, reader)
        status = parse_json_text(reader('docs/PROJECT_STATUS.json'), 'docs/PROJECT_STATUS.json', errors)
        if status is not None:
            if args.staged:
                validate_staged_policy(status, errors)
            elif args.base_ref:
                validate_ref_range(args.base_ref, head, errors)
            else:
                validate_status(status, errors, warnings, reader)
        if args.staged:
            validate_skill_snapshot(reader, errors, skills_required)
            validate_provenance_index(errors)
        elif not args.base_ref:
            validate_skill_snapshot(reader, errors, skills_required)
            validate_provenance_worktree(errors)
        else:
            validate_skill_snapshot(reader, errors, skills_required)
        validate_spike_isolation(errors, reader)
    except (SnapshotError,OSError,UnicodeError,ValueError) as exc:
        errors.append('snapshot validation denied: '+str(exc))
    print(json.dumps({'ok':not errors,'errors':errors,'warnings':warnings},indent=2) if args.json else format_report(errors,warnings))
    return 1 if errors else 0
if __name__=='__main__': raise SystemExit(main())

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
    errors=[]; warnings=[]; validate_required_files(errors); validate_catalog(errors); status=read_json(STATUS_PATH,errors)
    if status is not None:
        validate_status(status,errors,warnings)
        if args.staged:
            validate_staged_policy(status,errors)
        elif args.base_ref:
            validate_ref_range(args.base_ref,'HEAD',errors)
    if args.staged:
        validate_provenance_index(errors)
    elif not args.base_ref:
        validate_provenance_worktree(errors)
    validate_spike_isolation(errors)
    print(json.dumps({'ok':not errors,'errors':errors,'warnings':warnings},indent=2) if args.json else format_report(errors,warnings))
    return 1 if errors else 0
if __name__=='__main__': raise SystemExit(main())

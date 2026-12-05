"""ADR-0015 local negative and positive regression fixtures (no native client claims)."""
from __future__ import annotations
import copy
import json
import os
import shutil
import sys
import subprocess
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import patch
import governance_history as h
from governance_config import ROOT, SKILL_NAMES, SKILL_FILES, SKILL_TOOL_FILES, SKILL_AUTH_BASE, PHASE_FEATURES, SPEC_TEST_ID_RE
from governance_io import SnapshotReader, SnapshotError, outside_fences
from governance_gate import LEGACY_EVIDENCE, evidence_tuple, legacy_evidence_allowed, validate_feature_gate, validate_phase_evidence, manual_policy
from governance_skills import validate_document, validate_skill_snapshot, export_skills, verify_archive, review_integrity
import test_governance_hardening as fixtures


class SkillTests(unittest.TestCase):
    def setUp(self):
        self.reader=SnapshotReader(ROOT,'worktree')
        self.name=SKILL_NAMES[0]
        self.path=f'.agents/skills/{self.name}/SKILL.md'
        self.raw=self.reader.read_bytes(self.path)

    def errors(self, raw):
        errors=[];validate_document(self.name,raw,self.path,self.reader,errors);return errors

    def test_worktree_inventory_and_parity(self):
        errors=[];validate_skill_snapshot(self.reader,errors);self.assertEqual(errors,[])

    def test_metadata_duplicate_and_wrong_name(self):
        for raw in (self.raw.replace(b'name: ',b'name: wrong-',1), self.raw.replace(b'description: ',b'name: duplicate\ndescription: ',1),self.raw.replace(b'description: ',b'description: ""\nunused: ',1)):
            self.assertTrue(self.errors(raw))

    def test_heading_missing_duplicate_fenced(self):
        for raw in (self.raw.replace(b'## When to use',b'## Unexpected',1),self.raw+b'\n## When to use\nDuplicate.\n',self.raw.replace(b'## When to use',b'```\n## When to use\n```',1)):
            self.assertTrue(self.errors(raw))

    def test_non_ascii_heading_separator_rejected(self):
        bad=self.raw.replace(b'## When to use','##\u00a0When to use'.encode('utf-8'),1)
        errors=self.errors(bad)
        self.assertTrue(any('six required unique headings' in e for e in errors),errors)

    def test_unsafe_reference_or_resource(self):
        for ref in (b'`repo:../AGENTS.md`',b'`repo:/AGENTS.md`',b'`repo:missing.md`',b'`pkg:extra.txt`',b'`repo:bad',b'[bad](../AGENTS.md)'):
            self.assertTrue(self.errors(self.raw+b'\n'+ref+b'\n'))

    def test_invalid_archive_inventory_mode_and_bytes(self):
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/'bad.zip';name=self.name
            for filename,mode,data in ((f'{name}/../SKILL.md',0o100644,self.raw),(f'{name}/SKILL.md',0o120777,self.raw),(f'{name}/SKILL.md',0o100644,b'wrong')):
                info=zipfile.ZipInfo(filename,(1980,1,1,0,0,0));info.create_system=3;info.external_attr=mode<<16
                with zipfile.ZipFile(path,'w') as z:z.writestr(info,data)
                with self.assertRaises(SnapshotError):verify_archive(path,name,self.raw)

    def test_exact_git_index_ref_and_export(self):
        # Fresh disposable repo tests modes and bytes without changing real index.
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)/'repo';root.mkdir()
            def git(*args):return subprocess.check_output(['git',*args],cwd=root,stderr=subprocess.STDOUT).decode().strip()
            git('init','-q');git('config','user.name','Fixture');git('config','user.email','fixture@example.invalid')
            paths=SKILL_FILES|SKILL_TOOL_FILES
            import re
            for name in SKILL_NAMES:
                raw=self.reader.read_bytes(f'.agents/skills/{name}/SKILL.md')
                paths=paths|{m.decode() for m in re.findall(rb'`repo:([^`]+)`',raw)}
            for p in paths:
                data=self.reader.read_bytes(p);self.assertIsNotNone(data,p);dest=root/p;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)
            git('add','.');git('commit','-qm','fixture');ref=git('rev-parse','HEAD')
            for mode in ('worktree','index','ref'):
                errors=[];validate_skill_snapshot(SnapshotReader(root,mode,ref if mode=='ref' else None),errors);self.assertEqual(errors,[])
            a=export_skills(root,ref,Path(tmp)/'a');b=export_skills(root,ref,Path(tmp)/'b');self.assertEqual(a,b);self.assertEqual(len(a),6)
            # M10: a link-definition-only required section is not content,
            # even if the adapter is identical and the bytes are committed.
            canonical=root/self.path
            adapter=root/self.path.replace('.agents/','.claude/')
            for heading,next_heading in (('When to use','Required inputs and tools'),
                                         ('Procedure','Scope and stop conditions')):
                start=self.raw.index(('## '+heading+'\n').encode())+len(('## '+heading+'\n').encode())
                end=self.raw.index(('## '+next_heading).encode(),start)
                definition=b'[proof]: https://example.invalid/evidence'
                for replacement,valid in ((definition,False),
                                          (definition+b'\n\nRead the exact ref.',True),
                                          (b'TODO\n\nTBD',False),
                                          (b'- TODO\n- TBD',False),
                                          (b'1. **TODO**\n2. [TBD]',False),
                                          (b'- [ ] TODO\n- [x] TBD',False),
                                          (b'(TODO)',False),
                                          (b'- Read the exact ref.\n- TODO',True)):
                    with self.subTest(heading=heading,valid=valid):
                        git('reset','--hard',ref)
                        changed=self.raw[:start]+b'\n'+replacement+b'\n\n'+self.raw[end:]
                        canonical.write_bytes(changed);adapter.write_bytes(changed)
                        for mode in ('worktree','index','ref'):
                            if mode=='index':git('add',self.path,adapter.relative_to(root).as_posix())
                            if mode=='ref':git('commit','-qm','section fixture')
                            current=git('rev-parse','HEAD') if mode=='ref' else None
                            errors=[];validate_skill_snapshot(SnapshotReader(root,mode,current),errors)
                            if valid:self.assertEqual(errors,[])
                            else:self.assertTrue(any('empty or placeholder-only section: '+heading in e for e in errors),errors)
            git('reset','--hard',ref)
            canonical=root/self.path
            adapter=root/self.path.replace('.agents/','.claude/')
            bad_headings=(self.raw.replace(b'## When to use','##\u00a0When to use'.encode('utf-8'),1),
                          *(self.raw+b'\n'+heading+b'\n\nDuplicate.\n' for heading in
                            (b' ## Procedure',b'##\tProcedure',b'## Procedure ##',b'Procedure\n---------')))
            for bad_heading in bad_headings:
                for mode in ('worktree','index','ref'):
                    git('reset','--hard',ref)
                    canonical.write_bytes(bad_heading);adapter.write_bytes(bad_heading)
                    if mode=='index':git('add',self.path,adapter.relative_to(root).as_posix())
                    if mode=='ref':git('add',self.path,adapter.relative_to(root).as_posix());git('commit','-qm','heading fixture')
                    current=git('rev-parse','HEAD') if mode=='ref' else None
                    errors=[];validate_skill_snapshot(SnapshotReader(root,mode,current),errors)
                    self.assertTrue(any('six required unique headings' in e for e in errors),errors)
            git('reset','--hard',ref)
            adapter=root/self.path.replace('.agents/','.claude/');adapter.write_bytes(self.raw+b'\nchanged\n')
            errors=[];validate_skill_snapshot(SnapshotReader(root,'worktree'),errors);self.assertTrue(any('bytes differ' in e for e in errors))
            errors=[];validate_skill_snapshot(SnapshotReader(root,'index'),errors);self.assertEqual(errors,[])
            git('add',adapter.relative_to(root).as_posix());errors=[];validate_skill_snapshot(SnapshotReader(root,'index'),errors);self.assertTrue(errors)
            errors=[];validate_skill_snapshot(SnapshotReader(root,'ref',ref),errors);self.assertEqual(errors,[])

    def test_ordinary_grant_cannot_modify_skill(self):
        grant=h.Grant('ADR-fixture','P0-F05',frozenset({'**'}),'feature')
        with patch.object(h,'hosted_workspace',return_value=False),patch.object(h,'branch_name',return_value='product'):
            self.assertEqual(h.scoped_patterns([grant],'P0-F05',{self.path},'a'*40,'b'*40,lambda _:None),set())

    def test_review_integrity_requires_no_edits_and_unchanged_body(self):
        head='b'*40;when='2026-12-03T12:00:00Z'
        binding={'grant':'docs/decisions/ADR-0015.md@blob','repo':1479629739,'pr':21,'base':'a'*40,'head':head}
        body='independent evidence\nAR_INDEPENDENT_REVIEW '+json.dumps(binding)
        r={'id':42,'node_id':'node42','body':body,'user':{'id':123,'login':'reviewer','type':'User'},'state':'APPROVED','commit_id':head,'submitted_at':when}
        n={'id':'node42','body':body,'author':{'login':'reviewer','databaseId':123},'state':'APPROVED','commit':{'oid':head},'submittedAt':when,'lastEditedAt':None,'includesCreatedEdit':False,'userContentEdits':{'totalCount':0}}
        observation=review_integrity(r,{'node':n},binding,123,42,[r])
        owner={**binding,'review_id':42,'reviewer_id':123}
        self.assertEqual(review_integrity(r,{'node':n},binding,123,42,[r],observation,owner),observation)
        for field,value in [('lastEditedAt',when),('includesCreatedEdit',True),('userContentEdits',{'totalCount':1}),('body','changed'),('state','DISMISSED'),('id',None),('author',{})]:
            with self.subTest(field=field),self.assertRaises(SnapshotError):review_integrity(r,{'node':{**n,field:value}},binding,123,42,[r],observation,owner)
        for field in ('lastEditedAt','includesCreatedEdit','userContentEdits','id','author'):
            bad={k:v for k,v in n.items() if k!=field}
            with self.assertRaises(SnapshotError):review_integrity(r,{'node':bad},binding,123,42,[r])
        with self.assertRaises(SnapshotError):review_integrity(r,{'node':n},binding,123,42,[r],{**observation,'body_sha256':'0'*64},owner)
        # Same text is not the same review; newer review must have its own
        # independently observed node, fresh owner record and new CI.
        newer={**r,'id':43,'node_id':'node43','submitted_at':'2026-12-03T12:01:00Z'}
        newer_node={**n,'id':'node43','submittedAt':newer['submitted_at']}
        with self.assertRaises(SnapshotError):review_integrity(r,{'node':n},binding,123,42,[r,newer],observation,owner)
        with self.assertRaises(SnapshotError):review_integrity(newer,{'node':newer_node},binding,123,43,[r,newer],observation,owner)
        fresh=review_integrity(newer,{'node':newer_node},binding,123,43,[r,newer])
        with self.assertRaises(SnapshotError):review_integrity(newer,{'node':newer_node},binding,123,43,[r,newer],fresh,owner)
        self.assertEqual(review_integrity(newer,{'node':newer_node},binding,123,43,[r,newer],fresh,{**owner,'review_id':43}),fresh)
        missing_login={**r,'user':{'id':123,'type':'User'}}
        with self.assertRaises(SnapshotError):review_integrity(missing_login,{'node':{**n,'author':{'databaseId':123}}},binding,123,42,[missing_login])
        missing_node={k:v for k,v in r.items() if k!='node_id'}
        with self.assertRaises(SnapshotError):review_integrity(missing_node,{'node':{k:v for k,v in n.items() if k!='id'}},binding,123,42,[missing_node])

    def test_comment_only_required_section(self):
        raw=self.raw.decode('utf-8')
        start=raw.index('## When to use\n')+len('## When to use\n')
        end=raw.index('## Required inputs and tools',start)
        self.assertTrue(self.errors((raw[:start]+'\n<!-- TODO -->\n\n'+raw[end:]).encode('utf-8')))
        self.assertEqual(self.errors((raw[:start]+'\nRead the exact repository ref. <!-- editorial note -->\n\n'+raw[end:]).encode('utf-8')),[])
        # Literal output cannot satisfy a required section, even when it
        # contains heading-shaped text or plausible instructions.
        for sample in ('<pre>\nRead the exact ref.\n</pre>',
                       '<div>\nRead the exact ref.\n</div>',
                       '> Read the exact ref.',
                       '<PRE class="example">\nRead the exact ref.\n</PRE>'):
            self.assertTrue(self.errors((raw[:start]+'\n'+sample+'\n\n'+raw[end:]).encode('utf-8')))
        self.assertEqual(self.errors((raw[:start]+'\nUse the exact ref. The text `<pre>` is literal.\n\n'+raw[end:]).encode('utf-8')),[])

    def test_reference_definition_only_required_section(self):
        raw=self.raw.decode('utf-8')
        start=raw.index('## When to use\n')+len('## When to use\n')
        end=raw.index('## Required inputs and tools',start)
        for definition in ('[proof]: https://example.invalid/evidence',
                           '[proof]:\n  https://example.invalid/evidence',
                           '[proof]: https://example.invalid/evidence\n  "title"',
                           '[proof label\ncontinued]: https://example.invalid/evidence',
                           '[proof]: /artifact\n\n\n  \n[other]: /other'):
            def section(body):
                return (raw[:start]+'\n'+body+'\n\n'+raw[end:]).encode()
            with self.subTest(definition=definition):
                self.assertTrue(self.errors(section(definition)))
                self.assertTrue(self.errors(section(definition+'\n\nTODO')))
                self.assertEqual(self.errors(section(definition+'\n\nRead the exact ref.')),[])
                self.assertEqual(self.errors(section('Read the exact ref.\n\n'+definition)),[])
        self.assertEqual(self.errors(section('[Read the exact ref](https://example.invalid/evidence).')),[])

    def test_placeholder_only_required_sections(self):
        raw=self.raw.decode('utf-8')
        import re
        headings=list(re.finditer(r'^## .+$',raw,re.M))
        self.assertEqual(len(headings),6)
        negatives=('TODO','TBD','(TODO)','((TBD))','T/B/D','TO-DO','TODO\n\nTBD','- TODO\n- TBD',
                   '1. **TODO**\n2. [TBD]','- [ ] TODO\n- [x] TBD',
                   'TODO / TBD ...','placeholder; N/A',
                   '[TODO](https://example.invalid/evidence)\n\n**TBD**',
                   'T&#79;DO\n\nTBD','[proof]: /artifact\n\nTODO\n\nTBD')
        positives=('Read the exact ref.','TODO\n\nRead the exact ref.',
                   '- Read the exact ref.\n- TODO','Read the exact ref. TODO')
        for i,heading in enumerate(headings):
            end=headings[i+1].start() if i+1<len(headings) else len(raw)
            for body in negatives+positives:
                with self.subTest(heading=heading[0],body=body):
                    changed=(raw[:heading.end()]+'\n\n'+body+'\n\n'+raw[end:]).encode()
                    errors=self.errors(changed)
                    if body in negatives:
                        self.assertTrue(any('empty or placeholder-only section:' in e for e in errors),errors)
                    else:
                        self.assertEqual(errors,[])

    def test_routing_index_invalid_in_all_snapshots(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)/'repo';root.mkdir()
            def git(*args):return subprocess.check_output(['git',*args],cwd=root,stderr=subprocess.STDOUT).decode().strip()
            git('init','-q');git('config','user.name','Fixture');git('config','user.email','fixture@example.invalid')
            paths=SKILL_FILES|SKILL_TOOL_FILES
            import re
            for name in SKILL_NAMES:
                raw=self.reader.read_bytes(f'.agents/skills/{name}/SKILL.md')
                paths=paths|{m.decode() for m in re.findall(rb'`repo:([^`]+)`',raw)}
            for p in paths:
                dest=root/p;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(self.reader.read_bytes(p))
            git('add','.');git('commit','-qm','fixture');good=git('rev-parse','HEAD')
            index=root/'docs/skills/INDEX.md'
            original=index.read_bytes()
            variants=(b'# Empty routing\n',
                      original.replace(b'| ash-governance |',b'| ash-handoff |',1),
                      original.replace(b'## Routes\n',b'## Routes\n\n| unexpected | route |\n',1),
                      original.replace(b'| ash-handoff | Session change, pause, recovery or durable transfer. |\n',
                                       b'| ash-handoff | Session change, pause, recovery or durable transfer. |\n| ash-governance | Duplicate <!-- QA --> route |\n',1))
            self.assertNotEqual(variants[-1],original)
            duplicate_row=b'| ash-governance | Duplicate <!-- QA --> route |\n'
            for alternate in (b' '+duplicate_row,b'   '+duplicate_row,
                              b'\t'+duplicate_row,b'ash-governance | Duplicate <!-- QA --> route\n'):
                variant=variants[-1].replace(duplicate_row,alternate,1)
                self.assertNotEqual(variant,variants[-1])
                variants+=(variant,)

            # Entire table as indented code is not native routing evidence.
            for indent in (b'    ',b'\t'):
                code_sample=b'\n'.join(indent+line if line.startswith(b'|') else line for line in original.split(b'\n'))
                self.assertNotEqual(code_sample,original)
                variants+=(code_sample,)
            # M08: a fence or standalone HTML block must not join
            # unrelated route fragments into a valid six-row table.
            header=b'| Skill | Trigger / route |\n'
            separator=b'|---|---|\n'
            for boundary in (b'~~~text\nexample output\n~~~\n',
                             b'<!-- standalone example -->\n',
                             b'<!--\nexample output\n-->\n'):
                for after in (header,separator):
                    interrupted=original.replace(after,after+boundary,1)
                    self.assertNotEqual(interrupted,original)
                    variants+=(interrupted,)
            # M08: literal HTML output is not a routing table. The same
            # fail-closed profile applies to all snapshot modes.
            for opener,closer in ((b'<pre>',b'</pre>'),(b'<PRE class="sample">',b'</PRE>'),
                                  (b'<div>',b'</div>'),(b'<textarea>',b'</textarea>')):
                variants+=(opener+b'\n'+original+b'\n'+closer+b'\n',)
            variants+=(original.replace(header,b'<pre>\n'+header,1)+b'\n</pre>\n',
                       b'\n'.join(b'> '+line for line in original.split(b'\n')))
            # M08: an inline code span cannot open a fence and expose
            # the route table inside the following real fenced example.
            for fence in (b'```',b'````',b'`````'):
                variants+=(fence+b'sample'+fence+b'\n\n'+fence+b'\n'+original.rstrip()+b'\n'+fence+
                           b'\n\n'+fence+b'text\nordinary output\n'+fence+b'\n',)
            # M08: Unicode whitespace is literal content after a fence,
            # not the permitted ASCII space/tab closing suffix.
            for fence in (b'```',b'~~~'):
                for suffix in ('\u00a0','\u2003','\u202f','\u3000','\x85','\u2028'):
                    prefix=fence+b'text\nexample output\n'+fence+suffix.encode()+b'\n\n'
                    tail=b'\n'+fence+b'text\nordinary output\n'+fence+b'\n'
                    variants+=(prefix+original.rstrip()+b'\n\n'+fence+b'\n'+tail,)
            for bad in variants:
                with self.subTest(bad=bad[:80]):
                    git('reset','--hard',good)
                    index.write_bytes(bad)
                    errors=[];validate_skill_snapshot(SnapshotReader(root,'worktree'),errors);self.assertTrue(any('rout' in e.lower() or 'Routes' in e for e in errors),errors)
                    errors=[];validate_skill_snapshot(SnapshotReader(root,'index'),errors);self.assertEqual(errors,[])
                    git('add','docs/skills/INDEX.md')
                    errors=[];validate_skill_snapshot(SnapshotReader(root,'index'),errors);self.assertTrue(errors)
                    git('commit','-qm','invalid route');tip=git('rev-parse','HEAD')
                    errors=[];validate_skill_snapshot(SnapshotReader(root,'ref',tip),errors);self.assertTrue(errors)
                    errors=[];validate_skill_snapshot(SnapshotReader(root,'ref',good),errors);self.assertEqual(errors,[])
            git('reset','--hard',good)
            # A genuine ASCII-space/tab closing suffix still permits a
            # canonical routing table in each snapshot.
            for fence in (b'```',b'~~~'):
                for suffix in (b'',b' ',b'\t',b' \t'):
                    git('reset','--hard',good)
                    index.write_bytes(fence+b'text\nexample output\n'+fence+suffix+b'\n\n'+original)
                    git('add','docs/skills/INDEX.md');git('commit','-qm','valid fence suffix')
                    for mode in ('worktree','index','ref'):
                        current=git('rev-parse','HEAD') if mode=='ref' else None
                        errors=[];validate_skill_snapshot(SnapshotReader(root,mode,current),errors)
                        self.assertEqual(errors,[])
            git('reset','--hard',good)
            annotated=original.replace(b'| ash-governance |',b'| ash-governance | <!-- QA -->',1)
            self.assertNotEqual(annotated,original)
            index.write_bytes(annotated)
            errors=[];validate_skill_snapshot(SnapshotReader(root,'worktree'),errors);self.assertEqual(errors,[])
            git('add','docs/skills/INDEX.md')
            errors=[];validate_skill_snapshot(SnapshotReader(root,'index'),errors);self.assertEqual(errors,[])
            git('commit','-qm','valid annotated route')
            errors=[];validate_skill_snapshot(SnapshotReader(root,'ref',git('rev-parse','HEAD')),errors);self.assertEqual(errors,[])


class EvidenceTests(unittest.TestCase):
    def test_exact_legacy_witnesses_and_current(self):
        for identity,digest,ref,current in LEGACY_EVIDENCE:
            with self.subTest(identity=identity,ref=ref):
                reader=SnapshotReader(ROOT,'ref',ref);status=json.loads(reader('docs/PROJECT_STATUS.json'));entry=status['features' if '-' in identity else 'phases'][identity]
                self.assertEqual(evidence_tuple(identity,entry,reader),digest);self.assertTrue(legacy_evidence_allowed(identity,entry,reader))
                if current:
                    now=SnapshotReader(ROOT,'worktree');current_status=json.loads(now('docs/PROJECT_STATUS.json'));current_entry=current_status['features' if '-' in identity else 'phases'][identity]
                    self.assertTrue(legacy_evidence_allowed(identity,current_entry,now))

    def test_strict_forward_identity_verdict_and_cases(self):
        fixture=fixtures.HardeningTests();g=fixture.gate();entry=fixture.entry();reader=fixture.reader(g);errors=[]
        validate_feature_gate('P0-F01',entry,errors,reader,True);self.assertEqual(errors,[])
        testpath=g['tests']['report']
        for bad in (reader(testpath).replace('P0-F01\n','P1-F01\n',1),reader(testpath).replace('1'*40,'2'*40),reader(testpath)+'\n- **Verdict:** FAIL\n',reader(testpath).replace('| PASS | 1 |','| FAIL | 1 |',1)):
            def modified(p):return bad if p==testpath else reader(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,modified,True);self.assertTrue(errors)

    def test_unrelated_manual_or_dod_link_rejected(self):
        fixture=fixtures.HardeningTests();g=fixture.gate();entry=fixture.entry();g['dod']['report']='docs/PLAN_REVIEW.md'
        errors=[];validate_feature_gate('P0-F01',entry,errors,fixture.reader(g),True);self.assertTrue(any('report outside canonical evidence' in e for e in errors))

    def test_mandatory_real_spec_cannot_be_waived(self):
        identity='P0-F03';d=f'docs/evidence/{identity}/';candidate='1'*40
        spec_path='docs/features/P0-F03-input-collision-debug-conventions.md'
        spec=SnapshotReader(ROOT,'worktree')(spec_path)
        required=sorted(set(SPEC_TEST_ID_RE.findall(spec)))
        policy,manual_ids,_=manual_policy(identity,spec,[])
        self.assertTrue(policy);self.assertIn('P0-F03-T10',manual_ids)
        f=fixtures.HardeningTests()
        g=f.gate();e=f.entry()
        g['feature_id']=identity;g['spec']=spec_path
        g['readiness']['report']=d+'ready.md'
        g['tests'].update(report=d+'test.md',required_case_ids=required,passed_case_ids=required)
        for role in ('scope_audit','review','dod'):g[role]['report']=d+'review.md'
        e.update(spec=spec_path,gate_evidence=d+'gate.json',test_evidence=[d+'test.md'],review_evidence=[d+'review.md'])
        test=f'- **Feature:** {identity}\n- **Report status:** PASS\n- **Tested candidate/commit:** {candidate}\n\n## 5. Mandatory case results\n| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |\n|---|---|---|---|---|---|---|\n'+''.join(f'| {i} | fixture | expected | observed | PASS | 1 | fixture |\n' for i in required)+'\n## 15. Verdict\n- **Verdict:** PASS\n'
        review=f'- **Feature:** {identity}\n- **Reviewed candidate/commit:** {candidate}\n\n## 10. Verdict\n- **Overall verdict:** PASS\n- **Scope-audit verdict:** PASS\n- **DoD verdict:** COMPLETE\n- **Open BLOCKER count:** 0\n- **Open MAJOR count:** 0\n'
        files={spec_path:spec,d+'gate.json':json.dumps(g),d+'ready.md':'Readiness verdict: READY',d+'test.md':test,d+'review.md':review}
        errors=[];validate_feature_gate(identity,e,errors,files.get,True)
        self.assertTrue(any('manual NOT_REQUIRED' in x for x in errors),errors)
        g['manual_validation']={'verdict':'PASS','report':d+'manual.md','reason':None};e['playtest_evidence']=[d+'manual.md']
        files[d+'gate.json']=json.dumps(g)
        files[d+'manual.md']=f'- **Feature:** {identity}\n- **Tested commit/build:** {candidate}\n- **Tester:** Fixture tester\n- **Engine/build configuration:** Fixture build\n- **Hardware/display:** Fixture hardware\n- **Scenario/spec:** Fixture scenario\n\n## Required manual cases\n| Case ID | Scenario | Observed | Result | Artifact/log |\n|---|---|---|---|---|\n'+''.join(f'| {i} | fixture | fixture | PASS | logs/fixture.txt |\n' for i in sorted(manual_ids))+'\n## Decision\n- **Verdict:** PASS\n'
        errors=[];validate_feature_gate(identity,e,errors,files.get,True);self.assertEqual(errors,[])
        optional='## 11. Manual validation\n- **Manual validation:** NOT_REQUIRED\n- **Manual justification:** All mandatory assertions are machine-verifiable.\n'
        self.assertEqual(manual_policy('P0-F01',optional,[]),(False,set(),'All mandatory assertions are machine-verifiable.'))
        self.assertTrue(manual_policy(identity,spec+'\n'+optional,[])[0])

    def test_real_p1_f03_matrix_ignores_supplementary_case_reference(self):
        spec_path='docs/features/P1-F03-one-hit-feel-and-hit-query-spike.md'
        spec=SnapshotReader(ROOT,'worktree')(spec_path)
        required=set(SPEC_TEST_ID_RE.findall(spec))
        self.assertEqual(len(required),11)
        errors=[];policy,manual_ids,_=manual_policy('P1-F03',spec,errors,required)
        self.assertEqual(errors,[]);self.assertTrue(policy);self.assertIn('P1-F03-T10',manual_ids)
        supplement=('\n## Supplementary timing evidence\n'
                    '| Case ID | Timing observation |\n'
                    '|---|---|\n'
                    '| P1-F03-T09 | 30/60/120 render caps compared |\n')
        errors=[];policy2,manual_ids2,_=manual_policy('P1-F03',spec+supplement,errors,required)
        self.assertEqual(errors,[]);self.assertEqual(policy2,policy);self.assertEqual(manual_ids2,manual_ids)

    def test_manual_case_header_layout_and_coverage(self):
        fixture=fixtures.HardeningTests()
        base_gate=fixture.gate();base_entry=fixture.entry()
        ids=base_gate['tests']['required_case_ids']
        first,second,third=ids[:3]
        reason=base_gate['manual_validation']['reason']
        layouts=(
            ('Case ID','Acceptance/DoD item','Layer','Setup/action','Expected','Evidence'),
            ('Case ID','Layer','Setup/action','Expected result'),
            ('Layer','Setup/action','Case ID','Expected'),
        )
        def spec_for(header, layers):
            rows=[]
            for case in ids:
                row={'Case ID':case,'Acceptance/DoD item':'fixture','Layer':layers.get(case,'B'),
                     'Setup/action':'run fixture','Expected':'expected','Expected result':'expected','Evidence':'fixture'}
                rows.append('| '+' | '.join(row[col] for col in header)+' |')
            return ('- **Status:** PASS\n\n## 10. Automated test matrix\n| '+' | '.join(header)+' |\n|'+
                    '|'.join('---' for _ in header)+'|\n'+'\n'.join(rows)+'\n\n## 11. Manual validation\n'+
                    '- **Manual validation:** NOT_REQUIRED\n- **Manual justification:** '+reason+'\n')
        def evaluate(spec, manual=None, manual_transform=lambda text:text):
            gate=copy.deepcopy(base_gate);entry=copy.deepcopy(base_entry)
            path='docs/evidence/P0-F01/manual.md'
            if manual is not None:
                gate['manual_validation']={'verdict':'PASS','report':path,'reason':None}
                entry['playtest_evidence']=[path]
            original=fixture.reader(gate)
            manual_text=('- **Feature:** P0-F01\n- **Tested commit/build:** '+'1'*40+
                '\n- **Tester:** Fixture tester\n- **Engine/build configuration:** Fixture engine\n'+
                '- **Hardware/display:** Fixture hardware\n- **Scenario/spec:** Fixture scenario\n\n'+
                '## Required manual cases\n| Case ID | Scenario | Observed | Result | Artifact/log |\n'+
                '|---|---|---|---|---|\n'+
                ''.join(f'| {case} | fixture | fixture | PASS | logs/fixture.txt |\n' for case in (manual or []))+
                '\n## Decision\n- **Verdict:** PASS\n')
            def reader(p):
                if p==entry['spec']:return spec
                if p==path and manual is not None:return manual_transform(manual_text)
                return original(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,reader,True);return errors
        for header in layouts:
            with self.subTest(header=header):
                manual_spec=spec_for(header,{first:'E: live validation',third:'A/E - combined'})
                errors=[];policy,manual_ids,_=manual_policy('P0-F01',manual_spec,errors)
                self.assertEqual(errors,[]);self.assertTrue(policy);self.assertEqual(manual_ids,{first,third})
                errors=evaluate(manual_spec)
                self.assertTrue(any('manual NOT_REQUIRED' in err for err in errors),errors)
                errors=evaluate(manual_spec,[second])
                self.assertTrue(any('missing explicit manual spec cases' in err for err in errors),errors)
                errors=evaluate(manual_spec,[first])
                self.assertTrue(any('missing explicit manual spec cases' in err and third in err for err in errors),errors)
                self.assertEqual(evaluate(manual_spec,[first,third]),[])
                self.assertEqual(evaluate(spec_for(header,{})),[])
        # Every rendered E designation must have actual case proof, not
        # just the bare codes accepted by the preceding controls.
        for layer in ('Layer E','`E`','A, E','A + Layer E','**E**','(E)','A and E','e'):
            with self.subTest(layer=layer):
                spec=spec_for(layouts[0],{first:layer})
                self.assertTrue(any('manual NOT_REQUIRED' in err for err in evaluate(spec)))
                self.assertTrue(any('missing explicit manual spec cases' in err for err in evaluate(spec,[second])))
                self.assertEqual(evaluate(spec,[first]),[])
        # A complete raw matrix inside a comment or fence cannot provide
        # visible proof even if gate IDs and manual waiver are unchanged.
        spec=spec_for(layouts[0],{first:'E'})
        matrix_start=spec.index('| Case ID |')
        matrix_end=spec.index('\n\n## 11. Manual validation',matrix_start)
        for before,after in (('<!--\n','\n-->'),('~~~\n','\n~~~')):
            hidden=spec[:matrix_start]+before+spec[matrix_start:matrix_end]+after+spec[matrix_end:]
            errors=evaluate(hidden)
            self.assertTrue(any('case matrix' in err for err in errors),errors)
            errors=evaluate(hidden,[first])
            self.assertTrue(any('case matrix' in err for err in errors),errors)
            # Mentioning the IDs in plain prose is not a case declaration.
            visible_ids=hidden.replace('## 11. Manual validation','Case references: '+', '.join(ids)+'\n\n## 11. Manual validation')
            self.assertTrue(any('case matrix' in err for err in evaluate(visible_ids)))
        # M08: a matrix or manual PASS table in an indented code sample
        # must not satisfy the full gate; genuine indented continuation rows
        # are still counted, not discarded.
        for indent in ('    ','\t'):
            def code_table(text):
                return '\n'.join(indent+line if line.startswith('|') else line for line in text.split('\n'))
            self.assertTrue(any('case matrix' in err for err in evaluate(code_table(spec))))
            self.assertTrue(any('case matrix' in err for err in evaluate(code_table(spec),[first])))
            self.assertTrue(evaluate(spec,[first],code_table))
            def continued_row(text):
                return text.replace(f'| {first} |',indent+f'| {first} |',1)
            self.assertEqual(evaluate(spec,[first],continued_row),[])
        # A removed block may not join the header, separator or rows.
        for boundary in ('~~~text\nexample output\n~~~\n',
                         '<!-- standalone example -->\n',
                         '<!--\nexample output\n-->\n'):
            def interrupt(text, row_index):
                rows=[line for line in text.splitlines(keepends=True) if line.startswith('|')]
                return text.replace(rows[row_index],rows[row_index]+boundary,1)
            for row_index in (0,1):
                broken=interrupt(spec,row_index)
                self.assertNotEqual(broken,spec)
                self.assertTrue(evaluate(broken))
                self.assertTrue(evaluate(broken,[first]))
                self.assertTrue(evaluate(spec,[first],lambda text:interrupt(text,row_index)))
        for opener,closer in (('<pre>','</pre>'),('<textarea>','</textarea>'),('<DIV>','</DIV>')):
            wrapped=opener+'\n'+spec+'\n'+closer+'\n'
            self.assertTrue(evaluate(wrapped))
            self.assertTrue(evaluate(wrapped,[first]))
            self.assertTrue(evaluate(spec,[first],lambda text:opener+'\n'+text+'\n'+closer+'\n'))
        self.assertTrue(evaluate(spec,[first],lambda text:text.replace('- **Verdict:** PASS','<pre>\n- **Verdict:** PASS\n</pre>')))
        # Use the same table parser for rows with optional outer pipes and
        # indentation; an E row cannot become invisible through formatting.
        optional_pipes='\n'.join(line.strip()[1:-1] if line.startswith('|') else line for line in spec.splitlines())+'\n'
        self.assertTrue(any('manual NOT_REQUIRED' in err for err in evaluate(optional_pipes)))
        self.assertEqual(evaluate(optional_pipes,[first]),[])
        indented=spec.replace(f'| {first} |',f'   | {first} |',1)
        self.assertTrue(any('manual NOT_REQUIRED' in err for err in evaluate(indented)))
        self.assertEqual(evaluate(indented,[first]),[])
        optional=spec_for(layouts[0],{})
        self.assertEqual(evaluate(optional),[])
        conflict=optional.replace('- **Manual validation:** NOT_REQUIRED','- **Manual validation:** NOT_REQUIRED\n+ **Manual validation:** PASS')
        self.assertTrue(evaluate(conflict))
        spec=spec_for(layouts[0],{first:'E'})
        first_row=next(line for line in spec.splitlines() if line.startswith(f'| {first} |'))
        duplicate=spec.replace(first_row+'\n',first_row+'\n'+first_row+'\n',1)
        self.assertNotEqual(duplicate,spec)
        self.assertTrue(any('forward required IDs' in err for err in evaluate(spec.replace(f'| {first} |',f'| {second} |',1))))
        for malformed in (spec.replace('| Layer |','| Other |',1),
                          spec.replace('| Acceptance/DoD item |','| Layer |',1),
                          duplicate,
                          spec.replace('| E |','| |',1)):
            with self.subTest(malformed=malformed[:120]):
                errors=evaluate(malformed)
                self.assertTrue(any('case matrix' in err or 'case/layer' in err or 'case table' in err for err in errors),errors)


    def test_review_findings_must_match_final_counts(self):
        fixture=fixtures.HardeningTests();g=fixture.gate();entry=fixture.entry();reader=fixture.reader(g)
        path=g['review']['report'];original=reader(path)
        def evaluate(body):
            def modified(p):return body if p==path else reader(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,modified,True);return errors
        finding=('## 7. Findings\n\n### P0-F01-R01 — fixture blocker\n'
                 '- **Severity:** MAJOR\n- **Status:** OPEN\n\n')
        bad=original.replace('## 10. Verdict',finding+'## 10. Verdict')
        errors=evaluate(bad)
        self.assertTrue(any('Open MAJOR count does not match declared finding statuses' in e for e in errors),errors)
        fixed=bad.replace('- **Status:** OPEN','- **Status:** VERIFIED')
        self.assertEqual(evaluate(fixed),[])
        malformed=bad.replace('### P0-F01-R01','#### P0-F01-R01')
        self.assertTrue(any('canonical level-three finding heading' in e for e in evaluate(malformed)))
        for heading in (' ## 7. Findings', '## 7. Findings ##', '##\t7. Findings',
                        '## **7. Findings**', '## Unexpected'):
            with self.subTest(heading=heading):
                errors=evaluate(bad.replace('## 7. Findings',heading,1))
                self.assertTrue(any('Findings section' in e for e in errors),errors)
        self.assertTrue(evaluate(fixed.replace('## 7. Findings','## 7. Findings\n\n ## 7. Findings',1)))
        self.assertEqual(evaluate(fixed+'\n\n~~~\n ## 7. Findings\n~~~\n'),[])

    def test_explicit_manual_mode_supplementary_refs_and_placeholders(self):
        fixture=fixtures.HardeningTests();base_gate=fixture.gate();base_entry=fixture.entry()
        ids=base_gate['tests']['required_case_ids'];first=ids[0];reason=base_gate['manual_validation']['reason']
        def spec_for(manual=False,supplement=False):
            rows=''.join(
                f'| {case} | C | run fixture | expected | {"Manual" if manual and case==first else "Automated"} | fixture |\n'
                for case in ids)
            text=('- **Status:** PASS\n\n## 10. Automated test matrix\n'
                  '| Case ID | Layer | Setup/action | Expected result | Automated/manual | Evidence |\n'
                  '|---|---|---|---|---|---|\n'+rows+
                  '\n## 11. Manual validation\n- **Manual validation:** NOT_REQUIRED\n'
                  '- **Manual justification:** '+reason+'\n')
            if supplement:
                text += ('\n## 12. Timing evidence\n| Case ID | Timing observation |\n'
                         '|---|---|\n| '+ids[1]+' | 16.7 ms |\n')
            return text
        def evaluate(spec,manual_body=None):
            gate=copy.deepcopy(base_gate);entry=copy.deepcopy(base_entry);original=fixture.reader(gate)
            manual_path='docs/evidence/P0-F01/manual.md'
            if manual_body is not None:
                gate['manual_validation']={'verdict':'PASS','report':manual_path,'reason':None}
                entry['playtest_evidence']=[manual_path]
            def reader(p):
                if p==entry['gate_evidence']:return json.dumps(gate)
                if p==entry['spec']:return spec
                if p==manual_path:return manual_body
                return original(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,reader,True);return errors
        self.assertEqual(evaluate(spec_for(supplement=True)),[])
        cross_feature=spec_for(supplement=True)+'\nPrior regression: P0-F02-T01; related P0-F01-T99.\n'
        self.assertEqual(evaluate(cross_feature),[])
        readiness_reader=fixture.reader(base_gate)
        errors=[]
        validate_feature_gate('P0-F01',base_entry,errors,
                              lambda p:cross_feature if p==base_entry['spec'] else readiness_reader(p),False)
        self.assertEqual(errors,[])
        self.assertTrue(evaluate(cross_feature.replace('| '+first+' |','| P0-F02-T01 |',1)))
        self.assertTrue(any('manual NOT_REQUIRED' in e for e in evaluate(spec_for(manual=True))))
        encoded=spec_for(manual=True).replace('Manual | fixture |','Man&#117;al | fixture |',1)
        self.assertTrue(any('manual NOT_REQUIRED' in e for e in evaluate(encoded)))
        manual=('- **Feature:** P0-F01\n- **Tested commit/build:** '+'1'*40+
                '\n- **Tester:** Fixture tester\n- **Engine/build configuration:** Fixture engine\n'
                '- **Hardware/display:** Fixture hardware\n- **Scenario/spec:** Fixture scenario\n\n'
                '## Required manual cases\n| Case ID | Scenario | Observed | Result | Artifact/log |\n'
                '|---|---|---|---|---|\n| '+first+' | fixture | observed hit | PASS | logs/run.txt |\n'
                '\n## Decision\n- **Verdict:** PASS\n')
        self.assertEqual(evaluate(spec_for(manual=True),manual),[])
        bad=manual.replace('observed hit','TBD').replace('logs/run.txt','(TODO)')
        errors=evaluate(spec_for(manual=True),bad)
        self.assertTrue(any('requires substantive Observed and Artifact/log evidence' in e for e in errors),errors)
        for observation in ('Not tested','Not tested yet','Not executed','Skipped','No result','(Not run)'):
            with self.subTest(observation=observation):
                self.assertTrue(any('requires substantive Observed and Artifact/log evidence' in e
                                    for e in evaluate(spec_for(manual=True),manual.replace('observed hit',observation))))
        for artifact in ('[artifact]()','[artifact]( )','[artifact](#)','[artifact]','fixture','[artifact](TODO)'):
            with self.subTest(artifact=artifact):
                self.assertTrue(any('requires substantive Observed and Artifact/log evidence' in e
                                    for e in evaluate(spec_for(manual=True),manual.replace('logs/run.txt',artifact))))
        for artifact in ('logs/run.txt','capture.png','[log](logs/run.txt)',
                         '[log](https://example.invalid/actions/runs/123/artifacts/456)'):
            self.assertEqual(evaluate(spec_for(manual=True),manual.replace('logs/run.txt',artifact)),[])
        self.assertEqual(evaluate(spec_for(manual=True),manual.replace('observed hit','No accidental activations across 5 runs')),[])

    def test_visible_markdown_comments_preserve_evidence(self):
        source='<!-- hidden -->\n<!-- hidden\n- **Verdict:** FAIL\n-->\n'+'- **Verdict:** FAIL <!-- rerun required -->\n'+\
            '| F01 | MAJOR | OPEN | defect <!-- QA --> | tracking |\n'
        visible=outside_fences(source)
        self.assertEqual(visible[0],'- **Verdict:** FAIL')
        self.assertEqual([c.strip() for c in visible[1][1:-1].split('|')],['F01','MAJOR','OPEN','defect','tracking'])
        self.assertEqual(outside_fences('~~~\n<!-- literal fence example -->\n- **Verdict:** FAIL\n~~~\nActual instruction <!-- note -->'),['Actual instruction'])
        for ambiguous in ('- **Ver<!-- QA -->dict:** PASS','<!-- note -->- **Verdict:** PASS',
                          '- **Verdict:** PASS <!-- unclosed','actual <!-- note\n-->\nnext','<!-- note\n--> actual'):
            with self.subTest(ambiguous=ambiguous),self.assertRaises(SnapshotError):
                outside_fences(ambiguous)

    def test_annotated_visible_conflicting_verdict(self):
        fixture=fixtures.HardeningTests();g=fixture.gate();entry=fixture.entry();reader=fixture.reader(g)
        path=g['tests']['report'];original=reader(path)
        def evaluate(body):
            def modified(p):return body if p==path else reader(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,modified,True);return errors
        self.assertEqual(evaluate(original.replace('- **Verdict:** PASS','- **Verdict:** PASS <!-- verified -->\n<!-- - **Verdict:** FAIL -->')),[])
        for prefix in ('- ','+ ','* ','1. ','1) ','  + ','> - ','- [x] '):
            for suffix in (' <!-- rerun required -->','<!-- rerun required -->'):
                with self.subTest(prefix=prefix,suffix=suffix):
                    errors=evaluate(original.replace('- **Verdict:** PASS','- **Verdict:** PASS\n'+prefix+'**Verdict:** FAIL'+suffix))
                    self.assertTrue(any('Verdict' in err for err in errors),errors)
        for alternative in ('+ **Verdict:** PASS','- __Verdict:__ PASS','1. **Verdict:** PASS',
                            '- `Verdict:` PASS','> - **Verdict:** PASS'):
            self.assertTrue(evaluate(original.replace('- **Verdict:** PASS',alternative)))
        for alternate in ('+ __Verdict:__ FAIL','- `Verdict:` FAIL','- <strong>Verdict:</strong> FAIL','- **Verdict&#58;** FAIL',
                          '- [Verdict](#evidence): FAIL','- [**Verdict**](https://example.invalid/a(b)): FAIL',
                          '- [Verdict:](#evidence) FAIL','- [Verdict][ref]: FAIL\n\n[ref]: #evidence',
                          '- [Verdict][]: FAIL\n\n[Verdict]: #evidence','- [Verdict]: FAIL',
                          '- [Verdict](<https://example.invalid/evidence> "title"): FAIL'):
            errors=evaluate(original.replace('- **Verdict:** PASS','- **Verdict:** PASS\n'+alternate))
            self.assertTrue(any('Verdict' in err for err in errors),errors)

    def test_wrapped_report_fields_and_link_definitions(self):
        fixture=fixtures.HardeningTests();g=fixture.gate();entry=fixture.entry();reader=fixture.reader(g)
        path=g['tests']['report'];original=reader(path)
        def evaluate(body):
            def modified(p):return body if p==path else reader(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,modified,True);return errors
        self.assertEqual(evaluate(original),[])
        for definition in ('[Verdict]: #proof','[Verdict]:\n  #proof',
                           '[Verdict]: #proof "Reference title"',
                           '[Verdict]: #proof\n  "Reference title"',
                           '[Verdict]: #proof\n[other]: /artifact'):
            self.assertEqual(evaluate(original.rstrip()+'\n\n'+definition+'\n'),[],definition)
        for wrapped in ('- [Verdict](\n  #proof): FAIL',
                        '- [Verdict](\n  https://example.invalid/a(b)\n  "proof"): FAIL',
                        '- [Verdict](#proof):\n  FAIL',
                        '- [Verdict](#proof)\n  : FAIL',
                        '- **Verdict:**\n  FAIL',
                        '- [Verdict][ref]:\n  FAIL\n\n[ref]: #proof',
                        '[Verdict]: #proof extra text',
                        '[Verdict]\n: FAIL'):
            with self.subTest(wrapped=wrapped):
                errors=evaluate(original.rstrip()+'\n\n'+wrapped+'\n')
                self.assertTrue(any('Verdict' in err for err in errors),errors)
        # A definition-shaped continuation is rendered, not a link
        # definition. It cannot extend a canonical positive verdict.
        self.assertTrue(evaluate(original.rstrip()+'\n[Verdict]: #proof\n'))
        self.assertTrue(evaluate(original.replace('- **Verdict:** PASS','- [Verdict](\n  #proof): PASS')))
        self.assertTrue(evaluate(original.replace('- **Verdict:** PASS','- **Verdict:** PASS\n  FAIL')))
        self.assertEqual(evaluate(original.rstrip()+'\n\n~~~text\n- [Verdict](\n  #proof): FAIL\n~~~\n'),[])

    def test_nested_fields_and_raw_html_proof_profile(self):
        fixture=fixtures.HardeningTests();g=fixture.gate();entry=fixture.entry();reader=fixture.reader(g)
        path=g['tests']['report'];original=reader(path)
        review_path=g['review']['report'];review=reader(review_path)
        def evaluate(body, review_body=review):
            def modified(p):
                if p==path:return body
                if p==review_path:return review_body
                return reader(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,modified,True);return errors
        self.assertEqual(evaluate(original),[])
        # Unsupported visible containers must deny, not silently lose
        # a contradictory field when the nested link has a line break.
        for field in ('> - [Verdict](#proof): FAIL',
                      '> - [Verdict](\n>   #proof): FAIL',
                      '> > - [Verdict](\n> >   #proof): FAIL',
                      '- > - [Verdict](\n  >   #proof): FAIL',
                      '- Parent item\n  - [Verdict](\n    #proof): FAIL',
                      '- Parent item\n\n    - [Verdict](\n      #proof): FAIL',
                      '- Parent item\n  > - [Verdict](\n  >   #proof): FAIL'):
            with self.subTest(field=field):
                self.assertTrue(evaluate(original.rstrip()+'\n\n'+field+'\n'))
        # Never count even canonical evidence as proof inside raw HTML or
        # a multiline code span. Raw HTML is unsupported, not interpreted.
        for opener,closer in (('<pre>','</pre>'),('<PRE class="proof">','</PRE>'),
                              ('<pre\nclass="proof">','</pre>'),('<textarea>','</textarea>'),
                              ('<script type="text/plain">','</script>'),('<div>','</div>'),
                              ('<x-proof>','</x-proof>'),('<?sample','?>'),('<![CDATA[',']]>')):
            with self.subTest(opener=opener):
                self.assertTrue(evaluate(opener+'\n'+original+'\n'+closer+'\n'))
                self.assertTrue(evaluate(original.replace('- **Verdict:** PASS',opener+'\n- **Verdict:** PASS\n'+closer)))
                self.assertTrue(evaluate(original,opener+'\n'+review+'\n'+closer+'\n'))
        self.assertTrue(evaluate('`\n'+original+'\n`\n'))
        self.assertTrue(evaluate(original.rstrip()+'\n\n    - **Verdict:** FAIL\n'))
        # Preserve documented positive evidence: literal examples in a
        # top-level fence or complete inline code spans, and normal links.
        example='\n\n~~~text\n<pre>\n> - [Verdict](\n> #proof): FAIL\n</pre>\n~~~\n'
        self.assertEqual(evaluate(original.rstrip()+example),[])
        self.assertEqual(evaluate(original.rstrip()+'\n\nExample markup: `<pre>` and `</pre>`. <https://example.invalid/proof>\n'),[])
        self.assertEqual(evaluate(original.rstrip()+'\n\n[Verdict]: #proof\n'),[])

    def test_inline_backticks_do_not_open_evidence_fences(self):
        fixture=fixtures.HardeningTests();g=fixture.gate();entry=fixture.entry();reader=fixture.reader(g)
        path=g['tests']['report'];original=reader(path)
        def evaluate(body):
            def modified(p):return body if p==path else reader(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,modified,True);return errors
        self.assertEqual(evaluate(original),[])
        for fence in ('```','````','`````'):
            inline=fence+'sample'+fence
            output=fence+'text\nordinary output\n'+fence+'\n'
            with self.subTest(fence=fence):
                self.assertEqual(outside_fences(inline,proof=True),[inline])
                self.assertEqual(evaluate(original.rstrip()+'\n\n'+inline+'\n\n'+output),[])
                self.assertEqual(evaluate(original.rstrip()+'\n\n'+fence+'text\n- **Verdict:** FAIL\n'+fence+'\n'),[])
                self.assertTrue(evaluate(original.rstrip()+'\n\n'+inline+'\n\n- **Verdict:** FAIL\n\n'+output))
                self.assertTrue(evaluate(inline+'\n\n'+fence+'\n'+original.rstrip()+'\n'+fence+'\n\n'+output))
        with self.assertRaises(SnapshotError):
            outside_fences('```sample``\n- **Verdict:** FAIL\n',proof=True)

    def test_non_ascii_fence_suffix_cannot_supply_or_hide_evidence(self):
        fixture=fixtures.HardeningTests();g=fixture.gate();entry=fixture.entry();reader=fixture.reader(g)
        path=g['tests']['report'];original=reader(path)
        def evaluate(body):
            def modified(p):return body if p==path else reader(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,modified,True);return errors
        self.assertEqual(evaluate(original),[])
        for fence in ('```','~~~'):
            for suffix in ('',' ','\t',' \t'):
                with self.subTest(fence=fence,suffix=suffix):
                    prefix=fence+'text\nexample output\n'+fence+suffix+'\n\n'
                    self.assertEqual(evaluate(prefix+original),[])
            for suffix in ('\u00a0','\u2003','\u202f','\u3000',
                           '\x0b','\x0c','\x1c','\x1d','\x1e','\x85','\u2028','\u2029'):
                with self.subTest(fence=fence,suffix=suffix):
                    prefix=fence+'text\nexample output\n'+fence+suffix+'\n\n'
                    tail='\n'+fence+'text\nordinary output\n'+fence+'\n'
                    literal_proof=prefix+original.rstrip()+'\n\n'+fence+'\n'+tail
                    visible_conflict=(original.rstrip()+'\n\n'+prefix+'literal output\n'
                                      +fence+'\n\n- **Verdict:** FAIL\n'+tail)
                    self.assertTrue(evaluate(literal_proof))
                    self.assertTrue(evaluate(visible_conflict))

    def test_code_sample_is_not_mandatory_test_evidence(self):
        fixture=fixtures.HardeningTests();g=fixture.gate();entry=fixture.entry();reader=fixture.reader(g)
        path=g['tests']['report'];original=reader(path)
        def evaluate(body):
            def modified(p):return body if p==path else reader(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,modified,True);return errors
        self.assertEqual(evaluate(original),[])
        for indent in ('    ','\t'):
            hidden='\n'.join(indent+line if line.startswith('|') else line for line in original.split('\n'))
            self.assertNotEqual(hidden,original)
            self.assertTrue(evaluate(hidden))
            first=g['tests']['required_case_ids'][0]
            continued=original.replace(f'| {first} |',indent+f'| {first} |',1)
            self.assertEqual(evaluate(continued),[])
            self.assertTrue(evaluate(continued.replace('| PASS | 1 |','| FAIL | 1 |',1)))
        # Fence and HTML blocks cannot be erased to reconstruct a table.
        rows=[line for line in original.splitlines(keepends=True) if line.startswith('|')]
        for boundary in ('~~~text\nexample output\n~~~\n',
                         '```text\nexample output\n```\n',
                         '<!-- standalone example -->\n',
                         '<!--\nexample output\n-->\n'):
            for row_index in (0,1,2):
                interrupted=original.replace(rows[row_index],rows[row_index]+boundary,1)
                self.assertNotEqual(interrupted,original)
                self.assertTrue(evaluate(interrupted),(boundary,row_index))
        # A table cannot start inside an uninterrupted prose paragraph.
        self.assertTrue(evaluate(original.replace(rows[0],'Prose continuation\n'+rows[0],1)))
        # A code sample outside the table and canonical fields is harmless.
        self.assertEqual(evaluate(original.rstrip()+'\n\n~~~text\n| sample | row |\n~~~\n'),[])
        # Fence and indented code at a block boundary cannot establish fields.
        self.assertTrue(evaluate(original.replace('- **Verdict:** PASS','\n    - **Verdict:** PASS')))

    def test_verdict_in_comment_or_rejected_example_and_extra_role(self):
        fixture=fixtures.HardeningTests();g=fixture.gate();entry=fixture.entry();reader=fixture.reader(g)
        path=g['tests']['report'];original=reader(path)
        variants=[original.replace('- **Verdict:** PASS','<!--\n- **Verdict:** PASS\n-->'),
                  original.replace('## 15. Verdict\n- **Verdict:** PASS','## 15. Verdict\nNo final verdict.\n\n## Rejected example\n- **Verdict:** PASS'),
                  original.replace('## 15. Verdict\n','## 15. Verdict\n### Rejected example\n')]
        for bad in variants:
            def modified(p):return bad if p==path else reader(p)
            errors=[];validate_feature_gate('P0-F01',entry,errors,modified,True);self.assertTrue(errors,bad)
        for role,wrong in [('test_evidence',g['readiness']['report']),('review_evidence',g['tests']['report']),('playtest_evidence',g['review']['report'])]:
            e=copy.deepcopy(entry);e[role].append(wrong)
            errors=[];validate_feature_gate('P0-F01',e,errors,reader,True)
            self.assertTrue(any('canonical evidence roles' in x for x in errors),errors)

    def test_phase_findings_verdict_and_member_ancestry(self):
        reader=SnapshotReader(ROOT,'worktree')
        status=json.loads(reader('docs/PROJECT_STATUS.json'));features=status['features']
        path='docs/evidence/P0/phase-gate-report.md'
        actual_read=reader.read_bytes
        def phase_report(candidate,findings='',verdict='- **Verdict:** PASS'):
            rows=''.join(f"| {fid} | PASS | {features[fid]['test_evidence'][0]} | {features[fid]['review_evidence'][0]} | {features[fid]['verified_commit']} |\n" for fid in PHASE_FEATURES['P0'])
            return (f'- **Phase:** P0\n- **Gate status:** PASS\n- **Verified commit/build:** {candidate}\n\n## Feature status\n| Feature | Status | Test evidence | Review evidence | Verified commit |\n|---|---|---|---|---|\n'+rows+'\n## Open findings and known issues\n| ID | Severity | Status | Impact | Tracking/reference |\n|---|---|---|---|---|\n'+findings+'\n## Verdict\n- **Open BLOCKER count:** 0\n- **Open MAJOR count:** 0\n'+verdict+'\n')
        def evaluate(candidate,body):
            entry={'status':'PASS','verified_commit':candidate,'gate_evidence':[path]}
            with patch.object(reader,'read_bytes',side_effect=lambda p:body.encode('utf-8') if p==path else actual_read(p)):
                errors=[];validate_phase_evidence('P0',entry,features,reader,errors);return errors
        good=SKILL_AUTH_BASE
        self.assertEqual(evaluate(good,phase_report(good)),[])
        self.assertTrue(any('contradicts zero' in x for x in evaluate(good,phase_report(good,'| F01 | MAJOR | OPEN | defect | fixture |\n'))))
        self.assertTrue(any('contradicts zero' in x for x in evaluate(good,phase_report(good,'| F01 | MAJOR | OPEN | defect <!-- QA --> | fixture |\n'))))
        self.assertEqual(evaluate(good,phase_report(good,'| F01 | MAJOR | VERIFIED | defect <!-- QA --> | fixture |\n')),[])
        for row in (' | F01 | MAJOR | OPEN | defect <!-- QA --> | fixture |\n',
                    '   | F01 | MAJOR | OPEN | defect | fixture |\n',
                    'F01 | MAJOR | OPEN | defect <!-- QA --> | fixture\n',
                    '\t| F01 | MAJOR | OPEN | defect | fixture |\n'):
            with self.subTest(row=row):
                self.assertTrue(any('contradicts zero' in x for x in evaluate(good,phase_report(good,row))))
        self.assertEqual(evaluate(good,phase_report(good,'   | F01 | MAJOR | VERIFIED | defect | fixture |\n')),[])
        self.assertEqual(evaluate(good,phase_report(good,'F01 | MAJOR | VERIFIED | defect | fixture\n')),[])
        self.assertTrue(evaluate(good,phase_report(good,'| F01 | MAJOR | OPEN | defect | fixture |\n\n| F02 | MAJOR | OPEN | other | fixture |\n')))
        self.assertTrue(evaluate(good,phase_report(good,verdict='- **Verdict:** PASS\n+ **Open MAJOR count:** 1')))
        self.assertEqual(evaluate(good,phase_report(good,'<!-- | F01 | MAJOR | OPEN | defect | fixture | -->\n')),[])
        self.assertTrue(evaluate(good,phase_report(good,verdict='<!-- - **Verdict:** PASS -->')))
        self.assertTrue(evaluate(good,phase_report(good,verdict='## Rejected example\n- **Verdict:** PASS')))
        early=features['P0-F01']['verified_commit']
        self.assertTrue(any('does not contain verified member' in x for x in evaluate(early,phase_report(early))))

    def test_actual_phase_template_accepts_populated_report(self):
        reader=SnapshotReader(ROOT,'worktree')
        status=json.loads(reader('docs/PROJECT_STATUS.json'));features=status['features']
        path='docs/evidence/P0/phase-gate-report.md'
        template=reader('docs/templates/PHASE_GATE_REPORT.md')
        self.assertIsNotNone(template)
        candidate=SKILL_AUTH_BASE
        rows=''.join(f"| {fid} | PASS | {features[fid]['test_evidence'][0]} | {features[fid]['review_evidence'][0]} | {features[fid]['verified_commit']} |\n" for fid in PHASE_FEATURES['P0'])
        body=template.replace('# <PHASE-ID> Gate Report — <Phase title>','# P0 Gate Report — Foundation',1)
        body=body.replace('- **Phase:**\n','- **Phase:** P0\n',1)
        body=body.replace('- **Gate status:** DRAFT | PASS | FAIL | BLOCKED','- **Gate status:** PASS',1)
        body=body.replace('- **Verified commit/build:**\n',f'- **Verified commit/build:** {candidate}\n',1)
        body=body.replace('| | PASS | | | |\n',rows,1)
        findings='| F01 | MAJOR | VERIFIED | fixture resolved | fixture |\n'
        head='| ID | Severity | Status | Impact | Tracking/reference |\n|---|---|---|---|---|\n'
        self.assertIn(head+'| | | | | |\n',body)
        body=body.replace(head+'| | | | | |\n',head+findings,1)
        body=body.replace('- **Open BLOCKER count:**\n','- **Open BLOCKER count:** 0\n',1)
        body=body.replace('- **Open MAJOR count:**\n','- **Open MAJOR count:** 0\n',1)
        body=body.replace('- **Verdict:** PASS | FAIL | BLOCKED','- **Verdict:** PASS',1)
        entry={'status':'PASS','verified_commit':candidate,'gate_evidence':[path]}
        actual_read=reader.read_bytes
        def evaluate(report):
            with patch.object(reader,'read_bytes',side_effect=lambda p:report.encode('utf-8') if p==path else actual_read(p)):
                errors=[];validate_phase_evidence('P0',entry,features,reader,errors);return errors
        self.assertEqual(evaluate(body),[])
        self.assertEqual(evaluate(body.replace(findings,'')),[])
        self.assertTrue(evaluate(body.replace(findings,findings.replace('VERIFIED','OPEN'))))
        for indent in ('    ','\t'):
            coded=body.replace(head+findings,''.join(indent+line+'\n' for line in (head+findings).splitlines()),1)
            self.assertTrue(evaluate(coded))
        self.assertTrue(evaluate(body.replace('- **Open MAJOR count:** 0','- **Open MAJOR count:** 0\n- [Open MAJOR count](#evidence): 1')))
        self.assertTrue(evaluate(body.replace('- **Open MAJOR count:** 0','- **Open MAJOR count:** 0\n- [Open MAJOR count](\n  #evidence): 1')))
        self.assertEqual(evaluate(body.rstrip()+'\n\n[Open MAJOR count]: #evidence\n'),[])
        self.assertTrue(evaluate(body.replace('- **Open MAJOR count:** 0','- **Open MAJOR count:** 0\n> - [Open MAJOR count](\n> #evidence): 1')))
        for opener,closer in (('<pre>','</pre>'),('<div>','</div>')):
            self.assertTrue(evaluate(opener+'\n'+body+'\n'+closer+'\n'))
            self.assertTrue(evaluate(body.replace('- **Verdict:** PASS',opener+'\n- **Verdict:** PASS\n'+closer)))
        for boundary in ('~~~text\nexample output\n~~~\n','<!-- standalone sample -->\n'):
            self.assertTrue(evaluate(body.replace(head,head.splitlines(keepends=True)[0]+boundary+head.splitlines(keepends=True)[1],1)))
            self.assertTrue(evaluate(body.replace(head+findings,head+boundary+findings,1)))

class PublicCLITests(unittest.TestCase):
    def test_staged_and_historical_range_do_not_mix_worktree(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo=Path(tmp)/'repo'
            subprocess.run(['git','clone','--quiet','--no-hardlinks','--no-checkout',str(ROOT),str(repo)],check=True,capture_output=True)
            def git(*args):return subprocess.check_output(['git',*args],cwd=repo,stderr=subprocess.STDOUT).decode().strip()
            head=git('rev-parse','HEAD')
            git('checkout','--detach',head)
            env={k:v for k,v in os.environ.items() if not k.startswith('GITHUB_')};env.update(PYTHONUTF8='1',PYTHONDONTWRITEBYTECODE='1')
            # All candidate validator code stays on disk, while the Git index
            # and selected committed tree provide the actual evidence.
            def cli(*args):
                run=subprocess.run([sys.executable,'scripts/validate_project.py','--json',*args],cwd=repo,env=env,capture_output=True,text=True,encoding='utf-8')
                return run.returncode, json.loads(run.stdout)
            self.assertEqual(cli('--staged')[0],0)
            (repo/'.agents/skills/ash-handoff/SKILL.md').unlink()
            (repo/'docs/FEATURE_CATALOG.md').write_text('# altered worktree only\n',encoding='utf-8')
            rc,result=cli('--staged');self.assertEqual(rc,0,result)
            rc,result=cli('--all');self.assertEqual(rc,1,result)
            # Restore worktree and stage actual missing Skill to prove index
            # deletion is denied even when its worktree copy is restored.
            git('checkout','--','docs/FEATURE_CATALOG.md','.agents/skills/ash-handoff/SKILL.md')
            path='.agents/skills/ash-handoff/SKILL.md';raw=(repo/path).read_bytes()
            git('rm','--',path);(repo/path).parent.mkdir(parents=True,exist_ok=True);(repo/path).write_bytes(raw)
            rc,result=cli('--staged');self.assertEqual(rc,1,result)
            self.assertTrue(any('missing required file' in e or 'inventory mismatch' in e for e in result['errors']),result)
            git('reset','--hard',head)
            # Earlier range has no Skill install; run current executable
            # with historical HEAD/index but leave candidate scripts as
            # untracked/modified worktree files (read-only isolated clone).
            older='b57710cfbcdde09d923b2b16a22d7a9cc9b431d3'
            base='68f5cc082e180a8c1c6f2c5fe3b9cb57a682d196'
            old_head=git('rev-parse','--verify',older+'^{commit}')
            old_base=git('rev-parse','--verify',base+'^{commit}')
            code={p.name:p.read_bytes() for p in (repo/'scripts').glob('*.py')}
            git('checkout','--detach',old_head)
            for name,raw in code.items():(repo/'scripts'/name).write_bytes(raw)
            rc,result=cli('--base-ref',old_base);self.assertEqual(rc,0,result)

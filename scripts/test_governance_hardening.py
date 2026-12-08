import copy,json,unittest,os,sys,tempfile,subprocess,io,base64,hashlib
from collections import ChainMap
from types import SimpleNamespace
from pathlib import Path
from contextlib import ExitStack,redirect_stderr
import governance_history as h
from unittest.mock import patch
import validate_project as v
import governance_status as status_module


def github_env(values):
 # Overlay only the module's environment reads, never clear/restore the real
 # os.environ. Windows can drop inherited empty GIT_CONFIG_VALUE_* on restore.
 return patch.object(h, 'os', SimpleNamespace(environ=ChainMap(values, os.environ)))


class HardeningTests(unittest.TestCase):
 @classmethod
 def setUpClass(cls): cls.base=json.loads(v.STATUS_PATH.read_text())
 def gate(self):
  ids=[f'P0-F01-T{i:02d}' for i in range(1,9)]; candidate='1'*40; d='docs/evidence/P0-F01/'
  return {'schema_version':1,'feature_id':'P0-F01','spec':'docs/features/P0-F01-governance-and-goal-lock.md','candidate_commit':candidate,'readiness':{'verdict':'READY','report':d+'ready.md','open_blocker':0,'open_major':0},'tests':{'verdict':'PASS','report':d+'test.md','required_case_ids':ids,'passed_case_ids':ids},'manual_validation':{'verdict':'NOT_REQUIRED','report':None,'reason':'All mandatory governance assertions are machine-verifiable.'},'scope_audit':{'verdict':'PASS','report':d+'review.md','candidate_commit':candidate},'review':{'verdict':'PASS','report':d+'review.md','reviewed_commit':candidate,'open_blocker':0,'open_major':0},'dod':{'verdict':'COMPLETE','report':d+'review.md'},'remote_ci':{'verdict':'PENDING_AT_PUSH','run_url':None}}
 def entry(self):
  d='docs/evidence/P0-F01/';return {'status':'PASS','spec':'docs/features/P0-F01-governance-and-goal-lock.md','gate_evidence':d+'gate.json','test_evidence':[d+'test.md'],'review_evidence':[d+'review.md'],'playtest_evidence':[],'verified_commit':'1'*40,'blockers':[]}
 def reader(self,g):
  d='docs/evidence/P0-F01/'; ids=[f'P0-F01-T{i:02d}' for i in range(1,9)]; c='1'*40
  test=f'- **Feature:** P0-F01\n- **Report status:** PASS\n- **Tested candidate/commit:** {c}\n\n## 5. Mandatory case results\n| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |\n|---|---|---|---|---|---|---|\n'+''.join(f'| {i} | unit | valid | valid | PASS | 1 | fixture |\n' for i in ids)+'\n## 15. Verdict\n- **Verdict:** PASS\n'
  review=f'- **Feature:** P0-F01\n- **Reviewed candidate/commit:** {c}\n\n## 10. Verdict\n- **Overall verdict:** PASS\n- **Scope-audit verdict:** PASS\n- **DoD verdict:** COMPLETE\n- **Open BLOCKER count:** 0\n- **Open MAJOR count:** 0\n'
  files={d+'gate.json':json.dumps(g),'docs/features/P0-F01-governance-and-goal-lock.md':'- **Status:** PASS\n\n## 10. Automated test matrix\n| Case ID | Acceptance/DoD item | Layer | Setup/action | Expected | Evidence |\n|---|---|---|---|---|---|\n'+''.join(f'| {i} | fixture | B | machine assertion | expected | fixture |\n' for i in ids)+'\n## 11. Manual validation\n- **Manual validation:** NOT_REQUIRED\n- **Manual justification:** All mandatory governance assertions are machine-verifiable.\n',d+'ready.md':'Readiness verdict: READY',d+'test.md':test,d+'review.md':review}; return files.get
 def test_completion_gate_valid(self):
  e=[]; v.validate_feature_gate('P0-F01',self.entry(),e,self.reader(self.gate()),True); self.assertEqual(e,[])
 def test_missing_passed_case(self):
  g=self.gate(); g['tests']['passed_case_ids']=[]; e=[]; v.validate_feature_gate('P0-F01',self.entry(),e,self.reader(g),True); self.assertTrue(any('not passed' in x for x in e))
 def test_failed_review(self):
  g=self.gate(); g['review']['verdict']='CHANGES_REQUIRED'; e=[]; v.validate_feature_gate('P0-F01',self.entry(),e,self.reader(g),True); self.assertTrue(any('review verdict' in x for x in e))
 def test_batched_pass_valid(self):
  old=copy.deepcopy(self.base); new=copy.deepcopy(self.base); old['features']['P0-F01']['status']='READY'; new['features']['P0-F01']=self.entry(); e=[]; v.validate_transitions(old,new,e,self.reader(self.gate())); self.assertEqual(e,[])
 def test_batched_pass_invalid(self):
  g=self.gate(); g['dod']['verdict']='INCOMPLETE'; old=copy.deepcopy(self.base); new=copy.deepcopy(self.base); old['features']['P0-F01']['status']='READY'; new['features']['P0-F01']=self.entry(); e=[]; v.validate_transitions(old,new,e,self.reader(g)); self.assertTrue(any('invalid batched' in x for x in e))
 def test_owner_record_required(self):
  self.assertFalse(status_module.adr_text_is_accepted('- **Status:** ACCEPTED\n- Decision: ACCEPTED'))
  self.assertTrue(status_module.adr_text_is_accepted('- **Status:** ACCEPTED\n- Decision: ACCEPTED\n- Accepted by: repository owner'))
 def test_authorization_parser(self):
  text='- **Status:** ACCEPTED\n- Decision: ACCEPTED\n- Accepted by: repository owner\n- **Authorized feature:** P0-F02\n- **Authorized paths:** `AGENTS.md`; `docs/**`'; self.assertEqual(v.parse_adr_authorization(text),('P0-F02',{'AGENTS.md','docs/**'}))
 def test_same_push_adr_cannot_authorize(self):
  p=copy.deepcopy(self.base); c=copy.deepcopy(self.base); p['features']['P0-F01']['status']='PASS'; c['features']['P0-F01']['status']='PASS'; e=[]; v.validate_change_policy(p,c,['AGENTS.md'],e,lambda _:None,lambda _:'changed',set(),'test'); self.assertTrue(any('pre-existing' in x for x in e))
 def test_preexisting_authorization(self):
  p=copy.deepcopy(self.base); c=copy.deepcopy(self.base); p['features']['P0-F01']['status']='PASS'; c['features']['P0-F01']['status']='PASS'; e=[]; v.validate_change_policy(p,c,['AGENTS.md'],e,lambda _:None,lambda _:'changed',{'AGENTS.md'},'test'); self.assertEqual(e,[])
 def test_accepted_adr_immutable(self):
  p=copy.deepcopy(self.base); c=copy.deepcopy(self.base); p['features']['P0-F01']['status']='PASS'; c['features']['P0-F01']['status']='PASS'; accepted='- **Status:** ACCEPTED\n- Decision: ACCEPTED\n- Accepted by: owner'; e=[]; v.validate_change_policy(p,c,['docs/decisions/ADR-0001-x.md'],e,lambda _:accepted,lambda _:accepted+'\nchanged',set(),'test'); self.assertTrue(any('immutable' in x for x in e))
 def test_contracts_required_and_protected(self):
  required={'docs/GOVERNANCE_ENFORCEMENT.md','docs/templates/FEATURE_GATE.json','docs/decisions/ADR-0004-governance-hardening-and-scope-boundary.md','scripts/governance_gate.py'}; self.assertTrue(required.issubset(v.REQUIRED_FILES)); self.assertTrue(all(v.path_is_protected(x) for x in ['docs/GOVERNANCE_ENFORCEMENT.md','scripts/governance_gate.py','.github/workflows/governance.yml']))
 def test_remote_commit_message_checked(self):
  with patch.object(v,'git_output',return_value='bad message\n'):
   e=[]; v.validate_remote_commit_message('abc1234',self.base,e)
  self.assertTrue(any('invalid commit message' in x for x in e))

class ScopedGrantTests(unittest.TestCase):
 @classmethod
 def setUpClass(cls):
  cls.grants = h.grants_at_ref(h.BOOTSTRAP_BASE)
  cls.grant = next(g for g in cls.grants if g.kind == 'maintenance')

 def test_one_bootstrap_grant_and_exact_immutable_records(self):
  self.assertEqual([g for g in self.grants if g.kind == 'maintenance'], [self.grant])
  self.assertEqual(self.grant.paths, h.BOOTSTRAP_PATHS)
  self.assertEqual(self.grant.base, h.BOOTSTRAP_BASE)
  self.assertEqual(self.grant.source, h.BOOTSTRAP_REF)
  for key in ('ADR-0013', 'ADR-0014'):
   path = next(p for p in h.adr_paths_at_ref(h.BOOTSTRAP_BASE) if '/' + key in p)
   text = h.text_from_ref(h.BOOTSTRAP_BASE, path)
   errors = []
   h.validate_accepted_adr_immutability([path], lambda _: text, lambda _: text + '\n# edit', errors, 'fixture')
   self.assertEqual(len(errors), 1)

 def test_no_bootstrap_before_compatible_authorization(self):
  prior = 'c2378f9a17002a287855025e280d0f22e966df1a'
  grants = h.grants_at_ref(prior)
  self.assertFalse(any(g.kind == 'maintenance' for g in grants))
  with patch.object(h, 'hosted_workspace', return_value=False), patch.object(h, 'branch_name', return_value=h.BOOTSTRAP_REF):
   self.assertEqual(h.scoped_patterns(grants, 'P1-F03', set(h.BOOTSTRAP_PATHS), prior, 'head', lambda _: None, True), set())

 def test_staged_authoring_only_on_named_branch_exact_scope(self):
  with patch.object(h, 'hosted_workspace', return_value=False), patch.object(h, 'branch_name', return_value=h.BOOTSTRAP_REF):
   self.assertEqual(h.scoped_patterns(self.grants, 'P1-F03', set(h.BOOTSTRAP_PATHS), h.BOOTSTRAP_BASE, 'head', lambda _: None, True), set(h.BOOTSTRAP_PATHS))
   with self.assertRaises(h.Denied):
    h.scoped_patterns(self.grants, 'P1-F03', set(h.BOOTSTRAP_PATHS) | {'AGENTS.md'}, h.BOOTSTRAP_BASE, 'head', lambda _: None, True)
   with self.assertRaises(h.Denied):
    h.scoped_patterns(self.grants, 'P1-F03', set(h.BOOTSTRAP_PATHS), 'a'*40, 'head', lambda _: None, True)
   with self.assertRaises(h.Denied):
    h.scoped_patterns(self.grants, 'P1-F03', set(h.BOOTSTRAP_PATHS), h.BOOTSTRAP_BASE, 'head', lambda _: None)
  with patch.object(h, 'hosted_workspace', return_value=False), patch.object(h, 'branch_name', return_value='p1-f03-hitfeel'):
   with self.assertRaises(h.Denied):
    h.scoped_patterns(self.grants, 'P1-F03', set(h.BOOTSTRAP_PATHS), h.BOOTSTRAP_BASE, 'head', lambda _: None, True)

 def test_historical_qa_is_not_ordinary_permission(self):
  for key, (filename, source, candidate) in h.QA.items():
   with self.subTest(adr=key):
    qa = next(g for g in self.grants if g.identity == key and g.kind == 'qa')
    self.assertEqual(qa.source, source)
    self.assertEqual(qa.candidate, candidate)
    self.assertEqual(qa.paths, frozenset({'.github/workflows/' + filename}))
    with patch.object(h, 'hosted_workspace', return_value=False), patch.object(h, 'branch_name', return_value='main'):
     self.assertEqual(h.scoped_patterns(self.grants, qa.feature, set(qa.paths), 'a'*40, 'b'*40, lambda _: None), set())
  with patch.object(h, 'hosted_workspace', return_value=False), patch.object(h, 'branch_name', return_value='product'):
   self.assertEqual(h.scoped_patterns(self.grants, 'P0-F05', {'scripts/governance_history.py'}, 'a'*40, 'b'*40, lambda _: None), {'scripts/governance_history.py'})
   self.assertEqual(h.scoped_patterns(self.grants, 'P0-F06', {'.github/workflows/p0-f06-ci.yml'}, 'a'*40, 'b'*40, lambda _: None), {'.github/workflows/p0-f06-ci.yml'})

 def test_historical_qa_replay_exact_wrapper_and_product_identity(self):
  for key, revisions in h.QA_HISTORY.items():
   grant = next(g for g in self.grants if g.identity == key and g.kind == 'qa')
   for revision, pin in revisions.items():
    with self.subTest(adr=key, revision=revision):
     base = 'a'*40
     with patch.object(h, 'branch_name', return_value=grant.source), patch.object(h, 'remote_ref', return_value=revision), patch.object(h, 'parents', return_value=[base]), patch.object(h, 'api', return_value={'sha': pin}):
      h.local_qa_preflight(grant, base, revision, lambda _: 'PRODUCT_SHA: ' + pin, False)
      with self.assertRaises(h.Denied):
       h.local_qa_preflight(grant, base, revision, lambda _: 'PRODUCT_SHA: ' + 'c'*40, False)
      with self.assertRaises(h.Denied):
       h.local_qa_preflight(grant, base, 'b'*40, lambda _: 'PRODUCT_SHA: ' + pin, False)
  # ADR-0011's diagnostic repins cannot be final authorization; 0012 retains
  # its own distinct ref and final product candidate, not a feature-wide union.
  old = next(g for g in self.grants if g.identity == 'ADR-0011' and g.kind == 'qa')
  self.assertNotIn('2759254d6eb32fe3c5e76a18366001dc19de6614', h.QA_HISTORY[old.identity])

 def test_historical_qa_wrong_branch_and_missing_api_fail_closed(self):
  grant = next(g for g in self.grants if g.identity == 'ADR-0012')
  revision, pin = next(iter(h.QA_HISTORY[grant.identity].items()))
  with patch.object(h, 'branch_name', return_value='qa/p1-f01-camera'):
   with self.assertRaises(h.Denied): h.local_qa_preflight(grant, 'a'*40, revision, lambda _: 'PRODUCT_SHA: ' + pin, False)
  with patch.object(h, 'branch_name', return_value=grant.source), patch.object(h, 'remote_ref', side_effect=h.Denied('unavailable')):
   with self.assertRaises(h.Denied): h.local_qa_preflight(grant, 'a'*40, revision, lambda _: 'PRODUCT_SHA: ' + pin, False)

 def test_malformed_and_ambiguous_path_fields_denied(self):
  accepted = '- **Status:** ACCEPTED\n- Decision: ACCEPTED\n- Accepted by: owner\n- **Authorized feature:** P1-F03\n'
  for suffix in ['- **Authorized paths:** `AGENTS.md` extra', '- **Authorized path:** `AGENTS.md`\n- **Authorized paths:** `AGENTS.md`', '- **Authorized paths:** `AGENTS.md`\n- **Authorized paths:**', '- **Authorized paths:** `../AGENTS.md`']:
   self.assertEqual(h.parse_adr_authorization(accepted+suffix), (None,set()))

 def test_git_read_failure_not_empty_scope(self):
  with patch.object(h, 'git_output', return_value=None):
   with self.assertRaises(h.Denied): h.changed_files_between('base', 'head')
   with self.assertRaises(h.Denied): h.staged_files()

 def test_hosted_missing_base_ref_fails_closed_but_local_full_tree_is_advisory(self):
  errors = []
  with patch.object(h, '_validate_status'), patch.object(h, 'hosted_workspace', return_value=True), github_env({'GITHUB_ACTIONS':'true','GITHUB_EVENT_NAME':'push'}), patch.object(sys, 'argv', ['scripts/validate_project.py','--all']):
   h.validate_status({}, errors, [])
   self.assertEqual(errors, ['authorization: hosted PR/push is missing a usable range base'])
  errors = []
  with patch.object(h, '_validate_status'), github_env({'GITHUB_ACTIONS':'false'}), patch.object(sys, 'argv', ['scripts/validate_project.py','--all']):
   h.validate_status({}, errors, [])
   self.assertEqual(errors, [])


 def test_hosted_range_requires_exactly_one_full_nonzero_base(self):
  invalid = [ ['--base-ref',''], ['--base-ref='], ['--base-ref','HEAD'],
              ['--base-ref','0'*40], ['--base-ref='+('0'*40)],
              ['--base-ref',h.BOOTSTRAP_BASE,'--base-ref='+h.BOOTSTRAP_BASE],
              ['--base-ref',h.BOOTSTRAP_BASE,'--base-r='], ['--base-re='+h.BOOTSTRAP_BASE],
              ['--base-ref='+h.BOOTSTRAP_BASE,'--base-ref='], ['--base-ref='+h.BOOTSTRAP_BASE,'--all'],
              ['--base-ref='+h.BOOTSTRAP_BASE,'--json','--json'] ]
  valid = [['--base-ref',h.BOOTSTRAP_BASE], ['--base-ref='+h.BOOTSTRAP_BASE]]
  with patch.object(h,'_validate_status'), patch.object(h,'hosted_workspace',return_value=True), github_env({'GITHUB_ACTIONS':'true','GITHUB_EVENT_NAME':'pull_request'}):
   for args in invalid + valid:
    with self.subTest(args=args), patch.object(sys,'argv',['scripts/validate_project.py',*args]):
     errors=[];h.validate_status({},errors,[])
     self.assertEqual(errors, ['authorization: hosted PR/push is missing a usable range base'] if args in invalid else [])


 def test_real_cli_mixed_base_spellings_cannot_skip_history(self):
  env={**os.environ,'GITHUB_ACTIONS':'true','GITHUB_EVENT_NAME':'pull_request',
       'GITHUB_WORKSPACE':str(h.ROOT),'GITHUB_EVENT_PATH':str(h.ROOT/'nonexistent-fixture-event.json')}
  for extra in (['--base-r='], ['--base-re',''], ['--base-ref='], ['--base='+h.BOOTSTRAP_BASE], ['--base-ref','0'*40]):
   with self.subTest(extra=extra):
    run=subprocess.run([sys.executable,'scripts/validate_project.py','--json','--base-ref',h.BOOTSTRAP_BASE,*extra],cwd=h.ROOT,env=env,capture_output=True,text=True,encoding='utf-8')
    self.assertEqual(run.returncode,1,run.stdout+run.stderr)
    self.assertIn('authorization: hosted PR/push is missing a usable range base',json.loads(run.stdout)['errors'])
  for args in (['--base-ref',h.BOOTSTRAP_BASE],['--base-ref='+h.BOOTSTRAP_BASE]):
   run=subprocess.run([sys.executable,'scripts/validate_project.py','--json',*args],cwd=h.ROOT,env=env,capture_output=True,text=True,encoding='utf-8')
   self.assertEqual(run.returncode,1,run.stdout+run.stderr)
   errors=json.loads(run.stdout)['errors']
   self.assertTrue(any('range authorization denied' in e for e in errors),errors)
   self.assertFalse(any('missing a usable range base' in e for e in errors),errors)

 def test_environment_overlay_preserves_inherited_empty_git_config(self):
  env={**os.environ,'GIT_CONFIG_COUNT':'1','GIT_CONFIG_KEY_0':'http.extraHeader','GIT_CONFIG_VALUE_0':''}
  code="""import os, subprocess, sys
sys.path.insert(0, 'scripts')
from test_governance_hardening import github_env, h
assert os.environ['GIT_CONFIG_VALUE_0'] == ''
before = dict(os.environ)
subprocess.check_call(['git','rev-parse','--verify','HEAD'])
with github_env({'GITHUB_ACTIONS':'fixture'}):
    assert h.os.environ['GITHUB_ACTIONS'] == 'fixture'
    assert dict(os.environ) == before
assert dict(os.environ) == before
assert os.environ['GIT_CONFIG_VALUE_0'] == ''
subprocess.check_call(['git','rev-parse','--verify','HEAD'])
"""
  run=subprocess.run([sys.executable,'-c',code],cwd=h.ROOT,env=env,capture_output=True,text=True,encoding='utf-8')
  self.assertEqual(run.returncode,0,run.stdout+run.stderr)


class TrustedDeliveryTests(unittest.TestCase):
 def setUp(self):
  self.base = h.BOOTSTRAP_BASE
  self.head = 'b'*40
  self.merge = 'c'*40
  self.event_merge = 'e'*40
  self.tree = 'd'*40
  self.grant = h.Grant('ADR-fixture','P1-F03',h.BOOTSTRAP_PATHS,'maintenance',h.BOOTSTRAP_REF,self.base)
  repo = {'id': h.REPOSITORY_ID, 'full_name': h.REPOSITORY}
  self.pr = {'number': 99, 'state': 'open', 'merged': False, 'draft': False, 'user': {'id': h.OWNER_ID}, 'merge_commit_sha': self.merge,
             'head': {'ref': self.grant.source, 'sha': self.head, 'repo': repo.copy()},
             'base': {'ref': 'main', 'sha': self.base, 'repo': repo.copy()}}
  self.event = {'number': 99, 'pull_request': copy.deepcopy(self.pr)}
  self.binding = {'grant': self.grant.identity, 'repo': h.REPOSITORY_ID, 'pr': 99, 'base': self.base, 'head': self.head}
  self.reviews = [{'id': 40, 'user': {'id': 12345, 'type': 'User'}, 'state': 'APPROVED', 'commit_id': self.head,
                   'submitted_at': '2026-12-03T10:00:00Z', 'body': 'AR_INDEPENDENT_REVIEW '+json.dumps(self.binding)}]
  self.comments = [{'id': 50, 'user': {'id': h.OWNER_ID, 'type': 'User'}, 'author_association': 'OWNER',
                    'created_at': '2026-12-03T11:00:00Z', 'updated_at': '2026-12-03T11:00:00Z',
                    'body': 'AR_OWNER_APPROVAL '+json.dumps({**self.binding,'review_id':40,'reviewer_id':12345})}]
  self.history = [{'number':99}]
  self.mapping = [{'number':99}]
  self.ref_main = self.base
  self.ref_head = self.head
  self.synthetic_parents = [self.base,self.head]
  self.synthetic_tree = self.tree
  self.live_synthetic_parents = None
  self.live_synthetic_tree = None

 def get(self,path,query=None):
  if path == '/pulls/'+str(self.pr['number']): return self.pr
  if path in ('/git/commits/'+self.merge, '/git/commits/'+self.event_merge):
   sha = path.rsplit('/', 1)[-1]
   parents = self.live_synthetic_parents if sha == self.merge and self.live_synthetic_parents is not None else self.synthetic_parents
   tree = self.live_synthetic_tree if sha == self.merge and self.live_synthetic_tree is not None else self.synthetic_tree
   return {'sha':sha,'parents':[{'sha':x} for x in parents],'tree':{'sha':tree}}
  raise h.Denied('unexpected read '+path)

 def get_list(self,path,query=None):
  if path == '/pulls':
   self.assertEqual(query, {'state':'all','head':'rua-den:'+self.grant.source})
   return self.history
  if path == '/pulls/'+str(self.pr['number'])+'/reviews': return self.reviews
  if path == '/issues/'+str(self.pr['number'])+'/comments': return self.comments
  if path == '/commits/'+self.merge+'/pulls': return self.mapping
  raise h.Denied('unexpected list '+path)

 def run_delivery(self, checkout=None, mode='pull_request', base=None, event_sha=None):
  if mode == 'push':
   context = {'ref':'refs/heads/main','before':self.base,'after':self.merge,'forced':False}
   ref = 'refs/heads/main'
  else:
   context = self.event
   ref = 'refs/pull/'+str(self.pr['number'])+'/merge'
  with ExitStack() as stack:
   stack.enter_context(patch.object(h,'event_context',return_value=(mode,context)))
   stack.enter_context(patch.object(h,'api',side_effect=self.get))
   stack.enter_context(patch.object(h,'api_list',side_effect=self.get_list))
   stack.enter_context(patch.object(h,'parents',side_effect=lambda sha: [self.base] if sha == self.head else self.synthetic_parents))
   stack.enter_context(patch.object(h,'tree_oid',side_effect=lambda sha: self.tree if sha == self.head else self.synthetic_tree))
   stack.enter_context(patch.object(h,'remote_ref',side_effect=lambda ref: self.ref_main if ref == 'main' else self.ref_head))
   stack.enter_context(github_env({'GITHUB_SHA':event_sha or self.merge,'GITHUB_REF':ref}))
   # Never emit mock receipt markers into real hosted CI evidence.
   with redirect_stderr(io.StringIO()):
    h.maintenance_delivery(self.grant, base or self.base, checkout or self.head)

 def test_exact_pr_head_and_synthetic_merge_both_accepted(self):
  self.run_delivery(self.head)
  self.run_delivery(self.merge)

 def test_solo_advisor_denies_regenerated_merge_with_alternate_tree_or_parents(self):
  self.grant = h.Grant('ADR-fixture','P1-F03',h.BOOTSTRAP_PATHS,'maintenance',h.BOOTSTRAP_REF,
                       self.base,review_mode='solo-advisor')
  self.pr['number'] = 50
  self.event['number'] = 50
  self.event['pull_request'] = copy.deepcopy(self.pr)
  self.history = self.mapping = [{'number':50}]
  self.live_synthetic_tree = 'f'*40
  with self.assertRaises(h.Denied): self.run_delivery(self.head, event_sha=self.event_merge)
  self.live_synthetic_tree = None
  self.live_synthetic_parents = [self.head, self.base]
  with self.assertRaises(h.Denied): self.run_delivery(self.event_merge, event_sha=self.event_merge)

 def test_main_integration_accepted_only_with_exact_merge_mapping(self):
  self.pr.update(state='closed',merged=True,merged_at='2026-12-03T12:00:00Z')
  self.ref_main = self.merge
  self.run_delivery(self.merge, 'push')
  self.mapping = [{'number':16}]
  with self.assertRaises(h.Denied): self.run_delivery(self.merge, 'push')

 def test_distinct_account_integration_rejects_missing_late_or_ambiguous_chronology(self):
  self.pr.update(state='closed',merged=True);self.ref_main=self.merge
  for stamp in (None,'','2026-12-03T09:00:00Z','2026-12-03T10:30:00Z','2026-12-03T11:00:00Z','2026-12-03T12:00:00+00:00','2026-02-30T12:00:00Z'):
   with self.subTest(merged_at=stamp):
    self.pr['merged_at']=stamp
    with self.assertRaises(h.Denied):self.run_delivery(self.merge,'push')
  self.pr['merged_at']='2026-12-03T12:00:00Z'
  self.run_delivery(self.merge,'push')
  for submitted,approved in [('2026-12-03T12:30:00Z','2026-12-03T13:00:00Z'),('2026-12-03T10:00:00Z','2026-12-03T12:30:00Z'),('2026-12-03T10:00:00Z','2026-12-03T10:00:00Z'),('invalid','2026-12-03T11:00:00Z')]:
   with self.subTest(submitted=submitted,approved=approved):
    self.reviews[0]['submitted_at']=submitted
    self.comments[0]['created_at']=self.comments[0]['updated_at']=approved
    with self.assertRaises(h.Denied):self.run_delivery(self.merge,'push')

 def test_wrong_head_base_and_synthetic_tree_denied(self):
  with self.assertRaises(h.Denied): self.run_delivery('e'*40)
  with self.assertRaises(h.Denied): self.run_delivery(base='e'*40)
  self.synthetic_tree = 'e'*40
  with self.assertRaises(h.Denied): self.run_delivery(self.merge)

 def test_wrong_source_repo_and_gameplay_pr_denied(self):
  self.event['number'] = 16
  with self.assertRaises(h.Denied): self.run_delivery()
  self.event['number'] = 99
  self.pr['head']['repo']['id'] = 1
  with self.assertRaises(h.Denied): self.run_delivery()
  self.pr['head']['repo']['id'] = h.REPOSITORY_ID
  self.pr['head']['ref'] = 'p1-f03-hitfeel'
  with self.assertRaises(h.Denied): self.run_delivery()

 def test_replay_or_multiple_prs_denied(self):
  self.history.append({'number':100})
  with self.assertRaises(h.Denied): self.run_delivery()
  self.history.pop()
  self.pr.update(state='closed',merged=True,merged_at='2026-12-03T12:00:00Z')
  with self.assertRaises(h.Denied): self.run_delivery()

 def test_head_or_main_moved_denied(self):
  self.ref_main = 'e'*40
  with self.assertRaises(h.Denied): self.run_delivery()
  self.ref_main = self.base
  self.ref_head = 'e'*40
  with self.assertRaises(h.Denied): self.run_delivery()

 def test_missing_stale_or_same_account_attestation_denied(self):
  review = self.reviews.pop()
  with self.assertRaises(h.Denied): self.run_delivery()
  self.reviews.append(review)
  review['commit_id'] = 'e'*40
  with self.assertRaises(h.Denied): self.run_delivery()
  review['commit_id'] = self.head
  review['user']['id'] = h.OWNER_ID
  with self.assertRaises(h.Denied): self.run_delivery()

 def test_dismissed_review_and_edited_owner_comment_denied(self):
  self.reviews[0]['state'] = 'DISMISSED'
  with self.assertRaises(h.Denied): self.run_delivery()
  self.reviews[0]['state'] = 'APPROVED'
  self.comments[0]['updated_at'] = '2026-12-03T12:00:00Z'
  with self.assertRaises(h.Denied): self.run_delivery()

 def test_ambiguous_attestation_and_unknown_context_denied(self):
  self.comments.append({**self.comments[0], 'id':51})
  with self.assertRaises(h.Denied): self.run_delivery()
  self.comments.pop()
  with self.assertRaises(h.Denied): self.run_delivery(mode='workflow_dispatch')

 def test_marker_rejects_duplicate_keys_and_wrong_types(self):
  self.assertFalse(h.marker('AR_INDEPENDENT_REVIEW {"pr":99,"pr":99}', 'AR_INDEPENDENT_REVIEW', {'pr':99}))
  self.assertFalse(h.marker('AR_INDEPENDENT_REVIEW {"pr":true}', 'AR_INDEPENDENT_REVIEW', {'pr':1}))

 def test_unavailable_api_and_incomplete_pagination_denied(self):
  with patch.object(h,'api',side_effect=h.Denied('network unavailable')):
   with self.assertRaises(h.Denied): h.api_list('/pulls')
  with patch.object(h,'api',return_value=[{}]*100):
   with self.assertRaises(h.Denied): h.api_list('/pulls')

 def test_actual_git_range_exact_head_merge_and_same_push_denial(self):
  import governance_provenance as provenance
  with tempfile.TemporaryDirectory() as tmp:
   root = Path(tmp)/'fixture'
   def git(*args):
    return subprocess.check_output(['git','-C',str(root),*args], text=True, encoding='utf-8', stderr=subprocess.PIPE).strip()
   subprocess.run(['git','clone','--quiet','--no-hardlinks','--no-checkout',str(h.ROOT),str(root)],check=True,capture_output=True)
   git('checkout','--detach',self.base)
   git('config','user.name','Disposable governance fixture')
   git('config','user.email','fixture@example.invalid')
   for path in self.grant.paths:
    with (root/path).open('a',encoding='utf-8') as f:
     f.write('\n<!-- fixture only -->\n' if path.endswith('.md') else '\n# fixture only\n')
   git('add','--',*sorted(self.grant.paths))
   git('commit','--no-verify','-m','test(P1-F03): disposable authorization fixture')
   self.head = git('rev-parse','HEAD')
   self.tree = git('rev-parse','HEAD^{tree}')
   self.merge = git('commit-tree',self.tree,'-p',self.base,'-p',self.head,'-m','Merge disposable fixture')
   self.synthetic_tree = self.tree
   self.synthetic_parents = [self.base,self.head]
   self.pr['head']['sha'] = self.head
   self.pr['merge_commit_sha'] = self.merge
   self.pr['number']=19
   self.history=self.mapping=[{'number':19}]
   self.event = {'number':19,'pull_request':copy.deepcopy(self.pr)}
   fixture=SingleOwnerAttestationTests()
   fixture.setUp()
   fixture.bind_head(self.head)
   self.comments=fixture.comments
   self.ref_head = self.head
   with ExitStack() as stack:
    stack.enter_context(patch.object(h,'ROOT',root))
    stack.enter_context(patch.object(provenance,'ROOT',root))
    stack.enter_context(patch.object(h,'hosted_workspace',return_value=True))
    stack.enter_context(patch.object(h,'event_context',return_value=('pull_request',self.event)))
    stack.enter_context(patch.object(h,'api',side_effect=self.get))
    stack.enter_context(patch.object(h,'api_list',side_effect=self.get_list))
    stack.enter_context(patch.object(h,'remote_ref',side_effect=lambda ref: self.ref_main if ref == 'main' else self.ref_head))
    stack.enter_context(patch.object(h,'SINGLE_OWNER_DECISION_HASH',h.body_hash('fixture owner policy')))
    stack.enter_context(github_env({'GITHUB_EVENT_NAME':'pull_request','GITHUB_SHA':self.merge,'GITHUB_REF':'refs/pull/19/merge'}))
    stack.enter_context(redirect_stderr(io.StringIO()))
    for target in (self.head,self.merge):
     errors=[]; h.validate_ref_range(self.base,target,errors); self.assertEqual(errors,[])
    self.comments.pop()
    errors=[]; h.validate_ref_range(self.base,self.head,errors)
    self.assertTrue(any('owner attestation' in e for e in errors))
    with patch.object(h,'hosted_workspace',return_value=False):
     errors=[];h.validate_ref_range('c2378f9a17002a287855025e280d0f22e966df1a',self.head,errors)
     self.assertTrue(any('pre-existing' in e for e in errors))


class SingleOwnerAttestationTests(unittest.TestCase):
 def setUp(self):
  self.binding = {'grant': h.BOOTSTRAP_ID, 'repo': h.REPOSITORY_ID, 'pr': 19,
                  'base': h.BOOTSTRAP_BASE, 'head': 'b'*40}
  self.session = 'https://chatgpt.com/c/12345678-1234-1234-1234-123456789abc'
  self.policy = self.record(h.SINGLE_OWNER_DECISION, '09:00:00', 'fixture owner policy')
  self.report_data = {**self.binding,'advisor_session':self.session,'verdict':'PASS','scope_audit':'PASS','open_blocker':0,'open_major':0}
  self.report = self.record(h.SINGLE_OWNER_DECISION+1, '10:00:00',
      'Independent fixture review evidence: complete diff, exact base/head, scope audit, regression and integration evidence; no open findings.\nAR_ADVISOR_REVIEW '+json.dumps(self.report_data))
  self.approval_data = {**self.binding,'decision_id':h.SINGLE_OWNER_DECISION,'advisor_comment_id':self.report['id'],
      'advisor_session':self.session,'advisor_report_sha256':h.body_hash(self.report['body']),'independent':True,'full_diff_reviewed':True}
  self.approval = self.record(h.SINGLE_OWNER_DECISION+2, '11:00:00','AR_OWNER_APPROVAL '+json.dumps(self.approval_data))
  self.comments = [self.policy,self.report,self.approval]

 def bind_head(self, head):
  self.binding['head']=self.report_data['head']=self.approval_data['head']=head
  self.report['body']=self.report['body'].split('\nAR_ADVISOR_REVIEW ')[0]+'\nAR_ADVISOR_REVIEW '+json.dumps(self.report_data)
  self.approval_data['advisor_report_sha256']=h.body_hash(self.report['body'])
  self.approval['body']='AR_OWNER_APPROVAL '+json.dumps(self.approval_data)

 def record(self, identity, time, body):
  stamp='2026-12-03T'+time+'Z'
  return {'id':identity,'user':{'id':h.OWNER_ID,'type':'User'},'author_association':'OWNER',
          'created_at':stamp,'updated_at':stamp,'body':body}

 def attest(self):
  with patch.object(h,'SINGLE_OWNER_DECISION_HASH',h.body_hash('fixture owner policy')):
   return h.single_owner_attestations(self.comments,self.binding)

 def denied(self):
  with self.assertRaises(h.Denied): self.attest()

 def test_positive_distinct_records_same_transport(self):
  self.assertEqual(self.attest(),(self.report['id'],self.approval['id']))

 def test_policy_is_not_candidate_approval(self):
  self.comments=[self.policy];self.denied()

 def test_policy_missing_altered_or_edited_denied(self):
  self.comments.remove(self.policy);self.denied();self.comments.insert(0,self.policy)
  self.policy['body']+=' altered';self.denied();self.policy['body']='fixture owner policy'
  self.policy['updated_at']='2026-12-03T09:30:00Z';self.denied()

 def test_report_only_or_owner_only_denied(self):
  self.comments=[self.policy,self.report];self.denied()
  self.comments=[self.policy,self.approval];self.denied()

 def test_wrong_owner_or_bot_denied(self):
  self.approval['user']['id']=12345;self.denied();self.approval['user']['id']=h.OWNER_ID
  self.report['user']['type']='Bot';self.denied()

 def test_edited_report_or_approval_denied(self):
  self.report['updated_at']='2026-12-03T10:30:00Z';self.denied();self.report['updated_at']=self.report['created_at']
  self.approval['updated_at']='2026-12-03T11:30:00Z';self.denied()

 def test_changed_head_needs_new_review(self):
  self.binding['head']='e'*40;self.denied()

 def test_wrong_hash_session_or_independence_denied(self):
  for field,value in [('advisor_report_sha256','0'*64),('advisor_session','codex://threads/12345678-1234-1234-1234-123456789abc'),('independent',False),('full_diff_reviewed',False),('decision_id',1)]:
   with self.subTest(field=field):
    self.approval['body']='AR_OWNER_APPROVAL '+json.dumps({**self.approval_data,field:value});self.denied()

 def test_unidentifiable_or_nonpass_advisor_denied(self):
  for field,value in [('advisor_session','builder says approved'),('verdict','BLOCKED'),('open_blocker',1),('open_major',1),('scope_audit','FAIL'),('pr',16)]:
   with self.subTest(field=field):
    self.report['body']='Independent fixture review evidence: '+('test evidence '*10)+'\nAR_ADVISOR_REVIEW '+json.dumps({**self.report_data,field:value});self.denied()

 def test_combined_duplicate_and_early_approval_denied(self):
  self.comments.append(copy.deepcopy(self.report));self.denied();self.comments.pop()
  old=self.approval['body'];self.approval['body']=self.report['body']+'\n'+old;self.denied();self.approval['body']=old
  self.approval['created_at']=self.approval['updated_at']=self.report['created_at'];self.denied()

 def test_malformed_duplicate_keys_and_boolean_counts_denied(self):
  old=self.report['body']
  self.report['body']=old.replace('"open_blocker": 0','"open_blocker": 0, "open_blocker": 0');self.denied()
  self.report['body']=old.replace('"open_blocker": 0','"open_blocker": false');self.denied()

 def test_malformed_json_denied(self):
  self.report['body']='AR_ADVISOR_REVIEW {bad json'
  self.denied()

 def test_main_integration_and_replay_use_same_single_owner_records(self):
  delivery=TrustedDeliveryTests();delivery.setUp()
  delivery.grant=h.Grant(h.BOOTSTRAP_ID,'P1-F03',h.BOOTSTRAP_PATHS,'maintenance',h.BOOTSTRAP_REF,delivery.base)
  delivery.pr['number']=19;delivery.history=delivery.mapping=[{'number':19}]
  delivery.event={'number':19,'pull_request':copy.deepcopy(delivery.pr)}
  delivery.comments=self.comments
  with patch.object(h,'SINGLE_OWNER_DECISION_HASH',h.body_hash('fixture owner policy')):
   delivery.run_delivery(delivery.head);delivery.run_delivery(delivery.merge)
   delivery.pr.update(state='closed',merged=True,merged_at='2026-12-03T12:00:00Z');delivery.ref_main=delivery.merge
   delivery.run_delivery(delivery.merge,'push')
   with self.assertRaises(h.Denied): delivery.run_delivery(delivery.head)
   with self.assertRaises(h.Denied): delivery.run_delivery(delivery.merge,'push',base='e'*40)

 def test_single_owner_integration_rejects_missing_late_or_ambiguous_chronology(self):
  delivery=TrustedDeliveryTests();delivery.setUp()
  delivery.grant=h.Grant(h.BOOTSTRAP_ID,'P1-F03',h.BOOTSTRAP_PATHS,'maintenance',h.BOOTSTRAP_REF,delivery.base)
  delivery.pr['number']=19;delivery.history=delivery.mapping=[{'number':19}]
  delivery.comments=self.comments;delivery.pr.update(state='closed',merged=True);delivery.ref_main=delivery.merge
  with patch.object(h,'SINGLE_OWNER_DECISION_HASH',h.body_hash('fixture owner policy')):
   for stamp in (None,'','2026-12-03T09:30:00Z','2026-12-03T10:30:00Z','2026-12-03T11:00:00Z','2026-12-03T12:00:00+00:00','2026-02-30T12:00:00Z'):
    with self.subTest(merged_at=stamp):
     delivery.pr['merged_at']=stamp
     with self.assertRaises(h.Denied):delivery.run_delivery(delivery.merge,'push')
   delivery.pr['merged_at']='2026-12-03T12:00:00Z'
   delivery.run_delivery(delivery.merge,'push')
   self.approval['created_at']=self.approval['updated_at']='2026-12-03T12:30:00Z'
   with self.assertRaises(h.Denied):delivery.run_delivery(delivery.merge,'push')
   self.report['created_at']=self.report['updated_at']='2026-12-03T12:15:00Z'
   with self.assertRaises(h.Denied):delivery.run_delivery(delivery.merge,'push')

 def test_dispatch_is_limited_to_bootstrap_pr19(self):
  grant=h.Grant(h.BOOTSTRAP_ID,'P1-F03',h.BOOTSTRAP_PATHS,'maintenance',h.BOOTSTRAP_REF,h.BOOTSTRAP_BASE)
  repo={'id':h.REPOSITORY_ID,'full_name':h.REPOSITORY}
  pr={'number':19,'head':{'ref':grant.source,'sha':self.binding['head'],'repo':repo},
      'base':{'ref':'main','sha':grant.base,'repo':repo}}
  with patch.object(h,'api_list',return_value=self.comments),patch.object(h,'SINGLE_OWNER_DECISION_HASH',h.body_hash('fixture owner policy')):
   self.assertEqual(h.attestations(pr,grant,grant.base,self.binding['head']),(self.report['id'],self.approval['id']))
  with patch.object(h,'api_list',return_value=[]):
   with self.assertRaises(h.Denied): h.attestations(pr,grant,grant.base,self.binding['head'])
   pr['number']=99
   with self.assertRaises(h.Denied): h.attestations(pr,grant,grant.base,self.binding['head'])

class SoloAdvisorAttestationTests(unittest.TestCase):
 def test_bootstrap_activation_rejects_publication_without_preserving_merge(self):
  self.assertFalse(h.solo_bootstrap_integrated(h.SOLO_BOOTSTRAP_PUBLICATION))

 def test_bootstrap_activation_requires_authoritative_single_merged_pr(self):
  pub=h.SOLO_BOOTSTRAP_PUBLICATION; candidate='c'*40; merge='m'*40; tree='t'*40
  authorized=set(h.BOOTSTRAP_PATHS)|{'docs/GOVERNANCE_ENFORCEMENT.md'}
  pr={'number':50,'state':'closed','merged':True,'merge_commit_sha':merge,
      'base':{'ref':'main','sha':pub,'repo':{'id':h.REPOSITORY_ID,'full_name':h.REPOSITORY}},
      'head':{'ref':h.SOLO_BOOTSTRAP_REF,'sha':candidate,'repo':{'id':h.REPOSITORY_ID,'full_name':h.REPOSITORY}},
      'merged_at':'2026-12-10T12:00:00Z'}
  with patch.object(h,'commit_oid',return_value='planning'), patch.object(h,'text_from_ref',side_effect=['adr','solo_bootstrap_integrated']), \
       patch.object(h,'blob_identity',return_value=h.SOLO_BOOTSTRAP_BLOB), patch.object(h,'parse_adr_authorization',return_value=('P3-F02',authorized)), \
       patch.object(h,'git_required',return_value=merge+'\n'), patch.object(h,'parents',side_effect=[[pub,candidate],[pub]]), \
       patch.object(h,'changed_files_between',return_value=sorted(authorized)), patch.object(h,'tree_oid',return_value=tree), \
       patch.object(h,'api_list',return_value=[{'number':50}]), patch.object(h,'api',side_effect=[pr,{'sha':merge,'parents':[{'sha':pub},{'sha':candidate}],'tree':{'sha':tree}}]), \
       patch.object(h,'attestations',return_value=(1,2)):
   self.assertTrue(h.solo_bootstrap_integrated('planning'))

  bad=dict(pr); bad['number']=51
  bad['state']='open'; bad['merged']=False
  with patch.object(h,'commit_oid',return_value='planning'), patch.object(h,'text_from_ref',side_effect=['adr','solo_bootstrap_integrated']), \
       patch.object(h,'blob_identity',return_value=h.SOLO_BOOTSTRAP_BLOB), patch.object(h,'parse_adr_authorization',return_value=('P3-F02',authorized)), \
       patch.object(h,'git_required',return_value=merge+'\n'), patch.object(h,'parents',side_effect=[[pub,candidate],[pub]]), \
       patch.object(h,'changed_files_between',return_value=sorted(authorized)), patch.object(h,'tree_oid',side_effect=['bad-tree',tree]), \
       patch.object(h,'api_list',return_value=[{'number':51}]), patch.object(h,'api',return_value=bad):
   self.assertFalse(h.solo_bootstrap_integrated('planning'))

 def test_explicit_future_mode_accepts_two_owner_records_without_bootstrap_policy(self):
  binding={'grant':'ADR-0035@'+'a'*40,'repo':h.REPOSITORY_ID,'pr':99,'base':'b'*40,'head':'c'*40,'tree':'d'*40}
  session='https://chatgpt.com/c/12345678-1234-1234-1234-123456789abc'
  payload='## Scope\nExact candidate and paths.\n## Checks\nRegression and CI checks.\n## Findings\nNo open findings.'
  report_data={**binding,'advisor_session':session,'advisor_artifact_sha256':h.body_hash(payload),'reviewer':'independent-sol','model':'gpt-6.2-sol','review_started_at':'2026-12-09T09:00:00Z','review_finished_at':'2026-12-09T09:30:00Z','verdict':'PASS','scope_audit':'PASS','open_blocker':0,'open_major':0}
  report_body='AR_ADVISOR_REVIEW '+json.dumps(report_data)+'\n'+h.ADVISOR_ARTIFACT_BEGIN+'\n'+payload+'\n'+h.ADVISOR_ARTIFACT_END
  report={'id':100,'user':{'id':h.OWNER_ID,'type':'User'},'author_association':'OWNER','created_at':'2026-12-09T10:00:00Z','updated_at':'2026-12-09T10:00:00Z','body':report_body}
  approval_data={**binding,'advisor_comment_id':100,'advisor_session':session,'advisor_artifact_sha256':h.body_hash(payload),'reviewer':'independent-sol','model':'gpt-6.2-sol','review_started_at':'2026-12-09T09:00:00Z','review_finished_at':'2026-12-09T09:30:00Z','advisor_report_sha256':h.body_hash(report_body),'independent':True,'full_diff_reviewed':True}
  approval={**report,'id':101,'created_at':'2026-12-09T11:00:00Z','updated_at':'2026-12-09T11:00:00Z','body':'AR_OWNER_APPROVAL '+json.dumps(approval_data)}
  self.assertEqual(h.solo_advisor_attestations([report,approval],binding),(100,101))

 def test_solo_route_rejects_missing_binding(self):
  self.assertRaises(h.Denied, h.solo_advisor_attestations, [], {'grant':'x','repo':h.REPOSITORY_ID,'pr':1,'base':'b'*40,'head':'c'*40})

 def test_artifact_mode_requires_exact_digest_reviewer_and_model(self):
  binding={'grant':'ADR-0035@'+'a'*40,'repo':h.REPOSITORY_ID,'pr':99,'base':'b'*40,'head':'c'*40,'tree':'d'*40}
  payload='## Scope\nExact candidate and paths.\n## Checks\nRegression checks.\n## Findings\nNo open findings.\n'+'complete independent review artifact '*4
  data={**binding,'advisor_artifact_sha256':h.body_hash(payload),'reviewer':'independent-sol','model':'gpt-6.2-sol','review_started_at':'2026-12-09T09:00:00Z','review_finished_at':'2026-12-09T09:30:00Z','verdict':'PASS','scope_audit':'PASS','open_blocker':0,'open_major':0}
  body='AR_ADVISOR_REVIEW '+json.dumps(data)+'\n'+h.ADVISOR_ARTIFACT_BEGIN+'\n'+payload+'\n'+h.ADVISOR_ARTIFACT_END
  report={'id':100,'user':{'id':h.OWNER_ID,'type':'User'},'author_association':'OWNER','created_at':'2026-12-09T10:00:00Z','updated_at':'2026-12-09T10:00:00Z','body':body}
  approval_data={**binding,'advisor_comment_id':100,'advisor_artifact_sha256':data['advisor_artifact_sha256'],'reviewer':'independent-sol','model':'gpt-6.2-sol','review_started_at':'2026-12-09T09:00:00Z','review_finished_at':'2026-12-09T09:30:00Z','advisor_report_sha256':h.body_hash(body),'independent':True,'full_diff_reviewed':True}
  approval={**report,'id':101,'created_at':'2026-12-09T11:00:00Z','updated_at':'2026-12-09T11:00:00Z','body':'AR_OWNER_APPROVAL '+json.dumps(approval_data)}
  self.assertEqual(h.solo_advisor_attestations([report,approval],binding),(100,101))
  bad=copy.deepcopy(report); bad['body']=body.replace(data['advisor_artifact_sha256'],'0'*64)
  with self.assertRaises(h.Denied): h.solo_advisor_attestations([bad,approval],binding)
  empty='## Scope\n## Checks\n## Findings'
  maldata={**data,'advisor_artifact_sha256':h.body_hash(empty)}
  malbody=('padding outside artifact '*20)+'\nAR_ADVISOR_REVIEW '+json.dumps(maldata)+'\n'+h.ADVISOR_ARTIFACT_BEGIN+'\n'+empty+'\n'+h.ADVISOR_ARTIFACT_END
  mal=copy.deepcopy(report); mal['body']=malbody
  malapproval_data={**approval_data,'advisor_artifact_sha256':h.body_hash(empty),'advisor_report_sha256':h.body_hash(malbody)}
  malapproval=copy.deepcopy(approval); malapproval['body']='AR_OWNER_APPROVAL '+json.dumps(malapproval_data)
  with self.assertRaises(h.Denied): h.solo_advisor_attestations([mal,malapproval],binding)

 def test_edited_current_head_duplicate_is_denied(self):
  binding={'grant':'ADR-0035@'+'a'*40,'repo':h.REPOSITORY_ID,'pr':99,'base':'b'*40,'head':'c'*40,'tree':'d'*40}
  session='https://chatgpt.com/c/12345678-1234-1234-1234-123456789abc'
  payload='## Scope\nExact candidate.\n## Checks\nAll checks.\n## Findings\nNo findings.\nreview evidence '*15
  data={**binding,'advisor_session':session,'advisor_artifact_sha256':h.body_hash(payload),'reviewer':'independent-sol','model':'gpt-6.2-sol','review_started_at':'2026-12-09T09:00:00Z','review_finished_at':'2026-12-09T09:30:00Z','verdict':'PASS','scope_audit':'PASS','open_blocker':0,'open_major':0}
  body='AR_ADVISOR_REVIEW '+json.dumps(data)+'\n'+h.ADVISOR_ARTIFACT_BEGIN+'\n'+payload+'\n'+h.ADVISOR_ARTIFACT_END
  report={'id':100,'user':{'id':h.OWNER_ID,'type':'User'},'author_association':'OWNER','created_at':'2026-12-09T10:00:00Z','updated_at':'2026-12-09T10:00:00Z','body':body}
  approval_data={**binding,'advisor_comment_id':100,'advisor_session':session,'advisor_artifact_sha256':h.body_hash(payload),'reviewer':'independent-sol','model':'gpt-6.2-sol','review_started_at':'2026-12-09T09:00:00Z','review_finished_at':'2026-12-09T09:30:00Z','advisor_report_sha256':h.body_hash(body),'independent':True,'full_diff_reviewed':True}
  approval={**report,'id':101,'created_at':'2026-12-09T11:00:00Z','updated_at':'2026-12-09T11:00:00Z','body':'AR_OWNER_APPROVAL '+json.dumps(approval_data)}
  edited=copy.deepcopy(report); edited['id']=102; edited['updated_at']='2026-12-09T10:30:00Z'
  with self.assertRaises(h.Denied): h.solo_advisor_attestations([report,approval,edited],binding)

 def test_solo_bootstrap_trusted_delivery_matrix(self):
  delivery=TrustedDeliveryTests();delivery.setUp()
  delivery.base=h.SOLO_BOOTSTRAP_PUBLICATION
  delivery.ref_main=delivery.base
  delivery.synthetic_parents=[delivery.base,delivery.head]
  delivery.grant=h.Grant(h.SOLO_BOOTSTRAP_PATH+'@'+h.SOLO_BOOTSTRAP_BLOB,'P3-F02',
                         frozenset({
                          'scripts/governance_status.py','scripts/governance_history.py',
                          'scripts/test_governance.py','scripts/test_governance_hardening.py',
                          'docs/GOVERNANCE_ENFORCEMENT.md','docs/REVIEW_PROTOCOL.md',
                          '.agents/skills/ash-release-gate/SKILL.md',
                          '.claude/skills/ash-release-gate/SKILL.md',
                          'docs/evidence/maintenance/ci48-governance-repair.md'}),
                         'maintenance',h.SOLO_BOOTSTRAP_REF,delivery.base,review_mode='solo-advisor',
                         decision_path=h.SOLO_BOOTSTRAP_PATH,decision_blob=h.SOLO_BOOTSTRAP_BLOB)
  delivery.pr['number']=99
  delivery.pr['head']['ref']=h.SOLO_BOOTSTRAP_REF
  delivery.pr['base']['sha']=delivery.base
  delivery.history=delivery.mapping=[{'number':99}]
  delivery.event={'number':99,'pull_request':copy.deepcopy(delivery.pr)}
  delivery.event_merge='e'*40
  binding={'grant':delivery.grant.identity,'repo':h.REPOSITORY_ID,'pr':99,
           'base':delivery.base,'head':delivery.head,'tree':delivery.tree}
  session='https://chatgpt.com/c/12345678-1234-1234-1234-123456789abc'
  report_payload='## Scope\nExact candidate and paths.\n## Checks\nRegression and delivery checks.\n## Findings\nNo open findings.\n'+'Independent exact candidate review with full diff and delivery audit. '*4
  report_data={**binding,'advisor_session':session,'advisor_artifact_sha256':h.body_hash(report_payload),'reviewer':'independent-sol','model':'gpt-6.2-sol','review_started_at':'2026-12-03T09:00:00Z','review_finished_at':'2026-12-03T09:30:00Z',
               'verdict':'PASS','scope_audit':'PASS','open_blocker':0,'open_major':0}
  report={'id':100,'user':{'id':h.OWNER_ID,'type':'User'},'author_association':'OWNER',
          'created_at':'2026-12-03T10:00:00Z','updated_at':'2026-12-03T10:00:00Z',
          'body':'AR_ADVISOR_REVIEW '+json.dumps(report_data)+'\n'+h.ADVISOR_ARTIFACT_BEGIN+'\n'+report_payload+'\n'+h.ADVISOR_ARTIFACT_END}
  approval_data={**binding,'advisor_comment_id':100,'advisor_session':session,'advisor_artifact_sha256':h.body_hash(report_payload),'reviewer':'independent-sol',
                'model':'gpt-6.2-sol','review_started_at':'2026-12-03T09:00:00Z','review_finished_at':'2026-12-03T09:30:00Z','advisor_report_sha256':h.body_hash(report['body']),
                'independent':True,'full_diff_reviewed':True}
  approval={**report,'id':101,'created_at':'2026-12-03T11:00:00Z',
            'updated_at':'2026-12-03T11:00:00Z','body':'AR_OWNER_APPROVAL '+json.dumps(approval_data)}
  delivery.comments=[report,approval]
  with patch.object(h,'SINGLE_OWNER_DECISION_HASH',h.body_hash('fixture owner policy')):
   delivery.run_delivery(delivery.head,event_sha=delivery.event_merge)
   delivery.run_delivery(delivery.event_merge,event_sha=delivery.event_merge)
   delivery.pr.update(state='closed',merged=True,merged_at='2026-12-03T12:00:00Z')
   delivery.ref_main=delivery.merge
   delivery.run_delivery(delivery.merge,'push')
   with self.assertRaises(h.Denied): delivery.run_delivery(delivery.merge,'push',base='e'*40)
   delivery.history.append({'number':100})
   with self.assertRaises(h.Denied): delivery.run_delivery(delivery.head)
   delivery.history.pop()
   delivery.ref_head='e'*40
   with self.assertRaises(h.Denied): delivery.run_delivery(delivery.head)
  with patch.object(h,'hosted_workspace',return_value=False),patch.object(h,'branch_name',return_value=h.SOLO_BOOTSTRAP_REF), \
       patch.object(h,'maintenance_delivery'):
   with self.assertRaises(h.Denied):
    h.scoped_patterns((delivery.grant,),['P3-F02'],set(delivery.grant.paths)|{'docs/PROJECT_STATUS.json'},
                      delivery.base,delivery.head,lambda _:None)


class HistoricalProductRangeTests(unittest.TestCase):
 def test_published_qa_multicommit_range(self):
  # Offline fixture: exact Git objects of the published qa/p0-f06-ci history
  # (3 commits, 9 trees, 3 workflow blobs), not reimplemented QA logic.
  # Generated from verified GitHub blobs/commit/tree IDs; unpack ONLY in the
  # disposable clone. No workflow is executed, and no network is required.
  pack=base64.b64decode(
   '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'
  ,validate=True)
  self.assertEqual(hashlib.sha256(pack).hexdigest(),'b675208d94155252190ae3cd6a59b60e2b9f51b39c98f5b1bcafefb15be16a18')
  import governance_provenance as provenance
  with tempfile.TemporaryDirectory() as tmp:
   root=Path(tmp)/'fixture'
   subprocess.run(['git','clone','--quiet','--no-local','--no-checkout',str(h.ROOT),str(root)],check=True,capture_output=True)
   subprocess.run(['git','-C',str(root),'unpack-objects','-q'],input=pack,check=True,capture_output=True)
   base='44bf0d14678c8857488f66b1c0357464e06816f1'
   first='39dd98296286c652be873d991fef64a1c591795c'
   second='a59ebde89d806d8c8899c16145176edcccddae5b'
   tip='6741c8e7bd5d0e072b667980ee2c94ea1c3fe927'
   calls=[]
   def api(path,query=None):
    if path.startswith('/compare/'):
     old,new=path[len('/compare/'):].split('...')
     common=h.git_required(['merge-base',old,new]).strip()
     return {'merge_base_commit':{'sha':common},'status':'ahead' if old!=new else 'identical'}
    if path.startswith('/git/commits/'):
     pin=path.rsplit('/',1)[-1];calls.append(pin)
     return {'sha':h.commit_oid(pin)}
    raise h.Denied('unexpected mock API request')
   with patch.object(h,'ROOT',root),patch.object(provenance,'ROOT',root),patch.object(h,'hosted_workspace',return_value=False),patch.object(h,'branch_name',return_value='qa/p0-f06-ci'),patch.object(h,'remote_ref',return_value=tip),patch.object(h,'api',side_effect=api):
    self.assertEqual(h.parents(first),[base]);self.assertEqual(h.parents(second),[first]);self.assertEqual(h.parents(tip),[second])
    self.assertEqual(h.tree_oid(first),'0f69d309a29333fcd425c4fda47f930fdb7761dd')
    self.assertEqual(h.tree_oid(second),'7a1bf9af0ba2927a08c61bbc8939fc32dc465d2a')
    self.assertEqual(h.tree_oid(tip),'983bd8e53a32d05dc4ca4688c70ffb47bd089383')
    for start,end in ((first,second),(second,tip),(first,tip),(base,tip)):
     with self.subTest(start=start,end=end):
      errors=[];h.validate_ref_range(start,end,errors);self.assertEqual(errors,[])
    self.assertIn('9edc5b48e4c94d19523ced117a371f8349f07c39',calls)
    self.assertIn('5cc20b6cc123f629f057e67965776f7cd284fecc',calls)
    with patch.object(h,'branch_name',return_value='main'):
     errors=[];h.validate_ref_range(first,tip,errors);self.assertTrue(any('pre-existing' in e for e in errors))

 def test_invalid_adr_publication_denied_and_valid_prior_base_usable(self):
  import governance_provenance as provenance
  with tempfile.TemporaryDirectory() as tmp:
   root=Path(tmp)/'fixture'
   subprocess.run(['git','clone','--quiet','--no-hardlinks','--no-checkout',str(h.ROOT),str(root)],check=True,capture_output=True)
   def git(*args):return subprocess.check_output(['git','-C',str(root),*args],text=True,encoding='utf-8',stderr=subprocess.PIPE).strip()
   git('checkout','--detach',h.BOOTSTRAP_BASE)
   git('config','user.name','Disposable governance fixture');git('config','user.email','fixture@example.invalid')
   path='docs/decisions/ADR-9016-fixture-publication.md'
   header='# Disposable publication fixture\n- **Status:** ACCEPTED\n- Decision: ACCEPTED\n- Accepted by: owner\n- **Authorized feature:** P1-F03\n- **Authorized paths:** `docs/INDEX.md`\n'
   with patch.object(h,'ROOT',root),patch.object(provenance,'ROOT',root),patch.object(h,'hosted_workspace',return_value=False),patch.object(h,'branch_name',return_value='fixture-publication'):
    for suffix in ('','- **Authorization kind:** unknown\n','- **Authorization kind:** feature\n- **Authorized exception:** unknown\n'):
     with self.subTest(suffix=suffix):
      (root/path).write_text(header+suffix,encoding='utf-8');git('add',path)
      errors=[];h.validate_staged_policy({},errors);self.assertTrue(any('authorization' in e or 'grant' in e for e in errors),errors)
      git('commit','--no-verify','-m','docs(P1-F03): disposable invalid publication');bad=git('rev-parse','HEAD')
      errors=[];h.validate_ref_range(h.BOOTSTRAP_BASE,bad,errors);self.assertTrue(any('authorization' in e or 'grant' in e for e in errors),errors)
      git('reset','--hard',h.BOOTSTRAP_BASE)
    (root/path).write_text(header+'- **Authorization kind:** feature\n',encoding='utf-8');git('add',path)
    errors=[];h.validate_staged_policy({},errors);self.assertEqual(errors,[])
    git('commit','--no-verify','-m','docs(P1-F03): disposable valid publication');accepted=git('rev-parse','HEAD')
    errors=[];h.validate_ref_range(h.BOOTSTRAP_BASE,accepted,errors);self.assertEqual(errors,[])
    self.assertTrue(any(g.identity==path for g in h.grants_at_ref(accepted)))
    with (root/'docs/INDEX.md').open('a',encoding='utf-8') as f:f.write('\n<!-- fixture only -->\n')
    git('add','docs/INDEX.md');git('commit','--no-verify','-m','docs(P1-F03): disposable protected change');head=git('rev-parse','HEAD')
    errors=[];h.validate_ref_range(accepted,head,errors);self.assertEqual(errors,[])
    errors=[];h.validate_ref_range(h.BOOTSTRAP_BASE,head,errors);self.assertTrue(any('pre-existing' in e for e in errors),errors)
    # A proposal can remain non-authorizing, but its later acceptance is
    # subject to the same publication gate before it becomes immutable.
    git('reset','--hard',h.BOOTSTRAP_BASE)
    (root/path).write_text(header.replace('ACCEPTED','PROPOSED'),encoding='utf-8');git('add',path)
    git('commit','--no-verify','-m','docs(P1-F03): disposable proposal');proposal=git('rev-parse','HEAD')
    errors=[];h.validate_ref_range(h.BOOTSTRAP_BASE,proposal,errors);self.assertEqual(errors,[])
    self.assertFalse(any(g.identity==path for g in h.grants_at_ref(proposal)))
    (root/path).write_text(header,encoding='utf-8');git('add',path)
    errors=[];h.validate_staged_policy({},errors);self.assertTrue(any('unsupported authorization kind' in e for e in errors),errors)
    git('commit','--no-verify','-m','docs(P1-F03): disposable invalid acceptance')
    errors=[];h.validate_ref_range(proposal,git('rev-parse','HEAD'),errors);self.assertTrue(any('unsupported authorization kind' in e for e in errors),errors)
    git('reset','--hard',proposal)
    (root/path).write_text(header+'- **Authorization kind:** feature\n',encoding='utf-8');git('add',path)
    errors=[];h.validate_staged_policy({},errors);self.assertEqual(errors,[])
    git('commit','--no-verify','-m','docs(P1-F03): disposable valid acceptance')
    errors=[];h.validate_ref_range(proposal,git('rev-parse','HEAD'),errors);self.assertEqual(errors,[])

 def test_accepted_product_ranges_preserve_original_scope(self):
  # Real historical Git objects, not mocked product authorization. Identical
  # merge trees must not reattribute a reviewed feature's edits to its successor.
  cases = [
   ('P0-F03','55f3be19fb489e2fd6f3b25b719a3be4db060374','e7222c41ea67df21cc368b943e6b582f7cb6d5f8'),
   ('P0-F04','4319298672fdcba1954b328c11f075237326b6f6','5c8b76af9a6240fae192bafdbe5ec44b525e0e31'),
   ('P0-F05','27d972ab7cc85d6e0035c39e9db77bd5dd1557f9','517b99a10122669909d1a1a977d0cfb12a33b5a1'),
   ('P0-F06','44bf0d14678c8857488f66b1c0357464e06816f1','605893028ec4233e82ab6db82b6a2736ed25fc0c'),
   ('P0-F06-repair','ab38fdbe0025f66576f93d18ece04297c973710d','0e517909fcd08ba568111ba1a640324d61349c14'),
   ('P1-F01','68f5cc082e180a8c1c6f2c5fe3b9cb57a682d196','b57710cfbcdde09d923b2b16a22d7a9cc9b431d3'),
   ('P1-F03','b57710cfbcdde09d923b2b16a22d7a9cc9b431d3','2076668d9b63086c3ce3bc708f7f8c950eca0235'),
  ]
  with patch.object(h,'hosted_workspace',return_value=False), patch.object(h,'branch_name',return_value='historical-product'):
   for name,base,head in cases:
    with self.subTest(feature=name):
     errors=[];h.validate_ref_range(base,head,errors);self.assertEqual(errors,[])

 def test_future_explicit_maintenance_prior_base_and_unknown_fields(self):
  import governance_provenance as provenance
  with tempfile.TemporaryDirectory() as tmp:
   root = Path(tmp)/'fixture'
   subprocess.run(['git','clone','--quiet','--no-hardlinks','--no-checkout',str(h.ROOT),str(root)],check=True,capture_output=True)
   def git(*args): return subprocess.check_output(['git','-C',str(root),*args], text=True, encoding='utf-8', stderr=subprocess.PIPE).strip()
   git('checkout','--detach',h.BOOTSTRAP_BASE)
   git('config','user.name','Disposable governance fixture');git('config','user.email','fixture@example.invalid')
   path='docs/decisions/ADR-9015-fixture-maintenance.md'
   (root/path).write_text('\n'.join(['# Disposable ADR fixture','- **Status:** ACCEPTED','- Decision: ACCEPTED','- Accepted by: owner',
       '- **Authorization kind:** maintenance','- **Authorized feature:** P1-F03','- **Authorized paths:** `docs/INDEX.md`',
       '- **Authorized repository:** '+str(h.REPOSITORY_ID),'- **Authorized source ref:** refs/heads/codex/fixture-maintenance',
       '- **Authorized destination ref:** refs/heads/main','- **Authorization planning base:** '+h.BOOTSTRAP_BASE,'']),encoding='utf-8')
   git('add',path)
   with patch.object(h,'ROOT',root),patch.object(h,'hosted_workspace',return_value=False),patch.object(h,'branch_name',return_value='fixture-publication'):
    errors=[];h.validate_staged_policy({},errors);self.assertEqual(errors,[])
   git('commit','--no-verify','-m','docs(P1-F03): disposable future ADR')
   base=git('rev-parse','HEAD')
   with patch.object(h,'ROOT',root),patch.object(provenance,'ROOT',root),patch.object(h,'hosted_workspace',return_value=False),patch.object(h,'branch_name',return_value='codex/fixture-maintenance'):
    self.assertFalse(any(g.source=='codex/fixture-maintenance' for g in h.grants_at_ref(h.BOOTSTRAP_BASE)))
    with patch.object(h,'branch_name',return_value='fixture-publication'):
     errors=[];h.validate_ref_range(h.BOOTSTRAP_BASE,base,errors);self.assertEqual(errors,[])
    grants=h.grants_at_ref(base);g=next(g for g in grants if g.source=='codex/fixture-maintenance')
    self.assertEqual(g.base,base);self.assertEqual(g.paths,frozenset({'docs/INDEX.md'}))
    self.assertEqual(h.scoped_patterns(grants,'P1-F04',{'docs/INDEX.md'},base,base,lambda _:None,True),{'docs/INDEX.md'})
    with (root/path).open('a',encoding='utf-8') as f:f.write('- **Authorized exception:** unknown\n')
    git('add',path);git('commit','--no-verify','-m','docs(P1-F03): disposable ambiguous ADR')
    with self.assertRaises(h.Denied):h.grants_at_ref(git('rev-parse','HEAD'))

 def test_future_solo_mode_defaults_human_and_denies_before_bootstrap_merge(self):
  import governance_provenance as provenance
  with tempfile.TemporaryDirectory() as tmp:
   root=Path(tmp)/'fixture'; subprocess.run(['git','clone','--quiet','--no-hardlinks','--no-checkout',str(h.ROOT),str(root)],check=True,capture_output=True)
   source_head=subprocess.check_output(['git','-C',str(h.ROOT),'rev-parse','HEAD'],text=True,encoding='utf-8').strip()
   def git(*args): return subprocess.check_output(['git','-C',str(root),*args],text=True,encoding='utf-8',stderr=subprocess.PIPE).strip()
   git('checkout','--detach',h.BOOTSTRAP_BASE); git('config','user.name','fixture'); git('config','user.email','fixture@example.invalid')
   path='docs/decisions/ADR-9018-solo-fixture.md'
   body='\n'.join(['# Solo fixture','- **Status:** ACCEPTED','- Decision: ACCEPTED','- Accepted by: owner','- **Authorization kind:** maintenance','- **Authorized feature:** P1-F03','- **Authorized paths:** `docs/INDEX.md`','- **Authorized repository:** '+str(h.REPOSITORY_ID),'- **Authorized source ref:** refs/heads/codex/solo-fixture','- **Authorized destination ref:** refs/heads/main','- **Authorization planning base:** '+h.BOOTSTRAP_BASE,'- **Authorized review mode:** solo-advisor',''])
   (root/path).write_text(body,encoding='utf-8'); git('add',path)
   with patch.object(h,'ROOT',root),patch.object(provenance,'ROOT',root),patch.object(h,'hosted_workspace',return_value=False),patch.object(h,'branch_name',return_value='fixture-publication'):
    errors=[]; h.validate_staged_policy({},errors); self.assertTrue(any('solo-advisor' in e or 'bootstrap' in e for e in errors),errors)
   git('checkout','--detach',h.SOLO_BOOTSTRAP_PUBLICATION);git('reset','--hard',h.SOLO_BOOTSTRAP_PUBLICATION)
   authorized={
    'scripts/governance_status.py','scripts/governance_history.py','scripts/test_governance.py',
    'scripts/test_governance_hardening.py','docs/GOVERNANCE_ENFORCEMENT.md','docs/REVIEW_PROTOCOL.md',
    '.agents/skills/ash-release-gate/SKILL.md','.claude/skills/ash-release-gate/SKILL.md',
    'docs/evidence/maintenance/ci48-governance-repair.md'}
   for authorized_path in authorized:
    data=subprocess.run(['git','-C',str(h.ROOT),'show',f'{source_head}:{authorized_path}'],check=True,capture_output=True).stdout
    target=root/authorized_path;target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(data)
   git('add','--',*sorted(authorized));git('commit','--no-verify','-m','docs(P3-F02): disposable preserving repair candidate')
   candidate=git('rev-parse','HEAD')
   self.assertEqual(git('show','-s','--format=%P',candidate).split(),[h.SOLO_BOOTSTRAP_PUBLICATION])
   candidate_tree=git('rev-parse',candidate+'^{tree}')
   integrated=git('commit-tree',candidate_tree,'-p',h.SOLO_BOOTSTRAP_PUBLICATION,'-p',candidate,
                  '-m','Merge disposable ADR-0035 candidate preserving reviewed tree')
   self.assertEqual(git('show','-s','--format=%P',integrated).split(),[h.SOLO_BOOTSTRAP_PUBLICATION,candidate])
   git('checkout','--detach',integrated)
   git('reset','--hard',integrated)
   future='docs/decisions/ADR-9020-future-solo-fixture.md'
   future_body='\n'.join(['# Future solo fixture','- **Status:** ACCEPTED','- Decision: ACCEPTED','- Accepted by: owner',
       '- **Authorization kind:** maintenance','- **Authorized feature:** P1-F03','- **Authorized paths:** `docs/INDEX.md`',
       '- **Authorized repository:** '+str(h.REPOSITORY_ID),'- **Authorized source ref:** refs/heads/codex/future-solo-fixture',
       '- **Authorized destination ref:** refs/heads/main','- **Authorization planning base:** '+integrated,
       '- **Authorized review mode:** solo-advisor',''])
   (root/future).write_text(future_body,encoding='utf-8');git('add',future);git('commit','--no-verify','-m','docs(P1-F03): disposable future solo grant')
   published=git('rev-parse','HEAD')
   pr_number=97; repo={'id':h.REPOSITORY_ID,'full_name':h.REPOSITORY}
   grant_identity=h.SOLO_BOOTSTRAP_PATH+'@'+h.SOLO_BOOTSTRAP_BLOB
   binding={'grant':grant_identity,'repo':h.REPOSITORY_ID,'pr':pr_number,
            'base':h.SOLO_BOOTSTRAP_PUBLICATION,'head':candidate,'tree':candidate_tree}
   artifact='# Scope\nExact nine-path candidate and preserving integration reviewed.\n\n# Checks\nPublic activation, merge parents, tree and provider receipt checked.\n\n# Findings\nNo BLOCKER or MAJOR findings.'
   report_data={**binding,'advisor_artifact_sha256':h.body_hash(artifact),'reviewer':'fixture-independent-sol',
                'model':'gpt-6.2-sol','review_started_at':'2026-12-03T10:00:00Z',
                'review_finished_at':'2026-12-03T10:30:00Z','verdict':'PASS','scope_audit':'PASS',
                'open_blocker':0,'open_major':0}
   report_body=('Independent fixture report with exact diff, scope, activation and integration evidence. '*3+
                '\nAR_ADVISOR_REVIEW '+json.dumps(report_data)+'\n'+h.ADVISOR_ARTIFACT_BEGIN+'\n'+artifact+'\n'+h.ADVISOR_ARTIFACT_END)
   report={'id':100,'user':{'id':h.OWNER_ID,'type':'User'},'author_association':'OWNER',
           'created_at':'2026-12-03T10:45:00Z','updated_at':'2026-12-03T10:45:00Z','body':report_body}
   approval_data={**binding,'advisor_comment_id':100,'advisor_artifact_sha256':h.body_hash(artifact),
                  'reviewer':'fixture-independent-sol','model':'gpt-6.2-sol',
                  'review_started_at':'2026-12-03T10:00:00Z','review_finished_at':'2026-12-03T10:30:00Z',
                  'advisor_report_sha256':h.body_hash(report_body),'independent':True,'full_diff_reviewed':True}
   approval={'id':101,'user':{'id':h.OWNER_ID,'type':'User'},'author_association':'OWNER',
             'created_at':'2026-12-03T11:00:00Z','updated_at':'2026-12-03T11:00:00Z',
             'body':'AR_OWNER_APPROVAL '+json.dumps(approval_data)}
   pr={'number':pr_number,'state':'closed','merged':True,'draft':False,'merged_at':'2026-12-03T12:00:00Z',
       'merge_commit_sha':integrated,'base':{'ref':'main','sha':h.SOLO_BOOTSTRAP_PUBLICATION,'repo':repo},
       'head':{'ref':h.SOLO_BOOTSTRAP_REF,'sha':candidate,'repo':repo}}
   def provider_api(path,query=None):
    if path=='/pulls/'+str(pr_number): return pr
    if path=='/git/commits/'+integrated:
     return {'sha':integrated,'parents':[{'sha':h.SOLO_BOOTSTRAP_PUBLICATION},{'sha':candidate}],
             'tree':{'sha':candidate_tree}}
    raise AssertionError('unexpected provider API '+path)
   def provider_list(path,query=None):
    if path=='/pulls': return [{'number':pr_number}]
    if path=='/commits/'+integrated+'/pulls': return [{'number':pr_number}]
    if path=='/issues/'+str(pr_number)+'/comments': return [report,approval]
    raise AssertionError('unexpected provider list '+path)
   with patch.object(h,'ROOT',root),patch.object(provenance,'ROOT',root), \
        patch.object(h,'api',side_effect=provider_api),patch.object(h,'api_list',side_effect=provider_list):
    grants=h.grants_at_ref(published)
   grant=next(g for g in grants if g.identity.startswith(future+'@'))
   self.assertEqual((grant.review_mode,grant.base,grant.source),('solo-advisor',published,'codex/future-solo-fixture'))
   with patch.object(h,'ROOT',root),patch.object(provenance,'ROOT',root), \
        patch.object(h,'api',side_effect=provider_api),patch.object(h,'api_list',side_effect=lambda path,query=None: [] if path=='/commits/'+integrated+'/pulls' else provider_list(path,query)):
    self.assertFalse(h.solo_bootstrap_integrated(integrated))


class MaintenancePublicationTests(unittest.TestCase):
 def setUp(self):
  import governance_provenance as provenance
  tmp=tempfile.TemporaryDirectory();self.addCleanup(tmp.cleanup)
  self.root=Path(tmp.name)/'fixture'
  subprocess.run(['git','clone','--quiet','--no-hardlinks','--no-checkout',str(h.ROOT),str(self.root)],check=True,capture_output=True)
  self.planning=h.BOOTSTRAP_BASE
  self.git('checkout','--detach',self.planning)
  self.git('config','user.name','Disposable governance fixture');self.git('config','user.email','fixture@example.invalid')
  self.path='docs/decisions/ADR-9017-fixture-maintenance-publication.md'
  self.source='codex/fixture-publication-maintenance'
  self.accepted='\n'.join(['# Disposable maintenance publication fixture','- **Status:** ACCEPTED','- Decision: ACCEPTED','- Accepted by: owner',
      '- **Authorization kind:** maintenance','- **Authorized feature:** P1-F03','- **Authorized paths:** `docs/INDEX.md`',
      '- **Authorized repository:** '+str(h.REPOSITORY_ID),'- **Authorized source ref:** refs/heads/'+self.source,
      '- **Authorized destination ref:** refs/heads/main','- **Authorization planning base:** '+self.planning,''])
  stack=ExitStack();self.addCleanup(stack.close)
  stack.enter_context(patch.object(h,'ROOT',self.root));stack.enter_context(patch.object(provenance,'ROOT',self.root))
  stack.enter_context(patch.object(h,'hosted_workspace',return_value=False));stack.enter_context(patch.object(h,'branch_name',return_value='fixture-publication'))

 def git(self,*args):
  return subprocess.check_output(['git','-C',str(self.root),*args],text=True,encoding='utf-8',stderr=subprocess.PIPE).strip()

 def stage(self,body):
  (self.root/self.path).write_text(body,encoding='utf-8');self.git('add',self.path)
  errors=[];h.validate_staged_policy({},errors);return errors

 def commit(self,message='disposable maintenance publication'):
  self.git('commit','--no-verify','--allow-empty','-m','docs(P1-F03): '+message);return self.git('rev-parse','HEAD')

 def range_errors(self,base,head):
  errors=[];h.validate_ref_range(base,head,errors);return errors

 def test_maintenance_proposal_cannot_be_accepted_in_place(self):
  self.assertEqual(self.stage(self.accepted.replace('ACCEPTED','PROPOSED')),[])
  proposal=self.commit('disposable maintenance proposal')
  self.assertEqual(self.range_errors(self.planning,proposal),[])
  self.assertFalse(any(g.source==self.source for g in h.grants_at_ref(proposal)))
  errors=self.stage(self.accepted)
  self.assertTrue(any('staged as a new file alone' in e for e in errors),errors)
  # Force the invalid fixture into Git despite the staged denial. Both the
  # immediate acceptance and a wider range must reject the same declaration.
  accepted=self.commit('disposable late maintenance acceptance')
  for start in (proposal,self.planning):
   with self.subTest(start=start):
    errors=self.range_errors(start,accepted)
    self.assertTrue(any('accepted blob at publication' in e for e in errors),errors)
  with self.assertRaisesRegex(h.Denied,'accepted blob at publication'):
   h.grants_at_ref(accepted)
  child=self.commit('disposable unrelated child of invalid acceptance')
  errors=self.range_errors(accepted,child)
  self.assertTrue(any('accepted blob at publication' in e for e in errors),errors)

 def test_maintenance_publication_must_be_direct_not_identical_tree_merge(self):
  self.assertEqual(self.stage(self.accepted),[])
  published=self.commit()
  self.assertEqual(self.range_errors(self.planning,published),[])
  grant=next(g for g in h.grants_at_ref(published) if g.source==self.source)
  self.assertEqual(grant.base,published)
  self.assertEqual(grant.decision_blob,h.blob_identity(self.accepted))
  self.assertFalse(any(g.source==self.source for g in h.grants_at_ref(self.planning)))
  # Exact Git objects: identical tree to side parent, but the main-line
  # introduction is a two-parent commit. It must fail before it reaches main.
  merge=self.git('commit-tree',h.tree_oid(published),'-p',self.planning,'-p',published,'-m','docs(P1-F03): disposable merge publication')
  self.assertEqual(h.parents(merge),[self.planning,published])
  self.assertEqual(h.tree_oid(merge),h.tree_oid(published))
  errors=self.range_errors(self.planning,merge)
  self.assertTrue(any('not published alone on its declared planning base' in e for e in errors),errors)
  self.git('checkout','--detach',merge)
  child=self.commit('disposable unrelated child of invalid merge')
  errors=self.range_errors(merge,child)
  self.assertTrue(any('not published alone on its declared planning base' in e for e in errors),errors)
  errors=self.range_errors(self.planning,child)
  self.assertTrue(any('not published alone on its declared planning base' in e for e in errors),errors)

 def test_direct_maintenance_publication_survives_later_unrelated_range_and_merge(self):
  self.assertEqual(self.stage(self.accepted),[])
  published=self.commit()
  self.assertEqual(self.range_errors(self.planning,published),[])
  child=self.commit('disposable unrelated child of valid publication')
  self.assertEqual(self.range_errors(published,child),[])
  merge=self.git('commit-tree',h.tree_oid(child),'-p',published,'-p',child,'-m','docs(P1-F03): disposable merge after publication')
  self.assertEqual(self.range_errors(published,merge),[])
  self.git('checkout','--detach',merge)
  tip=self.commit('disposable unrelated child of valid merge')
  self.assertEqual(self.range_errors(merge,tip),[])
  grant=next(g for g in h.grants_at_ref(tip) if g.source==self.source)
  self.assertEqual(grant.base,published)
  self.assertEqual(grant.decision_blob,h.blob_identity(self.accepted))

class ParallelLaneHistoryTests(unittest.TestCase):
 """ADR-0032: grants resolve against active lanes and never cross lanes."""
 ADR = 'docs/decisions/ADR-0032-parallel-lanes-and-risk-tiers.md'

 def publication(self):
  out = subprocess.run(['git', 'log', '--diff-filter=A', '--format=%H', '--', self.ADR], cwd=h.ROOT,
                       capture_output=True, text=True, check=True).stdout.split()
  self.assertEqual(len(out), 1)
  return out[0]

 def test_adr_0032_registers_one_exact_maintenance_grant(self):
  commit = self.publication()
  grants = [g for g in h.grants_at_ref(commit) if g.kind == 'maintenance' and self.ADR in str(g)]
  self.assertEqual(len(grants), 1)
  grant = grants[0]
  self.assertEqual((grant.feature, grant.source, grant.base), ('P3-F02', 'codex/governance-parallel-lanes-impl', commit))
  self.assertEqual(len(grant.paths), 17)
  self.assertNotIn('docs/PROJECT_CHARTER.md', grant.paths)
  self.assertNotIn('docs/GAMEPLAY_CONTRACT.md', grant.paths)
  self.assertFalse(any(p.startswith(('.agents/', '.claude/', 'docs/skills/')) for p in grant.paths))
  # The relaxed parser must not revive the superseded ADR-0030 grant.
  self.assertFalse(any('ADR-0030' in str(g) for g in h.grants_at_ref(commit)))

 def test_scoped_patterns_accepts_lane_list_without_substring_match(self):
  grants = (h.Grant('fixture-a', 'P3-F03', frozenset({'docs/ARCHITECTURE.md'})),)
  with patch.object(h, 'hosted_workspace', return_value=False), patch.object(h, 'branch_name', return_value='lane-a'):
   self.assertEqual(h.scoped_patterns(grants, ['P3-F02', 'P3-F03'], {'docs/ARCHITECTURE.md'}, 'b', 'h', lambda _: None, True),
                    {'docs/ARCHITECTURE.md'})
   self.assertEqual(h.scoped_patterns(grants, 'P3-F0', {'docs/ARCHITECTURE.md'}, 'b', 'h', lambda _: None, True), set())

 def test_lane_grant_patterns_only_for_listed_lanes(self):
  grants = (h.Grant('a', 'P3-F03', frozenset({'docs/ARCHITECTURE.md'})), h.Grant('b', 'P2-F01', frozenset({'AGENTS.md'})))
  self.assertEqual(h.lane_grant_patterns(grants, {'active_features': ['P3-F02', 'P3-F03']}), {'P3-F03': {'docs/ARCHITECTURE.md'}})
  self.assertEqual(h.lane_grant_patterns(grants, {'active_feature': 'P2-F01'}), {'P2-F01': {'AGENTS.md'}})

 def test_lane_grant_patterns_require_exact_qualified_grant_identity(self):
  shared=frozenset({'game/combat/shared/**'})
  grants=(h.Grant('docs/decisions/ADR-a@'+'1'*40,'P3-F02',shared,'maintenance'),
          h.Grant('docs/decisions/ADR-b@'+'2'*40,'P3-F03',shared,'maintenance'))
  status={'active_features':['P3-F02','P3-F03']}
  self.assertEqual(h.lane_grant_patterns(grants,status,{'docs/decisions/ADR-a@'+'1'*40}),{'P3-F02':set(shared)})

 def test_split_ledger_range_unions_changed_entries(self):
  with patch.object(h,'load_status_from_ref',side_effect=[{'features':{'P3-F02':{'status':'READY'}}}, {'features':{'P3-F02':{'status':'IN_PROGRESS'}}},
                                                          {'features':{'P3-F02':{'status':'IN_PROGRESS'}}}, {'features':{'P3-F02':{'status':'IN_PROGRESS'},'P3-F03':{'status':'IN_PROGRESS'}}}]):
   deltas=[('c1','p1',{'docs/PROJECT_STATUS.json'},False),('c2','p2',{'docs/PROJECT_STATUS.json'},False)]
   self.assertEqual(h.changed_entries_across_range(deltas),{'P3-F02','P3-F03'})

 def _validate_mock_range(self, commits, statuses, changes, grant=None, source='fixture-source', base='base'):
  base_id=base if len(base)==40 else 'a'*40
  commit_ids=[commit if len(commit)==40 else (chr(ord('b')+i)+'0'*39) for i,commit in enumerate(commits)]
  refs={base_id:statuses[0]}
  for commit,status in zip(commit_ids,statuses[1:]): refs[commit]=status
  parents={commit:([base_id] if i == 0 else [commit_ids[i-1]]) for i,commit in enumerate(commit_ids)}
  head=commit_ids[-1]
  grants=() if grant is None else (grant,)
  def required(args):
   if args[:2] == ['rev-list','--reverse']:
    return '\n'.join(commit_ids)
   raise AssertionError(f'unexpected git command: {args}')
  def fake_run(*args,**kwargs): return SimpleNamespace(returncode=0)
  with patch.object(h,'commit_oid',side_effect=lambda ref: ref), \
       patch.object(h,'git_required',side_effect=required), \
       patch.object(h,'parents',side_effect=lambda ref: parents[ref]), \
       patch.object(h,'changed_files_for_commit',side_effect=lambda parent,commit: changes[commits[commit_ids.index(commit)]]), \
       patch.object(h,'load_status_from_ref',side_effect=lambda ref: refs[ref]), \
       patch.object(h,'grants_at_ref',return_value=grants), \
       patch.object(h,'validate_status'),patch.object(h,'validate_skill_snapshot'), \
       patch.object(h,'installed_required',return_value=set()), \
       patch.object(h,'validate_remote_commit_message'),patch.object(h,'ref_has_provenance_scanner',return_value=False), \
       patch.object(status_module,'load_lanes',return_value={}),patch.object(h,'reader_for_ref',return_value=lambda _:None), \
       patch.object(h,'hosted_workspace',return_value=False), \
       patch.object(h,'branch_name',return_value=source),patch.object(h.subprocess,'run',side_effect=fake_run):
   errors=[];h.validate_ref_range(base_id,head,errors);return errors

 def test_public_range_accepts_single_ledger_entry_but_denies_two_entries_one_commit(self):
  def status(f02='READY',f03='READY'):
   return {'active_phase':'P3','active_features':['P3-F02','P3-F03'],
           'features':{'P0-F01':{'status':'PASS'},'P3-F02':{'status':f02},'P3-F03':{'status':f03}}}
  one=self._validate_mock_range(['c1'],[status(),status('IN_PROGRESS')],
                                {'c1':{'docs/PROJECT_STATUS.json'}})
  self.assertEqual(one,[])
  two=self._validate_mock_range(['c1'],[status(),status('IN_PROGRESS','IN_PROGRESS')],
                                {'c1':{'docs/PROJECT_STATUS.json'}})
  self.assertTrue(any('shared-ledger bookkeeping may change only one feature entry' in e for e in two),two)

 def test_public_range_denies_split_two_entry_ledger_and_wrong_grant_base_or_source(self):
  def status(f02='READY',f03='READY'):
   return {'active_phase':'P3','active_features':['P3-F02','P3-F03'],
           'features':{'P0-F01':{'status':'PASS'},'P3-F02':{'status':f02},'P3-F03':{'status':f03}}}
  split=self._validate_mock_range(['c1','c2'],[status(),status('IN_PROGRESS'),status('IN_PROGRESS','IN_PROGRESS')],
                                  {'c1':{'docs/PROJECT_STATUS.json'},'c2':{'docs/PROJECT_STATUS.json'}})
  self.assertTrue(any('shared-ledger bookkeeping may change only one feature entry' in e for e in split),split)
  ordinary={'game/ordinary/outside.gd'}
  stale=h.Grant('ADR-stale','P3-F02',frozenset(ordinary),'maintenance','fixture-source','other-base')
  wrong_base=self._validate_mock_range(['c3'],[status(),status()],{'c3':ordinary},stale)
  self.assertEqual(wrong_base,['range authorization denied: named maintenance range does not match its unspent grant'])
  wrong_source=h.Grant('ADR-source','P3-F02',frozenset(ordinary),'maintenance','other-source','other-base')
  wrong_source_errors=self._validate_mock_range(['c4'],[status(),status()],{'c4':ordinary},wrong_source)
  self.assertEqual(len(wrong_source_errors),1)
  self.assertIn('spans lanes or falls outside every active lane',wrong_source_errors[0])
  self.assertTrue(wrong_source_errors[0].endswith('game/ordinary/outside.gd'),wrong_source_errors)

 def test_change_policy_judges_lanes_from_prior_status(self):
  gate = lambda fid, owned: json.dumps({'schema_version': 1, 'feature_id': fid, 'lane': {'owned_paths': owned, 'hub_claims': [],
                                        'start': {'approved_by': 'owner', 'date': '2026-12-08', 'reference': 'note'}}})
  files = {'docs/evidence/P3-F02/gate.json': gate('P3-F02', ['game/combat/heavy/**']),
           'docs/evidence/P3-F03/gate.json': gate('P3-F03', ['game/combat/dash/**'])}
  prior = {'active_phase': 'P3', 'active_features': ['P3-F02', 'P3-F03'], 'features': {
   'P0-F01': {'status': 'PASS'},
   'P3-F02': {'status': 'IN_PROGRESS', 'gate_evidence': 'docs/evidence/P3-F02/gate.json'},
   'P3-F03': {'status': 'IN_PROGRESS', 'gate_evidence': 'docs/evidence/P3-F03/gate.json'}}}
  widened = copy.deepcopy(prior)
  errors = []
  h.validate_change_policy(prior, widened, ['game/combat/heavy/a.gd', 'game/combat/dash/b.gd'], errors,
                           files.get, files.get, set(), 'fixture')
  self.assertTrue(any('spans lanes' in e for e in errors))
  errors = []
  h.validate_change_policy(prior, widened, ['game/combat/heavy/a.gd'], errors, files.get, files.get, set(), 'fixture')
  self.assertEqual(errors, [])


if __name__=='__main__': unittest.main(verbosity=2)

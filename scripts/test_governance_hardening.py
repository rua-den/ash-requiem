import copy,json,unittest
from unittest.mock import patch
import validate_project as v
import governance_status as status_module
class HardeningTests(unittest.TestCase):
 @classmethod
 def setUpClass(cls): cls.base=json.loads(v.STATUS_PATH.read_text())
 def gate(self):
  ids=[f'P0-F01-T{i:02d}' for i in range(1,9)]
  return {'schema_version':1,'feature_id':'P0-F01','spec':'docs/features/P0-F01-governance-and-goal-lock.md','candidate_commit':'1234567','readiness':{'verdict':'READY','report':'ready.md','open_blocker':0,'open_major':0},'tests':{'verdict':'PASS','report':'test.md','required_case_ids':ids,'passed_case_ids':ids},'manual_validation':{'verdict':'NOT_REQUIRED','report':None,'reason':'governance'},'scope_audit':{'verdict':'PASS','report':'review.md','candidate_commit':'1234567'},'review':{'verdict':'PASS','report':'review.md','reviewed_commit':'1234567','open_blocker':0,'open_major':0},'dod':{'verdict':'COMPLETE','report':'review.md'},'remote_ci':{'verdict':'PENDING_AT_PUSH','run_url':None}}
 def entry(self): return {'status':'PASS','spec':'docs/features/P0-F01-governance-and-goal-lock.md','gate_evidence':'gate.json','test_evidence':['test.md'],'review_evidence':['review.md'],'playtest_evidence':[],'verified_commit':'1234567','blockers':[]}
 def reader(self,g):
  ids='\n'.join(f'P0-F01-T{i:02d}' for i in range(1,9)); files={'gate.json':json.dumps(g),'docs/features/P0-F01-governance-and-goal-lock.md':'- **Status:** PASS\n'+ids,'ready.md':'Readiness verdict: READY','test.md':'Report status: PASS\n1234567','review.md':'Overall verdict: PASS\nScope-audit verdict: PASS\nDoD verdict: COMPLETE\n1234567'}; return files.get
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
if __name__=='__main__': unittest.main(verbosity=2)

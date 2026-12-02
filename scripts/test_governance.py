import copy,csv,json,tempfile,unittest
from pathlib import Path
from unittest.mock import patch
import validate_project as v
import governance_status as status_module
import governance_provenance as provenance_module
import validate_commit_message as cm
class CoreGovernanceTests(unittest.TestCase):
 @classmethod
 def setUpClass(cls): cls.base=json.loads(v.STATUS_PATH.read_text())
 def validate(self,s):
  e=[]; v.validate_status(s,e,[]); return e
 def test_baseline(self): self.assertEqual(self.validate(copy.deepcopy(self.base)),[])
 def test_goal_lock(self):
  s=copy.deepcopy(self.base); s['goal_lock']['statement']='drift'; self.assertTrue(any('protected AR-CLV1' in x for x in self.validate(s)))
 def test_unknown_feature(self):
  s=copy.deepcopy(self.base); s['features']['P9-F99']={'status':'PLANNED'}; self.assertTrue(any('feature keys mismatch' in x for x in self.validate(s)))
 def test_dependency(self):
  s=copy.deepcopy(self.base)
  s['features']['P0-F01']['status']='REVIEW'
  s['features']['P0-F02']={'status':'READY','spec':'docs/features/P0-F02-clean-godot-bootstrap.md','gate_evidence':'docs/evidence/P0-F02/gate.json'}
  s['active_feature']='P0-F02'
  self.assertTrue(any('dependency P0-F01' in x for x in self.validate(s)))
 def test_ready_needs_gate(self):
  s=copy.deepcopy(self.base); del s['features']['P0-F01']['gate_evidence']; self.assertTrue(any('requires gate_evidence' in x for x in self.validate(s)))
 def test_phase_pass_requires_features(self):
  s=copy.deepcopy(self.base)
  s['features']['P0-F06']['status']='PLANNED'
  s['phases']['P0']={'status':'PASS','gate_evidence':['docs/INDEX.md'],'verified_commit':'1234567'}
  self.assertTrue(any('P0 PASS requires P0-F06 PASS or DEFERRED' in x for x in self.validate(s)))
 def test_one_active(self):
  s=copy.deepcopy(self.base)
  s['features']['P0-F01']['status']='REVIEW'
  s['features']['P0-F02']={'status':'IN_PROGRESS','spec':'docs/features/P0-F02-clean-godot-bootstrap.md','gate_evidence':'docs/evidence/P0-F02/gate.json'}
  s['active_feature']='P0-F02'
  self.assertTrue(any('only one execution-active' in x for x in self.validate(s)))
 def test_deferred_needs_accepted_adr(self):
  s=copy.deepcopy(self.base); s['features']['P0-F02']={'status':'DEFERRED','defer_adr':'docs/INDEX.md'}; self.assertTrue(any('not owner-accepted' in x for x in self.validate(s)))
 def test_required_file_deletion(self):
  with tempfile.TemporaryDirectory() as tmp:
   e=[]
   with patch.object(status_module,'ROOT',Path(tmp)),patch.object(status_module,'REQUIRED_FILES',{'critical.txt'}): status_module.validate_required_files(e)
   self.assertEqual(e,['missing required file: critical.txt'])
 def test_asset_rejection(self):
  headers=provenance_module.MANIFEST_FIELDS
  with tempfile.TemporaryDirectory() as tmp:
   root=Path(tmp); (root/'docs').mkdir(); (root/'external').mkdir(); (root/'external/x.png').write_bytes(b'x')
   (root/'docs/provenance.md').write_text('# test ledger\n',encoding='utf-8')
   (root/'THIRD_PARTY_NOTICES.md').write_text('# notices\n',encoding='utf-8')
   with (root/'docs/asset_manifest.csv').open('w',newline='',encoding='utf-8') as h:
    w=csv.DictWriter(h,fieldnames=headers); w.writeheader(); w.writerow({'id':'x','local_path':'external/x.png','kind':'texture','title':'x','author':'u','source_url':'https://example.invalid/x','source_version':'1','license':'Unknown','license_proof':'','commercial_use':'NO','modification_allowed':'NO','attribution_required':'NO','share_alike_or_copyleft':'','imported_or_created_date':'2026-12-02','feature_id':'P0-F05','status':'APPROVED','notes':''})
   e=[]
   with patch.object(provenance_module,'ROOT',root): provenance_module.validate_provenance_worktree(e)
   self.assertTrue(any('PROV_LICENSE_UNKNOWN' in x for x in e)); self.assertTrue(any('PROV_PROOF_MISSING' in x for x in e)); self.assertTrue(any('PROV_LICENSE_RESTRICTED' in x for x in e))
 def test_spike_isolation(self):
  with tempfile.TemporaryDirectory() as tmp:
   root=Path(tmp); (root/'game').mkdir(); (root/'game/bad.gd').write_text('preload("res://spikes/x.gd")')
   e=[]
   with patch.object(status_module,'ROOT',root): status_module.validate_spike_isolation(e)
   self.assertTrue(any('disposable spike' in x for x in e))
 def test_commit_messages(self):
  features=set(v.FEATURE_DEPENDENCIES); self.assertTrue(cm.is_valid_message('feat(P2-F05): add validation',features,False)); self.assertFalse(cm.is_valid_message('update things',features,False))
 def test_malformed_json(self):
  e=[]; self.assertIsNone(v.parse_json_text('{bad','bad.json',e)); self.assertTrue(any('invalid JSON' in x for x in e))
if __name__=='__main__': unittest.main(verbosity=2)

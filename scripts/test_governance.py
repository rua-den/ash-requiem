import copy,csv,json,tempfile,unittest
from pathlib import Path
from unittest.mock import patch
import validate_project as v
import governance_status as status_module
import governance_provenance as provenance_module
import validate_commit_message as cm
class CoreGovernanceTests(unittest.TestCase):
 @classmethod
 def setUpClass(cls): cls.base=json.loads(v.STATUS_PATH.read_text(encoding='utf-8'))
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
 def test_execution_active_must_be_listed_lane(self):
  s=copy.deepcopy(self.base)
  s['features']['P0-F01']['status']='REVIEW'
  s['features']['P0-F02']={'status':'IN_PROGRESS','spec':'docs/features/P0-F02-clean-godot-bootstrap.md','gate_evidence':'docs/evidence/P0-F02/gate.json'}
  s['active_feature']='P0-F02'
  self.assertTrue(any('not listed in active_features' in x for x in self.validate(s)))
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

START={'approved_by':'repository owner','date':'2026-12-08','reference':'owner lane start note'}
def lane_gate(fid,owned,claims=(),start=START):
 lane={'owned_paths':list(owned),'hub_claims':list(claims)}
 if start is not None: lane['start']=start
 return json.dumps({'schema_version':1,'feature_id':fid,'lane':lane})
class LaneTests(unittest.TestCase):
 """ADR-0032 bounded parallel lanes."""
 def status(self,lanes,gates,statuses=None,**extra):
  s={'active_phase':'P3','active_features':list(lanes),'features':{}}
  for fid in lanes:
   s['features'][fid]={'status':(statuses or {}).get(fid,'READY'),'gate_evidence':f'docs/evidence/{fid}/gate.json'}
  for dep in ('P2-F02','P2-F04','P2-F06'): s['features'][dep]={'status':'PASS'}
  s['features']['P3-F01']={'status':'PASS','spec':'docs/features/P3-F01-light-ground-chain.md'}
  s.update(extra)
  files={f'docs/evidence/{fid}/gate.json':text for fid,text in gates.items()}
  files['docs/features/P3-F01-light-ground-chain.md']=('| `game/combat/light_chain/{light_opener,light_chain_animations}.tres` | x |\n'
                                                      '| `tests/scenarios/p3_f01_light_chain_lab.{gd,tscn}` | lab |\n')
  self.files=files
  return s,files.get
 def lanes(self,s,reader):
  e=[]; active=[f for f,x in s['features'].items() if x['status'] in status_module.EXECUTION_ACTIVE]
  status_module.validate_lanes(s,s['features'],active,e,reader); return e
 def three(self,**over):
  gates={'P3-F02':lane_gate('P3-F02',['game/combat/heavy/**'],['game/player/player.gd']),
         'P3-F03':lane_gate('P3-F03',['game/combat/dash/**']),
         'P3-F04':lane_gate('P3-F04',['game/player/dodge/**'],['game/player/player_motor.gd'])}
  gates.update(over)
  return self.status(['P3-F02','P3-F03','P3-F04'],gates)
 def test_three_disjoint_lanes_pass(self):
  self.assertEqual(self.lanes(*self.three()),[])
 def test_fourth_lane_rejected(self):
  s,r=self.three(); s['active_features'].append('P3-F05'); s['features']['P3-F05']={'status':'PLANNED'}
  self.assertTrue(any('at most 3 parallel lanes' in x for x in self.lanes(s,r)))
 def test_status_can_only_lower_cap(self):
  s,r=self.three(); s['max_parallel_lanes']=1
  self.assertTrue(any('at most 1 parallel lanes' in x for x in self.lanes(s,r)))
  s,r=self.three(); s['max_parallel_lanes']=9
  self.assertEqual(self.lanes(s,r),[])
 def test_later_phase_lane_rejected(self):
  s,r=self.status(['P3-F02','P4-F01'],{'P3-F02':lane_gate('P3-F02',['a/**']),'P4-F01':lane_gate('P4-F01',['b/**'])})
  self.assertTrue(any('P4-F01 does not belong to active_phase P3' in x for x in self.lanes(s,r)))
 def test_overlapping_owned_paths_rejected(self):
  s,r=self.three(**{'P3-F03':lane_gate('P3-F03',['game/combat/heavy/dash.gd'])})
  self.assertTrue(any('own overlapping paths' in x for x in self.lanes(s,r)))
 def test_double_hub_claim_rejected(self):
  s,r=self.three(**{'P3-F03':lane_gate('P3-F03',['game/combat/dash/**'],['game/player/player.gd'])})
  self.assertTrue(any('claimed by both' in x for x in self.lanes(s,r)))
 def test_hub_and_protected_paths_cannot_be_owned(self):
  s,r=self.three(**{'P3-F03':lane_gate('P3-F03',['game/player/player.gd','scripts/governance_status.py','docs/templates/**'])})
  e=self.lanes(s,r)
  self.assertTrue(any('may not own shared hub' in x for x in e))
  self.assertEqual(sum('may not own protected path' in x for x in e),2)
 def test_parallel_lane_requires_owner_start_and_lane(self):
  s,r=self.three(**{'P3-F03':lane_gate('P3-F03',['game/combat/dash/**'],start={'approved_by':'pending','date':'x','reference':'y'})})
  self.assertTrue(any('owner start record' in x for x in self.lanes(s,r)))
  s,r=self.three(**{'P3-F03':json.dumps({'schema_version':1,'feature_id':'P3-F03'})})
  self.assertTrue(any('requires a lane object' in x for x in self.lanes(s,r)))
 def test_legacy_scalar_and_both_keys(self):
  s={'active_phase':'P3','active_feature':'P3-F02','features':{'P3-F02':{'status':'BLOCKED'}}}
  self.assertEqual(self.lanes(s,lambda _:None),[])
  s['active_features']=['P3-F02']
  self.assertTrue(any('remove legacy active_feature' in x for x in self.lanes(s,lambda _:None)))
 def own(self,changed,s=None,r=None,grants=None):
  if s is None: s,r=self.three()
  e=[]; lane=status_module.validate_lane_ownership(s,changed,r,grants or {},e,'fixture'); return lane,e
 def test_change_inside_one_lane(self):
  self.assertEqual(self.own(['game/combat/heavy/heavy.tres','game/combat/heavy/heavy.gd.uid','game/player/player.gd',
                             'docs/evidence/P3-F02/test-report.md','docs/features/P3-F02-heavy-or-delayed-branch.md','docs/PROJECT_STATUS.json']),('P3-F02',[]))
 def test_change_spanning_lanes_or_outside_rejected(self):
  lane,e=self.own(['game/combat/heavy/heavy.tres','game/combat/dash/dash.tres']); self.assertIsNone(lane); self.assertTrue(any('spans lanes' in x for x in e))
  lane,e=self.own(['game/player/player_input.gd']); self.assertTrue(any('outside every active lane' in x for x in e))
  lane,e=self.own(['game/player/player_motor.gd','game/combat/heavy/x.gd']); self.assertTrue(e)
 def test_grant_binds_only_its_lane(self):
  grants={'P3-F03':{'docs/ARCHITECTURE.md'}}
  self.assertEqual(self.own(['docs/ARCHITECTURE.md','game/combat/dash/d.gd'],grants=grants),('P3-F03',[]))
  lane,e=self.own(['docs/ARCHITECTURE.md','game/combat/heavy/h.gd'],grants=grants); self.assertTrue(e)
 def test_planning_only_change_allowed(self):
  self.assertEqual(self.own(['docs/features/P3-F05-guard.md','docs/evidence/P3-F05/readiness-review.md','docs/PROJECT_STATUS.json']),(None,[]))
  lane,e=self.own(['docs/features/P4-F01-launcher.md']); self.assertTrue(e)
 def test_tier_l_patch(self):
  s,r=self.three()
  ok=['game/combat/light_chain/light_chain_animations.tres','tests/scenarios/p3_f01_light_chain_lab.tscn','docs/evidence/P3-F01/patches/2026-12-08-arc.md']
  self.assertEqual(self.own(ok,s,r),('P3-F01',[]))
  lane,e=self.own(ok+['game/combat/action_runner.gd'],s,r); self.assertTrue(e)
  lane,e=self.own(['game/combat/light_chain/light_opener.tres'],s,r); self.assertTrue(e)
  lane,e=self.own(['game/combat/light_chain/x.tres','docs/evidence/P3-F02/patches/p.md'],s,r); self.assertTrue(e)
 def test_tier_l_rejects_undeclared_lane_owned_and_scripted_paths(self):
  s,r=self.three(); rec='docs/evidence/P3-F01/patches/p.md'
  lane,e=self.own([rec,'game/enemies/hp.tres'],s,r); self.assertIsNone(lane); self.assertTrue(e)
  lane,e=self.own([rec,'game/combat/dash/dash.tscn'],s,r); self.assertIsNone(lane); self.assertTrue(e)
  lane,e=self.own([rec,'tests/scenarios/p3_f01_light_chain_lab.gd'],s,r); self.assertTrue(e)
  cur={'tests/scenarios/p3_f01_light_chain_lab.tscn':'[sub_resource type="GDScript" id=1]\nscript/source = "x"'}
  e=[]; lane=status_module.validate_lane_ownership(s,[rec,'tests/scenarios/p3_f01_light_chain_lab.tscn'],r,{},e,'fixture',None,cur.get)
  self.assertIsNone(lane); self.assertTrue(any('embeds script' in x for x in e))
  s2,r2=self.three(); s2['features']['P3-F01']['status']='REVIEW'
  lane,e=self.own([rec,'game/combat/light_chain/light_chain_animations.tres'],s2,r2); self.assertTrue(e)
 def test_owned_glob_cannot_cover_unclaimed_hub(self):
  s,r=self.three(**{'P3-F03':lane_gate('P3-F03',['game/player/**','tests/**'])})
  e=self.lanes(s,r)
  self.assertEqual(sum('may not own shared hub' in x for x in e),2)
  lane,e=self.own(['game/player/player_input.gd'],s,r); self.assertIsNone(lane); self.assertTrue(e)
  lane,e=self.own(['game/player/Player.gd'],s,r); self.assertNotEqual(lane,'P3-F04')
 def test_case_and_dot_paths(self):
  s,r=self.three(**{'P3-F03':lane_gate('P3-F03',['game/Combat/Heavy/**'])})
  self.assertTrue(any('overlapping' in x for x in self.lanes(s,r)))
  s,r=self.three(**{'P3-F03':lane_gate('P3-F03',['./**'])})
  self.assertTrue(any('exact file or dir/**' in x for x in self.lanes(s,r)))
 def test_parallel_lane_needs_dependencies_even_when_blocked(self):
  s,r=self.three(); s['features']['P2-F04']['status']='REVIEW'; s['features']['P3-F03']['status']='BLOCKED'
  self.assertTrue(any('parallel lane P3-F03 requires dependency P2-F04' in x for x in self.lanes(s,r)))
 def test_status_entry_and_cross_lane_doc_protection(self):
  s,r=self.three(); cur=copy.deepcopy(s); cur['features']['P3-F03']['status']='IN_PROGRESS'
  e=[]; status_module.validate_lane_ownership(s,['game/combat/heavy/a.gd','docs/PROJECT_STATUS.json'],r,{},e,'fixture',cur,r)
  self.assertTrue(any('only its own PROJECT_STATUS entry' in x for x in e))
  lane,e=self.own(['docs/evidence/P3-F03/gate.json','docs/evidence/P3-F02/gate.json'],s,r); self.assertTrue(e)
  self.assertEqual(self.own(['docs/decisions/ADR-0033-next.md'],s,r),(None,[]))
 def test_reserved_other_lane_spec_and_evidence_rejected(self):
  s,r=self.three()
  s['features']['P3-F02']['spec']='docs/features/P3-F02-heavy-or-delayed-branch.md'
  s['features']['P3-F03']['spec']='docs/features/P3-F03-dash.md'
  s['features']['P3-F04']['spec']='docs/features/P3-F04-guard.md'
  files=dict(self.files)
  files['docs/features/P3-F02-heavy-or-delayed-branch.md']='spec'
  files['docs/features/P3-F03-dash.md']='spec'
  files['docs/features/P3-F04-guard.md']='spec'
  e=[]; status_module.validate_lane_ownership(s,['game/combat/dash/a.gd','docs/evidence/P3-F02/readiness.md'],files.get,{},e,'fixture')
  self.assertTrue(e)
  e=[]; status_module.validate_lane_ownership(s,['docs/evidence/P3-F02/readiness.md'],files.get,{},e,'fixture')
  self.assertFalse(e)
 def test_active_lane_cannot_claim_inactive_feature_reservations(self):
  s,r=self.status(['P3-F02'],{'P3-F02':lane_gate('P3-F02',['game/combat/heavy/**','docs/evidence/P3-F05/**','docs/features/P3-F05-inactive.md'])})
  s['features']['P3-F05']={'status':'PLANNED','spec':'docs/features/P3-F05-inactive.md'}
  e=self.lanes(s,r)
  self.assertTrue(any('reserved path for P3-F05' in x for x in e),e)
  lane,errors=self.own(['game/combat/heavy/a.gd','docs/evidence/P3-F05/x.md'],s,r)
  self.assertTrue(errors)
 def test_shared_ledger_may_move_only_one_entry(self):
  s,r=self.three(); cur=copy.deepcopy(s)
  cur['features']['P3-F02']['status']='IN_PROGRESS'; cur['features']['P3-F03']['status']='IN_PROGRESS'
  e=[]; status_module.validate_lane_ownership(s,['docs/PROJECT_STATUS.json'],r,{},e,'fixture',cur,r)
  self.assertTrue(any('only one feature entry' in x for x in e))
  cur=copy.deepcopy(s); cur['features']['P3-F02']['status']='IN_PROGRESS'; e=[]
  status_module.validate_lane_ownership(s,['docs/PROJECT_STATUS.json'],r,{},e,'fixture',cur,r)
  self.assertFalse(any('only one feature entry' in x for x in e))
 def test_widening_lane_needs_new_owner_start(self):
  s,r=self.three(); widened=dict(self.files)
  widened['docs/evidence/P3-F02/gate.json']=lane_gate('P3-F02',['game/combat/heavy/**','game/ui/**'],['game/player/player.gd'])
  e=[]; status_module.validate_lane_ownership(s,['docs/evidence/P3-F02/gate.json'],r,{},e,'fixture',s,widened.get)
  self.assertTrue(any('without a new owner start record' in x for x in e))
  widened['docs/evidence/P3-F02/gate.json']=lane_gate('P3-F02',['game/combat/heavy/**','game/ui/**'],['game/player/player.gd'],
                                                       start={'approved_by':'repository owner','date':'2026-12-09','reference':'widen note'})
  e=[]; status_module.validate_lane_ownership(s,['docs/evidence/P3-F02/gate.json'],r,{},e,'fixture',s,widened.get)
  self.assertEqual(e,[])
 def test_single_legacy_lane_not_path_checked(self):
  s={'active_phase':'P3','active_feature':'P3-F02','features':{'P3-F02':{'status':'BLOCKED'}}}
  self.assertEqual(self.own(['game/anything.gd'],s,lambda _:None),(None,[]))
 def test_bold_decision_markup_accepted_from_adr_0032(self):
  text='- **Status:** ACCEPTED\n- **Decision:** ACCEPTED\n- Accepted by: repository owner'
  new='docs/decisions/ADR-0033-x.md'
  self.assertTrue(status_module.adr_text_is_accepted(text,new))
  self.assertFalse(status_module.adr_text_is_accepted(text.replace('repository owner','pending'),new))
  self.assertFalse(status_module.adr_text_is_accepted(text.replace('**Decision:** ACCEPTED','**Decision:** PENDING'),new))
  # No retroactive acceptance: ADR-0030 and path-less callers keep strict parsing.
  self.assertFalse(status_module.adr_text_is_accepted(text,'docs/decisions/ADR-0030-p3-f01-sword-arc-presentation.md'))
  self.assertFalse(status_module.adr_text_is_accepted(text))
  for status in ('- Status: ACCEPTED','- **Status:** ACCEPTED'):
   for decision in ('- Decision: ACCEPTED','- **Decision:** ACCEPTED'):
    self.assertTrue(status_module.adr_text_is_accepted(status+'\n'+decision+'\n- Accepted by: repository owner','docs/decisions/ADR-0035-x.md'))
  legacy='- Status: ACCEPTED\n- Decision: ACCEPTED\n- Accepted by: repository owner'
  self.assertFalse(status_module.adr_text_is_accepted(legacy,'docs/decisions/ADR-0030-p3-f01-sword-arc-presentation.md'))
if __name__=='__main__': unittest.main(verbosity=2)

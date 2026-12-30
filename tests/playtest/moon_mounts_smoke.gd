extends SmokeBase
## Weapon visual integration: the two weapon resources share no action data,
## wardrobe boots remain intact, replaced outer plates restore cleanly on a real switch.
const PLAYER := preload("res://game/player/player_combat.tscn")
func _run() -> void:
 IsolatedUserConfig.begin("moon_weapon_test")
 PlaytestSession.mode=PlaytestSession.Mode.PLAY
 PlaytestSession.intro_seen=true
 var p=PLAYER.instantiate();root.add_child(p)
 CharacterRegistry.apply_to(p, &"ronin", SkinRegistry.get_skin(&"ashcroft_plate"))
 p.set_loadout(WeaponRegistry.build_loadout([&"gauntlets",&"katana"]))
 input_target=p
 await _frames(16)
 var kit=p.find_child("AshArmorKit",true,false)
 _check(kit!=null,"original Ronin armor assembly")
 if kit==null:_finish("MOON_MOUNTS");return
 var main_fist=p.find_child("FistR",true,false)
 var off_fist=p.find_child("FistL",true,false)
 _check(main_fist!=null and off_fist!=null,"both MOON hands load")
 for id in ["FistL","FistR","ShinL","ShinR","FootL","FootR"]:
  var art:MeshInstance3D
  for m in p.find_children(id,"MeshInstance3D",true,false):
   if m.is_visible_in_tree() and String(m.get_parent().name) in ["FistModel","ShinShell","FootShell"]:art=m;break
  _check(art!=null and art.transform.is_equal_approx(Transform3D.IDENTITY),"original fitting transform: "+id)
  if art!=null:_check(art.mesh!=null and art.is_visible_in_tree(),"live mesh present: "+id)
 for d in ["l","r"]:
  _check(kit.get_node("boot_"+d+"/Mesh").is_visible_in_tree(),"stock boot present: "+d)
  _check(not kit.get_node("greave_"+d+"/Mesh").visible,"old outer plate hidden: "+d)
 _tap(KEY_TAB);await _frames(15)
 for d in ["l","r"]:
  _check(kit.get_node("boot_"+d+"/Mesh").is_visible_in_tree() and kit.get_node("greave_"+d+"/Mesh").is_visible_in_tree(),"Vesper switch restores stock outfit: "+d)
 _tap(KEY_TAB);await _frames(15)
 for d in ["l","r"]:_check(not kit.get_node("greave_"+d+"/Mesh").visible,"switch back to MOON: "+d)
 IsolatedUserConfig.end();_finish("MOON_MOUNTS")

extends SmokeBase
## Costume identity must not disclose the true slot. More tests play through the real footer/lamps and physical decisions.
const Vault:=preload("res://game/campaign/nocthar/art/vault_look.gd")
const Wardrobe:=preload("res://game/campaign/nocthar/art/nocthar_look.gd")
const RIG:=preload("res://game/enemy/models/baked/guard.scn")
class LampHall extends Node3D:
	var shutters:Array[MeshInstance3D]=[]
func _run()->void:
	var hall:=LampHall.new();root.add_child(hall)
	var source:=MeshInstance3D.new();source.mesh=BoxMesh.new();hall.add_child(source);hall.shutters.append(source)
	Vault.dress(hall);Vault.dress(hall)
	var room:=hall.get_node("VaultOfAsh");var lamp:OmniLight3D=room.get_meta("shutter_driven_lights")[0]
	for fraction:float in [0.0,0.5,1.0,0.0]:
		Vault.light(hall,fraction)
		_check(is_equal_approx(lamp.light_energy,fraction*1.13),"lamp follows the actual shutter (%s)" % fraction)
	_check(room.find_children("*","CollisionObject3D",true,false).is_empty(),"no dress-only walls or triggers")
	var previous:PackedInt32Array=[]
	for i:int in 3:
		var form:=Node3D.new();root.add_child(form)
		var rig:=RIG.instantiate() as Node3D;rig.name="Rig";rig.rotation.y=PI;form.add_child(rig)
		Wardrobe.dress(form);Wardrobe.dress(form)
		var visor:=form.find_child("DividedCourierVisor",true,false) as MeshInstance3D
		var knife:=form.find_child("CourierKnife",true,false) as MeshInstance3D
		var grip:=knife.get_parent() as BoneAttachment3D
		_check(visor!=null and grip.bone_name==&"hand_r" and form.find_children("CourierKnife","MeshInstance3D",true,false).size()==1,"one split visor and one native-hand knife on each form %s" % i)
		var stamp:=PackedInt32Array([form.find_children("*","MeshInstance3D",true,false).size(),visor.mesh.surface_get_array_len(0),knife.mesh.surface_get_array_len(0)])
		if i>0:_check(stamp==previous,"identical shape counts for true/false forms (no truth data in dress)")
		previous=stamp
	_finish("NOCTHAR_ART")

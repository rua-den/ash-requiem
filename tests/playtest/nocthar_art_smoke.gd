extends SmokeBase
## Costume identity must not disclose the true slot. More tests play through the real footer/lamps and physical decisions.
const Vault:=preload("res://game/campaign/nocthar/art/vault_look.gd")
const Wardrobe:=preload("res://game/campaign/nocthar/art/nocthar_look.gd")
const RIG:=preload("res://game/enemy/models/baked/guard.scn")
class LampHall extends Node3D:
	var shutters:Array[MeshInstance3D]=[]
	var optional_note:Node3D
func _run()->void:
	var hall:=LampHall.new();root.add_child(hall)
	var source:=MeshInstance3D.new();source.mesh=BoxMesh.new();hall.add_child(source);hall.shutters.append(source)
	var stand:=Node3D.new();stand.position=Vector3(5.2,0,-22.0);hall.add_child(stand);hall.optional_note=stand
	var placeholder:=MeshInstance3D.new();placeholder.mesh=BoxMesh.new();stand.add_child(placeholder)
	Vault.dress(hall);Vault.dress(hall)
	var room:=hall.get_node("VaultOfAsh");var lamp:OmniLight3D=room.get_meta("shutter_driven_lights")[0]
	var paving:=room.get_meta(&"paving") as ShaderMaterial
	for fraction:float in [0.0,0.5,1.0,0.0]:
		Vault.light(hall,fraction)
		_check(is_equal_approx(lamp.light_energy,fraction*Vault.LAMP_ENERGY),"lamp follows the actual shutter (%s)" % fraction)
		_check(is_equal_approx(paving.get_shader_parameter(&"shutter_gain"),fraction),"slate pools follow the actual shutter (%s)" % fraction)
	_check(room.get_meta(Vault.LAMPS).size()==1 and lamp.global_position.is_equal_approx(source.global_position+Vector3.UP*0.15),"one live pool mounted to the single teaching fixture")
	_check(stand.position==Vector3(5.2,0,-22.0) and not placeholder.visible,"archive lectern dresses the existing note anchor")
	var arcade := room.get_node("VaultArcade")
	_check(arcade.get_child_count()>0 and arcade.find_children("*","Light3D",true,false).is_empty(),"recesses render without adding another teaching light")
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

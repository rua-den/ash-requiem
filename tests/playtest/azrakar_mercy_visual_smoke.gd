extends SmokeBase
## Presentation contract, not a real playthrough. Only the original receiver is fed test contacts here.
const KEEPER:=preload("res://game/campaign/azrakar/boss/azrakar.tscn")
const FIGURES:=preload("res://game/campaign/azrakar/art/mercy_figures.gd")
const Pairs := preload("res://game/campaign/azrakar/boss/pairs.gd")
const Mercy := preload("res://game/campaign/azrakar/boss/mercy.gd")
const Plan := preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const GUARD:=preload("res://game/enemy/models/baked/guard.scn")
class BraceProbe extends Node3D:
	var motor := Node3D.new()

	func _ready() -> void:
		add_child(motor)

func _run()->void:
	var boss:=KEEPER.instantiate() as AshElite
	root.add_child(boss)
	var bar:=boss.get_node("PostureBar") as AshEnemyBar
	var full:=boss.receiver.health
	var deny:=boss.receiver.apply_damage({"damage":17.0,"style_event":EnemyStatus.BURN_STYLE})
	await _frames(2)
	_check(deny.is_empty() and boss.receiver.health==full and is_equal_approx(bar._hp_ratio,1.0),"immune contact cannot move the real HP or the readout")
	var hit:=boss.receiver.apply_damage({"damage":41.0})
	await _frames(3)
	_check(not hit.is_empty() and is_equal_approx(boss.receiver.health,full-41) and is_equal_approx(bar._hp_ratio,boss.receiver.health/full) and bar.visible,"a partial receipt draws the actual remaining health")
	boss.receiver.apply_damage({"damage":full})
	await _frames(4)
	_check(not bar.visible and not bar.is_shown() and not bar.is_processing() and boss.receiver.health==0,"submitted keeper has no live HP bar, including on a later frame")
	_check(boss.receiver.apply_damage({"damage":5.0}).is_empty() and not bar.visible and is_zero_approx(bar._hp_ratio),"refused post-surrender contact cannot resurrect the readout")
	var soldier:=GUARD.instantiate() as Node3D;root.add_child(soldier);FIGURES.soldier(soldier);FIGURES.soldier(soldier)
	var rig:=soldier.find_child("Skeleton3D",true,false) as Skeleton3D
	var motion:=soldier.find_child("AnimationPlayer",true,false) as AnimationPlayer
	_check(not rig.get_node("Body").visible and soldier.find_children("*","Skeleton3D",true,false).size()==1 and motion.has_animation("Kneel") and motion.has_animation("Walk"),"the baked armed outfit is hidden, original real motion rig preserved")
	var extent:=0.0;var n:=0
	for part:Node in rig.get_children():
		var mi:=part as MeshInstance3D
		if not mi or not mi.visible or not mi.skin or mi.mesh.get_aabb().size.x<1.0:continue
		n+=1
		for surface:int in mi.mesh.get_surface_count():
			var arrays:=mi.mesh.surface_get_arrays(surface)
			var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES];var amounts:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
			@warning_ignore("integer_division")
			var stride:=ids.size()/v.size()
			for vi:int in v.size():
				for k:int in stride:
					var b:=ids[vi*stride+k]
					var name1:=mi.skin.get_bind_name(b)
					if name1==&"":name1=rig.get_bone_name(mi.skin.get_bind_bone(b))
					if name1==&"hand_r" and amounts[vi*stride+k]>0.98:
						extent=maxf(extent,v[vi].distance_to(rig.get_bone_global_rest(rig.find_bone(&"hand_r")).origin))
	_check(n==1 and extent>0.05 and extent<0.18,"real unarmed rigid hand vertices end within palm length (%.3f m, not stock sword's 1.051 m)"%extent)
	_check_brace_cutaway()
	_finish("AZRAKAR_MERCY_VISUAL")

func _check_brace_cutaway() -> void:
	var hero := BraceProbe.new()
	root.add_child(hero)
	var field := Pairs.new()
	root.add_child(field)
	field.build(hero, 14)
	field.zone(Pairs.Kind.MERCY, Plan.SURRENDER_ORIGIN)
	var mercy := Mercy.new()
	root.add_child(mercy)
	mercy.setup(hero, field, null, 14)
	mercy.show()

	var correct := true
	var reset := true
	for side: int in [-1, 1]:
		mercy.side = side
		field.mercy_aim(side)
		mercy.braced.emit()
		for index: int in field.hands.size():
			var materials: Array = field.hands[index].model.get_meta(FIGURES.MAT_KEY)
			var material := materials[0] as ShaderMaterial
			correct = correct and bool(material.get_shader_parameter("shelter_view")) == (index == (4 if side < 0 else 5))
		if side < 0:
			mercy.escaped.emit()
		else:
			mercy.saved.emit()
		for hand in field.hands:
			var materials: Array = hand.model.get_meta(FIGURES.MAT_KEY)
			var material := materials[0] as ShaderMaterial
			reset = reset and not bool(material.get_shader_parameter("shelter_view"))
	_check(correct and reset, "brace cuts away only the selected palm and clears on escape or rescue")

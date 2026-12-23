extends SceneTree
## Kagari's two-part cape through real weapon moves (the Armory in-hand loop): what is DRAWN (the shader uniforms on
## the attachments) keeps the lower cape's top edge on the upper cape's hem, middle and both ends, every frame, so the
## edge moves exactly as the hem does; and the cape still sways.
##   godot --headless --path . --fixed-fps 60 --script res://tests/playtest/armor_cloth_smoke.gd

const FRAMES := 900 # one full loop of the moves
const MAX_GAP := 0.01
const MAX_END_GAP := 0.03

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

## [left end, right end] of a cloth mesh's pinned top edge or free hem.
func _ends(mesh: Mesh, hem: bool) -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3(INF, 0.0, 0.0), Vector3(-INF, 0.0, 0.0)]
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in vertices.size():
			if colors[i].g >= 0.97 if hem else colors[i].g <= 0.02:
				if vertices[i].x < out[0].x:
					out[0] = vertices[i]
				if vertices[i].x > out[1].x:
					out[1] = vertices[i]
	return out

func _uniform(entry: AshArmorCloth.Entry, name: StringName, fallback: Variant) -> Variant:
	var value: Variant = entry.instance.get_instance_shader_parameter(name)
	return fallback if value == null else value

func _weapon_case(demo: AshWeaponDemo, id: StringName) -> void:
	_check(demo.equip(WeaponRegistry.get_def(id)), "%s equips" % id)
	for i in 3:
		await process_frame
	var cloth := demo.find_child("Cloth", true, false) as AshArmorCloth
	var lower: AshArmorCloth.Entry = null
	if cloth != null:
		for entry in cloth.entries:
			if entry.seam_source != null:
				lower = entry
	_check(lower != null, "%s: Kagari wears a two-part cape" % id)
	if lower == null:
		return
	var upper := lower.seam_source
	var top_ends := _ends(lower.instance.mesh, false)
	var hem_ends := _ends(upper.instance.mesh, true)
	var gap := 0.0
	var end_gap := 0.0
	var excess := 0.0
	var peak_sway := 0.0
	var hem_travel := 0.0
	var has_last := false
	var last_top := Vector3.ZERO
	var last_hem := Vector3.ZERO
	# Sampled at the start of each frame: the state the previous frame was drawn with.
	for frame in FRAMES:
		await process_frame
		var upper_at := upper.attachment.global_transform
		var lower_at := lower.attachment.global_transform
		var shift: Vector3 = _uniform(lower, &"seam_shift", Vector3.ZERO)
		var twist: Vector3 = _uniform(lower, &"seam_twist", Vector3.ZERO)
		var axis: Vector4 = _uniform(lower, &"seam_axis", Vector4.ZERO)
		var upper_sway: Vector3 = _uniform(upper, &"sway", Vector3.ZERO)
		var hem := upper_at * (upper.hem_point + upper_sway)
		var top := lower_at * (lower.top_point + shift)
		gap = maxf(gap, top.distance_to(hem))
		for i in 2:
			var along := top_ends[i].dot(Vector3(axis.x, axis.y, axis.z)) + axis.w
			end_gap = maxf(end_gap, (upper_at * (hem_ends[i] + upper_sway)).distance_to(lower_at * (top_ends[i] + shift + twist * along)))
		if has_last:
			excess = maxf(excess, top.distance_to(last_top) - hem.distance_to(last_hem))
			hem_travel = maxf(hem_travel, hem.distance_to(last_hem))
		last_top = top
		last_hem = hem
		has_last = true
		peak_sway = maxf(peak_sway, upper_sway.length())
	print("%s: gap %.3f, end gap %.3f, top step over hem step %.3f, hem step %.3f, sway %.3f" % [id, gap, end_gap, excess, hem_travel, peak_sway])
	_check(gap <= MAX_GAP, "%s: the lower cape stays on the upper hem (gap %.3f)" % [id, gap])
	_check(end_gap <= MAX_END_GAP, "%s: both ends of the seam stay closed (gap %.3f)" % [id, end_gap])
	_check(excess <= MAX_GAP, "%s: the seam never moves further in a frame than the hem it hangs from (%.3f over)" % [id, excess])
	_check(hem_travel > 0.05 and peak_sway > 0.03, "%s: the cape still moves and sways" % id)

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var fighter := CharacterRegistry.get_def(&"kagari")
	var demo := AshWeaponDemo.new()
	root.add_child(demo)
	demo.build(fighter, SkinRegistry.get_skin(fighter.default_skin))
	for id in [&"twin_blades", &"katana"]:
		await _weapon_case(demo, id)
	print("armor_cloth_smoke: ", _checks, " checks, ", _failures.size(), " failures")
	quit(0 if _failures.is_empty() else 1)

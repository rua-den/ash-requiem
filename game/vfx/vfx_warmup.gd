class_name AshVfxWarmup
extends Node3D

# Renders every combat VFX/material variant once, hidden under the arena floor,
# so Godot compiles their shaders at load instead of mid-fight (first-kill hitch).

const GRUNT_SCENE := "res://game/enemy/grunt.tscn"
const HIDE_POS := Vector3(0.0, -3.0, 0.0)
const LIFETIME_FRAMES := 6

var _frames := 0

func _ready() -> void:
	position = HIDE_POS
	AshHitSpark.spawn(self, Vector3.ZERO, Vector3.FORWARD, Color(1.0, 0.9, 0.4), 20, 6.0)
	AshHitSpark.spawn(self, Vector3.ZERO, Vector3.FORWARD, Color(1.0, 0.6, 0.15), 36, 8.0)
	AshHitSpark.spawn(self, Vector3.ZERO, Vector3.ZERO, Color(1.0, 0.8, 0.3), 60, 9.0, 0.18)
	AshDamageNumber.spawn(self, Vector3.ZERO, 10.0, false)
	AshDamageNumber.spawn(self, Vector3.ZERO, 24.0, true)
	var telegraph := AshAttackTelegraph.new()
	add_child(telegraph)
	telegraph.visible = true
	telegraph.set_progress(0.5, false)
	_add_grunt_material_variants()

func _add_grunt_material_variants() -> void:
	if not ResourceLoader.exists(GRUNT_SCENE):
		return
	var scene := load(GRUNT_SCENE) as PackedScene
	var state := scene.get_state()
	var source: StandardMaterial3D = null
	for i in state.get_node_count():
		for p in state.get_node_property_count(i):
			if state.get_node_property_name(i, p) == "material_override" and state.get_node_property_value(i, p) is StandardMaterial3D:
				source = state.get_node_property_value(i, p)
				break
		if source != null:
			break
	if source == null:
		return
	# Opaque + emission (alive) and alpha + emission (death fade).
	for transparent in [false, true]:
		var mat := source.duplicate() as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 1.0
		if transparent:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.5
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		mesh.material_override = mat
		add_child(mesh)

func _process(_delta: float) -> void:
	_frames += 1
	if _frames >= LIFETIME_FRAMES:
		queue_free()

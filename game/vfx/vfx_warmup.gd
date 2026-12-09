class_name AshVfxWarmup
extends Node3D

# Builds and renders every combat VFX/material variant once, hidden under the arena floor, so
# nothing is created or compiled mid-fight (kill hitch). Spark and ash-burst nodes are pooled:
# this warmup fills the pools, renders each node once so its pipeline compiles, then hands the
# nodes back to the pools instead of freeing them.

const HIDE_POS := Vector3(0.0, -3.0, 0.0)
const LIFETIME_FRAMES := 6
# Particle counts used by combat code (grunt/elite hits, issen, armor).
const SPARK_AMOUNTS := [14, 18, 20, 36, 70]
const SPARKS_PER_AMOUNT := 4
const ASH_BURSTS := 4
const BODY_SHADER := preload("res://game/vfx/shaders/ash_body.gdshader")

var _frames := 0

func _ready() -> void:
	position = HIDE_POS
	for amount in SPARK_AMOUNTS:
		for i in SPARKS_PER_AMOUNT:
			AshHitSpark.spawn(self, Vector3.ZERO, Vector3.FORWARD, Color(1.0, 0.9, 0.4), amount, 6.0)
	for i in ASH_BURSTS:
		AshBurst.spawn(self, Vector3.ZERO)
	# Glyph atlas: every digit at both damage-number sizes.
	for big in [false, true]:
		var n := AshDamageNumber.spawn(self, Vector3.ZERO, 10.0, big)
		if n != null:
			n.text = "0123456789"
	var telegraph := AshAttackTelegraph.new()
	add_child(telegraph)
	telegraph.visible = true
	telegraph.set_progress(0.5, false)
	# Enemy body shader (alive + mid-dissolve share one pipeline) and bar shader.
	var mat := ShaderMaterial.new()
	mat.shader = BODY_SHADER
	mat.set_shader_parameter(&"dissolve", 0.4)
	var body := MeshInstance3D.new()
	body.mesh = BoxMesh.new()
	body.material_override = mat
	add_child(body)
	var bar := AshEnemyBar.new()
	add_child(bar)
	bar.configure(1.3, 0.2, true, true)

func _process(_delta: float) -> void:
	_frames += 1
	if _frames >= LIFETIME_FRAMES:
		AshHitSpark.reclaim_under(self)
		AshBurst.reclaim_under(self)
		queue_free()

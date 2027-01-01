class_name AshVfxWarmup
extends Node3D

# Builds and renders every combat VFX/material variant once, hidden under the arena floor, so
# nothing is created or compiled mid-fight (kill hitch). Spark and ash-burst nodes are pooled:
# this warmup fills the pools, renders each node once so its pipeline compiles, then hands the
# nodes back to the pools instead of freeing them.

const HIDE_POS := Vector3(0.0, -3.0, 0.0)
const LIFETIME_FRAMES := 8
# Particle counts used by combat code (grunt/elite hits, issen, armor, air landing 16, Perfect Guard 27, Morthis 40).
# amount -> pooled nodes. 24/30/34 = character kits, 27/34/51 = shatter (grunt and elite scale).
# Sized for the heaviest burst: a 4-window orbit on 5 grunts lands ~20 hits in 0.7 s while a spark lives 0.4 s.
const SPARK_POOL := {14: 6, 16: 5, 18: 10, 20: 12, 24: 3, 27: 3, 30: 3, 34: 5, 36: 10, 40: 6, 51: 3, 70: 6}
const STEAM_PUFFS := 4
const ASH_BURSTS := 4
const BODY_SHADER := preload("res://game/vfx/shaders/ash_body.gdshader")

## Engine default, captured once: a second warmup starting while the first still holds the cap must not save "1".
static var _default_max_steps := -1

var _frames := 0

func _ready() -> void:
	position = HIDE_POS
	# The scene load takes seconds, so the first frames would otherwise replay a burst of
	# physics ticks on top of the shader compiles. Drop that debt while the warmup runs.
	if _default_max_steps < 0:
		_default_max_steps = Engine.max_physics_steps_per_frame
	Engine.max_physics_steps_per_frame = 1
	for amount in SPARK_POOL:
		for i in int(SPARK_POOL[amount]):
			AshHitSpark.spawn(self, Vector3.ZERO, Vector3.FORWARD, Color(1.0, 0.9, 0.4), amount, 6.0)
	AshStatusFx.prewarm_steam(STEAM_PUFFS)
	for i in ASH_BURSTS:
		AshBurst.spawn(self, Vector3.ZERO)
	# Glyph atlas: every digit at both damage-number sizes.
	for tier in 3:
		var n := AshDamageNumber.spawn(self, Vector3.ZERO, 10.0, tier == 1, Color(0, 0, 0, 0), tier == 2)
		if n != null:
			n.text = "0123456789 WEAKRSIT"
			n.set_process(false)
			_make_invisible(n)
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
	_warm_labels()
	_warm_status_fx()
	_warm_weapon_assets()
	_warm_character_vfx()
	_warm_env_fx()
	_warm_combat_fx()

## Warm labels are drawn without depth test, so under the floor they would still show through it (the player saw
## "0123456789" and "STAGGER BREAK" at tutorial start). Near-zero alpha keeps the glyph atlas and pipeline warm and shows nothing.
static func _make_invisible(label: Label3D) -> void:
	label.modulate = Color(1.0, 1.0, 1.0, 0.003)
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.003)

## Warm the enemy status label glyphs and outlines.
func _warm_labels() -> void:
	for spec in [["STAGGER BREAK", 96, 24], ["ARMOR", 80, 20]]:
		var label := Label3D.new()
		label.text = spec[0]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.shaded = false
		label.double_sided = true
		label.font_size = spec[1]
		label.pixel_size = 0.012
		label.outline_size = spec[2]
		label.render_priority = 11
		_make_invisible(label)
		add_child(label)

## Burn flames/embers, frost shell shader, shards, mist: visible for a few frames so every pipeline compiles.
func _warm_status_fx() -> void:
	var fx := AshStatusFx.new()
	add_child(fx)
	fx.set_burning(true)
	fx.set_chilled(true)
	AshStatusFx.shatter_burst(self, Vector3.ZERO, 1.0) # renders one steam puff (pipeline) before it is pooled again

## Weapon rigs (glow/aura shaders, particles) and swing-trail materials for every weapon in the build.
func _warm_weapon_assets() -> void:
	var trail_mesh := ImmediateMesh.new()
	trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 4:
		trail_mesh.surface_set_color(Color(1, 1, 1, 0.5))
		trail_mesh.surface_add_vertex(Vector3(float(i), float(i % 2), 0.0))
	trail_mesh.surface_end()
	var trail_materials: Array = [SwordTrail._make_material()]
	for id in WeaponRegistry.available_ids():
		var def := WeaponRegistry.get_def(id)
		if def == null:
			continue
		for scene in [def.rig_scene, def.offhand_rig_scene]:
			if scene != null:
				var rig := (scene as PackedScene).instantiate()
				add_child(rig)
		if def.trail != null and def.trail.material != null:
			trail_materials.append(def.trail.material)
	for mat in trail_materials:
		var mi := MeshInstance3D.new()
		mi.mesh = trail_mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# Compile the selective shader against its own real strip and nondegenerate
	# world-space samples under the floor. A dummy generic strip cannot warm it.
	var ribbon := AshTrailRibbon.new()
	add_child(ribbon)
	ribbon.begin(0.21)
	ribbon.material.set_shader_parameter(&"path_mode", 1)
	ribbon.material.set_shader_parameter(&"width_m", 0.2)
	var start: Vector3 = global_position + Vector3.DOWN
	for i: int in range(4):
		var at: Vector3 = start + Vector3(0.24 * i, 0.0, 0.12 * i)
		ribbon.push(at, at, float(i) * 0.025)
	ribbon.draw(0.075, 0.0)

## Cinder Step burst, soul (idle and in-flight trail), crit reticle, ward seal and caster bolt (they free/expire on their
## own or with this node). World positions: all of them stay under the floor with this node.
func _warm_character_vfx() -> void:
	AshCinderBurst.spawn(self, global_position, global_position + Vector3(1.0, 0.0, 0.0))
	var idle := AshSoulPickup.new()
	add_child(idle)
	idle.present(1.0, 0.0, 0)
	var flying := AshSoulPickup.new()
	add_child(flying)
	flying.fly(global_position, global_position + Vector3(1.0, 0.0, 0.0), 0.5, 0.35)
	var dummy := Node3D.new()
	add_child(dummy)
	AshCritMark.spawn(self, dummy, 0.3)
	AshWardSeal.spawn(self, Vector3.ZERO, 3.2, 0.4)
	# The caster's bolt: orb and tail shaders. Physics off so it neither flies nor expires here.
	var bolt := AshCasterBolt.new()
	bolt.velocity = Vector3.RIGHT
	add_child(bolt)
	bolt.set_physics_process(false)

## Stone/floor shader (ember cracks + dust variant), the soft additive ember quad and the grade LUT.
func _warm_env_fx() -> void:
	for kind in ["floor", "ground"]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.material_override = AshArenaEnvironment.make_stone(kind)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var p := GPUParticles3D.new()
	p.amount = 4
	p.lifetime = 1.0
	p.process_material = ParticleProcessMaterial.new()
	p.draw_pass_1 = AshArenaEnvironment._flake_quad(0.09, true, Color(2.6, 1.0, 0.3))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	AshArenaEnvironment.grade_curve()

## Cuts, rings, cracks, crowns and every particle shape of AshCombatFx, drawn once under the floor.
func _warm_combat_fx() -> void:
	var pool := AshFxPool.new()
	add_child(pool)
	var at := global_position
	pool.stroke(at, 0.0, 1.0, 0.3, 1.0)
	pool.arc(at, Vector3.RIGHT, 1.0, 1.0)
	pool.ring(at, 1.0, 1.0)
	pool.crack(at, 1.0, 1.0)
	pool.crown(at, 1.0, 1.0, Color.WHITE)
	pool.lash(at, Vector3.RIGHT, 0.5, 1.0, 120.0, false, 1.0)
	var clock := MeshInstance3D.new()
	clock.mesh = PlaneMesh.new()
	var clock_material := ShaderMaterial.new()
	clock_material.shader = AshZoneFx.CLOCK
	clock.material_override = clock_material
	add_child(clock)
	for kind: StringName in AshFxPool.BURSTS:
		pool.burst(kind, at, Vector3.UP, 30.0, 1.0, Color.WHITE)

func _exit_tree() -> void:
	Engine.max_physics_steps_per_frame = _default_max_steps

func _process(_delta: float) -> void:
	_frames += 1
	if _frames >= LIFETIME_FRAMES:
		Engine.max_physics_steps_per_frame = _default_max_steps
		AshHitSpark.reclaim_under(self)
		AshBurst.reclaim_under(self)
		AshStatusFx.reclaim_under(self)
		queue_free()

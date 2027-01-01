class_name AshSkillFx
extends Node3D
## Presentation of the weapon skills, a child of the player: a cast flash and cue, a floor ring for area skills,
## a floor streak along thrusts, dashes and the hook, an impact ring where a close heavy blow lands and a gold
## ring while the riposte stance is up.
## It reads the runner and the skill state and never writes combat state.

const BURST_SECONDS := 0.4
const STREAK_MIN_M := 2.5
const STREAK_WIDTH_M := 0.5
const IMPACT_RADIUS_M := 1.1
const GOLD := Color(1.0, 0.82, 0.4)
## Exact Training-only action identities. Never replace a legacy skill's existing presentation.
const R2_ACTIONS := {
	&"katana_skill_epitaph_r2": &"katana_epitaph_cut",
	&"gauntlets_skill_anvil_gate_r2": &"gauntlets_anvil_gate",
	&"twin_blades_skill_cross_weave_r2": &"twin_blades_cross_weave",
	&"chain_whip_skill_reave_line_r2": &"chain_whip_reave_line",
	&"bow_skill_twin_rail_r2": &"bow_twin_rail",
}
const R2_CROSS := &"twin_blades_skill_cross_weave_r2"
const R2_RAIL := &"bow_skill_twin_rail_r2"
const R2_EMBER := Color(1.0, 0.38, 0.12)
const R2_RIME := Color(0.22, 0.78, 1.0)
const R2_PREVIEW_ALPHA := 0.30
const R2_ACTIVE_ALPHA := 0.90
const R2_CONTACT_SEGMENTS := 32
const R2_CONTOUR_BANDS: Array[float] = [0.74, 0.91, 1.0]
const R2_CONTOUR_ALPHA: Array[float] = [0.0, 1.0, 0.55]
## A short muzzle cue, not a prediction of projectile range or successful contact.
const R2_RAIL_LENGTH := 0.82

var _player: Node
var _reach: MeshInstance3D
var _ring: MeshInstance3D
var _streak: MeshInstance3D
var _light: OmniLight3D
var _burst_left := 0.0
var _burst_radius := 1.0
var _color := Color.WHITE
var _instance := 0
var _struck := false
var _r2_contacts: Array[MeshInstance3D] = []
var _r2_rails: Array[MeshInstance3D] = []
var _r2_seam: MeshInstance3D
var _r2_instance := -1
var _r2_action: CombatAction
var _r2_heading := Vector3.ZERO

func _ready() -> void:
	_player = get_parent()
	top_level = true
	_reach = _mesh(_torus(0.96, 1.0))
	_ring = _mesh(_torus(0.86, 1.0))
	var strip := BoxMesh.new()
	strip.size = Vector3(1.0, 0.02, 1.0)
	_streak = _mesh(strip)
	_light = OmniLight3D.new()
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)
	_player.connect("skill_used", _on_skill_used)
	_player.connect("damaged", _on_damaged)

func _torus(inner: float, outer: float) -> TorusMesh:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 48
	torus.ring_segments = 4
	return torus

func _mesh(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node

func _paint(node: MeshInstance3D, color: Color, alpha: float) -> void:
	(node.material_override as StandardMaterial3D).albedo_color = Color(color, alpha * minf(GameSettings.effects_scale(), 1.0))

func _motor() -> Node3D:
	return _player.get_node_or_null("Motor") as Node3D

func _on_skill_used(_index: int, skill: AshSkillDef) -> void:
	var motor := _motor()
	if motor == null or not motor.is_inside_tree():
		return
	_color = skill.fx_color
	_struck = false
	if skill.action != null and R2_ACTIONS.has(skill.action.action_id):
		# A Training sidegrade does not inherit the unrelated circular strike flash of the previous action.
		_burst_left = 0.0
		_ring.hide()
		_light.hide()
	AshHitSpark.spawn(_player.get_parent(), motor.global_position + Vector3.UP * 0.5, Vector3.UP, _color, 14, 6.0, 0.08)
	_cue(&"issen_draw")

func _on_damaged(result: Dictionary) -> void:
	var motor := _motor()
	if motor == null or not bool(result.get("riposte", false)):
		return
	_burst(1.6, GOLD)
	AshHitSpark.spawn(_player.get_parent(), motor.global_position + Vector3.UP * 0.4, motor.get("facing"), GOLD, 26, 9.0, 0.11)
	AshCombatCamera.request_shake(0.35)
	_cue(&"perfect_guard")

## `ahead` offsets the ring from the player.
func _burst(radius: float, color: Color, ahead := Vector3.ZERO) -> void:
	var motor := _motor()
	_burst_left = BURST_SECONDS
	_burst_radius = radius
	_color = color
	_ring.global_position = motor.global_position + ahead + Vector3(0.0, -0.78, 0.0)
	_light.light_color = color
	_light.global_position = motor.global_position + ahead + Vector3(0.0, 0.8, 0.0)

func _process(delta: float) -> void:
	_hide_r2()
	var motor := _motor()
	if motor == null:
		return
	var skills: Variant = _player.get("skills")
	var skill: AshSkillDef = skills.casting() if skills != null else null
	var feet := motor.global_position + Vector3(0.0, -0.82, 0.0)
	_reach.visible = false
	_streak.visible = false
	var alive: bool = not bool(_player.call("is_dead"))
	var prototype: bool = alive and AshR2TrainingSession.active_for_player(_player)
	if prototype and skills != null and skills.has_method("r2_seam_snapshot"):
		_show_r2_seam(skills.call("r2_seam_snapshot"))
	if skill != null and alive:
		var runner: ActionRunner = _player.get("action_runner")
		var action: CombatAction = runner.current_action
		var elapsed := float(runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
		if runner.instance_id != _instance:
			_instance = runner.instance_id
			_struck = false
		if R2_ACTIONS.has(action.action_id):
			# Fail closed: missing or stale presentation snapshots must never fall back to a false legacy ring.
			if prototype and skill.id == R2_ACTIONS[action.action_id] and skill.action.action_id == action.action_id:
				var def: WeaponDef = _player.call("active_weapon") as WeaponDef
				if def != null and AshR2TrainingSession.chosen_for(_player, def.id) == skill.id:
					_show_r2_cast(skills, action, runner, elapsed, feet, skill)
		else:
			var radius: float = skills.casting_radius() if action.action_id == skill.action.action_id else 0.0
			var active := elapsed >= action.startup_seconds
			if radius > 0.0:
				if not active:
					_reach.visible = true
					_reach.global_position = feet
					_reach.scale = Vector3(radius, 1.0, radius)
					_paint(_reach, skill.fx_color, 0.25 + 0.55 * elapsed / maxf(action.startup_seconds, 0.001))
				elif not _struck:
					_struck = true
					_burst(radius, skill.fx_color)
					AshCombatCamera.request_shake(0.45)
					for i in 8:
						var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
						AshHitSpark.spawn(_player.get_parent(), motor.global_position + out * radius * 0.7, out, skill.fx_color, 6, 7.0, 0.07)
			elif skills.parrying():
				_reach.visible = true
				_reach.global_position = feet
				_reach.scale = Vector3(1.0, 1.0, 1.0)
				_paint(_reach, GOLD, 0.9)
			elif _streak_length(action) >= STREAK_MIN_M:
				_show_streak(action, elapsed, motor, feet, skill)
			elif active and not _struck and not action.hit_windows.is_empty() and action.action_id == skill.action.action_id:
				_struck = true
				var ahead: Vector3 = motor.get("facing")
				_burst(IMPACT_RADIUS_M, skill.fx_color, ahead.normalized() * action.arc_max_distance * 0.75)
				AshCombatCamera.request_shake(0.3)
	if _burst_left > 0.0:
		_burst_left = maxf(_burst_left - delta, 0.0)
		var t := 1.0 - _burst_left / BURST_SECONDS
		var size := lerpf(0.4, _burst_radius, 1.0 - pow(1.0 - minf(t * 2.5, 1.0), 3.0))
		_ring.scale = Vector3(size, 1.0 + 2.0 * (1.0 - t), size)
		_paint(_ring, _color, 1.0 - t * t)
		_ring.visible = _burst_left > 0.0
		_light.visible = _burst_left > 0.0
		_light.light_energy = 4.0 * (1.0 - t)

## Hide before each draw update, so neutral, gaps, interrupted actions, mode changes and death
## cannot leave threat contours behind. These nodes are allocated lazily, only by real R2 casts.
func _hide_r2() -> void:
	for contact: MeshInstance3D in _r2_contacts:
		contact.hide()
	for rail: MeshInstance3D in _r2_rails:
		rail.hide()
	if _r2_seam != null:
		_r2_seam.hide()

func _show_r2_cast(skills: Variant, action: CombatAction, runner: ActionRunner, elapsed: float,
		feet: Vector3, skill: AshSkillDef) -> void:
	if action.action_id == R2_RAIL:
		_show_r2_rails(action, runner.instance_id, elapsed, skill.fx_color)
		return
	if not skills.has_method("r2_cast_facing"):
		return
	var heading: Vector3 = skills.call("r2_cast_facing")
	if not heading.is_finite() or heading.length_squared() < 0.000001:
		return
	var windows: int = action.hit_windows.size()
	if windows <= 0 or windows > 2:
		return
	var open: Array = ActionWindows.sample(action, elapsed).get("open_hit_window_indices", [])
	var preview: bool = elapsed < action.startup_seconds
	if not preview and open.is_empty():
		return
	if _r2_contacts.is_empty():
		for i: int in range(2):
			var cue := _mesh(ArrayMesh.new())
			cue.name = "R2Contact%d" % i
			var material := cue.material_override as StandardMaterial3D
			material.vertex_color_use_as_albedo = true
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			_r2_contacts.append(cue)
	if _r2_instance != runner.instance_id or _r2_action != action or not _r2_heading.is_equal_approx(heading):
		var hitbox := _player.get("melee_hitbox") as MeleeHitbox
		if hitbox == null:
			return
		_r2_instance = runner.instance_id
		_r2_action = action
		_r2_heading = heading
		for i: int in range(windows):
			_r2_contacts[i].mesh = _r2_contour(hitbox.sample_offsets(action, heading, i), hitbox.sample_radius(action, i))
	# The actual melee dispatch selects the first open hit window. Preview both distinct Cross cuts,
	# but never make a future or expired band bright at the same time.
	for i: int in range(windows):
		if (not preview and i != int(open[0])) or (preview and i > 0 and action.action_id != R2_CROSS):
			continue
		var node: MeshInstance3D = _r2_contacts[i]
		if node.mesh == null:
			continue
		var tint: Color = (R2_EMBER if i == 0 else R2_RIME) if action.action_id == R2_CROSS else skill.fx_color
		node.global_position = feet + Vector3.UP * (0.006 * i)
		_paint(node, tint, R2_PREVIEW_ALPHA if preview else R2_ACTIVE_ALPHA)
		node.show()

## Outline the union of the real sample circles, not a generic full ring/sector. Only exposed arcs
## become a softly tapered rim: crossing bands remain legible, and no vertex extends beyond a sample.
## Rebuilt per cast/heading, then two reusable meshes follow the motor without per-frame geometry allocation.
func _r2_contour(offsets: Array[Vector3], radius: float) -> ArrayMesh:
	if offsets.is_empty() or not is_finite(radius) or radius <= 0.0:
		return null
	var centers := PackedVector2Array()
	for offset: Vector3 in offsets:
		centers.append(Vector2(offset.x, offset.z))
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var radius_squared: float = radius * radius
	for i: int in range(centers.size()):
		var center: Vector2 = centers[i]
		for segment: int in range(R2_CONTACT_SEGMENTS):
			var angle0: float = TAU * float(segment) / R2_CONTACT_SEGMENTS
			var angle1: float = TAU * float(segment + 1) / R2_CONTACT_SEGMENTS
			var mid: Vector2 = center + Vector2.from_angle((angle0 + angle1) * 0.5) * radius
			var covered := false
			for j: int in range(centers.size()):
				var inside_other: bool = mid.distance_squared_to(centers[j]) < radius_squared - 0.00001
				var duplicate: bool = j < i and center.is_equal_approx(centers[j])
				if i != j and (inside_other or duplicate):
					covered = true
					break
			if covered:
				continue
			var base: int = vertices.size()
			for angle: float in [angle0, angle1]:
				for band: int in range(3):
					var p: Vector2 = center + Vector2.from_angle(angle) * radius * R2_CONTOUR_BANDS[band]
					vertices.append(Vector3(p.x, 0.0, p.y))
					colors.append(Color(1.0, 1.0, 1.0, R2_CONTOUR_ALPHA[band]))
			indices.append_array(PackedInt32Array([base, base + 3, base + 1, base + 1, base + 3, base + 4,
				base + 1, base + 4, base + 2, base + 2, base + 4, base + 5]))
	if indices.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## A validated positive hit alone creates this snapshot. The mark follows its actual target until
## that receipt disappears; its axis records the original cut, not a guaranteed next hit.
func _show_r2_seam(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	var at: Vector3 = snapshot.get("target_position", Vector3.INF)
	var axis: Vector3 = snapshot.get("axis", Vector3.ZERO)
	if not at.is_finite() or not axis.is_finite() or axis.length_squared() < 0.000001:
		return
	if _r2_seam == null:
		var mark := BoxMesh.new()
		mark.size = Vector3.ONE
		_r2_seam = _mesh(mark)
		_r2_seam.name = "R2EpitaphSeam"
	_r2_seam.global_transform = Transform3D(
		Basis.looking_at(axis.normalized(), Vector3.UP) * Basis.from_scale(Vector3(0.12, 0.025, 0.72)), at + Vector3.UP * 0.06)
	_paint(_r2_seam, GOLD, 0.85)
	_r2_seam.show()

func _show_r2_rails(action: CombatAction, instance: int, elapsed: float, color: Color) -> void:
	if elapsed >= action.startup_seconds + action.active_seconds:
		return
	# Read solely from the active bow rig, never infer lanes from a target, cursor, or generic bow aim.
	var weapons: Variant = _player.get("_weapons")
	if weapons == null:
		return
	var slot: int = int(_player.get("_active_slot"))
	if slot < 0 or slot >= weapons.slots.size() or weapons.slots[slot] == null:
		return
	var rig := weapons.slots[slot].get("rig") as BowRig
	if rig == null or rig.shooter == null or not rig.shooter.has_method("parallel_snapshot"):
		return
	var snapshot: Dictionary = rig.shooter.call("parallel_snapshot")
	if snapshot.is_empty() or int(snapshot.get("instance", -1)) != instance:
		return
	var direction: Vector3 = snapshot.get("rail_direction", Vector3.ZERO)
	if not direction.is_finite() or direction.length_squared() < 0.000001:
		return
	direction = direction.normalized()
	var released: bool = bool(snapshot.get("released", false))
	if _r2_rails.is_empty():
		var strip := BoxMesh.new()
		strip.size = Vector3.ONE
		for i: int in range(2):
			var rail := _mesh(strip)
			rail.name = "R2Rail%d" % i
			_r2_rails.append(rail)
	if not released:
		var planned: Array = snapshot.get("rail_origins", [])
		if planned.size() == 2 and elapsed < action.startup_seconds:
			for i: int in range(2):
				_rail_line(i, planned[i], direction, color, false)
		return
	# Actual spawn receipt: a rejected rail has no mesh and no substitute middle line.
	if StringName(snapshot.get("action", &"")) != action.action_id:
		return
	var spawned: Array = snapshot.get("rail_spawned", [])
	var indices: Array = snapshot.get("rail_indices", [])
	if spawned.size() != indices.size() or spawned.size() != int(snapshot.get("arrows", -1)):
		return
	for j: int in range(indices.size()):
		var index: int = int(indices[j])
		if index >= 0 and index < 2:
			_rail_line(index, spawned[j], direction, color, true)

func _rail_line(index: int, at: Vector3, direction: Vector3, color: Color, released: bool) -> void:
	if not at.is_finite():
		return
	var rail: MeshInstance3D = _r2_rails[index]
	var width: float = 0.072 if released else 0.038
	rail.global_transform = Transform3D(Basis.looking_at(direction, Vector3.UP) * Basis.from_scale(Vector3(width, width, R2_RAIL_LENGTH)),
		at + direction * R2_RAIL_LENGTH * 0.5)
	_paint(rail, color, R2_ACTIVE_ALPHA if released else R2_PREVIEW_ALPHA)
	rail.show()

## How far a thrust, dash or hook reaches along the facing; 0 for a move that has no line to show.
func _streak_length(action: CombatAction) -> float:
	if action.hit_windows.is_empty():
		return 0.0
	return maxf(action.movement_distance_m, action.arc_max_distance if action.arc_half_angle_degrees <= 30.0 else 0.0)

## A strip on the floor from the feet along the facing, as long as the move reaches.
func _show_streak(action: CombatAction, elapsed: float, motor: Node3D, feet: Vector3, skill: AshSkillDef) -> void:
	var length := _streak_length(action)
	if elapsed > action.startup_seconds + action.active_seconds + 0.1:
		return
	var facing: Vector3 = motor.get("facing")
	facing = Vector3(facing.x, 0.0, facing.z).normalized()
	var ramp := clampf(elapsed / maxf(action.startup_seconds, 0.001), 0.0, 1.0)
	_streak.visible = true
	_streak.global_transform = Transform3D(Basis.looking_at(facing, Vector3.UP) * Basis.from_scale(Vector3(STREAK_WIDTH_M, 1.0, length)), feet + facing * length * 0.5)
	_paint(_streak, skill.fx_color, 0.2 + 0.4 * ramp)

func _cue(sfx: StringName) -> void:
	var audio := get_node_or_null("/root/AudioDirector")
	if audio != null:
		audio.call("play", String(sfx))

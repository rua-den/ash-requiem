class_name AshSkillFx
extends Node3D
## Presentation only: gesture at the equipped weapon, then contact only on a confirmed hit.
## No cue reads hitbox samples or paints the reach of an attack onto the floor.

const GOLD := Color(1.0, 0.82, 0.4)
const R2_ACTIONS := {
	&"katana_skill_epitaph_r2": &"katana_epitaph_cut",
	&"gauntlets_skill_anvil_gate_r2": &"gauntlets_anvil_gate",
	&"twin_blades_skill_cross_weave_r2": &"twin_blades_cross_weave",
	&"chain_whip_skill_reave_line_r2": &"chain_whip_reave_line",
	&"bow_skill_twin_rail_r2": &"bow_twin_rail",
}
const R2_CROSS := &"twin_blades_skill_cross_weave_r2"
const R2_RAIL := &"bow_skill_twin_rail_r2"
const R2_PREVIEW_ALPHA := 0.30
const R2_ACTIVE_ALPHA := 0.90
const R2_RAIL_LENGTH := 0.82
## Internal confirmed-contact stroke, not an equipable weapon gesture.
const CONTACT_SHAPE := -1
const CONTACT_SECONDS := 0.16
const RELEASE_TAIL := 0.12

var _player: Node
var _hands: Array[MeshInstance3D] = []
var _contact: MeshInstance3D
var _contact_left: float = 0.0
var _contact_color: Color
var _r2_rails: Array[MeshInstance3D] = []
var _r2_seam: MeshInstance3D
var _shapes: Dictionary = {}

func _ready() -> void:
	_player = get_parent()
	top_level = true
	for i: int in 2:
		var hand: MeshInstance3D = _mesh(null)
		hand.name = "SkillHand%d" % i
		_hands.append(hand)
	_contact = _mesh(_gesture_shape(CONTACT_SHAPE))
	_contact.name = "SkillContact"
	_player.connect("skill_used", _on_skill_used)
	_player.connect("melee_hits_confirmed", _on_hits)
	_player.connect("damaged", _on_damaged)

func _mesh(shape: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node

func _paint(node: MeshInstance3D, color: Color, alpha: float) -> void:
	(node.material_override as StandardMaterial3D).albedo_color = Color(color, alpha * minf(GameSettings.effects_scale(), 1.0))

## Small tapered open ink strokes in weapon space. Shape and size are art dimensions, independent of combat reach.
func _gesture_shape(family: int) -> ArrayMesh:
	if _shapes.has(family):
		return _shapes[family] as ArrayMesh
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var bands: int = 3 if family == WeaponDef.SkillGesture.KNUCKLE_FACETS or family == CONTACT_SHAPE else 1
	for band: int in bands:
		var start: int = vertices.size()
		for j: int in 13:
			var t: float = float(j) / 12.0
			var wave: float = sin(t * PI)
			var half: float = 0.014 + wave * 0.070
			var p := Vector3(lerpf(-0.36, 0.62, t), 0.20 * wave + 0.22 * t, -0.55 * t)
			match family:
				WeaponDef.SkillGesture.KNUCKLE_FACETS: # Three facets wrapping over the knuckles, not a ground shock radius.
					p = Vector3(lerpf(-0.23, 0.25, t), 0.08 * band + 0.11 * wave, -0.20 * wave - 0.12 * t)
					half *= 0.43
				WeaponDef.SkillGesture.PAIRED_ARCS:
					p = Vector3(lerpf(-0.40, 0.48, t), 0.30 * wave + 0.16 * t, -0.47 * t)
				WeaponDef.SkillGesture.FLEXIBLE_ARC:
					p = Vector3(lerpf(-0.43, 0.63, t), 0.23 * sin(1.8 * PI * t), -0.65 * t)
				WeaponDef.SkillGesture.NOCK_GLINT: # Small nock glint; the rig owns all travelling arrows and their impact.
					p = Vector3(0.12 * sin(TAU * t), 0.14 * wave, -0.44 * t)
					half *= 0.56
				CONTACT_SHAPE:
					var a: float = -0.96 + 0.95 * band
					p = Vector3(sin(a) * 0.55 * t, cos(a) * 0.62 * t, 0.11 * sin(t * PI))
					half *= 0.48
			var width: Vector3 = Vector3(half, 0.05 * half, 0.0) if family == CONTACT_SHAPE else Vector3(0.0, half, 0.018 * wave)
			vertices.append(p - width)
			vertices.append(p + width)
			if j > 0:
				var k: int = start + j * 2
				indices.append_array(PackedInt32Array([k-2, k-1, k, k, k-1, k+1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_shapes[family] = mesh
	return mesh

func _on_skill_used(_index: int, _skill: AshSkillDef) -> void:
	_cue(&"issen_draw")

func _on_damaged(result: Dictionary) -> void:
	if bool(result.get("riposte", false)):
		# Verified guard, not a fabricated offensive impact while the stance is armed.
		var motor: Node3D = _player.get_node_or_null("Motor") as Node3D
		if motor != null:
			AshHitSpark.spawn(_player.get_parent(), motor.global_position + Vector3.UP * 0.4, motor.get("facing"), GOLD, 26, 9.0, 0.11)
		AshCombatCamera.request_shake(0.35)
		_cue(&"perfect_guard")

func _on_hits(action: CombatAction, events: Array[Dictionary]) -> void:
	if action == null or not action.tags.has(&"skill") or _player.call("is_dead"):
		return
	var skill: AshSkillDef = _player.skills.casting()
	if skill == null or (action.action_id != skill.action.action_id and (skill.follow_action == null or action.action_id != skill.follow_action.action_id)):
		return
	for event: Dictionary in events:
		var before: float = float(event.get("health_before", 0.0))
		var after: float = float(event.get("health_after", 0.0))
		var runner: ActionRunner = _player.action_runner
		if not is_finite(before) or not is_finite(after) or before <= after or int(event.get("attack_instance", -1)) != runner.instance_id:
			continue
		var target: Node3D = _player.call("_find_candidate", int(event.get("receiver_id", 0))) as Node3D
		if not is_instance_valid(target) or not target.is_inside_tree() or target.is_queued_for_deletion():
			continue
		_contact.global_transform = Transform3D(Basis.looking_at(_player.motor.facing, Vector3.UP), target.global_position + Vector3.UP * 0.95)
		_contact_left = CONTACT_SECONDS
		_contact_color = skill.fx_color
		_paint(_contact, _contact_color, 0.96)
		_contact.show()
		return # One reusable accent for a swept crowd; no scatter of speculative hits.

func _process(delta: float) -> void:
	for hand: MeshInstance3D in _hands:
		hand.hide()
	for rail: MeshInstance3D in _r2_rails:
		rail.hide()
	if _r2_seam != null:
		_r2_seam.hide()
	_contact_left = maxf(0.0, _contact_left - delta)
	if _player.call("is_dead"):
		_contact_left = 0.0
	_contact.visible = _contact_left > 0.0
	if _contact.visible:
		_paint(_contact, _contact_color, 0.96 * _contact_left / CONTACT_SECONDS)
	var skills: Variant = _player.get("skills")
	if skills == null or _player.call("is_dead"):
		return
	var prototype: bool = AshR2TrainingSession.active_for_player(_player)
	if prototype:
		_show_r2_seam(skills.r2_seam_snapshot())
	var skill: AshSkillDef = skills.casting()
	if skill == null:
		return
	var runner: ActionRunner = _player.action_runner
	var action: CombatAction = runner.current_action
	var def: WeaponDef = _player.call("active_weapon")
	if action == null or def == null:
		return
	var elapsed: float = float(runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
	if R2_ACTIONS.has(action.action_id):
		if not prototype or skill.id != R2_ACTIONS[action.action_id] or skill.action.action_id != action.action_id or AshR2TrainingSession.chosen_for(_player, def.id) != skill.id:
			return
		if action.action_id == R2_RAIL:
			_show_r2_rails(action, runner.instance_id, elapsed, skill.fx_color)
			return
	var slot: Dictionary = _player._weapons.slots[_player._active_slot]
	var rig: WeaponRig = slot.get("rig") as WeaponRig
	if not is_instance_valid(rig) or not rig.is_visible_in_tree():
		return
	var startup: bool = elapsed < action.startup_seconds
	var active_end: float = action.startup_seconds + action.active_seconds
	var recovery: bool = elapsed >= active_end
	var tail: float = 1.0 - clampf((elapsed - active_end) / RELEASE_TAIL, 0.0, 1.0)
	if recovery and tail <= 0.0:
		return
	var cross: bool = action.action_id == R2_CROSS
	var open: Array = ActionWindows.sample(action, elapsed).get("open_hit_window_indices", []) if cross else []
	if cross and not startup and not recovery and open.is_empty():
		return # Air between the two actual cuts.
	for i: int in (2 if def.skill_gesture == WeaponDef.SkillGesture.PAIRED_ARCS else 1):
		if cross and not startup and not recovery and int(open[0]) != i:
			continue
		var anchor: Node3D = rig
		if i != 0:
			anchor = rig.get_node_or_null(rig.trail_base_2) as Node3D if not rig.trail_base_2.is_empty() else null
			if not is_instance_valid(anchor):
				anchor = slot.get("offhand") as Node3D
		if not is_instance_valid(anchor):
			continue
		var hand: MeshInstance3D = _hands[i]
		var shape: ArrayMesh = _gesture_shape(def.skill_gesture)
		if hand.mesh != shape:
			hand.mesh = shape
		var windup: float = clampf(elapsed / maxf(action.startup_seconds, 0.001), 0.0, 1.0)
		var alpha: float = lerpf(0.28, 0.66, windup) if startup else 0.96 * tail
		var size: float = lerpf(0.55, 0.85, windup) if startup else 0.65 + 0.63 * tail
		var basis: Basis = Basis.looking_at(_player.motor.facing, Vector3.UP)
		var mirror: float = 1.0 if i == 0 else -1.0
		hand.global_transform = Transform3D(basis * Basis.from_scale(Vector3(size * mirror, size, size)), anchor.global_position + Vector3.UP * 0.08)
		var tint: Color = def.skill_gesture_tints[i] if i < def.skill_gesture_tints.size() else skill.fx_color
		_paint(hand, tint, alpha)
		hand.show()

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
		Basis.looking_at(axis.normalized(), Vector3.UP) * Basis.from_scale(Vector3(0.12, 0.025, 0.72)), at + Vector3.UP * 0.95)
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
	var rig := weapons.slots[slot].get("rig") as WeaponRig
	if rig == null:
		return
	var snapshot := rig.skill_projectile_snapshot()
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

func _cue(sfx: StringName) -> void:
	var audio := get_node_or_null("/root/AudioDirector")
	if audio != null:
		audio.call("play", String(sfx))

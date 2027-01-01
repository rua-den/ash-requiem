class_name AshGuardPresenter
extends Node
## Guard presentation. While the player guards, each weapon is brought into its own pose (AshGuardPoses:
## blade across the chest, crossed blades, raised fists, taut chain, bow held upright) on top of whatever the rig animates; the old blue frame is removed (no floor quad).
## A blocked hit throws a small spark, a perfect guard a gold spark plus an expanding ring.
## Reads player state and the `damaged` signal only; never writes combat state.

const BLEND_SPEED := 9.0
const RING_COLOR := Color(1.0, 0.85, 0.4)

## 0..1 how far the weapon has been raised into the block stance (test hook).
var stance := 0.0
var perfect_flashes := 0
var guard_sparks := 0
## Test hook: how many times _apply_pose did real work (it skips fully relaxed, un-guarding frames).
var pose_applications := 0

var _player: Node
var _motor: Node3D
var _sword: Node3D
var _shield: MeshInstance3D
var _hooked: Skeleton3D
var _off_hand: Node3D
var _off_saved := Transform3D.IDENTITY
var _off_written := Transform3D.IDENTITY
var _off_active := false
var _reach_rig: Node
var _reach_saved := {}
var _reach_written := {}
var _reach_active := false

func _ready() -> void:
	process_priority = 2001 # after the model mounts the weapon on the hand bone and the bow rig poses itself
	_player = owner if owner != null else get_parent()
	if _player == null:
		return
	_motor = _player.get_node_or_null("Motor") as Node3D
	_sword = _player.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	_shield = _player.get_node_or_null("Motor/GuardShield") as MeshInstance3D
	_soften_shield()
	if _player.has_signal("damaged"):
		_player.connect("damaged", _on_damaged)

## The old blue frame / floor wedge is gone: no floor quad while guarding (the pose, sparks and ring carry it).
func _soften_shield() -> void:
	if _shield == null:
		return
	_shield.mesh = null
	_shield.material_override = null
	_shield.visible = false

func _weapon_id() -> StringName:
	if not _player.has_method("active_weapon"):
		return WeaponRegistry.DEFAULT_ID
	var def: Variant = _player.call("active_weapon")
	return StringName(def.get("id")) if def != null else WeaponRegistry.DEFAULT_ID

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player) or _motor == null or _sword == null:
		return
	var guarding: bool = _player.has_method("is_guarding") and bool(_player.call("is_guarding"))
	guarding = guarding or (_player.has_method("is_parrying") and bool(_player.call("is_parrying")))
	stance = move_toward(stance, 1.0 if guarding else 0.0, delta * BLEND_SPEED)
	_hook_skeleton()
	_apply_pose()

## Rigged characters re-mount the weapon on the hand bone when the skeleton updates (after every _process),
## so the pose is applied again from that signal, connected after the model's own handler.
func _hook_skeleton() -> void:
	if _hooked != null and is_instance_valid(_hooked):
		return
	for node in _player.find_children("*", "SkeletalCharacterModel", true, false):
		var skeleton := (node as SkeletalCharacterModel).skeleton
		if skeleton != null:
			_hooked = skeleton
			skeleton.skeleton_updated.connect(_apply_pose)
			return

func _apply_pose() -> void:
	if _player == null or not is_instance_valid(_player) or _motor == null or _sword == null:
		return
	# Relaxed and nothing left to undo from the last guard frame: the pose result is "no change", so skip the lookup.
	if stance <= 0.0 and not _off_active and not _reach_active:
		return
	pose_applications += 1
	var pose := AshGuardPoses.for_weapon(_weapon_id())
	_apply_offhand(pose)
	_apply_reach(pose)
	if stance <= 0.0 or not _sword.is_inside_tree():
		return
	var w := smoothstep(0.0, 1.0, stance)
	var bow_root := _pose_root()
	if bow_root != null:
		var forward := -_motor.global_basis.z
		var right := _motor.global_basis.x
		var aim := (right * float(pose.main.x) + forward * float(pose.main.z)).normalized()
		var tb := Basis(aim, Vector3.UP, aim.cross(Vector3.UP).normalized())
		var t := bow_root.global_transform
		t.basis = t.basis.orthonormalized().slerp(tb, w)
		bow_root.global_transform = t
		return
	var d := AshGuardPoses.to_local(pose.main)
	var z := d.cross(Vector3.UP).normalized()
	var local := Basis(d, z.cross(d), z)
	var target := (_motor.global_basis * local).orthonormalized()
	var t := _sword.global_transform
	t.basis = t.basis.orthonormalized().slerp(target, w)
	_sword.global_transform = t

## The node a self-posing rig (bow) wants aimed by the guard pose, or null.
func _pose_root() -> Node3D:
	for child in _sword.get_children():
		if child is WeaponRig:
			var root := (child as WeaponRig).guard_pose_root()
			if root != null:
				return root
	return null

## Left hand (twin blade / offhand fist): rotates the hand's long axis toward the pose by the shortest arc.
## The animation rewrites the hand each frame; if it did not, the previous write is undone first.
func _apply_offhand(pose: Dictionary) -> void:
	if _off_active and is_instance_valid(_off_hand):
		# The skeletal mount follows the animated hand position every frame, so the
		# full transform no longer matches our previous guard write. Restore only the
		# authored basis and leave the current mounted origin untouched.
		var current := _off_hand.transform
		if current.basis.is_equal_approx(_off_written.basis):
			current.basis = _off_saved.basis
			_off_hand.transform = current
	_off_active = false
	if stance <= 0.0 or not pose.has("off"):
		return
	var mount := _player.get_node_or_null("Motor/OffhandMount")
	var hand: Node3D = null
	if mount != null:
		for node in mount.find_children("LHand", "Node3D", true, false):
			if (node as Node3D).is_inside_tree() and (node as Node3D).is_visible_in_tree():
				hand = node as Node3D
				break
	if hand == null:
		return
	_off_hand = hand
	_off_saved = hand.transform
	var gt := hand.global_transform
	var current := gt.basis.x.normalized()
	var wanted := (_motor.global_basis * AshGuardPoses.to_local(pose.off)).normalized()
	var blend := current.slerp(wanted, smoothstep(0.0, 1.0, stance))
	if current.cross(blend).length_squared() > 0.0000001:
		var rot := Basis(Quaternion(current, blend))
		gt.basis = rot * gt.basis
		hand.global_transform = gt
	_off_written = hand.transform
	_off_active = true

## Chain rigs: pull the chain in and straighten it so it reads as held taut across the body.
func _apply_reach(pose: Dictionary) -> void:
	if _reach_active and is_instance_valid(_reach_rig) and is_equal_approx(float(_reach_rig.get("reach")), float(_reach_written.get("reach", -1.0))):
		for key in _reach_saved:
			_reach_rig.set(key, _reach_saved[key])
	_reach_active = false
	if stance <= 0.0 or not pose.has("reach"):
		return
	for child in _sword.get_children():
		if child is WeaponRig and (child as WeaponRig).guard_reach_adjustable() and child.visible:
			_reach_rig = child
			_reach_saved = {}
			_reach_written = {}
			var w := smoothstep(0.0, 1.0, stance)
			for key in ["reach", "curl", "droop", "wave"]:
				var before := float(child.get(key))
				_reach_saved[key] = before
				_reach_written[key] = lerpf(before, float(pose.reach) if key == "reach" else 0.0, w)
				child.set(key, _reach_written[key])
			child.call("_solve") # the rig solved before this node ran; redo it with the guard values
			_reach_active = true
			return

func _on_damaged(result: Dictionary) -> void:
	var outcome := String(result.get("outcome", ""))
	if outcome != "guard" and outcome != "perfect_guard":
		return
	if _motor == null or not _motor.is_inside_tree():
		return
	var facing: Vector3 = _motor.get("facing") if _motor.get("facing") is Vector3 else -_motor.global_basis.z
	var pos := _motor.global_position + facing.normalized() * 0.75 + Vector3(0.1, 0.25, 0.0)
	var host := _motor.get_parent().get_parent() if _motor.get_parent() != null else null
	if host == null:
		return
	if outcome == "perfect_guard":
		perfect_flashes += 1
		AshHitSpark.spawn(host, pos, facing, RING_COLOR, 27, 9.0, 0.12)
		_ring_flash(host, pos, facing)
	else:
		guard_sparks += 1
		AshHitSpark.spawn(host, pos, facing, Color(0.8, 0.88, 1.0), 14, 5.0, 0.09)

func _ring_flash(host: Node, pos: Vector3, facing: Vector3) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.5
	torus.rings = 24
	torus.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = RING_COLOR
	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_position = pos
	mi.look_at(pos + facing, Vector3.UP)
	mi.rotate_object_local(Vector3.RIGHT, PI * 0.5) # torus lies flat; stand it up facing the attacker
	mi.scale = Vector3.ONE * 0.4
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.8, 0.22)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(mi.queue_free)

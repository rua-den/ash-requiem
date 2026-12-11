class_name AshGuardPresenter
extends Node
## Guard presentation. While the player guards, the held weapon is brought across the body (blade up and
## across the chest) on top of whatever the rig animates; the old blue box is only a faint floor wedge.
## A blocked hit throws a small spark, a perfect guard a gold spark plus an expanding ring.
## Reads player state and the `damaged` signal only; never writes combat state.

const BLOCK_DIR := Vector3(0.8, 0.55, -0.1) # blade direction in the motor's local space (right, up, forward)
const BLEND_SPEED := 9.0
const RING_COLOR := Color(1.0, 0.85, 0.4)
const WEDGE_COLOR := Color(0.85, 0.9, 1.0, 0.1)

## 0..1 how far the weapon has been raised into the block stance (test hook).
var stance := 0.0
var perfect_flashes := 0
var guard_sparks := 0

var _player: Node
var _motor: Node3D
var _sword: Node3D
var _shield: MeshInstance3D

func _ready() -> void:
	process_priority = 1001 # after SkeletalCharacterModel mounts the weapon on the hand bone
	_player = owner if owner != null else get_parent()
	if _player == null:
		return
	_motor = _player.get_node_or_null("Motor") as Node3D
	_sword = _player.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	_shield = _player.get_node_or_null("Motor/GuardShield") as MeshInstance3D
	_soften_shield()
	if _player.has_signal("damaged"):
		_player.connect("damaged", _on_damaged)

## The blue 1.2x1.4 frame becomes a faint ground wedge in front of the feet.
func _soften_shield() -> void:
	if _shield == null:
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.3, 0.8)
	_shield.mesh = plane
	_shield.position = Vector3(0.0, -0.86, -0.75)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = WEDGE_COLOR
	_shield.material_override = mat
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _uses_bow() -> bool:
	if not _player.has_method("active_weapon"):
		return false
	var def: Variant = _player.call("active_weapon")
	return def != null and StringName(def.get("id")) == &"bow"

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player) or _motor == null or _sword == null:
		return
	var guarding: bool = _player.has_method("is_guarding") and bool(_player.call("is_guarding")) and not _uses_bow()
	stance = move_toward(stance, 1.0 if guarding else 0.0, delta * BLEND_SPEED)
	if stance <= 0.0 or not _sword.is_inside_tree():
		return
	var d := BLOCK_DIR.normalized()
	var z := d.cross(Vector3.UP).normalized()
	var local := Basis(d, z.cross(d), z)
	var target := (_motor.global_basis * local).orthonormalized()
	var t := _sword.global_transform
	t.basis = t.basis.orthonormalized().slerp(target, smoothstep(0.0, 1.0, stance))
	_sword.global_transform = t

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
		AshHitSpark.spawn(host, pos, facing, RING_COLOR, 40, 9.0, 0.12)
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

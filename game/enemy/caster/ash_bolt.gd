class_name AshCasterBolt
extends Node3D
## Slow ash bolt fired by the Ash Caster. Flies straight (no homing), so a sidestep, dodge or jump beats it.
## Hits the player through receive_enemy_attack: guard blocks it, perfect guard also staggers the caster
## and arms the Issen deflect against it, dodge i-frames let it pass.

const HEIGHT := 1.1
const PLAYER_HEIGHT := 1.8

var velocity := Vector3.ZERO
var damage := 14.0
var hit_radius := 0.55
var life := 2.6
var arena_radius := 14.0
var last_result := ""
var _caster: Node3D
var _player: Node
var _caster_id := 0
var _campaign := false
var _spent := false ## passed through the player once (dodge i-frames); never hits twice
var _age := 0.0
var _mat: StandardMaterial3D
var _core: MeshInstance3D
var _halo: MeshInstance3D

static func spawn(parent: Node, caster: Node3D, player: Node, from: Vector3, dir: Vector3, tuning: AshCasterTuning, arena: float) -> AshCasterBolt:
	var b := AshCasterBolt.new()
	b.name = "AshBolt"
	b._caster = caster
	b._caster_id = int(caster.get("stable_id"))
	b._player = player
	b.damage = tuning.damage
	b.hit_radius = tuning.bolt_radius
	b.life = tuning.bolt_lifetime
	b.arena_radius = arena + 3.0 if arena > 0.0 else INF
	b._campaign = caster.has_meta(&"veyr_ground")
	if caster.has_meta(&"teaching_cover"):
		dir = (caster.get_meta(&"teaching_cover") as Vector3) - from
		caster.remove_meta(&"teaching_cover")
	dir.y = 0.0
	b.velocity = dir.normalized() * tuning.bolt_speed
	parent.add_child(b)
	b.global_position = Vector3(from.x, HEIGHT + float(caster.get_meta(&"veyr_ground", 0.0)), from.z)
	return b

func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(0.85, 0.7, 1.0)
	_core = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.2
	s.height = 0.4
	s.radial_segments = 12
	s.rings = 6
	_core.mesh = s
	_core.material_override = _mat
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.albedo_color = Color(0.6, 0.35, 1.0, 0.4)
	_halo = MeshInstance3D.new()
	var h := SphereMesh.new()
	h.radius = 0.36
	h.height = 0.72
	h.radial_segments = 12
	h.rings = 6
	_halo.mesh = h
	_halo.material_override = halo_mat
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)

func _player_motor() -> Node3D:
	if _player == null or not is_instance_valid(_player):
		return null
	var motor: Node = _player.get_node_or_null("Motor")
	if motor == null and "motor" in _player:
		motor = _player.get("motor")
	return motor as Node3D

## This projectile retains its original shooter life, not just a pool object reference.
func _live_caster() -> AshTargetCandidate:
	if not is_instance_valid(_player) or not is_instance_valid(_caster) or not _caster is AshTargetCandidate:
		return null
	var owner := _caster as AshTargetCandidate
	if owner.stable_id != _caster_id or owner.is_queued_for_deletion() or not owner.is_targetable():
		return null
	var receiver := owner.get_node_or_null("HitReceiver") as HitReceiver
	if receiver == null or receiver.receiver_id != _caster_id or not receiver.is_alive():
		return null
	if _player.has_method("is_current_deflect_owner") and not _player.call("is_current_deflect_owner", owner, _caster_id):
		return null
	return owner

func _physics_process(delta: float) -> void:
	_age += delta
	if _campaign:
		var ray := PhysicsRayQueryParameters3D.create(global_position, global_position + velocity * delta, 1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			last_result = "cover"
			queue_free()
			return
	global_position += velocity * delta
	var pulse := 1.0 + 0.2 * sin(_age * 18.0)
	if _halo != null:
		_halo.scale = Vector3.ONE * pulse
	life -= delta
	if life <= 0.0 or AshEnemyMotion.edge_distance(global_position) > arena_radius:
		queue_free()
		return
	var motor := _player_motor()
	if motor == null or _spent or _player == null or not _player.has_method("receive_enemy_attack"):
		return
	var off := motor.global_position - global_position
	var dy := global_position.y - motor.global_position.y
	if Vector2(off.x, off.z).length() > hit_radius or dy < -0.2 or dy > PLAYER_HEIGHT:
		return
	# Explicit null means the original owner is gone; this bolt can still hit or be guarded normally.
	var attack := {"damage": damage, "attacker_position": global_position, "attacker_id": _caster_id,
		"attacker": _live_caster(), "attack": "caster_bolt", "projectile": true}
	last_result = String(_player.receive_enemy_attack(attack))
	if last_result == "dodge" or last_result == "invulnerable" or last_result == "ignored":
		_spent = true # slips through i-frames
		return
	if last_result == "perfect_guard":
		var owner := _live_caster()
		if owner != null and owner.has_method("stagger"):
			owner.call("stagger", float(owner.get("tuning").perfect_guard_stagger))
	queue_free()

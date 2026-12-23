class_name AshCasterBolt
extends Node3D
## Slow ash bolt fired by the Ash Caster. Flies straight (no homing), so a sidestep, dodge or jump beats it.
## Hits the player through receive_enemy_attack: guard blocks it, perfect guard also staggers the caster
## and arms the Issen deflect against it, dodge i-frames let it pass.

const HEIGHT := 1.1
const PLAYER_HEIGHT := 1.8
# Presentation only.
const TRAIL_LENGTH := 1.5
const TRAIL_START := 0.6
const EMBERS := 14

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
var _trail: MeshInstance3D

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
	b.reset_physics_interpolation() # or the tail and embers would start from the world origin
	return b

## Violet burning orb, tail and shed embers. The orb quad reaches exactly hit_radius, so the look never
## claims a bigger danger than the hit test. Meshes and materials are shared by every bolt.
func _ready() -> void:
	var axis := velocity.normalized() if velocity.length_squared() > 0.0001 else Vector3.FORWARD
	_trail = AshCinderFxLib.instance(AshCinderFxLib.bolt_trail_mesh(), AshCinderFxLib.bolt_trail_material())
	_trail.set_instance_shader_parameter(&"axis", axis)
	_trail.set_instance_shader_parameter(&"length_m", TRAIL_START)
	add_child(_trail)
	var orb := AshCinderFxLib.instance(AshCinderFxLib.quad(Vector2.ONE), AshCinderFxLib.bolt_material())
	orb.scale = Vector3.ONE * hit_radius * 2.0
	orb.set_instance_shader_parameter(&"axis", axis)
	orb.set_instance_shader_parameter(&"seed", float(_caster_id % 17) * 0.7)
	orb.sorting_offset = 0.1 # over its own tail
	add_child(orb)
	_add_embers(axis)

func _add_embers(axis: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.mesh = AshCinderFxLib.ember_mesh(0.08)
	p.amount = maxi(roundi(float(EMBERS) * GameSettings.effects_scale()), 4)
	p.lifetime = 0.22
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	p.direction = -axis
	p.spread = 70.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0.0, 1.2, 0.0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	ramp.colors = PackedColorArray([Color(0.85, 0.6, 1.0, 0.9), Color(0.55, 0.2, 1.0, 0.7), Color(0.25, 0.03, 0.6, 0.0)])
	p.color_ramp = ramp
	add_child(p)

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
	if _trail != null:
		# Grows out of the muzzle instead of reaching back through the caster.
		_trail.set_instance_shader_parameter(&"length_m", minf(TRAIL_START + velocity.length() * _age, TRAIL_LENGTH))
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

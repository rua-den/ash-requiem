class_name AshR2ReaveMotion
extends RefCounted
## One bounded displacement attached to an actual ordinary actor hit reaction.
## The host, not this helper, applies each approved displacement through its
## existing _move_clamped. No velocity multiplication, teleport or damage.

const TUNING: AshR2ReaveTuning = preload("res://game/weapons/chain_whip/skills/r2_reave_tuning.tres")
const CAST_ID := &"chain_whip_skill_reave_line_r2"
const GRUNT_PATH := "res://game/enemy/grunt.gd"
const CASTER_PATH := "res://game/enemy/caster/caster.gd"
const BOSS_LIMITS_PATH := "res://game/weapons/framework/boss_limits.gd"
const WORLD_MASK := 1
const SOLID_MASK := WORLD_MASK | 2 | 16 # world, player motor, enemy hurtboxes
## Numerical margins for the real physics queries, not travel tuning.
const EPS := 0.005
const FLOOR_MARGIN := 0.06
const SUPPORT_RAY := 0.25

var _left := 0
var _receiver_id := -1
var _goal := Vector3.ZERO
var _expected := Vector3.ZERO
var _origin := Vector3.ZERO
var _max_distance := 0.0

## The exact ordinary actors only. A subclass (elite, puppet, boss, special)
## cannot inherit this movement just by sharing Grunt/Caster's reaction code.
static func eligible(host: Node3D, receiver: HitReceiver) -> bool:
	if not is_instance_valid(host) or not is_instance_valid(receiver) or not host.is_inside_tree() \
			or receiver.get_parent() != host or host.get_node_or_null("HitReceiver") != receiver \
			or not receiver.is_alive() or not bool(host.get("alive")):
		return false
	var script := host.get_script() as Script
	if script == null or script.resource_path not in [GRUNT_PATH, CASTER_PATH]:
		return false
	# The actor still belongs to the same live prototype player. A lawful
	# weapon switch is fine; a dead player or cleared/stale session is not.
	var player := host.get("_player") as Node
	if not is_instance_valid(player) or not player.is_inside_tree() or player.get_parent() != host.get_parent() 			or not AshR2TrainingSession.active_for_player(player) or not player.has_method("is_dead") or bool(player.call("is_dead")):
		return false
	var limits := load(BOSS_LIMITS_PATH) as GDScript
	if limits.boss_of(receiver) != null:
		return false
	var air: AshAirborneBody = host.get("air")
	if air == null or air.airborne or absf(air.height) > FLOOR_MARGIN or absf(host.global_position.y) > FLOOR_MARGIN:
		return false
	if String(host.call("get_state_label")) == "getup" or bool(host.call("_in_armor")):
		return false
	if script.resource_path == GRUNT_PATH and (float(host.get("_brace_left")) > 0.0 or float(host.get("_yank_time")) > 0.0):
		return false
	return true

static func _shape(host: Node3D) -> CollisionShape3D:
	var hurtbox := host.get_node_or_null("Hurtbox") as Hurtbox
	if hurtbox == null or not hurtbox.enabled or hurtbox.collision_layer == 0:
		return null
	var shape := hurtbox.get_node_or_null("CollisionShape3D") as CollisionShape3D
	# Both exact ordinary actors use authored spherical hurtboxes. Fail closed
	# if an author changes to an unsupported or disabled collider.
	if shape == null or shape.disabled or not shape.shape is SphereShape3D:
		return null
	return shape

static func radius_for(host: Node3D) -> float:
	var collider := _shape(host)
	if collider == null:
		return 0.0
	var scale_ := collider.global_transform.basis.get_scale().abs()
	return (collider.shape as SphereShape3D).radius * maxf(scale_.x, maxf(scale_.y, scale_.z))

## Check real player floor/obstacle physics from the hurtbox shape in the native
## flat arena. Recheck every step; the arena's direct movement alone does not
## collide against other actors or world obstacles.
static func path_clear(host: Node3D, displacement: Vector3) -> bool:
	if not is_instance_valid(host) or not host.is_inside_tree() or not displacement.is_finite() \
			or absf(displacement.y) > EPS or displacement.length() <= EPS:
		return false
	var collider := _shape(host)
	var radius := radius_for(host)
	var world := host.get_world_3d()
	if collider == null or radius <= EPS or world == null:
		return false
	var space := world.direct_space_state
	if space == null:
		return false
	var hurtbox := collider.get_parent() as Hurtbox
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	query.transform = collider.global_transform
	query.collision_mask = SOLID_MASK
	query.collide_with_bodies = true
	query.collide_with_areas = true
	query.exclude = [hurtbox.get_rid()]
	query.margin = EPS
	# cast_motion ignores initial overlap, so check it explicitly first.
	if not space.intersect_shape(query, 1).is_empty():
		return false
	query.motion = displacement
	var fractions := space.cast_motion(query)
	if fractions.size() != 2 or fractions[0] < 1.0 - EPS:
		return false
	query.motion = Vector3.ZERO
	var end := query.transform
	end.origin += displacement
	query.transform = end
	if not space.intersect_shape(query, 1).is_empty():
		return false
	# Sample beneath the full body footprint at the same or finer spacing
	# than a single travel tick. Missing floor or a height change rejects.
	var samples := maxi(1, ceili(displacement.length() / maxf(TUNING.max_distance_m / float(TUNING.motion_ticks), EPS)))
	for index: int in range(samples + 1):
		var travel := displacement * (float(index) / float(samples))
		var footprint := collider.global_transform
		footprint.origin += travel
		query.transform = footprint
		if not space.intersect_shape(query, 1).is_empty():
			return false
		var foot := host.global_position + travel
		for offset: Vector3 in [Vector3.ZERO, Vector3.RIGHT * radius, Vector3.LEFT * radius, Vector3.FORWARD * radius, Vector3.BACK * radius]:
			var at := foot + offset
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * SUPPORT_RAY, at - Vector3.UP * SUPPORT_RAY, WORLD_MASK)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or (hit.normal as Vector3).y < 0.7 or absf((hit.position as Vector3).y - foot.y) > FLOOR_MARGIN:
				return false
	return true

func start(host: Node3D, event: Dictionary, max_distance_m: float, ticks: int) -> bool:
	clear()
	var receiver := host.get_node_or_null("HitReceiver") as HitReceiver if is_instance_valid(host) else null
	if not eligible(host, receiver) or event.get("skill_cast") != String(CAST_ID) \
			or event.get("style_event") != &"chain_whip_skill_reave_line_hit" \
			or int(event.get("receiver_id", -1)) != receiver.receiver_id \
			or int(event.get("r2_reave_instance", -1)) <= 0 \
			or event.get("r2_reave_instance") != event.get("attack_instance") \
			or int(event.get("r2_reave_ticks", 0)) != ticks \
			or not (event.get("r2_reave_goal") is Vector3) \
			or float(event.get("health_after", 0.0)) <= 0.0 \
			or float(event.get("health_after", 0.0)) >= float(event.get("health_before", 0.0)) \
			or receiver.health >= float(event.get("health_before", 0.0)) \
			or ticks <= 0 or ticks > TUNING.motion_ticks or max_distance_m <= EPS or max_distance_m > TUNING.max_distance_m:
		return false
	var goal: Vector3 = event["r2_reave_goal"]
	var displacement := goal - host.global_position
	if displacement.length() > max_distance_m + EPS or not path_clear(host, displacement):
		return false
	_left = ticks
	_receiver_id = receiver.receiver_id
	_goal = goal
	_origin = host.global_position
	_expected = _origin
	_max_distance = max_distance_m
	return true

func step(host: Node3D) -> Vector3:
	if not active():
		return Vector3.ZERO
	var receiver := host.get_node_or_null("HitReceiver") as HitReceiver if is_instance_valid(host) else null
	if not eligible(host, receiver) or receiver.receiver_id != _receiver_id or String(host.call("get_state_label")) != "hitstun" \
			or host.global_position.distance_to(_expected) > EPS:
		clear()
		return Vector3.ZERO
	var displacement := (_goal - host.global_position) / float(_left)
	displacement.y = 0.0
	if (host.global_position + displacement).distance_to(_origin) > _max_distance + EPS or not path_clear(host, displacement):
		clear()
		return Vector3.ZERO
	_expected = host.global_position + displacement
	_left -= 1
	return displacement

func active() -> bool:
	return _left > 0

func clear() -> void:
	_left = 0
	_receiver_id = -1
	_goal = Vector3.ZERO
	_expected = Vector3.ZERO
	_origin = Vector3.ZERO
	_max_distance = 0.0

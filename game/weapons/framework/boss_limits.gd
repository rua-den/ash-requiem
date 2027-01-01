extends Resource
## What the player's weapon skills may do to a boss. Data in boss_limits.tres; boss code stays untouched.
##
## One skill cast takes at most `cast_phase_share` of the health the boss's current phase holds from full, however
## many hits it lands and with the posture-break bonus counted. Every damage route ends in HitReceiver.apply_damage,
## which asks here.

const DATA_PATH := "res://game/weapons/framework/boss_limits.tres"
## How far above a receiver its boss node may sit.
const OWNER_DEPTH := 3
## Hits of one attack instance further apart than this (physics frames) belong to different casts.
const CAST_SPAN_FRAMES := 120
const SPENT_META := &"boss_cast_spent"

## Scripts of the boss nodes; a script that extends one of them counts too.
@export var boss_scripts: PackedStringArray = []
## Below 0.75, so that two hits of which the first breaks posture still stay under a whole phase.
@export var cast_phase_share := 0.6

static var _shared: Resource

static func shared() -> Resource:
	if _shared == null:
		_shared = load(DATA_PATH)
	return _shared

## The boss that `receiver` belongs to, or null for an ordinary enemy.
static func boss_of(receiver: Node) -> Node:
	var listed: PackedStringArray = shared().boss_scripts
	var node := receiver.get_parent()
	for depth in OWNER_DEPTH:
		if node == null:
			return null
		var script := node.get_script() as Script
		while script != null:
			if listed.has(script.resource_path):
				return node
			script = script.get_base_script()
		node = node.get_parent()
	return null

## `damage` as this receiver may take it: unchanged unless a skill cast is hitting a boss.
static func cast_damage(receiver: Node, payload: Dictionary, damage: float) -> float:
	var cast := String(payload.get("skill_cast", ""))
	if cast.is_empty():
		return damage
	var boss := boss_of(receiver)
	if boss == null:
		return damage
	var instance := "%s:%d" % [cast, int(payload.get("attack_instance", 0))]
	var frame := Engine.get_physics_frames()
	var spent: Dictionary = receiver.get_meta(SPENT_META, {})
	if spent.get("instance", "") != instance or frame - int(spent.get("frame", 0)) > CAST_SPAN_FRAMES:
		spent = {"instance": instance, "frame": frame, "health": 0.0}
		receiver.set_meta(SPENT_META, spent)
	# A posture-broken elite takes the hit again on top, after this call.
	var bonus := AshElite.BREAK_DAMAGE_MULT if boss.has_method("is_broken") and bool(boss.call("is_broken")) else 1.0
	var left: float = maxf(phase_health(receiver, boss) * float(shared().cast_phase_share) - float(spent["health"]), 0.0)
	var allowed := minf(damage, left / bonus)
	spent["health"] = float(spent["health"]) + allowed * bonus
	return allowed

## The health the current phase holds from full. Malachar's bar is cut at the stone: the duel, then the ward.
static func phase_health(receiver: Node, boss: Node) -> float:
	var full := float(receiver.get("max_health"))
	if receiver.has_method("stone_health"):
		var stone := float(receiver.call("stone_health"))
		return stone if bool(boss.get("winged")) else full - stone
	return full

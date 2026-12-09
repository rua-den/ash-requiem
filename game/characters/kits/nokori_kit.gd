class_name NokoriKit
extends CharacterKit
## Nokori, ash wraith. Ability "Cinder Step": blink behind the nearest enemy and open a 2.5 s
## crit window on it (+80 % damage). Passive "Ember Reprieve": a kill within 1 s of starting a
## dodge refunds a dodge charge.

const BLINK_RANGE := 8.0
const BEHIND_M := 1.5
const ARENA_RADIUS := 11.0
const CRIT_SECONDS := 2.5
const CRIT_BONUS := 0.8
const REFUND_WINDOW := 1.0
const FRONT_BIAS_M := 2.0
const BLINK_INVULN_TICKS := 10

var mark_target: Node
var mark_left := 0.0
var refunds := 0
var crits := 0
var _mark_vfx: AshCritMark
var _clock := 0.0
var _last_dodge_start := -100.0
var _was_dodging := false

func _active_ratio() -> float:
	return clampf(mark_left / CRIT_SECONDS, 0.0, 1.0)

func _pick_target() -> Node3D:
	var m := motor()
	var facing: Vector3 = m.get("facing") if m.get("facing") is Vector3 else Vector3.FORWARD
	var best: Node3D = null
	var best_score := INF
	for e in live_enemies():
		var to := (e as Node3D).global_position - m.global_position
		to.y = 0.0
		var d := to.length()
		if d > BLINK_RANGE or d < 0.05:
			continue
		var score := d - (FRONT_BIAS_M if facing.dot(to / d) > 0.3 else 0.0)
		if score < best_score:
			best_score = score
			best = e as Node3D
	return best

func _activate() -> bool:
	var target := _pick_target()
	if target == null:
		return false
	var m := motor()
	var origin := m.global_position
	var through := target.global_position - origin
	through.y = 0.0
	through = through.normalized()
	var dest := target.global_position + through * BEHIND_M
	var flat := Vector2(dest.x, dest.z)
	if flat.length() > ARENA_RADIUS:
		flat = flat.normalized() * ARENA_RADIUS
	dest = Vector3(flat.x, origin.y, flat.y)
	# Drop whatever the sword arm was doing.
	var runner: Variant = player.get("action_runner")
	if runner != null:
		runner.reset("cinder_step", player.get("collector"))
	var hitbox: Variant = player.get("melee_hitbox")
	if hitbox != null:
		hitbox.reset()
	AshCinderBurst.spawn(fx_parent(), origin, dest)
	m.global_position = dest
	m.velocity = Vector3.ZERO
	m.set("facing", -through)
	# Brief blink invulnerability through the player's existing post-hit invuln counter.
	if "_invuln_left" in player:
		player.set("_invuln_left", maxi(int(player.get("_invuln_left")), BLINK_INVULN_TICKS))
	_set_mark(target)
	return true

func _set_mark(target: Node) -> void:
	if is_instance_valid(_mark_vfx):
		_mark_vfx.queue_free()
	mark_target = target
	mark_left = CRIT_SECONDS
	_mark_vfx = AshCritMark.spawn(fx_parent(), target as Node3D, CRIT_SECONDS)

func has_mark() -> bool:
	return mark_left > 0.0 and is_instance_valid(mark_target)

func _tick(delta: float) -> void:
	_clock += delta
	if mark_left > 0.0:
		mark_left = maxf(mark_left - delta, 0.0)
	var dodging := bool(player.call("is_dodging"))
	if dodging and not _was_dodging:
		_last_dodge_start = _clock
	_was_dodging = dodging

func _on_enemy_hit(enemy: Node, receiver: HitReceiver, event: Dictionary) -> void:
	if not has_mark() or enemy != mark_target:
		return
	var bonus := float(event.get("damage", 0.0)) * CRIT_BONUS
	if bonus <= 0.0:
		return
	receiver.health = maxf(receiver.health - bonus, 0.0)
	crits += 1
	var pos := (enemy as Node3D).global_position
	AshHitSpark.spawn(fx_parent(), pos + Vector3(0, 1.1, 0), Vector3.ZERO, Color(1.0, 0.18, 0.14), 34, 8.0, 0.1)
	AshDamageNumber.spawn(fx_parent(), pos + Vector3(0, 3.0, 0), bonus, true, Color(1.0, 0.25, 0.2))

func _on_enemy_killed(_enemy: Node) -> void:
	if _clock - _last_dodge_start <= REFUND_WINDOW and refund_dodge_charge():
		refunds += 1
		passive_triggered.emit("Ember Reprieve")
		var m := motor()
		AshHitSpark.spawn(fx_parent(), m.global_position, Vector3.ZERO, Color(1.0, 0.5, 0.15), 24, 4.0, 0.06)

## Frees the most recent dodge charge. Reaches into the player's dodge bookkeeping; a public
## `refund_dodge_charge()` on the player would replace this.
func refund_dodge_charge() -> bool:
	if player.has_method("refund_dodge_charge"):
		return bool(player.call("refund_dodge_charge"))
	if not ("_dodge_starts" in player):
		return false
	var starts: Variant = player.get("_dodge_starts")
	if not (starts is Array) or (starts as Array).is_empty():
		return false
	(starts as Array).pop_back()
	player.set("_dodge_lockout_until", 0)
	player.set("_dodge_ready_tick", 0)
	return true

func _exit_tree() -> void:
	if is_instance_valid(_mark_vfx):
		_mark_vfx.queue_free()

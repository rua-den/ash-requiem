class_name AshBurster
extends AshGrunt
## Fragile unarmed rusher: walks in fast, stops close, burns a fuse with its blast circle on the ground, bursts once and
## dies. One director token from the close-in until the burst or an interruption.
##
## The fuse (State.WINDUP) is interrupted like a grunt windup, through _end_attack: death, launch, stagger, grapple and
## any hit, except that in its last armor_seconds a non-lethal light hit no longer stops it (the whole fuse, on a
## body with first_attack_forced). A Perfect Guard snuffs the
## burst: the body staggers and survives, so the deflect Issen can follow. The burst only hurts the player.
##
## Its own burst sets the SELF_BURST meta before `died`, so the arena can end the wave and take the body back without
## paying a kill the player did not make. No randomness.

const Ring := preload("res://game/enemy/burster/burster_ring.gd")
const Keg := preload("res://game/enemy/burster/burster_keg.gd")
const SELF_BURST := &"self_burst"
const CHEST := 0.82

var _ring: Ring
var _keg: Keg
var _cue_played := false
## Seconds left of a spent body that a True Issen already in flight may still cut down.
var _spent_left := 0.0
## Set by whoever spawns this body to teach the attack: until one burst has left, a light hit damages but does not stop
## the windup. Heavy, launch, stagger, grapple and Issen still do. Off by default; reset_for_reuse() clears it.
var first_attack_forced := false

func _init() -> void:
	tuning = preload("res://game/enemy/burster/burster_tuning.tres")
	_windup_len = tuning.windup_seconds
	last_windup_seconds = tuning.windup_seconds

func _ready() -> void:
	_keg = Keg.new()
	_keg.build()
	get_node("Body").add_child(_keg)
	super._ready()
	_keg.setup(self, _look.mats)
	receiver.max_health = _t().max_health
	receiver.reset_health()
	_ring = Ring.new()
	_ring.name = "BlastRing"
	add_child(_ring)
	_ring.setup(_t().blast_radius)

func _t() -> AshBursterTuning:
	return tuning as AshBursterTuning

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	remove_meta(SELF_BURST)
	first_attack_forced = false
	_spent_left = 0.0
	_clear_fuse()
	_keg.reset()

## Every interruption (hit, stagger, launch, grapple, death, park) comes through here and frees the token.
func _end_attack() -> void:
	super._end_attack()
	_clear_fuse()

func _in_armor() -> bool:
	return (state == State.WINDUP and first_attack_forced) or super._in_armor()

func _clear_fuse() -> void:
	_cue_played = false
	if _ring != null:
		_ring.clear()

# ---- public contracts -------------------------------------------------------

## A threat only while the fuse burns and the burst would reach the player where they stand now.
func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "position": global_position}
	var target: Variant = _player_position()
	if state != State.WINDUP or target == null or not strike_contains(target as Vector3):
		return out
	out["threatening"] = true
	out["seconds_to_strike"] = _fuse_left()
	out["in_cue"] = _cue_lit()
	return out

## The blast: inside the drawn circle, at a near height, with nothing solid between.
func strike_contains(target_position: Vector3) -> bool:
	return _blast_reaches(target_position, _t().blast_radius)

func _blast_reaches(target: Vector3, radius: float) -> bool:
	return _flat_strike_offset(target).length() <= radius \
		and absf(target.y - global_position.y) <= _t().blast_height and _sight_clear(target)

func _sight_clear(target: Vector3) -> bool:
	var from := global_position + Vector3.UP * CHEST
	var to := Vector3(target.x, from.y, target.z)
	return from.is_equal_approx(to) or get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()

## Real seconds left on the fuse: chill slows the fuse, so it stretches them.
func _fuse_left() -> float:
	var scale := status.speed_scale() if status != null else 1.0
	return maxf(_windup_len - _timer, 0.0) / maxf(scale, 0.01)

func _cue_lit() -> bool:
	return _fuse_left() <= tuning.cue_seconds

# ---- brain ------------------------------------------------------------------

## Approach and the wait for a turn are the grunt's; only the close-in and what it starts differ.
func _locomotion(delta: float, dir: Vector3, dist: float) -> Vector3:
	if state != State.CLOSE:
		return super._locomotion(delta, dir, dist)
	_close_time += delta
	var target: Variant = _player_position()
	if dist <= _t().fuse_start_range and strike_contains(target as Vector3):
		_light_fuse()
		return Vector3.ZERO
	if _close_time > tuning.close_timeout:
		_end_attack()
		state = State.CIRCLE
		return Vector3.ZERO
	# Out of the burst's height: wait where it would light the fuse, never walk in underneath.
	if target != null and dist <= _t().fuse_start_range and absf((target as Vector3).y - global_position.y) > _t().blast_height:
		return Vector3.ZERO
	return dir * tuning.approach_speed

func _light_fuse() -> void:
	state = State.WINDUP
	_timer = 0.0
	_strike_idx = 1
	_windup_len = tuning.windup_seconds
	last_windup_seconds = _windup_len
	last_was_punish = false
	last_was_string = false
	attacks_started += 1
	_update_telegraph(0.0)
	attack_telegraphed.emit(self, _windup_len)

## The circle is a promise: nothing shoves the body while the fuse burns (or once it is gone).
func _separation() -> Vector3:
	if state == State.WINDUP or state == State.DEAD:
		return Vector3.ZERO
	return super._separation()

## The grunt's tick calls this when the fuse runs out (state is already ACTIVE).
func _strike(target: Variant, dist: float) -> void:
	last_attack_result = "miss"
	first_attack_forced = false
	_clear_fuse()
	_burst_effects()
	if target != null and _player.has_method("receive_enemy_attack"):
		var at := target as Vector3
		# A dodge that carries the player just out of the circle still counts as a dodged strike.
		if strike_contains(at) or (dist <= _t().blast_radius + tuning.dodge_through_slack \
				and _player_dodging_through() and _blast_reaches(at, _t().blast_radius + tuning.dodge_through_slack)):
			last_attack_result = String(_player.receive_enemy_attack({"damage": tuning.attack_damage, "attacker_position": global_position, "attacker_id": stable_id, "attack": "burster_burst"}))
	if state != State.ACTIVE:
		return
	if last_attack_result == "perfect_guard":
		stagger(tuning.perfect_guard_stagger)
		return
	if last_attack_result == "hit":
		attacks_landed += 1
	# A True Issen travels for longer than the last ticks of the fuse: a player already cutting keeps the kill.
	if last_attack_result == "invulnerable" and _player.has_method("get_state_label") and String(_player.get_state_label()) == "issen":
		_spent_left = _t().issen_grace_seconds
		_keg.vanish()
		return
	_burn_up()

func _burn_up() -> void:
	_spent_left = 0.0
	set_meta(SELF_BURST, true)
	_keg.vanish()
	_die()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _spent_left > 0.0 and state != State.DEAD:
		_spent_left -= delta
		if _spent_left <= 0.0:
			_burn_up()

# ---- presentation -----------------------------------------------------------

func _update_telegraph(progress: float) -> void:
	super._update_telegraph(progress)
	if _ring == null:
		return
	var cue := _cue_lit()
	_ring.show_fuse(progress, cue)
	if cue and not _cue_played:
		_cue_played = true
		_play("windup_cue", _t().cue_pitch)

func _apply_visuals() -> void:
	if state != State.WINDUP or _look.mats.is_empty():
		super._apply_visuals()
		return
	var p := clampf(_timer / _windup_len, 0.0, 1.0)
	var color := Ring.CUE_COLOR if _cue_lit() else Ring.FUSE_COLOR
	var energy := AshEnemyBodyPresenter.STRIKE_GLOW_ENERGY * (1.6 if _cue_lit() else 0.2 + p)
	_look.apply(color, 0.2 + 0.5 * p, color, energy, status, false, _in_armor())

func _burst_effects() -> void:
	var at := global_position + Vector3.UP * 0.9
	var parent := get_parent()
	AshHitSpark.spawn(parent, at, Vector3.UP, Color(1.0, 0.55, 0.1), 70, 12.0, 0.2)
	AshHitSpark.spawn(parent, at, Vector3.UP, Color(1.0, 0.9, 0.4), 36, 8.0, 0.14)
	_play("posture_break", _t().burst_pitch)

func _play(sfx: String, pitch: float) -> void:
	var audio := get_tree().root.get_node_or_null("AudioDirector")
	if audio != null:
		audio.call("play", sfx, {"pitch": pitch})

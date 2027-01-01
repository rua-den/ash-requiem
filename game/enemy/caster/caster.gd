class_name AshCaster
extends AshTargetCandidate
## Ash Caster: fragile ranged enemy. Keeps its distance (backs off when the player closes in), signals a shot, then launches a slow straight ash bolt. Uses its own cooldown; in the Campaign and the Combat Lab it also waits for an attack turn.
## Public API mirrors AshGrunt so the arena and enemy pool treat both the same.

signal died(caster)
signal attack_telegraphed(caster, windup_seconds)
signal hit_taken(caster, event: Dictionary)

const BAR_HEIGHT := 2.3
const PUNCH_SECONDS := AshEnemyBodyPresenter.PUNCH_SECONDS
const MUZZLE_HEIGHT := 1.1
## Lab casters keep this far inside the screen edge, so kiting cannot flip between stepping out and walking back.
const VIEW_MARGIN := 0.75
## Keep the hat and robe readable at release; the overhead strike mark and live bolt stay bright.
const MODEL_SCENE := preload("res://game/enemy/models/caster_model.tscn")

enum State { REPOSITION, WINDUP, ACTIVE, RECOVERY, HITSTUN, STAGGER, DEAD, AIRBORNE, GETUP }

@export var tuning: AshCasterTuning = preload("res://game/enemy/caster/caster_tuning.tres")

@onready var telegraph: Node3D = get_node_or_null("Telegraph") as Node3D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var receiver: HitReceiver = $HitReceiver

var state: State = State.REPOSITION
## Walk speed factor; the arena sets it from the Hastened Dead Vow (1.0 = authored speed).
var speed_mult := 1.0
var last_attack_result := ""
var attacks_started := 0
var attacks_landed := 0
## Lab casters hold their station outside hit reactions and use the normal ranged attack cycle.
var practice_stationary := false
var bolts_fired := 0
## Set by whoever spawns this body to teach the attack: until one bolt has left, a light hit damages but does not stop
## the windup. Heavy, launch, stagger, grapple and Issen still do. Off by default; reset_for_reuse() clears it.
var first_attack_forced := false
## True from leaving the screen until the caster is VIEW_MARGIN inside it again.
var _closing := false
var last_bolt: AshCasterBolt
var status: EnemyStatus
## Launch / juggle / get-up state (aerial combat).
var air := AshAirborneBody.new()
var _airborne := AshEnemyAirborne.new(air)
## Set by AshEnemyPool: called instead of queue_free() when the death dissolve finishes.
var recycler := Callable()
var _player: Node
var _director: AshGruntDirector
var _arena_radius := 12.0
var _timer := 0.0
var _cooldown := 0.0
var _knock_velocity := Vector3.ZERO
var _r2_reave_motion: AshR2ReaveMotion
var _death_time := 0.0
var _strafe_sign := 1.0
var _aim := Vector3(0, 0, -1)
var _body: Node3D
var model: AshEnemyModel
var _hurt_layer := 0
## Presentation half of the body: materials, tint/flash/punch timers, label, bar, dissolve.
var _look := AshEnemyBodyPresenter.new()
## Read-only views kept for tests that read these names off the enemy.
var _mats: Array:
	get:
		return _look.mats
var _all_mats: Array:
	get:
		return _look.all_mats

func setup(player: Node, director: AshGruntDirector, p_stable_id: int, arena_radius: float) -> void:
	_player = player
	_director = director
	stable_id = p_stable_id
	_arena_radius = arena_radius
	_strafe_sign = 1.0 if p_stable_id % 2 == 0 else -1.0
	if receiver != null:
		receiver.receiver_id = p_stable_id

func _ready() -> void:
	if receiver != null:
		receiver.team_id = 2
		receiver.max_health = tuning.max_health
		receiver.reset_health()
		AshDifficulty.scale_receiver(receiver)
		if receiver.receiver_id <= 0:
			receiver.receiver_id = stable_id
		receiver.enable_reactions()
	if hurtbox != null:
		_hurt_layer = hurtbox.collision_layer
	_cooldown = tuning.first_attack_delay
	_build_visuals()
	_collect_materials()
	status = EnemyStatus.attach(self)
	var bar := AshEnemyBar.new()
	bar.name = "HealthBar"
	bar.position = Vector3(0, BAR_HEIGHT, 0)
	add_child(bar)
	bar.configure(1.0, 0.2, false, false)
	_look.bar = bar
	var tele := AshAttackTelegraph.new()
	tele.name = "Telegraph"
	add_child(tele)
	telegraph = tele
	tele.visible = false
	_look.stagger_label = _look.make_label(self, "STAGGER", 96, 24, Color(0.35, 0.65, 1.0), Color(0.0, 0.05, 0.3), 2.8)

# ---------------------------------------------------------------- visuals

## The rigged skeleton mage (KayKit, enemy/models) stands under Body; its materials take the same hit-flash,
## telegraph tint and dissolve uniforms the primitive parts used.
func _build_visuals() -> void:
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_look.body = _body
	model = MODEL_SCENE.instantiate() as AshEnemyModel
	_body.add_child(model)

func _collect_materials() -> void:
	_look.collect_model_materials(model)

func _update_hp_bar() -> void:
	_look.update_health(receiver)

func _apply_visuals(_delta: float) -> void:
	if _look.mats.is_empty():
		return
	var tint := Color(1, 1, 1)
	var tint_w := 0.0
	var glow := Color(0, 0, 0)
	var energy := 0.0
	match state:
		State.STAGGER:
			tint = Color(0.3, 0.5, 1.0)
			tint_w = 1.0
			glow = Color(0.2, 0.5, 1.0)
			energy = 2.5
		State.HITSTUN:
			tint_w = AshEnemyBodyPresenter.HITSTUN_TINT
		State.AIRBORNE:
			tint = Color(0.7, 0.85, 1.0)
			tint_w = 0.45
			glow = Color(0.5, 0.75, 1.0)
			energy = AshEnemyBodyPresenter.airborne_glow(status)
		State.GETUP:
			tint = Color(0.8, 0.8, 0.85)
			tint_w = 0.3
	_look.apply(tint, tint_w, glow, energy, status, state == State.STAGGER)

# ---------------------------------------------------------------- public API (mirrors AshGrunt)

func is_dead() -> bool:
	return state == State.DEAD

func get_state_label() -> String:
	return String(State.keys()[state]).to_lower()

## Read-only snapshot for the model animator: {phase, attack, progress (windup 0..1), hits, getup_left}.
func presentation_info() -> Dictionary:
	var phase := "idle"
	var progress := 0.0
	match state:
		State.WINDUP:
			phase = "windup"
			progress = clampf(_timer / maxf(_windup_seconds(), 0.001), 0.0, 1.0)
		State.ACTIVE:
			phase = "active"
		State.RECOVERY:
			phase = "recovery"
		State.HITSTUN:
			phase = "hitstun"
		State.STAGGER:
			phase = "stagger"
		State.AIRBORNE:
			phase = "airborne"
		State.GETUP:
			phase = "getup"
		State.DEAD:
			phase = "dead"
	return {"phase": phase, "attack": "shoot", "progress": progress, "hits": receiver.hit_count if receiver != null else 0, "getup_left": air.getup_left}

## Threat snapshot for the player (perfect-guard / Issen timing). Only the windup threatens.
func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "ranged": true, "position": global_position}
	if state == State.WINDUP:
		var secs := maxf(_windup_seconds() - _timer, 0.0)
		out["threatening"] = true
		out["seconds_to_strike"] = secs
		out["in_cue"] = secs <= tuning.cue_seconds
	return out

## Issen (counter-slash) hit. kind "true" or "deflect"; payload {damage, posture}. Always interrupts.
func receive_issen(kind: String, payload: Dictionary) -> Dictionary:
	if receiver != null and receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
	if state == State.DEAD or receiver == null:
		return {"killed": false, "posture_broken": false}
	var ev := {"damage": float(payload.get("damage", 0.0)), "style_event": "issen_" + kind, "hitstun_seconds": 0.6, "knockback_speed_mps": tuning.heavy_knockback}
	if receiver.apply_damage(ev).is_empty():
		return {"killed": false, "posture_broken": false}
	receiver.drain_reactions(_on_hit)
	return {"killed": receiver.health <= 0.0, "posture_broken": false}

func stagger(seconds: float) -> void:
	if _r2_reave_motion != null:
		_r2_reave_motion.clear()
	if state == State.DEAD:
		return
	_end_attack()
	_look.flash = 0.0
	if air.airborne:
		# Knocked out of the air: the fall and the knockdown get-up are the stun. Only the air states move the body down.
		state = State.AIRBORNE
		air.force_fall()
		return
	state = State.STAGGER
	_timer = maxf(seconds, 0.0)

func get_status() -> Dictionary:
	return status.get_status() if status != null else {"burn_s": 0.0, "chill_s": 0.0, "slow": 0.0}

## Chain-whip grapple: casters are light, so the puller always drags them in (yank).
func grapple_response(puller: Node3D, event: Dictionary) -> StringName:
	if state == State.DEAD or puller == null:
		return &"none"
	var motor := puller.get_node_or_null("Motor") as Node3D
	var anchor: Vector3 = (motor if motor != null else puller).global_position
	var dir := global_position - anchor
	dir.y = 0.0
	var latched: Variant = event.get("latched_direction", null)
	if latched is Vector3 and (latched as Vector3).length_squared() > 0.0001:
		dir = latched
		dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = -global_transform.basis.z
	dir = dir.normalized()
	var pull_m := float(EnemyStatus.profile_for(event).get("grapple", {}).get("pull_m", 1.2))
	var goal := anchor + dir * pull_m
	goal.y = 0.0
	_end_attack()
	_knock_velocity = Vector3.ZERO
	global_position = Vector3(goal.x, air.height, goal.z)
	if air.airborne:
		# Pulled across the air: the air states alone bring the body down.
		_airborne.knock = Vector3.ZERO
		return &"yank"
	state = State.HITSTUN
	_timer = 0.45
	return &"yank"

# ---------------------------------------------------------------- simulation

func _player_position() -> Variant:
	if _player == null or not is_instance_valid(_player):
		return null
	var motor: Node = _player.get_node_or_null("Motor")
	if motor == null and "motor" in _player:
		motor = _player.get("motor")
	if motor == null or not (motor is Node3D):
		return null
	var foot := (motor as Node3D).global_position
	if has_meta(&"veyr_ground") and absf(foot.y - float(get_meta(&"veyr_ground"))) > 3.5:
		return null
	return foot

## Combat Lab rules (turns, on-screen shots). Campaign casters have their own (`veyr_ground`).
func _gated() -> bool:
	return not has_meta(&"veyr_ground") and _director != null and _director.ranged_view.is_valid()

func _visible_to_player() -> bool:
	return not _gated() or bool(_director.ranged_view.call(global_position + Vector3.UP * MUZZLE_HEIGHT))

func _end_attack() -> void:
	if _director != null:
		_director.release_token(self)
	if telegraph != null:
		telegraph.visible = false

func _physics_process(delta: float) -> void:
	if _r2_reave_motion != null and state != State.HITSTUN:
		_r2_reave_motion.clear()
	if state == State.DEAD:
		_tick_death(delta)
		return
	if receiver != null and receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
		if state == State.DEAD:
			return
	if receiver != null and receiver.is_feedback_held():
		_look.decay(delta)
		_apply_visuals(delta)
		return
	if status != null:
		delta *= status.speed_scale()
	_look.decay(delta)
	_cooldown = maxf(_cooldown - delta, 0.0)
	air.tick_timers(delta)
	if state == State.AIRBORNE or state == State.GETUP:
		_tick_air(delta)
		_apply_visuals(delta)
		return
	var target: Variant = _player_position()
	var player_dead: bool = _player != null and _player.has_method("is_dead") and _player.is_dead()
	var pos := global_position
	var dist := INF
	var dir := Vector3.ZERO
	if target != null:
		var to_player := Vector3((target as Vector3).x - pos.x, 0.0, (target as Vector3).z - pos.z)
		dist = to_player.length()
		if dist > 0.0001:
			dir = to_player / dist
	var live := target != null and not player_dead
	var move := Vector3.ZERO
	match state:
		State.REPOSITION:
			if live:
				var seen := _visible_to_player()
				if not practice_stationary:
					# Off screen it cannot shoot, so it walks back toward the player until it can.
					move = _station_move(seen, dir, dist, pos) * speed_mult * AshDifficulty.enemy_move_speed()
				_face(dir, delta)
				if seen and _cooldown <= 0.0 and dist <= tuning.attack_max_range:
					var takes_turns := has_meta(&"veyr_ground") or _gated()
					if not takes_turns or _director == null or _director.request_token(self):
						_begin_windup(dir)
		State.WINDUP:
			_timer += delta
			# Lab only: dashed off screen. Drop the shot and the turn, but never once the "about to fire" cue has lit.
			if _windup_seconds() - _timer > tuning.cue_seconds and not _visible_to_player():
				_end_attack()
				state = State.REPOSITION
				_timer = 0.0
			else:
				if live and _timer < _windup_seconds() * tuning.aim_lock_fraction:
					_aim = dir # tracks early, then locks so a sidestep beats it
				if has_meta(&"teaching_cover"):
					_aim = (get_meta(&"teaching_cover") as Vector3) - global_position
					_aim.y = 0.0
					_aim = _aim.normalized()
				_face(_aim, delta)
				if _timer >= _windup_seconds():
					state = State.ACTIVE
					_timer = 0.0
					if telegraph.has_method("set_strike"):
						telegraph.set_strike()
					_fire()
		State.ACTIVE:
			_timer += delta
			if _timer >= tuning.active_seconds:
				telegraph.visible = false
				state = State.RECOVERY
				_timer = 0.0
		State.RECOVERY:
			_timer += delta
			if _timer >= AshDifficulty.recovery(tuning.recovery_seconds):
				_end_attack()
				_cooldown = tuning.cooldown_seconds
				state = State.REPOSITION
		State.HITSTUN, State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				_cooldown = maxf(_cooldown, 0.8)
				state = State.REPOSITION
	if state == State.HITSTUN and _r2_reave_motion != null and _r2_reave_motion.active():
		_move_clamped(_r2_reave_motion.step(self)) # displacement, not velocity
		_apply_visuals(delta)
		return
	if _r2_reave_motion != null and state != State.HITSTUN:
		_r2_reave_motion.clear()
	if state == State.HITSTUN:
		move += _knock_velocity
		_knock_velocity = _knock_velocity.move_toward(Vector3.ZERO, 12.0 * delta)
	elif state == State.REPOSITION and not practice_stationary:
		move += _separation()
	_move_clamped(move * delta)
	_apply_visuals(delta)

## Station keeping. Off screen (Lab) it walks toward the player until it is a little inside the screen, and it does not
## take a step that would carry it out again.
func _station_move(seen: bool, dir: Vector3, dist: float, pos: Vector3) -> Vector3:
	if not _gated():
		return _locomotion(dir, dist, pos)
	var muzzle := pos + Vector3.UP * MUZZLE_HEIGHT
	if not seen:
		_closing = true
	elif _closing and bool(_director.ranged_view.call(muzzle - dir * VIEW_MARGIN)):
		_closing = false
	if _closing:
		return dir * tuning.approach_speed
	var move := _locomotion(dir, dist, pos)
	if not bool(_director.ranged_view.call(muzzle + move.normalized() * VIEW_MARGIN)):
		return Vector3.ZERO
	return move

## Kiting: back away when the player is inside flee_range, close in beyond preferred_max, otherwise drift sideways.
## Near the arena wall the retreat bends into a tangent so the caster slides along the wall instead of pinning.
func _locomotion(dir: Vector3, dist: float, pos: Vector3) -> Vector3:
	var tangent := Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
	if dist < tuning.flee_range:
		var away := -dir
		var edge := AshEnemyMotion.edge_distance(pos)
		if _arena_radius > 0.0 and edge > _arena_radius - 1.5:
			var out := AshEnemyMotion.edge_normal(pos)
			away -= out * maxf(away.dot(out), 0.0) # drop the part that pushes into the wall
			away += tangent * 0.8
		return away.normalized() * tuning.flee_speed
	if dist > tuning.preferred_max:
		return dir * tuning.approach_speed
	if dist < tuning.preferred_min:
		return (tangent * 0.6 - dir * 0.6).normalized() * tuning.strafe_speed
	return tangent * tuning.strafe_speed

## The shot's telegraph on this difficulty.
func _windup_seconds() -> float:
	return AshDifficulty.windup(tuning.windup_seconds)

func _begin_windup(dir: Vector3) -> void:
	state = State.WINDUP
	_timer = 0.0
	attacks_started += 1
	_aim = dir if dir.length_squared() > 0.0001 else -global_transform.basis.z
	attack_telegraphed.emit(self, _windup_seconds())

func _fire() -> void:
	first_attack_forced = false
	var front := -global_transform.basis.z
	front.y = 0.0
	front = front.normalized()
	var from := global_position + front * 0.6
	last_bolt = AshCasterBolt.spawn(get_parent(), self, _player, from, front, tuning, _arena_radius)
	# Transfer the same threat slot to the projectile before another enemy
	# can request it this physics tick. The field recounts living bolts next tick.
	if has_meta(&"veyr_ground") and _director != null:
		_director.release_token(self)
		_director.reserved_threats += 1
	elif _gated():
		_director.release_token(self)
		_director.track_bolt(last_bolt)
	bolts_fired += 1
	last_attack_result = "fired"

func _face(dir: Vector3, delta: float) -> void:
	AshEnemyMotion.face(self, dir, delta, tuning.turn_rate)

func _on_hit(event: Dictionary) -> void:
	var style := String(event.get("style_event", ""))
	if EnemyStatus.is_status_damage(style):
		_on_status_damage(event)
		return
	if _r2_reave_motion != null:
		_r2_reave_motion.clear() # a different combat hit interrupts old alignment
	var issen := style.begins_with("issen")
	var big := style.contains("heavy") or style.contains("dash_attack") or issen
	var matchup := AshResistances.settle(self, receiver, event, _player)
	if _in_armor() and style.contains("light") and not big:
		_on_armored_hit(event, matchup)
		return
	_end_attack()
	var impact: bool = AshEnemyBodyPresenter.emphasizes_hit(style, receiver.reaction_is_fatal())
	if not issen:
		_look.play_hit_flash(impact)
	var strong_fx: bool = big or impact
	var away := Vector3.ZERO
	var target: Variant = _player_position()
	if target != null:
		away = global_position - (target as Vector3)
		away.y = 0.0
	if away.length_squared() < 0.0001:
		away = global_transform.basis.z
	away = away.normalized()
	_look.punch = PUNCH_SECONDS
	_look.punch_amount = 0.45 if big else 0.28
	var fx_parent := get_parent()
	var hit_pos := global_position + Vector3(0, 1.1, 0)
	var dead := receiver.reaction_is_fatal()
	if not issen:
		AshHitTier.spawn_spark(fx_parent, hit_pos, away, Color(0.85, 0.6, 1.0) if strong_fx else Color(1.0, 0.9, 0.4), style, strong_fx, 20)
	AshDamageNumber.spawn(fx_parent, global_position + Vector3(0, 2.4, 0), float(event.get("damage", 0.0)) * matchup, strong_fx, AshResistances.cue_color(matchup, Color(1, 1, 1, 1) if issen else Color(0, 0, 0, 0)), false, AshResistances.cue_word(matchup))
	_update_hp_bar()
	hit_taken.emit(self, event)
	if dead:
		if issen:
			_look.clear_defeated_issen_cue()
		_die()
		return
	if status != null:
		status.on_hit(event)
	if _air_hit(event, away):
		return
	var stun := float(event.get("hitstun_seconds", 0.0))
	if stun <= 0.0:
		stun = tuning.default_hitstun
	var kb := float(event.get("knockback_speed_mps", 0.0))
	if kb <= 0.0:
		kb = tuning.default_knockback
	if big:
		kb = maxf(kb, tuning.heavy_knockback)
	_knock_velocity = away * kb
	if EnemyStatus.profile_for(event).has("grapple"):
		_knock_velocity = Vector3.ZERO
	if event.has("r2_reave_goal"):
		if _r2_reave_motion == null:
			_r2_reave_motion = AshR2ReaveMotion.new()
		var trial: AshR2ReaveTuning = AshR2ReaveMotion.TUNING
		if _r2_reave_motion.start(self, event, trial.max_distance_m, trial.motion_ticks):
			_knock_velocity = Vector3.ZERO
	state = State.HITSTUN
	_timer = stun

func _in_armor() -> bool:
	return state == State.WINDUP and first_attack_forced

func _on_armored_hit(event: Dictionary, matchup := 1.0) -> void:
	_look.armor_flash = 0.25
	_look.flash = 0.0
	AshHitSpark.spawn(get_parent(), global_position + Vector3(0, 1.1, 0), Vector3.UP, Color(0.75, 0.82, 0.95), 14, 5.0)
	AshDamageNumber.spawn(get_parent(), global_position + Vector3(0, 2.4, 0), float(event.get("damage", 0.0)) * matchup, false, AshResistances.cue_color(matchup, AshEnemyBodyPresenter.ARMOR_COLOR), false, AshResistances.cue_word(matchup))
	_update_hp_bar()
	hit_taken.emit(self, event)
	if receiver.reaction_is_fatal():
		_die()

# ---- aerial (launch / juggle / land / get-up) -------------------------------

func is_airborne() -> bool:
	return state == State.AIRBORNE

func air_height() -> float:
	return air.height

## Routes a hit through the juggle rules. True when the body is now (or stays) in the air.
func _air_hit(event: Dictionary, away: Vector3) -> bool:
	var was_airborne := air.airborne
	if not _airborne.apply_hit(event, away, state != State.DEAD):
		return false
	if not was_airborne:
		receiver.confirm_lift(event)
		_look.soften_lift_flash()
	_end_attack()
	state = State.AIRBORNE
	_timer = 0.0
	return true

func _tick_air(delta: float) -> void:
	if state == State.AIRBORNE:
		if _airborne.fly(self, delta, _move_clamped):
			state = State.GETUP
	elif air.getup_left <= 0.0:
		_cooldown = maxf(_cooldown, 0.8)
		state = State.REPOSITION
		_airborne.update_marker(self)
	else:
		_move_clamped(Vector3.ZERO)
		_airborne.update_marker(self)

func _on_status_damage(event: Dictionary) -> void:
	var style := String(event.get("style_event", ""))
	var shatter := style == EnemyStatus.SHATTER_STYLE
	AshDamageNumber.spawn(get_parent(), global_position + Vector3(0, 2.4, 0), float(event.get("damage", 0.0)), shatter, Color(0.7, 0.92, 1.0, 1) if shatter else Color(1.0, 0.5, 0.15, 1), shatter)
	_update_hp_bar()
	if receiver.reaction_is_fatal():
		_die()

func _die() -> void:
	if _r2_reave_motion != null:
		_r2_reave_motion.clear()
	state = State.DEAD
	alive = false
	_death_time = 0.0
	_end_attack()
	if status != null:
		status.clear()
	AshBurst.spawn(get_parent(), global_position)
	if _look.bar != null:
		_look.bar.set_dead()
	if _director != null:
		_director.unregister(self)
	AshEnemyLifecycle.disable_hurtbox_for_death(hurtbox)
	died.emit(self)

func _tick_death(delta: float) -> void:
	_death_time = AshEnemyMotion.tick_death(self, air, _airborne, _look, recycler, _death_time, tuning.death_seconds, false, delta)

## Returns a finished/parked caster to its freshly built state (enemy pool reuse).
func reset_for_reuse() -> void:
	if _r2_reave_motion != null:
		_r2_reave_motion.clear()
	practice_stationary = false
	state = State.REPOSITION
	alive = true
	last_attack_result = ""
	attacks_started = 0
	attacks_landed = 0
	bolts_fired = 0
	first_attack_forced = false
	_closing = false
	_timer = 0.0
	_cooldown = tuning.first_attack_delay
	_knock_velocity = Vector3.ZERO
	air.reset()
	_airborne.knock = Vector3.ZERO
	_airborne.update_marker(self)
	_death_time = 0.0
	AshEnemyLifecycle.reset_shared(self, receiver, hurtbox, _hurt_layer, telegraph)
	_look.reset()
	if model != null:
		model.reset_pose()
	if status != null:
		status.reset()

## Hides and disables a dormant pooled enemy (no processing, no rendering, no hits).
func park() -> void:
	if _r2_reave_motion != null:
		_r2_reave_motion.clear()
	# A living caster handed back to the pool (despawn, fall removal) must not keep its attack turn.
	if is_instance_valid(_director):
		_director.unregister(self)
	state = State.DEAD
	alive = false
	AshEnemyLifecycle.park(self, hurtbox)

## Wakes a parked enemy at pos (call after reset_for_reuse).
func unpark(pos: Vector3) -> void:
	AshEnemyLifecycle.unpark(self, pos)

func _separation() -> Vector3:
	var push := Vector3.ZERO
	var parent := get_parent()
	if parent == null:
		return push
	for sibling in parent.get_children():
		if sibling == self or not (sibling is AshTargetCandidate) or not (sibling as AshTargetCandidate).alive:
			continue
		var off := global_position - (sibling as Node3D).global_position
		off.y = 0.0
		var d := off.length()
		if d < tuning.separation_radius:
			if d < 0.0001:
				off = Vector3(1.0 if stable_id < (sibling as AshTargetCandidate).stable_id else -1.0, 0.0, 0.0)
				d = 1.0
			push += off / d * (tuning.separation_radius - d) * 3.0
	return push

func _move_clamped(step: Vector3) -> void:
	AshEnemyMotion.move_clamped(self, step, air.height, _arena_radius)

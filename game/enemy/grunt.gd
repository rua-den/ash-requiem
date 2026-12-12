class_name AshGrunt
extends AshTargetCandidate

signal died(grunt)
signal attack_telegraphed(grunt, windup_seconds)
signal hit_taken(grunt, event: Dictionary)

const APPROACH_SPEED := 2.6
const CIRCLE_SPEED := 1.6
const ENGAGE_RANGE := 3.0
const CIRCLE_RANGE := 2.6
const ATTACK_START_RANGE := 1.6
const CLOSE_RANGE := 1.4
const ATTACK_RANGE := 1.8
const DODGE_THROUGH_SLACK := 1.5 # extra reach for registering a dodged strike
const ATTACK_CONE_DOT := 0.342 # cos(70 deg)
const WINDUP_SECONDS := 0.7
const CUE_SECONDS := 0.2 # final "about to hit" window (perfect-guard cue)
const ACTIVE_SECONDS := 0.1
const RECOVERY_SECONDS := 0.6
const ATTACK_DAMAGE := 20.0
const ARMOR_SECONDS := 0.25 # final windup window: light hits do not interrupt
const STRING_LINK_SECONDS := 0.15
const STRING_WINDUP_SECONDS := 0.35
const PUNISH_WINDUP_SECONDS := 0.5
const PUNISH_RANGE := 2.5
const ARMOR_COLOR := Color(0.62, 0.66, 0.72)
const PERFECT_GUARD_STAGGER := 1.2
const DEFAULT_HITSTUN := 0.35
const DEFAULT_KNOCKBACK := 3.0
const HEAVY_KNOCKBACK := 5.0
const DASH_KNOCKBACK := 5.5
const HIT_FLASH_SECONDS := 0.08
const PUNCH_SECONDS := 0.14
const SEPARATION_RADIUS := 1.2
const DEATH_SECONDS := 0.8
const BODY_SHADER := preload("res://game/vfx/shaders/ash_body.gdshader")
const BAR_HEIGHT := 2.2
const CLOSE_TIMEOUT := 3.0
const TURN_RATE := 10.0
const YANK_SECONDS := 0.2
const YANK_DISTANCE := 1.2
const YANK_STUN := 0.45

enum State { APPROACH, CIRCLE, CLOSE, WINDUP, ACTIVE, RECOVERY, HITSTUN, STAGGER, DEAD, LINK, AIRBORNE, GETUP }

@onready var model: AshEnemyModel = get_node_or_null("Body/Model") as AshEnemyModel
@onready var telegraph: Node3D = $Telegraph
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var receiver: HitReceiver = $HitReceiver

var state: State = State.APPROACH
## Walk speed factor; the arena sets it from the Hastened Dead Vow (1.0 = authored speed).
var speed_mult := 1.0
var last_attack_result := ""
var attacks_started := 0
var attacks_landed := 0
var _player: Node
var _director: AshGruntDirector
var _arena_radius := 12.0
var _timer := 0.0
var _seen_hits := 0
var _knock_velocity := Vector3.ZERO
var _has_token := false
var _close_time := 0.0
var _flash := 0.0
var _bar: AshEnemyBar
var _all_mats: Array = [] # every body/accent ShaderMaterial (dissolve targets)
var _body_rest_scale := Vector3.ONE
var _mats: Array = [] # [{mat: ShaderMaterial, base: Color}] tinted parts (Mesh + Body)
var _base_color := Color(0.75, 0.2, 0.2)
var _death_time := 0.0
var _strafe_sign := 1.0
var _punch := 0.0
var _punch_amount := 0.0
var _stagger_label: Label3D
var _armor_label: Label3D
var _armor_flash := 0.0
var _windup_len := WINDUP_SECONDS
var _strike_idx := 1
var _is_string := false
var last_windup_seconds := WINDUP_SECONDS
var last_was_punish := false
var last_was_string := false
var status: EnemyStatus
## Launch / juggle / get-up state (aerial combat). Elites only enter it through a posture break.
var air := AshAirborneBody.new()
var _air_knock := Vector3.ZERO
var _yank_time := 0.0
var _yank_vec := Vector3.ZERO
## Set by AshEnemyPool: called instead of queue_free() when the death dissolve finishes.
var recycler := Callable()
var _hurt_layer := 0
var _vis_key: Array = []
var _vis_status_prev := false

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
		if receiver.receiver_id <= 0:
			receiver.receiver_id = stable_id
		_seen_hits = receiver.hit_count
	if hurtbox != null:
		_hurt_layer = hurtbox.collision_layer
	_collect_materials()
	status = EnemyStatus.attach(self)
	_build_bar()
	if telegraph != null:
		telegraph.visible = false
	_stagger_label = Label3D.new()
	_stagger_label.text = "STAGGER"
	_stagger_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_stagger_label.no_depth_test = true
	_stagger_label.shaded = false
	_stagger_label.double_sided = true
	_stagger_label.font_size = 96
	_stagger_label.pixel_size = 0.012
	_stagger_label.outline_size = 24
	_stagger_label.modulate = Color(0.35, 0.65, 1.0)
	_stagger_label.outline_modulate = Color(0.0, 0.05, 0.3)
	_stagger_label.position = Vector3(0, 2.6, 0)
	_stagger_label.render_priority = 11
	_stagger_label.visible = false
	add_child(_stagger_label)
	_armor_label = Label3D.new()
	_armor_label.text = "ARMOR"
	_armor_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_armor_label.no_depth_test = true
	_armor_label.shaded = false
	_armor_label.double_sided = true
	_armor_label.font_size = 80
	_armor_label.pixel_size = 0.012
	_armor_label.outline_size = 20
	_armor_label.modulate = Color(0.85, 0.9, 1.0)
	_armor_label.outline_modulate = Color(0.1, 0.12, 0.18)
	_armor_label.position = Vector3(0, 3.2, 0)
	_armor_label.render_priority = 11
	_armor_label.visible = false
	add_child(_armor_label)

func _collect_materials() -> void:
	_mats.clear()
	_all_mats.clear()
	var parts: Array = []
	var body := get_node_or_null("Body")
	if body is Node3D:
		_body_rest_scale = (body as Node3D).scale
	if body != null:
		for n in body.find_children("*", "MeshInstance3D", true, false):
			if not AshEnemyModel.owns(n as MeshInstance3D):
				parts.append(n)
	for part in parts:
		var m := _convert_part(part as MeshInstance3D)
		_mats.append({"mat": m, "base": m.get_shader_parameter(&"albedo")})
	var accents := get_node_or_null("Accents")
	if accents != null:
		for n in accents.find_children("*", "MeshInstance3D", true, false):
			_convert_part(n as MeshInstance3D)
			# Small trim pieces (eyes, belt, flag): their shadows are invisible but cost a shadow-pass draw each.
			(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if model != null:
		model.register_materials(_mats, _all_mats)
	if not _mats.is_empty():
		_base_color = _mats[0]["base"]

## Replaces a part's material with a per-instance ShaderMaterial copy (ash_body.gdshader) built at
## spawn time, so death only animates a uniform instead of swapping materials (shader variant hitch).
func _convert_part(mi: MeshInstance3D) -> ShaderMaterial:
	var src: StandardMaterial3D = null
	if mi.material_override is StandardMaterial3D:
		src = mi.material_override as StandardMaterial3D
	elif mi.mesh != null and mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_material(0) is StandardMaterial3D:
		src = mi.mesh.surface_get_material(0) as StandardMaterial3D
	var m := ShaderMaterial.new()
	m.shader = BODY_SHADER
	m.set_shader_parameter(&"seed", randf() * 40.0)
	if src != null:
		if src.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			m.set_shader_parameter(&"albedo", Color(0, 0, 0, 1))
			m.set_shader_parameter(&"base_emission", src.albedo_color)
			m.set_shader_parameter(&"base_energy", src.emission_energy_multiplier if src.emission_enabled else 1.0)
		else:
			m.set_shader_parameter(&"albedo", src.albedo_color)
			if src.emission_enabled:
				m.set_shader_parameter(&"base_emission", src.emission)
				m.set_shader_parameter(&"base_energy", src.emission_energy_multiplier)
		m.set_shader_parameter(&"roughness", src.roughness)
		m.set_shader_parameter(&"metallic", src.metallic)
	else:
		m.set_shader_parameter(&"albedo", Color(1, 1, 1, 1))
	mi.material_override = m
	_all_mats.append(m)
	return m

func _build_bar() -> void:
	_bar = AshEnemyBar.new()
	_bar.name = "HealthBar"
	_bar.position = Vector3(0, BAR_HEIGHT, 0)
	add_child(_bar)
	_bar.configure(1.3, 0.2, false, false)

func _update_hp_bar() -> void:
	if _bar != null and receiver != null:
		_bar.set_health(receiver.health / maxf(receiver.max_health, 0.001))

func is_dead() -> bool:
	return state == State.DEAD

## Threat snapshot for the player (perfect-guard / issen timing).
func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "position": global_position}
	var secs := -1.0
	if state == State.WINDUP:
		secs = maxf(_windup_len - _timer, 0.0)
		out["in_cue"] = secs <= CUE_SECONDS
	elif state == State.LINK:
		secs = maxf(STRING_LINK_SECONDS - _timer, 0.0) + STRING_WINDUP_SECONDS
	elif state == State.ACTIVE and _is_string and _strike_idx == 1:
		secs = maxf(ACTIVE_SECONDS - _timer, 0.0) + STRING_LINK_SECONDS + STRING_WINDUP_SECONDS
	if secs >= 0.0:
		out["threatening"] = true
		out["seconds_to_strike"] = secs
	return out

## Issen (counter-slash) hit. kind "true" or "deflect"; payload {damage, posture}. Always interrupts.
func receive_issen(kind: String, payload: Dictionary) -> Dictionary:
	if state == State.DEAD or receiver == null:
		return {"killed": false, "posture_broken": false}
	var ev := {"damage": float(payload.get("damage", 0.0)), "style_event": "issen_" + kind, "hitstun_seconds": 0.6, "knockback_speed_mps": HEAVY_KNOCKBACK}
	receiver.apply_damage(ev)
	_seen_hits = receiver.hit_count
	_on_hit()
	return {"killed": receiver.health <= 0.0, "posture_broken": false}

## Read-only snapshot for the model animator: {phase, attack, progress (windup 0..1), hits, getup_left}.
func presentation_info() -> Dictionary:
	var phase := "idle"
	var progress := 0.0
	match state:
		State.WINDUP:
			phase = "windup"
			progress = clampf(_timer / maxf(_windup_len, 0.001), 0.0, 1.0)
		State.ACTIVE:
			phase = "active"
		State.LINK:
			phase = "link"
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
	return {"phase": phase, "attack": _attack_tag(), "progress": progress, "hits": receiver.hit_count if receiver != null else 0, "getup_left": air.getup_left}

## Which attack the model should play (clip choice only).
func _attack_tag() -> String:
	return "strike_%d" % _strike_idx

func get_state_label() -> String:
	if state == State.WINDUP:
		if _strike_idx == 2:
			return "windup2"
		if _in_armor():
			return "windup_armor"
	elif state == State.ACTIVE and _strike_idx == 2:
		return "active2"
	return String(State.keys()[state]).to_lower()

func _in_armor() -> bool:
	return state == State.WINDUP and _timer >= _windup_len - _armor_len()

func _armor_len() -> float:
	return ARMOR_SECONDS if _strike_idx == 1 else CUE_SECONDS

func stagger(seconds: float) -> void:
	if state == State.DEAD:
		return
	_end_attack()
	state = State.STAGGER
	_timer = maxf(seconds, 0.0)
	_flash = 0.0

func _player_position() -> Variant:
	if _player == null or not is_instance_valid(_player):
		return null
	var motor: Node = _player.get_node_or_null("Motor")
	if motor == null and "motor" in _player:
		motor = _player.get("motor")
	if motor == null or not (motor is Node3D):
		return null
	return (motor as Node3D).global_position

func _end_attack() -> void:
	if _has_token and _director != null:
		_director.release_token(self)
	_has_token = false
	_close_time = 0.0
	_strike_idx = 1
	_is_string = false
	if telegraph != null:
		telegraph.visible = false

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_tick_death(delta)
		return
	# React on the hit frame even while hitstop holds the grunt (flash/sparks start now).
	if receiver != null and receiver.hit_count != _seen_hits:
		_seen_hits = receiver.hit_count
		_on_hit()
		if state == State.DEAD:
			return
	if receiver != null and receiver.is_feedback_held():
		_flash = maxf(_flash - delta, 0.0)
		_punch = maxf(_punch - delta, 0.0)
		_armor_flash = maxf(_armor_flash - delta, 0.0)
		_apply_visuals()
		return
	if status != null:
		delta *= status.speed_scale() # chill slows movement and windup timers alike
	_flash = maxf(_flash - delta, 0.0)
	_armor_flash = maxf(_armor_flash - delta, 0.0)
	_punch = maxf(_punch - delta, 0.0)
	air.tick_timers(delta)
	if state == State.AIRBORNE or state == State.GETUP:
		_tick_air(delta)
		_apply_visuals()
		return
	var target: Variant = _player_position()
	var player_dead: bool = _player != null and _player.has_method("is_dead") and _player.is_dead()
	var pos := global_position
	var to_player := Vector3.ZERO
	var dist := INF
	if target != null:
		to_player = Vector3((target as Vector3).x - pos.x, 0.0, (target as Vector3).z - pos.z)
		dist = to_player.length()
	var dir := to_player / dist if dist > 0.0001 and dist < INF else Vector3.ZERO
	var move := Vector3.ZERO
	match state:
		State.APPROACH, State.CIRCLE, State.CLOSE:
			if target == null or player_dead:
				_end_attack()
				state = State.CIRCLE
			else:
				move = _locomotion(delta, dir, dist) * speed_mult
			_face(dir, delta)
		State.WINDUP:
			if _timer < _windup_len * 0.5:
				_face(dir, delta)
			_timer += delta
			_update_telegraph(_timer / _windup_len)
			if _timer >= _windup_len:
				state = State.ACTIVE
				_timer = 0.0
				if telegraph != null and telegraph.has_method("set_strike"):
					telegraph.set_strike()
				_strike(target, dist)
		State.ACTIVE:
			_timer += delta
			if _timer >= ACTIVE_SECONDS:
				_timer = 0.0
				if telegraph != null:
					telegraph.visible = false
				if _is_string and _strike_idx == 1:
					state = State.LINK
				else:
					state = State.RECOVERY
		State.LINK:
			_face(dir, delta)
			_timer += delta
			if _timer >= STRING_LINK_SECONDS:
				_strike_idx = 2
				_windup_len = STRING_WINDUP_SECONDS
				last_windup_seconds = _windup_len
				state = State.WINDUP
				_timer = 0.0
				_update_telegraph(0.0)
				attack_telegraphed.emit(self, _windup_len)
		State.RECOVERY:
			_timer += delta
			if _timer >= RECOVERY_SECONDS:
				_end_attack()
				state = State.CIRCLE
		State.HITSTUN, State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				state = State.CIRCLE
	if state == State.HITSTUN:
		move += _knock_velocity
		_knock_velocity = _knock_velocity.move_toward(Vector3.ZERO, 12.0 * delta)
	if _yank_time > 0.0:
		var yank_dt := minf(delta, _yank_time)
		_yank_time -= yank_dt
		if _yank_time < 0.0001:
			_yank_time = 0.0
		move += _yank_vec / YANK_SECONDS * (yank_dt / maxf(delta, 0.0001))
	else:
		move += _separation()
	_move_clamped(move * delta)
	_apply_visuals()

func _locomotion(delta: float, dir: Vector3, dist: float) -> Vector3:
	var move := Vector3.ZERO
	if state == State.APPROACH:
		move = dir * APPROACH_SPEED
		if dist <= ENGAGE_RANGE:
			state = State.CIRCLE
	elif state == State.CIRCLE:
		if dist > ENGAGE_RANGE + 1.0:
			state = State.APPROACH
		else:
			var tangent := Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
			move = tangent * CIRCLE_SPEED
			if dist < CIRCLE_RANGE - 0.3:
				move -= dir * CIRCLE_SPEED
			elif dist > CIRCLE_RANGE + 0.3:
				move += dir * CIRCLE_SPEED
			if _director == null or _director.request_token(self):
				_has_token = _director != null
				state = State.CLOSE
				_close_time = 0.0
	elif state == State.CLOSE:
		_close_time += delta
		if dist > CLOSE_RANGE:
			move = dir * APPROACH_SPEED
		if dist <= ATTACK_START_RANGE:
			state = State.WINDUP
			_timer = 0.0
			attacks_started += 1
			_strike_idx = 1
			_is_string = _director != null and _director.get_wave() >= 2 and (attacks_started + stable_id) % 2 == 0
			last_was_string = _is_string
			last_was_punish = _player_is_committed(dist)
			_windup_len = PUNISH_WINDUP_SECONDS if last_was_punish else WINDUP_SECONDS
			last_windup_seconds = _windup_len
			_update_telegraph(0.0)
			attack_telegraphed.emit(self, _windup_len)
		elif _close_time > CLOSE_TIMEOUT:
			_end_attack()
			state = State.CIRCLE
	return move

func _player_is_committed(dist: float) -> bool:
	if _player == null or dist > PUNISH_RANGE:
		return false
	if _player.has_method("get_state_label"):
		var lbl := String(_player.get_state_label())
		if lbl.begins_with("attack:") or lbl == "dodge":
			return true
	if _player.has_method("get_feedback_state"):
		var fs: Dictionary = _player.get_feedback_state()
		if bool(fs.get("committed", false)):
			return true
		if fs.has("dodge_charges") and int(fs["dodge_charges"]) <= 0:
			return true
	return false

func _face(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var want := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, want, clampf(TURN_RATE * delta, 0.0, 1.0))

func _player_dodging_through() -> bool:
	if _player == null or not _player.has_method("get_state_label") or not _player.has_method("get_feedback_state"):
		return false
	return String(_player.get_state_label()) == "dodge" and bool(_player.get_feedback_state().get("invulnerable", false))

func _strike(target: Variant, dist: float) -> void:
	last_attack_result = "miss"
	if target == null:
		return
	var to_p := Vector3((target as Vector3).x - global_position.x, 0.0, (target as Vector3).z - global_position.z)
	var front := -global_transform.basis.z
	front.y = 0.0
	var in_front := to_p.length_squared() <= 0.0001 or front.normalized().dot(to_p.normalized()) >= ATTACK_CONE_DOT
	if not in_front:
		return
	if dist > ATTACK_RANGE:
		# A dodge that carries the player out of reach still counts as a dodged strike (outcome "dodge"),
		# but only when the strike was aimed at them (player in front).
		if dist <= ATTACK_RANGE + DODGE_THROUGH_SLACK and _player_dodging_through() and _player.has_method("receive_enemy_attack"):
			last_attack_result = String(_player.receive_enemy_attack({"damage": ATTACK_DAMAGE, "attacker_position": global_position, "attacker_id": stable_id, "attack": "grunt_" + get_state_label()}))
		return
	if not _player.has_method("receive_enemy_attack"):
		return
	var result := String(_player.receive_enemy_attack({"damage": ATTACK_DAMAGE, "attacker_position": global_position, "attacker_id": stable_id, "attack": "grunt_" + get_state_label()}))
	last_attack_result = result
	if result == "hit":
		attacks_landed += 1
	elif result == "perfect_guard":
		stagger(PERFECT_GUARD_STAGGER)

func _on_hit() -> void:
	var event := receiver.last_event
	var style := String(event.get("style_event", ""))
	if EnemyStatus.is_status_damage(style):
		_on_status_damage(event)
		return
	var issen := style.begins_with("issen")
	var big := style.contains("heavy") or style.contains("dash_attack") or issen
	if _in_armor() and not issen and style.contains("light") and not big:
		_on_armored_hit(event)
		return
	_end_attack()
	_flash = HIT_FLASH_SECONDS
	var away := Vector3.ZERO
	var target: Variant = _player_position()
	if target != null:
		away = global_position - (target as Vector3)
		away.y = 0.0
	if away.length_squared() < 0.0001:
		away = global_transform.basis.z
	away = away.normalized()
	_punch = PUNCH_SECONDS
	_punch_amount = 0.45 if big else 0.28
	var fx_parent := get_parent()
	var hit_pos := global_position + Vector3(0, 1.1, 0)
	var dead := receiver.health <= 0.0
	if issen:
		AshHitSpark.spawn(fx_parent, hit_pos, away, Color(1, 1, 1), 70, 12.0, 0.2)
	AshHitSpark.spawn(fx_parent, hit_pos, away, Color(1.0, 0.6, 0.15) if big else Color(1.0, 0.9, 0.4), 36 if big else 20, 8.0 if big else 6.0)
	AshDamageNumber.spawn(fx_parent, global_position + Vector3(0, 2.2, 0), float(event.get("damage", 0.0)), big, Color(1, 1, 1, 1) if issen else Color(0, 0, 0, 0), issen)
	_update_hp_bar()
	hit_taken.emit(self, event)
	if dead:
		_die()
		return
	if status != null:
		status.on_hit(event)
	if _air_hit(event, away):
		return
	var stun := float(event.get("hitstun_seconds", 0.0))
	if stun <= 0.0:
		stun = DEFAULT_HITSTUN
	var kb := float(event.get("knockback_speed_mps", 0.0))
	if kb <= 0.0:
		kb = DEFAULT_KNOCKBACK
	if style.contains("dash_attack"):
		kb = maxf(kb, DASH_KNOCKBACK)
	elif style.contains("heavy"):
		kb = maxf(kb, HEAVY_KNOCKBACK)
	_knock_velocity = away * kb
	if EnemyStatus.profile_for(event).has("grapple"):
		_knock_velocity = Vector3.ZERO # pulled by the chain, not knocked away
	state = State.HITSTUN
	_timer = stun

# ---- aerial (launch / juggle / land / get-up) -------------------------------

func is_airborne() -> bool:
	return state == State.AIRBORNE

func air_height() -> float:
	return air.height

## Grunts launch freely; the elite overrides this with its posture break.
func _can_be_launched() -> bool:
	return state != State.DEAD

## State entered when the get-up window ends.
func _air_exit() -> void:
	state = State.CIRCLE

## Routes a hit through the juggle rules. True when the body is now (or stays) in the air.
func _air_hit(event: Dictionary, away: Vector3) -> bool:
	var outcome := air.apply_event(event, _can_be_launched())
	if outcome == &"none":
		return false
	_end_attack()
	var kb := float(event.get("knockback_speed_mps", 0.0))
	if outcome == &"launched":
		_air_knock = away * kb * 0.5
	elif outcome == &"juggled":
		_air_knock = _air_knock * 0.5 + away * kb * 0.15
	state = State.AIRBORNE
	_timer = 0.0
	return true

func _tick_air(delta: float) -> void:
	if state == State.AIRBORNE:
		var landed := air.step(delta)
		_air_knock = _air_knock.move_toward(Vector3.ZERO, air.tuning.air_knock_decay * delta)
		_move_clamped(_air_knock * delta)
		_update_ground_marker()
		if landed:
			_air_knock = Vector3.ZERO
			state = State.GETUP
			AshHitSpark.spawn(get_parent(), global_position + Vector3(0, 0.15, 0), Vector3.UP, Color(0.8, 0.75, 0.7), 16, 4.0)
	elif air.getup_left <= 0.0:
		_air_exit()
		_update_ground_marker()
	else:
		_move_clamped(Vector3.ZERO)
		_update_ground_marker()

func _update_ground_marker() -> void:
	if air.airborne:
		AshGroundMarker.attach(self, air.tuning).show_at(global_position, air.height)
	else:
		var marker := get_node_or_null(AshGroundMarker.NODE_NAME) as AshGroundMarker
		if marker != null:
			marker.hide_marker()

## Burn ticks and shatter damage: numbers and death only, no flinch, knockback or posture-break multiplier.
func _on_status_damage(event: Dictionary) -> void:
	var style := String(event.get("style_event", ""))
	var shatter := style == EnemyStatus.SHATTER_STYLE
	AshDamageNumber.spawn(get_parent(), global_position + Vector3(0, 2.2, 0), float(event.get("damage", 0.0)), shatter, Color(0.7, 0.92, 1.0, 1) if shatter else Color(1.0, 0.5, 0.15, 1), shatter)
	if shatter and has_method("add_posture"):
		call("add_posture", float(event.get("posture_gain", 0.0)))
	if receiver.health <= 0.0:
		_die()

func get_status() -> Dictionary:
	return status.get_status() if status != null else {"burn_s": 0.0, "chill_s": 0.0, "slow": 0.0}

## Chain-whip grapple. Returns the response the puller should play: &"yank" (this enemy moves itself
## to YANK_DISTANCE in front of the puller) or &"anchor" (the puller moves instead).
func grapple_response(puller: Node3D, event: Dictionary) -> StringName:
	if state == State.DEAD or puller == null:
		return &"none"
	var anchor: Vector3 = _puller_position(puller)
	var dir := global_position - anchor
	dir.y = 0.0
	var latched: Variant = event.get("latched_direction", null)
	if latched is Vector3 and (latched as Vector3).length_squared() > 0.0001:
		dir = latched
		dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = -global_transform.basis.z
	dir = dir.normalized()
	var pull_m := float(EnemyStatus.profile_for(event).get("grapple", {}).get("pull_m", YANK_DISTANCE))
	var goal := anchor + dir * pull_m
	goal.y = 0.0
	var step := goal - global_position
	step.y = 0.0
	_end_attack()
	_yank_vec = step
	_yank_time = YANK_SECONDS
	state = State.HITSTUN
	_timer = maxf(_timer, YANK_STUN)
	_knock_velocity = Vector3.ZERO
	return &"yank"

func _puller_position(puller: Node3D) -> Vector3:
	var motor := puller.get_node_or_null("Motor") as Node3D
	return (motor if motor != null else puller).global_position

func _on_armored_hit(event: Dictionary) -> void:
	_armor_flash = 0.25
	_flash = 0.0
	var fx_parent := get_parent()
	AshHitSpark.spawn(fx_parent, global_position + Vector3(0, 1.1, 0), Vector3.UP, Color(0.75, 0.82, 0.95), 14, 5.0)
	AshDamageNumber.spawn(fx_parent, global_position + Vector3(0, 2.2, 0), float(event.get("damage", 0.0)), false, ARMOR_COLOR)
	_update_hp_bar()
	hit_taken.emit(self, event)
	if receiver.health <= 0.0:
		_die()

func _die() -> void:
	state = State.DEAD
	alive = false
	_death_time = 0.0
	_end_attack()
	if status != null:
		status.clear()
	AshBurst.spawn(get_parent(), global_position)
	if _bar != null:
		_bar.set_dead()
	if _director != null:
		_director.unregister(self)
	if hurtbox != null:
		hurtbox.enabled = false
		hurtbox.set_deferred("monitorable", false)
		hurtbox.collision_layer = 0
	died.emit(self)

func _tick_death(delta: float) -> void:
	if air.airborne:
		air.force_fall()
		air.step(delta)
		global_position.y = air.height
		_update_ground_marker()
	_death_time += delta
	var k := clampf(_death_time / DEATH_SECONDS, 0.0, 1.0)
	if _stagger_label != null:
		_stagger_label.visible = false
	if _armor_label != null:
		_armor_label.visible = false
	for m in _all_mats:
		(m as ShaderMaterial).set_shader_parameter(&"dissolve", k)
	if model == null: # a rigged body plays its own death clip; the primitive one sags
		var sag := Vector3(1.0 + 0.06 * k, 1.0 - 0.3 * k, 1.0 + 0.06 * k)
		var body := get_node_or_null("Body") as Node3D
		if body != null:
			body.scale = _body_rest_scale * sag
	if k >= 1.0:
		if recycler.is_valid():
			recycler.call(self)
		else:
			queue_free()

## Returns a finished/parked enemy to its freshly built state so the pool can hand it out again
## without rebuilding ~50 nodes (spawn hitch). Subclasses extend this; call super first.
func reset_for_reuse() -> void:
	state = State.APPROACH
	alive = true
	last_attack_result = ""
	attacks_started = 0
	attacks_landed = 0
	last_windup_seconds = WINDUP_SECONDS
	last_was_punish = false
	last_was_string = false
	_timer = 0.0
	_knock_velocity = Vector3.ZERO
	_has_token = false
	_close_time = 0.0
	_flash = 0.0
	_punch = 0.0
	_punch_amount = 0.0
	_armor_flash = 0.0
	_death_time = 0.0
	_windup_len = WINDUP_SECONDS
	_strike_idx = 1
	_is_string = false
	_yank_time = 0.0
	_yank_vec = Vector3.ZERO
	air.reset()
	_air_knock = Vector3.ZERO
	_update_ground_marker()
	_vis_key = []
	_vis_status_prev = false
	rotation = Vector3.ZERO
	if receiver != null:
		receiver.reset_health()
		_seen_hits = 0
	if hurtbox != null:
		hurtbox.enabled = true
		hurtbox.collision_layer = _hurt_layer
		hurtbox.monitorable = true
	if telegraph != null:
		telegraph.visible = false
	if _stagger_label != null:
		_stagger_label.visible = false
	if _armor_label != null:
		_armor_label.visible = false
	var body := get_node_or_null("Body") as Node3D
	if body != null:
		body.scale = _body_rest_scale
	if model != null:
		model.reset_pose()
	for e in _mats:
		var m: ShaderMaterial = e["mat"]
		m.set_shader_parameter(&"albedo", e["base"])
		m.set_shader_parameter(&"hit_glow", Color(0, 0, 0))
		m.set_shader_parameter(&"hit_energy", 0.0)
	for m in _all_mats:
		(m as ShaderMaterial).set_shader_parameter(&"dissolve", 0.0)
	if status != null:
		status.reset()
	if _bar != null:
		_bar.reset()

## Hides and disables a dormant pooled enemy (no processing, no rendering, no hits).
func park() -> void:
	state = State.DEAD
	alive = false
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	if hurtbox != null:
		hurtbox.enabled = false
		hurtbox.collision_layer = 0
		hurtbox.monitorable = false

## Wakes a parked enemy at pos (call after reset_for_reuse).
func unpark(pos: Vector3) -> void:
	position = pos
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT

func _separation() -> Vector3:
	var push := Vector3.ZERO
	var parent := get_parent()
	if parent == null:
		return push
	for sibling in parent.get_children():
		if sibling == self or not (sibling is AshGrunt) or (sibling as AshGrunt).state == State.DEAD:
			continue
		var off := global_position - (sibling as Node3D).global_position
		off.y = 0.0
		var d := off.length()
		if d < SEPARATION_RADIUS:
			if d < 0.0001:
				off = Vector3(1.0 if stable_id < (sibling as AshGrunt).stable_id else -1.0, 0.0, 0.0)
				d = 1.0
			push += off / d * (SEPARATION_RADIUS - d) * 3.0
	return push

func _move_clamped(step: Vector3) -> void:
	var p := global_position + step
	p.y = air.height
	var origin := Vector3.ZERO
	if _arena_radius > 0.0 and Vector2(p.x, p.z).length() > _arena_radius:
		var c := Vector2(p.x, p.z).normalized() * _arena_radius
		p = Vector3(c.x, 0.0, c.y)
	global_position = p + origin

func _update_telegraph(progress: float) -> void:
	if telegraph == null:
		return
	telegraph.visible = true
	var cue := _timer >= _windup_len - CUE_SECONDS
	var armor := _in_armor() and not cue
	if telegraph.has_method("set_progress"):
		telegraph.set_progress(progress, cue, armor)

func _apply_visuals() -> void:
	if _mats.is_empty():
		return
	var tint := Color(1, 1, 1)
	var tint_w := 0.0
	var glow := Color(0, 0, 0)
	var energy := 0.0
	match state:
		State.WINDUP:
			var p := clampf(_timer / _windup_len, 0.0, 1.0)
			if _timer >= _windup_len - CUE_SECONDS:
				tint = Color(1.0, 0.95, 0.6)
				tint_w = 1.0
				glow = Color(1.0, 0.95, 0.5)
				energy = 3.0
			elif _in_armor():
				tint = ARMOR_COLOR.lerp(Color(1, 0.4, 0.3), 0.35)
				tint_w = 1.0
				glow = Color(0.8, 0.88, 1.0)
				energy = 2.2
			else:
				tint = Color(1.0, 0.1, 0.05)
				tint_w = p
				glow = Color(1.0, 0.1, 0.05)
				energy = 0.3 + 2.0 * p
		State.ACTIVE:
			tint = Color(1, 1, 1)
			tint_w = 1.0
			glow = Color(1, 1, 1)
			energy = 4.0
		State.STAGGER:
			tint = Color(0.3, 0.5, 1.0)
			tint_w = 1.0
			glow = Color(0.2, 0.5, 1.0)
			energy = 2.5
		State.HITSTUN:
			tint = Color(1, 1, 1)
			tint_w = 0.6
		State.AIRBORNE:
			tint = Color(0.7, 0.85, 1.0)
			tint_w = 0.45
			glow = Color(0.5, 0.75, 1.0)
			energy = 1.4
		State.GETUP:
			tint = Color(0.8, 0.8, 0.85)
			tint_w = 0.3
	if _armor_flash > 0.0:
		tint = ARMOR_COLOR.lerp(Color(1, 1, 1), 0.5)
		tint_w = 1.0
		glow = Color(0.85, 0.92, 1.0)
		energy = 4.5
	if _flash > 0.0:
		tint = Color(1, 1, 1)
		tint_w = 1.0
		glow = Color(1, 1, 1)
		energy = 5.0
	# Only push the uniforms when the look changed (or a status tint is being blended on top).
	var status_active: bool = status != null and (status.burn_ticks_left > 0 or status.chill_left > 0.0)
	var key := [tint, tint_w, glow, energy]
	if status_active or _vis_status_prev or key != _vis_key:
		_vis_key = key
		for e in _mats:
			var m: ShaderMaterial = e["mat"]
			m.set_shader_parameter(&"albedo", (e["base"] as Color).lerp(tint, tint_w))
			m.set_shader_parameter(&"hit_glow", glow)
			m.set_shader_parameter(&"hit_energy", energy)
	_vis_status_prev = status_active
	if _stagger_label != null:
		_stagger_label.visible = state == State.STAGGER
	if _armor_label != null:
		_armor_label.visible = _armor_flash > 0.0 or _in_armor()
	var k := clampf(_punch / PUNCH_SECONDS, 0.0, 1.0)
	var sq := _punch_amount * sin(k * PI)
	var squash := Vector3(1.0 + sq, 1.0 - sq * 0.8, 1.0 + sq)
	var body := get_node_or_null("Body") as Node3D
	if body != null:
		body.scale = _body_rest_scale * squash
	if status != null:
		status.apply_tint(_mats)

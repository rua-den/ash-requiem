class_name AshCaster
extends AshTargetCandidate
## Ash Caster: fragile ranged enemy. Keeps its distance (backs off when the player closes in), telegraphs a
## thin firing lane, then launches a slow straight ash bolt. Attacks on its own cooldown, not the melee token.
## Public API mirrors AshGrunt so the arena and enemy pool treat both the same.

signal died(caster)
signal attack_telegraphed(caster, windup_seconds)
signal hit_taken(caster, event: Dictionary)

const BODY_SHADER := preload("res://game/vfx/shaders/ash_body.gdshader")
const BAR_HEIGHT := 2.3
const HIT_FLASH_SECONDS := 0.08
const PUNCH_SECONDS := 0.14
const LANE_HALF_ANGLE := 5.0
const LANE_LENGTH := 9.0
const MUZZLE_HEIGHT := 1.1
const ROBE_COLOR := Color(0.3, 0.26, 0.42)
const ORB_COLOR := Color(0.8, 0.65, 1.0)

enum State { REPOSITION, WINDUP, ACTIVE, RECOVERY, HITSTUN, STAGGER, DEAD, AIRBORNE, GETUP }

@export var tuning: AshCasterTuning = preload("res://game/enemy/caster/caster_tuning.tres")

@onready var telegraph: Node3D = get_node_or_null("Telegraph") as Node3D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var receiver: HitReceiver = $HitReceiver

var state: State = State.REPOSITION
var last_attack_result := ""
var attacks_started := 0
var attacks_landed := 0
var bolts_fired := 0
var last_bolt: AshCasterBolt
var status: EnemyStatus
## Launch / juggle / get-up state (aerial combat).
var air := AshAirborneBody.new()
var _air_knock := Vector3.ZERO
## Set by AshEnemyPool: called instead of queue_free() when the death dissolve finishes.
var recycler := Callable()
var _player: Node
var _director: AshGruntDirector
var _arena_radius := 12.0
var _timer := 0.0
var _cooldown := 0.0
var _seen_hits := 0
var _knock_velocity := Vector3.ZERO
var _flash := 0.0
var _punch := 0.0
var _punch_amount := 0.0
var _death_time := 0.0
var _strafe_sign := 1.0
var _bob := 0.0
var _aim := Vector3(0, 0, -1)
var _bar: AshEnemyBar
var _stagger_label: Label3D
var _all_mats: Array = []
var _mats: Array = [] # [{mat, base}] tinted body parts
var _body: Node3D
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
		receiver.max_health = tuning.max_health
		receiver.reset_health()
		if receiver.receiver_id <= 0:
			receiver.receiver_id = stable_id
		_seen_hits = receiver.hit_count
	if hurtbox != null:
		_hurt_layer = hurtbox.collision_layer
	_cooldown = tuning.first_attack_delay
	_build_visuals()
	_collect_materials()
	status = EnemyStatus.attach(self)
	_bar = AshEnemyBar.new()
	_bar.name = "HealthBar"
	_bar.position = Vector3(0, BAR_HEIGHT, 0)
	add_child(_bar)
	_bar.configure(1.0, 0.2, false, false)
	var tele := AshAttackTelegraph.new()
	tele.name = "Telegraph"
	tele.radius = LANE_LENGTH
	tele.half_angle_deg = LANE_HALF_ANGLE
	add_child(tele)
	telegraph = tele
	tele.visible = false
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
	_stagger_label.position = Vector3(0, 2.8, 0)
	_stagger_label.render_priority = 11
	_stagger_label.visible = false
	add_child(_stagger_label)

# ---------------------------------------------------------------- visuals

func _std(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

## Tall hooded robe on a floating ash orb and staff: narrow vertical silhouette, violet instead of the grunt's red.
func _build_visuals() -> void:
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	var accents := Node3D.new()
	accents.name = "Accents"
	add_child(accents)
	var robe := _std(ROBE_COLOR)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.16
	cone.bottom_radius = 0.5
	cone.height = 1.5
	cone.radial_segments = 8
	cone.rings = 1
	_part(_body, cone, robe, Vector3(0, 0.95, 0))
	var shoulders := SphereMesh.new()
	shoulders.radius = 0.28
	shoulders.height = 0.4
	shoulders.radial_segments = 12
	shoulders.rings = 6
	_part(_body, shoulders, robe, Vector3(0, 1.62, 0))
	var hood := CylinderMesh.new()
	hood.top_radius = 0.0
	hood.bottom_radius = 0.27
	hood.height = 0.55
	hood.radial_segments = 8
	hood.rings = 1
	_part(_body, hood, _std(ROBE_COLOR.darkened(0.3)), Vector3(0, 1.98, 0), Vector3(-8, 0, 0))
	var sleeve := BoxMesh.new()
	sleeve.size = Vector3(0.14, 0.14, 0.5)
	_part(_body, sleeve, robe, Vector3(-0.3, 1.35, -0.28), Vector3(0, 12, 0))
	_part(_body, sleeve, robe, Vector3(0.3, 1.35, -0.28), Vector3(0, -12, 0))
	var eye := SphereMesh.new()
	eye.radius = 0.035
	eye.height = 0.07
	eye.radial_segments = 8
	eye.rings = 4
	var eye_mat := _std(ORB_COLOR, 4.0)
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_part(accents, eye, eye_mat, Vector3(-0.07, 1.95, -0.2))
	_part(accents, eye, eye_mat, Vector3(0.07, 1.95, -0.2))
	var staff := CylinderMesh.new()
	staff.top_radius = 0.025
	staff.bottom_radius = 0.025
	staff.height = 2.0
	staff.radial_segments = 6
	staff.rings = 1
	_part(accents, staff, _std(Color(0.18, 0.12, 0.1)), Vector3(0.5, 1.0, -0.35))
	var orb := SphereMesh.new()
	orb.radius = 0.14
	orb.height = 0.28
	orb.radial_segments = 12
	orb.rings = 6
	var orb_mat := _std(ORB_COLOR, 3.0)
	orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_part(accents, orb, orb_mat, Vector3(0.5, 2.1, -0.35))

func _collect_materials() -> void:
	_mats.clear()
	_all_mats.clear()
	for n in _body.find_children("*", "MeshInstance3D", true, false):
		var m := _convert_part(n as MeshInstance3D)
		_mats.append({"mat": m, "base": m.get_shader_parameter(&"albedo")})
	for n in get_node("Accents").find_children("*", "MeshInstance3D", true, false):
		_convert_part(n as MeshInstance3D)
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Same per-instance ash_body ShaderMaterial conversion as the grunt (death dissolve + hit glow uniforms).
func _convert_part(mi: MeshInstance3D) -> ShaderMaterial:
	var src := mi.material_override as StandardMaterial3D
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
			m.set_shader_parameter(&"roughness", src.roughness)
	mi.material_override = m
	_all_mats.append(m)
	return m

func _update_hp_bar() -> void:
	if _bar != null and receiver != null:
		_bar.set_health(receiver.health / maxf(receiver.max_health, 0.001))

func _apply_visuals(delta: float) -> void:
	if _mats.is_empty():
		return
	var tint := Color(1, 1, 1)
	var tint_w := 0.0
	var glow := Color(0, 0, 0)
	var energy := 0.0
	match state:
		State.WINDUP:
			var p := clampf(_timer / tuning.windup_seconds, 0.0, 1.0)
			if _timer >= tuning.windup_seconds - tuning.cue_seconds:
				tint = Color(1.0, 0.95, 0.6)
				tint_w = 1.0
				glow = Color(1.0, 0.95, 0.5)
				energy = 3.0
			else:
				tint = Color(0.9, 0.55, 1.0)
				tint_w = p
				glow = Color(0.8, 0.4, 1.0)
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
			tint_w = 0.6
		State.AIRBORNE:
			tint = Color(0.7, 0.85, 1.0)
			tint_w = 0.45
			glow = Color(0.5, 0.75, 1.0)
			energy = 1.4
		State.GETUP:
			tint = Color(0.8, 0.8, 0.85)
			tint_w = 0.3
	if _flash > 0.0:
		tint = Color(1, 1, 1)
		tint_w = 1.0
		glow = Color(1, 1, 1)
		energy = 5.0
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
	_bob += delta
	var k := clampf(_punch / PUNCH_SECONDS, 0.0, 1.0)
	var sq := _punch_amount * sin(k * PI)
	_body.scale = Vector3(1.0 + sq, 1.0 - sq * 0.8, 1.0 + sq)
	_body.position.y = 0.12 + 0.06 * sin(_bob * 3.0) # hovers slightly
	if status != null:
		status.apply_tint(_mats)

# ---------------------------------------------------------------- public API (mirrors AshGrunt)

func is_dead() -> bool:
	return state == State.DEAD

func get_state_label() -> String:
	return String(State.keys()[state]).to_lower()

## Threat snapshot for the player (perfect-guard / Issen timing). Only the windup threatens.
func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "ranged": true, "position": global_position}
	if state == State.WINDUP:
		var secs := maxf(tuning.windup_seconds - _timer, 0.0)
		out["threatening"] = true
		out["seconds_to_strike"] = secs
		out["in_cue"] = secs <= tuning.cue_seconds
	return out

## Issen (counter-slash) hit. kind "true" or "deflect"; payload {damage, posture}. Always interrupts.
func receive_issen(kind: String, payload: Dictionary) -> Dictionary:
	if state == State.DEAD or receiver == null:
		return {"killed": false, "posture_broken": false}
	var ev := {"damage": float(payload.get("damage", 0.0)), "style_event": "issen_" + kind, "hitstun_seconds": 0.6, "knockback_speed_mps": tuning.heavy_knockback}
	receiver.apply_damage(ev)
	_seen_hits = receiver.hit_count
	_on_hit()
	return {"killed": receiver.health <= 0.0, "posture_broken": false}

func stagger(seconds: float) -> void:
	if state == State.DEAD:
		return
	_end_attack()
	state = State.STAGGER
	_timer = maxf(seconds, 0.0)
	_flash = 0.0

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
	global_position = Vector3(goal.x, 0.0, goal.z)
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
	return (motor as Node3D).global_position

func _end_attack() -> void:
	if telegraph != null:
		telegraph.visible = false

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_tick_death(delta)
		return
	if receiver != null and receiver.hit_count != _seen_hits:
		_seen_hits = receiver.hit_count
		_on_hit()
		if state == State.DEAD:
			return
	if receiver != null and receiver.is_feedback_held():
		_flash = maxf(_flash - delta, 0.0)
		_punch = maxf(_punch - delta, 0.0)
		_apply_visuals(delta)
		return
	if status != null:
		delta *= status.speed_scale()
	_flash = maxf(_flash - delta, 0.0)
	_punch = maxf(_punch - delta, 0.0)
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
				move = _locomotion(dir, dist, pos)
				_face(dir, delta)
				if _cooldown <= 0.0 and dist <= tuning.attack_max_range:
					_begin_windup(dir)
		State.WINDUP:
			_timer += delta
			if live and _timer < tuning.windup_seconds * tuning.aim_lock_fraction:
				_aim = dir # tracks early, then locks so a sidestep beats it
			_face(_aim, delta)
			_update_telegraph()
			if _timer >= tuning.windup_seconds:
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
			if _timer >= tuning.recovery_seconds:
				_end_attack()
				_cooldown = tuning.cooldown_seconds
				state = State.REPOSITION
		State.HITSTUN, State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				_cooldown = maxf(_cooldown, 0.8)
				state = State.REPOSITION
	if state == State.HITSTUN:
		move += _knock_velocity
		_knock_velocity = _knock_velocity.move_toward(Vector3.ZERO, 12.0 * delta)
	elif state == State.REPOSITION:
		move += _separation()
	_move_clamped(move * delta)
	_apply_visuals(delta)

## Kiting: back away when the player is inside flee_range, close in beyond preferred_max, otherwise drift sideways.
## Near the arena wall the retreat bends into a tangent so the caster slides along the wall instead of pinning.
func _locomotion(dir: Vector3, dist: float, pos: Vector3) -> Vector3:
	var tangent := Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
	if dist < tuning.flee_range:
		var away := -dir
		var edge := Vector2(pos.x, pos.z).length()
		if _arena_radius > 0.0 and edge > _arena_radius - 1.5:
			var out := Vector3(pos.x, 0.0, pos.z).normalized()
			away -= out * maxf(away.dot(out), 0.0) # drop the part that pushes into the wall
			away += tangent * 0.8
		return away.normalized() * tuning.flee_speed
	if dist > tuning.preferred_max:
		return dir * tuning.approach_speed
	if dist < tuning.preferred_min:
		return (tangent * 0.6 - dir * 0.6).normalized() * tuning.strafe_speed
	return tangent * tuning.strafe_speed

func _begin_windup(dir: Vector3) -> void:
	state = State.WINDUP
	_timer = 0.0
	attacks_started += 1
	_aim = dir if dir.length_squared() > 0.0001 else -global_transform.basis.z
	_update_telegraph()
	attack_telegraphed.emit(self, tuning.windup_seconds)

func _update_telegraph() -> void:
	if telegraph == null:
		return
	telegraph.visible = true
	var cue := _timer >= tuning.windup_seconds - tuning.cue_seconds
	if telegraph.has_method("set_progress"):
		telegraph.set_progress(_timer / tuning.windup_seconds, cue, false)

func _fire() -> void:
	var front := -global_transform.basis.z
	front.y = 0.0
	front = front.normalized()
	var from := global_position + front * 0.6
	last_bolt = AshCasterBolt.spawn(get_parent(), self, _player, from, front, tuning, _arena_radius)
	bolts_fired += 1
	last_attack_result = "fired"

func _face(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var want := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, want, clampf(tuning.turn_rate * delta, 0.0, 1.0))

func _on_hit() -> void:
	var event := receiver.last_event
	var style := String(event.get("style_event", ""))
	if EnemyStatus.is_status_damage(style):
		_on_status_damage(event)
		return
	var issen := style.begins_with("issen")
	var big := style.contains("heavy") or style.contains("dash_attack") or issen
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
	AshHitSpark.spawn(fx_parent, hit_pos, away, Color(0.85, 0.6, 1.0) if big else Color(1.0, 0.9, 0.4), 36 if big else 20, 8.0 if big else 6.0)
	AshDamageNumber.spawn(fx_parent, global_position + Vector3(0, 2.4, 0), float(event.get("damage", 0.0)), big, Color(1, 1, 1, 1) if issen else Color(0, 0, 0, 0), issen)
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
		stun = tuning.default_hitstun
	var kb := float(event.get("knockback_speed_mps", 0.0))
	if kb <= 0.0:
		kb = tuning.default_knockback
	if big:
		kb = maxf(kb, tuning.heavy_knockback)
	_knock_velocity = away * kb
	if EnemyStatus.profile_for(event).has("grapple"):
		_knock_velocity = Vector3.ZERO
	state = State.HITSTUN
	_timer = stun

# ---- aerial (launch / juggle / land / get-up) -------------------------------

func is_airborne() -> bool:
	return state == State.AIRBORNE

func air_height() -> float:
	return air.height

## Routes a hit through the juggle rules. True when the body is now (or stays) in the air.
func _air_hit(event: Dictionary, away: Vector3) -> bool:
	var outcome := air.apply_event(event, state != State.DEAD)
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
		_cooldown = maxf(_cooldown, 0.8)
		state = State.REPOSITION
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

func _on_status_damage(event: Dictionary) -> void:
	var style := String(event.get("style_event", ""))
	var shatter := style == EnemyStatus.SHATTER_STYLE
	AshDamageNumber.spawn(get_parent(), global_position + Vector3(0, 2.4, 0), float(event.get("damage", 0.0)), shatter, Color(0.7, 0.92, 1.0, 1) if shatter else Color(1.0, 0.5, 0.15, 1), shatter)
	_update_hp_bar()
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
	var k := clampf(_death_time / tuning.death_seconds, 0.0, 1.0)
	if _stagger_label != null:
		_stagger_label.visible = false
	for m in _all_mats:
		(m as ShaderMaterial).set_shader_parameter(&"dissolve", k)
	_body.scale = Vector3(1.0 + 0.06 * k, 1.0 - 0.3 * k, 1.0 + 0.06 * k)
	if k >= 1.0:
		if recycler.is_valid():
			recycler.call(self)
		else:
			queue_free()

## Returns a finished/parked caster to its freshly built state (enemy pool reuse).
func reset_for_reuse() -> void:
	state = State.REPOSITION
	alive = true
	last_attack_result = ""
	attacks_started = 0
	attacks_landed = 0
	bolts_fired = 0
	_timer = 0.0
	_cooldown = tuning.first_attack_delay
	_knock_velocity = Vector3.ZERO
	air.reset()
	_air_knock = Vector3.ZERO
	_update_ground_marker()
	_flash = 0.0
	_punch = 0.0
	_punch_amount = 0.0
	_death_time = 0.0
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
	if _body != null:
		_body.scale = Vector3.ONE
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
	var p := global_position + step
	p.y = air.height
	if _arena_radius > 0.0 and Vector2(p.x, p.z).length() > _arena_radius:
		var c := Vector2(p.x, p.z).normalized() * _arena_radius
		p = Vector3(c.x, 0.0, c.y)
	global_position = p

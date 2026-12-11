extends Node3D

signal damaged(result: Dictionary)
signal died
signal issen_performed(kind: String, target: Node)
## A follow-up Issen landed inside the chain window; count >= 2 (chain length so far), kind is the link's Issen kind.
signal issen_chain(count: int, kind: String, target: Node)
## Emitted when a dodge press is refused; reason is "no_charge" (economy spent / lockout).
signal dodge_denied(reason: String)
## slot = new active slot; cancel = switched out of a running action (switch-cancel).
signal weapon_switched(slot: int, def: WeaponDef, cancel: bool)
## The switch key was refused for a reason the HUD should show ("only_one_weapon").
signal weapon_switch_denied(reason: String)
signal loadout_changed(loadout: WeaponLoadout)
signal charge_changed(level: int, ratio: float)
## Structured events for the playtest logger: weapon_switch, weapon_charge_release, grapple, loadout_set.
signal weapon_log(event: String, data: Dictionary)
## Aerial moves for logging / style wiring: launcher, follow_jump, slam_start, slam_land.
signal aerial_event(kind: StringName, data: Dictionary)
## Emitted on touchdown after any air time (jump, launch, knock); fall_speed is the downward speed at impact (m/s).
signal landed(fall_speed: float)

const DODGE_TICKS := 18
## Must exceed the 12-tick Issen cue so a pre-cue (mash-locked) dodge still covers the strike.
const DODGE_INVULN_TICKS := 13
const DODGE_MAX_IN_WINDOW := 3
const DODGE_WINDOW_TICKS := 72
const DODGE_LOCKOUT_TICKS := 30
const DODGE_SPEED := 8.0
const DODGE_COOLDOWN_TICKS := 9
const DASH_WINDOW_TICKS := 9
const PERFECT_GUARD_TICKS := 12
const HITSTUN_TICKS := 15
const POST_HIT_INVULN_TICKS := 24
const INPUT_BUFFER_TICKS := 18
const STARTUP_STEER_FACTOR := 0.3
const GUARD_WALK_FACTOR := 0.35
const RECOVERY_MOVE_CANCEL := 0.8
const KNOCKBACK_SPEED := 4.0
const KNOCKBACK_TICKS := 8
const EDGE_WINDOW_TICKS := 8
const DASH_ACTION_ID := &"dash_attack"
const SWITCH_COOLDOWN_TICKS := 6
const SWITCH_CARRY_TICKS := 24
const BUILTIN_SWORD_MESHES: Array[String] = ["Grip", "Tsuba", "Blade", "BladeEdge"]
const AIM_ASSIST_DEGREES := 60.0
const AIM_ASSIST_RANGE := 3.0
const LUNGE_BLOCK_RANGE := 1.2
const LUNGE_LIGHT_M := 0.5
const LUNGE_HEAVY_M := 0.8
const ISSEN_RANGE := 3.5
const ISSEN_TRUE_TICKS := 12
const ISSEN_DEFLECT_TICKS := 9
const ISSEN_BEHIND_M := 1.5
const ISSEN_ARENA_RADIUS := 11.0
const ISSEN_MASH_TICKS := 15
const ISSEN_DEFLECT_WINDOW_TICKS := 21
const SLOWMO_SCALE := 0.25
const SLOWMO_REAL_SECONDS := 0.25
const ISSEN_TRUE_PAYLOAD := {"damage": 60.0, "posture": 40.0}
const ISSEN_DEFLECT_PAYLOAD := {"damage": 40.0, "posture": 50.0}
## Per-action production tuning (applied to duplicated actions when combat_extras is on).
## [arc_angle_samples, arc_radius, arc_min, arc_max, arc_half_angle_deg, knockback_mps, hitstun_s]
const REACH_PROFILES := {
	&"light_opener": [5, 0.45, 0.8, 2.0, 60.0, 0.6, 0.35],
	&"light_follow": [5, 0.45, 0.8, 2.0, 60.0, 0.6, 0.35],
	&"light_finish": [5, 0.45, 0.8, 2.0, 60.0, 3.5, 0.5],
	&"heavy_neutral": [7, 0.5, 0.8, 2.1, 75.0, 5.0, -1.0],
	&"heavy_finish": [11, 0.5, 0.8, 1.9, 135.0, 5.0, -1.0],
	&"dash_attack": [3, 0.5, 0.8, 2.2, 20.0, 4.0, -1.0],
}

@onready var collector: Node = $PlayerInput
@onready var motor: AshPlayerMotor = $Motor

@export var action_set: Array[CombatAction] = []
@export var action_animation_library: AnimationLibrary
@export var action_opener_id: StringName = &""
@export var action_animation_player_path: NodePath = NodePath("")
@export var target_selector_path: NodePath = NodePath("")
@export var target_candidate_path: NodePath = NodePath("")
@export var target_receiver_path: NodePath = NodePath("")
@export var target_camera_path: NodePath = NodePath("")
@export var max_health := 100.0
## Enables dodge / guard / dash attack / hitstun handling (player_combat.tscn). Labs leave this off.
@export var combat_extras := false
@export var neutral_heavy_id: StringName = &""
## When set (see set_loadout) the player runs one ActionRunner per slot; null keeps the legacy single-moveset path.
@export var weapon_loadout: WeaponLoadout

var health := 100.0
## Per-character stats (apply_character_stats). Defaults equal the DODGE_* / PERFECT_GUARD constants.
var damage_mult := 1.0
var dodge_speed := DODGE_SPEED
var dodge_invuln_ticks := DODGE_INVULN_TICKS
var dodge_max_in_window := DODGE_MAX_IN_WINDOW
var dodge_window_ticks := DODGE_WINDOW_TICKS
var dodge_lockout_ticks := DODGE_LOCKOUT_TICKS
var perfect_guard_bonus_ticks := 0
var post_hit_invuln_ticks := POST_HIT_INVULN_TICKS
## Last Stand (CharacterDef.last_stand_heal): once per wave, begin_wave() re-arms it.
var last_stand_heal := 0.0
var _last_stand_used := false
var _scaled_actions: Dictionary = {}
## Set by the soul director while a manual absorb is committed: rooted, no dodge/guard/attack.
var absorbing := false

var action_runner: ActionRunner
## Launcher / air chain / slam logic (combat_extras only).
var _aerial: AshPlayerAerial
@onready var melee_hitbox: MeleeHitbox = get_node_or_null("MeleeHitbox") as MeleeHitbox
var animation_driver: PlayerAnimationDriver
@onready var _guard_shield: Node3D = get_node_or_null("Motor/GuardShield") as Node3D

var physics_tick := 0
var camera_right := Vector3(0.7071068, 0.0, -0.7071068)
var camera_back := Vector3(0.7071068, 0.0, 0.7071068)
var _target_selector: AshTargetSelector
var _target_candidate: Node
var _target_receiver: HitReceiver
var _target_snapshot: Dictionary = {}
var _target_available := false
var _latched_facing_instance := 0
var _logged_lock_id := 0
var _target_camera: Node
var _target_candidates: Array = []
var _target_roster_key := ""
var _dead := false
var _dodge_left := 0
var _dodge_age := 0
var _dodge_dir := Vector3.FORWARD
var _dodge_end_tick := -1000
var _dodge_ready_tick := 0
var _guarding := false
var _guard_start_tick := -1000
var _hitstun_left := 0
var _knock_dir := Vector3.ZERO
var _dash_dir := Vector3.FORWARD
var _invuln_left := 0
var _guard_facing := Vector3.ZERO
var _hit_instance_id := -1
var _dodge_starts: Array[int] = []
var _dodge_lockout_until := 0
var _denied_press_tick := -1000
var _dodge_buffer_tick := -1000
var _dash_lock_until := 0
var _lunge_instance := -1
var _lunge_dir := Vector3.ZERO
var _lunge_speed := 0.0
var _issen_left := 0
var _issen_total := 0
var _issen_kind := ""
var _issen_target: Node
var _chain_count := 0
var _chain_until_tick := -1000
var _chain_targets: Array[int] = []
var _issen_from := Vector3.ZERO
var _issen_to := Vector3.ZERO
var _issen_face := Vector3.ZERO
var _last_dodge_press_tick := -1000
var _cue_state: Dictionary = {}
var _deflect_until_tick := -1000
var _deflect_target: Node
var _slowmo_token := 0
var _slowmo_active := false
var _slots: Array = []  # aligned with weapon_loadout.slots: Dictionary {def, actions, runner, rig, offhand} or null
var _active_slot := 0
var _last_switch_tick := -1000
var _switch_buffer_tick := -1000
var _carry_step := 0
var _carry_until := -1000
var _carry_pending: StringName = &""
var _charge_frozen := false
var _charge_ticks := 0
var _charge_level := 0
var _grapple_instance := -1
var _zip_left := 0
var _zip_total := 0
var _zip_from := Vector3.ZERO
var _zip_to := Vector3.ZERO
var _zip_target: Node
var _swap_flick: CPUParticles3D
var _offhand_mount: Node3D

func _ready() -> void:
	collector.auto_advance = false
	if combat_extras:
		_tune_actions_for_combat()
		if not action_set.is_empty():
			action_set = AshAerialMoveset.augment(action_set, action_animation_library, action_opener_id, neutral_heavy_id)
		_aerial = AshPlayerAerial.new(self)
	if not action_set.is_empty() or action_animation_library != null or action_opener_id != &"":
		action_runner = ActionRunner.new()
		action_runner.configure(action_set, action_animation_library, action_opener_id)
		action_runner.neutral_heavy_id = neutral_heavy_id
		AshAerialMoveset.configure_runner(action_runner)
		if combat_extras:
			action_runner.buffer_ticks = INPUT_BUFFER_TICKS
	var animation_player := get_node_or_null(action_animation_player_path) as AnimationPlayer
	if animation_player != null and action_animation_library != null:
		animation_driver = PlayerAnimationDriver.new()
		add_child(animation_driver)
		animation_driver.configure(animation_player, action_animation_library, action_set)
	health = max_health
	_configure_optional_targeting()
	if weapon_loadout != null and combat_extras:
		var preset := weapon_loadout
		weapon_loadout = null
		set_loadout(preset)

func _exit_tree() -> void:
	_restore_time_scale()

## Duplicates actions (shared resources stay untouched for labs/tests) with arc reach + knockback.
func _tune_actions_for_combat() -> void:
	action_set = _tune_actions(action_set, {})

func _tune_actions(source: Array[CombatAction], profiles: Dictionary) -> Array[CombatAction]:
	var tuned: Array[CombatAction] = []
	for action in source:
		var profile: Array = profiles.get(action.action_id, REACH_PROFILES.get(action.action_id, []))
		if profile.is_empty():
			tuned.append(action)
			continue
		var copy := action.duplicate() as CombatAction
		copy.arc_angle_samples = int(profile[0])
		copy.arc_radius = float(profile[1])
		copy.arc_min_distance = float(profile[2])
		copy.arc_max_distance = float(profile[3])
		copy.arc_half_angle_degrees = float(profile[4])
		var data := action.payload.duplicate()
		data[&"knockback_speed_mps"] = float(profile[5])
		if float(profile[6]) >= 0.0:
			data[&"hitstun_seconds"] = float(profile[6])
		copy.payload = data
		tuned.append(copy)
	return tuned

## Reads a CharacterDef's combat numbers (called by CharacterRegistry.apply_to at spawn).
func apply_character_stats(def: CharacterDef) -> void:
	if def == null:
		return
	def = SkillRuntime.character_def(def)
	max_health = def.max_health
	health = max_health
	motor.locomotion_speed = def.move_speed_mps
	dodge_speed = def.dodge_distance_m / (float(DODGE_TICKS) / 60.0)
	dodge_invuln_ticks = def.dodge_invuln_ticks
	dodge_max_in_window = def.dodge_charges
	dodge_window_ticks = def.dodge_window_ticks
	dodge_lockout_ticks = def.dodge_lockout_ticks
	perfect_guard_bonus_ticks = def.perfect_guard_ticks - PERFECT_GUARD_TICKS
	damage_mult = def.damage_mult
	post_hit_invuln_ticks = def.post_hit_invuln_ticks
	last_stand_heal = def.last_stand_heal
	_scaled_actions.clear()

## Outgoing-damage multiplier: one cached payload copy per action (identity when damage_mult is 1).
func _scaled(action: CombatAction) -> CombatAction:
	if action == null or is_equal_approx(damage_mult, 1.0):
		return action
	var key := action.get_instance_id()
	var entry: Array = _scaled_actions.get(key, [])
	if entry.is_empty() or entry[0] != action:
		var copy := action.duplicate() as CombatAction
		var data := action.payload.duplicate()
		data[&"damage"] = float(data.get(&"damage", 0.0)) * damage_mult
		copy.payload = data
		entry = [action, copy]
		_scaled_actions[key] = entry
	return entry[1] as CombatAction

func _physics_process(delta: float) -> void:
	physics_tick += 1
	collector.advance_collector_ticks()
	if combat_extras:
		_physics_combat(delta)
		return
	motor.step_motor(delta, physics_tick, collector.get_direction(), camera_right, camera_back)
	_target_available = _step_optional_targeting()
	if action_runner != null:
		var held := melee_hitbox != null and melee_hitbox.is_feedback_held()
		if held:
			melee_hitbox.skip_held_step()
		else:
			var snapshot := action_runner.step(physics_tick, motor.is_on_floor(), collector, _target_available)
			if melee_hitbox != null:
				var action: CombatAction = action_runner.current_action
				melee_hitbox.step_hit(_scaled(action), snapshot, motor.global_position, _facing_for_instance(action, snapshot))
	if animation_driver != null and (melee_hitbox == null or not melee_hitbox.is_feedback_held()):
		animation_driver.update(action_runner.snapshot() if action_runner != null else {}, horizontal_speed(motor.velocity))

static func horizontal_speed(velocity: Vector3) -> float:
	return Vector2(velocity.x, velocity.z).length()

func reset_player() -> void:
	physics_tick = maxi(physics_tick, motor.last_step_tick)
	collector.reset_input()
	motor.reset_motion()
	for slot in _slots:
		if slot != null:
			(slot.runner as ActionRunner).reset("player_reset")
	if action_runner != null:
		action_runner.reset("player_reset", collector)
	if melee_hitbox != null:
		melee_hitbox.reset()
	if _target_selector != null:
		_target_selector.reset_selection()
	_target_snapshot = {}
	_target_available = false
	_latched_facing_instance = 0
	health = max_health
	_dead = false
	_clear_combat_state()
	_restore_time_scale()
	if combat_extras and melee_hitbox != null:
		melee_hitbox.reset()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if is_physics_processing() and has_node("Motor"):
			motor.velocity.x = 0.0
			motor.velocity.z = 0.0
			if action_runner != null:
				action_runner.interrupt("focus_lost", collector)
			if melee_hitbox != null:
				melee_hitbox.reset()
			if _target_selector != null:
				_target_selector.reset_selection()
			_target_snapshot = {}
			_target_available = false
			_latched_facing_instance = 0
			_clear_combat_state()

func _configure_optional_targeting() -> void:
	if target_selector_path.is_empty() or target_candidate_path.is_empty() or target_camera_path.is_empty():
		return
	var selector := get_node_or_null(target_selector_path) as AshTargetSelector
	var candidate := get_node_or_null(target_candidate_path)
	var camera := get_node_or_null(target_camera_path)
	if selector == null or candidate == null or camera == null:
		return
	var receiver := get_node_or_null(target_receiver_path) as HitReceiver if not target_receiver_path.is_empty() else candidate.get_node_or_null("HitReceiver") as HitReceiver
	if receiver == null:
		return
	_target_candidate = candidate
	_target_receiver = receiver
	configure_targeting(selector, camera, [candidate])

## Multi-target setup. Candidates are AshTargetCandidate nodes with a child "HitReceiver".
func configure_targeting(selector: AshTargetSelector, camera: Node, candidates: Array) -> void:
	_target_selector = selector
	_target_camera = camera
	_target_candidates = candidates.duplicate()
	_target_roster_key = ""
	_target_snapshot = {}
	_target_available = false
	_sync_target_roster(true)

func set_target_candidates(candidates: Array) -> void:
	_target_candidates = candidates.duplicate()
	_sync_target_roster(false)

func _valid_candidates() -> Array:
	var result: Array = []
	for candidate in _target_candidates:
		if is_instance_valid(candidate) and candidate is Node:
			result.append(candidate)
	return result

func _sync_target_roster(force: bool) -> void:
	if _target_selector == null or _target_camera == null:
		return
	var valid := _valid_candidates()
	var ids: Array[int] = []
	for candidate in valid:
		ids.append((candidate as Object).get_instance_id())
	ids.sort()
	var key := str(ids)
	if not force and key == _target_roster_key:
		return
	_target_roster_key = key
	if force:
		_target_selector.configure(motor, _target_camera, valid)
	else:
		_target_selector.update_roster(valid)

func _find_candidate(stable_id: int) -> Node:
	for candidate in _target_candidates:
		if is_instance_valid(candidate) and candidate is Node and int(candidate.get("stable_id")) == stable_id:
			return candidate
	return null

func _step_optional_targeting() -> bool:
	if _target_selector == null:
		_target_snapshot = {}
		return false
	var commands: Array[StringName] = []
	if not _dead:
		while _consume_edge(&"target_lock"):
			commands.append(&"target_lock")
		while _consume_edge(&"target_switch"):
			commands.append(&"target_switch")
	_target_snapshot = _target_selector.step_selection(physics_tick, motor.facing, commands)
	_log_lock_change(int(_target_snapshot.get("locked_id", 0)), String(_target_snapshot.get("reason", "")))
	var selected_id := int(_target_snapshot.get("selected_id", 0))
	if selected_id <= 0:
		return false
	var candidate := _find_candidate(selected_id)
	if candidate == null or not bool(candidate.get("alive")) or not bool(candidate.get("enabled")):
		return false
	var receiver: HitReceiver = _target_receiver if candidate == _target_candidate and is_instance_valid(_target_receiver) else candidate.get_node_or_null("HitReceiver") as HitReceiver
	if not is_instance_valid(receiver) or receiver.receiver_id != selected_id or not receiver.is_alive():
		_target_selector.reset_selection()
		_target_snapshot = {}
		return false
	return true

## Playtest event `target_lock`: state on/off/switch with the locked enemy id.
func _log_lock_change(locked_id: int, reason: String) -> void:
	if locked_id == _logged_lock_id:
		return
	var state := "on" if _logged_lock_id == 0 else ("off" if locked_id == 0 else "switch")
	var data := {"state": state, "id": locked_id if locked_id > 0 else _logged_lock_id, "reason": reason}
	_logged_lock_id = locked_id
	weapon_log.emit("target_lock", data)

func _facing_for_instance(action: CombatAction, snapshot: Dictionary) -> Vector3:
	var raw := _horizontal_facing(motor.facing)
	var instance := int(snapshot.get("instance_id", 0))
	if instance <= 0 or instance == _latched_facing_instance:
		return raw
	_latched_facing_instance = instance
	if combat_extras:
		return _combat_aim_and_lunge(action, instance, raw)
	if action == null or not _target_available or action.max_correction_degrees <= 0.0 or not _turn_window_open(action, float(snapshot.get("elapsed_seconds", 0.0))):
		return raw
	var resolved := _target_snapshot.get("resolved_aim", raw) as Vector3
	resolved = _horizontal_facing(resolved)
	var maximum := deg_to_rad(minf(action.max_correction_degrees, 15.0))
	var angle := acos(clampf(raw.dot(resolved), -1.0, 1.0))
	if angle <= maximum:
		return resolved
	var direction := signf(Vector3.UP.dot(raw.cross(resolved)))
	return raw.rotated(Vector3.UP, direction * maximum).normalized() if not is_zero_approx(direction) else raw

func _combat_aim_and_lunge(action: CombatAction, instance: int, raw: Vector3) -> Vector3:
	_lunge_speed = 0.0
	if action == null or action.action_id == _dash_id() or action.movement_distance_m > 0.0:
		return raw
	var facing := raw
	var best: Node3D = null
	var best_d := INF
	var near_block := false
	var max_angle := deg_to_rad(AIM_ASSIST_DEGREES)
	for candidate in _valid_candidates():
		var c := candidate as Node3D
		if c == null or not bool(c.get("alive")) or not bool(c.get("enabled")):
			continue
		var to := c.global_position - motor.global_position
		to.y = 0.0
		var d := to.length()
		if d < LUNGE_BLOCK_RANGE:
			near_block = true
		if d > AIM_ASSIST_RANGE or d < 0.05:
			continue
		if acos(clampf(raw.dot(to / d), -1.0, 1.0)) > max_angle:
			continue
		if d < best_d:
			best_d = d
			best = c
	var locked := _locked_candidate()
	if locked != null:
		best = locked
	if best != null:
		var dir := best.global_position - motor.global_position
		dir.y = 0.0
		facing = dir.normalized()
		motor.facing = facing
	var role := WeaponDef.swing_role(action)
	var lunge := LUNGE_LIGHT_M if role == &"light" else (LUNGE_HEAVY_M if role == &"heavy" else 0.0)
	if lunge > 0.0 and not near_block:
		_lunge_instance = instance
		_lunge_dir = facing
		_lunge_speed = lunge / maxf(action.startup_seconds - 1.0 / 60.0, 0.02)
	return facing

## Hard-locked live candidate, or null.
func _locked_candidate() -> Node3D:
	var locked_id := int(_target_snapshot.get("locked_id", 0))
	if locked_id <= 0:
		return null
	var c := _find_candidate(locked_id) as Node3D
	return c if c != null and bool(c.get("alive")) and bool(c.get("enabled")) else null

## Direction for a released charge: held stick, else locked target, else current facing.
func _release_facing() -> Vector3:
	var dir := _world_direction()
	if dir.length_squared() > 0.000001:
		return dir.normalized()
	var locked := _locked_candidate()
	if locked != null:
		var to := locked.global_position - motor.global_position
		to.y = 0.0
		if to.length_squared() > 0.000001:
			return to.normalized()
	return _horizontal_facing(motor.facing)

func _turn_window_open(action: CombatAction, elapsed: float) -> bool:
	var sampled := Vector2(elapsed, 0.0).x
	for window in action.turn_windows:
		if sampled >= window.x and sampled < window.y:
			return true
	return false

func _horizontal_facing(value: Vector3) -> Vector3:
	var planar := Vector3(value.x, 0.0, value.z)
	return planar.normalized() if planar.is_finite() and planar.length_squared() > 0.000001 else Vector3.FORWARD

# ---------------------------------------------------------------- combat extras

func is_dead() -> bool:
	return _dead

func is_guarding() -> bool:
	return _guarding

## Presentation hooks (read-only): true from a dedicated jump until landing.
func is_jumping() -> bool:
	return _aerial != null and _aerial.jumping

func is_airborne() -> bool:
	return _aerial != null and _aerial.airborne

func vertical_velocity() -> float:
	return motor.velocity.y

func is_dodging() -> bool:
	return _dodge_left > 0

func get_state_label() -> String:
	if _dead:
		return "dead"
	if _hitstun_left > 0:
		return "hitstun"
	if _issen_left > 0:
		return "issen"
	if _zip_left > 0:
		return "zip"
	if _dodge_left > 0:
		return "dodge"
	if _guarding:
		return "guard"
	if _aerial != null and _aerial.slam_active:
		return "slam"
	if action_runner != null and action_runner.current_action != null:
		return "attack:%s" % String(action_runner.current_action_id)
	if _aerial != null and _aerial.airborne:
		return "air"
	return "move" if horizontal_speed(motor.velocity) > 0.1 else "idle"

## attack: {damage: float, attacker_position: Vector3, attacker_id: int}
## Returns "hit", "guard", "perfect_guard", "dodge" or "ignored" (when dead).
func receive_enemy_attack(attack: Dictionary) -> String:
	if _dead:
		return "ignored"
	var damage := maxf(float(attack.get("damage", 0.0)), 0.0)
	var attacker_position: Vector3 = attack.get("attacker_position", Vector3.INF) if attack.get("attacker_position") is Vector3 else Vector3.INF
	var outcome := "hit"
	var unblockable := bool(attack.get("unblockable", false))
	if _issen_left > 0 or _zip_left > 0:
		outcome = "invulnerable"
	elif _dodge_left > 0 and _dodge_age <= dodge_invuln_ticks:
		outcome = "dodge"
	elif _guarding and not unblockable and _is_frontal(attacker_position):
		outcome = "perfect_guard" if physics_tick - _guard_start_tick <= _perfect_guard_ticks() else "guard"
		if outcome == "perfect_guard":
			_deflect_until_tick = physics_tick + ISSEN_DEFLECT_WINDOW_TICKS
			_deflect_target = _find_attacker(attack, attacker_position)
			_try_last_stand()
	elif _invuln_left > 0:
		outcome = "invulnerable"
	var applied := damage if outcome == "hit" else 0.0
	if outcome == "guard":
		var chip := _guard_chip_fraction()
		if chip > 0.0 and health > 1.0:
			applied = minf(damage * chip, health - 1.0)
			health -= applied
	if outcome == "hit":
		health = maxf(health - damage, 0.0)
		_clear_combat_state()
		_runner_reset("hit")
		_hitstun_left = HITSTUN_TICKS
		_invuln_left = HITSTUN_TICKS + post_hit_invuln_ticks
		var away := motor.global_position - attacker_position if attacker_position.is_finite() else -motor.facing
		away.y = 0.0
		_knock_dir = away.normalized() if away.length_squared() > 0.000001 else -motor.facing
	var result := {"outcome": outcome, "damage": applied, "raw_damage": damage, "attacker_id": int(attack.get("attacker_id", 0)), "attack": String(attack.get("attack", "")), "unblockable": unblockable, "attacker_position": attacker_position, "health": health, "max_health": max_health, "tick": physics_tick}
	damaged.emit(result)
	if outcome == "hit" and health <= 0.0:
		_dead = true
		_hitstun_left = 0
		_invuln_left = 0
		_restore_time_scale()
		died.emit()
	return outcome

## Wave start: re-arms once-per-wave rules (Last Stand).
func begin_wave() -> void:
	_last_stand_used = false

func _try_last_stand() -> void:
	if last_stand_heal <= 0.0 or _last_stand_used or health >= max_health * 0.25:
		return
	_last_stand_used = true
	health = minf(health + last_stand_heal, max_health)

func _is_frontal(attacker_position: Vector3) -> bool:
	if not attacker_position.is_finite():
		return false
	var to_attacker := attacker_position - motor.global_position
	to_attacker.y = 0.0
	if to_attacker.length_squared() < 0.000001:
		return true
	return _horizontal_facing(motor.facing).dot(to_attacker.normalized()) > 0.0

func _clear_combat_state() -> void:
	_dodge_left = 0
	_dodge_age = 0
	_dodge_end_tick = -1000
	_dodge_ready_tick = 0
	_guarding = false
	_guard_start_tick = -1000
	_hitstun_left = 0
	_invuln_left = 0
	_guard_facing = Vector3.ZERO
	_knock_dir = Vector3.ZERO
	_hit_instance_id = -1
	_dodge_starts.clear()
	_dodge_lockout_until = 0
	_dodge_buffer_tick = -1000
	_dash_lock_until = 0
	_lunge_speed = 0.0
	_issen_left = 0
	_issen_target = null
	_chain_reset()
	_deflect_until_tick = -1000
	_deflect_target = null
	_zip_left = 0
	_zip_target = null
	if _aerial != null:
		_aerial.reset_air_state()
	_switch_buffer_tick = -1000
	_carry_step = 0
	_carry_pending = &""
	_reset_charge_state()

func _runner_reset(reason: String) -> void:
	_reset_charge_state()
	if action_runner != null:
		action_runner.reset(reason, collector)
	if melee_hitbox != null:
		melee_hitbox.reset()

func _world_direction() -> Vector3:
	var intent: Vector2 = collector.get_direction().limit_length(1.0)
	var world := camera_right * intent.x + camera_back * intent.y
	world.y = 0.0
	return world.limit_length(1.0)

func _consume_edge(action: StringName) -> bool:
	var tick := int(collector.get("collector_tick"))
	return not collector.consume_edge(action, "pressed", tick - EDGE_WINDOW_TICKS, tick).is_empty()

## Startup + active are committed. Recovery opens to dodge/guard at a hit or whiff cancel point.
func _can_interrupt_action() -> bool:
	if action_runner == null or action_runner.current_action == null or _charge_frozen:
		return true
	var snap := action_runner.snapshot()
	var phase := String(snap.get("phase", "neutral"))
	if phase == "neutral" or phase == "terminal":
		return true
	if phase != "recovery":
		return false
	var action: CombatAction = action_runner.current_action
	var elapsed := float(action_runner.elapsed_ticks) / float(ActionRunner.TICKS_PER_SECOND)
	var active_end := action.startup_seconds + action.active_seconds
	if _hit_instance_id == int(snap.get("instance_id", 0)):
		return elapsed >= active_end + action.hit_cancel_delay - 1e-6
	if not action.whiff_cancelable:
		return false
	return elapsed >= active_end + action.recovery_seconds * action.whiff_cancel_fraction - 1e-6

func is_committed() -> bool:
	if action_runner == null or action_runner.current_action == null or _charge_frozen:
		return false
	var phase := String(action_runner.snapshot().get("phase", "neutral"))
	return phase == "startup" or phase == "active"

## Returns one spent dodge charge (character passives). False when nothing was spent.
func refund_dodge_charge() -> bool:
	if _dodge_starts.is_empty():
		return false
	_dodge_starts.pop_back()
	_dodge_lockout_until = 0
	_dodge_ready_tick = mini(_dodge_ready_tick, physics_tick)
	return true

## Grants at least `ticks` of invulnerability (character abilities such as a blink).
func grant_invulnerability(ticks: int) -> void:
	_invuln_left = maxi(_invuln_left, ticks)

func _dodge_charges() -> int:
	if physics_tick < _dodge_lockout_until:
		return 0
	var used := 0
	for start in _dodge_starts:
		if physics_tick - start < dodge_window_ticks:
			used += 1
	return maxi(dodge_max_in_window - used, 0)

func _dodge_allowed() -> bool:
	return motor.is_on_floor() and _dodge_left == 0 and _hitstun_left == 0 and not _dead and physics_tick >= _dodge_ready_tick and _dodge_charges() > 0 and _can_interrupt_action()

## Returns true when at least one fresh dodge press was consumed this tick.
func _pull_dodge_buffer() -> bool:
	var fresh := false
	while _consume_edge(&"dodge"):
		_dodge_buffer_tick = physics_tick
		_last_dodge_press_tick = physics_tick
		fresh = true
	return fresh

## Emits dodge_denied once per press when a buffered dodge cannot start for lack of charges.
func _check_dodge_denied() -> void:
	if _dead or _dodge_left > 0 or not _dodge_buffered() or _dodge_charges() > 0:
		return
	if _denied_press_tick == _last_dodge_press_tick:
		return
	_denied_press_tick = _last_dodge_press_tick
	dodge_denied.emit("no_charge")

func _dodge_buffered() -> bool:
	return physics_tick - _dodge_buffer_tick <= INPUT_BUFFER_TICKS

func _physics_combat(delta: float) -> void:
	if _aerial != null:
		_aerial.pre_tick()
	var dir := _world_direction()
	var request: Dictionary = {}
	var free := false
	if _invuln_left > 0:
		_invuln_left -= 1
	_track_threat_cues()
	if _dead:
		collector.reset_input()
		_runner_reset("dead")
		request = {"velocity": Vector3.ZERO}
	elif _hitstun_left > 0:
		_drain_edges()
		_dodge_buffer_tick = -1000
		_switch_buffer_tick = -1000
		_runner_reset("hitstun")
		var age := HITSTUN_TICKS - _hitstun_left
		_hitstun_left -= 1
		request = {"velocity": _knock_dir * KNOCKBACK_SPEED if age < KNOCKBACK_TICKS else Vector3.ZERO}
	elif absorbing:
		_drain_edges()
		_dodge_buffer_tick = -1000
		request = {"velocity": Vector3.ZERO}
	else:
		request = _decide_request(dir)
		free = _dodge_left == 0 and not _guarding and _issen_left == 0 and _zip_left == 0
		if free and melee_hitbox != null and melee_hitbox.is_feedback_held():
			request = {"velocity": Vector3.ZERO}
	motor.step_motor(delta, physics_tick, collector.get_direction() if not _dead else Vector2.ZERO, camera_right, camera_back, request)
	motor.rotation.y = atan2(-motor.facing.x, -motor.facing.z)
	if _aerial != null:
		_aerial.after_motor_step()
	if _guard_shield != null:
		_guard_shield.visible = _guarding
	_target_available = _step_optional_targeting() if not _dead else false
	if free and action_runner != null:
		if melee_hitbox != null and melee_hitbox.is_feedback_held():
			action_runner.buffer_inputs(collector)
			melee_hitbox.skip_held_step()
		else:
			_try_carry()
			var snapshot := action_runner.step(physics_tick, motor.is_on_floor(), collector, _target_available)
			if _def() != null:
				snapshot = _step_charge(snapshot)
			if melee_hitbox != null:
				var action: CombatAction = action_runner.current_action
				var events := melee_hitbox.step_hit(_scaled(action), snapshot, motor.global_position, _facing_for_instance(action, snapshot))
				if not events.is_empty():
					_hit_instance_id = int(snapshot.get("instance_id", 0))
					if action != null and action.action_id == _dash_id():
						_dash_lock_until = 0
					if _aerial != null:
						_aerial.on_hit_events(action, events)
					_after_hit_events(action, snapshot, events)
			_notify_rigs_action(snapshot)
	elif action_runner != null and not _dead and _hitstun_left == 0:
		_runner_reset("busy")
	if animation_driver != null and (melee_hitbox == null or not melee_hitbox.is_feedback_held()):
		animation_driver.update(action_runner.snapshot() if action_runner != null else {}, horizontal_speed(motor.velocity))

func _drain_edges() -> void:
	for action in [&"dodge", &"attack", &"heavy_attack", &"weapon_switch", &"jump"]:
		while _consume_edge(action):
			pass

func _decide_request(dir: Vector3) -> Dictionary:
	var grounded := motor.is_on_floor()
	var tick := physics_tick
	var fresh_dodge := _pull_dodge_buffer()
	_pull_switch_buffer()
	if _issen_left > 0:
		return _issen_step()
	if _zip_left > 0:
		return _zip_step()
	if _deflect_ready() and _consume_edge(&"attack"):
		var def := _def()
		if def != null and def.deflect_mode == &"counter_action" and action_runner != null and action_runner.has_action(def.deflect_counter_action_id):
			_start_counter(def)
			return _action_request(dir)
		_start_issen("deflect", _deflect_target)
		return _issen_step()
	_step_switch()
	if fresh_dodge and grounded and _dodge_left == 0 and not is_committed():
		var threat := _issen_candidate()
		if threat != null:
			_dodge_buffer_tick = -1000
			_start_issen("true", threat)
			return _issen_step()
	if _dodge_left > 0:
		if _dash_available() and _consume_edge(&"attack"):
			var carried := _dodge_dir
			_end_dodge()
			_start_dash(dir if dir != Vector3.ZERO else carried)
		else:
			return _dodge_step()
	elif grounded:
		_check_dodge_denied()
		if _dodge_buffered() and _dodge_allowed():
			_dodge_buffer_tick = -1000
			_start_dodge(dir)
			return _dodge_step()
		if tick - _dodge_end_tick <= DASH_WINDOW_TICKS and (action_runner == null or action_runner.current_action == null) and _dash_available() and _consume_edge(&"attack"):
			_dodge_end_tick = -1000
			_start_dash(dir if dir != Vector3.ZERO else _dodge_dir)
	if _aerial != null:
		var aerial_request: Variant = _aerial.decide(dir)
		if aerial_request != null:
			return aerial_request
	var wants_guard: bool = grounded and bool(collector.get_held(&"guard")) and _can_interrupt_action()
	if wants_guard:
		if not _guarding:
			_guarding = true
			_guard_start_tick = tick
			_runner_reset("guard")
		_guard_facing = _guard_face_direction()
		var guard_request := {"velocity": dir * motor.locomotion_speed * _guard_walk_factor()}
		if _guard_facing != Vector3.ZERO:
			guard_request["facing"] = _guard_facing
		return guard_request
	_guarding = false
	_guard_facing = Vector3.ZERO
	return _action_request(dir)

func _dash_available() -> bool:
	return action_runner != null and action_runner.has_action(_dash_id()) and physics_tick >= _dash_lock_until

func _start_dodge(dir: Vector3) -> void:
	_dodge_dir = dir.normalized() if dir.length_squared() > 0.000001 else _horizontal_facing(motor.facing)
	_dodge_left = DODGE_TICKS
	_dodge_age = 0
	_guarding = false
	_dodge_starts.append(physics_tick)
	while _dodge_starts.size() > dodge_max_in_window:
		_dodge_starts.pop_front()
	_runner_reset("dodge")

func _dodge_step() -> Dictionary:
	_dodge_age += 1
	_dodge_left -= 1
	if _dodge_left <= 0:
		_end_dodge()
	return {"velocity": _dodge_dir * dodge_speed, "facing": _dodge_dir}

func _end_dodge() -> void:
	_dodge_left = 0
	_dodge_end_tick = physics_tick
	_dodge_ready_tick = physics_tick + DODGE_COOLDOWN_TICKS
	if _dodge_charges() == 0:
		_dodge_lockout_until = physics_tick + dodge_lockout_ticks

func _start_dash(dir: Vector3) -> void:
	_dash_dir = dir.normalized() if dir.length_squared() > 0.000001 else _horizontal_facing(motor.facing)
	_runner_reset("dash")
	action_runner.force_start(_dash_id())
	var dash: CombatAction = action_runner.current_action
	_dash_lock_until = physics_tick + int(ceil((dash.startup_seconds + dash.active_seconds + dash.recovery_seconds) * ActionRunner.TICKS_PER_SECOND))
	motor.facing = _dash_dir

func _action_request(dir: Vector3) -> Dictionary:
	if action_runner == null or action_runner.current_action == null:
		return {}
	var action: CombatAction = action_runner.current_action
	var elapsed := float(action_runner.elapsed_ticks) / float(ActionRunner.TICKS_PER_SECOND)
	var span := action.startup_seconds + action.active_seconds
	if action.movement_distance_m > 0.0 and span > 0.0:
		if elapsed < span - 1e-6:
			return {"velocity": _dash_dir * (action.movement_distance_m / span), "facing": _dash_dir}
		return {}
	var phase := String(action_runner.snapshot().get("phase", "neutral"))
	if phase == "startup":
		if _charge_frozen:
			return {"velocity": Vector3.ZERO, "facing": dir.normalized()} if dir != Vector3.ZERO else {"velocity": Vector3.ZERO}
		if _lunge_speed > 0.0 and action_runner.instance_id == _lunge_instance:
			return {"velocity": _lunge_dir * _lunge_speed}
		if dir == Vector3.ZERO:
			return {"velocity": Vector3.ZERO}
		return {"velocity": dir * motor.locomotion_speed * STARTUP_STEER_FACTOR, "facing": dir}
	if phase == "active":
		return {"velocity": Vector3.ZERO}
	if phase == "recovery" and dir != Vector3.ZERO and action_runner.buffer_ticks > 0 and action_runner.get_buffered_action() == &"":
		var rec_start := action.startup_seconds + action.active_seconds
		if elapsed >= rec_start + action.recovery_seconds * RECOVERY_MOVE_CANCEL:
			action_runner.reset("move_cancel", collector)
	return {}

## Current target if live, otherwise the nearest live candidate; ZERO when none.
func _guard_face_direction() -> Vector3:
	var best: Node3D = null
	var selected_id := int(_target_snapshot.get("selected_id", 0))
	if selected_id > 0:
		var picked := _find_candidate(selected_id) as Node3D
		if picked != null and bool(picked.get("alive")) and bool(picked.get("enabled")):
			best = picked
	if best == null:
		var best_d := INF
		for candidate in _valid_candidates():
			var c := candidate as Node3D
			if c == null or not bool(c.get("alive")) or not bool(c.get("enabled")):
				continue
			var d := c.global_position.distance_squared_to(motor.global_position)
			if d < best_d:
				best_d = d
				best = c
	if best == null:
		return Vector3.ZERO
	var to := best.global_position - motor.global_position
	to.y = 0.0
	return to.normalized() if to.length_squared() > 0.000001 else Vector3.ZERO

func get_feedback_state() -> Dictionary:
	var dodge_invuln := _dodge_left > 0 and _dodge_age <= dodge_invuln_ticks
	var buffered := ""
	if action_runner != null:
		buffered = String(action_runner.get_buffered_action())
	return {"issen_ready": _issen_ready(), "invulnerable": _invuln_left > 0 or dodge_invuln or _issen_left > 0, "buffered_input": buffered, "guard_facing": _guard_facing, "committed": is_committed(), "cancel_ready": _dodge_allowed(), "dodge_charges": _dodge_charges(), "dodge_max": dodge_max_in_window, "weapon_id": String(_def().id) if _def() != null else "katana", "weapon_slot": _active_slot, "switch_ready": _slot_count() >= 2 and _switch_legal(), "charge_level": _charge_level, "airborne": _aerial != null and _aerial.airborne, "air_height": _aerial.height() if _aerial != null else 0.0}

# ---------------------------------------------------------------- weapons

func _def() -> WeaponDef:
	if _slots.is_empty() or _active_slot < 0 or _active_slot >= _slots.size() or _slots[_active_slot] == null:
		return null
	return (_slots[_active_slot] as Dictionary).def as WeaponDef

## True when nothing is in progress: safe moment to swap the whole loadout.
func is_neutral() -> bool:
	return not _dead and _hitstun_left == 0 and _dodge_left == 0 and _issen_left == 0 and _zip_left == 0 and not _guarding and (action_runner == null or action_runner.current_action == null)

func active_weapon() -> WeaponDef:
	return _def()

func _slot_count() -> int:
	var count := 0
	for slot in _slots:
		if slot != null:
			count += 1
	return count

func _dash_id() -> StringName:
	var def := _def()
	return def.dash_action_id if def != null else DASH_ACTION_ID

func _perfect_guard_ticks() -> int:
	var def := _def()
	return (def.perfect_guard_ticks if def != null else PERFECT_GUARD_TICKS) + perfect_guard_bonus_ticks

func _guard_chip_fraction() -> float:
	var def := _def()
	return def.guard_chip if def != null else 0.0

func _guard_walk_factor() -> float:
	var def := _def()
	return def.guard_walk_factor if def != null else GUARD_WALK_FACTOR

func _issen_range() -> float:
	var def := _def()
	return def.issen_range_m if def != null else ISSEN_RANGE

func _issen_payload(kind: String) -> Dictionary:
	var def := _def()
	if def != null:
		var custom: Dictionary = def.issen_true_payload if kind == "true" else def.issen_deflect_payload
		if not custom.is_empty():
			return custom.duplicate()
	return (ISSEN_TRUE_PAYLOAD if kind == "true" else ISSEN_DEFLECT_PAYLOAD).duplicate()

## Installs a loadout: builds one runner + tuned action list + rig per slot and activates loadout.active.
## Returns false when the loadout has no weapon at all. Safe to call again (the old rigs are removed).
func set_loadout(loadout: WeaponLoadout) -> bool:
	if loadout == null:
		return false
	var first := -1
	for i in loadout.slots.size():
		if loadout.slots[i] != null:
			first = i
			break
	if first < 0:
		return false
	_teardown_slots()
	weapon_loadout = loadout
	if loadout.active_def() == null:
		loadout.active = first
	for def in loadout.slots:
		_slots.append(_build_slot(def) if def != null else null)
	_active_slot = loadout.active
	_ensure_swap_flick()
	_runner_reset("loadout")
	_hit_instance_id = -1
	_latched_facing_instance = 0
	_carry_step = 0
	_carry_pending = &""
	_switch_buffer_tick = -1000
	_activate_slot(_active_slot)
	loadout_changed.emit(loadout)
	weapon_log.emit("loadout_set", {"slots": loadout.ids()})
	return true

func _teardown_slots() -> void:
	# Stop the clips first: they target the rig nodes that are about to be removed (else "couldn't resolve track" warnings).
	var clip_player := get_node_or_null(action_animation_player_path) as AnimationPlayer
	if clip_player != null:
		clip_player.stop()
		if clip_player.has_animation_library(&""):
			clip_player.remove_animation_library(&"")  # _apply_library re-adds the new weapon's library
		clip_player.clear_caches()
	for slot in _slots:
		if slot == null:
			continue
		for key in ["rig", "offhand"]:
			var node: Node = slot.get(key)
			if is_instance_valid(node):
				if node is WeaponRig:
					(node as WeaponRig).on_unequipped()
				if node.get_parent() != null:
					node.get_parent().remove_child(node)
				node.queue_free()
	_slots.clear()
	_active_slot = 0

func _build_slot(def: WeaponDef) -> Dictionary:
	def = SkillRuntime.weapon_def(def)
	var tuned := WeaponActionTuning.apply(def, AshAerialMoveset.augment(_tune_actions(def.actions, def.reach_profiles), def.animation_library, def.opener_id, def.neutral_heavy_id))
	var runner := ActionRunner.new()
	var errors := runner.configure(tuned, def.animation_library, def.opener_id)
	if not errors.is_empty():
		push_warning("weapon %s action set invalid: %s" % [def.id, errors])
	runner.neutral_heavy_id = def.neutral_heavy_id
	AshAerialMoveset.configure_runner(runner)
	runner.buffer_ticks = INPUT_BUFFER_TICKS
	var slot := {"def": def, "actions": tuned, "runner": runner, "rig": null, "offhand": null}
	var sword := get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	if def.rig_scene != null and sword != null:
		var rig := def.rig_scene.instantiate() as Node3D
		if rig != null:
			rig.visible = false
			sword.add_child(rig)
			slot["rig"] = rig
	if def.offhand_rig_scene != null:
		var mount := _ensure_offhand_mount()
		var off := def.offhand_rig_scene.instantiate() as Node3D
		if mount != null and off != null:
			off.visible = false
			mount.add_child(off)
			slot["offhand"] = off
	return slot

func _ensure_offhand_mount() -> Node3D:
	if _offhand_mount != null and is_instance_valid(_offhand_mount):
		return _offhand_mount
	if motor == null:
		return null
	_offhand_mount = motor.get_node_or_null("OffhandMount") as Node3D
	if _offhand_mount == null:
		_offhand_mount = Node3D.new()
		_offhand_mount.name = "OffhandMount"
		_offhand_mount.position = Vector3(-0.28, 0.5, -0.05)
		motor.add_child(_offhand_mount)
	return _offhand_mount

## Swaps every visual and the action runner to the given slot in the same tick.
func _activate_slot(index: int) -> void:
	var slot: Dictionary = _slots[index]
	var def: WeaponDef = slot.def
	_active_slot = index
	action_runner = slot.runner
	_apply_library(slot)
	var sword := get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	if sword != null:
		for mesh_name in BUILTIN_SWORD_MESHES:
			var mesh := sword.get_node_or_null(mesh_name) as Node3D
			if mesh != null:
				mesh.visible = def.rig_scene == null
	for i in _slots.size():
		var other: Variant = _slots[i]
		if other == null:
			continue
		for key in ["rig", "offhand"]:
			var node: Node3D = (other as Dictionary).get(key) as Node3D
			if node != null and is_instance_valid(node):
				node.visible = i == index
	var presenter := get_node_or_null("WeaponPresenter")
	if presenter != null and presenter.has_method("set_pose_overrides"):
		presenter.call("set_pose_overrides", def.pose_overrides)
	var trail := get_node_or_null("SwordTrail") as SwordTrail
	if trail != null:
		trail.apply_style(def.trail, slot.get("rig") as WeaponRig)
	for key in ["rig", "offhand"]:
		var rig := slot.get(key) as WeaponRig
		if rig != null:
			rig.on_equipped(self)

func _apply_library(slot: Dictionary) -> void:
	var def: WeaponDef = slot.def
	var player_node := get_node_or_null(action_animation_player_path) as AnimationPlayer
	if player_node == null or def.animation_library == null:
		return
	if not player_node.has_animation_library(&"") or player_node.get_animation_library(&"") != def.animation_library:
		# stop() on a player whose library was already removed raises "Animation not found" (the clip stays assigned).
		if player_node.has_animation_library(&""):
			player_node.stop()
			player_node.remove_animation_library(&"")
		player_node.add_animation_library(&"", def.animation_library)
		player_node.clear_caches()
	if animation_driver == null:
		animation_driver = PlayerAnimationDriver.new()
		add_child(animation_driver)
	animation_driver.configure(player_node, def.animation_library, slot.actions)

func _ensure_swap_flick() -> void:
	if _swap_flick != null and is_instance_valid(_swap_flick):
		return
	var forearm := get_node_or_null("Motor/ArmRig/Forearm") as Node3D
	if forearm == null:
		return
	_swap_flick = CPUParticles3D.new()
	_swap_flick.name = "SwapFlick"
	_swap_flick.position = Vector3(0.45, 0.0, 0.0)
	_swap_flick.one_shot = true
	_swap_flick.emitting = false
	_swap_flick.amount = 14
	_swap_flick.lifetime = 0.3
	_swap_flick.explosiveness = 1.0
	_swap_flick.direction = Vector3.UP
	_swap_flick.spread = 75.0
	_swap_flick.initial_velocity_min = 0.8
	_swap_flick.initial_velocity_max = 2.4
	_swap_flick.gravity = Vector3(0.0, -2.0, 0.0)
	_swap_flick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	quad.material = material
	_swap_flick.mesh = quad
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.8, 0.35, 1.0))
	ramp.set_color(1, Color(0.9, 0.2, 0.03, 0.0))
	_swap_flick.color_ramp = ramp
	forearm.add_child(_swap_flick)

func _rigs_call(method: String, args: Array) -> void:
	var slot: Variant = _slots[_active_slot] if _active_slot < _slots.size() else null
	if slot == null:
		return
	for key in ["rig", "offhand"]:
		var rig := (slot as Dictionary).get(key) as WeaponRig
		if rig != null and is_instance_valid(rig):
			rig.callv(method, args)

func _notify_rigs_action(snapshot: Dictionary) -> void:
	if _slots.is_empty():
		return
	_rigs_call("on_action", [StringName(snapshot.get("action_id", &"")), String(snapshot.get("phase", "neutral")), float(snapshot.get("elapsed_seconds", 0.0))])

# --- switching

func _pull_switch_buffer() -> void:
	while _consume_edge(&"weapon_switch"):
		if _slots.is_empty():
			continue
		if _slot_count() < 2:
			weapon_switch_denied.emit("only_one_weapon")
			continue
		_switch_buffer_tick = physics_tick

func _step_switch() -> void:
	if physics_tick - _switch_buffer_tick > INPUT_BUFFER_TICKS:
		return
	if _switch_legal():
		_switch_buffer_tick = -1000
		_do_switch()

## Neutral / moving / guarding / dodging are instant; recovery opens at a hit-cancel or whiff-cancel point.
func _switch_legal() -> bool:
	if _slot_count() < 2 or _dead or _hitstun_left > 0 or _issen_left > 0 or _zip_left > 0:
		return false
	if physics_tick - _last_switch_tick < SWITCH_COOLDOWN_TICKS:
		return false
	if melee_hitbox != null and melee_hitbox.is_feedback_held():
		return false
	if action_runner == null or action_runner.current_action == null or _charge_frozen:
		return true
	var snap := action_runner.snapshot()
	var phase := String(snap.get("phase", "neutral"))
	if phase == "neutral" or phase == "terminal":
		return true
	if phase != "recovery":
		return false
	var action: CombatAction = action_runner.current_action
	if _hit_instance_id == int(snap.get("instance_id", 0)):
		return _can_interrupt_action()
	var role := WeaponDef.swing_role(action)
	if role == &"heavy" or role == &"dash":
		return false
	return _can_interrupt_action()

func _do_switch() -> void:
	var from_index := _active_slot
	var to_index := weapon_loadout.other() if weapon_loadout != null else _active_slot
	if to_index == from_index or to_index >= _slots.size() or _slots[to_index] == null:
		return
	var old: Dictionary = _slots[from_index]
	var incoming: Dictionary = _slots[to_index]
	var old_runner: ActionRunner = old.runner
	var new_runner: ActionRunner = incoming.runner
	var cancel := old_runner.current_action != null
	var carry := 0
	var pending: StringName = &""
	if cancel and _hit_instance_id == old_runner.instance_id:
		var found: int = (old.def as WeaponDef).light_chain.find(old_runner.current_action_id)
		if found >= 0:
			carry = found + 1
			pending = old_runner.get_buffered_action()
	var state_before := get_state_label()
	for key in ["rig", "offhand"]:
		var rig := old.get(key) as WeaponRig
		if rig != null:
			rig.on_unequipped()
	old_runner.reset("weapon_switch")
	if melee_hitbox != null:
		melee_hitbox.reset()
	_reset_charge_state()
	new_runner.instance_id = maxi(new_runner.instance_id, old_runner.instance_id)
	new_runner.reset("weapon_switch")
	_hit_instance_id = -1
	_latched_facing_instance = 0
	_lunge_speed = 0.0
	if weapon_loadout != null:
		weapon_loadout.active = to_index
	_activate_slot(to_index)
	_last_switch_tick = physics_tick
	_switch_buffer_tick = -1000
	_carry_step = carry
	_carry_pending = pending
	_carry_until = physics_tick + SWITCH_CARRY_TICKS
	if _swap_flick != null:
		_swap_flick.restart()
		_swap_flick.emitting = true
	weapon_switched.emit(to_index, incoming.def, cancel)
	weapon_log.emit("weapon_switch", {"from": String((old.def as WeaponDef).id), "to": String((incoming.def as WeaponDef).id), "cancel": cancel, "carry_step": carry, "player_state": state_before})

## After a switch-cancel, the next attack within SWITCH_CARRY_TICKS continues the combo on the new weapon.
func _try_carry() -> void:
	if _carry_step <= 0:
		return
	if physics_tick > _carry_until or action_runner == null or action_runner.current_action != null:
		_carry_step = 0
		_carry_pending = &""
		return
	var def := _def()
	if def == null:
		return
	var kind := _carry_pending
	_carry_pending = &""
	if kind == &"":
		for pending in collector.peek_edges():
			if pending["edge"] == "pressed" and pending["action"] in ["attack", "heavy_attack"]:
				var edge: Dictionary = collector.consume_edge(StringName(pending["action"]), "pressed", int(pending["tick"]), int(pending["tick"]))
				if not edge.is_empty():
					kind = StringName(edge["action"])
					break
	if kind == &"":
		return
	var target_id: StringName = &""
	if kind == &"attack" and not def.light_chain.is_empty():
		target_id = def.light_chain[mini(_carry_step, def.light_chain.size() - 1)]
	elif kind == &"heavy_attack":
		target_id = def.heavy_by_step[_carry_step] if _carry_step < def.heavy_by_step.size() else def.neutral_heavy_id
	_carry_step = 0
	if target_id != &"" and action_runner.has_action(target_id):
		action_runner.force_start(target_id)

# --- charge

func _reset_charge_state() -> void:
	var had := _charge_level != 0 or _charge_frozen or _charge_ticks != 0
	_charge_frozen = false
	_charge_ticks = 0
	_charge_level = 0
	if had:
		charge_changed.emit(0, 0.0)
		_rigs_call("on_charge", [0, 0.0])

## Holds the charge action at the end of its startup while heavy is held; release starts the level's follow-up.
func _step_charge(snapshot: Dictionary) -> Dictionary:
	var def := _def()
	if def == null or def.charge_action_id == &"" or action_runner == null:
		return snapshot
	if action_runner.current_action == null or action_runner.current_action_id != def.charge_action_id:
		_reset_charge_state()
		return snapshot
	var hold_tick := maxi(ceili(action_runner.current_action.startup_seconds * float(ActionRunner.TICKS_PER_SECOND) - 1e-6) - 1, 0)
	if action_runner.elapsed_ticks < hold_tick:
		return snapshot
	if collector.get_held(&"heavy_attack"):
		action_runner.elapsed_ticks = hold_tick
		_charge_frozen = true
		_charge_ticks += 1
		var thresholds := def.charge_level_ticks
		var level := 0
		for i in thresholds.size():
			if _charge_ticks >= thresholds[i]:
				level = i
		var top := float(maxi(thresholds[thresholds.size() - 1], 1)) if thresholds.size() > 0 else 1.0
		var ratio := clampf(float(_charge_ticks) / top, 0.0, 1.0)
		_charge_level = level
		charge_changed.emit(level, ratio)
		_rigs_call("on_charge", [level, ratio])
		return action_runner.snapshot()
	var released_level := _charge_level
	_reset_charge_state()
	if def.charge_release_ids.is_empty():
		return snapshot
	var release_id := def.charge_release_ids[clampi(released_level, 0, def.charge_release_ids.size() - 1)]
	var release_dir := _release_facing()
	motor.facing = release_dir
	_dash_dir = release_dir # movement actions (the dive) travel along _dash_dir, which was left over from the last dodge
	if action_runner.force_start(release_id):
		_hit_instance_id = -1
		weapon_log.emit("weapon_charge_release", {"weapon": String(def.id), "level": released_level})
		return action_runner.snapshot()
	return snapshot

# --- hit follow-ups: rig hooks and grapple

func _after_hit_events(action: CombatAction, snapshot: Dictionary, events: Array[Dictionary]) -> void:
	for event in events:
		_rigs_call("on_hit", [event])
	var def := _def()
	if def == null or action == null:
		return
	var instance := int(snapshot.get("instance_id", 0))
	if instance == _grapple_instance:
		return
	if not (action.tags.has(&"grapple") or def.grapple_action_ids.has(action.action_id)):
		return
	_grapple_instance = instance
	var target := _find_candidate(int(events[0].get("receiver_id", 0)))
	if target == null or not target.has_method("grapple_response"):
		return
	var response := StringName(str(target.call("grapple_response", self, events[0])))
	if response != &"none":
		target.set_meta(&"chain_pulled", true)  # read by the soul director (Gravechain soul lifetime)
	weapon_log.emit("grapple", {"response": String(response), "target": int(events[0].get("receiver_id", 0))})
	if response != &"none" and target is Node3D:
		_rigs_call("on_grapple", [target])
	if response == &"anchor":
		_start_zip(target, def.grapple_zip_ticks)

func _start_zip(target: Node, ticks: int) -> void:
	_runner_reset("zip")
	_zip_target = target
	var origin := motor.global_position
	var to_target := (target as Node3D).global_position - origin if target is Node3D else _horizontal_facing(motor.facing)
	to_target.y = 0.0
	var gap := to_target.length()
	var dir := to_target / gap if gap > 0.000001 else _horizontal_facing(motor.facing)
	_zip_from = origin
	_zip_to = origin + dir * maxf(gap - 1.0, 0.0)
	_zip_total = maxi(ticks, 1)
	_zip_left = _zip_total
	motor.facing = dir

func _zip_step() -> Dictionary:
	_zip_left -= 1
	var t := float(_zip_total - _zip_left) / float(_zip_total)
	motor.global_position = _zip_from.lerp(_zip_to, t)
	if _zip_left <= 0:
		_zip_left = 0
		_zip_target = null
		_invuln_left = maxi(_invuln_left, 6)
	return {"velocity": Vector3.ZERO}

## Counter-action weapons answer a perfect guard with an attack instead of an Issen dash.
func _start_counter(def: WeaponDef) -> void:
	var target := _deflect_target
	_guarding = false
	_dodge_left = 0
	_deflect_until_tick = -1000
	_runner_reset("counter")
	if is_instance_valid(target) and target is Node3D:
		var to := (target as Node3D).global_position - motor.global_position
		to.y = 0.0
		if to.length_squared() > 0.000001:
			motor.facing = to.normalized()
	_latched_facing_instance = 0
	action_runner.force_start(def.deflect_counter_action_id)
	_rigs_call("on_issen", ["counter"])
	weapon_log.emit("counter", {"weapon": String(def.id)})

# ---------------------------------------------------------------- issen

func _threat_of(candidate: Node) -> Dictionary:
	if not is_instance_valid(candidate) or not candidate.has_method("get_threat"):
		return {}
	var threat: Variant = candidate.call("get_threat")
	return threat as Dictionary if threat is Dictionary else {}

## Detects the tick each threat's cue window opens; a dodge press within 0.25s before it locks Issen out.
func _track_threat_cues() -> void:
	var seen: Dictionary = {}
	for candidate in _valid_candidates():
		var id := (candidate as Object).get_instance_id()
		var threat := _threat_of(candidate)
		if threat.is_empty():
			continue
		seen[id] = true
		var state: Dictionary = _cue_state.get(id, {"in_cue": false, "locked": false})
		if not bool(threat.get("threatening", false)):
			state = {"in_cue": false, "locked": false}
		else:
			var in_cue := bool(threat.get("in_cue", false))
			if in_cue and not bool(state["in_cue"]) and physics_tick - _last_dodge_press_tick <= ISSEN_MASH_TICKS:
				state["locked"] = true
			state["in_cue"] = in_cue
		_cue_state[id] = state
	for id in _cue_state.keys():
		if not seen.has(id):
			_cue_state.erase(id)

func _issen_candidate() -> Node:
	if _dead or _hitstun_left > 0 or not motor.is_on_floor():
		return null
	var best: Node = null
	var best_t := INF
	for candidate in _valid_candidates():
		var threat := _threat_of(candidate)
		if threat.is_empty() or not bool(threat.get("threatening", false)) or not bool(threat.get("in_cue", false)):
			continue
		var state: Dictionary = _cue_state.get((candidate as Object).get_instance_id(), {})
		if bool(state.get("locked", false)):
			continue
		if _chain_open() and _chain_targets.has((candidate as Object).get_instance_id()):
			continue
		var pos: Vector3 = threat.get("position") if threat.get("position") is Vector3 else Vector3.INF
		if not pos.is_finite() or Vector2(pos.x - motor.global_position.x, pos.z - motor.global_position.z).length() > _issen_range():
			continue
		var t := float(threat.get("seconds_to_strike", 0.0))
		if t < best_t:
			best_t = t
			best = candidate
	return best

func _deflect_ready() -> bool:
	return not _dead and _hitstun_left == 0 and _issen_left == 0 and physics_tick <= _deflect_until_tick and is_instance_valid(_deflect_target) and _deflect_target is Node3D

func _issen_ready() -> bool:
	if _dead or _hitstun_left > 0 or _issen_left > 0:
		return false
	if _deflect_ready():
		return true
	return _dodge_left == 0 and not is_committed() and _issen_candidate() != null

func _find_attacker(attack: Dictionary, attacker_position: Vector3) -> Node:
	var direct: Variant = attack.get("attacker")
	if direct is Node and is_instance_valid(direct):
		return direct
	var id := int(attack.get("attacker_id", 0))
	var best: Node = null
	var best_d := INF
	for candidate in _valid_candidates():
		if id > 0 and int(candidate.get("stable_id")) == id:
			return candidate
		if attacker_position.is_finite() and candidate is Node3D:
			var d := (candidate as Node3D).global_position.distance_to(attacker_position)
			if d < best_d and d < 1.5:
				best_d = d
				best = candidate
	return best

func _start_issen(kind: String, target: Node) -> void:
	_issen_kind = kind
	_issen_target = target
	_dodge_left = 0
	_guarding = false
	_deflect_until_tick = -1000
	_runner_reset("issen")
	var origin := motor.global_position
	var enemy_pos := (target as Node3D).global_position if target is Node3D else origin + motor.facing
	var through := enemy_pos - origin
	through.y = 0.0
	through = through.normalized() if through.length_squared() > 0.000001 else _horizontal_facing(motor.facing)
	_issen_from = origin
	if kind == "true":
		var dest := enemy_pos + through * ISSEN_BEHIND_M
		var flat := Vector2(dest.x, dest.z)
		if flat.length() > ISSEN_ARENA_RADIUS:
			flat = flat.normalized() * ISSEN_ARENA_RADIUS
		_issen_to = Vector3(flat.x, origin.y, flat.y)
		_issen_total = ISSEN_TRUE_TICKS
		_issen_face = -through
	else:
		var gap := Vector2(enemy_pos.x - origin.x, enemy_pos.z - origin.z).length()
		_issen_to = origin + through * maxf(gap - 1.0, 0.0)
		_issen_total = ISSEN_DEFLECT_TICKS
		_issen_face = through
	_issen_left = _issen_total
	motor.facing = through

func _issen_step() -> Dictionary:
	_issen_left -= 1
	var lead := _def().issen_slowmo_lead_ticks if _def() != null else 0
	if lead > 0 and _issen_left == mini(lead, _issen_total - 1):
		_start_slowmo()  # restarted by _finish_issen, so the lead lengthens the slow-motion
	var t := float(_issen_total - _issen_left) / float(_issen_total)
	motor.global_position = _issen_from.lerp(_issen_to, t)
	if _issen_left <= 0:
		motor.facing = _issen_face
		_finish_issen()
	return {"velocity": Vector3.ZERO}

func _finish_issen() -> void:
	_issen_left = 0
	_invuln_left = maxi(_invuln_left, 6)
	var target := _issen_target
	var kind := _issen_kind
	_issen_target = null
	var link := _chain_advance(target)
	var payload := _issen_payload(kind)
	var elite_bonus := _def().elite_true_issen_posture if _def() != null else 0.0
	if kind == "true" and elite_bonus > 0.0 and target is AshElite:
		payload["posture"] = float(payload.get("posture", 0.0)) + elite_bonus * float(_issen_payload("deflect").get("posture", 0.0))
	if link > 1:
		var scale := 1.0 + AshChainIssenTuning.shared().payload_bonus_per_link * float(link - 1)
		payload["damage"] = float(payload.get("damage", 0.0)) * scale
		payload["posture"] = float(payload.get("posture", 0.0)) * scale
		payload["chain"] = link
	if is_instance_valid(target) and target.has_method("receive_issen"):
		target.set_meta(&"issen_kill", true)  # read by the soul director when the enemy dies inside this call
		var struck: Variant = target.call("receive_issen", kind, payload)
		if not (struck is Dictionary and bool((struck as Dictionary).get("killed", false))) and is_instance_valid(target):
			target.remove_meta(&"issen_kill")
	_start_slowmo()
	_rigs_call("on_issen", [kind])
	issen_performed.emit(kind, target)
	if link > 1:
		issen_chain.emit(link, kind, target)

## True while a completed Issen's follow-up window is still open and the cap is not reached.
func _chain_open() -> bool:
	return _chain_count > 0 and _chain_count < AshChainIssenTuning.shared().max_chain and physics_tick <= _chain_until_tick

func chain_count() -> int:
	return _chain_count if physics_tick <= _chain_until_tick else 0

## Registers a completed Issen and returns its chain link (1 = fresh chain). Repeated targets cannot extend a chain.
func _chain_advance(target: Node) -> int:
	var tuning := SkillRuntime.chain_issen_tuning(AshChainIssenTuning.shared())
	var id := target.get_instance_id() if is_instance_valid(target) else 0
	if _chain_open() and (id == 0 or not _chain_targets.has(id)):
		_chain_count += 1
	else:
		_chain_reset()
		_chain_count = 1
	if id != 0:
		_chain_targets.append(id)
	_chain_until_tick = physics_tick + tuning.window_ticks
	return _chain_count

func _chain_reset() -> void:
	_chain_count = 0
	_chain_until_tick = -1000
	_chain_targets.clear()

func _start_slowmo() -> void:
	if not is_inside_tree():
		return
	_slowmo_token += 1
	var token := _slowmo_token
	_slowmo_active = true
	Engine.time_scale = SLOWMO_SCALE
	get_tree().create_timer(_def().issen_slowmo_seconds if _def() != null else SLOWMO_REAL_SECONDS, true, false, true).timeout.connect(func() -> void:
		if token == _slowmo_token:
			_restore_time_scale())

func _restore_time_scale() -> void:
	if _slowmo_active:
		_slowmo_active = false
		_slowmo_token += 1
		Engine.time_scale = 1.0

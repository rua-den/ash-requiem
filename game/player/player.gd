extends Node3D

signal damaged(result: Dictionary)
signal died
signal issen_performed(kind: String, target: Node)
## Accepted hits from the player’s melee windows. Read by presentation.
signal melee_hits_confirmed(action: CombatAction, events: Array[Dictionary])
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
## The Ultimate started; `ultimate_denied` is a press on a meter that is not full.
signal ultimate_started
signal ultimate_denied
## A weapon skill started (slot 0 = Skill A, 1 = Skill B).
signal skill_used(index: int, skill: AshSkillDef)
## A skill press was refused: "cooldown" or "locked".
signal skill_denied(index: int, reason: String)
## Emitted on touchdown after any air time (jump, launch, knock); fall_speed is the downward speed at impact (m/s).
signal landed(fall_speed: float)

const PlayerTargeting = preload("res://game/player/player_targeting.gd")
const PlayerDodgeEconomy = preload("res://game/player/player_dodge_economy.gd")
const PlayerGuard = preload("res://game/player/player_guard.gd")
const PlayerIssenChain = preload("res://game/player/player_issen_chain.gd")
const PlayerWeapons = preload("res://game/player/player_weapons.gd")
const PlayerUltimate = preload("res://game/player/player_ultimate.gd")
const PlayerSkills = preload("res://game/player/player_skills.gd")

const DODGE_TICKS := 18
## Must exceed the 12-tick Issen cue so a pre-cue (mash-locked) dodge still covers the strike.
const DODGE_INVULN_TICKS := 13
const DODGE_MAX_IN_WINDOW := 3
const DODGE_WINDOW_TICKS := 72
const DODGE_LOCKOUT_TICKS := 30
const DODGE_SPEED := 8.0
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
## A dodge pressed while an action is still committed stays buffered this long (from the press) until the action opens.
const DODGE_COMMIT_HOLD_TICKS := 40
## Least ticks between two "True Issen refused: dodge rhythm" cues.
const ISSEN_RHYTHM_CUE_GAP_TICKS := 90
## An attack pressed within this many ticks of a dodge press is a chord: it becomes the dash attack.
const DODGE_CHORD_TICKS := 2
const DASH_ACTION_ID := &"dash_attack"
const LUNGE_LIGHT_M := 0.5
const LUNGE_HEAVY_M := 0.8
const ISSEN_RANGE := 3.5
const ISSEN_TRUE_TICKS := 12
const ISSEN_DEFLECT_TICKS := 9
const ISSEN_BEHIND_M := 1.5
## Centre inset from the arena's square wall (11.8 m inside face), leaving room for the capsule.
const ISSEN_ARENA_CENTER_LIMIT := 11.0
const ISSEN_SIGHT_HEIGHT := 0.9
const ISSEN_MASH_TICKS := 15
const ISSEN_DEFLECT_WINDOW_TICKS := 21
const SLOWMO_SCALE := 0.25
const SLOWMO_SECONDS := 0.25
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
var _targeting := PlayerTargeting.new()
var _target_selector: AshTargetSelector:
	get:
		return _targeting.selector
var _target_snapshot: Dictionary:
	get:
		return _targeting.snapshot
var _target_available := false
var _latched_facing_instance := 0
var _logged_lock_id := 0
var _release_lock_after_pause := false
var _dead := false
var _dodge_left := 0
var _dodge_age := 0
var _dodge_dir := Vector3.FORWARD
var _dodge_end_tick := -1000
var _dodge_economy := PlayerDodgeEconomy.new()
## Compatibility properties for callers inspecting or mutating the charge bookkeeping.
var _dodge_ready_tick: int:
	get:
		return _dodge_economy.ready_tick
	set(value):
		_dodge_economy.ready_tick = value
var _dodge_starts: Array[int]:
	get:
		return _dodge_economy.starts
	set(value):
		_dodge_economy.starts = value
var _dodge_lockout_until: int:
	get:
		return _dodge_economy.lockout_until
	set(value):
		_dodge_economy.lockout_until = value
var _guard_state := PlayerGuard.new()
## Compatibility properties for callers inspecting or changing the guard state.
var _guarding: bool:
	get:
		return _guard_state.active
	set(value):
		_guard_state.active = value
var _guard_start_tick: int:
	get:
		return _guard_state.start_tick
	set(value):
		_guard_state.start_tick = value
var _guard_facing: Vector3:
	get:
		return _guard_state.facing
	set(value):
		_guard_state.facing = value
var _hitstun_left := 0
var _knock_dir := Vector3.ZERO
var _dash_dir := Vector3.FORWARD
var _invuln_left := 0
var _hit_instance_id := -1
var _denied_press_tick := -1000
## Reason of the latest dodge_denied, for listeners that are called without it (the arena's HUD hook).
var denied_reason := ""
var _rhythm_cue_tick := -1000
var _dodge_buffer_tick := -1000
var _dash_lock_until := 0
var _lunge_instance := -1
var _lunge_dir := Vector3.ZERO
var _lunge_speed := 0.0
## Distance a lunge faster than a plain motion request still owes: it stops there instead of at a whole tick.
var _lunge_left := 0.0
var _reach_hold_instance := -1  # grapple whose target started inside the arc start: no steering toward it
var _issen_left := 0
var _issen_total := 0
var _issen_kind := ""
var _issen_target: Node
var _issen_deflect_id := 0
var _issen_attempt_id := 0
var _deflect_slowmo_preview := 0
var _issen_chain_state := PlayerIssenChain.new()
## Compatibility properties for callers inspecting or changing the chain state.
var _chain_count: int:
	get:
		return _issen_chain_state.count
	set(value):
		_issen_chain_state.count = value
var _chain_until_tick: int:
	get:
		return _issen_chain_state.until_tick
	set(value):
		_issen_chain_state.until_tick = value
var _chain_targets: Array[int]:
	get:
		return _issen_chain_state.target_ids
	set(value):
		_issen_chain_state.target_ids = value
var _issen_from := Vector3.ZERO
var _issen_to := Vector3.ZERO
var _issen_face := Vector3.ZERO
var _last_dodge_press_tick := -1000
var _dodge_press_edge_tick := -1000
var _cue_state: Dictionary = {}
var _deflect_until_tick := -1000
var _deflect_target: Node
var _deflect_target_id := 0
var _slowmo_end_tick := -1
var _slowmo_extension_ticks := 0
var _slowmo_active: bool:
	get:
		return _slowmo_end_tick > physics_tick
var _weapons := PlayerWeapons.new(self)
## Demon Energy meter; the arena's style and soul wiring fills it, the Ultimate spends it.
var demon_energy := AshDemonEnergy.new()
var _ultimate := PlayerUltimate.new(self)
## The equipped weapon's two Active Skills: presses, cooldowns, strikes and the riposte.
var skills := PlayerSkills.new(self)
## The current dodge was not part of a mash rhythm, so evading with it gives the charge back (once).
var _dodge_refundable := false
## Compatibility properties for callers inspecting the slots (aerial controller, smokes, HUD feedback).
var _slots: Array:
	get:
		return _weapons.slots
	set(value):
		_weapons.slots = value
var _active_slot: int:
	get:
		return _weapons.active_slot
	set(value):
		_weapons.active_slot = value
## Compatibility properties for callers inspecting the charge hold (aerial controller, smokes, feedback state).
var _charge_frozen: bool:
	get:
		return _weapons.charge_frozen
	set(value):
		_weapons.charge_frozen = value
var _charge_ticks: int:
	get:
		return _weapons.charge_ticks
	set(value):
		_weapons.charge_ticks = value
var _charge_level: int:
	get:
		return _weapons.charge_level
	set(value):
		_weapons.charge_level = value
var _grapple_instance := -1
var _zip_left := 0
var _zip_total := 0
var _zip_from := Vector3.ZERO
var _zip_to := Vector3.ZERO
var _zip_target: Node

func _ready() -> void:
	collector.auto_advance = false
	if combat_extras:
		_tune_actions_for_combat()
		if not action_set.is_empty():
			action_set = AshAerialMoveset.augment(action_set, action_animation_library, action_opener_id, neutral_heavy_id)
			action_set = action_set.duplicate()
			action_set.append(PlayerUltimate.action_for(action_set, null))
		_aerial = AshPlayerAerial.new(self)
		var ultimate_fx := AshUltimateFx.new()
		ultimate_fx.name = "UltimateFx"
		add_child(ultimate_fx)
		var skill_fx := AshSkillFx.new()
		skill_fx.name = "SkillFx"
		add_child(skill_fx)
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
	skills.clear_r2_effects()
	_stop_deflect_slowmo_preview(_deflect_slowmo_preview)
	clear_issen_slowmo()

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
	clear_issen_slowmo()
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

## Campaign Corruption: scales the spawned fighter's full vitality and Demon Energy gain. Call once, after
## apply_character_stats (which restores the fighter's own numbers).
func apply_corruption(vitality_scale: float, demon_gain_scale: float) -> void:
	if vitality_scale < 1.0:
		max_health = roundf(max_health * vitality_scale)
		health = max_health
	demon_energy.gain_scale = demon_gain_scale

## Outgoing-damage multiplier (fighter and weapon upgrade): one cached payload copy per action (identity at 1).
## The Ultimate takes the fighter's multiplier only.
func _scaled(action: CombatAction) -> CombatAction:
	if action == null:
		return action
	var mult := damage_mult
	if not action.tags.has(&"ultimate"):
		mult *= skills.weapon_damage_mult()
	if is_equal_approx(mult, 1.0):
		return action
	var key := action.get_instance_id()
	var entry: Array = _scaled_actions.get(key, [])
	if entry.is_empty() or entry[0] != action or not is_equal_approx(float(entry[2]), mult):
		var copy := action.duplicate() as CombatAction
		var data := action.payload.duplicate()
		data[&"damage"] = float(data.get(&"damage", 0.0)) * mult
		copy.payload = data
		entry = [action, copy, mult]
		_scaled_actions[key] = entry
	return entry[1] as CombatAction

func _physics_process(delta: float) -> void:
	physics_tick += 1
	skills.advance_r2_effects()
	if _slowmo_end_tick >= 0 and physics_tick >= _slowmo_end_tick:
		clear_issen_slowmo()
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
	_release_lock_after_pause = false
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
	_targeting.reset_selection()
	_target_available = false
	_latched_facing_instance = 0
	health = max_health
	_dead = false
	_clear_combat_state()
	_dodge_economy.reset()
	_dodge_economy.clear_presses()
	demon_energy.reset()
	skills.reset_cooldowns()
	clear_issen_slowmo()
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
			_targeting.reset_selection()
			_target_available = false
			_latched_facing_instance = 0
			var air_hits := _aerial.air_hits if _aerial != null else 0
			_interrupt_combat_state()
			if _aerial != null:
				_aerial.air_hits = air_hits  # the air hang already spent stays spent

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
	_targeting.set_receiver_override(candidate, receiver)
	configure_targeting(selector, camera, [candidate])

## Multi-target setup. Candidates are AshTargetCandidate nodes with a child "HitReceiver".
func configure_targeting(selector: AshTargetSelector, camera: Node, candidates: Array) -> void:
	_target_available = false
	_targeting.configure(motor, selector, camera, candidates)

func set_target_candidates(candidates: Array) -> void:
	_targeting.set_candidates(candidates)

func _valid_candidates() -> Array:
	return _targeting.valid_candidates()

func _find_candidate(stable_id: int) -> Node:
	return _targeting.find_candidate(stable_id)

func begin_pause_input() -> void:
	collector.begin_pause_input()

func observe_pause_input(event: InputEvent) -> void:
	collector.observe_pause_input(event)

## Pause drops pending combat inputs. If an existing Lock was let go while gameplay was
## paused, reconcile it on the next targeting tick without manufacturing a new Lock press.
func resync_after_pause(quick_help: bool) -> void:
	var had_lock := _target_selector != null and _target_selector.get_locked_id() > 0
	var continuing_lock: bool = collector.resync_after_pause(quick_help, had_lock)
	_release_lock_after_pause = _release_lock_after_pause or (had_lock and not continuing_lock)

func _step_optional_targeting() -> bool:
	var must_release := _release_lock_after_pause
	_release_lock_after_pause = false
	if _target_selector == null:
		_targeting.reset_selection()
		return false
	var commands: Array[StringName] = []
	if not _dead:
		# Reconcile the old hold before a fresh press captured after Resume.
		if must_release:
			commands.append(&"target_release")
		# Lock is a held button: press acquires, release drops it.
		while _consume_edge(&"target_lock"):
			commands.append(&"target_lock")
		while _consume_edge(&"target_lock", "released"):
			if not collector.get_held(&"target_lock"):
				commands.append(&"target_release")
		while _consume_edge(&"target_switch"):
			commands.append(&"target_switch")
	_targeting.step_selection(physics_tick, motor.facing, commands)
	# Publish the lock change before receiver validation can clear the selection.
	_log_lock_change(int(_target_snapshot.get("locked_id", 0)), String(_target_snapshot.get("reason", "")))
	return _targeting.selected_is_available()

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
	var lock_dir := _lock_facing()
	if lock_dir != Vector3.ZERO and action != null:
		return lock_dir
	if action == null or not _target_available or action.max_correction_degrees <= 0.0 or not _turn_window_open(action, float(snapshot.get("elapsed_seconds", 0.0))):
		return raw
	return _targeting.soft_attack_facing(raw, action.max_correction_degrees)

func _combat_aim_and_lunge(action: CombatAction, instance: int, raw: Vector3) -> Vector3:
	_lunge_speed = 0.0
	_reach_hold_instance = -1
	if action == null or action.action_id == _dash_id() or action.movement_distance_m > 0.0:
		return raw
	var aim := _targeting.melee_aim(motor.global_position, raw)
	if aim.has_target:
		motor.facing = aim.facing
	var role := WeaponDef.swing_role(action)
	var lunge := LUNGE_LIGHT_M if role == &"light" else (LUNGE_HEAVY_M if role == &"heavy" else 0.0)
	var weapon := _def()
	if weapon != null:
		lunge *= weapon.lunge_scale
		if action.action_id == weapon.charge_action_id:
			lunge = 0.0 # the windup stays put; the released swing carries the one step
	var grapple := aim.has_target and weapon != null and weapon.grapple_action_ids.has(action.action_id)
	if grapple and aim.target_distance <= action.arc_min_distance:
		_reach_hold_instance = instance
		_lunge_dir = aim.facing
	if lunge > 0.0 and not aim.lunge_blocked:
		_lunge_instance = instance
		_lunge_dir = aim.facing
		_lunge_speed = lunge / maxf(action.startup_seconds - 1.0 / 60.0, 0.02)
		# A grapple only hits from its reach start outward: the step (run over the whole startup) stops there.
		if grapple:
			var room := maxf(aim.target_distance - action.arc_min_distance, 0.0)
			_lunge_speed = minf(_lunge_speed, room / maxf(action.startup_seconds, 0.02))
		_lunge_left = lunge if _lunge_speed > AshPlayerMotor.MAX_REQUEST_SPEED else INF
	return aim.facing

## Flat direction to the hard-locked target, or ZERO without one. While locked, attacks and shots face it.
func _lock_facing() -> Vector3:
	var locked := _targeting.locked_candidate()
	if locked == null:
		return Vector3.ZERO
	var to := locked.global_position - motor.global_position
	to.y = 0.0
	return to.normalized() if to.length_squared() > 0.000001 else Vector3.ZERO

## Direction for a released charge: locked target, else held stick, else current facing.
func _release_facing() -> Vector3:
	var lock_dir := _lock_facing()
	if lock_dir != Vector3.ZERO:
		return lock_dir
	var dir := _world_direction()
	if dir.length_squared() > 0.000001:
		return dir.normalized()
	return _horizontal_facing(motor.facing)

func _turn_window_open(action: CombatAction, elapsed: float) -> bool:
	var sampled := Vector2(elapsed, 0.0).x
	for window in action.turn_windows:
		if sampled >= window.x and sampled < window.y:
			return true
	return false

func _horizontal_facing(value: Vector3) -> Vector3:
	return PlayerTargeting.horizontal_facing(value)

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

## The riposte stance is up (presentation: the body and weapon take the guard pose).
func is_parrying() -> bool:
	return skills.parrying()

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
	if _guarding or skills.parrying():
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
	var damage := maxf(float(attack.get("damage", 0.0)), 0.0) * AshDifficulty.enemy_damage()
	var attacker_position: Vector3 = attack.get("attacker_position", Vector3.INF) if attack.get("attacker_position") is Vector3 else Vector3.INF
	var outcome := "hit"
	var unblockable := bool(attack.get("unblockable", false))
	var riposte := false
	if _issen_left > 0 or _zip_left > 0 or _ultimate.committed():
		outcome = "invulnerable"
	elif _dodge_left > 0 and _dodge_age <= dodge_invuln_ticks:
		outcome = "dodge"
		if _dodge_refundable:
			_dodge_refundable = false
			refund_dodge_charge()
	elif not unblockable and skills.parrying() and _is_frontal(attacker_position):
		# A blocked strike to every attacker: it stops there, and the answer follows on the player's next tick.
		outcome = "guard"
		riposte = true
		skills.answer(attacker_position)
	elif _guarding and not unblockable and _is_frontal(attacker_position):
		outcome = "perfect_guard" if _guard_state.is_perfect_at(physics_tick, _perfect_guard_ticks()) else "guard"
		if outcome == "perfect_guard":
			_clear_deflect_arm()
			var owner := _find_attacker(attack, attacker_position)
			if owner != null:
				_deflect_target = owner
				_deflect_target_id = int(owner.get("stable_id"))
				_deflect_until_tick = physics_tick + ISSEN_DEFLECT_WINDOW_TICKS
			_try_last_stand()
	elif _invuln_left > 0:
		outcome = "invulnerable"
	var applied := damage if outcome == "hit" else 0.0
	if outcome == "guard" and not riposte:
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
	var result := {"outcome": outcome, "damage": applied, "raw_damage": damage, "attacker_id": int(attack.get("attacker_id", 0)), "attack": String(attack.get("attack", "")), "unblockable": unblockable, "attacker_position": attacker_position, "health": health, "max_health": max_health, "tick": physics_tick, "riposte": riposte}
	damaged.emit(result)
	if outcome == "hit" and health <= 0.0:
		_dead = true
		_hitstun_left = 0
		_invuln_left = 0
		skills.reset_cooldowns()
		clear_issen_slowmo()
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

## A hit or a reset: what was under way stops, and any earlier reaction goes with it.
func _clear_combat_state() -> void:
	_interrupt_combat_state()
	_hitstun_left = 0
	_invuln_left = 0
	_knock_dir = Vector3.ZERO

## Stops what the player was doing. Hitstun, i-frames and dodge costs stay (focus loss must not grant them).
func _interrupt_combat_state() -> void:
	if _dodge_left > 0:
		_end_dodge()
	_dodge_age = 0
	_dodge_end_tick = -1000
	_guard_state.reset()
	_hit_instance_id = -1
	_dodge_buffer_tick = -1000
	_ultimate.reset()
	skills.reset()
	_dash_lock_until = 0
	_lunge_speed = 0.0
	_clear_issen_travel()
	_chain_reset()
	_clear_deflect_arm()
	_zip_left = 0
	_zip_target = null
	if _aerial != null:
		_aerial.reset_air_state()
	_weapons.clear_switch_state()
	_weapons.reset_charge()

func _runner_reset(reason: String) -> void:
	_weapons.reset_charge()
	if action_runner != null:
		# A jump keeps same-frame attack presses so Attack+Jump chords still throw the air attack.
		action_runner.reset(reason, null if reason == "jump" else collector)
	if melee_hitbox != null:
		melee_hitbox.reset()

func _world_direction() -> Vector3:
	var intent: Vector2 = collector.get_direction().limit_length(1.0)
	var world := camera_right * intent.x + camera_back * intent.y
	world.y = 0.0
	return world.limit_length(1.0)

func _consume_edge(action: StringName, edge_type: String = "pressed") -> bool:
	var tick := int(collector.get("collector_tick"))
	return not collector.consume_edge(action, edge_type, tick - EDGE_WINDOW_TICKS, tick).is_empty()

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
	return _dodge_economy.refund(physics_tick)

## Grants at least `ticks` of invulnerability (character abilities such as a blink).
func grant_invulnerability(ticks: int) -> void:
	_invuln_left = maxi(_invuln_left, ticks)

func _dodge_charges() -> int:
	return _dodge_economy.charges_at(physics_tick, dodge_max_in_window, dodge_window_ticks)

func _dodge_allowed() -> bool:
	return motor.is_on_floor() and _dodge_left == 0 and _hitstun_left == 0 and not _dead and _dodge_economy.can_spend(physics_tick, dodge_max_in_window, dodge_window_ticks) and _can_interrupt_action()

## Returns true when at least one fresh dodge press was consumed this tick.
func _pull_dodge_buffer() -> bool:
	var fresh := false
	while true:
		var tick := int(collector.get("collector_tick"))
		var edge: Dictionary = collector.consume_edge(&"dodge", "pressed", tick - EDGE_WINDOW_TICKS, tick)
		if edge.is_empty():
			break
		_dodge_buffer_tick = physics_tick
		_last_dodge_press_tick = physics_tick
		_dodge_economy.record_press(physics_tick)
		_dodge_press_edge_tick = int(edge["tick"])
		fresh = true
	if fresh:
		# A dodge overrides any swing or launcher still waiting for its window.
		if action_runner != null:
			action_runner.clear_buffer()
		if _aerial != null:
			_aerial.clear_launcher_press()
	return fresh

## Keeps a pending dodge alive while the current action is still committed, so an early press is not eaten.
func _hold_dodge_buffer() -> void:
	if _dodge_buffer_tick > -1000 and _dodge_buffered() and not _can_interrupt_action() \
		and physics_tick - _last_dodge_press_tick < DODGE_COMMIT_HOLD_TICKS:
		_dodge_buffer_tick = physics_tick

## Attack pressed together with the dodge (same chord): consumed so the dodge does not silently eat it.
func _consume_dodge_chord_attack() -> bool:
	return not collector.consume_edge(&"attack", "pressed", _dodge_press_edge_tick - DODGE_CHORD_TICKS, _dodge_press_edge_tick + DODGE_CHORD_TICKS).is_empty()

## Emits dodge_denied once per press when a buffered dodge cannot start for lack of charges.
func _check_dodge_denied() -> void:
	if _dead or _dodge_left > 0 or not _dodge_buffered() or _dodge_charges() > 0:
		return
	if _denied_press_tick == _last_dodge_press_tick:
		return
	_denied_press_tick = _last_dodge_press_tick
	denied_reason = "no_charge"
	dodge_denied.emit(denied_reason)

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
		_weapons.clear_switch_buffer()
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
			_weapons.try_carry()
			var snapshot := action_runner.step(physics_tick, motor.is_on_floor(), collector, _target_available)
			if _def() != null:
				snapshot = _weapons.step_charge(snapshot)
			if melee_hitbox != null:
				var action: CombatAction = action_runner.current_action
				var events: Array[Dictionary] = []
				if _ultimate.running():
					events = _ultimate.strike(_scaled(action), snapshot)
				elif skills.running():
					events = skills.strike(action, snapshot)
				else:
					events = melee_hitbox.step_hit(_scaled(action), snapshot, motor.global_position, _facing_for_instance(action, snapshot))
				if not events.is_empty():
					_hit_instance_id = int(snapshot.get("instance_id", 0))
					if action != null and action.action_id == _dash_id():
						_dash_lock_until = 0
					if _aerial != null:
						_aerial.on_hit_events(action, events)
					_after_hit_events(action, snapshot, events)
			_weapons.notify_action(snapshot)
	elif action_runner != null and not _dead and _hitstun_left == 0:
		_runner_reset("busy")
	if animation_driver != null and (melee_hitbox == null or not melee_hitbox.is_feedback_held()):
		animation_driver.update(action_runner.snapshot() if action_runner != null else {}, horizontal_speed(motor.velocity))

func _drain_edges() -> void:
	for action in [&"dodge", &"attack", &"heavy_attack", &"weapon_switch", &"jump", &"ultimate", &"skill_1", &"skill_2"]:
		while _consume_edge(action):
			if action == &"dodge":
				_dodge_economy.record_press(physics_tick)  # Swallowed presses still count as rhythm.

func _decide_request(dir: Vector3) -> Dictionary:
	var grounded := motor.is_on_floor()
	var tick := physics_tick
	var fresh_dodge := _pull_dodge_buffer()
	_weapons.pull_buffer()
	_ultimate.pull_press()
	skills.pull_press()
	if _issen_left > 0:
		return _issen_step()
	if _zip_left > 0:
		return _zip_step()
	if _deflect_ready() and _consume_edge(&"attack"):
		var def := _def()
		if def != null and def.deflect_mode == &"counter_action" and action_runner != null and action_runner.has_action(def.deflect_counter_action_id):
			_start_counter(def)
			return _action_request(dir)
		if _start_issen("deflect", _deflect_target):
			return _issen_step()
	_weapons.step_switch()
	if skills.start_answer() or _ultimate.try_start() or skills.try_start():
		return _action_request(dir)
	if fresh_dodge and grounded and _dodge_left == 0 and not is_committed() and _dodge_economy.issen_allowed(physics_tick):
		var threat := _issen_candidate()
		if threat != null:
			_dodge_buffer_tick = -1000
			if _start_issen("true", threat):
				_dodge_economy.forgive_last_press()
			return _issen_step()
	elif fresh_dodge and grounded and _dodge_left == 0 and not is_committed() and physics_tick - _rhythm_cue_tick >= ISSEN_RHYTHM_CUE_GAP_TICKS and not _dodge_economy.issen_allowed(physics_tick) and _issen_candidate() != null:
		# Only when the press was otherwise a True Issen. The dodge itself carries on below.
		_rhythm_cue_tick = physics_tick
		denied_reason = "issen_rhythm"
		dodge_denied.emit(denied_reason)
	if _dodge_left > 0:
		if _dash_available() and _consume_edge(&"attack"):
			var carried := _dodge_dir
			_end_dodge()
			_start_dash(dir if dir != Vector3.ZERO else carried)
		else:
			return _dodge_step()
	elif grounded:
		_hold_dodge_buffer()
		_check_dodge_denied()
		if _dodge_buffered() and _dodge_allowed():
			_dodge_buffer_tick = -1000
			var chord_attack := fresh_dodge and _dash_available() and _consume_dodge_chord_attack()
			_start_dodge(dir)
			if chord_attack:
				var carried := _dodge_dir
				_end_dodge()
				_start_dash(dir if dir != Vector3.ZERO else carried)
			else:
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
		if _guard_state.enter(tick):
			_runner_reset("guard")
		_guard_state.facing = _guard_face_direction()
		return _guard_state.movement_request(dir, motor.locomotion_speed, _guard_walk_factor())
	_guard_state.release()
	return _action_request(dir)

func _dash_available() -> bool:
	return action_runner != null and action_runner.has_action(_dash_id()) and physics_tick >= _dash_lock_until

func _start_dodge(dir: Vector3) -> void:
	_dodge_dir = dir.normalized() if dir.length_squared() > 0.000001 else _horizontal_facing(motor.facing)
	_dodge_left = DODGE_TICKS
	_dodge_age = 0
	_guarding = false
	_dodge_economy.record_start(physics_tick, dodge_max_in_window)
	_dodge_refundable = _dodge_economy.issen_allowed(_last_dodge_press_tick)
	_runner_reset("dodge")

func _dodge_step() -> Dictionary:
	_dodge_age += 1
	_dodge_left -= 1
	if _dodge_left <= 0:
		_end_dodge()
	return {"velocity": _dodge_dir * dodge_speed, "facing": _dodge_dir, "dodge": true}

func _end_dodge() -> void:
	_dodge_left = 0
	_dodge_end_tick = physics_tick
	_dodge_economy.finish(physics_tick, dodge_max_in_window, dodge_window_ticks, dodge_lockout_ticks)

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
	if _ultimate.committed():
		return {"velocity": Vector3.ZERO}
	var elapsed := float(action_runner.elapsed_ticks) / float(ActionRunner.TICKS_PER_SECOND)
	var span := action.startup_seconds + action.active_seconds
	if action.movement_distance_m > 0.0 and span > 0.0:
		if elapsed < span - 1e-6:
			return {"velocity": _dash_dir * (action.movement_distance_m / span), "facing": _dash_dir, "attack": true}
		return {}
	var phase := String(action_runner.snapshot().get("phase", "neutral"))
	# A skill is planted: no startup steering.
	if action.tags.has(&"skill") and (phase == "startup" or phase == "active"):
		return {"velocity": Vector3.ZERO}
	if phase == "startup":
		if _charge_frozen:
			var charge_lock := _lock_facing()
			if charge_lock != Vector3.ZERO:
				return {"velocity": Vector3.ZERO, "facing": charge_lock}
			return {"velocity": Vector3.ZERO, "facing": dir.normalized()} if dir != Vector3.ZERO else {"velocity": Vector3.ZERO}
		if _lunge_speed > 0.0 and action_runner.instance_id == _lunge_instance:
			var speed := minf(_lunge_speed, _lunge_left * ActionRunner.TICKS_PER_SECOND)
			_lunge_left -= speed / ActionRunner.TICKS_PER_SECOND
			return {"velocity": _lunge_dir * speed, "attack": true}
		if dir == Vector3.ZERO:
			return {"velocity": Vector3.ZERO}
		var steer_lock := _lock_facing()
		var steer := dir * motor.locomotion_speed * STARTUP_STEER_FACTOR
		if action_runner.instance_id == _reach_hold_instance:
			steer -= _lunge_dir * maxf(steer.dot(_lunge_dir), 0.0)
		return {"velocity": steer, "facing": steer_lock if steer_lock != Vector3.ZERO else dir}
	if phase == "active":
		if action.active_move_factor > 0.0 and dir != Vector3.ZERO:
			return {"velocity": dir * motor.locomotion_speed * action.active_move_factor}
		return {"velocity": Vector3.ZERO}
	if phase == "recovery" and dir != Vector3.ZERO and action_runner.buffer_ticks > 0 and action_runner.get_buffered_action() == &"":
		var rec_start := action.startup_seconds + action.active_seconds
		if elapsed >= rec_start + action.recovery_seconds * RECOVERY_MOVE_CANCEL:
			if not motor.is_on_floor() or not action_runner.has_fresh_ground_follow_up(collector, _target_available):
				action_runner.reset("move_cancel", collector)
	return {}

## Current target if live, otherwise the nearest live candidate; ZERO when none.
func _guard_face_direction() -> Vector3:
	var best: Node3D = null
	var selected_id := int(_target_snapshot.get("selected_id", 0))
	if selected_id > 0:
		var picked := _find_candidate(selected_id) as Node3D
		if _targeting.is_aim_candidate(picked):
			best = picked
	if best == null:
		var best_d := INF
		for candidate in _valid_candidates():
			var c := candidate as Node3D
			if not _targeting.is_aim_candidate(c):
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
	return {"issen_ready": _issen_ready(), "invulnerable": _invuln_left > 0 or dodge_invuln or _issen_left > 0 or _ultimate.committed(), "buffered_input": buffered, "guard_facing": _guard_facing, "committed": is_committed(), "cancel_ready": _dodge_allowed(), "dodge_charges": _dodge_charges(), "dodge_max": dodge_max_in_window, "weapon_id": String(_def().id) if _def() != null else String(WeaponRegistry.DEFAULT_ID), "weapon_slot": _active_slot, "switch_ready": _slot_count() >= 2 and _weapons.switch_legal(), "charge_level": _charge_level, "airborne": _aerial != null and _aerial.airborne, "air_height": _aerial.height() if _aerial != null else 0.0}

# ---------------------------------------------------------------- weapons

func _def() -> WeaponDef:
	return _weapons.active_def()

## True when nothing is in progress: safe moment to swap the whole loadout.
func is_neutral() -> bool:
	return not _dead and _hitstun_left == 0 and _dodge_left == 0 and _issen_left == 0 and _zip_left == 0 and not _guarding and (action_runner == null or action_runner.current_action == null)

func active_weapon() -> WeaponDef:
	return _def()

func _slot_count() -> int:
	return _weapons.slot_count()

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
	if loadout == null or loadout.slots.size() > 2 or not loadout.is_valid():
		return false
	var first := -1
	for i in loadout.slots.size():
		if loadout.slots[i] != null:
			first = i
			break
	if first < 0:
		return false
	skills.reset()  # an accepted loadout replacement cannot inherit buffered intent or a pending answer
	skills.clear_r2_effects()
	_weapons.teardown()
	weapon_loadout = loadout
	if loadout.active_def() == null:
		loadout.active = first
	_weapons.build_slots(loadout.slots)
	_weapons.active_slot = loadout.active
	_weapons.ensure_swap_flick()
	_runner_reset("loadout")
	_hit_instance_id = -1
	_latched_facing_instance = 0
	_weapons.clear_switch_state()
	_weapons.activate(_active_slot)
	skills.bind_r2_effects()
	loadout_changed.emit(loadout)
	weapon_log.emit("loadout_set", {"slots": loadout.ids()})
	return true

# --- hit follow-ups: rig hooks and grapple

func _after_hit_events(action: CombatAction, snapshot: Dictionary, events: Array[Dictionary]) -> void:
	melee_hits_confirmed.emit(action, events)
	for event in events:
		_weapons.rigs_call("on_hit", [event])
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
		_weapons.rigs_call("on_grapple", [target])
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
	var path_clear := motor.sweep_planar_motion(_zip_from.lerp(_zip_to, t), true)
	if not path_clear or _zip_left <= 0:
		_zip_left = 0
		_zip_target = null
		_invuln_left = maxi(_invuln_left, 6)
	return {"velocity": Vector3.ZERO}

## Counter-action weapons answer a perfect guard with an attack instead of an Issen dash.
func _start_counter(def: WeaponDef) -> void:
	var target := _deflect_target
	var receiver := _live_deflect_receiver(target, _deflect_target_id)
	_clear_deflect_arm()
	if receiver == null:
		return
	_guarding = false
	_dodge_left = 0
	_runner_reset("counter")
	var to := (target as Node3D).global_position - motor.global_position
	to.y = 0.0
	if to.length_squared() > 0.000001:
		motor.facing = to.normalized()
	_latched_facing_instance = 0
	action_runner.force_start(def.deflect_counter_action_id)
	_weapons.rigs_call("on_issen", ["counter"])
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
	var best_id := 0
	var follow_up := _chain_open()
	for candidate in _valid_candidates():
		var threat := _threat_of(candidate)
		if threat.is_empty() or not bool(threat.get("threatening", false)) or not bool(threat.get("in_cue", false)):
			continue
		var state: Dictionary = _cue_state.get((candidate as Object).get_instance_id(), {})
		if bool(state.get("locked", false)):
			continue
		if follow_up and _issen_chain_state.has_used_target((candidate as Object).get_instance_id()):
			continue
		var pos: Vector3 = threat.get("position") if threat.get("position") is Vector3 else Vector3.INF
		if not pos.is_finite() or Vector2(pos.x - motor.global_position.x, pos.z - motor.global_position.z).length() > _issen_range():
			continue
		if not candidate is Node3D:
			continue
		var t := float(threat.get("seconds_to_strike", 0.0))
		var stable: Variant = candidate.get("stable_id")
		var id: int = stable if stable is int else 0
		# Timing takes priority, even for nearly equal cues. Only exact ties use stable roster identity.
		var wins_tie := best != null and t == best_t and id > 0 and (best_id <= 0 or id < best_id)
		if not (t < best_t or wins_tie):
			continue
		var target_position := (candidate as Node3D).global_position
		if not _issen_target_visible(target_position, follow_up):
			continue
		if _issen_path_clear("true", target_position):
			best_t = t
			best_id = id
			best = candidate
	return best

## Follow-ups keep the feet test. The first strike answers any threat the player can see.
func _issen_target_visible(feet: Vector3, follow_up: bool) -> bool:
	return _targeting.chain_target_visible(feet) if follow_up else _targeting.body_visible(feet)

func _clear_deflect_arm() -> void:
	_deflect_until_tick = -1000
	_deflect_target = null
	_deflect_target_id = 0

## The roster and receiver agree on the current life of this particular object.
func _live_deflect_receiver(candidate: Variant, stable_id: int) -> HitReceiver:
	if stable_id <= 0 or not is_instance_valid(candidate) or not candidate is Node3D:
		return null
	var body := candidate as Node3D
	if _find_candidate(stable_id) != body or not body.is_inside_tree() or body.is_queued_for_deletion() \
		or not _targeting.is_aim_candidate(body):
		return null
	var receiver := _targeting._receiver_for(body)
	if receiver == null or receiver.is_queued_for_deletion() or receiver.receiver_id != stable_id or not receiver.is_alive():
		return null
	return receiver

## Projectiles recheck this after the synchronous guard callback before staggering their owner.
func is_current_deflect_owner(candidate: Variant, stable_id: int) -> bool:
	return _live_deflect_receiver(candidate, stable_id) != null

func _deflect_ready() -> bool:
	if _dead or _hitstun_left != 0 or _issen_left != 0 or _deflect_target_id <= 0:
		return false
	if physics_tick > _deflect_until_tick or not is_current_deflect_owner(_deflect_target, _deflect_target_id):
		_clear_deflect_arm()
		return false
	var def := _def()
	if def != null and def.deflect_mode == &"counter_action" and action_runner != null and action_runner.has_action(def.deflect_counter_action_id):
		return true  # A normal hitbox will decide this weapon's counter, not an Issen traversal.
	return _deflect_target.has_method("receive_issen") and _issen_path_clear("deflect", (_deflect_target as Node3D).global_position)

func _issen_ready() -> bool:
	if _dead or _hitstun_left > 0 or _issen_left > 0:
		return false
	if _deflect_ready():
		return true
	return _dodge_left == 0 and not is_committed() and _dodge_economy.issen_allowed(physics_tick) and _issen_candidate() != null

func _find_attacker(attack: Dictionary, attacker_position: Vector3) -> Node:
	var direct: Variant = attack.get("attacker")
	if attack.has("attacker_id"):
		var id: Variant = attack["attacker_id"]
		if not id is int or id <= 0:
			return null
		var candidate := _find_candidate(id)
		# An explicit lost projectile owner (null), or a different object, cannot select a replacement.
		if attack.has("attacker") and (not is_instance_valid(direct) or direct != candidate):
			return null
		return candidate if is_current_deflect_owner(candidate, id) else null
	if attack.has("attacker"):
		if not is_instance_valid(direct) or not direct is Node3D:
			return null
		return direct if is_current_deflect_owner(direct, int(direct.get("stable_id"))) else null
	if not attacker_position.is_finite():
		return null
	# Legacy attacks without identity may resolve by position, but only to a live roster receiver.
	var best: Node = null
	var best_d := 1.5
	for candidate in _valid_candidates():
		if not is_current_deflect_owner(candidate, int(candidate.get("stable_id"))):
			continue
		var d := (candidate as Node3D).global_position.distance_to(attacker_position)
		if d < best_d:
			best_d = d
			best = candidate
	return best

## Clip travel along its original direction, not by projecting onto a circle.
func _issen_destination(kind: String, origin: Vector3, gap: float, through: Vector3) -> Vector3:
	if kind != "true":
		return origin + through * maxf(gap - 1.0, 0.0)
	var travel := gap + ISSEN_BEHIND_M
	if PlaytestSession.is_campaign():
		# The local sweep blocks walls. Check ground along the path as well,
		# since a ramp edge or broken bridge has no Lab-style perimeter.
		var space := motor.get_world_3d().direct_space_state
		var samples := ceili(travel / 0.35)
		for i in range(1, samples + 1):
			var at := origin + through * (travel * i / samples)
			var ray := PhysicsRayQueryParameters3D.create(at, at - Vector3.UP * 1.65, 1)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y < 0.70:
				return origin + through * (travel * (i - 1) / samples)
		return origin + through * travel
	for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		if not is_zero_approx(through[axis]):
			var edge := ISSEN_ARENA_CENTER_LIMIT if through[axis] > 0.0 else -ISSEN_ARENA_CENTER_LIMIT
			travel = minf(travel, maxf((edge - origin[axis]) / through[axis], 0.0))
	return origin + through * travel

func _issen_sight_clear(target_position: Vector3) -> bool:
	var origin := motor.global_position
	var aim := target_position + Vector3.UP * ISSEN_SIGHT_HEIGHT
	if origin.is_equal_approx(aim):
		return true
	var ray := PhysicsRayQueryParameters3D.create(origin, aim, motor.collision_mask & 1, [motor.get_rid()])
	ray.hit_from_inside = true
	return motor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _issen_path_clear(kind: String, target_position: Vector3) -> bool:
	if not target_position.is_finite() or not _issen_sight_clear(target_position):
		return false
	var origin := motor.global_position
	var displacement := target_position - origin
	displacement.y = 0.0
	var gap := displacement.length()
	var through := displacement / gap if gap > 0.001 else _horizontal_facing(motor.facing)
	return motor.sweep_planar_motion(_issen_destination(kind, origin, gap, through))

func _start_issen(kind: String, target: Node) -> bool:
	var owner_id := _deflect_target_id if kind == "deflect" else 0
	_clear_deflect_arm()
	if kind == "deflect" and not is_current_deflect_owner(target, owner_id):
		return false
	_stop_deflect_slowmo_preview(_issen_attempt_id)
	_issen_attempt_id += 1
	_issen_kind = kind
	_issen_target = target
	_issen_deflect_id = owner_id
	_dodge_left = 0
	_guarding = false
	_runner_reset("issen")
	var origin := motor.global_position
	var enemy_pos := (target as Node3D).global_position if target is Node3D else origin + motor.facing
	var through := enemy_pos - origin
	through.y = 0.0
	var gap := through.length()
	through = through / gap if gap > 0.001 else _horizontal_facing(motor.facing)
	_issen_from = origin
	_issen_to = _issen_destination(kind, origin, gap, through)
	_issen_total = ISSEN_TRUE_TICKS if kind == "true" else ISSEN_DEFLECT_TICKS
	_issen_face = -through if kind == "true" else through
	_issen_left = _issen_total
	motor.facing = through
	return true

func _clear_issen_travel(keep_preview := false) -> void:
	_issen_left = 0
	_issen_target = null
	_issen_deflect_id = 0
	if not keep_preview:
		_stop_deflect_slowmo_preview(_issen_attempt_id)
		_issen_attempt_id += 1

func _issen_step() -> Dictionary:
	if _issen_kind == "deflect" and not is_current_deflect_owner(_issen_target, _issen_deflect_id):
		_clear_issen_travel()
		return {"velocity": Vector3.ZERO}
	_issen_left -= 1
	var t := float(_issen_total - _issen_left) / float(_issen_total)
	if not motor.sweep_planar_motion(_issen_from.lerp(_issen_to, t), true):
		_clear_issen_travel()
		return {"velocity": Vector3.ZERO}  # no strike or chain credit for an interrupted path
	var lead := _def().issen_slowmo_lead_ticks if _def() != null else 0
	if lead > 0 and _issen_left == mini(lead, _issen_total - 1):
		if _issen_kind == "deflect":
			_start_deflect_slowmo_preview()
		else:
			_start_slowmo()  # Preserve existing True Issen's lead.
	if _issen_left <= 0:
		if is_instance_valid(_issen_target) and _issen_target is Node3D and _issen_sight_clear((_issen_target as Node3D).global_position):
			motor.facing = _issen_face
			_finish_issen()
		else:
			_clear_issen_travel()
	return {"velocity": Vector3.ZERO}

func _finish_issen() -> void:
	var target := _issen_target
	var kind := _issen_kind
	var attempt := _issen_attempt_id
	var owner_id := _issen_deflect_id
	_clear_issen_travel(true)
	var receiver: HitReceiver = null
	if kind == "deflect":
		receiver = _prepare_deflect_impact(target, owner_id)
		if receiver == null or attempt != _issen_attempt_id:
			_stop_deflect_slowmo_preview(attempt)
			return
	# Preview the bonus without consuming or extending the chain on a refused Deflect.
	var link: int
	if kind == "deflect":
		link = _issen_chain_state.count + 1 if _chain_open() and not _issen_chain_state.has_used_target(target.get_instance_id()) else 1
	else:
		_invuln_left = maxi(_invuln_left, 6)
		link = _chain_advance(target)
	var payload := _issen_payload(kind)
	payload["damage"] = float(payload.get("damage", 0.0)) * skills.weapon_damage_mult()
	var elite_bonus := _def().elite_true_issen_posture if _def() != null else 0.0
	if kind == "true" and elite_bonus > 0.0 and target is AshElite:
		payload["posture"] = float(payload.get("posture", 0.0)) + elite_bonus * float(_issen_payload("deflect").get("posture", 0.0))
	if link > 1:
		var scale := 1.0 + AshChainIssenTuning.shared().payload_bonus_per_link * float(link - 1)
		payload["damage"] = float(payload.get("damage", 0.0)) * scale
		payload["posture"] = float(payload.get("posture", 0.0)) * scale
		payload["chain"] = link
	if kind == "deflect":
		if not _strike_deflect(target, owner_id, payload, receiver) or attempt != _issen_attempt_id:
			_stop_deflect_slowmo_preview(attempt)
			return
		_invuln_left = maxi(_invuln_left, 6)
		link = _chain_advance(target)
	elif is_instance_valid(target) and target.has_method("receive_issen"):
		target.set_meta(&"issen_kill", true)
		var struck: Variant = target.call("receive_issen", kind, payload)
		if not (struck is Dictionary and bool(struck.get("killed", false))) and is_instance_valid(target):
			target.remove_meta(&"issen_kill")
	_start_slowmo()
	_stop_deflect_slowmo_preview(attempt)
	_weapons.rigs_call("on_issen", [kind])
	issen_performed.emit(kind, target)
	if link > 1:
		issen_chain.emit(link, kind, target)

## Older accepted events can defeat or even recycle their owner. Let the actor react before
## rechecking the exact life; never ask receive_issen() to cross that earlier queue boundary.
func _prepare_deflect_impact(target: Variant, owner_id: int) -> HitReceiver:
	var receiver := _live_deflect_receiver(target, owner_id)
	if receiver == null:
		return null
	if receiver.has_pending_reactions():
		var react := Callable(target, &"_on_hit")
		if not react.is_valid():
			return null
		receiver.drain_reactions(react)
		if not is_instance_valid(receiver) or _live_deflect_receiver(target, owner_id) != receiver \
			or not _issen_sight_clear((target as Node3D).global_position):
			return null
	return receiver

func _is_deflect_hit(event: Dictionary) -> bool:
	return StringName(event.get("style_event", "")) in [&"issen_deflect", &"issen_execute"]

func _strike_deflect(target: Node, owner_id: int, payload: Dictionary, receiver: HitReceiver) -> bool:
	if not target.has_method("receive_issen") or _live_deflect_receiver(target, owner_id) != receiver:
		return false
	var receipt := receiver.begin_damage_receipt()
	if receipt == null:
		return false
	var listen := Callable()
	if target.has_signal(&"hit_taken"):
		# Only this exact lethal event may tag the death. A later queued hit can change live HP.
		listen = func(owner: Node, event: Dictionary) -> void:
			if owner == target and int(owner.get("stable_id")) == owner_id and is_instance_valid(receiver) \
				and _targeting._receiver_for(owner) == receiver and receiver.receiver_id == owner_id \
				and not receipt.invalidated and is_same(event, receipt.accepted) and _is_deflect_hit(event) \
				and float(event.get("health_before", 0.0)) > 0.0 and float(event.get("health_after", INF)) <= 0.0 \
				and not owner.has_meta(&"issen_kill"):
				owner.set_meta(&"issen_kill", receipt)
		target.connect(&"hit_taken", listen)
	target.call("receive_issen", "deflect", payload)
	if is_instance_valid(receiver):
		receiver.end_damage_receipt(receipt)
	if not is_instance_valid(target):
		return false
	if listen.is_valid():
		target.disconnect(&"hit_taken", listen)
	# Stock death consumes the mark during dispatch. Clear only our original receipt if it remains.
	if target.has_meta(&"issen_kill") and is_same(target.get_meta(&"issen_kill"), receipt):
		target.remove_meta(&"issen_kill")
	# The accepted hit can kill and leave the roster; check exact identity without demanding survival.
	if receipt.invalidated or not is_instance_valid(receiver) or int(target.get("stable_id")) != owner_id \
		or _targeting._receiver_for(target) != receiver or receiver.receiver_id != owner_id:
		return false
	return _is_deflect_hit(receipt.accepted)

## True while a completed Issen's follow-up window is still open and the cap is not reached.
func _chain_open() -> bool:
	return _issen_chain_state.is_open_at(physics_tick)

func chain_count() -> int:
	return _issen_chain_state.count_at(physics_tick)

## Registers a completed Issen and returns its chain link (1 = fresh chain). Repeated targets cannot extend a chain.
func _chain_advance(target: Node) -> int:
	var tuning := SkillRuntime.chain_issen_tuning(AshChainIssenTuning.shared())
	var id := target.get_instance_id() if is_instance_valid(target) else 0
	return _issen_chain_state.advance(physics_tick, id, tuning.window_ticks)

func _chain_reset() -> void:
	_issen_chain_state.reset()

## Vigil Deflect lead is scoped to its travel, not to the timer from an earlier earned strike.
func _start_deflect_slowmo_preview() -> void:
	if not is_inside_tree():
		return
	_deflect_slowmo_preview = _issen_attempt_id
	Engine.time_scale = SLOWMO_SCALE

func _stop_deflect_slowmo_preview(attempt: int) -> void:
	if _deflect_slowmo_preview == 0 or _deflect_slowmo_preview != attempt:
		return
	_deflect_slowmo_preview = 0
	if not _slowmo_active:
		Engine.time_scale = 1.0

func _start_slowmo() -> void:
	if not is_inside_tree() or _dead:
		return
	var seconds := _def().issen_slowmo_seconds if _def() != null else SLOWMO_SECONDS
	var end := physics_tick + _issen_slowmo_ticks(seconds)
	# A new lead/strike refreshes the weapon duration but must not shorten an ongoing kit extension.
	_slowmo_end_tick = maxi(_slowmo_end_tick, end) if _slowmo_extension_ticks > 0 else end
	Engine.time_scale = SLOWMO_SCALE

func _issen_slowmo_ticks(seconds: float) -> int:
	return ceili(seconds * ActionRunner.TICKS_PER_SECOND - 1e-6)

## Kit passives may extend the existing special effect, but only the player writes its scale.
func extend_issen_slowmo(minimum_seconds: float) -> bool:
	if not _slowmo_active or not is_finite(minimum_seconds) or minimum_seconds <= 0.0:
		return false
	_slowmo_extension_ticks = _issen_slowmo_ticks(minimum_seconds)
	_slowmo_end_tick = maxi(_slowmo_end_tick, physics_tick + _slowmo_extension_ticks)
	return true

func issen_slowmo_extension_ratio() -> float:
	if not _slowmo_active or _slowmo_extension_ticks <= 0:
		return 0.0
	return clampf(float(_slowmo_end_tick - physics_tick) / float(_slowmo_extension_ticks), 0.0, 1.0)

## Also used on a kit boundary. No delayed timer can write the scale after this cleanup.
func clear_issen_slowmo() -> void:
	if _slowmo_end_tick >= 0:
		_slowmo_end_tick = -1
		_slowmo_extension_ticks = 0
		if _deflect_slowmo_preview == 0:
			Engine.time_scale = 1.0

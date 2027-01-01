extends RefCounted
## The equipped weapon's two Active Skills: the press buffer, per-weapon cooldowns, the cast, the strike and the
## riposte. A skill is a CombatAction on the weapon slot's ActionRunner, like the Ultimate, so it has an attack
## instance ID, a clip and the usual commitment, and it hits through each target's HitReceiver. Cooldowns count
## simulation ticks and keep running while the weapon is stowed. The player stays the composition root.

const PlayerUltimate = preload("res://game/player/player_ultimate.gd")
const ACTIONS: Array[StringName] = [&"skill_1", &"skill_2"]
const TAG := &"skill"
## How far a cast looks for an enemy to turn toward when nothing is locked and no direction is held.
const AIM_MIN_M := 3.0
const AIM_RANGED_M := 14.0

## The one call site of the progression rules (damage and cooldown multipliers, unlocks, "+" versions).
## Tests replace it.
var power_source: Callable = func(id: StringName) -> Dictionary: return AshWeaponPower.state(id)

var _p: Object
var _power: Dictionary = {}
## "<weapon id>:<slot>" -> the tick the skill is ready again / the length of that cooldown.
var _ready_tick: Dictionary = {}
var _cooldown_ticks: Dictionary = {}
var _press_tick := -1000
var _press_index := -1
var _press_weapon := &""
## The skill last cast, and whether it was the "+" version.
var _casting: AshSkillDef
var _casting_plus := false
## Built once and kept, so player._scaled sees the same actions on every cast.
var _cast_variant: Dictionary = {}  # [action instance id, plus] -> the action as it is cast
var _window_variant: Dictionary = {}  # [action instance id, window] -> the same with that window's style_event
var _struck_instance := 0
var _answer_from := Vector3.INF
var _answer_pending := false
# Optional effects are owned by this player, never by saved progression.
var _r2_seam: AshR2EpitaphSeam
var _r2_reave: AshR2ReaveEffect
var _r2_facing := Vector3.FORWARD

func _init(player: Object) -> void:
	_p = player

## The actions a weapon's slot needs for its skills.
static func actions_for(def: WeaponDef, player: Object = null) -> Array[CombatAction]:
	var out: Array[CombatAction] = []
	for index: int in ACTIONS.size():
		var chosen := _selected_skill(def, index, player)
		if chosen == null:
			continue
		for action: CombatAction in [chosen.action, chosen.follow_action]:
			if action != null:
				out.append(action)
	return out

static func _selected_skill(def: WeaponDef, index: int, player: Object) -> AshSkillDef:
	var selection := AshR2TrainingSession.chosen_for(player as Node, def.id) if def != null and player is Node else &""
	return AshR2SkillCatalog.resolve(def, index, selection)

## The skill in `index` (0 = A, 1 = B) of the equipped weapon, or null.
func skill(index: int) -> AshSkillDef:
	return _selected_skill(_p._def(), index, _p)

## Re-reads what progression gives the equipped weapon. Called on equip, on reset and on every skill press.
func refresh_power() -> void:
	var def: WeaponDef = _p._def()
	_power = power_source.call(def.id) if def != null else {}

func weapon_damage_mult() -> float:
	return float(_power.get("damage_mult", 1.0))

func unlocked(index: int) -> bool:
	return index == 0 or bool(_power.get("skill_b", true))

func is_plus(index: int) -> bool:
	return bool(_power.get("a_plus" if index == 0 else "b_plus", false))

func _key(index: int) -> String:
	var def: WeaponDef = _p._def()
	return "%s:%d" % [def.id if def != null else &"", index]

func cooldown_left_ticks(index: int) -> int:
	return maxi(int(_ready_tick.get(_key(index), 0)) - int(_p.physics_tick), 0)

## What the HUD shows for the equipped weapon; empty when it has no skills.
func hud_state() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for index in ACTIONS.size():
		var def := skill(index)
		if def == null:
			return []
		var left := cooldown_left_ticks(index)
		out.append({"name": def.display_name + ("+" if is_plus(index) else ""), "action": String(ACTIONS[index]),
			"locked": not unlocked(index), "ready": left == 0, "seconds": ceilf(left / 6.0) / 10.0,
			"ratio": float(left) / maxf(float(_cooldown_ticks.get(_key(index), 1)), 1.0)})
	return out

## A hit, a reset or a focus loss: the buffered press and a pending answer go. Cooldowns stay.
func reset() -> void:
	clear_buffered_press()
	_answer_pending = false

## An accepted switch discards only the outgoing press: cooldowns, current cast,
## pending answer and the ordinary light-combo carry are not reset here.
func clear_buffered_press() -> void:
	_press_tick = -1000
	_press_index = -1
	_press_weapon = &""

## Real-hit prototype effects belong to the actual admitted player and its RAM choices.
## Ordinary modes never install a hook or run a geometry/LOS check on their behalf.
func bind_r2_effects() -> void:
	clear_r2_effects()
	if not AshR2TrainingSession.active_for_player(_p as Node) or _p.is_dead() or _p.melee_hitbox == null:
		return
	if AshR2TrainingSession.chosen_for(_p as Node, &"katana") == AshR2EpitaphSeam.SKILL_ID:
		_r2_seam = AshR2EpitaphSeam.new()
		_r2_seam.bind(_p as Node)
	if AshR2TrainingSession.chosen_for(_p as Node, &"chain_whip") == AshR2ReaveEffect.SKILL_ID:
		_r2_reave = AshR2ReaveEffect.new()
		_r2_reave.bind(_p as Node)
	if _r2_seam != null or _r2_reave != null:
		_p.melee_hitbox.set_r2_hit_hooks(_r2_prepare, _r2_accepted)

func clear_r2_effects() -> void:
	if (_r2_seam != null or _r2_reave != null) and is_instance_valid(_p.melee_hitbox):
		_p.melee_hitbox.clear_r2_hit_hooks()
	if _r2_seam != null:
		_r2_seam.clear()
		_r2_seam = null
	if _r2_reave != null:
		_r2_reave.clear()
		_r2_reave = null

func advance_r2_effects() -> void:
	if _r2_seam == null and _r2_reave == null:
		return
	if not AshR2TrainingSession.active_for_player(_p as Node) or _p.is_dead():
		clear_r2_effects()
	elif _r2_seam != null:
		_r2_seam.advance(int(_p.physics_tick))

func _r2_prepare(action: CombatAction, receiver: HitReceiver, payload: Dictionary,
		origin: Vector3, facing: Vector3, contact_clear: bool) -> Dictionary:
	if _r2_seam != null:
		payload = _r2_seam.prepare(action, receiver, payload, origin, facing, contact_clear)
	if _r2_reave != null:
		payload = _r2_reave.prepare(action, receiver, payload, origin, facing, contact_clear)
	return payload

func _r2_accepted(action: CombatAction, receiver: HitReceiver, event: Dictionary,
		origin: Vector3, facing: Vector3, contact_clear: bool) -> void:
	if _r2_seam != null:
		_r2_seam.accepted(action, receiver, event, origin, facing, contact_clear)
	if _r2_reave != null:
		_r2_reave.accepted(action, receiver, event, origin, facing, contact_clear)

## Read-only cue sources; no hit or movement authority.
func r2_seam_snapshot() -> Dictionary:
	return _r2_seam.snapshot() if _r2_seam != null else {}

func r2_cast_facing() -> Vector3:
	return _r2_facing

## Death and restart.
func reset_cooldowns() -> void:
	_ready_tick.clear()
	_cooldown_ticks.clear()
	_casting = null
	reset()
	refresh_power()
	bind_r2_effects()

func pull_press() -> void:
	for index in ACTIONS.size():
		while _p._consume_edge(ACTIONS[index]):
			if skill(index) == null:
				continue
			refresh_power()
			if not unlocked(index):
				_p.skill_denied.emit(index, "locked")
			elif cooldown_left_ticks(index) > 0:
				_p.skill_denied.emit(index, "cooldown")
			else:
				_press_tick = _p.physics_tick
				_press_index = index
				_press_weapon = _p._def().id

## Casts a buffered press once the player stands free of a committed action. True when it started.
func try_start() -> bool:
	if _press_index < 0 or _p.physics_tick - _press_tick > _p.INPUT_BUFFER_TICKS or _p._dodge_left > 0 or not _p.motor.is_on_floor():
		return false
	var equipped: WeaponDef = _p._def()
	if equipped == null or equipped.id != _press_weapon:
		clear_buffered_press()
		return false
	var index := _press_index
	var def := skill(index)
	var runner: ActionRunner = _p.action_runner
	if def == null or runner == null or not runner.has_action(def.action.action_id) or not unlocked(index) \
			or cooldown_left_ticks(index) > 0 or not _p._can_interrupt_action():
		return false
	clear_buffered_press()
	var facing := _aim(def)
	_casting = def
	_casting_plus = is_plus(index)
	_struck_instance = 0 # a rebuilt loadout restarts its runners' instance numbers
	var ticks := roundi(def.cooldown_ticks * float(_power.get("cooldown_mult", 1.0)))
	_ready_tick[_key(index)] = int(_p.physics_tick) + ticks
	_cooldown_ticks[_key(index)] = ticks
	_start(def.action, facing)
	_p.weapon_log.emit("skill", {"id": String(def.id), "instance": runner.instance_id, "plus": _casting_plus})
	_p.skill_used.emit(index, def)
	return true

## The runner takes the authored action by id, then runs it as this cast dresses it.
func _start(action: CombatAction, facing: Vector3) -> void:
	var runner: ActionRunner = _p.action_runner
	_p._runner_reset("skill")
	_p._guard_state.reset()
	_p._dodge_buffer_tick = -1000
	_p._hit_instance_id = -1
	_p._lunge_speed = 0.0
	_p.motor.facing = facing
	_r2_facing = facing
	_p._dash_dir = facing # movement skills travel along _dash_dir
	runner.force_start(action.action_id)
	runner.current_action = _dressed(runner.current_action)

## The action with the "+" bonuses and the skill's posture on it. Damage multipliers come later, in player._scaled.
func _dressed(base: CombatAction) -> CombatAction:
	var cache := [base.get_instance_id(), _casting_plus]
	if _cast_variant.has(cache):
		return _cast_variant[cache]
	var copy := base.duplicate() as CombatAction
	var data := base.payload.duplicate()
	data[&"skill_cast"] = String(base.action_id) # boss_limits.gd: one cast never takes a whole boss phase
	var bonus := _casting.plus_damage_mult if _casting_plus else 1.0
	data[&"damage"] = float(data.get(&"damage", 0.0)) * bonus
	if _casting.posture > 0.0:
		data["posture_gain"] = _casting.posture * bonus
	copy.payload = data
	if _casting_plus:
		if copy.arc_half_angle_degrees > 0.0:
			copy.arc_max_distance += _casting.plus_range_m
		copy.set_meta(&"extra_arrows", _casting.plus_projectiles)
		copy.set_meta(&"extra_pierce", _casting.plus_pierce)
	_cast_variant[cache] = copy
	return copy

## Lock, else the held direction, else the nearest enemy the skill can reach, else the current facing.
func _aim(def: AshSkillDef) -> Vector3:
	var lock: Vector3 = _p._lock_facing()
	if lock != Vector3.ZERO:
		return lock
	var held: Vector3 = _p._world_direction()
	if held.length_squared() > 0.000001:
		return held.normalized()
	var reach := maxf(maxf(area_radius(def, false), def.action.arc_max_distance), def.action.movement_distance_m)
	if def.action.hit_windows.is_empty() and def.parry_ticks == 0:
		reach = AIM_RANGED_M
	var best := Vector3.ZERO
	var best_d := maxf(reach, AIM_MIN_M) + 0.5
	var best_id := 0
	for candidate in _p._valid_candidates():
		var c := candidate as Node3D
		if not _p._targeting.is_aim_candidate(c):
			continue
		var to: Vector3 = c.global_position - _p.motor.global_position
		to.y = 0.0
		var d := to.length()
		var id := int(c.get("stable_id"))
		if d > 0.001 and (d < best_d or (d == best_d and id < best_id)):
			best = to / d
			best_d = d
			best_id = id
	return best if best != Vector3.ZERO else _p._horizontal_facing(_p.motor.facing)

static func area_radius(def: AshSkillDef, plus: bool) -> float:
	return def.radius_m + (def.plus_range_m if plus else 0.0) if def.radius_m > 0.0 else 0.0

func running() -> bool:
	var runner: ActionRunner = _p.action_runner
	return runner != null and runner.current_action != null and runner.current_action.tags.has(TAG)

## The skill on the runner right now, for presentation. null when none is running.
func casting() -> AshSkillDef:
	return _casting if running() else null

func casting_radius() -> float:
	return area_radius(_casting, _casting_plus) if _casting != null else 0.0

## This tick's hits of the running skill (arrows are fired by the weapon's rig, not here).
func strike(action: CombatAction, snapshot: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _casting == null:
		return events
	var hitbox: MeleeHitbox = _p.melee_hitbox
	var motor: CharacterBody3D = _p.motor
	if _casting.radius_m > 0.0 and action.action_id == _casting.action.action_id:
		var instance := int(snapshot.get("instance_id", 0))
		if instance <= 0 or instance == _struck_instance or String(snapshot.get("phase", "")) != "active":
			return events
		_struck_instance = instance
		return PlayerUltimate.strike_area(motor, hitbox, _p._scaled(action).payload.duplicate(true), instance, casting_radius())
	var swung := action
	if not _casting.window_styles.is_empty():
		var open: Array = ActionWindows.sample(action, float(snapshot.get("elapsed_seconds", 0.0))).get("open_hit_window_indices", [])
		if not open.is_empty():
			swung = _restyled(action, int(open[0]))
	return hitbox.step_hit(_p._scaled(swung), snapshot, motor.global_position, motor.facing)

func _restyled(action: CombatAction, window: int) -> CombatAction:
	var cache := [action.get_instance_id(), window]
	if not _window_variant.has(cache):
		var copy := action.duplicate() as CombatAction
		var data := action.payload.duplicate()
		data[&"style_event"] = _casting.window_styles[mini(window, _casting.window_styles.size() - 1)]
		copy.payload = data
		_window_variant[cache] = copy
	return _window_variant[cache]

# --- riposte

## True while the stance can still turn a strike.
func parrying() -> bool:
	if not running() or _casting == null or _casting.parry_ticks <= 0:
		return false
	var runner: ActionRunner = _p.action_runner
	return runner.current_action_id == _casting.action.action_id and runner.elapsed_ticks < _casting.parry_ticks

## A strike was turned. The answer starts on the player's next tick, not inside the attacker's.
func answer(attacker_position: Vector3) -> void:
	_answer_pending = true
	_answer_from = attacker_position

## Swings a pending answer at whoever struck. True when it started.
func start_answer() -> bool:
	if not _answer_pending:
		return false
	_answer_pending = false
	var runner: ActionRunner = _p.action_runner
	var follow := _casting.follow_action if _casting != null else null
	if runner == null or follow == null or not runner.has_action(follow.action_id):
		return false
	var to: Vector3 = _answer_from - _p.motor.global_position if _answer_from.is_finite() else _p.motor.facing
	to.y = 0.0
	_start(follow, to.normalized() if to.length_squared() > 0.000001 else _p._horizontal_facing(_p.motor.facing))
	# The turned blow's follow-through cannot cut the answer off before it lands.
	_p.grant_invulnerability(ceili((follow.startup_seconds + follow.active_seconds) * ActionRunner.TICKS_PER_SECOND))
	_p.weapon_log.emit("skill_answer", {"id": String(_casting.id), "instance": runner.instance_id})
	return true

class_name AshCompanionKagari
extends Node3D
## Kagari at Kane's side in Morthis (plan 2.2, 2.3 and 5). When Kagari is the player (New Game+), Kane wears this role
## with the same mechanics, so no chapter has two of her. She holds, pulls and shoots knots; in Morthis (ADR-0029) she
## never deals damage and earns Kane nothing. She is not in `arena.grunts`, has no body, hurtbox or collider and no
## physics of her own: the route steps her with step(delta). Time is the Garden clock (logical ticks), so pause stops
## her and True Issen slows her. No RNG. `arena` is anything with `player` and `grunts`.
##
## In the campaign chapters after Morthis, and only while she is Kagari, design lock R04 adds (all PROVISIONAL, each
## with its own switch in companion_tuning.tres): low bow damage on targets she picks (never a boss, never a kill, no
## credit for Kane), an interrupt when an enemy attack lands on her spot (she has no HP), and the Bond tier.
##
## The route calls: spawn(), step() every physics tick, take_press() -> command() for the button, holds() for the
## puppets, shoot_at() for knots, clear() on retry, and souls.offer_to(self) for offering.

signal arrow_landed(at: Vector3)

const Sound := preload("res://game/campaign/morthis/sound.gd")
const SCENE_PATH := "res://game/campaign/morthis/companion/companion.tscn"
const BODY := preload("res://game/campaign/garden/boss/kagari_body.tscn")
const KANE_BODY := preload("res://game/campaign/morthis/companion/kane_body.tscn")
const TUNING := preload("res://game/campaign/morthis/companion/companion_tuning.tres")
const ACTION := &"character_ability"
const EDGE_WINDOW_TICKS := 8
const BODY_HEIGHT := 0.9
## A body in one of these states is left as it is: already helpless, in the air, or gone.
const LEAVE_STATES: Array[String] = ["stagger", "hitstun", "airborne", "getup", "dead"]
const WORLD_MASK := 1
const CAST_TICKS := 24.0
const WHIP_WINDUP_TICKS := 7.0
const WHIP_TICKS := 22.0
const DRAW_TICKS := 10.0
const LOOSE_TICKS := 14.0
const SIGN_TICKS := 40.0
const THREAD_TICKS := 20.0
const GOLD := Color(1.0, 0.76, 0.24)
## Distinguishes the active timer from the recharge and ready ring.
const AMBER := Color(0.95, 0.68, 0.08)
const IVORY := Color(1.0, 0.95, 0.78)
const UMBER := Color(0.16, 0.1, 0.02)
const BOSSES := preload("res://game/weapons/framework/boss_limits.gd")
## An enemy blow further above or below her than this misses her spot.
const STRUCK_HEIGHT_M := 1.5
## Where her bow arrows aim above a body's feet.
const AIM_HEIGHT_M := 1.0

## The Bond tier her HUD card shows; 0 hides it.
static var card_tier := 0

## No command while true (the last knot: the route reads the button itself).
var hushed := false

## True when the R04 companion rules apply to this one.
var _ally := false
## The R04 numbers, read at run time: a property read on the TUNING constant is folded when the script compiles.
var _r04: AshCompanionTuning = TUNING
var _bond := 0
var _bow_left := 0.0
var _hurt_left := 0.0
var _hurt_immune_left := 0.0
## Blows that have already reached her: enemy stable id or bolt instance id -> true.
var _felt: Dictionary = {}

var _arena: Node3D
var _zone: AshGardenStillZone
var _pull_used := false
var _recharge_left := 0.0
var _recharge_started := false
## Ordinary bodies she is holding: body -> its stable_id when she took it.
var _held: Dictionary = {}

## Either companion body: both answer present(pose, progress, jog_rate).
var _body: Node3D
var _fx: Node3D
var _pose := &"idle"
var _pose_age := 0.0
var _jog_rate := 1.0
var _trail: Array[Vector3] = []
var _detour := Vector3.INF
var _trail_scan := -1
var _arrows: Array[Dictionary] = []
var _ring_track: MeshInstance3D
var _ring_fill: MeshInstance3D
var _ring_step := -1
var _ring_flash := 0.0
var _thread: MeshInstance3D
var _thread_left := 0.0
var _thread_to: Node3D
var _signs: Array[Label3D] = []
var _sign_left := 0.0
var _sign_at: Array[Vector3] = []

static func spawn(arena: Node3D, at: Vector3) -> AshCompanionKagari:
	var companion := (load(SCENE_PATH) as PackedScene).instantiate() as AshCompanionKagari
	companion._arena = arena
	arena.add_child(companion)
	companion.global_position = at
	companion.reset_physics_interpolation()
	return companion

func _ready() -> void:
	CharacterKit.ensure_action()
	var player: Node = _player()
	if player != null and player.get_meta("character_id", &"") == CharacterRegistry.DEV_FIGHTER_ID:
		_body = KANE_BODY.instantiate() as Node3D
		add_child(_body)
	else:
		var kagari := BODY.instantiate() as AshGardenKagariBody
		_body = kagari
		add_child(kagari)
		kagari.set_demon(false)
	# The companion's command takes the ability button, so the player's own ability stands down.
	var kit: CharacterKit = CharacterRegistry.current_kit(player) if player != null else null
	if kit != null:
		kit.ability_yielded = true
	_body.position.y = BODY_HEIGHT  # the rig hangs its feet this far under its origin
	_build_look()
	_light_her_edge()
	_ally = _body is AshGardenKagariBody and PlaytestSession.is_campaign() \
		and AshLateChapters.by_id(CampaignBook.chapter) != null
	# A rematch keeps the numbers of the first clear, before these chapters could have earned a Bond.
	if _ally and _r04.bond_enabled and not BossRematch.active():
		_bond = AshCompanionBond.tier_for(AshCompanionBond.chapters_cleared(), _r04.bond_thresholds)
	card_tier = _bond
	_bow_left = _r04.bow_period_ticks

func _exit_tree() -> void:
	card_tier = 0
	_drop_zone()

# ---- the command -------------------------------------------------------------

## True once for each press of the command button, read from the input collector.
func take_press() -> bool:
	var player: Node = _player()
	var collector: Node = player.get("collector") if player != null else null
	if collector == null:
		return false
	var now := int(collector.get("collector_tick"))
	var pressed := false
	while not (collector.consume_edge(ACTION, "pressed", now - EDGE_WINDOW_TICKS, now) as Dictionary).is_empty():
		pressed = true
	return pressed

## `still`, `pull`, `not_ready` or `refused`. Refused and not ready show a small sign; nothing is spent by either.
func command() -> String:
	if not _command_block_reason().is_empty():
		return "refused"
	if _hurt_left > 0.0:
		_show_sign([])
		return "not_ready"
	if is_instance_valid(_zone) and _zone.phase != AshGardenStillZone.Phase.DONE and _zone.phase != AshGardenStillZone.Phase.CRACK:
		if _zone.phase == AshGardenStillZone.Phase.WARN or _pull_used:
			_show_sign([])
			return "not_ready"
		return _pull()
	if _recharge_left > 0.0 or is_instance_valid(_zone):
		_show_sign([])
		return "not_ready"
	_still()
	return "still"

## Read-only HUD snapshot. Seconds and ratio describe the remaining time in the shown phase.
func command_state() -> Dictionary:
	var blocked: String = _command_block_reason()
	if not blocked.is_empty():
		return _command_view("hushed", 0.0, 0.0, blocked)
	if _hurt_left > 0.0:
		return _command_view("interrupted", _hurt_left, _r04.interrupt_ticks, "STRUCK")
	if is_instance_valid(_zone):
		var def: AshGardenZoneDef = _zone.def
		if _zone.phase == AshGardenStillZone.Phase.WARN:
			return _command_view("warn", def.warn_ticks - _zone.age_ticks, def.warn_ticks, "STILL FORMING")
		if _zone.phase == AshGardenStillZone.Phase.ACTIVE:
			var left: float = def.warn_ticks + def.active_ticks - _zone.age_ticks
			if _pull_used:
				return _command_view("spent", left, def.active_ticks, "PULL SPENT")
			return _command_view("pull", left, def.active_ticks, _pull_block_reason(_selected()))
		if _recharge_left <= 0.0:
			var left: float = def.warn_ticks + def.active_ticks + def.crack_ticks - _zone.age_ticks
			return _command_view("spent", left, def.crack_ticks, "WAIT FOR ZONE")
	if _recharge_left > 0.0:
		return _command_view("recharge", _recharge_left, _recharge_total(), "RECHARGING")
	return _command_view("still", 0.0, 0.0, "")

static func _command_view(phase: String, ticks_left: float, phase_ticks: float, reason: String) -> Dictionary:
	return {"phase": phase, "seconds_left": maxf(ticks_left, 0.0) / AshGardenClock.PER_SECOND,
		"ratio": clampf(ticks_left / phase_ticks, 0.0, 1.0) if phase_ticks > 0.0 else 0.0, "reason": reason}

func _command_block_reason() -> String:
	if hushed:
		return "MARK THE KNOT"
	var player: Node = _player()
	if player == null:
		return "UNAVAILABLE"
	return "KANE DOWN" if bool(player.call("is_dead")) else ""

## Puppets ask: is this point inside the active zone?
func holds(at: Vector3) -> bool:
	return is_instance_valid(_zone) and _zone.phase == AshGardenStillZone.Phase.ACTIVE and _inside(at)

## 0 just cracked (or in the zone), 1 ready.
func recharge_ratio() -> float:
	if is_instance_valid(_zone) and _zone.phase != AshGardenStillZone.Phase.CRACK:
		return 0.0
	return clampf(1.0 - _recharge_left / maxf(_recharge_total(), 1.0), 0.0, 1.0)

## Ticks to hold absorb past the wind-up (the souls ask).
func offer_ticks() -> int:
	return TUNING.offer_ticks

## True while souls would help her: recharging, and listening. Otherwise holding absorb heals as usual.
func can_take_offer() -> bool:
	return not hushed and _recharge_left > 0.0

## Souls of `value` have reached her.
func offer(value: int) -> void:
	_recharge_left = maxf(_recharge_left - float(value) * TUNING.offer_value_ticks, 0.0)
	_ring_flash = 20.0

## A visible arrow that always lands. `arrow_landed(at)` is emitted when it does.
func shoot_at(at: Vector3) -> void:
	_face_at(at, 1.0)
	_set_pose(&"draw")
	_arrows.append({"at": at, "age": -DRAW_TICKS, "flight": 0.0, "from": Vector3.ZERO, "node": null})

## Retry: the zone and what hangs in it go, everyone she holds is let go, she is ready and back beside Kane.
func clear() -> void:
	_drop_zone()
	_recharge_left = 0.0
	_recharge_started = false
	_pull_used = false
	_bow_left = _r04.bow_period_ticks
	_hurt_left = 0.0
	_hurt_immune_left = 0.0
	_felt.clear()
	for shot: Dictionary in _arrows:
		if is_instance_valid(shot.node):
			(shot.node as Node).queue_free()
	_arrows.clear()
	_sign_left = 0.0
	_thread_left = 0.0
	_ring_flash = 0.0
	_trail.clear()
	_detour = Vector3.INF
	_trail_scan = -1
	_set_pose(&"idle")
	_return_to_kane()
	_present(0.0)

# ---- the tick ----------------------------------------------------------------

func step(delta: float) -> void:
	var ticks := AshGardenClock.ticks(delta)
	var motor := AshGardenTarget.motor_of(_player())
	if motor == null:
		return
	if bool(_player().call("is_dead")):
		_drop_zone()
	if _ally:
		_step_hurt(ticks)
	if is_instance_valid(_zone):
		_zone.step(delta)
	if is_instance_valid(_zone) and _zone.phase == AshGardenStillZone.Phase.ACTIVE:
		_hold_foes()
	elif not _held.is_empty():
		_release()
	if _zone_spent():
		if not _recharge_started:
			_recharge_started = true
			_recharge_left = _recharge_total()
		else:
			_recharge_left = maxf(_recharge_left - ticks, 0.0)
	_pose_age += ticks
	_follow(motor, delta)
	if _ally:
		_step_bow(ticks)
	_advance_arrows(ticks)
	_present(ticks)

## True from the crack on (or once a zone has been taken away), while a recharge is owed or running.
func _zone_spent() -> bool:
	if is_instance_valid(_zone):
		return _zone.phase == AshGardenStillZone.Phase.CRACK or _zone.phase == AshGardenStillZone.Phase.DONE
	return _recharge_left > 0.0

# ---- still -------------------------------------------------------------------

func _still() -> void:
	var motor := AshGardenTarget.motor_of(_player())
	var at := motor.global_position + Vector3.DOWN * AshPlayerAerial.STAND_HEIGHT
	var foe := _selected()
	if foe != null and not _ignores(foe) and _flat(foe.global_position - at) <= TUNING.select_range_m:
		at = Vector3(foe.global_position.x, _floor_of(foe), foe.global_position.z)
	else:
		var facing: Vector3 = AshGardenShape.flat_dir(motor.facing)
		var ahead := at + facing * TUNING.ahead_m
		var ground := _floor_under(ahead, at.y, 1.0)
		if is_finite(ground):
			at = Vector3(ahead.x, ground, ahead.z)
	_zone = AshGardenStillZone.spawn(get_parent(), _zone_def(), at, Vector3.RIGHT, 1.0, true)
	_zone.auto_step = false
	_zone.enemy_provider = _slowable
	_pull_used = false
	_recharge_started = false
	_face_at(at, 1.0)
	_set_pose(&"cast")
	Sound.play("kagari_still")

## Elites she slows: the zone applies and lifts the slow itself. Nothing is slowed outside the active time.
func _slowable() -> Array:
	if not is_instance_valid(_zone) or _zone.phase != AshGardenStillZone.Phase.ACTIVE:
		return []
	return _foes().filter(func(e: Node3D) -> bool:
		return e is AshElite and not _ignores(e) and _inside(e.global_position) and not _is_airborne(e))

func _hold_foes() -> void:
	var left: float = (_zone.def.warn_ticks + _zone.def.active_ticks - _zone.age_ticks) / AshGardenClock.PER_SECOND
	for body: Variant in _held.keys():
		if not _same_life(body, _held[body]):
			_held.erase(body)
	for foe: Node3D in _foes():
		if foe is AshElite or _ignores(foe) or not _inside(foe.global_position) or _is_slack(foe) or _is_airborne(foe):
			continue
		if String(foe.call("get_state_label")) in LEAVE_STATES:
			continue
		foe.call("stagger", maxf(left, 0.0))
		_held[foe] = int(foe.get("stable_id"))
		_show_held(foe, true)

## The crack: whoever she is still holding stirs at once. A body since recycled is not touched.
func _release() -> void:
	for body: Variant in _held.keys():
		if _same_life(body, _held[body]):
			_show_held(body, false)
		if _same_life(body, _held[body]) and String((body as Node).call("get_state_label")) == "stagger":
			(body as Node).call("stagger", 0.0)
	_held.clear()

## A thin edge distinguishes a held body from a regular stagger; the body's reset clears it too.
func _show_held(body: Node, on: bool) -> void:
	var look: AshEnemyBodyPresenter = body.get("_look")
	if look != null:
		look.held = on

func _same_life(body: Variant, id: int) -> bool:
	return is_instance_valid(body) and int((body as Node).get("stable_id")) == id and not bool((body as Node).call("is_dead"))

func _drop_zone() -> void:
	if is_instance_valid(_zone):
		_zone.clear()
	_zone = null
	_release()

# ---- pull --------------------------------------------------------------------

## Check the current target without calling grapple_response, which changes the target on success.
func _pull_block_reason(foe: Node3D) -> String:
	if foe == null:
		return "AIM AT FOE"
	if _ignores(foe) or foe is AshElite:
		return "TOO HEAVY"
	if _is_airborne(foe):
		return "WAIT FOR LANDING"
	if _is_slack(foe):
		return "WAIT FOR RISE"
	if _flat(foe.global_position - global_position) > TUNING.pull_range_m:
		return "TOO FAR"
	var centre: Vector3 = _zone.global_position
	var from := Vector3(foe.global_position.x, _floor_of(foe), foe.global_position.z)
	if absf(from.y - centre.y) > 0.6:
		return "OTHER LEVEL"
	if _wall_between(from, centre):
		return "PATH BLOCKED"
	if foe.has_method("get_threat") and bool((foe.call("get_threat") as Dictionary).get("in_cue", false)):
		return "WAIT FOR ATTACK"
	if foe.has_method("is_flung") and bool(foe.call("is_flung")):
		return "WAIT FOR LANDING"
	return ""

func _pull() -> String:
	var foe := _selected()
	if not _pull_block_reason(foe).is_empty() \
			or StringName(foe.call("grapple_response", _zone, {"status": {"grapple": {"pull_m": TUNING.pull_stop_m}}})) != &"yank":
		_show_sign([] if foe == null else [foe.global_position + Vector3.UP * 2.5])
		return "refused"
	# The caster sets its world height from its height above the ground, which drops it to y 0 on a raised floor until
	# its next tick. Put it back on its own floor here.
	if foe.has_meta(&"veyr_ground"):
		foe.global_position.y = float(foe.get_meta(&"veyr_ground")) + (foe.call("air_height") if foe.has_method("air_height") else 0.0)
		foe.reset_physics_interpolation()
	_pull_used = true
	var fx := AshCombatFx.find(self)
	if fx != null:
		fx.pull(Vector3(foe.global_position.x, _floor_of(foe), foe.global_position.z), _zone.global_position)
	_thread_to = foe
	_thread_left = THREAD_TICKS
	_face_at(foe.global_position, 1.0)
	_set_pose(&"whip")
	Sound.play("swing_finish")
	return "pull"

# ---- bond --------------------------------------------------------------------

func _recharge_total() -> float:
	if _bond > 0 and _bond >= _r04.bond_recharge_tier:
		return TUNING.recharge_ticks * _r04.bond_recharge_scale
	return TUNING.recharge_ticks

func _zone_def() -> AshGardenZoneDef:
	if _bond <= 0 or _bond < _r04.bond_still_tier or _r04.bond_still_extra_ticks == 0.0:
		return TUNING.zone
	var longer := TUNING.zone.duplicate() as AshGardenZoneDef
	longer.active_ticks += _r04.bond_still_extra_ticks
	return longer

# ---- her own bow -------------------------------------------------------------

## True while a route holds her to a scripted spot: she does not shoot then.
func _scripted() -> bool:
	return false

## She picks the target and looses on her own clock. No command, no RNG.
func _step_bow(ticks: float) -> void:
	if not _r04.bow_enabled or _r04.bow_damage <= 0.0:
		return
	_bow_left = maxf(_bow_left - ticks, 0.0)
	if _bow_left > 0.0 or hushed or _hurt_left > 0.0 or _busy() or _scripted() or not _arrows.is_empty() \
			or bool(_player().call("is_dead")):
		return
	var targets := _bow_targets()
	if targets.is_empty():
		return
	var count := maxi(_r04.bond_arrows, 1) if _bond >= _r04.bond_arrow_tier else 1
	for i: int in count:
		var foe: Node3D = targets[mini(i, targets.size() - 1)]
		_arrows.append({"at": foe.global_position + Vector3.UP * AIM_HEIGHT_M,
			"age": -DRAW_TICKS - _r04.bow_volley_ticks * i, "flight": 0.0, "from": Vector3.ZERO, "node": null,
			"foe": foe, "id": int(foe.get("stable_id"))})
	_bow_left = _r04.bow_period_ticks
	_face_at(targets[0].global_position, 1.0)
	_set_pose(&"draw")
	Sound.play("bow_shot")

## Who she may shoot: Kane's selected enemy first, then the nearest to him.
func _bow_targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var kane := AshGardenTarget.motor_of(_player()).global_position
	for foe: Node3D in _foes():
		if _may_shoot(foe):
			out.append(foe)
	var chosen := _selected()
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		if (a == chosen) != (b == chosen):
			return a == chosen
		var da := _flat(a.global_position - kane)
		var db := _flat(b.global_position - kane)
		return int(a.get("stable_id")) < int(b.get("stable_id")) if da == db else da < db)
	return out

## Never a boss (so no phase gate is ever crossed), never a body her arrow could not leave alive.
func _may_shoot(foe: Node3D) -> bool:
	var receiver := foe.get_node_or_null("HitReceiver") as HitReceiver
	if receiver == null or not receiver.is_alive() or receiver.health <= _r04.bow_min_health:
		return false
	if not foe.visible or _ignores(foe) or BOSSES.boss_of(receiver) != null:
		return false
	if foe.has_method("is_targetable") and not bool(foe.call("is_targetable")):
		return false
	return _flat(foe.global_position - global_position) <= _r04.bow_range_m and not _wall_between(global_position,
		Vector3(foe.global_position.x, _floor_of(foe), foe.global_position.z))

## Her damage goes straight to health and never through apply_damage: no hit event, so no Style, Demon Energy, Mastery
## or soul comes of it, and it cannot take the last point.
func _wound(shot: Dictionary) -> void:
	if not _same_life(shot.foe, shot.id):
		return
	var foe: Node3D = shot.foe
	var receiver := foe.get_node_or_null("HitReceiver") as HitReceiver
	if receiver == null or not receiver.enabled or receiver.health <= _r04.bow_min_health \
			or BOSSES.boss_of(receiver) != null:
		return
	var before := receiver.health
	receiver.health = maxf(before - _r04.bow_damage, _r04.bow_min_health)
	var logger: Variant = _arena.get("logger")
	if logger != null:
		logger.note_ally_hit(int(shot.id), before, receiver.health)
	if foe.has_method("_update_hp_bar"):
		foe.call("_update_hp_bar")
	AshDamageNumber.spawn(foe.get_parent(), foe.global_position + Vector3.UP * 2.2, before - receiver.health, false, GOLD)

# ---- struck ------------------------------------------------------------------

## She has no HP and no body: an enemy blow that lands on her spot only breaks off what she is doing (R04-08).
func _step_hurt(ticks: float) -> void:
	_hurt_left = maxf(_hurt_left - ticks, 0.0)
	_hurt_immune_left = maxf(_hurt_immune_left - ticks, 0.0)
	if _hurt_left <= 0.0 and _pose == &"hurt":
		_set_pose(&"idle")
	if not _r04.interrupt_enabled:
		return
	if _blow_lands() and _hurt_immune_left <= 0.0:
		_interrupt()

## True on the tick a swing, bolt or arrow first reaches her. Each one counts once.
func _blow_lands() -> bool:
	var landed := false
	for foe: Node3D in _foes():
		var id := int(foe.get("stable_id"))
		var swinging: bool = foe is AshGrunt and not foe is AshCaster and (foe as AshGrunt).state == AshGrunt.State.ACTIVE
		if not swinging:
			_felt.erase(id)
		elif not _felt.has(id) and absf(_floor_of(foe) - global_position.y) <= STRUCK_HEIGHT_M \
				and bool(foe.call("strike_contains", global_position)):
			_felt[id] = true
			landed = true
	for shot: Node in _arena.get_children():
		var reach := 0.0
		if shot is AshCasterBolt:
			reach = (shot as AshCasterBolt).hit_radius
		elif shot is AshGardenArrow and (shot as AshGardenArrow).state == AshGardenArrow.State.FLYING:
			reach = (shot as AshGardenArrow).def.hit_radius_m
		else:
			continue
		var at := (shot as Node3D).global_position
		if _felt.has(shot.get_instance_id()) or _flat(at - global_position) > reach \
				or absf(at.y - global_position.y - AIM_HEIGHT_M) > STRUCK_HEIGHT_M:
			continue
		_felt[shot.get_instance_id()] = true
		landed = true
	return landed

## The draw, the cast and a forming Still break. An arrow already in the air, a route's shot, a pulled body and an
## open zone stay as they are.
func _interrupt() -> void:
	_hurt_left = _r04.interrupt_ticks
	_hurt_immune_left = _r04.interrupt_ticks + _r04.interrupt_grace_ticks
	_arrows = _arrows.filter(func(s: Dictionary) -> bool: return not (s.has("foe") and s.node == null))
	_bow_left = _r04.bow_period_ticks
	if _r04.interrupt_breaks_still and is_instance_valid(_zone) and _zone.phase == AshGardenStillZone.Phase.WARN:
		_drop_zone()
		_recharge_left = 0.0
		_recharge_started = false
	_thread_left = 0.0
	_set_pose(&"hurt")
	_show_sign([])
	Sound.play("hit_armored_clank")

# ---- who is who --------------------------------------------------------------

func _player() -> Node:
	return _arena.get("player") if is_instance_valid(_arena) else null

## Living enemies in the order of their stable ids.
func _foes() -> Array:
	var out: Array = (_arena.get("grunts") as Array).filter(func(e: Variant) -> bool:
		return is_instance_valid(e) and e is Node3D and (e as Node).has_method("stagger") and not bool((e as Node).call("is_dead")))
	out.sort_custom(func(a: Node, b: Node) -> bool: return int(a.get("stable_id")) < int(b.get("stable_id")))
	return out

## Kane's locked enemy, else the one his aim has picked.
func _selected() -> Node3D:
	var player: Node = _player()
	var targeting: Variant = player.get("_targeting") if player != null else null
	if targeting == null:
		return null
	var snapshot: Dictionary = targeting.snapshot
	var id := int(snapshot.get("locked_id", 0))
	if id <= 0:
		id = int(snapshot.get("selected_id", 0))
	if id <= 0:
		return null
	# Stable IDs are unique. A read of one selected body needs neither a roster copy nor its sorted order.
	for entry: Variant in _arena.get("grunts"):
		if not is_instance_valid(entry) or not entry is Node3D:
			continue
		var foe: Node3D = entry
		if foe.has_method("stagger") and int(foe.get("stable_id")) == id and not bool(foe.call("is_dead")):
			return foe
	return null

## Morthis keeps his own time.
func _ignores(foe: Node) -> bool:
	return foe.has_method("knot_cut")

static func _is_slack(foe: Node) -> bool:
	return foe.has_method("is_slack") and bool(foe.call("is_slack"))

static func _is_airborne(foe: Node) -> bool:
	var pose: String = String(foe.call("get_state_label"))
	return pose == "airborne" or pose == "getup"

static func _floor_of(foe: Node3D) -> float:
	var height: float = foe.call("air_height") if foe.has_method("air_height") else 0.0
	return float(foe.get_meta(&"veyr_ground", foe.global_position.y - height))

func _inside(at: Vector3) -> bool:
	return _zone.contains(at) and absf(at.y - _zone.global_position.y) <= TUNING.height_band_m

static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

# ---- ground ------------------------------------------------------------------

## Floor height under `at` within `reach` of `near_y`, or INF.
func _floor_under(at: Vector3, near_y: float, reach: float) -> float:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, near_y + reach, at.z), Vector3(at.x, near_y - reach, at.z), WORLD_MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return (hit.position as Vector3).y if not hit.is_empty() and (hit.normal as Vector3).y >= 0.7 else INF

func _wall_between(from: Vector3, to: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.9, to + Vector3.UP * 0.9, WORLD_MASK)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

# ---- following ---------------------------------------------------------------

## Kane's own path is the way that is certainly walkable; a free spot beside him is taken when she can see it.
func _follow(motor: Node3D, delta: float) -> void:
	var feet := motor.global_position + Vector3.DOWN * AshPlayerAerial.STAND_HEIGHT
	var kane := motor as CharacterBody3D
	if kane.is_on_floor() and (_trail.is_empty() or _trail[-1].distance_to(feet) > 0.6):
		_trail.append(feet)
		if _trail.size() > 24:
			_trail.pop_front()
	if global_position.distance_to(feet) > TUNING.leash_m:
		_return_to_kane()
		return
	if _busy():
		return
	var goal := _stand_spot(motor, feet)
	var to := goal - global_position
	var distance := _flat(to)
	# Set off only when clearly out of place, so she does not shuffle with every step he takes.
	if distance < (0.25 if _pose == &"walk" or _pose == &"run" else 1.0):
		if _pose == &"walk" or _pose == &"run":
			_set_pose(&"idle")
		_face_at(motor.global_position, delta * 6.0)
		return
	var fast := distance > (TUNING.jog_stop_m if _pose == &"run" else TUNING.jog_start_m)
	var speed: float = TUNING.run_speed_mps if fast else TUNING.walk_speed_mps
	if fast:
		# Match a moving Kane near the usual catch-up gap so we do not alternate gaits to average his speed.
		var kane_pace := kane.get_real_velocity().dot(AshGardenShape.flat_dir(to))
		if kane_pace > TUNING.walk_speed_mps:
			var catchup: float = (distance - TUNING.jog_start_m) / TUNING.jog_catchup_seconds
			speed = clampf(kane_pace + catchup, TUNING.walk_speed_mps, TUNING.run_speed_mps)
	var step := speed * delta
	if _detour.is_finite() and _flat(_detour - global_position) < 0.18:
		_detour = Vector3.INF
	var next := _ground_step(_detour if _detour.is_finite() else goal, step)
	if not next.is_finite():
		# A safe destination is not enough: its chord across a turn can cut the
		# abyss. Remember a reachable breadcrumb; bound fallback to three probes
		# of at most 6 m apiece per tick and continue the scan next tick if needed.
		_detour = Vector3.INF
		if _trail_scan < 0 or _trail_scan >= _trail.size():
			_trail_scan = _trail.size() - 1
		var checks := 0
		while _trail_scan >= 0 and checks < 3:
			var via: Vector3 = _trail[_trail_scan]
			_trail_scan -= 1
			var gap := _flat(via - global_position)
			if gap < 0.25 or gap > 6.0:
				continue
			checks += 1
			if not _clear_ground_to(via, gap):
				continue
			next = _ground_step(via, step)
			if next.is_finite():
				_detour = via
				_trail_scan = -1
				break
	if not next.is_finite():
		_set_pose(&"idle")
		return
	var traveled := next - global_position
	global_position = next
	if AshGardenShape.flat(traveled).is_zero_approx():
		_set_pose(&"idle")
		return
	_turn_toward(traveled, delta * 14.0)
	_jog_rate = speed / TUNING.run_speed_mps
	_set_pose(&"run" if fast else &"walk")

## Probe from above the 0.9 m parapets/well; starting inside one can hit the
## floor below and place a follower through a solid even when Y looks correct.
func _walking_floor(at: Vector3, near_y: float) -> float:
	var y := _floor_under(at, near_y, 1.05)
	return y if is_finite(y) and absf(y - near_y) <= 0.6 else INF

## A step owns a measured floor height, never the interpolated Y between endpoints.
func _ground_step(goal: Vector3, limit: float) -> Vector3:
	var flat := Vector3(goal.x, global_position.y, goal.z)
	var next := global_position.move_toward(flat, limit)
	var floor_y := _walking_floor(next, global_position.y)
	if not is_finite(floor_y):
		return Vector3.INF
	next.y = floor_y
	return Vector3.INF if _wall_between(global_position, next) else next

func _clear_ground_to(goal: Vector3, distance: float) -> bool:
	if _wall_between(global_position, goal):
		return false
	var y := global_position.y
	var count := ceili(distance / 0.4)
	for i: int in range(1, count + 1):
		var at := global_position.lerp(goal, float(i) / count)
		y = _walking_floor(at, y)
		if not is_finite(y):
			return false
	return absf(y - goal.y) < 0.4

## The newest point of his path that is a follow distance behind him, or the next one toward it.
func _trail_point(feet: Vector3) -> Vector3:
	while _trail.size() > 1 and _trail[0].distance_to(global_position) < 0.25:
		_trail.pop_front()
	return _trail[0] if not _trail.is_empty() else feet

## Behind or beside him, never between him and the camera, not in front of his face and not on an enemy.
func _stand_spot(motor: Node3D, feet: Vector3) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var toward := AshGardenShape.flat_dir(camera.global_basis.z) if camera != null else Vector3(1, 0, 1).normalized()
	var facing: Vector3 = AshGardenShape.flat_dir(motor.facing)
	var best := Vector3.INF
	var best_cost := INF
	for degrees: float in [105.0, -105.0, 140.0, -140.0, 175.0]:
		var spot := feet + toward.rotated(Vector3.UP, deg_to_rad(degrees)) * TUNING.follow_distance_m
		var ground := _walking_floor(spot, feet.y)
		if not is_finite(ground) or _wall_between(feet, spot):
			continue
		spot.y = ground
		var cost := _flat(spot - global_position)
		if AshGardenShape.flat_dir(spot - feet).dot(facing) > 0.7:
			cost += 4.0
		for foe: Node3D in _foes():
			if _flat(foe.global_position - spot) < TUNING.enemy_clearance_m:
				cost += 6.0
		if cost < best_cost:
			best = spot
			best_cost = cost
	return best if best.is_finite() else _trail_point(feet)

func _return_to_kane() -> void:
	var motor := AshGardenTarget.motor_of(_player())
	if motor == null:
		return
	var feet := motor.global_position + Vector3.DOWN * AshPlayerAerial.STAND_HEIGHT
	var landing := _stand_spot(motor, feet)
	var ground := _walking_floor(landing, feet.y)
	if not is_finite(ground):
		return
	global_position = Vector3(landing.x, ground, landing.z)
	_detour = Vector3.INF
	_trail_scan = -1
	reset_physics_interpolation()

func _face_at(at: Vector3, weight: float) -> void:
	var to := at - global_position
	if _flat(to) > 0.05:
		_turn_toward(to, weight)

func _turn_toward(direction: Vector3, weight: float) -> void:
	rotation.y = lerp_angle(rotation.y, AshGardenShape.yaw_of(direction), clampf(weight, 0.0, 1.0))

# ---- poses -------------------------------------------------------------------

func _busy() -> bool:
	return _pose == &"cast" or _pose == &"whip" or _pose == &"draw" or _pose == &"loose" or _pose == &"hurt"

func _set_pose(pose: StringName) -> void:
	if pose != _pose:
		_pose = pose
		_pose_age = 0.0

func _present_body() -> void:
	match _pose:
		&"cast":
			_body.call(&"present", &"cast", _pose_age / CAST_TICKS)
			if _pose_age >= CAST_TICKS:
				_set_pose(&"idle")
		&"whip":
			if _pose_age < WHIP_WINDUP_TICKS:
				_body.call(&"present", &"arc_windup", _pose_age / WHIP_WINDUP_TICKS)
			else:
				_body.call(&"present", &"arc_swing", (_pose_age - WHIP_WINDUP_TICKS) / (WHIP_TICKS - WHIP_WINDUP_TICKS))
			if _pose_age >= WHIP_TICKS:
				_set_pose(&"idle")
		&"draw":
			_body.call(&"present", &"draw", _pose_age / DRAW_TICKS)
			if _pose_age >= DRAW_TICKS:
				_set_pose(&"loose")
		&"loose":
			_body.call(&"present", &"loose", _pose_age / LOOSE_TICKS)
			if _pose_age >= LOOSE_TICKS:
				_set_pose(&"idle")
		&"hurt":
			_body.call(&"present", &"hop", _pose_age / maxf(_r04.interrupt_ticks, 1.0))
		&"run":
			_body.call(&"present", &"run", 0.0, _jog_rate)
		&"walk":
			_body.call(&"present", &"walk", 0.0)
		_:
			_body.call(&"present", &"idle", 0.0)

# ---- arrows ------------------------------------------------------------------

func _advance_arrows(ticks: float) -> void:
	var landed: Array[Vector3] = []
	for shot: Dictionary in _arrows:
		shot.age += ticks
		if shot.age < 0.0:
			continue
		# Her own arrows follow the body they were loosed at.
		if shot.has("foe") and _same_life(shot.foe, shot.id):
			shot.at = (shot.foe as Node3D).global_position + Vector3.UP * AIM_HEIGHT_M
		var at: Vector3 = shot.at
		if shot.node == null:
			shot.from = global_position + Vector3.UP * 1.35
			shot.flight = maxf((shot.from as Vector3).distance_to(at) / TUNING.arrow_speed_mps * 60.0, TUNING.arrow_min_ticks)
			shot.node = _arrow_node()
		var t := clampf(shot.age / shot.flight, 0.0, 1.0)
		var from: Vector3 = shot.from
		var rise := Vector3.UP * minf(from.distance_to(at) * 0.06, 0.8)
		var here := from.lerp(at, t) + rise * sin(PI * t)
		var ahead := (at - from) + rise * PI * cos(PI * t)
		var node: Node3D = shot.node
		node.global_position = here
		if not ahead.is_zero_approx():
			node.global_basis = Basis.looking_at(ahead.normalized(), Vector3.RIGHT if absf(ahead.normalized().y) > 0.99 else Vector3.UP)
		if t >= 1.0:
			# Wait out Kane's unsettled hit on the same body, so her damage never feeds its weapon-matchup correction.
			if shot.has("foe") and _same_life(shot.foe, shot.id):
				var receiver := (shot.foe as Node).get_node_or_null("HitReceiver") as HitReceiver
				if receiver != null and receiver.has_pending_reactions():
					continue
			node.queue_free()
			shot.done = true
			if shot.has("foe"):
				_wound(shot)
			else:
				landed.append(at)  # a route's shot: routes listen for arrow_landed
			var fx := AshCombatFx.find(self)
			if fx != null:
				fx.arrow_lands(at, from)
	_arrows = _arrows.filter(func(s: Dictionary) -> bool: return not s.has("done"))
	for at: Vector3 in landed:
		arrow_landed.emit(at)

func _arrow_node() -> Node3D:
	var node := Node3D.new()
	var model := AshArrowVisual.model_node()
	model.scale = Vector3(3.5, 3.5, 1.5)
	node.add_child(model)
	var tail := BoxMesh.new()
	tail.size = Vector3(0.07, 0.07, 1.6)
	var streak := AshGardenShape.instance(tail, AshGardenShape.material(Color(GOLD, 0.8), 6))
	streak.position.z = 0.9
	node.add_child(streak)
	_fx.add_child(node)
	return node

# ---- presentation ------------------------------------------------------------

## An ivory-gold edge on her, the demon's rim in her own colour: her dark clothes keep a silhouette on a dark floor.
## Kane's model carries its own rim, so he gets only a thin edge and keeps his face overlay.
func _light_her_edge() -> void:
	var kane := _body is AshCompanionKaneBody
	var rim := ShaderMaterial.new()
	rim.shader = AshGardenKagariBody.RIM_SHADER
	rim.set_shader_parameter(&"rim_color", GOLD)
	rim.set_shader_parameter(&"power", 4.5 if kane else 2.2)
	rim.set_shader_parameter(&"strength", 0.35 if kane else 1.1)
	for mesh: Node in _body.find_children("*", "MeshInstance3D", true, false):
		if not kane or (mesh as MeshInstance3D).material_overlay == null:
			(mesh as MeshInstance3D).material_overlay = rim

func _build_look() -> void:
	_fx = Node3D.new()
	_fx.name = "Fx"
	_fx.top_level = true
	_fx.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_fx)
	_ring_track = _flat_part(AshGardenShape.band_mesh(0.52, 0.72, 0.0, 360.0), Color(UMBER, 0.75), 2)
	_ring_track.add_child(AshGardenShape.instance(AshGardenShape.band_mesh(0.72, 0.76, 0.0, 360.0),
		AshGardenShape.material(Color(GOLD, 0.8), 3)))
	_ring_fill = _flat_part(AshGardenShape.band_mesh(0.56, 0.68, 0.0, 360.0), GOLD, 3)
	var strip := BoxMesh.new()
	strip.size = Vector3(0.09, 0.09, 1.0)
	var thread_mat := AshGardenShape.material(IVORY, 7)
	thread_mat.no_depth_test = true
	_thread = AshGardenShape.instance(strip, thread_mat)
	_fx.add_child(_thread)
	for i in 2:
		var cross := Label3D.new()
		cross.text = "✕"
		cross.font_size = 96
		cross.outline_size = 34
		cross.pixel_size = 0.0075
		cross.modulate = IVORY
		cross.outline_modulate = UMBER
		cross.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		cross.no_depth_test = true
		cross.render_priority = 12
		cross.outline_render_priority = 11
		cross.visible = false
		_fx.add_child(cross)
		_signs.append(cross)
	_thread.visible = false

func _flat_part(mesh: Mesh, color: Color, priority: int) -> MeshInstance3D:
	var part := AshGardenShape.instance(mesh, AshGardenShape.material(color, priority))
	_fx.add_child(part)
	return part

## The sign for "no": a cross over her, and over whom she would not take.
func _show_sign(extra: Array) -> void:
	_sign_at = [Vector3.INF]
	for at: Vector3 in extra:
		_sign_at.append(at)
	_sign_left = SIGN_TICKS

func _present(ticks: float) -> void:
	_present_body()
	_ring_flash = maxf(_ring_flash - ticks, 0.0)
	var ratio := recharge_ratio()
	var active: bool = is_instance_valid(_zone) and _zone.phase == AshGardenStillZone.Phase.ACTIVE
	if active:
		var remaining: float = _zone.def.warn_ticks + _zone.def.active_ticks - _zone.age_ticks
		ratio = clampf(remaining / _zone.def.active_ticks, 0.0, 1.0)
	var step_now := int(ratio * 72.0)
	if step_now != _ring_step:
		_ring_step = step_now
		_ring_fill.mesh = AshGardenShape.band_mesh(0.56, 0.68, 0.0, 360.0 * step_now / 72.0) if step_now > 0 else null
	for part: MeshInstance3D in [_ring_track, _ring_fill]:
		part.global_position = global_position + Vector3.UP * (0.035 if part == _ring_track else 0.04)
		part.scale = Vector3.ONE * (1.0 + 0.5 * _ring_flash / 20.0)
	var ring_color: Color = IVORY if ratio >= 1.0 or _ring_flash > 0.0 else GOLD
	(_ring_fill.material_override as StandardMaterial3D).albedo_color = AMBER if active else ring_color
	_thread_left = maxf(_thread_left - ticks, 0.0)
	_thread.visible = _thread_left > 0.0 and is_instance_valid(_thread_to)
	if _thread.visible:
		var hand := global_position + Vector3.UP * 1.3
		var to := _thread_to.global_position + Vector3.UP * 1.1
		var span := to - hand
		if span.length() > 0.05:
			_thread.global_transform = Transform3D(Basis.looking_at(span.normalized()).scaled_local(Vector3(1.0, 1.0, span.length())), hand + span * 0.5)
	_sign_left = maxf(_sign_left - ticks, 0.0)
	for i in _signs.size():
		var shown := _sign_left > 0.0 and i < _sign_at.size()
		_signs[i].visible = shown
		if shown:
			var at: Vector3 = global_position + Vector3.UP * 2.35 if _sign_at[i] == Vector3.INF else _sign_at[i]
			var shake := sin(_sign_left * 1.2) * 0.12 * maxf(_sign_left - SIGN_TICKS * 0.5, 0.0) / (SIGN_TICKS * 0.5)
			var camera := get_viewport().get_camera_3d()
			var right := camera.global_basis.x if camera != null else Vector3.RIGHT
			_signs[i].global_position = at + right * shake

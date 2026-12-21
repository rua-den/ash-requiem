extends SmokeBase
## Native Combat Lab bolt/guard battery. Lifecycle changes are controlled; the shooter fires autonomously.

const FIXTURE_LETHAL := {"damage": 200.0, "style_event": "test_owner_death"}
const SCENARIOS: Array[String] = [
	"live", "dead", "parked", "recycled", "freed_decoy", "receiver_changed", "off_roster",
	"post_arm", "mid_dash", "no_accepted_hit", "counter_live", "counter_stale", "guard_callback_reuse",
	"impact_recycle", "old_receipt", "vigil_live", "vigil_abort", "vigil_stale", "vigil_overlap",
	"later_ordinary_kill", "foreign_marker", "elite_execution",
]

var _arena: Node
var _player: Node3D
var _guards: Array[Dictionary] = []
var _strikes: Array[Dictionary] = []
var _successful: Array[Dictionary] = []
var _links: Array[int] = []
var _counters: Array[Dictionary] = []
var _new_owner: AshCaster
var _guard_replaced_original := false


func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code as Key
	event.physical_keycode = code as Key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tick() -> void:
	await physics_frame
	await create_timer(0.0).timeout


func _bolt_distance(bolt: AshCasterBolt) -> float:
	var off: Vector3 = bolt.global_position - _player.motor.global_position
	return Vector2(off.x, off.z).length()


func _record_hit(actor: Node, event: Dictionary) -> void:
	var style := String(event.get("style_event", ""))
	if style.begins_with("issen"):
		_strikes.append({"owner": int(actor.get("stable_id")), "style": style, "damage": float(event.get("damage", 0.0))})


func _run() -> void:
	IsolatedUserConfig.begin("deflect_owner_lifecycle")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.endless = true
	PlaytestSession.fixed_seed = 371
	_receipt_boundary()
	var args := OS.get_cmdline_user_args()
	for name: String in SCENARIOS:
		if not args.is_empty() and not args.has(name):
			continue
		await _case(name)
		_key(KEY_L, false)
		_arena.queue_free()
		await _frames(7)
		Engine.time_scale = 1.0
	SkillTreeFlags.enabled = false
	SkillRuntime.profile = null
	IsolatedUserConfig.end()
	_finish("DEFLECT_OWNER_LIFECYCLE")


func _receipt_boundary() -> void:
	var receiver := HitReceiver.new()
	receiver.receiver_id = 900
	root.add_child(receiver)
	receiver.enable_reactions()
	receiver.apply_damage({"damage": 1.0})
	_check(receiver.begin_damage_receipt() == null, "a pending earlier event cannot sign a new receipt")
	receiver.drain_reactions(func(_event: Dictionary) -> void:
		_check(receiver.begin_damage_receipt() == null, "draining the final event is still not a fresh boundary"))
	var refused := receiver.begin_damage_receipt()
	_check(refused != null, "clean receiver starts explicit capture")
	if refused != null:
		receiver.end_damage_receipt(HitReceiver.DamageReceipt.new())
		_check(receiver.begin_damage_receipt() == null, "a foreign handle cannot release the active attempt")
		var invalid := receiver.apply_damage({"damage": -1.0})
		var later := receiver.apply_damage({"damage": 2.0})
		_check(invalid.is_empty() and not later.is_empty() and refused.accepted.is_empty(),
			"first refusal consumes the attempt, and a later ordinary hit cannot replace its empty receipt")
		receiver.end_damage_receipt(refused)
	receiver.drain_reactions(func(_event: Dictionary) -> void: pass)
	var good := receiver.begin_damage_receipt()
	_check(good != null, "exact release reopens a clean receiver")
	if good != null:
		var delivered := receiver.apply_damage({"damage": 1.0})
		receiver.apply_damage({"damage": 2.0})
		_check(not good.accepted.is_empty() and good.accepted.is_read_only() and is_same(delivered, good.accepted)
			and not is_same(receiver.last_event, good.accepted) and receiver.begin_damage_receipt() == null,
			"only the exact immutable first accepted event is retained; scope remains exclusive")
		receiver.end_damage_receipt(good)
	receiver.drain_reactions(func(_event: Dictionary) -> void: pass)
	var previous_life := receiver.begin_damage_receipt()
	_check(previous_life != null, "single original life opens another fresh receipt")
	if previous_life != null:
		receiver.reset_health()
		receiver.receiver_id += 1
		var wrong := receiver.apply_damage({"damage": 5.0})
		_check(wrong.is_empty() and previous_life.invalidated and previous_life.accepted.is_empty() and receiver.hit_count == 0,
			"reset or replacement before delivery cannot spend the old bound receipt on this receiver")
		receiver.end_damage_receipt(previous_life)
	receiver.queue_free()


func _setup(name: String) -> void:
	_guards.clear()
	_strikes.clear()
	_successful.clear()
	_links.clear()
	_counters.clear()
	_new_owner = null
	_guard_replaced_original = false
	SkillTreeFlags.enabled = name.begins_with("vigil") or name in ["no_accepted_hit", "old_receipt"]
	SkillRuntime.profile = SkillProfile.new() if SkillTreeFlags.enabled else null
	if SkillRuntime.profile != null:
		SkillRuntime.profile.unlocked["vigil_longer_breath"] = "b"
	_arena = (load(PlaytestSession.ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	current_scene = _arena
	_arena.set_physics_process(false) # Only wave scheduling stops; native actors/input/bolt keep running.
	_player = _arena.player
	var weapon: StringName = &"gauntlets" if name.begins_with("counter") else &"katana"
	var loadout: WeaponLoadout = WeaponRegistry.build_loadout([weapon])
	if name in ["no_accepted_hit", "old_receipt", "vigil_overlap"]:
		var fixture := loadout.slots[0].duplicate() as WeaponDef
		if name == "vigil_overlap":
			# Preserve the real earlier completion while the second caster winds up and fires.
			fixture.issen_slowmo_seconds = 16.0
		else:
			# Real live owner and receiver, but negative damage must be rejected.
			fixture.issen_deflect_payload = {&"damage": -1.0, &"posture": 50.0}
		loadout.slots[0] = fixture
	_check(_player.set_loadout(loadout) and _player.active_weapon().id == weapon, "%s equips %s" % [name, weapon])
	_check(_player.active_weapon().issen_slowmo_lead_ticks == (3 if SkillTreeFlags.enabled else 0),
		"%s uses actual activated Vigil B +3 or stock zero preview timing" % name)
	_player.motor.global_position = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD
	_player.motor.reset_physics_interpolation()
	_player.damaged.connect(func(row: Dictionary) -> void:
		if row.get("attack", "") == "caster_bolt":
			_guards.append(row))
	_player.issen_performed.connect(func(kind: String, actor: Node) -> void:
		_successful.append({"kind": kind, "owner": int(actor.get("stable_id")) if is_instance_valid(actor) else 0}))
	_player.issen_chain.connect(func(link: int, _kind: String, _actor: Node) -> void:
		_links.append(link))
	_player.weapon_log.connect(func(event: String, row: Dictionary) -> void:
		if event == "counter":
			_counters.append(row))
	await _frames(12)


func _replace_owner(caster: AshCaster, original_id: int, context: String) -> void:
	var where := caster.global_position
	_arena.despawn_enemy(caster)
	_new_owner = _arena.spawn_enemy(&"caster", where) as AshCaster
	_check(_new_owner == caster and _new_owner.stable_id != original_id
		and _new_owner.receiver.receiver_id == _new_owner.stable_id and _new_owner.receiver.is_alive(),
		"%s arena pool reuses same Node with a new live stable and receiver ID" % context)


func _earn_previous_slowmo() -> int:
	var grunt := _arena.spawn_enemy(&"grunt", Vector3(0, 0, -2.5)) as AshGrunt
	for i: int in range(240):
		await _tick()
		if _player._issen_candidate() == grunt:
			break
	_check(_player._issen_candidate() == grunt, "ordinary native Grunt opens a genuine True-Issen cue")
	_tap(KEY_F)
	for i: int in range(25):
		await _tick()
		if not _successful.is_empty():
			break
	var earned: bool = _successful == [{"kind": "true", "owner": grunt.stable_id}] and _player.chain_count() == 1
	_check(earned and bool(_player.get("_slowmo_active")) and Engine.time_scale < 1.0,
		"a previously accepted native True Issen really earned a separate slowmo")
	_player.motor.global_position = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD
	_player.motor.reset_physics_interpolation()
	return int(_player.get("_slowmo_end_tick"))


func _case(name: String) -> void:
	await _setup(name)
	if name == "elite_execution":
		await _elite_execution_case()
		return
	var had_prior := name == "vigil_overlap"
	var prior_end_tick := await _earn_previous_slowmo() if had_prior else -1
	if had_prior:
		_check(prior_end_tick > _player.physics_tick, "previous earned Issen has a live future deadline")
	var caster := _arena.spawn_enemy(&"caster", Vector3(0, 0, -7)) as AshCaster
	caster.hit_taken.connect(_record_hit)
	var bolt: AshCasterBolt
	for i: int in range(720 if had_prior else 235):
		await _tick()
		if is_instance_valid(caster.last_bolt):
			bolt = caster.last_bolt
			break
	_check(bolt != null and caster.bolts_fired == 1, "%s real caster fired a stock bolt" % name)
	if bolt == null:
		return
	var owner_id: int = int(bolt.get("_caster_id"))
	var hp_before: float = _player.health
	var guard_range := 0.81 if had_prior else 1.72
	var min_guard_range := 0.65 if had_prior else 1.48
	for i: int in range(380 if had_prior else 80):
		if not is_instance_valid(bolt) or _bolt_distance(bolt) <= guard_range:
			break
		await _tick()
	var near := is_instance_valid(bolt) and _bolt_distance(bolt) > min_guard_range and _guards.is_empty()
	_check(near, "%s stock bolt approaches before guard or lifecycle injection" % name)
	if not near:
		return
	var decoy: AshGrunt
	match name:
		"live":
			_check(_player._find_attacker({}, caster.global_position) == caster and _player._find_attacker({"attacker": caster}, caster.global_position) == caster,
				"identity-free proximity and direct-only legacy input may still resolve a live roster owner")
			_check(_player._find_attacker({"attacker_id": owner_id + 10}, caster.global_position) == null
				and _player._find_attacker({"attacker_id": owner_id, "attacker": null}, caster.global_position) == null
				and _player._find_attacker({"attacker_id": owner_id + 10, "attacker": caster}, caster.global_position) == null,
				"an explicit missing ID, null owner or mismatched object has no proximity fallback")
		"dead":
			caster.receiver.apply_damage(FIXTURE_LETHAL)
		"parked", "counter_stale":
			_arena.despawn_enemy(caster)
			_check(caster.is_dead() and caster.receiver.is_alive() and not _player._valid_candidates().has(caster),
				"%s parked owner can retain HP but is absent from roster" % name)
		"recycled":
			_replace_owner(caster, owner_id, name)
		"freed_decoy":
			_arena.despawn_enemy(caster)
			caster.queue_free()
			# Inside the old proximity fallback without turning the shared guard away from the bolt.
			decoy = _arena.spawn_enemy(&"grunt", Vector3(0.66, 0.0, -0.84)) as AshGrunt
			decoy.set_physics_process(false)
			decoy.hit_taken.connect(_record_hit)
		"receiver_changed":
			caster.receiver.receiver_id = owner_id + 10
		"off_roster":
			_player.set_target_candidates([])
		"guard_callback_reuse":
			_player.damaged.connect(func(row: Dictionary) -> void:
				if row.get("attack") == "caster_bolt" and row.get("outcome") == "perfect_guard":
					_guard_replaced_original = true
					_replace_owner(caster, owner_id, name))
	_key(KEY_L, true)
	for i: int in range(22):
		await _tick()
		if not _guards.is_empty():
			break
	_check(_guards.size() == 1 and _guards[0].outcome == "perfect_guard" and _guards[0].attacker_id == owner_id
		and _player.health == hp_before and not is_instance_valid(bolt),
		"%s remains exactly one successful physical Perfect Guard, old bolt ID and no HP cost" % name)
	if _guards.is_empty() or _guards[0].outcome != "perfect_guard":
		return
	var armed_expected: bool = name in [
		"live", "post_arm", "mid_dash", "no_accepted_hit", "counter_live", "impact_recycle",
		"old_receipt", "vigil_live", "vigil_abort", "vigil_stale", "vigil_overlap",
		"later_ordinary_kill", "foreign_marker",
	]
	var ready: bool = _player._deflect_ready()
	_check(ready == armed_expected, "%s readiness uses current owner life" % name)
	if armed_expected and is_instance_valid(caster):
		_check(_player.get("_deflect_target") == caster and caster.state == AshCaster.State.STAGGER,
			"%s arms and staggers only the original live owner" % name)
	elif is_instance_valid(caster):
		_check(caster.state != AshCaster.State.STAGGER, "%s a stale or changed owner never gets staggered" % name)
	if name == "guard_callback_reuse":
		_check(_guard_replaced_original and is_instance_valid(_new_owner), "guard callback really replaced the source before bolt returned")
	if name == "freed_decoy":
		_check(decoy.global_position.distance_to(_guards[0].attacker_position) < 1.5 and decoy.receiver.is_alive(),
			"live decoy really was within the legacy proximity cutoff at the parry")
		# Exclude a legitimate ordinary Light hit after the stale follow-up is refused.
		decoy.global_position = Vector3(1.0, 0.0, 1.3)
		decoy.reset_physics_interpolation()
	if name in ["post_arm", "vigil_stale"]:
		caster.receiver.apply_damage(FIXTURE_LETHAL)
		await _tick()
		_check(not _player._deflect_ready(), "death after arm invalidates pending follow-up")
	if name == "counter_live":
		# Place the valid original guard owner inside this ordinary counter's melee range.
		caster.global_position = Vector3(0, 0, -1.35)
		caster.reset_physics_interpolation()
	_key(KEY_L, false)
	_tap(KEY_J)
	await _tick()
	await _tick()
	var started_dash: bool = int(_player.get("_issen_left")) > 0
	var started_action: StringName = _player.action_runner.current_action_id
	if name in ["live", "mid_dash", "no_accepted_hit", "impact_recycle", "old_receipt",
		"vigil_live", "vigil_abort", "vigil_overlap", "later_ordinary_kill", "foreign_marker"]:
		_check(started_dash and _player.get("_issen_target") == caster and int(_player.get("_issen_left")) == 7,
			"%s original Katana dash begins on the old authored tick" % name)
	elif name == "counter_live":
		_check(not started_dash and started_action == &"gauntlets_counter", "live Gauntlets keeps the ordinary counter action")
	else:
		_check(not started_dash and started_action != &"gauntlets_counter", "%s stale owner creates neither Deflect travel nor a counter action" % name)
	if name == "mid_dash" and started_dash:
		var stop: Vector3 = _player.motor.global_position
		caster.receiver.apply_damage(FIXTURE_LETHAL)
		await _tick()
		var delta: Vector3 = _player.motor.global_position - stop
		_check(int(_player.get("_issen_left")) == 0 and Vector2(delta.x, delta.z).length() < 0.02,
			"active Deflect immediately stops after owner death instead of travelling blindly")
	if name == "impact_recycle" and started_dash:
		caster.set_physics_process(false)
		caster.hit_taken.connect(func(_actor: Node, event: Dictionary) -> void:
			if event.get("style_event") == "test_older_queued_hit":
				_replace_owner(caster, owner_id, name))
		caster.receiver.apply_damage({"damage": 1.0, "style_event": "test_older_queued_hit"})
		_check(caster.receiver.has_pending_reactions(), "older stock receiver event really queued for impact boundary")
	var old: Dictionary = {}
	if name == "old_receipt" and started_dash:
		caster.set_physics_process(false)
		old = caster.receiver.apply_damage({"damage": 1.0, "style_event": &"issen_deflect"})
		_check(caster.receiver.has_pending_reactions(), "previous accepted same-style event really queued before this rejected attempt")
	var kill_events: Array[Dictionary] = []
	var ordinary_borrowed: Array[bool] = [false]
	var prior_marker: RefCounted = null
	if name in ["later_ordinary_kill", "foreign_marker"] and started_dash:
		# Controlled health separates the stock 40-point nonlethal receipt from the later accepted kill.
		caster.receiver.max_health = 100.0
		caster.receiver.health = 100.0
		if name == "foreign_marker":
			prior_marker = RefCounted.new()
			caster.set_meta(&"issen_kill", prior_marker)
		else:
			caster.hit_taken.connect(func(_actor: Node, event: Dictionary) -> void:
				kill_events.append(event)
				if event.get("style_event") == "issen_deflect":
					caster.receiver.apply_damage({"damage": 100.0, "style_event": "test_following_ordinary"})
				elif event.get("style_event") == "test_following_ordinary":
					ordinary_borrowed[0] = caster.has_meta(&"issen_kill"))
	var slowed: bool = Engine.time_scale < 1.0
	var preview_at := -1
	var lead_at := -1000
	var abort_at := -1
	for i: int in range(30):
		await _tick()
		slowed = slowed or Engine.time_scale < 1.0
		var left := int(_player.get("_issen_left"))
		if lead_at == -1000 and Engine.time_scale < 1.0:
			lead_at = left
		if bool(_player.get("_deflect_slowmo_preview")) and preview_at < 0:
			preview_at = left
			if name in ["vigil_abort", "vigil_overlap"]:
				abort_at = _player.physics_tick
				caster.receiver.apply_damage(FIXTURE_LETHAL)
	if name in ["live", "vigil_live", "later_ordinary_kill", "foreign_marker"]:
		_check(_strikes == [{"owner": owner_id, "style": "issen_deflect", "damage": 40.0}]
			and _successful == [{"kind": "deflect", "owner": owner_id}] and _player.chain_count() == 1 and slowed,
			"original Katana owner accepts exactly the old 40 payload and earns one completion, chain and slowmo")
		_check(lead_at == (3 if name == "vigil_live" else 0) and preview_at == (3 if name == "vigil_live" else -1),
			"%s lawful +3/stock slowmo starts on its original authored tick" % name)
	else:
		var prior_only: bool = _successful.size() == 1 and _successful[0].kind == "true" if had_prior else _successful.is_empty()
		var prior_or_old_strikes: bool = _strikes == [{"owner": owner_id, "style": "issen_deflect", "damage": 1.0}] if name == "old_receipt" else _strikes.is_empty()
		_check(prior_only and _links.is_empty() and prior_or_old_strikes and (_player.chain_count() == 0 or had_prior),
			"%s no fabricated current strike, completion or chain" % name)
		var expect_preview: bool = name in ["no_accepted_hit", "old_receipt", "vigil_abort", "vigil_overlap"]
		_check(preview_at == (3 if expect_preview else -1) and bool(_player.get("_deflect_slowmo_preview")) == false,
			"%s changes only its own preview at the right tick and has no leaked preview" % name)
		_check((Engine.time_scale < 1.0 and bool(_player.get("_slowmo_active")) and int(_player.get("_slowmo_end_tick")) == prior_end_tick)
			if had_prior else is_equal_approx(Engine.time_scale, 1.0),
			"%s aborted or refused follow up does not leak/overwrite the earlier earned slowmo" % name)
		if not expect_preview and not had_prior:
			_check(not slowed, "%s no new slowmo at any point" % name)
		if name in ["vigil_abort", "vigil_overlap"]:
			_check(abort_at >= 0 and caster.is_dead() and int(_player.get("_issen_left")) == 0,
				"%s original owner really dies after preview starts, during travel" % name)
	if name == "live":
		_check(caster.is_dead() and _arena.souls.rules.souls.size() == 1
			and bool(_arena.souls.rules.souls[0].issen_kill) and not caster.has_meta(&"issen_kill"),
			"actual lethal Katana receipt generates exactly one tagged soul and leaves no stale marker")
		print("DEFLECT_KILL_CREDIT mode=direct_lethal soul=%s" % str(_arena.souls.rules.souls))
	if name == "later_ordinary_kill":
		_check(kill_events.size() == 2 and kill_events[0].style_event == "issen_deflect"
			and kill_events[0].health_before == 100.0 and kill_events[0].health_after == 60.0
			and kill_events[1].style_event == "test_following_ordinary"
			and kill_events[1].health_before == 60.0 and kill_events[1].health_after == 0.0
			and kill_events[0].is_read_only() and kill_events[1].is_read_only(),
			"native 40 Deflect was nonlethal, then a separately accepted 100 ordinary event killed the caster")
		_check(not ordinary_borrowed[0] and caster.is_dead() and _arena.souls.rules.souls.size() == 1
			and not bool(_arena.souls.rules.souls[0].issen_kill),
			"later ordinary killing receipt cannot borrow the Deflect marker; actual soul is plain")
		print("DEFLECT_KILL_CREDIT mode=later_ordinary_kill events=%s ordinary_borrowed=%s soul=%s"
			% [kill_events, ordinary_borrowed[0], _arena.souls.rules.souls])
	if name == "foreign_marker":
		_check(caster.receiver.is_alive() and caster.receiver.health == 60.0
			and caster.has_meta(&"issen_kill") and is_same(caster.get_meta(&"issen_kill"), prior_marker),
			"nonlethal receipt never replaces or cleans a marker owned by another transaction")
	_check(_counters.size() == (1 if name == "counter_live" else 0), "%s counter event only for the original live Gauntlets target" % name)
	if name == "counter_live":
		_check(caster.receiver.hit_count == 1 and is_equal_approx(caster.receiver.max_health - caster.receiver.health, 20.0),
			"live original Gauntlets recipient accepts the unchanged 20 HP counter")
	if name == "no_accepted_hit":
		_check(caster.receiver.is_alive() and caster.receiver.hit_count == 0
			and caster.receiver.health == caster.receiver.max_health and not caster.has_meta(&"issen_kill"),
			"rejected native strike leaves HP, hit count and kill attribution untouched")
	if name == "old_receipt":
		_check(not old.is_empty() and is_same(caster.receiver.last_event, old) and caster.receiver.hit_count == 1
			and caster.receiver.health == caster.receiver.max_health - 1.0 and not caster.has_meta(&"issen_kill"),
			"old event is still exact last event and does not sign the refused current receipt")
	if name == "impact_recycle":
		_check(is_instance_valid(_new_owner) and _new_owner.receiver.hit_count == 0 and not _new_owner.has_meta(&"issen_kill"),
			"older callback really recycled original at impact and fresh body has no receipt/mark")
	if is_instance_valid(_new_owner):
		_check(_new_owner.receiver.health == _new_owner.receiver.max_health, "%s does not hit the replacement body" % name)
	if is_instance_valid(decoy):
		_check(decoy.receiver.health == decoy.receiver.max_health, "explicit lost bolt owner does not hit nearby decoy")
	print("DEFLECT_CASE name=%s owner=%d ready=%s dash=%s started=%s is_hits=%d is_done=%d counter=%d chain=%d first_slow_left=%d preview_left=%d old_earned_end_tick=%d end_tick_after=%d scale_after=%.2f"
		% [name, owner_id, ready, started_dash, started_action, _strikes.size(), _successful.size(), _counters.size(), _player.chain_count(),
			lead_at, preview_at, prior_end_tick, int(_player.get("_slowmo_end_tick")), Engine.time_scale])


func _elite_execution_case() -> void:
	var elite := _arena.spawn_enemy(&"elite", Vector3(0.0, 0.0, -1.84)) as AshElite
	elite.receiver.health = 100.0 # Within authored execution damage; no fabricated attack or direct Issen.
	var elite_guards: Array[Dictionary] = []
	var hits: Array[Dictionary] = []
	_player.damaged.connect(func(event: Dictionary) -> void:
		if String(event.get("attack", "")).begins_with("elite_"):
			elite_guards.append(event))
	elite.hit_taken.connect(func(_actor: Node, event: Dictionary) -> void:
		hits.append(event))
	var cue: bool = false
	for i: int in range(220):
		await _tick()
		var threat: Dictionary = elite.get_threat()
		var remaining: float = float(threat.get("seconds_to_strike", -1.0))
		if bool(threat.get("in_cue", false)) and not bool(threat.get("unblockable", false)) and remaining >= 0.0 and remaining <= 0.10:
			cue = true
			break
	_check(cue, "native Elite opens a blockable windup cue")
	if not cue:
		return
	var hp_before: float = _player.health
	var owner_id: int = elite.stable_id
	_key(KEY_L, true)
	for i: int in range(15):
		await _tick()
		if not elite_guards.is_empty():
			break
	var guarded: bool = elite_guards.size() == 1 and elite_guards[0].outcome == "perfect_guard" \
		and elite_guards[0].attacker_id == owner_id and _player.health == hp_before and _player._deflect_ready()
	_check(guarded, "actual Elite attack was Perfect Guarded at no HP cost and armed its own logical owner")
	if not guarded:
		return
	elite.add_posture(AshElite.MAX_POSTURE)
	_check(elite.is_broken(), "native Elite posture break precedes a real Deflect execution")
	_key(KEY_L, false)
	_tap(KEY_J)
	for i: int in range(20):
		await _tick()
		if not _successful.is_empty():
			break
	_check(hits.size() == 1 and hits[0].style_event == "issen_execute"
		and hits[0].damage == AshElite.EXECUTION_DAMAGE and hits[0].health_before == 100.0
		and hits[0].health_after == 0.0 and hits[0].is_read_only(),
		"broken Elite's actual immutable execution event is itself lethal")
	_check(_successful == [{"kind": "deflect", "owner": owner_id}] and _player.chain_count() == 1
		and elite.is_dead() and _arena.souls.rules.souls.size() == 1 and bool(_arena.souls.rules.souls[0].issen_kill)
		and not elite.has_meta(&"issen_kill"), "native lethal Elite execution earns legitimate chain and one tagged soul")
	print("DEFLECT_KILL_CREDIT mode=elite_execution events=%s soul=%s" % [hits, _arena.souls.rules.souls])

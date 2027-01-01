extends "res://game/campaign/campaign_route.gd"
const Floor := preload("res://game/campaign/gharoth/route/grove_floor.gd")
const S := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const Story := preload("res://game/campaign/gharoth/story/gharoth_story.gd")
const Ration := preload("res://game/campaign/gharoth/art/ration_station.gd")
const KEEPER_OBJECTIVE := "Subdue the keeper beyond the freed cart"
const ROAD_CHOICE := "Repair west for a return checkpoint   /   Bypass east"
const REPAIRED_ROUTE := "Take the repaired west shoulder to the grove"
const REPAIR_PROMPT := "%s   ·   Repair west for the Rescue station checkpoint"
const Boss := preload("res://game/campaign/gharoth/boss/gharoth.gd")
const BOSS := preload("res://game/campaign/gharoth/boss/gharoth.tscn")
const GUARD := preload("res://game/campaign/gharoth/art/ration_guard.tscn")
const OptionalPost := preload("res://game/campaign/optional/optional_post.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Road := preload("res://game/campaign/gharoth/leg/supply_road.gd")
const GoRound := preload("res://game/campaign/gharoth/leg/go_round.gd")
const RoadLook := preload("res://game/campaign/gharoth/art/supply_road_look.gd")
const GUARDS := [Vector3(-3,0,-21.4),Vector3(2,0,-23.4)]
var layout := Floor.new()
var run: GharothChapter.Run
const Her := preload("res://game/campaign/gharoth/route/grove_companion.gd")
var companion := Her.new()
var boss: Boss
var post: OptionalPost
var leg: Leg
var go_round := GoRound.new()
## Knots of the leg's first gate already cut. Only ever added to: the plan's step condition reads it.
var gate_cuts: Dictionary = {}
var subs := AshCampaignSubtitles.new()
var cuts: Dictionary = {}
var attempt := 0
var misses := 0
var flights := 0
var landings := 0
var rescued := false
var cart_running := false
var cart_age := 0.0
var _arena: Node3D
var _hint: Label
var _repair_hint: Label
var _said: Dictionary = {}
var ration_station: Node3D
var _ration_dialogue := false
var _guards: Dictionary = {}
var _demo_phase := 0.0
var _demo_hit: Dictionary = {}
var _last_demo_serial := -1
var _cart_pause := 0.0
var _escape := 0.0
var _wheel_at := Vector3.ZERO
var _flight := -1
var _retry := 0.0
var _pending_guards: Array[Node] = []
var _ending := false
var _end := -1.0

func _init(arena: Node3D, _stage: int) -> void:
	_arena = arena
	run = GharothChapter.for_map()
	post = OptionalPost.new(arena, Posts.grove())
	leg = Leg.new(arena, run, Road.plan(gate_cuts))
func encounter_from(_base: AshEncounterDef) -> AshEncounterDef:
	var enc := AshEncounterDef.new()
	enc.id = GharothChapter.ID
	return enc
func build_art() -> void:
	_arena.add_child(layout)
	layout.build()
	RoadLook.dress(layout, leg.build(layout))
	ration_station = Ration.make(layout)
	_sync()
func place_player(motor: CharacterBody3D) -> Vector3:
	var spawn: Vector3 = Floor.STATION if run.rooms == 2 and run.road else Floor.CP[run.rooms]
	if leg.active():
		spawn = leg.spawn_point()
	motor.global_position = spawn+Vector3.UP*(AshPlayerAerial.STAND_HEIGHT+0.01)
	motor.reset_physics_interpolation()
	return motor.global_position

func start() -> void:
	_arena.add_child(subs)
	subs.avoid(_arena.player.motor)
	subs.hold = func() -> bool:
		if is_instance_valid(boss) and boss.exposed and boss.state == AshGrunt.State.WINDUP: return true
		for actor in _guards:
			if is_instance_valid(actor) and actor.state == AshGrunt.State.WINDUP: return true
		return false
	companion.bind_grove(_arena,_arena.player.motor.global_position+Vector3(1,-0.6,1))
	_arena.souls.offer_to(companion)
	companion.arrow_landed.connect(_landed)
	layout.struck.connect(_cut)
	_hint = _make_hint(74.0)
	_repair_hint = _make_hint(100.0)
	_repair_hint.hide()
	_arena.player.died.connect(_repair_hint.hide)
	_mount_late_badge(_arena)
	leg.start()
	leg.cleared.connect(_on_leg_cleared)
	# The wheel checkpoint may be earned before the original guards are paid.
	# Restore only those missing on unrepaired cold entry, before the player sees the road.
	if run.rooms == 2 and not run.road:
		_spawn_guards()
	if run.rooms >= 3:
		layout.show_cart(S.CART_START+Vector3(5,0,0),null,true)
	if run.chapter_complete: _end = 0.5

func _make_hint(top: float) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("outline_size",7)
	_arena.hud.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = top
	return label

func _sync() -> void:
	if is_instance_valid(ration_station): ration_station.visible = run.road
	for i in 2: layout.stage_gates[i].call("set_closed",run.rooms <= i)
	layout.repair_gate.call("set_closed",not run.road)
	layout.sync_road(run.road, run.rooms >= 3)
	for id: StringName in Floor.DEMOS: layout.active(id,run.rooms == 0 and not _demo_hit.has(id))
	layout.active(&"first",run.rooms == 1)
	for id: StringName in S.ROOTS: layout.active(id,run.rooms == 2 and not cuts.has(id))
	for id: StringName in Floor.GATE_ROOTS: layout.active(id,run.leg == 0 and not gate_cuts.has(id))

func _on_leg_cleared(_step: int) -> void:
	_sync()

## The leg's line, with the count of its first step's knots, which the framework does not number.
func _advance_leg(delta: float, at: Vector3, use_pressed: bool) -> void:
	var line: String = leg.advance(delta, at, use_pressed)
	if run.leg == 0 and not line.is_empty() and not line.begins_with("SAVE"):
		if gate_cuts.size() == Floor.GATE_ROOTS.size():
			line = "Both roots are cut   ·   Break the watch"
		else:
			line = "%s   ·   %d/%d" % [line, gate_cuts.size(), Floor.GATE_ROOTS.size()]
	if not line.is_empty():
		_hint.text = line

func advance(delta: float) -> void:
	var repair: bool = _interaction.pressed()
	if _ending: return
	if _end >= 0:
		_end -= delta
		if _end <= 0: _show_ending()
		return
	companion.step(delta)
	if _arena.player.is_dead(): return
	var ticks := AshGardenClock.ticks(delta)
	layout.tick(delta)
	if is_instance_valid(boss) and run.rooms == 2: boss.flow(layout.flow_phase())
	_retry = maxf(0,_retry-delta)
	if not _pending_guards.is_empty() and _retry <= 0:
		_retry = 1
		for body: Node in _pending_guards.duplicate():
			if is_instance_valid(body): _arena._on_grunt_died(body)
			else: _pending_guards.erase(body)
	if is_instance_valid(boss) and boss.subdued:
		if _retry <= 0:
			_retry = 1
			_yielded(boss)
		return
	var at: Vector3 = _arena.player.motor.global_position
	var press := companion.take_press()
	if leg.active():
		if press: companion.command()
		go_round.step(leg.foes(), at, delta)
		_advance_leg(delta, at, repair)
		_companion_status(at)
		return
	# Past the road it offers nothing, but it still recounts the caster shots of the optional post.
	leg.advance(delta, at, repair)
	if press:
		if run.rooms == 2 and cart_running and _distance(at,S.COMMAND_LEDGE) <= 2.5 and not cuts.has(S.HIGH): _command(at)
		else: companion.command()
	match run.rooms:
		0:
			_hint.text = "Follow the feeding pulse   /   sever both forked roots"
			_demo_phase = fposmod(_demo_phase+ticks,140.0)
			for id: StringName in Floor.DEMOS: layout.demo_pulse(id,id == _lit())
			if _demo_hit.size() == 2 and _retry <= 0:
				if run.clear_demo(): _checkpoint()
				else: _save_failed()
		1:
			_hint.text = "Let the cart escape" if cuts.has(&"first") else "Free the wheel from its root before it reaches the furrow"
			if not cart_running and at.z < -14.0:
				_begin(false)
				_spawn_guards()
				_say(&"cart")
			if cart_running:
				if cuts.has(&"first"):
					_escape += ticks
					layout.show_cart(_wheel_at.lerp(_wheel_at+Vector3(3,0,1),minf(1,_escape/55.0)))
					if _escape >= 55 and _retry <= 0:
						if run.free_first_cart():
							cart_running = false
							cuts.clear()
							_hint.text = ROAD_CHOICE
							_say(&"cart_free")
							_checkpoint()
						else: _save_failed()
				else:
					cart_age += ticks
					var hitbox: MeleeHitbox = _arena.player.melee_hitbox
					var rope := layout.cart.position+Vector3(-0.93,0.82,0.45)
					if hitbox.last_sample_count > 0 and hitbox.last_debug_sphere.distance_to(rope) <= 0.88 and _arena.player.action_runner.current_action != null:
						_say(&"wrong_root")
					layout.show_cart(S.FIRST_CART+Vector3(0,0,-4.6*minf(1,cart_age/660.0)),layout.roots[&"first"].global_position)
					if cart_age >= 660: _local_retry(false)
		2:
			if _repair_in_reach(at):
				if not cart_running: _hint.text = REPAIR_PROMPT % AshCampaignInteract.label()
				if repair and run.repair_road():
					_checkpoint()
					if not cart_running:
						_hint.text = REPAIRED_ROUTE
						_say(&"road_repaired")
			elif _ration_offered(at):
				_hint.text = "%s   ·   Inspect the ration station" % AshCampaignInteract.label()
				if repair:
					# Repair and reading own distinct physical edges. This branch has
					# no store call, reward or encounter/timer mutation.
					subs.clear()
					_say(&"ration_station")
					_ration_dialogue = true
					_hint.text = "Ration station inspected"
			elif not cart_running: _hint.text = REPAIRED_ROUTE if run.road else ROAD_CHOICE
			if at.z <= -32.0 and not cart_running:
				# The optional quiet words never queue through live cart hazard.
				if _ration_dialogue:
					if not subs.line().is_empty() or subs.pending() > 0: subs.clear()
					_ration_dialogue = false
				_begin(true)
				_say(&"grove")
				_body()
			if cart_running:
				_tick_meadow(ticks,at)
		3:
			_hint.text = KEEPER_OBJECTIVE
			if not is_instance_valid(boss) and at.z < -44: _body()

	# The bypass is watched only between the two carts: the meadow's pull stands the watch down.
	var bypass_hint: String = post.advance(at, repair and bool(_arena.player.motor.is_on_floor()),
		run.rooms == 2 and not cart_running and not is_instance_valid(boss))
	if not bypass_hint.is_empty(): _hint.text = bypass_hint
	if _end < 0: _companion_status(at)

func _repair_in_reach(at: Vector3) -> bool:
	return not run.road and _distance(at,Floor.REPAIR) < 2.35

## This is deliberately a presentation offer, not a progression predicate.
## A cold repaired checkpoint starts beyond the cart threshold as before.
func _ration_offered(at: Vector3) -> bool:
	var hazard := cart_running or run.guard_bits != 3 or not _guards.is_empty() or not _pending_guards.is_empty() or is_instance_valid(boss) or run.save_error != OK
	return _arena.player.motor.is_on_floor() and Ration.offered(run.rooms, run.road, hazard, _said.has(&"ration_station"), at)

func _lit() -> StringName:
	if _demo_hit.has(&"demo_a"): return &"demo_b"
	if _demo_hit.has(&"demo_b"): return &"demo_a"
	return &"demo_a" if _demo_phase < 70 else &"demo_b"

func _begin(meadow: bool) -> void:
	attempt += 1
	cart_running = true
	cart_age = 0
	cuts.clear()
	_cart_pause = 0
	_escape = 0
	rescued = false
	_flight = -1
	_arena.wave = 2 if meadow else 1
	_sync()

func _local_retry(meadow: bool) -> void:
	misses += 1
	# Clear outstanding arrows rather than trusting the old shot's coordinates;
	# this reset has no enemy, item, stat, soul, HP, checkpoint or account side effect.
	companion.forget_grove_arrow()
	var motor: CharacterBody3D = _arena.player.motor
	var at: Vector3 = S.CART_START+Vector3(2,0,1) if meadow else S.FIRST_CART+Vector3(0,0,3.2)
	motor.global_position = at + Vector3.UP*(AshPlayerAerial.STAND_HEIGHT+0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()
	_begin(meadow)
	if meadow: _shell()
	_arena.hud.flash("The cart slipped. Catch the next pull.",1.0)

func _spawn_guards() -> void:
	for i in 2:
		if run.guard_bits & (1<<i) or _guards.values().has(i): continue
		var enemy: Node3D = _arena._spawn_grunt(GUARD,GUARDS[i])
		enemy.set_meta(&"veyr_ground",0.0)
		_guards[enemy] = i

func _body() -> void:
	if not is_instance_valid(boss):
		boss = _arena._spawn_grunt(BOSS,S.BOSS_HOME) as Boss
		boss.set_meta(&"veyr_ground",0.0)
		var toward: Vector3 = (layout.cart.global_position-boss.global_position)*Vector3(1,0,1)
		if not toward.is_zero_approx(): boss.rotation.y = atan2(-toward.x,-toward.z)
		boss.yielded.connect(_yielded)
		subs.avoid(boss)
	_shell()

func _shell() -> void:
	if not is_instance_valid(boss): return
	var remaining: Array[StringName] = []
	if run.rooms < 3:
		for id: StringName in S.ROOTS:
			if not cuts.has(id): remaining.append(id)
	var open := run.rooms == 3
	boss.shell(open,remaining)
	if open and not _arena.grunts.has(boss): _arena.grunts.append(boss)
	if not open: _arena.grunts.erase(boss)
	_arena._refresh_candidates()

func _cut(id: StringName) -> void:
	if _arena.player.is_dead(): return
	if Floor.GATE_ROOTS.has(id):
		if run.leg == 0 and not gate_cuts.has(id):
			gate_cuts[id] = true
			layout.active(id,false)
		return
	if run.rooms == 0 and Floor.DEMOS.has(id):
		var serial: int = _arena.player.action_runner.instance_id
		if serial != _last_demo_serial and id == _lit() and not _demo_hit.has(id):
			_last_demo_serial = serial
			_demo_hit[id] = true
			layout.active(id,false)
		return
	if not cart_running or cuts.has(id): return
	if run.rooms == 1 and id == &"first":
		_wheel_at = layout.cart.position
		cuts[id] = true
		layout.active(id,false)
	elif run.rooms == 2 and id in [S.WHEEL,S.FLANK]: _sever(id)

func _sever(id: StringName) -> void:
	if cuts.has(id): return
	cuts[id] = true
	if id == S.WHEEL: _wheel_at = layout.cart.position
	layout.active(id,false)
	_cart_pause = 80
	_shell()

func _shot_reason(at: Vector3) -> String:
	if _flight >= 0: return "Arrow in flight"
	if _arena.player.is_dead(): return "Kane down"
	if not _pending_guards.is_empty(): return "Saving guard receipt"
	var from := companion.global_position + Vector3.UP*1.35
	var to: Vector3 = S.ROOTS[S.HIGH]
	if _distance(at,S.COMMAND_LEDGE) > 2.5: return "Stand on the command ledge"
	if from.distance_to(to) > 11.0: return "Kagari out of arrow range"
	var query := PhysicsRayQueryParameters3D.create(from,to,1)
	if not _arena.get_world_3d().direct_space_state.intersect_ray(query).is_empty(): return "Arrow path blocked"
	return ""

func _command(at: Vector3) -> void:
	if not _shot_reason(at).is_empty(): return
	_flight = attempt
	flights += 1
	companion.shoot_at(S.ROOTS[S.HIGH])
func _landed(at: Vector3) -> void:
	if _flight != attempt or run.rooms != 2 or not cart_running or _arena.player.is_dead() or not at.is_equal_approx(S.ROOTS[S.HIGH]): return
	_flight = -1
	landings += 1
	_sever(S.HIGH)

func _tick_meadow(ticks: float,at: Vector3) -> void:
	if _distance(at,S.COMMAND_LEDGE) <= 2.5 and not cuts.has(S.HIGH): _say(&"far_knot")
	_cart_pause = maxf(0,_cart_pause-ticks)
	if cuts.has(S.WHEEL):
		_escape = minf(68,_escape+ticks)
		layout.show_cart(_wheel_at.lerp(_wheel_at+Vector3(4.6,0,1.6),_escape/68.0),null,_escape >= 68)
		rescued = _escape >= 68
	else:
		if _cart_pause <= 0: cart_age += ticks
		layout.show_cart(S.cart_point(cart_age/S.CART_TICKS),S.ROOTS[S.WHEEL],false,_cart_pause > 0)
		if cart_age >= S.CART_TICKS:
			_local_retry(true)
			return
	if rescued and cuts.size() == 3 and _retry <= 0:
		if run.rescue_food(cuts,rescued):
			cart_running = false
			_hint.text = KEEPER_OBJECTIVE
			_shell()
			_say(&"shell")
			_checkpoint()
		else: _save_failed()

func _distance(a: Vector3,b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func note_death(body: Node) -> Dictionary:
	if leg.owns(body): return leg.note_death(body)
	if post.owns(body): return post.note_death(body)
	if not _guards.has(body) or not body.is_dead(): return {"accepted":false,"soul_awarded":false}
	if not run.claim_guard(_guards[body]):
		if not _pending_guards.has(body): _pending_guards.append(body)
		body.set_physics_process(false)
		return {"accepted":false,"soul_awarded":false}
	_guards.erase(body)
	_pending_guards.erase(body)
	body.set_physics_process(true)
	return {"accepted":true,"soul_awarded":true}

func _yielded(body: Node3D) -> void:
	if body != boss or not boss.subdued or _arena.player.is_dead() or run.rooms != 3: return
	if not run.subdue():
		_end_late_badge(_hint,"SAVE FAILED   /   RETRYING")
		return
	_arena.grunts.erase(boss)
	_arena.selector.note_target_defeated(boss.stable_id)
	_arena._refresh_candidates()
	_end_late_badge(_hint)
	_hint.hide()
	subs.clear()
	_end = 1.0

func _save_failed() -> void:
	_end_late_badge(_hint,"SAVE FAILED   /   RETRYING")
	_retry = 1
	_arena.hud.flash("SAVE FAILED   /   RETRYING",1)

func _checkpoint() -> void:
	_sync()
	_arena.hud.flash("CHECKPOINT   /   "+run.checkpoint_name(run.local_checkpoint()).to_upper(),1.3)
	if _arena.logger != null: _arena.logger.log_checkpoint(run.local_checkpoint())
func _say(beat: StringName) -> void:
	if _said.has(beat): return
	_said[beat] = true
	for row: Dictionary in Story.lines(beat): subs.say(row.speaker,row.text,2.3)

func _show_ending() -> void:
	_ending = true
	if not run.ending_pending:
		_arena._on_encounter_completed()
		return
	var layer := CanvasLayer.new()
	layer.name = "Ending"
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_arena.add_child(layer)
	var scene := (load(GharothChapter.ENDING) as PackedScene).instantiate()
	_arena.get_tree().paused = true
	layer.add_child(scene)
	scene.connect("finished",func() -> void:
		_arena.get_tree().paused = false
		layer.queue_free()
		_arena._on_encounter_completed())

func cleared() -> bool: return run.chapter_complete
func unique_kills() -> int: return int(bool(run.guard_bits & 1))+int(bool(run.guard_bits & 2))+leg.kills()
func include_earlier_maps(summary: Dictionary) -> void:
	if summary.get("outcome") == "DEFEAT" and leg.active():
		summary["defeat_tip"] = leg.defeat_tip()
func local_checkpoint() -> String: return run.local_checkpoint()
func recover_fall(body: Node3D) -> void:
	if leg.owns(body):
		leg.recover(body)
		return
	if post.owns(body):
		post.recover(body)
		return
	body.global_position = S.BOSS_HOME if body == boss else GUARDS[_guards.get(body,0)]
	body.set_meta(&"veyr_ground",0.0)
	body.reset_physics_interpolation()


func _companion_status(at: Vector3) -> void:
	var save_ok := run.save_error in [OK, ERR_FILE_NOT_FOUND]
	_repair_hint.visible = save_ok and run.rooms == 2 and cart_running and _repair_in_reach(at)
	if _repair_hint.visible:
		_repair_hint.text = REPAIR_PROMPT % AshCampaignInteract.label()
	if not save_ok:
		_end_late_badge(_hint,"SAVE FAILED   /   RETRYING")
		return
	if run.rooms == 1 and cart_running:
		var wheel_cut := cuts.has(&"first")
		var left := maxf(0.0,660.0-cart_age) if not wheel_cut else 0.0
		_late_context("First supply cart","Wheel free · let it escape" if wheel_cut else "Sever the wheel root",false,&"",left/AshGardenClock.PER_SECOND,left/660.0)
		return
	if run.rooms == 3:
		_late_progress("Roots W✓ F✓ H✓",companion.command_state())
		return
	if run.rooms != 2 or not cart_running:
		_show_late_badge(companion.command_state())
		return
	var marks: Array[String] = []
	for id: StringName in [S.WHEEL,S.FLANK,S.HIGH]:
		marks.append("✓" if cuts.has(id) else "–")
	var title := "Roots W%s F%s H%s" % marks
	var detail := "High root severed" if cuts.has(S.HIGH) else _shot_reason(at)
	var ready := detail.is_empty() and not cuts.has(S.HIGH)
	_hint.text = _meadow_objective(detail, ready)
	var left := maxf(0.0,S.CART_TICKS-cart_age) if not cuts.has(S.WHEEL) else 0.0
	_late_context(title,"Shoot high root" if ready else detail,ready,&"character_ability",left/AshGardenClock.PER_SECOND,left/S.CART_TICKS)

func _meadow_objective(high_detail: String, high_ready: bool) -> String:
	var instructions := PackedStringArray()
	var wheel_left := not cuts.has(S.WHEEL)
	var flank_left := not cuts.has(S.FLANK)
	if wheel_left and flank_left:
		instructions.append("Sever the wheel and flank roots")
	elif wheel_left:
		instructions.append("Sever the wheel root")
	elif flank_left:
		instructions.append("Sever the flank root")
	if high_ready:
		instructions.append(CharacterRegistry.companion_text("%s Call Kagari to shoot the high root") % AshTutorialKeys.both("character_ability"))
	elif not cuts.has(S.HIGH):
		instructions.append(high_detail)
	return "Let the cart escape" if instructions.is_empty() else "   /   ".join(instructions)

func music_boss_id() -> String:
	return "gharoth" if is_instance_valid(boss) and not boss.subdued else ""

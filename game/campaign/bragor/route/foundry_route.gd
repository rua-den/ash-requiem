extends "res://game/campaign/campaign_route.gd"
## Physical forge gates and bodies are transient. Only genuine accepted deaths commit room
## progress, and only Bragor's dedicated subdued signal may enter the Seal IV transaction.
const Floor := preload("res://game/campaign/bragor/route/foundry_floor.gd")
const Companion := preload("res://game/campaign/bragor/route/forge_companion.gd")
const Run := preload("res://game/campaign/bragor/logic/run.gd")
const Boss := preload("res://game/campaign/bragor/boss/bragor.gd")
const BOSS := preload("res://game/campaign/bragor/boss/bragor.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const HAMMER := preload("res://game/campaign/bragor/boss/hammer_hand.tscn")
const RIVETER_SCRIPT := preload("res://game/campaign/bragor/boss/riveter.gd")
const RIVETER := preload("res://game/campaign/bragor/boss/riveter.tscn")
const FOES := [[GRUNT, HAMMER], [HAMMER, RIVETER]]
const Story := preload("res://game/campaign/bragor/story/bragor_story.gd")
const Witness := preload("res://game/campaign/bragor/art/forge_witness.gd")
const REACH := 3.2
const CHAIN_REACH := 8.0
const Passage := preload("res://game/campaign/veyr/passage.gd")
const OptionalPost := preload("res://game/campaign/optional/optional_post.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Road := preload("res://game/campaign/bragor/leg/casting_road.gd")
const RoadLook := preload("res://game/campaign/bragor/art/casting_road_look.gd")

var run: Run
var layout := Floor.new()
var companion := Companion.new()
var boss: Boss
var hammer_hand: Boss
var post: OptionalPost
var leg: Leg
var subs := AshCampaignSubtitles.new()
var _arena: Node3D
var _active := -1
var _living: Dictionary = {}
var _pending: Array[Node] = []
var _retry := 0.0
var _end := -1.0
var _ending_up := false
var _anvil_label: Label3D
var _objective: Label
var _witness_read: bool = false
var _witness_dialogue: bool = false

func _init(arena: Node3D, _stage: int) -> void:
	_arena = arena
	run = BragorChapter.for_map()
	post = OptionalPost.new(arena, Posts.foundry())
	leg = Leg.new(arena, run, Road.plan())

func encounter_from(_base: AshEncounterDef) -> AshEncounterDef:
	var enc := AshEncounterDef.new()
	enc.id = BragorChapter.ID
	return enc

func build_art() -> void:
	layout.name = "ColdFoundry"
	_arena.add_child(layout)
	layout.build()
	RoadLook.dress(leg.build(layout))
	Witness.make(layout)
	layout.refresh(run.rooms, run.mark_seen)
	_anvil_label = Passage.label_at(layout, "SCARRED ANVIL", Floor.ANVIL_PROP + Vector3(-0.4,1.75,-0.15))
	_anvil_label.hide()

func place_player(motor: CharacterBody3D) -> Vector3:
	var foot: Vector3 = leg.spawn_point() if leg.active() else Floor.CHECKPOINTS[run.rooms]
	motor.global_position = foot + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.reset_physics_interpolation()
	return motor.global_position

func start() -> void:
	_arena.add_child(subs)
	subs.avoid(_arena.player.motor)
	subs.hold = func() -> bool: return is_instance_valid(boss) and boss.state in [AshGrunt.State.WINDUP, AshGrunt.State.ACTIVE]
	var foot: Vector3 = _arena.player.motor.global_position
	companion.bind_forge(_arena, foot + Vector3(1.2,-AshPlayerAerial.STAND_HEIGHT,1.0))
	_arena.souls.offer_to(companion)
	_objective = Label.new()
	_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective.add_theme_font_size_override("font_size", 18)
	_objective.add_theme_constant_override("outline_size", 7)
	_arena.hud.add_child(_objective)
	_objective.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_objective.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_objective.offset_top = 74
	_mount_late_badge(_arena)
	leg.start()
	# The chapter's opening words wait for the gate at the end of the casting road.
	leg.left.connect(func() -> void:
		if run.rooms == 0:
			_say(&"entry"))
	if run.chapter_complete:
		_end = 0.4
	elif run.leg == 0:
		_arena.hud.flash("IV   /   THE COLD FOUNDRY", 1.8)
	elif run.rooms == 0 and not leg.active():
		_say(&"entry")
		_arena.hud.flash("IV   /   THE COLD FOUNDRY", 1.8)
	else:
		_arena.hud.flash("CHECKPOINT   /   " + Run.checkpoint_name(run.local_checkpoint()).to_upper(), 1.6)

func advance(delta: float) -> void:
	var inspect: bool = _interaction.pressed()
	if _ending_up:
		return
	companion.step(delta)
	if _end >= 0:
		_end -= delta
		if _end <= 0:
			_show_ending()
		return
	var foot: Vector3 = _arena.player.motor.global_position
	if not _pending.is_empty() or (is_instance_valid(boss) and boss.yielded):
		_retry -= delta
		if _retry <= 0.0:
			_retry = 1.0
			for body: Node in _pending.duplicate():
				_arena._on_grunt_died(body)
			if is_instance_valid(boss) and boss.yielded:
				_accept_yield(boss)
		if _end < 0 and (not _pending.is_empty() or (is_instance_valid(boss) and boss.yielded and not run.chapter_complete)):
			_end_late_badge(_objective,"SAVE FAILED   /   RETRYING")
		return
	if companion.take_press() and not _arena.player.is_dead():
		var chain_owner := boss if is_instance_valid(boss) else hammer_hand
		if is_instance_valid(chain_owner) and not chain_owner.is_dead() and foot.distance_to(chain_owner.global_position) < CHAIN_REACH and chain_owner.catch_chain():
			companion.tug_pinned_chain(chain_owner.chain)
			_arena.hud.flash("HAMMER CHAIN HELD   /   STRIKE THE SEAM", 1.0)
		elif is_instance_valid(chain_owner) and not chain_owner.is_dead() and chain_owner.state == AshGrunt.State.WINDUP and foot.distance_to(chain_owner.global_position) < CHAIN_REACH:
			_arena.hud.flash("NO LOOSE CHAIN   /   WAIT FOR THE HAMMER WINDUP", 0.75)
		else:
			companion.command()
	var road_hint: String = leg.advance(delta, foot, inspect)
	if leg.active():
		_objective.text = road_hint
		_companion_status(foot)
		return
	if _active < 0 and run.rooms < 2 and foot.z <= Floor.TRIGGERS[run.rooms]:
		_enter_room(run.rooms)
	if _active < 0 and run.rooms == 2 and not run.mark_seen and foot.distance_to(Floor.ANVIL) < REACH:
		_anvil_label.show()
		if inspect:
			if run.inspect_mark():
				_clear_witness_dialogue()
				_say(&"anvil")
				layout.refresh(run.rooms, true)
				_anvil_label.hide()
			else:
				_arena.hud.flash("COULD NOT SAVE THE MARK   /   INSPECT AGAIN", 1.5)
	else:
		_anvil_label.hide()
		if inspect and _witness_offered(foot):
			# A separate fresh edge in the quiet room, never the mandatory mark.
			# The read owns no save, credit, gate or combat state.
			subs.clear()
			_witness_read = true
			_witness_dialogue = true
			_say(&"witness")
	if _active < 0 and run.mark_seen and foot.z <= Floor.TRIGGERS[2]:
		_clear_witness_dialogue()
		_enter_room(2)
	_update_objective(foot)
	# The proofing yard is off the quiet anvil room, before the smith.
	var yard_hint: String = post.advance(foot, inspect and bool(_arena.player.motor.is_on_floor()),
		run.rooms == 2 and _active < 0 and not is_instance_valid(boss) and not _arena.player.is_dead())
	if not yard_hint.is_empty():
		_objective.text = yard_hint
	_companion_status(foot)

## Read-only eligibility; the completed-room checkpoint and original anvil still
## belong exclusively to Run. The witness can be missed without changing them.
func _witness_offered(foot: Vector3) -> bool:
	var quiet: bool = _active < 0 and _living.is_empty() and _pending.is_empty() and not is_instance_valid(boss) and run.credited.size() == 4 and run.save_error == OK and not _arena.player.is_dead() and _arena.player.motor.is_on_floor() and foot.z > Floor.TRIGGERS[2]
	return Witness.offered(run.rooms, run.mark_seen, quiet, _witness_read, foot)

func _clear_witness_dialogue() -> void:
	if _witness_dialogue:
		if not subs.line().is_empty() or subs.pending() > 0:
			subs.clear()
		_witness_dialogue = false

func _update_objective(foot: Vector3) -> void:
	if run.rooms < 2:
		if run.rooms == 0:
			var keys: Array[String] = AshTutorialKeys.shown(&"character_ability")
			_objective.text = "Bait the hammer onto brass; step out, or %s tug the chain" % (keys[0] + keys[1])
		elif _active == 1 and not _living.values().has("winder"):
			_objective.text = "Read the hammer · Strike the opened seam"
		elif _active == 1 and not _living.values().has("shield"):
			_objective.text = "Defeat the riveter"
		else:
			_objective.text = "Stop the riveter before he closes the seam"
	elif _witness_offered(foot):
		_objective.text = "%s   ·   Inspect the quench tray" % AshCampaignInteract.label()
	elif not run.mark_seen:
		_objective.text = "Read the mark at the anvil" if foot.distance_to(Floor.ANVIL) >= REACH else "%s   ·   Inspect the mark" % AshCampaignInteract.label()
	elif not is_instance_valid(boss):
		_objective.text = "Pass the grate   ·   Meet the smith"
	elif boss.plates_left == 0:
		_objective.text = "The shell is gone   ·   Subdue Bragor"
	elif boss.chain_available():
		_objective.text = CharacterRegistry.companion_text("CHAIN LOOSE   ·   Kagari can catch the hammer now")
	elif boss.seam_open():
		_objective.text = "OPEN SEAM   ·   Heavy, or three quick hits"
	else:
		var keys: Array[String] = AshTutorialKeys.shown(&"character_ability")
		_objective.text = "Read the hammer   ·   %s tug chain on wind-up" % (keys[0] + keys[1])

func _enter_room(room: int) -> void:
	post.dismiss()  # before the director is set up for this room
	_active = room
	_arena.wave = room + 1
	_arena.player.begin_wave()
	_arena.souls.begin_wave()
	_arena.director.reset()
	_arena.director.max_attackers = 1 if room != 1 else 2
	if room < 2:
		for i: int in Run.ACTORS[room].size():
			var at: Vector3 = Floor.SPAWNS[room][i]
			var body: Node = _arena._spawn_grunt(FOES[room][i], at)
			body.set_meta(&"veyr_ground", at.y)
			body.set_meta(&"forge_home", at)
			_living[body] = Run.ACTORS[room][i]
			if body is Boss:
				hammer_hand = body
				_wire_anvil(hammer_hand, room)
			elif body.get_script() == RIVETER_SCRIPT:
				body.set("smith", hammer_hand)
	else:
		boss = _arena._spawn_grunt(BOSS, Floor.BOSS_HOME) as Boss
		boss.set_meta(&"veyr_ground", 0.0)
		boss.set_meta(&"forge_home", Floor.BOSS_HOME)
		_wire_anvil(boss, room)
		boss.subdued.connect(_accept_yield)
		boss.plate_broken.connect(_on_plate)
		subs.avoid(boss)

func _wire_anvil(smith: Boss, room: int) -> void:
	smith.anvil_point = Floor.STRIKE_ANVILS[room]
	smith.hammer_pinned.connect(func() -> void: _arena.hud.flash("ANVIL CAUGHT THE HAMMER   /   PUNISH", 1.1))

func _on_plate(remaining: int) -> void:
	_arena.hud.flash("PLATE SHED   /   %d REMAIN" % remaining, 1.0)
	if remaining == 2:
		_say(&"first_plate")
	elif remaining == 0:
		_say(&"last_plate")

func note_death(body: Node) -> Dictionary:
	var refused := {"accepted": false, "soul_awarded": false}
	if leg.owns(body):
		return leg.note_death(body)
	if post.owns(body):
		return post.note_death(body)
	if not _living.has(body) or not body.is_dead() or _active not in [0,1]:
		return refused
	var id: String = _living[body]
	var credit := not run.credited.has(id)
	var last := _living.size() == 1
	if not run.accept_actor(_active, id, last):
		body.set_physics_process(false)
		if not _pending.has(body):
			_pending.append(body)
		return refused
	_living.erase(body)
	_pending.erase(body)
	body.set_physics_process(true)
	if last:
		hammer_hand = null
		_active = -1
		layout.refresh(run.rooms, run.mark_seen)
		_arena.hud.flash("CHECKPOINT   /   " + Run.checkpoint_name(run.local_checkpoint()).to_upper(), 1.6)
		if _arena.logger != null:
			_arena.logger.log_checkpoint(run.local_checkpoint())
	return {"accepted": true, "soul_awarded": credit}

func _accept_yield(body: Node3D) -> void:
	if body != boss or not boss.yielded or run.chapter_complete:
		return
	if not run.subdue():
		return
	_arena.selector.note_target_defeated(boss.stable_id)
	_arena.grunts.erase(boss)
	_arena._refresh_candidates()
	_end_late_badge(_objective)
	_objective.hide()
	subs.clear()
	_end = 0.9

func _say(beat: StringName) -> void:
	for line: Dictionary in Story.lines(beat):
		subs.say(line.speaker, line.text, 2.2)

func _show_ending() -> void:
	_ending_up = true
	if not run.ending_pending:
		_arena._on_encounter_completed()
		return
	subs.clear()
	var layer := CanvasLayer.new()
	layer.name = "Ending"
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_arena.add_child(layer)
	var scene := (load(BragorChapter.ENDING) as PackedScene).instantiate()
	_arena.get_tree().paused = true
	layer.add_child(scene)
	scene.connect("finished", func() -> void:
		_arena.get_tree().paused = false
		layer.queue_free()
		_arena._on_encounter_completed())

func cleared() -> bool:
	return run.chapter_complete

func unique_kills() -> int:
	return run.credited.size() + leg.kills()

func local_checkpoint() -> String:
	return run.local_checkpoint()

func recover_fall(body: Node3D) -> void:
	if leg.owns(body):
		leg.recover(body)
		return
	if post.owns(body):
		post.recover(body)
		return
	body.global_position = body.get_meta(&"forge_home", Floor.BOSS_HOME)
	body.set_meta(&"veyr_ground", 0.0)
	body.reset_physics_interpolation()

func include_earlier_maps(summary: Dictionary) -> void:
	if summary.get("outcome") == "DEFEAT":
		summary["defeat_tip"] = "The shell is gone. Watch Bragor's hammer swing. Dodge, then strike." if is_instance_valid(boss) and boss.plates_left == 0 else CharacterRegistry.companion_text("Step away from the sweep. Strike the opened plate or ask Kagari to catch the hammer chain.")
		if leg.active():
			summary["defeat_tip"] = leg.defeat_tip()


func _companion_status(foot: Vector3) -> void:
	if _end >= 0 or run.chapter_complete or _arena.player.is_dead():
		_end_late_badge(_objective)
		return
	var owner := boss if is_instance_valid(boss) else hammer_hand
	if not is_instance_valid(owner) or owner.is_dead():
		_show_late_badge(companion.command_state())
		return
	var title := "%s · plates %d/%d" % [owner.smith_name,owner.plates_left,owner.starting_plates]
	if owner.plates_left <= 0:
		_late_progress(title,companion.command_state())
		return
	if owner.chain_available() and foot.distance_to(owner.global_position) < CHAIN_REACH:
		_late_context(title,"Chain ready · hold the hammer",true)
	elif owner.chain_available():
		_late_context(title,"Move within chain reach")
	elif owner._chain_wait > 0.0:
		_late_context(title,"Chain recharging",false,&"character_ability",owner._chain_wait)
	elif owner.seam_open():
		_late_context(title,"Seam open · strike now",false,&"")
	else:
		_late_context(title,"Wait for loose hammer chain")

func music_boss_id() -> String:
	return "bragor" if is_instance_valid(boss) and not boss.yielded else ""

extends "res://game/campaign/campaign_route.gd"
const S:=preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const Floor:=preload("res://game/campaign/azrakar/route/abyss_floor.gd")
const Hands:=preload("res://game/campaign/azrakar/boss/pairs.gd")
const Mercy:=preload("res://game/campaign/azrakar/boss/mercy.gd")
const Keeper:=preload("res://game/campaign/azrakar/boss/keeper.gd")
const Her:=preload("res://game/campaign/azrakar/route/rear_guard.gd")
const Story:=preload("res://game/campaign/azrakar/story/azrakar_story.gd")
const OptionalPost:=preload("res://game/campaign/optional/optional_post.gd")
const Posts:=preload("res://game/campaign/optional/posts.gd")
const Leg:=preload("res://game/campaign/legs/required_leg.gd")
const Road:=preload("res://game/campaign/azrakar/leg/slope_road.gd")
const RoadLook:=preload("res://game/campaign/azrakar/art/slope_road_look.gd")
const BODY:=preload("res://game/campaign/azrakar/boss/azrakar.tscn")
var layout:=Floor.new()
var hands:=Hands.new()
var mercy:=Mercy.new()
var companion:=Her.new()
var post:OptionalPost
var leg:Leg
var subs:=AshCampaignSubtitles.new()
var run:AzrakarChapter.Run
var boss:Keeper
var _arena:Node3D
var _hint:Label
var _said:Dictionary={}
var _owns_cover_pair := false
var _event:=&""
var _retry:=0.0
var _ending:=false
var _end:=-1.0
var _seed:=0

func _init(arena:Node3D,_stage:int)->void:
	_arena=arena
	run=AzrakarChapter.for_map()
	post=OptionalPost.new(arena,Posts.abyss())
	leg=Leg.new(arena,run,Road.plan())
func encounter_from(_base:AshEncounterDef)->AshEncounterDef:
	var enc:=AshEncounterDef.new()
	enc.id=AzrakarChapter.ID
	return enc
func build_art()->void:
	_arena.add_child(layout)
	layout.build()
	RoadLook.dress(leg.build(layout),Road.banks().size())
	_sync()
func place_player(motor:CharacterBody3D)->Vector3:
	var foot:Vector3=leg.spawn_point() if leg.active() else Floor.CP[run.rooms]
	motor.global_position=foot+Vector3.UP*(AshPlayerAerial.STAND_HEIGHT+0.01)
	motor.reset_physics_interpolation()
	return motor.global_position
func start()->void:
	_arena.add_child(subs)
	subs.avoid(_arena.player.motor)
	subs.hold=func()->bool: return hands.kind==Hands.Kind.FIGHT and hands.warning and hands.time>=58 and hands.time<=104
	companion.bind_abyss(_arena,_arena.player.motor.global_position+Vector3.RIGHT)
	_arena.souls.offer_to(companion)
	_seed=PlaytestSession.fixed_seed if PlaytestSession.fixed_seed>=0 else _arena._rng.randi_range(0,80000)
	_arena.add_child(hands)
	hands.build(_arena.player,_seed)
	_arena.add_child(mercy)
	mercy.setup(_arena.player,hands,companion,_seed)
	# Keep the rescue line clear of the walk the soldier makes while it is on screen.
	subs.avoid(mercy.soldier,-4.55,1.1)
	mercy.escaped.connect(_mercy_missed)
	mercy.braced.connect(func()->void:
		companion.cover(S.soldier_point(mercy.side)+Vector3(0,0,1.15),S.impact_point(mercy.side))
		_owns_cover_pair = not _said.has(&"cover") and subs.pending() == 0 \
			and subs.line().is_empty() and subs.speaker().is_empty()
		_say(&"cover"))
	mercy.saved.connect(func()->void:
		_owns_cover_pair = false
		_settle(&"rescue"))
	_hint=Label.new()
	_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override("outline_size",7)
	_arena.hud.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal=Control.GROW_DIRECTION_BOTH
	_hint.offset_top=74
	_mount_late_badge(_arena)
	leg.start()
	if run.rooms==1: hands.zone(Hands.Kind.SLAB,S.SLAB)
	if run.rooms==3: _mercy()
	if run.chapter_complete: _end=0.4

func advance(delta:float)->void:
	var pressed: bool = _interaction.pressed()
	if _ending: return
	if _end>=0:
		_end-=delta
		if _end<=0: _show_ending()
		return
	if _arena.player.is_dead(): return
	_recount_bolts()
	companion.step(delta)
	if _event!=&"":
		_retry-=delta
		if _retry<=0: _settle(_event)
		return
	if companion.take_press() and run.rooms<3: companion.command()
	var at:Vector3=_arena.player.motor.global_position
	var road_hint:=leg.advance(delta,at,pressed)
	if leg.active():
		_hint.text=road_hint
		_companion_status()
		return
	var use:=pressed and bool(_arena.player.motor.is_on_floor())
	if run.rooms in [1,2] and not run.ladder and _flat(at,S.RETURN_LADDER)<=1.85:
		if use:
			_settle(&"ladder")
			use = false
		_hint.text="%s   ·   Lower the return ladder" % AshCampaignInteract.label()
	else: _hint.text=""
	hands.advance(delta)
	match run.rooms:
		0:
			if at.z< -2.2 and hands.kind==Hands.Kind.REST:
				hands.zone(Hands.Kind.PILLARS,S.PILLARS)
				_say(&"pillars")
			if hands.strikes>0: _say(&"paired_hands")
			if _hint.text=="": _hint.text="Cross the fossil pillars between falling pairs"
			if at.z<= -11.5 and hands.strikes>0: _settle(&"pillars")
		1:
			layout.slab_faces.visible=hands.slab_open
			if _hint.text=="": _hint.text="%s   ·   Read the memory slab when the palms part" % AshCampaignInteract.label()
			if use and hands.slab_open and _flat(at,S.SLAB)<=2.35: _settle(&"slab")
		2:
			if _hint.text=="": _hint.text="Reach the eight-socket gate" if not is_instance_valid(boss) else "Subdue Azrakar between the falls"
			if at.z< -35 and not is_instance_valid(boss):
				_arena.wave=2
				_body()
				hands.zone(Hands.Kind.FIGHT,S.YIELDING_BOSS,boss)
				boss.bind_stave(hands.hands[2].model)
		3:
			_hint.text="Step beneath the palm   /   Hold Guard [%s] until the soldier is clear" % AshTutorialKeys.both("guard")
			mercy.advance(delta)
	# The held post lies off the road, between the slab and the surrender fight.
	var post_hint:String=post.advance(at,use,run.rooms in [1,2] and not is_instance_valid(boss))
	if post_hint!="": _hint.text=post_hint
	if _event!=&"":
		_end_late_badge(_hint,"SAVE FAILED   /   RETRYING")
	elif _end<0: _companion_status()

## A campaign caster holds an attack turn for each bolt it looses and leaves the recount to the map, as the
## chapter fields do. Without it two shots on the slope road leave every later body, the Keeper too, unable to strike.
func _recount_bolts()->void:
	var bolts:=0
	for child:Node in _arena.get_children():
		if child is AshCasterBolt and not child.is_queued_for_deletion(): bolts+=1
	_arena.director.reserved_threats=bolts

func _body()->void:
	if is_instance_valid(boss): return
	boss=_arena._spawn_grunt(BODY,S.YIELDING_BOSS) as Keeper
	boss.rotation.y=PI
	boss.set_meta(&"veyr_ground",0.0)
	boss.surrendered.connect(func(_body:Node3D)->void:
		hands.zone(Hands.Kind.REST,S.YIELDING_BOSS)
		_settle(&"yield"))
	subs.avoid(boss)

func _mercy()->void:
	_body()
	boss.drop_weapon()
	_arena.grunts.erase(boss)
	_arena._refresh_candidates()
	hands.zone(Hands.Kind.MERCY,S.YIELDING_BOSS,boss)
	mercy.side=run.surrender_side
	mercy.begin()

func _mercy_missed() -> void:
	if _owns_cover_pair:
		_owns_cover_pair = false
		# The first cover line outlasts SUPPORTING. Both lines may still be waiting in the preceding gap.
		var first: Dictionary = Story.lines(&"cover")[0]
		var active: bool = subs.pending() == 1 and subs.line() == first.text and subs.speaker() == first.speaker
		var waiting := subs.pending() == 2 and subs.line().is_empty() and subs.speaker().is_empty()
		if active or waiting:
			subs.clear()
			_said.erase(&"cover")
	_say(&"missed")

func _settle(event:StringName)->void:
	var ok:=false
	match event:
		&"pillars": ok=run.cross_pillars()
		&"slab": ok=run.read_slab()
		&"ladder": ok=run.open_ladder()
		&"yield": ok=run.subdue(1 if posmod(_seed,2) else -1)
		&"rescue": ok=run.save_soldier()
	if not ok:
		_event=event
		_retry=1.0
		_end_late_badge(_hint,"SAVE FAILED   /   RETRYING")
		return
	_event=&""
	_sync()
	match event:
		&"pillars": hands.zone(Hands.Kind.SLAB,S.SLAB)
		&"slab":
			layout.slab_faces.show()
			hands.zone(Hands.Kind.REST,S.GATE_POST)
			_say(&"slab")
			_say(&"tur_truth")
		&"yield":
			_say(&"yield")
			_mercy()
		&"rescue":
			_arena.selector.note_target_defeated(boss.stable_id)
			_end_late_badge(_hint,"Soldier sheltered")
			_end=1.25
	if event!=&"ladder":
		_arena.hud.flash("CHECKPOINT   /   "+run.checkpoint_name(run.local_checkpoint()).to_upper(),1.2)
		if _arena.logger!=null: _arena.logger.log_checkpoint(run.local_checkpoint())

func _sync()->void:
	layout.gates[0].call("set_closed",run.rooms<1)
	layout.gates[1].call("set_closed",run.rooms<2)
	layout.ladder_gate.call("set_closed",not run.ladder)
	layout.slab_faces.visible=run.rooms>=2
func _say(beat:StringName)->void:
	if _said.has(beat): return
	_said[beat]=true
	for row:Dictionary in Story.lines(beat): subs.say(row.speaker,row.text,1.65)
func _flat(a:Vector3,b:Vector3)->float: return Vector2(a.x-b.x,a.z-b.z).length()
func _show_ending()->void:
	_ending=true
	if not run.ending_pending:
		_arena._on_encounter_completed()
		return
	var layer:=CanvasLayer.new()
	layer.name="Ending"
	layer.layer=90
	layer.process_mode=Node.PROCESS_MODE_ALWAYS
	_arena.add_child(layer)
	var scene:=(load(AzrakarChapter.ENDING) as PackedScene).instantiate()
	_arena.get_tree().paused=true
	layer.add_child(scene)
	scene.connect("finished",func()->void:
		_arena.get_tree().paused=false
		layer.queue_free()
		_arena._on_encounter_completed())
func cleared()->bool: return run.chapter_complete
func unique_kills()->int: return leg.kills()
func local_checkpoint()->String: return run.local_checkpoint()
func note_death(body:Node)->Dictionary:
	return leg.note_death(body) if leg.owns(body) else post.note_death(body)
func recover_fall(body:Node3D)->void:
	if leg.owns(body):
		leg.recover(body)
		return
	if post.owns(body):
		post.recover(body)
		return
	body.global_position=S.YIELDING_BOSS
	body.reset_physics_interpolation()


func include_earlier_maps(summary: Dictionary) -> void:
	if summary.get("outcome") == "DEFEAT" and leg.active():
		summary["defeat_tip"] = leg.defeat_tip()

func _companion_status() -> void:
	if run.rooms != 3:
		_show_late_badge(companion.command_state())
		return
	match mercy.state:
		Mercy.State.FALLING:
			var left := maxf(0.0,Mercy.WARNING_TICKS-mercy.elapsed)
			var inside := mercy._inside()
			var raw: bool = _arena.player.collector.get_held(&"guard")
			var guarding: bool = _arena.player.is_guarding()
			var detail := "Step beneath the palm" if not inside else ("Guard active · stay!" if mercy._fresh and raw and guarding else ("Release, then raise Guard" if raw else "Raise Guard now"))
			_late_context("Shield the soldier",detail,inside and not raw,&"guard",left/AshGardenClock.PER_SECOND,left/Mercy.WARNING_TICKS)
		Mercy.State.SUPPORTING:
			var left := maxf(0.0,Mercy.SHELTER_TICKS-mercy.elapsed)
			_late_context("Soldier moving","Hold Guard; stay beneath palm",false,&"",left/AshGardenClock.PER_SECOND,left/Mercy.SHELTER_TICKS)
		Mercy.State.MISSED: _late_context("Brace missed","Release · prepare to retry",false,&"")
		Mercy.State.SAFE: _end_late_badge(_hint,"Soldier sheltered")
		_: _late_context("Shield the soldier","Wait for the palm",false,&"")

func music_boss_id() -> String:
	return "azrakar" if run.rooms == 2 and is_instance_valid(boss) and not boss.yielded else ""

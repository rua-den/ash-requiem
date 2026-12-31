extends SceneTree

# Kane (Quaternius Superhero body): registry/select, stats bounds, every combat state maps to a UAL clip,
# weapons follow the hand bone, bow pose runs on the UE bone names.
#   godot --headless --path . --script res://tests/playtest/kane_character_smoke.gd

const KEY_J := 74
const KEY_F := 70
const KEY_L := 76
const KEY_W := 87
const KEY_TAB := 4194306
const CFG := "user://kane_character_smoke.cfg"
const ACTION_IDS: Array[String] = [
	"light_opener", "light_follow", "light_finish", "heavy_neutral", "heavy_finish", "dash_attack",
	"launcher", "slam", "air_light_1", "air_light_2", "air_light_3", "air_finisher",
	"gauntlets_light_1", "gauntlets_light_3", "gauntlets_heavy_dive", "gauntlets_counter",
	"twin_blades_light_5", "twin_blades_heavy_orbit", "chain_whip_light_2", "chain_whip_heavy_spin", "unknown_action",
]

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _model() -> SuperheroCharacterModel:
	return _player.get_node_or_null("Motor/Body/CharModel") as SuperheroCharacterModel

func _spawn(loadout: Array[StringName]) -> void:
	if _player != null and is_instance_valid(_player):
		_player.queue_free()
		await process_frame
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_player.set_loadout(WeaponRegistry.build_loadout(loadout))
	await _frames(6)
	CharacterRegistry.apply_to(_player, &"ronin")
	await _frames(6)
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.velocity = Vector3.ZERO

func _sword_on_hand(tag: String) -> void:
	var model := _model()
	await process_frame
	var sword := _player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
	var grip := model.hand_attachment.global_transform.basis.orthonormalized() * model.grip_position
	# Vesper and Mars seat at the center of the palm; other legacy carriers mount at the authored wrist offset.
	var expected := model.palm_position(false) if tag in ["katana", "chain_whip"] else model.hand_attachment.global_position + grip
	_check(sword.global_position.distance_to(expected) < 0.02, "%s weapon mount follows hand anchor (%.3f m off)" % [tag, sword.global_position.distance_to(expected)])

## A blow connects on the first active tick and hitstop holds that pose: it must be the clip's strike frame,
## not wherever playback had run on to.
func _hitstop_holds_the_strike(animator: SuperheroAnimator, model: SuperheroCharacterModel) -> void:
	_player.reset_player()
	_player.motor.velocity = Vector3.ZERO
	await _frames(20)
	var director := AshGruntDirector.new()
	root.add_child(director)
	var grunt: Node3D = (load("res://game/enemy/grunt.tscn") as PackedScene).instantiate()
	root.add_child(grunt)
	grunt.global_position = _player.motor.global_position * Vector3(1, 0, 1) + _player.motor.facing * 1.4
	grunt.setup(_player, director, 700, 5000.0)
	grunt.set_physics_process(false)
	_player.set_target_candidates([grunt])
	_tap(KEY_J)
	var held := false
	for i in 40:
		await physics_frame
		if _player.melee_hitbox.is_feedback_held():
			held = true
			break
	await physics_frame
	var ap: AnimationPlayer = model.animation_player
	var frac := ap.current_animation_position / maxf(ap.current_animation_length, 0.001)
	_check(held and animator.current_clip == "Sword_Attack" and absf(frac - float(SuperheroAnimator.SWORD[1])) < 0.005,
		"hitstop holds the strike frame (%s at %.3f)" % [animator.current_clip, frac])
	grunt.queue_free()
	director.queue_free()
	await _frames(2)

func _run() -> void:
	CharacterRegistry.config_path = CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)

	# Registry, unlock, select list, stats bounds.
	var def := CharacterRegistry.get_def(&"ronin")
	_check(def != null and CharacterRegistry.ids().has(&"ronin"), "registry lists Kane")
	_check(CharacterRegistry.is_unlocked(&"ronin") and CharacterRegistry.resolve_id(&"ronin") == &"ronin", "Kane playable in PLAY")
	_check(SkinRegistry.resolve(def) != null and def.kit_script != null and def.display_name == "Kane", "def has model, kit, name")
	_check(is_equal_approx(def.max_health, 120.0) and is_equal_approx(def.move_speed_mps, 4.6), "Kane retains Ser's health and speed")
	_check(is_equal_approx(def.dodge_distance_m, 2.2) and def.dodge_invuln_ticks == 13, "Kane retains Ser's dodge profile")
	_check(def.perfect_guard_ticks == 20 and is_equal_approx(def.damage_mult, 1.0), "Kane retains Ser's guard and damage")
	var select := CharacterSelect.new()
	root.add_child(select)
	select.open(PlaytestSession.Mode.PLAY)
	await process_frame
	await process_frame
	_check(select.cards.size() == 2 and select.cards[0].get_meta("character_id") == &"ronin", "select screen shows Kane first")
	select.queue_free()

	# Model, clips, armour hook.
	await _spawn([&"katana", &"gauntlets"])
	var model := _model()
	_check(model != null and model.skeleton != null and model.animation_player != null, "Kane model with skeleton + AnimationPlayer")
	if model == null:
		print("KANE_CHARACTER_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
		quit(1)
		return
	_check(model.skeleton.get_bone_count() == 65 and model.skeleton.find_bone("hand_r") >= 0, "65-bone UE skeleton")
	_check(model.animator is SuperheroAnimator, "SuperheroAnimator drives the model")
	for clip in SuperheroAnimator.superhero_clips():
		_check(model.animation_player.has_animation(clip), "clip %s" % clip)
	for action_id in ACTION_IDS:
		var spec := SuperheroAnimator.superhero_spec(action_id)
		_check(model.animation_player.has_animation(spec[0]) and float(spec[1]) < float(spec[2]), "action %s -> %s" % [action_id, spec[0]])
	for clip in SuperheroAnimator.S_LOOPED:
		if model.animation_player.has_animation(clip):
			_check(model.animation_player.get_animation(clip).loop_mode == Animation.LOOP_LINEAR, "%s loops" % clip)
	_check(model.hand_attachment != null and model.hand_attachment.bone_name == "hand_r", "BoneAttachment3D on hand_r")
	_check(model.offhand_attachment != null and model.offhand_attachment.bone_name == "hand_l", "BoneAttachment3D on hand_l")
	_check(not (_player.get_node("Motor/ArmRig/UpperArm") as Node3D).visible, "procedural arm hidden")
	_check(player_kit_ok(), "RoninKit attached")
	await _sword_on_hand("katana")

	# States -> clips.
	var animator := model.animator
	await _frames(10)
	_check(animator.current_clip == SuperheroAnimator.S_IDLE, "idle (%s)" % animator.current_clip)
	_key(KEY_W, true)
	await _frames(40)
	_check(animator.current_clip == SuperheroAnimator.S_RUN or animator.current_clip == SuperheroAnimator.S_WALK, "move (%s)" % animator.current_clip)
	_key(KEY_W, false)
	await _frames(30)
	_player.reset_player()
	_player.motor.velocity = Vector3.ZERO
	await _frames(20)
	_player.emit_signal("landed", 6.0)
	await _frames(3)
	_check(animator.current_clip == SuperheroAnimator.S_LAND, "land (%s)" % animator.current_clip)
	await _frames(100)
	_tap(KEY_J)
	var swing := ""
	for i in 30:
		await physics_frame
		if String(_player.get_state_label()).begins_with("attack:"):
			swing = animator.current_clip
			break
	_check(swing == "Sword_Attack", "light attack swings Sword_Attack (%s)" % swing)
	# Strike-fraction retiming: on the first active tick the clip sits at its strike fraction.
	var runner: ActionRunner = _player.action_runner
	var action: CombatAction = runner.current_action
	var struck := false
	for i in 90:
		await physics_frame
		if runner.current_action == null:
			break
		var snap: Dictionary = runner.snapshot()
		var strike_t := ceilf(action.startup_seconds * 60.0 - 1e-6) / 60.0
		if absf(float(snap.get("elapsed_seconds", 0.0)) - strike_t) < 0.005:
			var length := model.animation_player.get_animation("Sword_Attack").length
			var frac := model.animation_player.current_animation_position / length
			_check(absf(frac - float(SuperheroAnimator.SWORD[1])) < 0.08, "strike frame lines up with the first active tick (%.2f)" % frac)
			struck = true
			break
	_check(struck, "sampled the strike moment")
	await _frames(60)
	await _hitstop_holds_the_strike(animator, model)
	_player.reset_player()
	await _frames(10)
	_key(KEY_L, true)
	await _frames(6)
	_check(String(_player.get_state_label()) == "guard" and animator.current_clip == SuperheroAnimator.S_GUARD, "guard (%s / %s)" % [_player.get_state_label(), animator.current_clip])
	_key(KEY_L, false)
	await _frames(20)
	_player.reset_player()
	await _frames(10)
	_tap(KEY_F)
	await _frames(4)
	_check(String(_player.get_state_label()) == "dodge" and animator.current_clip == SuperheroAnimator.S_DODGE, "dodge (%s / %s)" % [_player.get_state_label(), animator.current_clip])
	await _frames(40)
	_player.reset_player()
	await _frames(10)
	_player.receive_enemy_attack({"damage": 1.0, "attacker_position": Vector3(0, 0, 4), "attacker_id": 0})
	await _frames(3)
	_check(String(_player.get_state_label()) == "hitstun" and animator.current_clip == SuperheroAnimator.S_HIT, "hit (%s / %s)" % [_player.get_state_label(), animator.current_clip])
	_player.reset_player()
	await _frames(10)
	_player.receive_enemy_attack({"damage": 99999.0, "attacker_position": Vector3(0, 0, 4), "attacker_id": 0})
	await _frames(6)
	_check(String(_player.get_state_label()) == "dead" and animator.current_clip == SuperheroAnimator.S_DEATH, "death (%s / %s)" % [_player.get_state_label(), animator.current_clip])
	_player.reset_player()
	await _frames(10)
	_check(animator.current_clip == SuperheroAnimator.S_IDLE, "respawn idles")
	# Air, slam and jump clips resolve to real clips.
	for clip in [SuperheroAnimator.S_AIR_RISE, SuperheroAnimator.S_AIR, SuperheroAnimator.S_LAND]:
		_check(model.animation_player.has_animation(clip), "jump clip %s" % clip)

	# Other weapons mount on the hand.
	await _spawn([&"twin_blades", &"chain_whip"])
	await _sword_on_hand("twin_blades")
	_tap(KEY_TAB)
	await _frames(14)
	await _sword_on_hand("chain_whip")
	await _spawn([&"gauntlets", &"katana"])
	await _sword_on_hand("gauntlets")

	# Bow: base pose holds idle, IK pose is built from the UE bones and puts the grip near the aim point.
	await _spawn([&"katana", &"bow"])
	model = _model()
	_tap(KEY_TAB)
	await _frames(14)
	_check(_player.active_weapon().id == &"bow", "bow equipped")
	_check(model.bow_pose != null and model.bow_pose.is_usable(), "bow pose usable on the UE rig")
	if model.bow_pose != null:
		model.bow_pose.set_state(1.0, 0.3, 0.0)
		await _frames(4)
		var shoulder := model.skeleton.get_bone_global_pose(model.skeleton.find_bone("upperarm_l")).origin
		var reach := model.bow_pose.grip.origin.distance_to(shoulder)
		_check(reach > 0.2 and reach < 0.75, "bow grip within arm reach of the shoulder (%.2f m)" % reach)
		_check(model.bow_pose.hand.origin.is_finite() and model.bow_pose.hand.origin.distance_to(model.bow_pose.grip.origin) > 0.1, "draw hand pulled back from the bow hand")
		model.bow_pose.set_state(0.0, 0.0, 0.0)

	_player.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	print("KANE_CHARACTER_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func player_kit_ok() -> bool:
	var kit := CharacterRegistry.current_kit(_player)
	return kit is RoninKit and kit.def.id == &"ronin"

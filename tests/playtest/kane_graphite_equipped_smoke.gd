extends SmokeBase
## Exercise JawPinned in its original persisted skin slot with the real player, rig and input.

const PLAYER := preload("res://game/player/player_combat.tscn")
const BLADE_NATIVE := &"Kane_Ember_Rime_Blade_Native"
const BLADE_NATIVE_PATH := "res://game/weapons/twin_blades/kane_ember_rime_blade_native.res"
const PARTS := ["FistL", "FistR", "ShinL", "ShinR", "FootL", "FootR"]
var player: Node3D

func _run() -> void:
	IsolatedUserConfig.begin("graphite_equipped")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(32, 1, 32)
	collision.shape = box
	ground.add_child(collision)
	ground.position.y = -0.5
	root.add_child(ground)
	var def := CharacterRegistry.get_def(&"ronin")
	_check(SkinRegistry.select(def, &"kane_r4_graphite"), "current Kane skin is selectable")
	player = PLAYER.instantiate()
	root.add_child(player)
	CharacterRegistry.apply_to(player, &"ronin")
	player.set_loadout(WeaponRegistry.build_loadout([&"gauntlets", &"katana"]))
	input_target = player
	await _frames(20)
	var body := player.get_node("Motor/Body/CharModel") as KaneR4GraphiteModel
	_check(body != null, "live owner skin type")
	if body == null:
		_finish("JAWPINNED_EQUIPPED")
		return
	var face := body.find_child("Kane_Face", true, false) as MeshInstance3D
	_check(face != null and face.get_blend_shape_count() == 5, "original face and morphs retained beneath helmet")
	var helmet := body.skeleton.get_node_or_null("Kane_Helmet") as MeshInstance3D
	_check(helmet != null and helmet.is_visible_in_tree(), "JawPinned wears authored helmet in gameplay")
	_check(helmet != null and face != null and helmet.skin == face.skin and helmet.skeleton == NodePath(".."), "helmet driven by the original player's skeleton")
	for part in ["Kane_Face", "Kane_Brows", "Kane_Hair", "Kane_Strands", "Kane_Wisps"]:
		var obscured := body.skeleton.get_node_or_null(NodePath(part)) as MeshInstance3D
		_check(obscured != null and not obscured.visible, "original head retained but occluded: " + part)
	_check(body.find_child("Kane_OathRaised", true, false) == null, "no Graphite-only extra OathRaised mesh")
	_check_animation_inventory(body.animation_player)
	_check(SkinRegistry.selected_id(def) == &"kane_r4_graphite", "original saved skin ID resolves on disk")
	_check(body.skeleton.get_bone_count() == 65 and body.armor == null, "original host, no duplicate plate kit")
	_check(body.find_child("Kane_Blackened_Plate", true, false) != null, "original integrated legs/boots remain")
	for part: String in PARTS:
		_check(_visible_part(part) != null, "equipped " + part)
	for j in range(1, 5):
		_tap(KEY_J)
		var seen := false
		for frame in 75:
			await physics_frame
			var action: CombatAction = player.action_runner.current_action
			if action != null and String(action.action_id) == "gauntlets_light_" + str(j) and float(player.action_runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND >= action.startup_seconds + 0.5 * action.active_seconds:
				seen = true
				break
		_check(seen, "jab/cross/kick/finisher input " + str(j))
		if not seen: break
	await _frames(70)
	_key(KEY_W, true)
	await _frames(35)
	_check(["Walk", "Jog_Fwd", "Sprint"].has(body.animator.current_clip), "movement uses imported locomotion")
	_key(KEY_W, false)
	await _frames(12)
	var grounded: float = player.motor.global_position.y
	_tap(KEY_SPACE)
	await _frames(10)
	_check(player.motor.global_position.y > grounded + 0.02, "actual jump")
	await _frames(90)
	_check(player.motor.is_on_floor(), "returns to ground")
	_check(helmet != null and helmet.is_visible_in_tree() and not face.is_visible_in_tree(), "helm stays on during natural input and transitions")
	_tap(KEY_TAB)
	await _frames(20)
	var blade: MeshInstance3D
	for child in player.find_children("Mesh", "MeshInstance3D", true, false):
		if child.is_visible_in_tree() and child.mesh != null and child.get_parent().name == &"Model" and child.get_parent().has_node("Tip"):
			blade = child
			break
	_check(blade != null, "real Vesper ready after MOON swap")
	for part: String in PARTS:
		_check(_visible_part(part) == null, "MOON removes " + part + " on swap")
	_tap(KEY_TAB)
	await _frames(20)
	_check(_visible_part("FistR") != null, "MOON returns after Vesper swap")
	CharacterRegistry.apply_to(player, &"ronin", SkinRegistry.get_skin(&"ashcroft_plate"))
	await _frames(10)
	_check(not player.get_node("Motor/Body/CharModel") is KaneR4GraphiteModel, "original Kane model still works when applied explicitly")
	_check(player.get_node("Motor/Body/CharModel").find_child("Kane_Helmet", true, false) == null, "no JawPinned helmet on stock Kane")
	IsolatedUserConfig.end()
	_finish("JAWPINNED_EQUIPPED")

func _check_animation_inventory(live_player: AnimationPlayer) -> void:
	# The isolated source has no adapter-generated cuts or Blade Native library entries.
	var source := (load(KaneR4GraphiteModel.MODEL_PATH) as PackedScene).instantiate()
	var source_player := source.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var authored := source_player.get_animation_list() if source_player != null else PackedStringArray()
	source.free()
	_check(authored.size() == 45, "all 45 authored JawPinned clips in the original scene")
	# Normalization is part of the existing skin adapter naming contract.
	var expected := PackedStringArray(["Sword_Finishing_Cut", "Sword_Return_Cut", String(BLADE_NATIVE)])
	for clip in authored:
		expected.append(clip.trim_suffix("_Loop"))
	expected.sort()
	var actual := live_player.get_animation_list()
	actual.sort()
	_check(actual == expected, "exact live inventory: all 45 authored clips, both existing cuts and one named Blade Native asset")
	_check(live_player.has_animation(BLADE_NATIVE) and live_player.get_animation(BLADE_NATIVE).resource_path == BLADE_NATIVE_PATH, "the sole Blade Native clip uses the pinned Lab bake")

func _visible_part(label: String) -> MeshInstance3D:
	for child: Node in player.find_children(label, "MeshInstance3D", true, false):
		var art := child as MeshInstance3D
		if art.is_visible_in_tree() and art.mesh != null and String(art.get_parent().name) in ["FistModel", "ShinShell", "FootShell"]:
			return art
	return null

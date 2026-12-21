extends SmokeBase
## Exercise JawPinned in its original persisted skin slot with the real player, rig and input.

const PLAYER := preload("res://game/player/player_combat.tscn")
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
	_check(SkinRegistry.select(def, &"kane_r4_graphite"), "optional Kane skin is selectable")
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
	# The player adapter derives two sword cuts on top of the source’s 45 imported clips.
	var clip_names := body.animation_player.get_animation_list()
	_check(clip_names.size() == 47 and clip_names.has("Sword_Finishing_Cut") and clip_names.has("Sword_Return_Cut"), "45 authored clips plus the two existing runtime sword cuts")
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
	SkinRegistry.select(def, def.default_skin)
	CharacterRegistry.apply_to(player, &"ronin")
	await _frames(10)
	_check(not player.get_node("Motor/Body/CharModel") is KaneR4GraphiteModel, "original Kane still selectable")
	_check(player.get_node("Motor/Body/CharModel").find_child("Kane_Helmet", true, false) == null, "no JawPinned helmet on stock Kane")
	IsolatedUserConfig.end()
	_finish("JAWPINNED_EQUIPPED")

func _visible_part(label: String) -> MeshInstance3D:
	for child: Node in player.find_children(label, "MeshInstance3D", true, false):
		var art := child as MeshInstance3D
		if art.is_visible_in_tree() and art.mesh != null and String(art.get_parent().name) in ["FistModel", "ShinShell", "FootShell"]:
			return art
	return null

extends SmokeBase
const Rig := preload("res://game/campaign/garden/art/garden_hero_light.gd")

func _run() -> void:
	IsolatedUserConfig.begin("campaign_hero_lighting")
	GameSettings.set_effects_level(AshEnvQuality.LOW)
	var stage := Node3D.new()
	root.add_child(stage)
	var actor := Node3D.new()
	stage.add_child(actor)
	Rig.mount(stage, Color("c4d6e1"), Color("deac81"), Vector2(0.42, 0.83))
	var rig := stage.get_node("CampaignHeroLight") as Rig
	var fill := rig.get_node("Fill") as OmniLight3D
	var rim := rig.get_node("Rim") as OmniLight3D
	rig.follow(actor)
	await process_frame
	await process_frame
	_check(not rig.is_visible_in_tree(), "additional fill and rim are hidden on Low")
	GameSettings.set_effects_level(AshEnvQuality.NORMAL)
	await process_frame
	await process_frame
	_check(rig.is_visible_in_tree() and not fill.shadow_enabled and not rim.shadow_enabled,
		"Normal enables the two short, shadowless sources")
	_check(fill.light_color == Color("c4d6e1") and rim.light_color == Color("deac81")
		and is_equal_approx(fill.light_energy, 0.42) and is_equal_approx(rim.light_energy, 0.83),
		"the region controls fill and edge independently")
	_check(fill.global_position.z > actor.global_position.z and rim.global_position.z < actor.global_position.z,
		"the lights illuminate the player from opposing sides")
	var offset := Vector3(1, 0.0, 0.5)
	var old_fill := fill.global_position
	actor.position += offset
	actor.reset_physics_interpolation()
	await process_frame
	await process_frame
	_check(fill.global_position.is_equal_approx(old_fill + offset) and actor.position == offset,
		"light follows without changing the body")
	var previous_override: int = AshEnvQuality.forced_level
	AshEnvQuality.forced_level = AshEnvQuality.LOW
	await process_frame
	await process_frame
	_check(not rig.is_visible_in_tree(), "forced Low also suppresses the new lights")
	AshEnvQuality.forced_level = previous_override
	GameSettings.set_effects_level(AshEnvQuality.LOW)
	await process_frame
	await process_frame
	_check(not rig.is_visible_in_tree(), "returning to Low removes rendering cost without a reload")
	stage.queue_free()
	GameSettings.set_effects_level(AshEnvQuality.NORMAL)
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	for path: String in [GardenChapter.MAP_THREE_SCENE, GardenChapter.MAP_FOUR_SCENE, NerissaChapter.MAP, VeyrChapter.MAP_ONE_SCENE]:
		await _check_plate(path, path != VeyrChapter.MAP_ONE_SCENE)
	IsolatedUserConfig.end()
	_finish("CAMPAIGN_HERO_LIGHTING")


func _check_plate(path: String, tuned: bool) -> void:
	CampaignBook.reset()
	var arena: Node = (load(path) as PackedScene).instantiate()
	root.add_child(arena)
	await _frames(3)
	var label: String = path.get_file().get_basename()
	var player: Node = arena.get("player")
	var model: KaneR4GraphiteModel = player.get_node_or_null("Motor/Body/CharModel") as KaneR4GraphiteModel
	var plate: MeshInstance3D = model.find_child("Kane_Blackened_Plate", true, false) as MeshInstance3D if model != null else null
	_check(plate != null and plate.mesh != null, label + " uses the live JawPinned plate")
	if plate != null and plate.mesh != null:
		var tuned_count: int = 0
		for surface: int in plate.mesh.get_surface_count():
			var source: StandardMaterial3D = plate.mesh.surface_get_material(surface) as StandardMaterial3D
			var active: StandardMaterial3D = plate.get_active_material(surface) as StandardMaterial3D
			if tuned and source != null and source.resource_name in Rig.DARK_PLATE_SURFACES:
				tuned_count += 1
				_check(active != source and active.metallic < source.metallic and source.metallic >= 0.8,
					label + " gives " + source.resource_name + " a local diffuse response")
				_check(active.albedo_color == source.albedo_color and active.albedo_texture == source.albedo_texture
					and active.normal_texture == source.normal_texture and active.roughness == source.roughness,
					label + " keeps " + source.resource_name + " color, textures and roughness")
			else:
				_check(active == source, "%s keeps imported surface %d" % [label, surface])
		_check(tuned_count == (3 if tuned else 0), label + " applies the region-specific surfaces")
		var helmet: MeshInstance3D = model.find_child("Kane_Helmet", true, false) as MeshInstance3D
		_check(helmet != null and helmet.is_visible_in_tree() and helmet.material_override == null,
			label + " retains the equipped helmet")
	arena.queue_free()
	await _frames(2)

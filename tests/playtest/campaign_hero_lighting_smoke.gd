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
	IsolatedUserConfig.end()
	_finish("CAMPAIGN_HERO_LIGHTING")

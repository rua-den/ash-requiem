extends RefCounted
## Campaign-only identity and nameplate. Varkhan's armour and crown are
## part of his baked rig (game/enemy/models/baked/varkhan.scn).

static func configure(enemy: Node) -> void:
	if enemy == null or not enemy.has_method("get_threat") or enemy.get("nameplate") == null:
		return
	enemy.set_meta(&"campaign_boss", true)
	enemy.set_meta(&"campaign_boss_id", &"varkhan")
	enemy.add_to_group(&"campaign_boss")

static func make_nameplate(host: Node3D) -> Label3D:
	var plate := Label3D.new()
	plate.name = "VarkhanNameplate"
	plate.text = "VARKHAN  ·  THE BELLFOUNDRY COLOSSUS"
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.no_depth_test = true
	plate.font_size = 52
	plate.pixel_size = 0.0038
	plate.outline_size = 12
	plate.modulate = Color("#FADCB4")
	plate.outline_modulate = Color("#261921")
	plate.position.y = 4.95
	plate.render_priority = 8
	host.add_child(plate)
	return plate

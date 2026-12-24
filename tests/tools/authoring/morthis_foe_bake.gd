extends "res://tests/tools/authoring/enemy_model_bake.gd"
## Bakes Morthis' rigs from the CC0 parts the enemy bake already uses: the strung dead of both armies and the bell
## keeper's robed body. They share the enemy clip library. Needs a real window:
##   godot --path . -s res://tests/tools/authoring/morthis_foe_bake.gd

const FOE_OUT := "res://game/campaign/morthis/foes/models/"
const LIBRARY := "res://game/enemy/models/baked/enemy_clips_male.res"
const BONE := Color(0.82, 0.79, 0.70)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(FOE_OUT)
	var soldier := ["helm", "helm_trim", "gorget", "pauldron_light", "belt", "tabard_front", "tabard_back", "bracer", "greave"]
	var specs := {
		"strung_red": {"parts": MALE_PEASANT, "tex": "T_Peasant_BaseColor", "width": 1.12, "pieces": soldier,
			"metal": Color(0.34, 0.33, 0.34), "cloth": Color(0.52, 0.06, 0.05), "tint": Color(0.52, 0.48, 0.48),
			"main": ["sword", 0.95]},
		"strung_white": {"parts": MALE_PEASANT, "tex": "T_Peasant_2_BaseColor", "width": 1.12, "pieces": soldier,
			"metal": Color(0.50, 0.50, 0.52), "cloth": Color(0.80, 0.77, 0.68), "trim": Color(0.45, 0.07, 0.06),
			"tint": Color(0.72, 0.70, 0.66), "main": ["sword", 0.95]},
		"strung_pike": {"parts": MALE_PEASANT, "tex": "T_Peasant_BaseColor", "width": 1.04,
			"pieces": ["helm", "helm_plume", "gorget", "belt", "tabard_front", "tabard_back", "bracer"],
			"metal": Color(0.40, 0.38, 0.36), "cloth": Color(0.80, 0.77, 0.68), "trim": Color(0.45, 0.07, 0.06),
			"tint": Color(0.58, 0.54, 0.50)},
		"bell_keeper": {"parts": MALE_PEASANT, "tex": "T_Peasant_2_BaseColor", "width": 0.92, "hooded": true,
			"pieces": ["mantle", "scarf", "cape_upper_ragged", "cape_lower_ragged", "loin_front", "loin_back", "sash", "belt_light"],
			"metal": IRON, "cloth": Color(0.17, 0.09, 0.10), "trim": Color(0.55, 0.40, 0.18), "tint": Color(0.36, 0.28, 0.30),
			"cloak": {"neck": 0.18, "hem": 0.36, "tatter": 0.16}},
	}
	for id: String in specs:
		var spec: Dictionary = specs[id]
		spec["pieces"] = (spec["pieces"] as Array).map(func(p: String) -> StringName: return StringName(p))
		var rig := _build(spec)
		var player := AnimationPlayer.new()
		player.name = "AnimationPlayer"
		rig.add_child(player)
		player.add_animation_library(&"", load(LIBRARY))
		_own(rig, rig)
		var scene := PackedScene.new()
		var error := scene.pack(rig)
		if error == OK:
			error = ResourceSaver.save(scene, FOE_OUT + id + ".scn", ResourceSaver.FLAG_COMPRESS)
		print("BAKED ", id, " err=", error)
		rig.free()
	quit(0)

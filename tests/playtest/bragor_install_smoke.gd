extends SmokeBase
## Install/packaging guard, not visual acceptance or a playthrough. The real route and ending
## must resolve their authored dependencies in Godot rather than run silently without them.
const ART := "res://game/campaign/bragor/art/"
const STORY := preload("res://game/campaign/bragor/story/bragor_story.gd")
const ENDING := preload("res://game/campaign/bragor/ending/ending.tscn")
const FLOOR := preload("res://game/campaign/bragor/route/foundry_floor.gd")

func _run() -> void:
	for filename: String in ["arrival.webp", "ending.webp"]:
		var path := ART + filename
		var plate := ResourceLoader.load(path) as Texture2D
		_check(plate != null and plate.get_size() == Vector2(1920, 1080), "imported full-size runtime plate: " + filename)
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = BragorChapter.ID
	var loader := AshLoadingScreen.new()
	root.add_child(loader)
	var loaded_plate := loader.find_child("FoundryArrival", true, false) as TextureRect
	_check(loaded_plate != null and loaded_plate.texture != null and loaded_plate.texture.resource_path == ART + "arrival.webp",
		"the real campaign loading screen uses the arrival plate")
	loader.free()
	CampaignBook.reset()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	var layout := FLOOR.new()
	root.add_child(layout)
	layout.build()
	_check(layout.has_node("FoundryDressing"), "route actually mounted its foundry dressing")
	layout.free()
	var costume := ResourceLoader.load(ART + "bragor_look.gd") as GDScript
	_check(costume != null and costume.has_method("dress") and costume.has_method("opening") and costume.has_method("plates"),
		"presentation receives live armor and seam state")
	var scene := ENDING.instantiate()
	root.add_child(scene)
	await process_frame
	var shown: Array = scene.get("_lines")
	var required := STORY.lines(&"yield").size() + STORY.lines(&"ending").size() + STORY.lines(&"nerissa_hook").size()
	_check(required >= 3 and shown.size() == required, "ending populated from all three authored beats")
	var pictures := scene.find_children("*", "TextureRect", true, false)
	var backplate := false
	for picture: TextureRect in pictures:
		if picture.texture != null and picture.texture.resource_path == ART + "ending.webp":
			backplate = true
	_check(backplate, "the ending puts the approved runtime plate on screen")
	scene.free()
	_finish("BRAGOR_INSTALL_SMOKE")

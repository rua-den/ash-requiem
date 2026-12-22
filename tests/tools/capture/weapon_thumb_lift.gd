extends SceneTree

# Bakes the list-size weapon thumbnails: crops the loadout renders, lifts the dark values and adds a pale rim so
# thin dark weapons (chain, bow) stay readable on the ink background.
#   godot --headless --path . --script res://tests/tools/capture/weapon_thumb_lift.gd

const SOURCE := "res://game/ui/art/loadout/%s.png"
const OUT := "res://game/ui/art/loadout/thumb/%s.png"
const SIZE := 192
const PAD := 6
const GAMMA := 0.62
const GAIN := 1.12
const RIM := Color(0.95, 0.82, 0.72, 0.62)
const RIM_RADIUS := 3

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for id in WeaponRegistry.available_ids():
		var source := Image.load_from_file(ProjectSettings.globalize_path(SOURCE % id))
		if source == null:
			continue
		source.convert(Image.FORMAT_RGBA8)
		var image := source.get_region(source.get_used_rect())
		var scale := float(SIZE) / float(maxi(image.get_width(), image.get_height()))
		image.resize(maxi(int(image.get_width() * scale), 1), maxi(int(image.get_height() * scale), 1), Image.INTERPOLATE_LANCZOS)
		var out := Image.create_empty(image.get_width() + PAD * 2, image.get_height() + PAD * 2, false, Image.FORMAT_RGBA8)
		for y in out.get_height():
			for x in out.get_width():
				out.set_pixel(x, y, _pixel(image, x - PAD, y - PAD))
		out.save_png(ProjectSettings.globalize_path(OUT % id))
		print("THUMB ", id, " ", out.get_size())
	quit(0)

func _alpha(image: Image, x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
		return 0.0
	return image.get_pixel(x, y).a

func _pixel(image: Image, x: int, y: int) -> Color:
	var inside := _alpha(image, x, y)
	var rim := 0.0
	for dy in range(-RIM_RADIUS, RIM_RADIUS + 1):
		for dx in range(-RIM_RADIUS, RIM_RADIUS + 1):
			if dx * dx + dy * dy <= RIM_RADIUS * RIM_RADIUS:
				rim = maxf(rim, _alpha(image, x + dx, y + dy))
	var back := Color(RIM.r, RIM.g, RIM.b, RIM.a * rim)
	if inside <= 0.0:
		return back
	var c := image.get_pixel(x, y)
	var lifted := Color(minf(pow(c.r, GAMMA) * GAIN, 1.0), minf(pow(c.g, GAMMA) * GAIN, 1.0), minf(pow(c.b, GAMMA) * GAIN, 1.0), c.a)
	return back.blend(lifted)

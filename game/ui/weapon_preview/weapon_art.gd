class_name AshWeaponArt
extends RefCounted
## List and slot pictures of the weapons: the baked, lifted thumbnail (tests/tools/capture/weapon_thumb_lift.gd),
## else the raw loadout render, else the def's own icon; always cropped to the painted area. Cached per id.

const THUMB_PATH := "res://game/ui/art/loadout/thumb/%s.png"
const ART_PATH := "res://game/ui/art/loadout/%s.png"

static var _cache: Dictionary[StringName, Texture2D] = {}

## Null for an empty id or a weapon that ships no picture.
static func texture(id: StringName) -> Texture2D:
	if id == &"":
		return null
	if _cache.has(id):
		return _cache[id]
	var art: Texture2D
	for path: String in [THUMB_PATH % String(id), ART_PATH % String(id)]:
		if ResourceLoader.exists(path):
			art = load(path) as Texture2D
			break
	if art == null:
		var def := WeaponRegistry.get_def(id)
		art = def.icon if def != null else null
	if art != null:
		var source := art.get_image()
		var region := source.get_used_rect() if source != null else Rect2i()
		if region.has_area():
			var cropped := AtlasTexture.new()
			cropped.atlas = art
			cropped.region = Rect2(region)
			cropped.filter_clip = true
			art = cropped
	_cache[id] = art
	return art

## Presentation accent of a weapon: its trail colour, else the shared ember.
static func accent(def: WeaponDef) -> Color:
	if def == null:
		return AshUiTheme.EMBER
	if def.element == &"fire_ice":
		return Color(0.55, 0.72, 1.0)
	return def.trail.color_light if def.trail != null else Color(0.95, 0.45, 0.3)

class_name CharacterRegistry
extends RefCounted
## Roster, selection, unlock flags and runtime application of a character onto the player.
##
## Arena integration (one line, after the player spawns and is in the tree):
##   CharacterRegistry.apply_to(player, CharacterRegistry.selected())

const DEFS: Array[String] = [
	"res://game/characters/data/ronin.tres",
	"res://game/characters/data/kagari.tres",
]
## Kane keeps the original fighter ID so saved selections and skins still resolve.
const DEFAULT_ID := &"ronin"
const DEV_FIGHTER_ID := &"kagari"
const SECTION := "character"
const UNLOCK_SECTION := "unlocked"
const MODEL_NODE := "CharModel"
const KIT_NODE := "CharacterKit"
## Kagari's story state: earned by clearing map VIII, and whether the player has been told.
const STORY_SECTION := "story"
const EARNED_KEY := "kagari_earned"
const ANNOUNCED_KEY := "kagari_announced"
## The fighter chosen at New Game+. Missing (every older profile) means Kane.
const CAMPAIGN_SECTION := "campaign"

static var config_path := "user://character.cfg"
static var _cache: Array[CharacterDef] = []
## True while the campaign is played as Kagari, so Kane stands in as the companion. Set by refresh_companion().
static var companion_is_kane := false

# ------------------------------------------------------------------ roster

static func all() -> Array[CharacterDef]:
	if _cache.is_empty():
		for path in DEFS:
			var def := load(path) as CharacterDef
			if def != null:
				_cache.append(def)
	return _cache

static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for def in all():
		out.append(def.id)
	return out

static func get_def(id: StringName) -> CharacterDef:
	for def in all():
		if def.id == id:
			return def
	return null

# ------------------------------------------------------------------ unlocks / selection

static func _load_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(config_path)
	return cfg

## Debug builds (editor, tests, debug export) and presets carrying `dev_roster`. The beta preset has neither.
static func dev_roster_enabled() -> bool:
	return OS.is_debug_build() or OS.has_feature("dev_roster")

## Training bypasses persisted flags for the production roster.
static func is_unlocked(id: StringName) -> bool:
	return _is_unlocked_for_build(id, dev_roster_enabled())

static func _is_unlocked_for_build(id: StringName, dev_roster: bool) -> bool:
	var def := get_def(id)
	if def == null:
		return false
	if id == DEV_FIGHTER_ID:
		return dev_roster or kagari_earned()
	if PlaytestSession.mode == PlaytestSession.Mode.TRAINING:
		return true
	if def.unlocked_by_default:
		return true
	return bool(_load_cfg().get_value(UNLOCK_SECTION, String(id), false))

## Clearing map VIII earns Kagari for good. A save already past it is read from the chapter's seal.
static func kagari_earned() -> bool:
	if bool(_load_cfg().get_value(STORY_SECTION, EARNED_KEY, false)):
		return true
	var abyss := AzrakarChapter.peek()
	return abyss.save_error == OK and abyss.has_entitlement(AzrakarChapter.Run.SEAL_VIII)

## Playable only through the dev flag: such a run banks no Cinders, mastery or records.
static func is_dev_only(id: StringName) -> bool:
	return id == DEV_FIGHTER_ID and not kagari_earned()

static func kagari_unannounced() -> bool:
	return not bool(_load_cfg().get_value(STORY_SECTION, ANNOUNCED_KEY, false)) and kagari_earned()

static func mark_kagari_announced() -> void:
	var cfg := _load_cfg()
	cfg.set_value(STORY_SECTION, EARNED_KEY, true)
	cfg.set_value(STORY_SECTION, ANNOUNCED_KEY, true)
	UserConfig.save(cfg, config_path)

## Story hook: persists an unlock flag for the production roster.
static func unlock(id: StringName) -> bool:
	if id == DEV_FIGHTER_ID or get_def(id) == null:
		return false
	var cfg := _load_cfg()
	cfg.set_value(UNLOCK_SECTION, String(id), true)
	return UserConfig.save(cfg, config_path) == OK

static func lock(id: StringName) -> void:
	var cfg := _load_cfg()
	if cfg.has_section_key(UNLOCK_SECTION, String(id)):
		cfg.erase_section_key(UNLOCK_SECTION, String(id))
		UserConfig.save(cfg, config_path)

## Who the campaign is played as: the New Game+ choice once New Game+ is entered, else Kane.
static func campaign_fighter() -> StringName:
	var id := StringName(String(_load_cfg().get_value(CAMPAIGN_SECTION, "fighter", String(DEFAULT_ID))))
	if id == DEFAULT_ID or not is_unlocked(id) or not CampaignBook.new_game_plus_active():
		return DEFAULT_ID
	return id

static func set_campaign_fighter(id: StringName) -> bool:
	if not is_unlocked(id):
		return false
	var cfg := _load_cfg()
	cfg.set_value(CAMPAIGN_SECTION, "fighter", String(id))
	return UserConfig.save(cfg, config_path) == OK

static func refresh_companion() -> void:
	companion_is_kane = PlaytestSession.is_campaign() and campaign_fighter() == DEV_FIGHTER_ID

## Campaign UI labels (never dialogue) name the player Kane and the companion Kagari.
## With Kagari playing, the two names trade places.
static func companion_text(text: String) -> String:
	if not (companion_is_kane and PlaytestSession.is_campaign()):
		return text
	var out := text.replace("Kagari", "\t").replace("Kane", "Kagari").replace("\t", "Kane")
	return out.replace("KAGARI", "\t").replace("KANE", "KAGARI").replace("\t", "KANE")

## An unavailable saved fighter reads as Kane while preserving the saved ID.
## In the campaign this is the campaign fighter, whatever was last picked for the Lab.
static func selected() -> StringName:
	if PlaytestSession.is_campaign():
		return campaign_fighter()
	var id := StringName(String(_load_cfg().get_value(SECTION, "selected", String(DEFAULT_ID))))
	return resolve_id(id)

static func select(id: StringName) -> bool:
	if not is_unlocked(id):
		return false
	var cfg := _load_cfg()
	cfg.set_value(SECTION, "selected", String(id))
	return UserConfig.save(cfg, config_path) == OK

## The id that will actually be played: the requested one when unlocked, else Kane.
static func resolve_id(id: StringName) -> StringName:
	return id if is_unlocked(id) else DEFAULT_ID

# ------------------------------------------------------------------ application

## Applies combat stats, swaps the body model, recolours the sword arm and attaches the kit. Returns the kit.
static func apply_to(player: Node, id: StringName = &"", skin: SkinDef = null) -> CharacterKit:
	var def := get_def(resolve_id(id if id != &"" else selected()))
	if def == null:
		return null
	var old := player.get_node_or_null(KIT_NODE)
	if old != null:
		player.remove_child(old)
		old.free()
	apply_visual(player, def, skin)
	if player.has_method("apply_character_stats"):
		player.call("apply_character_stats", def)
	player.set_meta("character_id", def.id)
	var kit: CharacterKit = def.kit_script.new() as CharacterKit if def.kit_script != null else CharacterKit.new()
	kit.def = def
	player.add_child(kit)
	return kit

static func current_kit(player: Node) -> CharacterKit:
	return player.get_node_or_null(KIT_NODE) as CharacterKit

## Visual swap only (select-screen previews, no logic attached). `skin` null wears the class's selected skin.
static func apply_visual(player: Node, def: CharacterDef, skin: SkinDef = null) -> void:
	var body := player.get_node_or_null("Motor/Body") as Node3D
	if body == null:
		return
	var previous := body.get_node_or_null(MODEL_NODE)
	if previous != null:
		body.remove_child(previous)
		previous.free()
	var model := SkinRegistry.build_model(skin if skin != null else SkinRegistry.resolve(def))
	for child in body.get_children():
		if child is Node3D:
			(child as Node3D).visible = model == null
	if model != null:
		model.name = MODEL_NODE
		body.add_child(model)
	_recolour_arm(player, def)

const ARM_PARTS := {
	"Motor/ArmRig/UpperArm": "sleeve",
	"Motor/ArmRig/Forearm/Mesh": "sleeve",
	"Motor/ArmRig/Forearm/Hand": "hand",
}

static func _recolour_arm(player: Node, def: CharacterDef) -> void:
	for path in ARM_PARTS:
		var mesh := player.get_node_or_null(path) as MeshInstance3D
		if mesh == null:
			continue
		if not mesh.has_meta("char_orig_material"):
			mesh.set_meta("char_orig_material", mesh.material_override)
		var color := def.sleeve_color if ARM_PARTS[path] == "sleeve" else def.hand_color
		if color.a <= 0.0:
			mesh.material_override = mesh.get_meta("char_orig_material") as Material
			continue
		var shader := load("res://game/vfx/shaders/character_rim.gdshader") as Shader
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("albedo", color)
		mat.set_shader_parameter("rim_color", def.sleeve_rim)
		mat.set_shader_parameter("rim_strength", 0.55)
		mat.set_shader_parameter("fill", 0.2)
		mesh.material_override = mat

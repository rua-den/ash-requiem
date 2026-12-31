class_name SkinRegistry
extends RefCounted
## Skin roster, per-class selection (persisted in the character.cfg system) and the model factory.
## The class decides stats and kit; the skin only decides what the body looks like.

const DEFS: Array[String] = [
	"res://game/characters/skins/data/ashcroft_plate.tres",
	"res://game/characters/skins/data/kagari_hood.tres",
	"res://game/characters/skins/data/ronin_chibi.tres",
	"res://game/characters/skins/data/kagari_chibi.tres",
	"res://game/characters/skins/data/kagari_r34.tres",
	"res://game/characters/skins/data/kane_r4_graphite.tres",
]
const R34_SCENE := "res://game/characters/models/kagari_r34.tscn"
const KANE_R4_SCENE := "res://game/characters/models/kane_r4_graphite.tscn"
const SECTION := "skin"
const UNLOCK_SECTION := "skins_unlocked"

static var _cache: Array[SkinDef] = []
## Paths handed to worker threads; collected at quit (an uncollected threaded load leaks).
static var _requested: Array[String] = []

static func all() -> Array[SkinDef]:
	if _cache.is_empty():
		for path in DEFS:
			var skin := load(path) as SkinDef
			if skin != null:
				_cache.append(skin)
	return _cache

static func get_skin(id: StringName) -> SkinDef:
	for skin in all():
		if skin.id == id:
			return skin
	return null

## Technical model tests can still use get_skin() to build archived assets directly.
static func _is_offered(id: StringName) -> bool:
	match id:
		&"ashcroft_plate", &"ronin_chibi":
			return CampaignBook.new_game_plus_active()
		&"kagari_hood", &"kagari_chibi":
			return false
	return true

## The skins a class offers, in its own order.
static func skins_for(def: CharacterDef) -> Array[SkinDef]:
	var out: Array[SkinDef] = []
	for id in def.skins:
		var skin := get_skin(id)
		if skin != null and _is_offered(id):
			out.append(skin)
	return out

# ------------------------------------------------------------------ unlocks / selection (CharacterRegistry.config_path)

static func _load_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(CharacterRegistry.config_path)
	return cfg

## Training bypasses unlock flags for offered skins. Both legacy Kane skins are NG+ rewards.
static func is_unlocked(id: StringName) -> bool:
	var skin := get_skin(id)
	if skin == null or not _is_offered(id):
		return false
	if id == &"ronin_chibi" or PlaytestSession.mode == PlaytestSession.Mode.TRAINING or skin.unlocked_by_default:
		return true
	return bool(_load_cfg().get_value(UNLOCK_SECTION, String(id), false))

static func unlock(id: StringName) -> bool:
	if get_skin(id) == null or not _is_offered(id):
		return false
	var cfg := _load_cfg()
	cfg.set_value(UNLOCK_SECTION, String(id), true)
	return UserConfig.save(cfg, CharacterRegistry.config_path) == OK

static func lock(id: StringName) -> void:
	var cfg := _load_cfg()
	if cfg.has_section_key(UNLOCK_SECTION, String(id)):
		cfg.erase_section_key(UNLOCK_SECTION, String(id))
		UserConfig.save(cfg, CharacterRegistry.config_path)

## A hidden or invalid saved skin falls back to the class default without rewriting the save.
static func selected_id(def: CharacterDef) -> StringName:
	var id := StringName(String(_load_cfg().get_value(SECTION, String(def.id), String(def.default_skin))))
	return id if def.skins.has(id) and _is_offered(id) and get_skin(id) != null else def.default_skin

static func select(def: CharacterDef, skin_id: StringName) -> bool:
	if not def.skins.has(skin_id) or not is_unlocked(skin_id):
		return false
	var cfg := _load_cfg()
	cfg.set_value(SECTION, String(def.id), String(skin_id))
	return UserConfig.save(cfg, CharacterRegistry.config_path) == OK

## The skin that will actually be worn: the persisted one when unlocked, else the class default.
static func resolve(def: CharacterDef) -> SkinDef:
	var id := selected_id(def)
	if not is_unlocked(id):
		id = def.default_skin
	return get_skin(id)

# ------------------------------------------------------------------ async preload

## Starts worker-thread loads of the skin's heavy files. Safe to call repeatedly; no-op for skins without any.
static func preload_async(skin: SkinDef) -> void:
	if skin == null:
		return
	for path in skin.preload_paths:
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			if ResourceLoader.load_threaded_request(path) == OK:
				_collect_at_quit(path)

static func _collect_at_quit(path: String) -> void:
	if not _requested.has(path):
		_requested.append(path)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and not tree.root.tree_exiting.is_connected(_collect_preloads):
		tree.root.tree_exiting.connect(_collect_preloads)

## Waits for a load still running: the engine would wait for its thread at quit anyway.
static func _collect_preloads() -> void:
	for path in _requested:
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
	_requested.clear()

## True once every heavy file of the skin is in memory (a skin without any is always ready).
static func preload_ready(skin: SkinDef) -> bool:
	if skin == null:
		return true
	for path in skin.preload_paths:
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true

## Menu start: stream the selected fighter's skin and every unlocked skin with heavy files.
static func preload_unlocked_async() -> void:
	for skin in all():
		if not skin.preload_paths.is_empty() and is_unlocked(skin.id):
			preload_async(skin)

# ------------------------------------------------------------------ factory

## Builds the body model for a skin (not yet in the tree). Quaternius skins get a SuperheroCharacterModel
## (SuperheroAnimator, armour kit); KayKit skins keep their rigged scene (SkeletalAnimator).
static func build_model(skin: SkinDef) -> Node3D:
	if skin == null or skin.model_scene == null:
		return null
	var model := skin.model_scene.instantiate() as Node3D
	if model is SkeletalCharacterModel:
		(model as SkeletalCharacterModel).apply_skin(skin)
	return model

# ------------------------------------------------------------------ validation

## Data check: every class has >= 1 skin, its default is among them, every skin exists and its scene builds the
## right model family. Returns human-readable errors (empty = ok).
static func validate() -> Array[String]:
	var errors: Array[String] = []
	var seen := {}
	for skin in all():
		if seen.has(skin.id):
			errors.append("duplicate skin id %s" % skin.id)
		seen[skin.id] = true
		if skin.model_scene == null:
			errors.append("skin %s: model scene missing" % skin.id)
			continue
		var node := skin.model_scene.instantiate()
		var superhero := node is SuperheroCharacterModel
		var scene_body: StringName = (node as SuperheroCharacterModel).body if superhero else &""
		node.free()
		if superhero and scene_body != skin.body:
			errors.append("skin %s: body %s does not match its scene (%s)" % [skin.id, skin.body, scene_body])
		if superhero != (skin.model_family == SkinDef.FAMILY_QUATERNIUS):
			errors.append("skin %s: scene does not match family %s" % [skin.id, skin.model_family])
		# Only the explicitly bound R34 and Kane R4 skins include their own costume.
		var r34_scene := skin.model_scene.resource_path == R34_SCENE
		if skin.id == &"kagari_r34" or r34_scene or skin.armor_variant == &"builtin_r34":
			if not (skin.id == &"kagari_r34" and r34_scene and skin.armor_variant == &"builtin_r34"
					and skin.model_family == SkinDef.FAMILY_QUATERNIUS and skin.body == SkinDef.BODY_FEMALE):
				errors.append("skin %s: invalid R34 costume binding" % skin.id)
		elif skin.id == &"kane_r4_graphite" or skin.model_scene.resource_path == KANE_R4_SCENE or skin.armor_variant == &"builtin_kane_r4":
			if not (skin.id == &"kane_r4_graphite" and skin.model_scene.resource_path == KANE_R4_SCENE
					and skin.armor_variant == &"builtin_kane_r4" and skin.model_family == SkinDef.FAMILY_QUATERNIUS
					and skin.body == SkinDef.BODY_MALE):
				errors.append("skin %s: invalid Kane R4 costume binding" % skin.id)
		elif skin.model_family == SkinDef.FAMILY_QUATERNIUS and not AshArmorKit.variants().has(skin.armor_variant):
			errors.append("skin %s: unknown armor variant %s" % [skin.id, skin.armor_variant])
	if all().size() != DEFS.size():
		errors.append("%d of %d skin files failed to load" % [DEFS.size() - all().size(), DEFS.size()])
	for def in CharacterRegistry.all():
		if def.skins.is_empty():
			errors.append("class %s has no skins" % def.id)
		if not def.skins.has(def.default_skin):
			errors.append("class %s: default skin %s not in its skin list" % [def.id, def.default_skin])
		for id in def.skins:
			if get_skin(id) == null:
				errors.append("class %s: skin %s does not exist" % [def.id, id])
		var default := get_skin(def.default_skin)
		if default != null and not default.unlocked_by_default:
			errors.append("class %s: default skin %s must be unlocked by default" % [def.id, def.default_skin])
	return errors

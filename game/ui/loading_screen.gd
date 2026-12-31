class_name AshLoadingScreen
extends Control
## Loading screen between the menu and the arena. It loads the arena scene and everything the arena loads
## on its first frames (fighters, enemies, camera, HUD, weapon rigs), advances a progress bar one step per frame
## so the window never freezes, then enters the arena. The arena itself re-adds a cover (`cover_until_freed`)
## for its synchronous build and shader warmup, so the one-time hitch never reaches a visible frame.
## Headless and test runs skip it: `enter_arena` changes scene directly.

const SCENE := "res://game/ui/loading_screen.tscn"
const PRELOAD_PATHS: Array[String] = [
	"res://game/player/player_combat.tscn",
	"res://game/enemy/grunt.tscn",
	"res://game/enemy/elite.tscn",
	"res://game/enemy/caster/caster.tscn",
	"res://game/camera/combat_camera.tscn",
	"res://game/ui/playtest_hud.tscn",
	"res://game/playtest/encounter/combat_lab.tres",
]
const HINTS: Array[String] = [
	"Issen at the last moment turns a hit into an opening.",
	"Soul absorption is risky; the loop rewards nerve.",
	"Switch weapons mid-chain to keep the style meter climbing.",
]
const LAYER := 100

## Loaded resources, kept until the arena has built: Godot frees an unreferenced resource at once,
## and the arena would load it from disk a second time.
static var _held: Array[Resource] = []

var progress := 0.0
var done := false
## Set when the arena cover is shown over a live arena instead of this standalone screen.
var _watch: Node
var _covering := false ## a freed `_watch` compares equal to null, so the mode is its own flag
var _bar: ProgressBar
var _pending: Array[String] = []
var _weapon_ids: Array[StringName] = []
var _weapon_i := 0
var _load_i := 0
var _stage := 0 # 0 scene loads, 1 weapon rigs, 2 selected skin model, 3 hand-over

## Headless (smokes, CI) and an explicit skip never show the screen.
static func should_show() -> bool:
	return DisplayServer.get_name() != "headless"

static func _destination() -> String:
	return CampaignBook.destination() if PlaytestSession.is_campaign() else PlaytestSession.ARENA_SCENE

## Menu hand-off: loading screen when visible, otherwise straight to the arena.
static func enter_arena(tree: SceneTree) -> void:
	if should_show() and ResourceLoader.exists(SCENE):
		tree.change_scene_to_file(SCENE)
	else:
		tree.change_scene_to_file(_destination())

## Arena side: cover the window while `watch` (the VFX warmup) still lives and the arena builds under it.
static func cover_until_freed(parent: Node, watch: Node) -> AshLoadingScreen:
	_release_held.call_deferred() # runs after the calling arena's _ready, which has taken what it needs
	if not should_show():
		return null
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	var screen := AshLoadingScreen.new()
	screen._watch = watch
	screen._covering = true
	layer.add_child(screen)
	parent.add_child(layer)
	return screen

static func _release_held() -> void:
	_held.clear()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	if _covering:
		return
	for path in PRELOAD_PATHS:
		if ResourceLoader.exists(path):
			_pending.append(path)
	_pending.append(_destination())
	_weapon_ids = WeaponRegistry.available_ids()

func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("101012")
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var region := AshLateChapters.by_id(CampaignBook.chapter) if PlaytestSession.is_campaign() else null
	if region != null:
		var plate := TextureRect.new()
		plate.name = "FoundryArrival" if region.id == BragorChapter.ID else "ChapterArrival"
		plate.texture = load(region.arrival_plate) as Texture2D
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		plate.modulate = Color(0.38, 0.38, 0.40)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		backdrop.add_child(plate)
		plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.anchor_left = 0.3
	column.anchor_right = 0.7
	column.anchor_top = 0.5
	column.anchor_bottom = 0.5
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)
	head.add_child(AshIcon.make(&"flame", 18.0, AshUiTheme.EMBER))
	var title := Label.new()
	title.text = region.heading if region != null else "L O A D I N G"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", AshUiTheme.EMBER)
	head.add_child(title)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 6)
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.add_theme_stylebox_override("background", AshUiTheme.style(Color(0.07, 0.05, 0.06, 0.8), AshUiTheme.PANEL_EDGE, 0, 1))
	_bar.add_theme_stylebox_override("fill", AshUiTheme.style(AshUiTheme.EMBER, AshUiTheme.EMBER, 0, 0))
	column.add_child(_bar)
	var hint := Label.new()
	CharacterRegistry.refresh_companion()
	hint.text = CharacterRegistry.companion_text(region.loading_hint if region != null else HINTS[randi() % HINTS.size()])
	if region != null:
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", AshUiTheme.MUTED)
	column.add_child(hint)

func _process(_delta: float) -> void:
	if done:
		return
	if _covering:
		_process_cover()
		return
	match _stage:
		0:
			_load_next()
		1:
			_warm_weapons()
		2:
			_warm_skin()
		_:
			_finish()
	_bar.value = progress

func _process_cover() -> void:
	if is_instance_valid(_watch) and _watch.is_inside_tree():
		progress = maxf(progress, float(_watch.get("_frames")) / float(AshVfxWarmup.LIFETIME_FRAMES))
		_bar.value = progress
		return
	done = true
	get_parent().queue_free()

## One scene per frame on the main thread (threaded loads race the global script classes and print parse errors).
func _load_next() -> void:
	if _load_i < _pending.size():
		_held.append(load(_pending[_load_i]))
		_load_i += 1
		progress = 0.8 * float(_load_i) / float(maxi(_pending.size(), 1))
	else:
		_stage = 1

## One weapon per frame: touching the def loads its rig scenes into the resource cache.
func _warm_weapons() -> void:
	if _weapon_i < _weapon_ids.size():
		WeaponRegistry.get_def(_weapon_ids[_weapon_i])
		_weapon_i += 1
		progress = 0.8 + 0.15 * float(_weapon_i) / float(maxi(_weapon_ids.size(), 1))
	else:
		_stage = 2
		progress = 0.95

## The selected fighter's skin may stream a large model on its first frame (Kagari R34); load it here instead.
func _warm_skin() -> void:
	var def := CharacterRegistry.get_def(CharacterRegistry.resolve_id(CharacterRegistry.selected()))
	var skin := VeyrChapter.skin() if PlaytestSession.is_campaign() and def != null and def.id == VeyrChapter.FIGHTER_ID \
		else (SkinRegistry.resolve(def) if def != null else null)
	if skin != null and skin.id == KagariR34Model.SKIN_ID:
		KagariR34Model.preload_assets()
	_stage = 3
	progress = 1.0

func _finish() -> void:
	done = true
	get_tree().change_scene_to_file(_destination())

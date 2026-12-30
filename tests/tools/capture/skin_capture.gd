extends SceneTree

# Windowed capture sheet: current skins (top row) and archived chibi assets (bottom row).
# Uses a throwaway config path, never the real user:// settings.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/skin_capture.gd -- <out_dir>

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const CELL := Vector2i(420, 560)
const ARCHIVED_CHIBI := {&"ronin": &"ronin_chibi", &"kagari": &"kagari_chibi"}

var _out := "user://"
var _arena: Node
var _cam: Camera3D

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()

func _aim(center: Vector3, size: float, yaw_deg: float) -> void:
	var b := Basis.from_euler(Vector3(-deg_to_rad(12.0), deg_to_rad(yaw_deg), 0.0))
	_cam.size = size
	_cam.global_transform = Transform3D(b, center + b.z * 20.0)
	_cam.make_current()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	CharacterRegistry.config_path = "user://skin_capture.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	_arena.ready_ok = false
	await _frames(8)
	var player: Node = _arena.player
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 0.05
	_cam.far = 200.0
	_arena.add_child(_cam)
	var ids := CharacterRegistry.ids()
	var sheet := Image.create(CELL.x * ids.size(), CELL.y * 2, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.05, 0.045, 0.055))
	for col in ids.size():
		var def := CharacterRegistry.get_def(ids[col])
		var skins: Array[StringName] = [def.default_skin, ARCHIVED_CHIBI[def.id]]
		for row in skins.size():
			var skin := SkinRegistry.get_skin(skins[row])
			CharacterRegistry.apply_visual(player, def, skin)
			await _frames(12)
			var motor := player.get_node("Motor") as Node3D
			_aim(motor.global_position, 3.6 if skin.id == def.default_skin else 5.0, 215.0)
			await _frames(4)
			var shot := await _grab()
			shot.convert(Image.FORMAT_RGBA8)
			var win := shot.get_size()
			var crop := Rect2i((win.x - CELL.x) / 2, (win.y - CELL.y) / 2, CELL.x, CELL.y)
			sheet.blit_rect(shot, crop, Vector2i(col * CELL.x, row * CELL.y))
			print("CAPTURED ", def.id, " ", skin.id)
	sheet.save_png("%s/skins_sheet.png" % _out)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CharacterRegistry.config_path))
	print("SAVED skins_sheet")
	quit(0)

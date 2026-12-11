extends SceneTree

# Windowed capture for the armor readability lane: every class in its default skin, front and back, in the arena
# lighting. Uses a throwaway config path, never the real user:// settings.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/armor_lift_capture.gd -- <out_dir> <tag>
# Writes <tag>_<class>_<front|back>.png plus <tag>_sheet.png (front row over back row).

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const CELL := Vector2i(420, 600)

var _out := "user://"
var _tag := "shot"
var _arena: Node
var _cam: Camera3D

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var shot := root.get_viewport().get_texture().get_image()
	shot.convert(Image.FORMAT_RGBA8)
	return shot

func _aim(center: Vector3, size: float, yaw_deg: float) -> void:
	var b := Basis.from_euler(Vector3(-deg_to_rad(12.0), deg_to_rad(yaw_deg), 0.0))
	_cam.size = size
	_cam.global_transform = Transform3D(b, center + b.z * 20.0)
	_cam.make_current()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	_tag = args[1] if args.size() > 1 else "shot"
	CharacterRegistry.config_path = "user://armor_lift_capture.cfg"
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
		CharacterRegistry.apply_to(player, def.id)
		await _frames(12)
		var motor := player.get_node("Motor") as Node3D
		var face: Vector3 = motor.facing if motor.get("facing") is Vector3 else Vector3.FORWARD
		var front_yaw := rad_to_deg(atan2(face.x, face.z)) + 20.0
		var yaws := [front_yaw, front_yaw + 180.0]
		var names := ["front", "back"]
		for row in 2:
			_aim(motor.global_position, 2.9, yaws[row])
			await _frames(4)
			var shot := await _grab()
			var win := shot.get_size()
			var at := _cam.unproject_position(motor.global_position) * (Vector2(win) / root.get_visible_rect().size)
			var crop := Rect2i(clampi(int(at.x) - CELL.x / 2, 0, win.x - CELL.x), clampi(int(at.y) - CELL.y / 2, 0, win.y - CELL.y), CELL.x, CELL.y)
			var cell := shot.get_region(crop)
			cell.save_png("%s/%s_%s_%s.png" % [_out, _tag, def.id, names[row]])
			sheet.blit_rect(shot, crop, Vector2i(col * CELL.x, row * CELL.y))
		print("CAPTURED ", def.id)
	sheet.save_png("%s/%s_sheet.png" % [_out, _tag])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CharacterRegistry.config_path))
	print("SAVED sheet")
	quit(0)

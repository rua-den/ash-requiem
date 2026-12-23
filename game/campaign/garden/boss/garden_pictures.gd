extends SceneTree
## Review pictures of the Garden prototype at the combat camera. Needs a real window:
##   godot --path . --script res://game/campaign/garden/boss/garden_pictures.gd -- <output_dir>

const ROOM := preload("res://game/campaign/garden/boss/test_room.tscn")
const BODY := preload("res://game/campaign/garden/boss/kagari_body.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const ARROW := preload("res://game/campaign/garden/rules/held_arrow.tres")
const ZONE := preload("res://game/campaign/garden/rules/still_zone_boss.tres")
## Screen right and screen down on the floor (the combat camera looks along yaw 45).
const RIGHT := Vector3(0.7071068, 0.0, -0.7071068)
const DOWN := Vector3(0.7071068, 0.0, 0.7071068)

var _out := ""
var _room: Node3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else OS.get_user_data_dir().path_join("garden")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1920, 1080)
	root.msaa_3d = Viewport.MSAA_4X
	for size: float in [1.0, 1.25, 1.4]:
		await _lineup("scale_%03d.png" % int(size * 100.0), size, -1.0)
	for spec: Array in [["floor_dark.png", 0.04], ["floor_mid.png", 0.18], ["floor_bright.png", 0.5]]:
		await _lineup(spec[0], 1.25, spec[1])
	await _fight()
	await _closeup()
	quit(0)


func _at(x: float, y: float) -> Vector3:
	return RIGHT * x + DOWN * y


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _shot(file: String) -> void:
	paused = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	print("SHOT ", file, " err=", root.get_texture().get_image().save_png(_out.path_join(file)))
	paused = false


func _open(grey: float, size: float) -> void:
	_room = ROOM.instantiate() as Node3D
	_room.floor_grey = grey
	root.add_child(_room)
	current_scene = _room
	_room.boss.auto_attack = false
	_room.boss.set_demon(true, size)
	await _frames(10)


func _close() -> void:
	_room.queue_free()
	await _frames(4)


func _grunt(at: Vector3) -> void:
	var grunt := GRUNT.instantiate() as Node3D
	grunt.call("setup", _room.player, null, 41, 11.0)
	_room.add_child(grunt)
	grunt.global_position = at
	grunt.rotation.y = AshGardenShape.yaw_of(-at)
	grunt.set("practice_dummy", true)
	grunt.process_mode = Node.PROCESS_MODE_DISABLED


func _human(at: Vector3, facing: Vector3) -> void:
	var holder := Node3D.new()
	_room.add_child(holder)
	holder.global_position = at
	holder.rotation.y = AshGardenShape.yaw_of(facing)
	var body := BODY.instantiate() as AshGardenKagariBody
	body.position.y = 0.9
	holder.add_child(body)
	body.set_demon(false)
	body.present(&"idle", 0.0)


func _tag(text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 10
	_room.add_child(label)
	label.global_position = at


## Demon beside her human form, with Kane, a skeleton, the sweep mid-warning, three hung arrows and a zone rim.
func _lineup(file: String, size: float, grey: float) -> void:
	await _open(grey, size)
	var kane := _at(-0.4, 1.4)
	_room.place_player(kane, -DOWN)
	_room.boss.global_position = _at(-3.4, -1.6)
	_human(_at(-6.2, -1.6), DOWN)
	_grunt(_at(0.6, 3.6))
	var center := _at(5.6, -0.4)
	var zone := AshGardenStillZone.spawn(_room, ZONE, center, -RIGHT + DOWN * 1.2)
	await _frames(50)
	for angle: float in [-19.0, -4.0, 11.0]:
		var from: Vector3 = _at(-2.2, -2.6) + Vector3.UP * ARROW.height_m
		var dir := AshGardenShape.flat_dir(_at(5.6, -1.6) - _at(-2.2, -2.6)).rotated(Vector3.UP, deg_to_rad(angle))
		AshGardenArrow.spawn(_room, ARROW, from, dir, _room.player)
	await _frames(24)
	_room.boss.perform(&"low_arc")
	await _frames(34)
	_tag("demon x%.2f" % size, _room.boss.global_position + _at(0.0, 0.9))
	_tag("human x1.0", _at(-6.2, -0.7))
	await _shot(file)
	zone.clear()
	await _close()


## The boss's own three attacks on the arena stone.
func _fight() -> void:
	await _open(-1.0, 1.25)
	var boss: AshGardenKagari = _room.boss
	boss.global_position = _at(-4.0, -1.0)
	_room.place_player(_at(0.0, 0.0), -RIGHT)
	_grunt(_at(3.0, 2.5))
	await _frames(10)
	boss.perform(&"low_arc")
	await _frames(30)
	await _shot("p1_sweep_warning.png")
	await _frames(20)
	await _shot("p1_sweep_strike.png")
	await _frames(110)
	_room.player.reset_player()
	boss.global_position = _at(-6.0, -1.0)
	_room.place_player(_at(0.0, 0.0), -RIGHT)
	await _frames(10)
	boss.perform(&"held_arrows")
	await _frames(32)
	await _shot("p2_draw.png")
	await _frames(62)
	await _shot("p2_hung.png")
	await _frames(150)
	_room.player.reset_player()
	boss.global_position = _at(-7.0, -1.5)
	_room.place_player(_at(0.0, 0.0), -RIGHT)
	await _frames(10)
	boss.perform(&"still_zone")
	await _frames(30)
	await _shot("p3_rim_forming.png")
	await _frames(70)
	await _shot("p3_held.png")
	var frames := 0
	while is_instance_valid(boss.zone) and boss.zone.phase != AshGardenStillZone.Phase.CRACK and frames < 300:
		await physics_frame
		frames += 1
	await _frames(12)
	await _shot("p3_crack.png")
	await _close()


## Not the gameplay camera: zoomed in to check horns, eyes and cloth.
func _closeup() -> void:
	await _open(0.18, 1.25)
	var boss: AshGardenKagari = _room.boss
	boss.global_position = _at(1.2, 0.0)
	_room.place_player(_at(1.2, 3.0), -DOWN)
	_human(_at(-1.2, 0.0), DOWN)
	_room.camera_rig.set_zoom_target(5.0)
	await _frames(20)
	boss.rotation.y = AshGardenShape.yaw_of(DOWN)
	_room.place_player(_at(0.0, 0.6), -DOWN)
	_room.player.hide()
	await _frames(60)
	await _shot("closeup_not_gameplay.png")
	await _close()

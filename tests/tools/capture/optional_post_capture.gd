extends "res://tests/playtest/optional_post_smoke.gd"
## Real-camera pictures of each optional encounter: from the road, in the fight and after it.
##   APPDATA=<scratch> godot --path . --script res://tests/tools/capture/optional_post_capture.gd -- <out dir> [place...]
## Needs a real renderer. Point APPDATA (XDG_DATA_HOME) at a scratch folder.

var _out := ""

func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	_out = String(args.pop_front())
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1280, 720)
	for name: String in (["foundry", "lake", "grove", "vault"] if args.is_empty() else args):
		await _shoot(name)
	_room.free()
	_finish("optional_post_capture")

func _shoot(name: String) -> void:
	var fixture := _fixture(name)
	_adapter = fixture.chapter
	_spec = fixture.spec
	await _open()
	for at: Vector3 in fixture.path:
		await _walk(at, 0.5, 900)
	await _frames(100)
	await _save(name + "_1_road")
	await _enter(fixture)
	await _frames(50)
	await _save(name + "_2_wake")
	for tick: int in 9000:
		if _arena.grunts.is_empty() or _arena.player.is_dead():
			break
		_room.player = _arena.player
		_room.enemies = _arena.grunts
		_bot.step()
		await physics_frame
		if tick == 90:
			await _save(name + "_3_fight")
	_bot.release()
	await _walk(_spec.note + Vector3(-0.9, 0, 0.3), 0.5, 600)
	await _frames(100)
	await _interact()
	await _frames(20)
	await _save(name + "_4_read")
	await _close()

func _save(label: String) -> void:
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(_out.path_join(label + ".png"))
	_check(error == OK, "saved " + label)

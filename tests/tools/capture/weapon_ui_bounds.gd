extends SceneTree

# Measures the space every move of every weapon sweeps in the HAND view (both fighters, default skins) and writes
# game/ui/weapon_preview/preview_frames.tres, the table the preview camera frames from. Run after changing a weapon
# clip, rig or the preview's move list:
#   godot --headless --fixed-fps 60 --path . --script res://tests/tools/capture/weapon_ui_bounds.gd

## Directions the outline is sampled along; a point is kept when it is the farthest one in any of them.
const DIRECTIONS := 64

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	IsolatedUserConfig.begin("weapon_ui_bounds")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	for i in 4:
		await process_frame
	var found: Dictionary = {}
	var armory: AshArmory = menu.armory
	for fighter_id in CharacterRegistry.ids():
		CharacterRegistry.select(fighter_id)
		armory.open(AshArmory.Tab.WEAPONS)
		armory.set_view(AshArmoryStage.View.HAND)
		for id in WeaponRegistry.available_ids():
			armory.select(id)
			for i in 3:
				await process_frame
			var demo: AshWeaponDemo = armory.stage.demo
			var moves: Dictionary = found.get_or_add(id, {})
			var last := 0
			var played := false
			var rounds := 0
			for i in 6000:
				# Start of the next tick: the last frame's final pose, after the weapon was moved into the hand.
				await physics_frame
				var title := String(demo.current_move()["title"])
				var points := AshArmoryStage.motion_points(demo.player)
				moves[title] = _outline(moves.get(title, PackedVector3Array()), points)
				# Between moves the pose belongs to both framings, so the camera can ease across without losing it.
				if demo.player.action_runner.current_action == null:
					var before := String(demo.moves[posmod(demo.move_index - 1, demo.moves.size())]["title"])
					moves[before] = _outline(moves.get(before, PackedVector3Array()), points)
				# One full loop: back at the first move after the others have played.
				if demo.move_index != last:
					last = demo.move_index
					played = played or last > 0
					# Twice round, so the first move is also measured with what the last one leaves behind.
					if played and last == 0:
						rounds += 1
						if rounds == 2:
							break
			print("MEASURED %s %s" % [fighter_id, id])
		armory.close()
	_write(found)
	IsolatedUserConfig.end()
	quit(0)

## The extreme point of `kept` and `added` along each sample direction (a Fibonacci sphere).
func _outline(kept: PackedVector3Array, added: PackedVector3Array) -> PackedVector3Array:
	var all := kept + added
	var chosen: Dictionary = {}
	for n in DIRECTIONS:
		var y := 1.0 - 2.0 * (float(n) + 0.5) / DIRECTIONS
		var angle := float(n) * PI * (3.0 - sqrt(5.0))
		var direction := Vector3(cos(angle) * sqrt(1.0 - y * y), y, sin(angle) * sqrt(1.0 - y * y))
		var best := -INF
		var at := Vector3.ZERO
		for point in all:
			var value := point.dot(direction)
			if value > best:
				best = value
				at = point
		chosen[at.snappedf(0.01)] = true
	return PackedVector3Array(chosen.keys())

func _write(found: Dictionary) -> void:
	var table := AshPreviewFrames.new()
	table.outlines = found
	var error := ResourceSaver.save(table, AshPreviewFrames.TABLE)
	print("WROTE %s error=%d" % [AshPreviewFrames.TABLE, error])

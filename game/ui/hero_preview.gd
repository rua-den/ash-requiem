class_name AshHeroPreview
extends SubViewportContainer
## Live 3D figure of the selected fighter (CharacterRegistry.selected() + its skin) for the main menu and the results
## screen. Own World3D in a transparent SubViewport, standing Idle clip, ember/ink lighting. The body is built a few
## frames after the node enters the tree so the first frame of the host scene is never blocked. The viewport is freed
## with the node and stops rendering the moment the node leaves the tree.

const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const BUILD_DELAY_FRAMES := 3
## Upper bound on waiting for a streaming skin before building (then it loads synchronously).
const PRELOAD_WAIT_FRAMES := 600
## Turn of the figure in degrees (three-quarter view). The sign picks which side of the screen the face turns to.
@export var yaw_degrees := 28.0

var viewport: SubViewport
var player: Node
## True once the figure is in the viewport (false for the few frames before, and without a model).
var built := false
var _pivot: Node3D
var _active := true
## Optional context for results (the main menu still previews the saved Lab fighter).
var fighter_override: StringName = &""
var skin_override: SkinDef

func _fighter() -> CharacterDef:
	var id := fighter_override if fighter_override != &"" else CharacterRegistry.resolve_id(CharacterRegistry.selected())
	return CharacterRegistry.get_def(id)

func _skin(def: CharacterDef) -> SkinDef:
	return skin_override if skin_override != null else SkinRegistry.resolve(def)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)

func _ready() -> void:
	_build_after_frames.call_deferred()

func _build_after_frames() -> void:
	for i in BUILD_DELAY_FRAMES:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or built:
		return
	# A model still streaming from the menu's worker thread: wait for it instead of blocking the frame.
	var def := _fighter()
	var skin := _skin(def) if def != null else null
	var waited := 0
	while is_inside_tree() and not SkinRegistry.preload_ready(skin) and waited < PRELOAD_WAIT_FRAMES:
		await get_tree().process_frame
		waited += 1
	if not is_inside_tree() or built:
		return
	_build()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _active else SubViewport.UPDATE_DISABLED
	built = true

## Pauses rendering and hides the figure while a full-screen overlay (fighter select, armory, controls) covers it;
## the 3D viewport otherwise keeps drawing behind the overlay.
func set_active(active: bool) -> void:
	_active = active
	visible = active
	if built:
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED

func _exit_tree() -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

## Dims the figure (defeat). Lighting stays, the whole image is darkened and desaturated a little.
func set_dimmed(dimmed: bool) -> void:
	modulate = Color(0.42, 0.38, 0.4, 0.9) if dimmed else Color.WHITE

func _build() -> void:
	var def := _fighter()
	if def == null:
		return
	var world := Node3D.new()
	viewport.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.30, 0.42)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	# Cold key from the upper left-front, hot ember rim from behind right: the silhouette reads against the dark art.
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 150, 0)
	key.light_energy = 0.95
	key.light_color = Color(0.85, 0.88, 1.0)
	world.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 20, 0)
	rim.light_energy = 1.5
	rim.light_color = Color(1.0, 0.55, 0.32)
	world.add_child(rim)
	_pivot = Node3D.new()
	_pivot.rotation_degrees.y = yaw_degrees
	world.add_child(_pivot)
	player = (load(PLAYER_SCENE) as PackedScene).instantiate()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	# A display-only fighter never strikes. Skip the impact pool before it enters the tree.
	player.get_node("GroundImpact").free()
	_pivot.add_child(player)
	CharacterRegistry.apply_visual(player, def, _skin(def))
	_pose_rest(player)
	_start_idle(player)
	for hidden in ["SwordTrail", "Motor/GuardShield", "Motor/ArmRig"]:
		var n := player.get_node_or_null(hidden) as Node3D
		if n != null:
			n.visible = false
	var motor := player.get_node_or_null("Motor") as Node3D
	if motor != null:
		motor.position = Vector3.ZERO
		motor.rotation = Vector3.ZERO
	var cam := Camera3D.new()
	cam.fov = 20.0
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 0.3, -9.0), Vector3(0.0, 0.2, 0.0), Vector3.UP)
	cam.current = true

## The preview player is process-disabled: only its AnimationPlayer runs, on the standing Idle clip
## (same pick as the Armory stage, never Crouch_Idle / Sword_Idle).
func _start_idle(root: Node) -> void:
	var best: AnimationPlayer = null
	var best_clip := &""
	var best_rank := 99
	for node in root.find_children("*", "AnimationPlayer", true, false):
		var anim := node as AnimationPlayer
		anim.process_mode = Node.PROCESS_MODE_ALWAYS
		for clip in anim.get_animation_list():
			var rank := AshArmoryStage._idle_rank(String(clip))
			if rank < best_rank:
				best_rank = rank
				best = anim
				best_clip = clip
	if best == null:
		return
	best.get_animation(best_clip).loop_mode = Animation.LOOP_LINEAR
	best.play(best_clip)

func _pose_rest(root: Node) -> void:
	var values := WeaponPresenter.to_values(WeaponPresenter.POSES["rest"])
	var arm := root.get_node_or_null("Motor/ArmRig") as Node3D
	var fore := root.get_node_or_null("Motor/ArmRig/Forearm") as Node3D
	var sword := root.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	if arm == null or fore == null or sword == null:
		return
	arm.rotation = values.arm_rot
	arm.position = values.arm_pos
	fore.rotation = values.fore_rot
	sword.rotation = values.sword_rot

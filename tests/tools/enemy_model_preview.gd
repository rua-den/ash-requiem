extends SceneTree
## Owner-review renders for the enemy model candidates. Presentation only; not wired into the game.
## Needs a real window:
##   godot --path . -s res://tests/tools/enemy_model_preview.gd -- <output_dir>

const PACK := "res://game/characters/models/third_party/quaternius_fantasy_outfits/"
const BODY_MALE := preload("res://game/characters/models/third_party/quaternius_superhero/Superhero_Male_FullBody.gltf")
const BODY_FEMALE := preload("res://game/characters/models/third_party/quaternius_superhero_female/Superhero_Female_FullBody.gltf")
const CLIPS := preload("res://game/characters/models/third_party/quaternius_superhero/UAL1_Standard.glb")
const SHADER := preload("res://game/enemy/models/enemy_model.gdshader")
const KIT := preload("res://game/characters/models/quaternius_armor/armor_kit.gd")
const KANE_SKIN := "res://game/characters/skins/data/ashcroft_plate.tres"
const PROPS := "res://game/characters/models/third_party/kaykit_skeletons/props/"
const WEAPONS := "res://game/weapons/third_party/quaternius_medieval_weapons/"
const KNIGHT := "res://game/characters/models/third_party/kaykit_adventurers/Knight.glb"
const HAMMER := "res://game/campaign/veyr/logic/hammer.tscn"

const IRON := Color(0.30, 0.30, 0.32)
const BRONZE := Color(0.55, 0.36, 0.17)
const DARK_RED := Color(0.34, 0.05, 0.045)
const ASH := Color(0.46, 0.43, 0.40)

const MALE_PEASANT := ["Male_Peasant_Body", "Male_Peasant_Arms", "Male_Peasant_Legs", "Male_Peasant_Feet"]
const MALE_RANGER := ["Male_Ranger_Body", "Male_Ranger_Arms", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots"]

## height: target standing height in metres. The current skeletons stand (skinned mesh only) at grunt/caster 2.6,
## shield 3.1, hammer 4.1, Varkhan 7.9; the realistic-proportion candidates are set a little under those.
var _specs := [
	{"id": "1_guard", "name": "Common guard", "height": 2.6, "width": 1.08,
		"parts": MALE_PEASANT, "tex": "T_Peasant_BaseColor", "tint": Color(0.62, 0.46, 0.40),
		"pieces": [&"helm", &"helm_trim", &"gorget", &"pauldron_light", &"belt", &"buckle", &"tabard_front", &"tabard_back", &"bracer"],
		"metal": IRON, "cloth": DARK_RED, "rim": Color(1.0, 0.45, 0.2),
		"main": ["claymore", 0.95], "off": ["buckler", 0.75], "action": ["Sword_Attack", 0.16]},
	{"id": "2_caster", "name": "Caster", "height": 2.65, "width": 1.0,
		"parts": MALE_PEASANT, "tex": "T_Peasant_2_BaseColor", "tint": Color(0.50, 0.42, 0.62),
		"pieces": [&"hood_ragged", &"hood_tail", &"mantle", &"scarf", &"cape_upper_ragged", &"cape_lower_ragged", &"loin_front", &"loin_back", &"sash", &"belt_light"],
		"metal": IRON, "cloth": Color(0.16, 0.07, 0.24), "rim": Color(0.7, 0.4, 1.0), "eyes": Color(0.8, 0.6, 1.0),
		"main": [], "off": ["staff", 1.0], "action": ["Spell_Simple_Shoot", 0.12]},
	{"id": "3_shield", "name": "Shield guard", "height": 3.1, "width": 1.18,
		"parts": MALE_RANGER + ["Male_Ranger_Feet_KneePads"], "tex": "T_Ranger_2_BaseColor", "tint": Color(0.66, 0.60, 0.52),
		"pieces": [&"helm", &"helm_trim", &"helm_plume", &"gorget", &"pauldron_mid", &"pauldron_trim", &"cuirass_heavy", &"cuirass_trim", &"belt", &"fauld", &"vambrace", &"greave"],
		"metal": Color(0.36, 0.23, 0.11), "cloth": Color(0.30, 0.24, 0.15), "rim": Color(1.0, 0.6, 0.2),
		"main": ["claymore", 0.75], "off": ["tower", 1.0], "view": 55.0, "action": ["Sword_Attack", 0.14]},
	{"id": "4_hammer", "name": "Hammer guard", "height": 3.5, "width": 1.45,
		"parts": MALE_RANGER + ["Male_Ranger_Acc_Pauldron", "Male_Ranger_Body_Belts"], "tex": "T_Ranger_BaseColor", "tint": Color(0.66, 0.46, 0.38),
		"pieces": [&"hood", &"cowl", &"gorget", &"pauldron_heavy", &"pauldron_trim", &"cuirass_light", &"belt", &"buckle", &"fauld", &"skirt_plate", &"vambrace", &"greave", &"boot"],
		"metal": Color(0.28, 0.17, 0.12), "cloth": Color(0.11, 0.035, 0.03), "trim": Color(0.2, 0.08, 0.05), "rim": Color(1.0, 0.35, 0.1),
		"eyes": Color(1.0, 0.45, 0.1), "hooded": true,
		"main": ["hammer", 0.95], "off": [], "action": ["Sword_Attack", 0.14]},
	{"id": "5_varkhan", "name": "Varkhan", "height": 5.4, "width": 1.22,
		"parts": MALE_RANGER + ["Male_Ranger_Acc_Pauldron", "Male_Ranger_Arms_Bracer"], "tex": "T_Ranger_2_BaseColor", "tint": Color(0.55, 0.36, 0.34),
		"pieces": [&"helm", &"helm_trim", &"gorget", &"gorget_trim", &"pauldron_heavy", &"pauldron_trim", &"cuirass_heavy", &"cuirass_trim", &"fauld", &"skirt_plate", &"tabard_front", &"vambrace", &"cuisse", &"greave", &"boot", &"cape_upper", &"cape_lower", &"belt", &"buckle"],
		"metal": Color(0.16, 0.15, 0.16), "cloth": Color(0.46, 0.035, 0.03), "accent": Color(0.85, 0.55, 0.2), "rim": Color(1.0, 0.45, 0.1),
		"eyes": Color(1.0, 0.7, 0.25), "crown": true,
		"main": ["claymore", 1.15], "off": [], "action": ["Sword_Attack", 0.15]},
	{"id": "6_assassin", "name": "Assassin", "height": 2.45, "width": 0.94, "female": true,
		"parts": ["Female_Ranger_Body", "Female_Ranger_Arms", "Female_Ranger_Legs", "Female_Ranger_Feet_Boots", "Female_Ranger_Head_Hood", "Female_Ranger_Body_Belts"],
		"tex": "T_Ranger_2_BaseColor", "tint": Color(0.42, 0.44, 0.50),
		"pieces": [&"scarf", &"scarf_tail_back", &"sash_tail", &"bandolier"],
		"metal": IRON, "cloth": Color(0.50, 0.03, 0.05), "trim": Color(0.22, 0.02, 0.03), "hooded": true, "rim": Color(0.95, 0.15, 0.2), "eyes": Color(1.0, 0.15, 0.12),
		"main": ["dagger", 1.9], "off": ["dagger2", 1.6], "action": ["Sword_Attack", 0.30]},
]

var _out := ""
var _stage: Node3D
var _camera: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else OS.get_user_data_dir().path_join("enemy_preview")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1920, 1080)
	root.msaa_3d = Viewport.MSAA_4X
	_build_world()
	await process_frame
	await _rig_check()
	await _lineup()
	await _portraits()
	await _gameplay_candidates()
	await _gameplay_current()
	quit(0)


# --- World -------------------------------------------------------------------

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.05, 0.055)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.52, 0.58)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 20, 0)
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 140.0
	sun.shadow_opacity = 0.7
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, -110, 0)
	fill.light_color = Color(0.55, 0.65, 0.95)
	fill.light_energy = 0.45
	root.add_child(fill)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 600)
	floor_mesh.mesh = plane
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.17, 0.15, 0.14)
	floor_material.roughness = 1.0
	floor_mesh.material_override = floor_material
	root.add_child(floor_mesh)
	_camera = Camera3D.new()
	root.add_child(_camera)
	_camera.current = true


func _new_stage() -> void:
	if _stage != null:
		root.remove_child(_stage)
		_stage.queue_free()
	_stage = Node3D.new()
	root.add_child(_stage)


func _front_camera(center: Vector3, width: float, pitch_deg: float = 8.0, yaw_deg: float = 0.0) -> void:
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var aspect := 1920.0 / 1080.0
	_camera.size = width / aspect
	var pitch := deg_to_rad(pitch_deg)
	var yaw := deg_to_rad(yaw_deg)
	_camera.position = center + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 90.0
	_camera.look_at(center)


## Same projection, yaw, pitch, boom and default zoom as AshCombatCamera.
func _gameplay_camera(focus: Vector3) -> void:
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = AshCombatCamera.ZOOM_DEFAULT
	var pitch := deg_to_rad(AshCombatCamera.PITCH_DEG)
	var yaw := deg_to_rad(AshCombatCamera.BASE_YAW_DEG)
	_camera.position = focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * AshCombatCamera.NOMINAL_BOOM
	_camera.rotation = Vector3(-pitch, yaw, 0.0)


func _shot(file: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := _out.path_join(file)
	var error := root.get_texture().get_image().save_png(path)
	print("SHOT ", path, " err=", error)


func _label(text: String, at: Vector3, size: int = 40) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.005
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 8
	label.position = at
	_stage.add_child(label)


# --- Candidate assembly ------------------------------------------------------

## Returns {root, skeleton, player, scale}. All meshes share one outfit skeleton (same 65 joints as UAL1).
func _build(spec: Dictionary) -> Dictionary:
	var parts: Array = spec["parts"]
	var holder := Node3D.new()
	var instance := (load(PACK + parts[0] + ".gltf") as PackedScene).instantiate() as Node3D
	holder.add_child(instance)
	var skeleton := instance.find_child("Skeleton3D", true, false) as Skeleton3D
	# The kit goes on first: with no mesh under the skeleton yet it skips its body cover mask.
	KIT.apply(skeleton, &"heavy_plate", _palette(spec))
	var albedo := load(PACK + String(spec["tex"]) + ".png") as Texture2D
	var tint: Color = spec["tint"]
	for mi in _meshes(instance):
		if mi.get_parent() == skeleton:
			_paint(mi, albedo, tint, spec["rim"])
	for i in range(1, parts.size()):
		var donor := (load(PACK + parts[i] + ".gltf") as PackedScene).instantiate()
		for mi in _meshes(donor):
			mi.owner = null
			mi.get_parent().remove_child(mi)
			skeleton.add_child(mi)
			mi.skeleton = NodePath("..")
			_paint(mi, albedo, tint, spec["rim"])
		donor.free()
	_add_head(skeleton, spec)
	var player := _add_clips(instance, skeleton)
	if spec.get("crown", false):
		_add_crown(skeleton)
	root.add_child(holder)
	_pose(player, "Idle", 0.0)
	skeleton.force_update_all_bone_transforms()
	var head_y := skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin.y
	var scale: float = float(spec["height"]) / (head_y + 0.24)
	var width: float = spec["width"]
	holder.scale = Vector3(width, 1.0, width) * scale
	root.remove_child(holder)
	return {"root": holder, "skeleton": skeleton, "player": player, "scale": scale, "spec": spec}


func _palette(spec: Dictionary) -> Dictionary:
	var metal: Color = spec["metal"]
	var cloth: Color = spec["cloth"]
	var accent: Color = spec.get("accent", BRONZE)
	return {
		"pieces": spec["pieces"],
		"metal": {"base": metal, "trim": BRONZE, "wear": metal.lightened(0.4)},
		"cloth": {"base": cloth, "trim": spec.get("trim", BRONZE.darkened(0.2)), "wear": ASH.darkened(0.3)},
		"accent": {"base": accent, "trim": accent.lightened(0.2), "wear": accent.lightened(0.4)},
		"rim": spec["rim"],
	}


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for child in node.find_children("*", "MeshInstance3D", true, false):
		result.append(child as MeshInstance3D)
	return result


func _paint(mi: MeshInstance3D, albedo: Texture2D, tint: Color, rim: Color) -> void:
	for surface in mi.mesh.get_surface_count():
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter(&"albedo_texture", albedo)
		material.set_shader_parameter(&"albedo", tint)
		material.set_shader_parameter(&"rim_color", Vector3(rim.r, rim.g, rim.b))
		material.set_shader_parameter(&"rim_strength", 0.35)
		mi.set_surface_override_material(surface, material)


## The outfits ship no heads: keep only the head and neck triangles of the Quaternius body already in the repo.
func _add_head(skeleton: Skeleton3D, spec: Dictionary) -> void:
	var donor := (BODY_FEMALE if spec.get("female", false) else BODY_MALE).instantiate()
	for mi in _meshes(donor):
		var source := mi.mesh as ArrayMesh
		var skin := mi.skin
		var keep_bind: Array[bool] = []
		for bind in skin.get_bind_count():
			var bone_name := String(skin.get_bind_name(bind))
			if bone_name.is_empty():
				bone_name = skeleton.get_bone_name(skin.get_bind_bone(bind))
			keep_bind.append(bone_name == "Head" or bone_name == "neck_01")
		var head := ArrayMesh.new()
		# Under a hood the crown of the skull is dropped so it cannot poke through the cloth.
		var crown_y := INF
		if spec.get("hooded", false):
			crown_y = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin.y + 0.15
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var count: int = vertices.size()
			var per := bones.size() / count
			var kept := PackedInt32Array()
			for i in range(0, indices.size(), 3):
				var inside := true
				for corner in 3:
					var v := indices[i + corner]
					var amount := 0.0
					for k in per:
						if keep_bind[bones[v * per + k]]:
							amount += weights[v * per + k]
					inside = inside and amount > 0.5 and vertices[v].y < crown_y
				if inside:
					kept.append_array(indices.slice(i, i + 3))
			if kept.is_empty():
				continue
			arrays[Mesh.ARRAY_INDEX] = kept
			for channel in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
				arrays[channel] = null
			var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
			head.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
			head.surface_set_material(head.get_surface_count() - 1, source.surface_get_material(surface))
		if head.get_surface_count() == 0:
			continue
		var part := MeshInstance3D.new()
		part.name = "Head_" + String(mi.name)
		part.mesh = head
		part.skin = skin
		skeleton.add_child(part)
		part.skeleton = NodePath("..")
		for surface in head.get_surface_count():
			var base := head.surface_get_material(surface) as BaseMaterial3D
			var material := ShaderMaterial.new()
			material.shader = SHADER
			material.set_shader_parameter(&"albedo_texture", base.albedo_texture)
			material.set_shader_parameter(&"rim_strength", 0.2)
			if base.resource_name == "MI_Eyes" and spec.has("eyes"):
				var glow: Color = spec["eyes"]
				material.set_shader_parameter(&"base_emission", glow)
				material.set_shader_parameter(&"base_energy", 3.0)
			else:
				material.set_shader_parameter(&"albedo", Color(0.62, 0.55, 0.53))
			part.set_surface_override_material(surface, material)
	donor.free()


func _attach(skeleton: Skeleton3D, bone: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	return attachment


func _metal(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.3
	material.roughness = 0.4
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


## Project-made primitives: horns for Varkhan.
func _add_crown(skeleton: Skeleton3D) -> void:
	var head := _attach(skeleton, "Head")
	var bone := skeleton.find_bone("Head")
	var rest := skeleton.get_bone_global_rest(bone).affine_inverse()
	var at := skeleton.get_bone_global_rest(bone).origin
	for side in [-1.0, 1.0]:
		var direction := Vector3(side * 0.85, 0.75, -0.1).normalized()
		var from := at + Vector3(side * 0.1, 0.19, 0.0)
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = 0.045
		mesh.height = 0.24
		mesh.radial_segments = 7
		var horn := MeshInstance3D.new()
		horn.mesh = mesh
		horn.material_override = _metal(Color(0.50, 0.31, 0.13))
		horn.transform = rest * Transform3D(Basis(Quaternion(Vector3.UP, direction)), from + direction * 0.1)
		head.add_child(horn)


## UAL1 clips copied onto the outfit skeleton. Only root and pelvis keep position tracks, so the outfit's own
## proportions survive; every other bone takes rotation only.
func _add_clips(instance: Node3D, skeleton: Skeleton3D) -> AnimationPlayer:
	var donor := CLIPS.instantiate()
	var source := donor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var player := AnimationPlayer.new()
	instance.add_child(player)
	player.root_node = player.get_path_to(instance)
	var skeleton_path := String(instance.get_path_to(skeleton))
	var library := AnimationLibrary.new()
	var missing := 0
	for clip in source.get_animation_list():
		var animation := source.get_animation(clip).duplicate() as Animation
		for track in range(animation.get_track_count() - 1, -1, -1):
			var path := animation.track_get_path(track)
			var bone := String(path.get_concatenated_subnames())
			if skeleton.find_bone(bone) < 0:
				missing += 1
				continue
			if animation.track_get_type(track) == Animation.TYPE_POSITION_3D and bone != "root" and bone != "pelvis":
				animation.remove_track(track)
				continue
			animation.track_set_path(track, NodePath(skeleton_path + ":" + bone))
		library.add_animation(String(clip).trim_suffix("_Loop"), animation)
	player.add_animation_library("", library)
	donor.free()
	if missing > 0:
		print("RIG tracks without a matching bone: ", missing)
	return player


func _pose(player: AnimationPlayer, clip: String, fraction: float) -> void:
	if not player.has_animation(clip):
		push_error("missing clip " + clip)
		return
	player.play(clip)
	player.seek(player.get_animation(clip).length * fraction, true)
	player.pause()


# --- Weapons -----------------------------------------------------------------

## A weapon node whose long axis is +Y with the grip at the origin, in metres at body scale 1.
func _weapon(kind: String) -> Node3D:
	var holder := Node3D.new()
	match kind:
		"claymore", "dagger", "dagger2":
			var file: String = {"claymore": "Claymore", "dagger": "Dagger", "dagger2": "Dagger_2"}[kind]
			var mi := MeshInstance3D.new()
			mi.mesh = load(WEAPONS + file + ".obj") as Mesh
			mi.scale = Vector3.ONE * (0.17 if kind == "claymore" else 0.2)
			holder.add_child(mi)
		"staff":
			_piece(holder, _cylinder(0.03, 0.04, 1.7), _metal(Color(0.20, 0.12, 0.08)), Vector3(0, 0.35, 0))
			for side in [-1.0, 1.0]:
				var prong := _piece(holder, _cylinder(0.008, 0.028, 0.34), _metal(BRONZE), Vector3(side * 0.09, 1.32, 0))
				prong.rotation.z = -side * 0.35
			var sphere := SphereMesh.new()
			sphere.radius = 0.09
			sphere.height = 0.18
			_piece(holder, sphere, _metal(Color(0.7, 0.4, 1.0), 3.0), Vector3(0, 1.36, 0))
		"hammer":
			holder.add_child((load(HAMMER) as PackedScene).instantiate())
	return holder


func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 8
	return mesh


func _piece(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	parent.add_child(mi)
	return mi


func _equip(built: Dictionary) -> void:
	var spec: Dictionary = built["spec"]
	var skeleton: Skeleton3D = built["skeleton"]
	var main: Array = spec["main"]
	var off: Array = spec["off"]
	if main.size() > 0:
		_hold(skeleton, "hand_r", main[0], main[1])
	if off.size() > 0:
		if off[0] == "tower" or off[0] == "buckler":
			_shield(built, off[0], off[1])
		else:
			_hold(skeleton, "hand_l", off[0], off[1])


func _hold(skeleton: Skeleton3D, bone: String, kind: String, size: float) -> void:
	var weapon := _weapon(kind)
	# Same grip as warden_rigged.tscn (rig axis +X), then turn the +Y long axis onto it.
	var grip := Basis.from_euler(Vector3(PI * 0.5, 0.0, PI * 0.5)) * Basis(Vector3.BACK, -PI * 0.5)
	weapon.transform = Transform3D(grip.scaled_local(Vector3.ONE * size), Vector3(0, 0.06, 0))
	_attach(skeleton, bone).add_child(weapon)


## Shields face forward and stay upright in the posed frame. Meshes come from the KayKit Knight already in the repo.
func _shield(built: Dictionary, kind: String, size: float) -> void:
	var skeleton: Skeleton3D = built["skeleton"]
	var holder: Node3D = built["root"]
	var hand := holder.global_transform.affine_inverse() * (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand_l"))).origin
	var tower := kind == "tower"
	var donor := (load(KNIGHT) as PackedScene).instantiate()
	var source := donor.find_child("Rectangle_Shield" if tower else "Round_Shield", true, false) as MeshInstance3D
	var mesh := source.mesh
	var shield := MeshInstance3D.new()
	shield.mesh = mesh
	for surface in mesh.get_surface_count():
		var material := (source.get_active_material(surface) as BaseMaterial3D).duplicate() as BaseMaterial3D
		material.albedo_color = Color(0.62, 0.50, 0.42)
		shield.set_surface_override_material(surface, material)
	donor.free()
	var box := mesh.get_aabb()
	var target := Vector3(0.78, 1.25, 0.2) if tower else Vector3(0.55, 0.55, 0.12)
	var fit := Basis.from_scale(target * size / box.size)
	var at := hand + Vector3(0.04, 0.0, 0.14)
	if tower:
		at = Vector3(hand.x * 0.8, 0.82, maxf(hand.z + 0.14, 0.42))
	var turn := Basis(Vector3.UP, 0.18)
	shield.transform = Transform3D(turn * fit, at - turn * fit * box.get_center())
	holder.add_child(shield)


func _place(spec: Dictionary, at: Vector3, yaw: float, clip: String, fraction: float) -> Dictionary:
	var built := _build(spec)
	var holder: Node3D = built["root"]
	_stage.add_child(holder)
	holder.position = at
	holder.rotation.y = yaw
	_pose(built["player"], clip, fraction)
	(built["skeleton"] as Skeleton3D).force_update_all_bone_transforms()
	_equip(built)
	return built


func _kane(at: Vector3, yaw: float) -> Node3D:
	var skin := load(KANE_SKIN) as SkinDef
	var model := skin.model_scene.instantiate() as Node3D
	model.call("apply_skin", skin)
	var holder := Node3D.new()
	holder.add_child(model)
	_stage.add_child(holder)
	holder.position = at + Vector3(0, 0.9, 0)
	# SkeletalCharacterModel turns its visual to face -Z.
	holder.rotation.y = yaw + PI
	model.set_process(false)
	var player := model.get("animation_player") as AnimationPlayer
	_pose(player, "Idle", 0.0)
	var skeleton := model.get("skeleton") as Skeleton3D
	_hold(skeleton, "hand_r", "claymore", 0.95)
	return holder


# --- Shots -------------------------------------------------------------------

## Rig evidence: the repo's own body (left of each pair) and an outfit (right) at the same clip time.
func _rig_check() -> void:
	_new_stage()
	var rows := [["Idle", 0.0], ["Walk", 0.25], ["Sword_Attack", 0.255]]
	var x := -6.0
	for row in rows:
		var body := BODY_MALE.instantiate() as Node3D
		var holder := Node3D.new()
		holder.add_child(body)
		_stage.add_child(holder)
		holder.position = Vector3(x, 0, 0)
		holder.rotation.y = 0.6
		var skeleton := body.find_child("Skeleton3D", true, false) as Skeleton3D
		_pose(_add_clips(body, skeleton), row[0], row[1])
		var spec: Dictionary = (_specs[0] as Dictionary).duplicate()
		spec.merge({"pieces": [], "parts": MALE_RANGER, "tex": "T_Ranger_BaseColor", "tint": Color.WHITE, "height": 1.82, "width": 1.0}, true)
		var built := _build(spec)
		_stage.add_child(built["root"])
		built["root"].position = Vector3(x + 1.7, 0, 0)
		built["root"].rotation.y = 0.6
		_pose(built["player"], row[0], row[1])
		_label("%s  (body / outfit)" % row[0], Vector3(x + 0.85, 2.35, 0))
		x += 5.0
	_front_camera(Vector3(-0.15, 1.05, 0), 15.0)
	await _shot("00_rig_check.png")


func _lineup() -> void:
	_new_stage()
	_kane(Vector3(-9.6, 0, 0), 0.25)
	_label("Kane", Vector3(-9.6, -0.3, 1.0))
	var xs := [-7.2, -4.7, -1.9, 1.6, 6.3, 10.6]
	for i in _specs.size():
		_place(_specs[i], Vector3(xs[i], 0, 0), 0.25, "Idle", 0.0)
		_label(_specs[i]["name"], Vector3(xs[i], -0.3, 1.0))
	_front_camera(Vector3(0.8, 2.5, 0), 25.0)
	await _shot("01_lineup.png")


func _portraits() -> void:
	for spec in _specs:
		_new_stage()
		var action: Array = spec["action"]
		_place(spec, Vector3.ZERO, 0.0, action[0], action[1])
		var height: float = spec["height"]
		_label("%s  -  %s" % [spec["name"], action[0]], Vector3(0, height * 1.2, 0), int(14 * height))
		_front_camera(Vector3(0, height * 0.62, 0), height * 2.7, 14.0, spec.get("view", 32.0))
		await _shot("02_%s.png" % spec["id"])


func _slots() -> Array[Vector3]:
	# Screen-space rows for the 45-degree camera: right = (1,0,-1), down = (1,0,1).
	var right := Vector3(1, 0, -1).normalized()
	var down := Vector3(1, 0, 1).normalized()
	return [
		right * -6.0 + down * -2.0, right * -1.5 + down * -2.6, right * 3.0 + down * -2.0,
		right * -4.5 + down * 3.4, right * 0.8 + down * 2.2, right * 6.0 + down * 3.0,
		down * 6.2,
	]


func _gameplay_candidates() -> void:
	_new_stage()
	var slots := _slots()
	for i in _specs.size():
		var action: Array = _specs[i]["action"]
		var clip: String = action[0] if i % 2 == 0 else "Idle"
		_place(_specs[i], slots[i], PI * 0.25, clip, action[1] if i % 2 == 0 else 0.0)
	_kane(slots[6], PI * 0.25 + PI)
	_gameplay_camera(Vector3(0, 1.2, 0))
	await _shot("03_gameplay_candidates.png")


func _gameplay_current() -> void:
	_new_stage()
	var slots := _slots()
	var scenes := [
		"res://game/enemy/grunt.tscn", "res://game/enemy/models/caster_model.tscn",
		"res://game/campaign/veyr/logic/shield.tscn", "res://game/campaign/veyr/logic/heavy.tscn",
		"res://game/campaign/veyr/logic/boss.tscn", "res://game/enemy/elite.tscn",
	]
	for i in scenes.size():
		var node := (load(scenes[i]) as PackedScene).instantiate() as Node3D
		node.process_mode = Node.PROCESS_MODE_DISABLED
		_stage.add_child(node)
		node.position = slots[i]
		node.rotation.y = PI * 0.25 + PI
		if node is AshEnemyModel:
			node.rotation.y = PI * 0.25 + PI
		for player in node.find_children("*", "AnimationPlayer", true, false):
			if (player as AnimationPlayer).has_animation("Idle"):
				_pose(player, "Idle", 0.0)
		_report("current " + String(scenes[i]).get_file(), node)
		print("HEIGHT ", String(scenes[i]).get_file(), " ", _height(node))
	_kane(slots[6], PI * 0.25 + PI)
	_gameplay_camera(Vector3(0, 1.2, 0))
	await _shot("04_gameplay_current.png")
	for spec in _specs:
		var built := _place(spec, Vector3(0, -50, 0), 0.0, "Idle", 0.0)
		_report("candidate " + String(spec["id"]), built["root"])


# --- Cost report -------------------------------------------------------------

func _report(label: String, node: Node) -> void:
	var triangles := 0
	var textures := {}
	for mi in _meshes(node):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for surface in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(surface)
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			var count: int = (indices as PackedInt32Array).size() if indices != null else 0
			if count == 0:
				count = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			triangles += count / 3
			var material := mi.get_active_material(surface)
			var texture: Texture2D = null
			if material is ShaderMaterial:
				texture = (material as ShaderMaterial).get_shader_parameter(&"albedo_texture") as Texture2D
			elif material is BaseMaterial3D:
				texture = (material as BaseMaterial3D).albedo_texture
			if texture != null:
				textures[texture.resource_path.get_file()] = "%dx%d" % [texture.get_width(), texture.get_height()]
	print("COST ", label, " triangles=", triangles, " meshes=", _meshes(node).size(), " albedo=", textures)


## Standing height of the skinned body (no weapons or UI), in world metres.
func _height(node: Node) -> float:
	var top := 0.0
	for mi in _meshes(node):
		if mi.skin != null and mi.is_visible_in_tree():
			var box := mi.global_transform * mi.get_aabb()
			top = maxf(top, box.end.y - (node as Node3D).global_position.y)
	return top

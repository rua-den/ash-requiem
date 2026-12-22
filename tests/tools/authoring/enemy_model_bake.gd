extends SceneTree
## Bakes the enemy rigs in game/enemy/models/baked/ from the CC0 parts already in the repo: the outfit parts, the
## Quaternius body's head, the AshArmorKit plates and the weapons are merged into one skinned mesh per enemy kind, so
## an enemy costs a couple of draw calls, and the retargeted UAL1 clips are saved once per body type and shared.
## The baked files are committed; edit SPECS here and run again instead of editing them.
## Needs a real window (it reads texture pixels):
##   godot --path . -s res://tests/tools/authoring/enemy_model_bake.gd

const OUT := "res://game/enemy/models/baked/"
const PACK := "res://game/characters/models/third_party/quaternius_fantasy_outfits/"
const BODY_MALE := preload("res://game/characters/models/third_party/quaternius_superhero/Superhero_Male_FullBody.gltf")
const BODY_FEMALE := preload("res://game/characters/models/third_party/quaternius_superhero_female/Superhero_Female_FullBody.gltf")
const CLIPS := preload("res://game/characters/models/third_party/quaternius_superhero/UAL1_Standard.glb")
const KIT := preload("res://game/characters/models/quaternius_armor/armor_kit.gd")
const WEAPONS := "res://game/weapons/third_party/quaternius_medieval_weapons/"
const KNIGHT := "res://game/characters/models/third_party/kaykit_adventurers/Knight.glb"

const IRON := Color(0.30, 0.30, 0.32)
const BRONZE := Color(0.55, 0.36, 0.17)
const DARK_RED := Color(0.34, 0.05, 0.045)
const ASH := Color(0.46, 0.43, 0.40)
## Blade steel: the two shades follow the pack's bevel faces, dim enough that they shade instead of blowing out.
const STEEL := Color(0.56, 0.61, 0.70)
const STEEL_SHADE := Color(0.32, 0.36, 0.44)
## Where an edged weapon points in the idle pose, rig space (+Z forward, -X the right hand's side): up and out, so
## the whole blade shows from the front and from the camera above instead of foreshortening into a stub.
const CARRY := {
	"sword": {"hand_r": Vector3(-0.34, 0.74, 0.58)},
	"dagger": {"hand_r": Vector3(-0.62, 0.45, 0.64), "hand_l": Vector3(0.62, 0.45, 0.64)},
}
## The broad face of a carried blade.
const BLADE_FACE := Vector3(0.0, 0.45, 0.9)
## Fraction of the source Sword_Attack that SuperheroAnimator measured as the strike.
const SWORD_STRIKE := 0.255
const FPS := 30.0

const MALE_PEASANT := ["Male_Peasant_Body", "Male_Peasant_Arms", "Male_Peasant_Legs", "Male_Peasant_Feet"]
const MALE_RANGER := ["Male_Ranger_Body", "Male_Ranger_Arms", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots"]

## width: sideways scale baked into the rig. The standing height is set by model_scale in each model .tscn.
var _specs := {
	"guard": {"parts": MALE_PEASANT, "tex": "T_Peasant_BaseColor", "width": 1.08,
		"pieces": [&"helm", &"helm_trim", &"gorget", &"pauldron_light", &"belt", &"buckle", &"tabard_front", &"tabard_back", &"bracer"],
		"metal": IRON, "cloth": DARK_RED, "tint": Color(0.62, 0.46, 0.40),
		"main": ["sword", 1.0], "off": ["buckler", 0.8]},
	"caster": {"parts": MALE_PEASANT, "tex": "T_Peasant_2_BaseColor", "width": 1.0,
		"pieces": [&"hood_ragged", &"hood_tail", &"mantle", &"scarf", &"cape_upper_ragged", &"cape_lower_ragged", &"loin_front", &"loin_back", &"sash", &"belt_light"],
		"metal": IRON, "cloth": Color(0.16, 0.07, 0.24), "tint": Color(0.50, 0.42, 0.62), "hooded": true,
		"off": ["staff", 1.0]},
	"elite": {"parts": MALE_RANGER + ["Male_Ranger_Acc_Pauldron", "Male_Ranger_Body_Belts"], "tex": "T_Ranger_BaseColor", "width": 1.22,
		"pieces": [&"helm", &"helm_trim", &"helm_plume", &"gorget", &"pauldron_mid", &"pauldron_trim", &"cuirass_heavy", &"cuirass_trim", &"belt", &"fauld", &"skirt_plate", &"vambrace", &"greave", &"boot"],
		"metal": Color(0.22, 0.22, 0.26), "cloth": Color(0.40, 0.03, 0.035), "tint": Color(0.50, 0.46, 0.50),
		"cloak": {"neck": 0.16, "hem": 0.27, "tatter": 0.11},
		"main": ["sword", 1.15]},
	"shield": {"parts": MALE_RANGER + ["Male_Ranger_Feet_KneePads"], "tex": "T_Ranger_2_BaseColor", "width": 1.18,
		"pieces": [&"helm", &"helm_trim", &"helm_plume", &"gorget", &"pauldron_mid", &"pauldron_trim", &"cuirass_heavy", &"cuirass_trim", &"belt", &"fauld", &"vambrace", &"greave"],
		"metal": Color(0.36, 0.23, 0.11), "cloth": Color(0.30, 0.24, 0.15), "tint": Color(0.66, 0.60, 0.52),
		"main": ["sword", 0.95]},
	"hammer": {"parts": MALE_RANGER + ["Male_Ranger_Acc_Pauldron", "Male_Ranger_Body_Belts"], "tex": "T_Ranger_BaseColor", "width": 1.45,
		"pieces": [&"hood", &"cowl", &"gorget", &"pauldron_heavy", &"pauldron_trim", &"cuirass_light", &"belt", &"buckle", &"fauld", &"skirt_plate", &"vambrace", &"greave", &"boot"],
		"metal": Color(0.28, 0.17, 0.12), "cloth": Color(0.11, 0.035, 0.03), "trim": Color(0.2, 0.08, 0.05), "tint": Color(0.66, 0.46, 0.38),
		"hooded": true, "main": ["hammer", 0.95]},
	"varkhan": {"parts": MALE_RANGER + ["Male_Ranger_Acc_Pauldron", "Male_Ranger_Arms_Bracer"], "tex": "T_Ranger_2_BaseColor", "width": 1.22,
		"pieces": [&"helm", &"helm_trim", &"gorget", &"gorget_trim", &"pauldron_heavy", &"pauldron_trim", &"cuirass_heavy", &"cuirass_trim", &"fauld", &"skirt_plate", &"tabard_front", &"vambrace", &"cuisse", &"greave", &"boot", &"belt", &"buckle"],
		"metal": Color(0.16, 0.15, 0.16), "cloth": Color(0.46, 0.035, 0.03), "accent": Color(0.85, 0.55, 0.2), "tint": Color(0.55, 0.36, 0.34),
		"crown": true, "cloak": {"neck": 0.17, "hem": 0.3, "tatter": 0.07}, "main": ["sword", 1.15]},
	"assassin": {"parts": ["Female_Ranger_Body", "Female_Ranger_Arms", "Female_Ranger_Legs", "Female_Ranger_Feet_Boots", "Female_Ranger_Head_Hood", "Female_Ranger_Body_Belts"],
		"tex": "T_Ranger_2_BaseColor", "width": 0.94, "female": true, "hooded": true,
		"pieces": [&"scarf", &"scarf_tail_back", &"sash_tail", &"bandolier", &"bracer"],
		"metal": IRON, "cloth": Color(0.46, 0.035, 0.07), "trim": Color(0.6, 0.57, 0.55), "accent": Color(0.75, 0.76, 0.82), "tint": Color(0.40, 0.44, 0.58),
		"main": ["dagger", 1.65], "off": ["dagger", 1.5]},
}

var _skeleton: Skeleton3D
var _binds: Array[Transform3D] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_save_war_hammer()
	var libraries := {}
	for id: String in _specs:
		var female: bool = _specs[id].get("female", false)
		var key := "female" if female else "male"
		var rig := _build(_specs[id])
		if not libraries.has(key):
			var library := _library(rig.find_child("Skeleton3D", true, false) as Skeleton3D)
			var path := OUT + "enemy_clips_%s.res" % key
			ResourceSaver.save(library, path, ResourceSaver.FLAG_COMPRESS)
			library.take_over_path(path)
			libraries[key] = library
		var player := AnimationPlayer.new()
		player.name = "AnimationPlayer"
		rig.add_child(player)
		player.add_animation_library(&"", libraries[key])
		_own(rig, rig)
		var scene := PackedScene.new()
		var error := scene.pack(rig)
		if error == OK:
			error = ResourceSaver.save(scene, OUT + id + ".scn", ResourceSaver.FLAG_COMPRESS)
		print("BAKED ", id, " err=", error)
		rig.free()
	quit(0)


func _own(node: Node, owner: Node) -> void:
	for child in node.get_children():
		child.owner = owner
		_own(child, owner)


# --- Rig and mesh -------------------------------------------------------------

## One surface under construction: everything that shares an albedo texture ends up in one of these.
class Surface extends RefCounted:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()

	func commit(mesh: ArrayMesh, material: Material) -> void:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)


func _build(spec: Dictionary) -> Node3D:
	var rig := Node3D.new()
	rig.name = "Rig"
	var armature := Node3D.new()
	armature.name = "Armature"
	rig.add_child(armature)
	var parts: Array = spec["parts"]
	var first := (load(PACK + parts[0] + ".gltf") as PackedScene).instantiate()
	var source_skeleton := first.find_child("Skeleton3D", true, false) as Skeleton3D
	_skeleton = Skeleton3D.new()
	_skeleton.name = "Skeleton3D"
	for i in source_skeleton.get_bone_count():
		_skeleton.add_bone(source_skeleton.get_bone_name(i))
	for i in source_skeleton.get_bone_count():
		_skeleton.set_bone_parent(i, source_skeleton.get_bone_parent(i))
		_skeleton.set_bone_rest(i, source_skeleton.get_bone_rest(i))
		_skeleton.reset_bone_pose(i)
	armature.transform = (source_skeleton.get_parent() as Node3D).transform
	_skeleton.transform = source_skeleton.transform
	armature.add_child(_skeleton)
	_binds.clear()
	for i in _skeleton.get_bone_count():
		_binds.append(_skeleton.get_bone_global_rest(i).affine_inverse())
	var first_skin := _meshes(first)[0].skin
	for i in first_skin.get_bind_count():
		_binds[_bind_bone(first_skin, i)] = first_skin.get_bind_pose(i)
	first.free()

	var cloth := Surface.new()
	for part: String in parts:
		var donor := (load(PACK + part + ".gltf") as PackedScene).instantiate()
		for mi in _meshes(donor):
			for s in mi.mesh.get_surface_count():
				_add_skinned(cloth, mi.mesh.surface_get_arrays(s), mi.skin, Color.WHITE, Vector2.ZERO)
		donor.free()
	_add_kit(cloth, spec)
	if spec.has("cloak"):
		_add_cloak(cloth, spec)
	_add_weapons(cloth, spec)

	var body := ArrayMesh.new()
	var outfit := StandardMaterial3D.new()
	outfit.resource_name = "Outfit"
	outfit.albedo_texture = load(PACK + String(spec["tex"]) + ".png")
	var eyes := ArrayMesh.new()
	var skins := _add_head(cloth, eyes, spec)
	cloth.commit(body, outfit)
	for texture: Texture2D in skins:
		var material := StandardMaterial3D.new()
		material.resource_name = "Skin"
		material.albedo_texture = texture
		material.albedo_color = Color(0.62, 0.55, 0.53)
		material.set_meta(&"own_tint", true)
		(skins[texture] as Surface).commit(body, material)
	_add_instance("Body", body)
	_add_instance("Eyes", eyes)
	if spec.get("crown", false):
		_add_crown()
	var width: float = spec["width"]
	rig.scale = Vector3(width, 1.0, width)
	return rig


func _add_instance(label: String, mesh: ArrayMesh) -> void:
	var skin := Skin.new()
	for i in _skeleton.get_bone_count():
		skin.add_bind(i, _binds[i])
		skin.set_bind_name(i, _skeleton.get_bone_name(i))
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.skin = skin
	_skeleton.add_child(mi)
	mi.skeleton = NodePath("..")


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for child in node.find_children("*", "MeshInstance3D", true, false):
		result.append(child as MeshInstance3D)
	return result


func _bind_bone(skin: Skin, bind: int) -> int:
	var bone_name := String(skin.get_bind_name(bind))
	return _skeleton.find_bone(bone_name) if not bone_name.is_empty() else skin.get_bind_bone(bind)


## Appends a skinned surface, remapping its bones onto the shared skin and keeping the four strongest influences.
func _add_skinned(into: Surface, arrays: Array, skin: Skin, color: Color, uv2: Vector2, keep := PackedInt32Array(), solid := false) -> void:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var indices: PackedInt32Array = keep if not keep.is_empty() else arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
	var per := bones.size() / vertices.size()
	var remap := {}
	for index in indices:
		if not remap.has(index):
			remap[index] = into.vertices.size()
			var influences: Array = []
			var fix := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
			var total := 0.0
			for k in per:
				var weight := weights[index * per + k]
				if weight > 0.0:
					influences.append([weight, bones[index * per + k]])
			influences.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			influences.resize(mini(influences.size(), 4))
			for row: Array in influences:
				total += row[0]
			for row: Array in influences:
				var bone := _bind_bone(skin, row[1])
				var delta := _binds[bone].affine_inverse() * skin.get_bind_pose(row[1])
				var w: float = row[0] / total
				fix.basis.x += delta.basis.x * w
				fix.basis.y += delta.basis.y * w
				fix.basis.z += delta.basis.z * w
				fix.origin += delta.origin * w
			into.vertices.append(fix * vertices[index])
			into.normals.append((fix.basis * normals[index]).normalized())
			into.uvs.append(uvs[index] if not uvs.is_empty() and not solid else Vector2.ZERO)
			into.uv2s.append(uv2)
			into.colors.append(color)
			for k in 4:
				if k < influences.size():
					into.bones.append(_bind_bone(skin, influences[k][1]))
					into.weights.append(influences[k][0] / total)
				else:
					into.bones.append(0)
					into.weights.append(0.0)
		into.indices.append(remap[index])


## Appends a rigid piece bound to one bone. `at` places it in that bone's space. Colour alpha below 1 marks an
## untextured vertex for enemy_model.gdshader; uv.x is its self light and uv2 its metallic and roughness.
func _add_rigid(into: Surface, bone: int, at: Transform3D, vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, colors: PackedColorArray, lit: float, surface_uv2: Vector2) -> void:
	var to_mesh := _binds[bone].affine_inverse() * at
	var normal_basis := to_mesh.basis.inverse().transposed()
	var base := into.vertices.size()
	for i in vertices.size():
		into.vertices.append(to_mesh * vertices[i])
		into.normals.append((normal_basis * normals[i]).normalized())
		into.uvs.append(Vector2(lit, 0.0))
		into.uv2s.append(surface_uv2)
		into.colors.append(colors[i] if colors.size() > 1 else colors[0])
		into.bones.append_array([bone, 0, 0, 0])
		into.weights.append_array([1.0, 0.0, 0.0, 0.0])
	var flip := to_mesh.basis.determinant() < 0.0
	for i in range(0, indices.size(), 3):
		into.indices.append_array([base + indices[i], base + indices[i + (2 if flip else 1)], base + indices[i + (1 if flip else 2)]])


## Linear-space colour of an untextured vertex. `rim` below 1 damps the rim (cloth).
func _solid(color: Color, rim := 1.0) -> Color:
	var linear := color.srgb_to_linear()
	linear.a = 0.25 * rim
	return linear


# --- Armor kit -----------------------------------------------------------------

## AshArmorKit's plates, baked: its wear shader's large features (edge wear, trim lines, hem bands, ground dirt)
## are written into vertex colours so the pieces can share the enemy shader (hit flash and death dissolve).
func _add_kit(into: Surface, spec: Dictionary) -> void:
	var metal: Color = spec["metal"]
	var cloth: Color = spec["cloth"]
	var accent: Color = spec.get("accent", BRONZE)
	var palette := {
		"pieces": spec["pieces"],
		"metal": {"base": metal, "trim": BRONZE, "wear": metal.lightened(0.4)},
		"cloth": {"base": cloth, "trim": spec.get("trim", BRONZE.darkened(0.2)), "wear": ASH.darkened(0.3)},
		"accent": {"base": accent, "trim": accent.lightened(0.2), "wear": accent.lightened(0.4)},
	}
	var kit := KIT.apply(_skeleton, &"heavy_plate", palette)
	var data: Dictionary = KIT._with_palette(KIT.VARIANTS[&"heavy_plate"], palette)
	for attachment in kit.get_children():
		if not attachment is BoneAttachment3D:
			continue
		var bone := _skeleton.find_bone((attachment as BoneAttachment3D).bone_name)
		var mesh := (attachment.get_child(0) as MeshInstance3D).mesh as ArrayMesh
		var kinds: Array = mesh.get_meta("kinds")
		for s in mesh.get_surface_count():
			var kind: int = kinds[s]
			var row: Dictionary = KIT._kind_palette(data, kind)
			var arrays := mesh.surface_get_arrays(s)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var masks: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			var soot: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var indices := PackedInt32Array()
			if arrays[Mesh.ARRAY_INDEX] != null:
				indices = arrays[Mesh.ARRAY_INDEX]
			if indices.is_empty():
				indices.resize(vertices.size())
				for i in vertices.size():
					indices[i] = i
			var colors := PackedColorArray()
			colors.resize(vertices.size())
			for i in vertices.size():
				colors[i] = _kit_color(kind, row, masks[i], soot[i].x, vertices[i])
			var metallic: float = float(row["metallic"]) * 0.7 if kind == KIT.METAL or kind == KIT.ACCENT else 0.0
			var lit := 0.2 if kind == KIT.ACCENT else 0.0
			_add_rigid(into, bone, Transform3D.IDENTITY, vertices, arrays[Mesh.ARRAY_NORMAL], indices,
				colors, lit, Vector2(metallic, float(row["rough"])))
	KIT.clear(_skeleton)
	var leftover := _skeleton.get_node_or_null(KIT.KIT_NAME)
	if leftover != null:
		leftover.free()
	for child in _skeleton.get_children():
		child.free()


func _kit_color(kind: int, row: Dictionary, mask: Color, hang: float, point: Vector3) -> Color:
	var base: Color = (row["base"] as Color).srgb_to_linear()
	var trim: Color = (row["trim"] as Color).srgb_to_linear()
	var wear: Color = (row["wear"] as Color).srgb_to_linear()
	var col := base
	var patina := fposmod(sin(point.dot(Vector3(127.1, 311.7, 74.7))) * 43758.5453, 1.0)
	col = col * (0.88 + 0.24 * patina)
	match kind:
		KIT.METAL:
			col = col.lerp(wear, smoothstep(0.28, 0.6, mask.r) * (0.4 + 0.45 * float(row["wear_amount"])))
			col = col.lerp(trim, smoothstep(0.52, 0.6, mask.r) * 0.55)
		KIT.CLOTH:
			col = col.lerp(base.lerp(trim, 0.9), maxf(smoothstep(0.42, 0.5, mask.r), mask.a))
			col = col.lerp(col * 0.45, smoothstep(0.35, 1.0, hang) * float(row["grime"]) * 0.6)
		KIT.LEATHER:
			col = col.lerp(trim, smoothstep(0.45, 0.75, mask.r) * 0.5)
		_:
			col = col.lerp(wear * 1.2, smoothstep(0.1, 0.55, mask.r) * 0.35)
	col = col.lerp(col * 0.55, mask.b * 0.8)
	var lum := col.r * 0.299 + col.g * 0.587 + col.b * 0.114
	col = col.lerp(Color(lum, lum, lum), 0.15)
	return Color(pow(col.r, 0.88), pow(col.g, 0.88), pow(col.b, 0.88), 0.25 * (0.35 if kind == KIT.CLOTH else 1.0))


# --- Cloak ------------------------------------------------------------------

## One static cloth from the nape to the knees, skinned by height over the spine and pelvis so it follows a bent
## back as a single sheet (the kit's two rigid cape plates come apart there). `neck` and `hem` are half widths.
func _add_cloak(into: Surface, spec: Dictionary) -> void:
	const ROWS := 12
	const COLUMNS := 12
	var cut: Dictionary = spec["cloak"]
	var spine := ["pelvis", "spine_01", "spine_02", "spine_03"].map(func(n: String) -> int: return _skeleton.find_bone(n))
	var heights := spine.map(func(b: int) -> float: return _skeleton.get_bone_global_rest(b).origin.y)
	var top := _skeleton.get_bone_global_rest(_skeleton.find_bone("neck_01")).origin.y - 0.03
	var bottom := _skeleton.get_bone_global_rest(_skeleton.find_bone("calf_l")).origin.y + 0.05
	var anchor: int = spine[3]
	var to_mesh := _binds[anchor].affine_inverse() * _skeleton.get_bone_global_rest(anchor).affine_inverse()
	var points: Array[Vector3] = []
	for row in ROWS + 1:
		var v := float(row) / ROWS
		var half := lerpf(cut["neck"], cut["hem"], v) + 0.05 * sin(minf(v * 3.0, 1.0) * PI * 0.5) * (1.0 - v)
		for column in COLUMNS + 1:
			var u := 2.0 * column / COLUMNS - 1.0
			var y := lerpf(top, bottom, v)
			if row >= ROWS - 1:
				# Torn hem: every column hangs a different length, with two deep rips.
				var tear := fposmod(sin(column * 91.7) * 4375.85, 1.0)
				if column == 3 or column == 8:
					tear = 2.2
				y += float(cut["tatter"]) * tear * (1.0 if row == ROWS else 0.35)
			var z := -0.19 - 0.11 * smoothstep(0.0, 0.55, v)
			z += 0.07 * u * u # the edges wrap round the sides
			z -= 0.022 * cos(u * PI * 3.0) * v # hanging folds
			points.append(Vector3(u * half, y, z))
	var cloth: Color = spec["cloth"]
	var base := into.vertices.size() # one sheet: the enemy shader draws both sides
	for row in ROWS + 1:
		for column in COLUMNS + 1:
			var p := points[row * (COLUMNS + 1) + column]
			var along := points[row * (COLUMNS + 1) + mini(column + 1, COLUMNS)] - points[row * (COLUMNS + 1) + maxi(column - 1, 0)]
			var down := points[mini(row + 1, ROWS) * (COLUMNS + 1) + column] - points[maxi(row - 1, 0) * (COLUMNS + 1) + column]
			var normal := down.cross(along).normalized()
			if normal.z > 0.0:
				normal = -normal # away from the back
			var u := 2.0 * column / COLUMNS - 1.0
			var shade := (1.0 - 0.4 * smoothstep(0.55, 1.0, float(row) / ROWS)) * (1.0 + 0.14 * cos(u * PI * 3.0))
			into.vertices.append(to_mesh * p)
			into.normals.append((to_mesh.basis * normal).normalized())
			into.uvs.append(Vector2.ZERO)
			into.uv2s.append(Vector2(0.0, 1.0))
			into.colors.append(_solid(Color(cloth.r * shade, cloth.g * shade, cloth.b * shade), 0.1))
			_weigh_by_height(into, p.y, spine, heights)
	for row in ROWS:
		for column in COLUMNS:
			var a := base + row * (COLUMNS + 1) + column
			var c := a + COLUMNS + 1
			into.indices.append_array(PackedInt32Array([a, a + 1, c, a + 1, c + 1, c]))


func _weigh_by_height(into: Surface, y: float, bones: Array, heights: Array) -> void:
	var upper := 1
	while upper < bones.size() - 1 and y > float(heights[upper]):
		upper += 1
	var share := clampf(inverse_lerp(heights[upper - 1], heights[upper], y), 0.0, 1.0)
	into.bones.append_array([bones[upper - 1], bones[upper], 0, 0])
	into.weights.append_array([1.0 - share, share, 0.0, 0.0])


# --- Head ------------------------------------------------------------------

## The outfits ship no heads: keep only the head and neck triangles of the Quaternius body already in the repo.
## Eyes go to their own mesh so they can glow.
func _add_head(cloth: Surface, eyes: ArrayMesh, spec: Dictionary) -> Dictionary:
	var donor := (BODY_FEMALE if spec.get("female", false) else BODY_MALE).instantiate()
	var by_texture := {}
	var eye := Surface.new()
	# Under a hood the crown of the skull is dropped so it cannot poke through the cloth.
	var crown_y := INF
	if spec.get("hooded", false):
		crown_y = _skeleton.get_bone_global_rest(_skeleton.find_bone("Head")).origin.y + 0.15
	for mi in _meshes(donor):
		var source := mi.mesh as ArrayMesh
		var skin := mi.skin
		var keep_bind: Array[bool] = []
		for bind in skin.get_bind_count():
			var bone_name := _skeleton.get_bone_name(_bind_bone(skin, bind))
			keep_bind.append(bone_name == "Head" or bone_name == "neck_01")
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var per := bones.size() / vertices.size()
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
			var base := source.surface_get_material(surface) as BaseMaterial3D
			if base.resource_name == "MI_Eyes":
				_add_skinned(eye, arrays, skin, Color.WHITE, Vector2.ZERO, kept)
				continue
			# Brows and lashes: not worth a draw call of their own, so they are flat dark vertices on the outfit surface.
			if base.resource_name.containsn("hair") or base.resource_name.containsn("brow"):
				_add_skinned(cloth, arrays, skin, _solid(Color(0.14, 0.09, 0.07)), Vector2(0.0, 0.9), kept, true)
				continue
			if not by_texture.has(base.albedo_texture):
				by_texture[base.albedo_texture] = Surface.new()
			_add_skinned(by_texture[base.albedo_texture], arrays, skin, Color.WHITE, Vector2.ZERO, kept)
	var glow := StandardMaterial3D.new()
	glow.resource_name = "Eyes"
	eye.commit(eyes, glow)
	donor.free()
	return by_texture


# --- Weapons -----------------------------------------------------------------

## Grip as in warden_rigged.tscn (rig axis +X), then the weapon's +Y long axis onto it.
func _grip(size: float) -> Transform3D:
	var basis := Basis.from_euler(Vector3(PI * 0.5, 0.0, PI * 0.5)) * Basis(Vector3.BACK, -PI * 0.5)
	return Transform3D(basis.scaled_local(Vector3.ONE * size), Vector3(0, 0.06, 0))


## The hand-space transform that holds a weapon's +Y along `direction` while the rig stands in its idle pose.
func _carry(bone: int, direction: Vector3, size: float) -> Transform3D:
	_pose_idle()
	# Composed by hand: outside the tree get_bone_global_pose() still answers with the rest pose.
	var posed := _skeleton.get_bone_pose(bone)
	var parent := _skeleton.get_bone_parent(bone)
	while parent >= 0:
		posed = _skeleton.get_bone_pose(parent) * posed
		parent = _skeleton.get_bone_parent(parent)
	var hand := posed.basis.orthonormalized()
	_reset_pose()
	var up := direction.normalized()
	var face := (BLADE_FACE - up * BLADE_FACE.dot(up)).normalized()
	var held := hand.inverse() * Basis(up.cross(face), up, face)
	return Transform3D(held.scaled_local(Vector3.ONE * size), Vector3(0, 0.06, 0))


func _pose_idle() -> void:
	var idle := CLIPS.instantiate()
	var clip := (idle.find_child("AnimationPlayer", true, false) as AnimationPlayer).get_animation("Idle")
	for track in clip.get_track_count():
		var target := _skeleton.find_bone(String(clip.track_get_path(track).get_concatenated_subnames()))
		if target >= 0 and clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			_skeleton.set_bone_pose_rotation(target, clip.rotation_track_interpolate(track, 0.0))
	idle.free()


func _reset_pose() -> void:
	for i in _skeleton.get_bone_count():
		_skeleton.reset_bone_pose(i)


func _add_weapons(into: Surface, spec: Dictionary) -> void:
	for slot: Array in [["main", "hand_r"], ["off", "hand_l"]]:
		if not spec.has(slot[0]):
			continue
		var kind: String = spec[slot[0]][0]
		var size: float = spec[slot[0]][1]
		var bone := _skeleton.find_bone(slot[1])
		if kind == "buckler":
			_add_buckler(into, bone, size)
			continue
		var at := _grip(size) if not CARRY.has(kind) else _carry(bone, CARRY[kind][slot[1]], size)
		for piece: Array in _weapon(kind):
			var mesh: Mesh = piece[0]
			var local: Transform3D = piece[1]
			var arrays := mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices := PackedInt32Array()
			if arrays[Mesh.ARRAY_INDEX] != null:
				indices = arrays[Mesh.ARRAY_INDEX]
			if indices.is_empty():
				indices.resize(vertices.size())
				for i in vertices.size():
					indices[i] = i
			_add_rigid(into, bone, at * local, vertices, arrays[Mesh.ARRAY_NORMAL], indices,
				PackedColorArray([_solid(piece[2], piece[5] if piece.size() > 5 else 1.0)]), piece[3], Vector2(piece[4], 0.4))


## The shield faces forward and stays upright in the idle pose. Mesh and palette come from the KayKit Knight.
func _add_buckler(into: Surface, bone: int, size: float) -> void:
	_pose_idle()
	var posed := _skeleton.get_bone_global_pose(bone)
	var donor := (load(KNIGHT) as PackedScene).instantiate()
	var source := donor.find_child("Round_Shield", true, false) as MeshInstance3D
	var mesh := source.mesh
	var image := (source.get_active_material(0) as BaseMaterial3D).albedo_texture.get_image()
	if image.is_compressed():
		image.decompress()
	var box := mesh.get_aabb()
	var fit := Basis.from_scale(Vector3(0.55, 0.55, 0.12) * size / box.size)
	var turn := Basis(Vector3.UP, 0.18)
	var shield := Transform3D(turn * fit, posed.origin + Vector3(0.04, 0.0, 0.12) - turn * fit * box.get_center())
	# The shield was placed against the posed hand: express it in the hand's space so it follows the clips.
	var at := posed.affine_inverse() * shield
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var colors := PackedColorArray()
		for uv in uvs:
			var pixel := image.get_pixel(clampi(int(uv.x * image.get_width()), 0, image.get_width() - 1),
				clampi(int(uv.y * image.get_height()), 0, image.get_height() - 1))
			colors.append(_solid(pixel * Color(0.74, 0.62, 0.52)))
		_add_rigid(into, bone, at, arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_INDEX],
			colors, 0.06, Vector2(0.25, 0.55))
	_reset_pose()
	donor.free()


## Pieces of a weapon whose long axis is +Y with the grip at the origin: [mesh, transform, colour, self light, metallic, rim (optional)].
func _weapon(kind: String) -> Array:
	var pieces: Array = []
	match kind:
		"sword":
			# Thicker than the pack blade, so it reads from the gameplay camera.
			_obj(pieces, "Claymore", Transform3D(Basis.from_scale(Vector3(0.17 * 1.7, 0.17, 0.17 * 2.4)), Vector3.ZERO))
		"dagger":
			_obj(pieces, "Dagger", Transform3D(Basis.from_scale(Vector3(0.2 * 1.25, 0.2, 0.2 * 1.8)), Vector3.ZERO))
		"staff":
			var wood := Color(0.30, 0.19, 0.12)
			pieces.append([_cylinder(0.035, 0.045, 1.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.35, 0)), wood, 0.0, 0.0])
			for side in [-1.0, 1.0]:
				pieces.append([_cylinder(0.008, 0.03, 0.34), Transform3D(Basis(Vector3.BACK, -side * 0.35), Vector3(side * 0.09, 1.32, 0)), BRONZE, 0.1, 0.6])
			var orb := SphereMesh.new()
			orb.radius = 0.1
			orb.height = 0.2
			orb.radial_segments = 16
			orb.rings = 8
			pieces.append([orb, Transform3D(Basis.IDENTITY, Vector3(0, 1.36, 0)), Color(0.75, 0.5, 1.0), 2.5, 0.0])
		"hammer":
			return _hammer()
	return pieces


func _obj(pieces: Array, file: String, at: Transform3D) -> void:
	var mesh := load(WEAPONS + file + ".obj") as ArrayMesh
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var lowest := INF
		for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			lowest = minf(lowest, v.y)
		# Surfaces that start above the guard are the blade: the pack paints the claymore's red, which vanishes in play.
		var color := (mesh.surface_get_material(s) as BaseMaterial3D).albedo_color
		var blade := lowest > (1.5 if file == "Claymore" else 0.25)
		var shade := STEEL if color.get_luminance() > 0.15 else STEEL_SHADE
		var single := ArrayMesh.new()
		single.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		pieces.append([single, at, shade if blade else color.lightened(0.2), 0.02 if blade else 0.05, 0.3, 0.3 if blade else 1.0])


func _cylinder(top: float, bottom: float, height: float, sides := 8) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return mesh


## Flat-shaded copy, so eight sides read as forged bevels.
func _faceted(source: PrimitiveMesh) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.create_from(source, 0)
	tool.deindex()
	tool.generate_normals()
	return tool.commit()


## A forged war hammer: banded octagonal eye block, flared striking face with studs on one side, curved peen on the
## other, top spike, wrapped grip and pommel. The head runs along X.
func _hammer() -> Array:
	var iron := Color(0.37, 0.38, 0.43)
	var dark := Color(0.17, 0.16, 0.18)
	var bright := Color(0.62, 0.62, 0.65)
	var wood := Color(0.34, 0.22, 0.13)
	var wrap := Color(0.20, 0.07, 0.05)
	var brass := Color(0.78, 0.52, 0.22)
	var along_x := Basis(Vector3.BACK, -PI * 0.5) # +Y -> +X
	var head_y := 0.92
	var pieces: Array = []
	var add := func(mesh: PrimitiveMesh, basis: Basis, at: Vector3, color: Color, lit: float, metallic: float) -> void:
		pieces.append([_faceted(mesh), Transform3D(basis, at), color, lit, metallic])
	add.call(_cylinder(0.033, 0.04, 1.14), Basis.IDENTITY, Vector3(0, 0.36, 0), wood, 0.0, 0.0)
	for i in 5:
		add.call(_cylinder(0.047, 0.047, 0.035), Basis.IDENTITY, Vector3(0, -0.11 + i * 0.062, 0), wrap, 0.0, 0.0)
	add.call(_cylinder(0.065, 0.035, 0.09), Basis.IDENTITY, Vector3(0, -0.23, 0), brass, 0.1, 0.6)
	add.call(_cylinder(0.05, 0.05, 0.07), Basis.IDENTITY, Vector3(0, head_y - 0.19, 0), brass, 0.1, 0.6)
	# Eye block and its two bands.
	add.call(_cylinder(0.14, 0.14, 0.24), along_x, Vector3(0, head_y, 0), dark, 0.0, 0.4)
	for side in [-1.0, 1.0]:
		add.call(_cylinder(0.158, 0.158, 0.036), along_x, Vector3(side * 0.095, head_y, 0), brass, 0.12, 0.6)
	# Striking face: neck, flare, bevelled plate, studs.
	add.call(_cylinder(0.105, 0.105, 0.07), along_x, Vector3(0.155, head_y, 0), iron, 0.04, 0.45)
	add.call(_cylinder(0.178, 0.115, 0.10), along_x, Vector3(0.238, head_y, 0), iron, 0.04, 0.45)
	add.call(_cylinder(0.14, 0.178, 0.038), along_x, Vector3(0.307, head_y, 0), bright, 0.12, 0.5)
	for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1), Vector2.ZERO]:
		add.call(_cylinder(0.016, 0.034, 0.03, 4), along_x, Vector3(0.34, head_y + corner.x * 0.062, corner.y * 0.062), bright, 0.15, 0.5)
	# Peen: a tapered beak that hooks down.
	add.call(_cylinder(0.075, 0.115, 0.12), Basis(Vector3.BACK, PI * 0.5), Vector3(-0.18, head_y, 0), iron, 0.04, 0.45)
	add.call(_cylinder(0.04, 0.075, 0.12), Basis(Vector3.BACK, PI * 0.5 + 0.25), Vector3(-0.29, head_y - 0.015, 0), iron, 0.04, 0.45)
	add.call(_cylinder(0.018, 0.04, 0.1), Basis(Vector3.BACK, PI * 0.5 + 0.6), Vector3(-0.39, head_y - 0.06, 0), bright, 0.15, 0.5)
	# Top spike.
	add.call(_cylinder(0.0, 0.05, 0.17, 4), Basis.IDENTITY, Vector3(0, head_y + 0.21, 0), bright, 0.12, 0.5)
	return pieces


## The same hammer as a plain mesh for hammer.tscn (tools and anything that shows the weapon alone).
func _save_war_hammer() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: Array in _hammer():
		var arrays := (piece[0] as Mesh).surface_get_arrays(0)
		var at: Transform3D = piece[1]
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		var count: int = (indices as PackedInt32Array).size() if indices != null else vertices.size()
		for i in count:
			var v: int = (indices as PackedInt32Array)[i] if indices != null else i
			tool.set_color(piece[2])
			tool.set_normal(at.basis * normals[v])
			tool.add_vertex(at * vertices[v])
	tool.index()
	var mesh := tool.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.metallic = 0.4
	material.roughness = 0.45
	mesh.surface_set_material(0, material)
	ResourceSaver.save(mesh, OUT + "war_hammer.res", ResourceSaver.FLAG_COMPRESS)


## Varkhan's horns stay separate nodes on the head bone.
func _add_crown() -> void:
	var head := BoneAttachment3D.new()
	head.name = "Crown"
	head.bone_name = "Head"
	_skeleton.add_child(head)
	var bone := _skeleton.find_bone("Head")
	var rest := _skeleton.get_bone_global_rest(bone).affine_inverse()
	var at := _skeleton.get_bone_global_rest(bone).origin
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.70, 0.46, 0.20)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var direction := Vector3(side * 0.85, 0.75, -0.1).normalized()
		var from := at + Vector3(side * 0.1, 0.19, 0.0)
		var mesh := _cylinder(0.0, 0.05, 0.27, 7)
		mesh.material = material
		var horn := MeshInstance3D.new()
		horn.name = "CrownTine%d" % i
		horn.mesh = mesh
		horn.transform = rest * Transform3D(Basis(Quaternion(Vector3.UP, direction)), from + direction * 0.11)
		head.add_child(horn)


# --- Clips -------------------------------------------------------------------

## UAL1 clips copied onto the outfit skeleton. Only root and pelvis keep position tracks, so the outfit's own
## proportions survive; every other bone takes rotation only.
func _library(skeleton: Skeleton3D) -> AnimationLibrary:
	var donor := CLIPS.instantiate()
	var source := donor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var donor_skeleton := donor.find_child("Skeleton3D", true, false) as Skeleton3D
	var pelvis_ratio := skeleton.get_bone_global_rest(skeleton.find_bone("pelvis")).origin.length() \
		/ donor_skeleton.get_bone_global_rest(donor_skeleton.find_bone("pelvis")).origin.length()
	var clean := func(clip: String) -> Animation:
		var animation := source.get_animation(clip).duplicate(true) as Animation
		for track in range(animation.get_track_count() - 1, -1, -1):
			var bone := String(animation.track_get_path(track).get_concatenated_subnames())
			var type := animation.track_get_type(track)
			if skeleton.find_bone(bone) < 0 or type == Animation.TYPE_SCALE_3D \
					or (type == Animation.TYPE_POSITION_3D and bone != "root" and bone != "pelvis"):
				animation.remove_track(track)
				continue
			animation.track_set_path(track, NodePath("Armature/Skeleton3D:" + bone))
			if type == Animation.TYPE_POSITION_3D and bone == "pelvis":
				for key in animation.track_get_key_count(track):
					animation.track_set_key_value(track, key, (animation.track_get_key_value(track, key) as Vector3) * pelvis_ratio)
		return animation
	var out := {}
	out["Idle"] = clean.call("Idle")
	out["Walk"] = clean.call("Walk")
	var walk: Animation = out["Walk"]
	out["Walk_Back"] = _resample(walk, walk.length, func(t: float) -> float: return walk.length - t)
	out["Strafe_L"] = _turned(skeleton, walk, deg_to_rad(75.0))
	out["Strafe_R"] = _turned(skeleton, walk, deg_to_rad(-75.0))
	out["Jog_Fwd"] = clean.call("Jog_Fwd")
	out["Hit_Chest"] = clean.call("Hit_Chest")
	out["Jump"] = clean.call("Jump")
	var reel: Animation = clean.call("Hit_Head")
	# A broken enemy sways in and out of the head-hit pose until the stagger ends.
	out["Stagger"] = _resample(reel, 1.6, func(t: float) -> float: return reel.length * (0.3 + 0.5 * (0.5 - 0.5 * cos(t / 1.6 * TAU))))
	var death: Animation = clean.call("Death01")
	# The logic removes a dead enemy after 0.8 s, so the fall is compressed to land inside that.
	out["Death"] = _resample(death, 0.8, func(t: float) -> float: return t / 0.8 * 1.45)
	out["GetUp"] = _resample(death, 1.2, func(t: float) -> float: return 1.35 * (1.0 - t / 1.2))
	out["Sword_Attack"] = clean.call("Sword_Attack")
	out[SuperheroAnimator.RETURN_CUT[0]] = SuperheroAnimator._sample_sword_arc(out["Sword_Attack"], SuperheroAnimator.RETURN_ARC)
	out[SuperheroAnimator.FINISHING_CUT[0]] = SuperheroAnimator._sample_sword_arc(out["Sword_Attack"], SuperheroAnimator.FINISHING_ARC)
	out["Punch_Cross"] = clean.call("Punch_Cross")
	out["Punch_Jab"] = clean.call("Punch_Jab")
	out["Spin_Slash"] = _spin(skeleton, out["Sword_Attack"])
	out["Cast"] = _chain(clean.call("Spell_Simple_Enter"), clean.call("Spell_Simple_Shoot"))
	var idle: Animation = out["Idle"]
	out["Kneel"] = _kneel(skeleton, idle, clean.call("Fixing_Kneeling"), 1.65, 2.0)
	var library := AnimationLibrary.new()
	for clip: String in out:
		var animation: Animation = out[clip]
		animation.loop_mode = Animation.LOOP_LINEAR if clip in ["Idle", "Walk", "Walk_Back", "Strafe_L", "Strafe_R", "Jog_Fwd", "Jump", "Stagger"] else Animation.LOOP_NONE
		library.add_animation(clip, animation)
	donor.free()
	return library


## A new clip of `length` seconds whose pose at t is `source` at time_of(t).
func _resample(source: Animation, length: float, time_of: Callable) -> Animation:
	var clip := Animation.new()
	clip.length = length
	var frames := ceili(length * FPS)
	for track in source.get_track_count():
		var type := source.track_get_type(track)
		var new_track := clip.add_track(type)
		clip.track_set_path(new_track, source.track_get_path(track))
		for frame in frames + 1:
			var t := length * frame / frames
			var from := clampf(time_of.call(t), 0.0, source.length)
			if type == Animation.TYPE_POSITION_3D:
				clip.position_track_insert_key(new_track, t, source.position_track_interpolate(track, from))
			else:
				clip.rotation_track_insert_key(new_track, t, source.rotation_track_interpolate(track, from))
	return clip


func _track(clip: Animation, bone: String, type: Animation.TrackType) -> int:
	return clip.find_track(NodePath("Armature/Skeleton3D:" + bone), type)


## Yaws the whole body by yaw_of(t) about the up axis through the origin (the root bone carries it).
func _yaw_root(skeleton: Skeleton3D, clip: Animation, yaw_of: Callable) -> void:
	var rest := skeleton.get_bone_rest(skeleton.find_bone("root"))
	var rotation := _track(clip, "root", Animation.TYPE_ROTATION_3D)
	var position := _track(clip, "root", Animation.TYPE_POSITION_3D)
	if rotation < 0:
		rotation = clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(rotation, NodePath("Armature/Skeleton3D:root"))
		for frame in ceili(clip.length * FPS) + 1:
			clip.rotation_track_insert_key(rotation, minf(frame / FPS, clip.length), rest.basis.get_rotation_quaternion())
	for key in clip.track_get_key_count(rotation):
		var turn := Quaternion(Vector3.UP, yaw_of.call(clip.track_get_key_time(rotation, key)))
		clip.track_set_key_value(rotation, key, turn * (clip.track_get_key_value(rotation, key) as Quaternion))
	if position >= 0:
		for key in clip.track_get_key_count(position):
			var turn := Quaternion(Vector3.UP, yaw_of.call(clip.track_get_key_time(position, key)))
			clip.track_set_key_value(position, key, turn * (clip.track_get_key_value(position, key) as Vector3))


## Side step: the walk turned toward the travel side, with the chest turned back to face forward.
func _turned(skeleton: Skeleton3D, walk: Animation, yaw: float) -> Animation:
	var clip := _resample(walk, walk.length, func(t: float) -> float: return t)
	var spine := _track(clip, "spine_02", Animation.TYPE_ROTATION_3D)
	var chain := ["root", "pelvis", "spine_01"]
	for key in clip.track_get_key_count(spine):
		var t := clip.track_get_key_time(spine, key)
		var parent := Quaternion.IDENTITY
		for bone: String in chain:
			var track := _track(walk, bone, Animation.TYPE_ROTATION_3D)
			parent *= walk.rotation_track_interpolate(track, t) if track >= 0 else skeleton.get_bone_rest(skeleton.find_bone(bone)).basis.get_rotation_quaternion()
		var back := parent.inverse() * Quaternion(Vector3.UP, -yaw) * parent
		clip.track_set_key_value(spine, key, back * (clip.track_get_key_value(spine, key) as Quaternion))
	_yaw_root(skeleton, clip, func(_t: float) -> float: return yaw)
	return clip


## The sword swing with a full turn of the body that comes back to the front just after the strike frame.
func _spin(skeleton: Skeleton3D, sword: Animation) -> Animation:
	var clip := _resample(sword, sword.length, func(t: float) -> float: return t)
	_yaw_root(skeleton, clip, func(t: float) -> float:
		return TAU * smoothstep(0.05, SWORD_STRIKE + 0.05, t / clip.length))
	return clip


func _chain(first: Animation, second: Animation) -> Animation:
	var clip := Animation.new()
	clip.length = first.length + second.length
	for track in first.get_track_count():
		var type := first.track_get_type(track)
		var new_track := clip.add_track(type)
		clip.track_set_path(new_track, first.track_get_path(track))
		var other := second.find_track(first.track_get_path(track), type)
		for frame in ceili(clip.length * FPS) + 1:
			var t := minf(frame / FPS, clip.length)
			var source := first if t <= first.length or other < 0 else second
			var index := track if source == first else other
			var at := minf(t, first.length) if source == first else t - first.length
			if type == Animation.TYPE_POSITION_3D:
				clip.position_track_insert_key(new_track, t, source.position_track_interpolate(index, at))
			else:
				clip.rotation_track_insert_key(new_track, t, source.rotation_track_interpolate(index, at))
	return clip


## Eases from Idle onto one knee. The legs take the source pose; the back, head and arms mostly stay upright, so
## the face and crown remain visible while he yields.
func _kneel(skeleton: Skeleton3D, idle: Animation, source: Animation, length: float, source_time: float) -> Animation:
	var tracks: Array[int] = []
	for track in idle.get_track_count():
		var type := idle.track_get_type(track)
		var other := source.find_track(idle.track_get_path(track), type)
		if other < 0:
			continue
		tracks.append(track)
		var bone := String(idle.track_get_path(track).get_concatenated_subnames())
		var share := 1.0 if bone.begins_with("thigh") or bone.begins_with("calf") or bone.begins_with("foot") or bone.begins_with("ball") or bone in ["root", "pelvis"] else 0.2
		var index := skeleton.find_bone(bone)
		if type == Animation.TYPE_POSITION_3D:
			skeleton.set_bone_pose_position(index, idle.position_track_interpolate(track, 0.0).lerp(source.position_track_interpolate(other, source_time), share))
		else:
			skeleton.set_bone_pose_rotation(index, idle.rotation_track_interpolate(track, 0.0).slerp(source.rotation_track_interpolate(other, source_time), share * (0.5 if bone == "pelvis" else 1.0)))
	# The source kneels for a smaller body on a higher floor: lift the hips so the rear knee rests on the ground,
	# then lower the front leg until its sole meets it too.
	var pelvis := skeleton.find_bone("pelvis")
	var up := skeleton.get_bone_global_pose(skeleton.get_bone_parent(pelvis)).basis.inverse() * Vector3(0, 0.065, 0)
	skeleton.set_bone_pose_position(pelvis, skeleton.get_bone_pose_position(pelvis) + up)
	for fix: Array in [["thigh_l", 22.0], ["calf_l", -20.0], ["calf_r", 8.0]]:
		var index := skeleton.find_bone(fix[0])
		var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(index)).basis.get_rotation_quaternion()
		var turn := Quaternion(Vector3.RIGHT, deg_to_rad(fix[1]))
		skeleton.set_bone_pose_rotation(index, parent.inverse() * turn * parent * skeleton.get_bone_pose_rotation(index))
	var clip := Animation.new()
	clip.length = length
	for track in tracks:
		var type := idle.track_get_type(track)
		var index := skeleton.find_bone(String(idle.track_get_path(track).get_concatenated_subnames()))
		var new_track := clip.add_track(type)
		clip.track_set_path(new_track, idle.track_get_path(track))
		for frame in ceili(length * FPS) + 1:
			var t := minf(frame / FPS, length)
			var w := smoothstep(0.0, 1.0, t / length)
			if type == Animation.TYPE_POSITION_3D:
				clip.position_track_insert_key(new_track, t, idle.position_track_interpolate(track, 0.0).lerp(skeleton.get_bone_pose_position(index), w))
			else:
				clip.rotation_track_insert_key(new_track, t, idle.rotation_track_interpolate(track, 0.0).slerp(skeleton.get_bone_pose_rotation(index), w))
	for i in skeleton.get_bone_count():
		skeleton.reset_bone_pose(i)
	return clip

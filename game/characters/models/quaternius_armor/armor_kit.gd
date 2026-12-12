class_name AshArmorKit
extends RefCounted
## Original procedural armor kit for the Quaternius Superhero skeleton (65-bone UE-style rig).
## Pieces are smooth-shaded ArrayMeshes built at load (rounded lathes, ellipsoids, cloth strips, straps), warped
## onto the skeleton's measured proportions (see _Fit), cached per group, side and fit in bone-local space, and
## parented through BoneAttachment3D nodes. Pieces on the same bone, fit region and sway mode share one attachment
## and one mesh with a surface per material kind (plate, cloth, leather, accent), so the node count stays low.
## Cloth pieces sway through AshArmorCloth (presentation only). The body gets a vertex mask (baked from bone
## weights) so covered areas fade to under-armor cloth; only the head and hands stay skin.
##   var kit := AshArmorKit.apply(skeleton, &"heavy_plate")
## Calling apply again replaces the previous kit and restores the body first.

const KIT_NAME := "AshArmorKit"
const META_BODY := "_ash_armor_body"
const SHADER := preload("res://game/characters/models/quaternius_armor/armor_kit.gdshader")
const BODY_SHADER := preload("res://game/characters/models/quaternius_armor/armor_body.gdshader")
const FRONT := Vector3(0.0, 0.0, 1.0)
## Material kinds; the index is also the shader's `kind` uniform and the palette key order in KINDS.
const METAL := 0
const CLOTH := 1
const LEATHER := 2
const ACCENT := 3
const HAIR := 4
## Cloth-spring gain of the ponytail and braid (hem displacement per spring offset): a visible lag and swing, kept small
## enough that the hair never leaves the back. Lower HANG pulls the hair back to its rest hang less, so it trails more.
const HAIR_GAIN := 1.7
const KINDS := ["metal", "cloth", "leather", "accent", "hair"]
## Hair palette used when a variant or skin palette has no "hair" entry: base = strand colour, trim = sheen, wear = hair tie.
const HAIR_DEFAULT := {"base": Color(0.07, 0.055, 0.06), "trim": Color(0.3, 0.24, 0.22), "wear": Color(0.45, 0.3, 0.16), "metallic": 0.0, "rough": 0.6, "grime": 0.2, "wear_amount": 0.3}

## piece id -> [bone (or bone prefix when sided), sided, material kind, fit region, cloth sway, (sway gain)]
const SWAY_NONE := 0
const SWAY_BACK := 1 # hangs behind the body: never swings forward into the legs
const SWAY_FRONT := 2 # hangs in front: never swings back into the legs
const SWAY_FREE := 3
const PIECES := {
	&"helm": ["Head", false, METAL, &"head", SWAY_NONE],
	&"helm_trim": ["Head", false, ACCENT, &"head", SWAY_NONE],
	&"helm_plume": ["Head", false, CLOTH, &"head", SWAY_BACK],
	&"hood": ["Head", false, CLOTH, &"head", SWAY_NONE],
	&"hood_ragged": ["Head", false, CLOTH, &"head", SWAY_NONE],
	&"hood_tail": ["Head", false, CLOTH, &"head", SWAY_BACK],
	&"hair_cap": ["Head", false, HAIR, &"head", SWAY_NONE], # scalp, fringe and face-framing locks: fills the bare skull under a hood
	&"hair_ponytail": ["Head", false, HAIR, &"head", SWAY_BACK, HAIR_GAIN], # own gain: keeps it out of the hood tail's attachment group
	&"hair_braid": ["Head", false, HAIR, &"head", SWAY_BACK, HAIR_GAIN - 0.1],
	&"cowl": ["neck_01", false, CLOTH, &"head", SWAY_NONE],
	&"scarf": ["neck_01", false, CLOTH, &"head", SWAY_NONE],
	&"gorget": ["neck_01", false, METAL, &"head", SWAY_NONE],
	&"gorget_trim": ["neck_01", false, ACCENT, &"head", SWAY_NONE],
	&"pauldron_heavy": ["upperarm", true, METAL, &"arm", SWAY_NONE],
	&"pauldron_mid": ["upperarm", true, METAL, &"arm", SWAY_NONE],
	&"pauldron_trim": ["upperarm", true, ACCENT, &"arm", SWAY_NONE],
	&"pauldron_light": ["upperarm", true, LEATHER, &"arm", SWAY_NONE],
	&"cuirass_heavy": ["spine_03", false, METAL, &"torso", SWAY_NONE],
	&"cuirass_trim": ["spine_03", false, ACCENT, &"torso", SWAY_NONE],
	&"cuirass_light": ["spine_03", false, LEATHER, &"torso", SWAY_NONE],
	&"bandolier": ["spine_03", false, LEATHER, &"torso", SWAY_NONE],
	&"harness": ["spine_03", false, LEATHER, &"torso", SWAY_NONE],
	&"sash": ["spine_03", false, CLOTH, &"torso", SWAY_NONE],
	&"mantle": ["spine_03", false, CLOTH, &"torso", SWAY_FREE, 0.5],
	&"scarf_tail_back": ["spine_03", false, CLOTH, &"torso", SWAY_BACK, 1.15], # own gain: a gain is also what keeps this out of the cape's attachment group
	&"scarf_tail_front": ["spine_03", false, CLOTH, &"torso", SWAY_FRONT, 1.15],
	&"fauld": ["pelvis", false, METAL, &"torso", SWAY_NONE],
	&"skirt_plate": ["pelvis", false, METAL, &"torso", SWAY_NONE],
	&"belt": ["pelvis", false, LEATHER, &"torso", SWAY_NONE],
	&"belt_light": ["pelvis", false, LEATHER, &"torso", SWAY_NONE],
	&"pouches": ["pelvis", false, LEATHER, &"torso", SWAY_NONE],
	&"buckle": ["pelvis", false, ACCENT, &"torso", SWAY_NONE],
	&"vambrace": ["lowerarm", true, METAL, &"arm", SWAY_NONE],
	&"bracer": ["lowerarm", true, LEATHER, &"arm", SWAY_NONE],
	&"wrap_arm": ["lowerarm", true, CLOTH, &"arm", SWAY_NONE],
	&"cuisse": ["thigh", true, METAL, &"leg", SWAY_NONE],
	&"greave": ["calf", true, METAL, &"leg", SWAY_NONE],
	&"wrap_leg": ["calf", true, CLOTH, &"leg", SWAY_NONE],
	&"boot": ["foot", true, METAL, &"leg", SWAY_NONE],
	&"boot_leather": ["foot", true, LEATHER, &"leg", SWAY_NONE],
	&"boot_cloth": ["foot", true, CLOTH, &"leg", SWAY_NONE],
	&"cape_upper": ["spine_03", false, CLOTH, &"torso", SWAY_BACK],
	&"cape_lower": ["pelvis", false, CLOTH, &"torso", SWAY_BACK],
	&"cape_upper_ragged": ["spine_03", false, CLOTH, &"torso", SWAY_BACK],
	&"cape_lower_ragged": ["pelvis", false, CLOTH, &"torso", SWAY_BACK, 1.1], # own gain: keeps it apart from loin_back
	&"tabard_front": ["pelvis", false, CLOTH, &"torso", SWAY_FRONT],
	&"tabard_back": ["pelvis", false, CLOTH, &"torso", SWAY_BACK],
	&"sash_tail": ["pelvis", false, CLOTH, &"torso", SWAY_FRONT],
	&"loin_back": ["pelvis", false, CLOTH, &"torso", SWAY_BACK],
	&"loin_front": ["pelvis", false, CLOTH, &"torso", SWAY_FRONT],
}

## Pelvis-hung cloth that must keep clear of the legs (AshArmorCloth): piece -> [plane depth in rest space (+ front,
## - back), top y, bottom y, sway power]. Keep in sync with the cape() / sway() calls in _build_piece. The planes sit
## about 1 cm in front of / behind the standing thigh, so at rest nothing is pushed and the hem hangs close to the legs.
const LEG_CLEARANCE := {
	&"tabard_front": [0.145, 1.03, 0.4, 1.3],
	&"tabard_back": [-0.26, 1.0, 0.42, 1.3],
	&"cape_lower": [CAPE_Z_HEM, 1.1, 0.6, 1.4],
	&"cape_lower_ragged": [-0.235, 1.1, 0.48, 1.4],
	&"loin_front": [0.145, 1.0, 0.58, 1.3],
	&"loin_back": [-0.23, 1.0, 0.56, 1.3],
}

## Depth (z, negative = behind the spine) of the plain cape at its shoulders, at the upper/lower seam and at the hem. Far enough
## back that the heavy cuirass back and the fauld never poke through the cloth (the Warden showed holes at the seam).
const CAPE_Z_TOP := -0.225
const CAPE_Z_SEAM := -0.28
const CAPE_Z_HEM := -0.295

## How strongly gravity pulls a piece's hem back to its rest hang when its bone tilts (0 = rigid with the bone,
## 1 = always hangs straight); default 0.7. Capes and scarf tails hang freely, plumes and the mantle keep more shape.
const HANG := {
	&"helm_plume": 0.5,
	&"hood_tail": 0.8,
	&"hair_ponytail": 0.55,
	&"hair_braid": 0.6,
	&"mantle": 0.4,
	&"scarf_tail_back": 0.85,
	&"scarf_tail_front": 0.85,
	&"cape_upper": 0.8,
	&"cape_lower": 0.85,
	&"cape_upper_ragged": 0.8,
	&"cape_lower_ragged": 0.85,
	&"tabard_front": 0.6,
	&"tabard_back": 0.7,
	&"sash_tail": 0.8,
}

## Lower piece -> upper piece whose hem it continues. The lower top edge follows the upper hem (AshArmorCloth.link_seam).
const SEAMS := {&"cape_lower": &"cape_upper", &"cape_lower_ragged": &"cape_upper_ragged"}

## Variant data: piece list, palette per material kind, and body cover (bone -> strength).
## Value hierarchy: plate is the lightest, leather mid, cloth darkest; accent is the small bright detail.
const VARIANTS := {
	&"heavy_plate": {
		"pieces": [&"helm", &"helm_trim", &"helm_plume", &"gorget", &"gorget_trim", &"pauldron_heavy", &"pauldron_trim", &"cuirass_heavy", &"cuirass_trim", &"belt", &"buckle", &"fauld", &"skirt_plate", &"tabard_front", &"tabard_back", &"vambrace", &"cuisse", &"greave", &"boot"],
		"metal": {"base": Color(0.27, 0.26, 0.27), "trim": Color(0.5, 0.36, 0.17), "wear": Color(0.62, 0.6, 0.57), "metallic": 0.45, "rough": 0.58, "grime": 0.55, "wear_amount": 0.7},
		"cloth": {"base": Color(0.25, 0.07, 0.06), "trim": Color(0.6, 0.3, 0.1), "wear": Color(0.4, 0.3, 0.26), "metallic": 0.0, "rough": 1.0, "grime": 0.65, "wear_amount": 0.3},
		"leather": {"base": Color(0.22, 0.14, 0.095), "trim": Color(0.32, 0.21, 0.12), "wear": Color(0.6, 0.5, 0.36), "metallic": 0.0, "rough": 0.85, "grime": 0.5, "wear_amount": 0.3},
		"accent": {"base": Color(0.62, 0.46, 0.2), "trim": Color(0.8, 0.5, 0.2), "wear": Color(0.9, 0.75, 0.45), "metallic": 0.75, "rough": 0.35, "grime": 0.3, "wear_amount": 0.4},
		"rim": Color(1.0, 0.5, 0.2),
		"cover": {"spine_01": 1.0, "spine_02": 1.0, "spine_03": 1.0, "pelvis": 0.9, "neck_01": 1.0, "clavicle_l": 1.0, "clavicle_r": 1.0, "upperarm_l": 1.0, "upperarm_r": 1.0, "lowerarm_l": 1.0, "lowerarm_r": 1.0, "thigh_l": 1.0, "thigh_r": 1.0, "calf_l": 1.0, "calf_r": 1.0, "foot_l": 1.0, "foot_r": 1.0, "ball_l": 1.0, "ball_r": 1.0, "Head": 0.0},
	},
	&"light_hood": {
		"pieces": [&"hood", &"hood_tail", &"hair_cap", &"hair_ponytail", &"cowl", &"pauldron_light", &"cuirass_light", &"bandolier", &"belt_light", &"pouches", &"buckle", &"wrap_arm", &"bracer", &"wrap_leg", &"boot_leather", &"cape_upper", &"cape_lower"],
		"metal": {"base": Color(0.3, 0.29, 0.28), "trim": Color(0.35, 0.27, 0.16), "wear": Color(0.6, 0.56, 0.5), "metallic": 0.35, "rough": 0.7, "grime": 0.6, "wear_amount": 0.7},
		"cloth": {"base": Color(0.14, 0.15, 0.2), "trim": Color(0.26, 0.24, 0.2), "wear": Color(0.32, 0.32, 0.3), "metallic": 0.0, "rough": 1.0, "grime": 0.6, "wear_amount": 0.25},
		"leather": {"base": Color(0.2, 0.14, 0.11), "trim": Color(0.3, 0.2, 0.13), "wear": Color(0.58, 0.48, 0.36), "metallic": 0.0, "rough": 0.85, "grime": 0.55, "wear_amount": 0.35},
		"accent": {"base": Color(0.58, 0.46, 0.24), "trim": Color(0.75, 0.55, 0.28), "wear": Color(0.88, 0.76, 0.5), "metallic": 0.75, "rough": 0.35, "grime": 0.35, "wear_amount": 0.4},
		"hair": {"base": Color(0.14, 0.105, 0.2), "trim": Color(0.55, 0.46, 0.82), "wear": Color(0.78, 0.8, 0.92), "rough": 0.5},
		"rim": Color(1.0, 0.55, 0.25),
		"cover": {"spine_01": 1.0, "spine_02": 1.0, "spine_03": 1.0, "pelvis": 1.0, "neck_01": 0.9, "clavicle_l": 1.0, "clavicle_r": 1.0, "upperarm_l": 1.0, "upperarm_r": 1.0, "lowerarm_l": 1.0, "lowerarm_r": 1.0, "thigh_l": 1.0, "thigh_r": 1.0, "calf_l": 1.0, "calf_r": 1.0, "foot_l": 1.0, "foot_r": 1.0, "ball_l": 1.0, "ball_r": 1.0},
	},
	&"ragged_cloth": {
		"pieces": [&"hood_ragged", &"hair_cap", &"hair_braid", &"mantle", &"scarf", &"scarf_tail_back", &"scarf_tail_front", &"harness", &"belt_light", &"buckle", &"wrap_arm", &"bracer", &"wrap_leg", &"boot_leather", &"cape_upper_ragged", &"cape_lower_ragged", &"hood_tail", &"loin_back", &"loin_front"],
		"metal": {"base": Color(0.3, 0.29, 0.27), "trim": Color(0.3, 0.26, 0.2), "wear": Color(0.55, 0.5, 0.44), "metallic": 0.3, "rough": 0.8, "grime": 0.7, "wear_amount": 0.5},
		"cloth": {"base": Color(0.33, 0.29, 0.24), "trim": Color(0.4, 0.15, 0.09), "wear": Color(0.5, 0.45, 0.38), "metallic": 0.0, "rough": 1.0, "grime": 0.7, "wear_amount": 0.3},
		"leather": {"base": Color(0.27, 0.19, 0.12), "trim": Color(0.36, 0.24, 0.14), "wear": Color(0.6, 0.5, 0.36), "metallic": 0.0, "rough": 0.9, "grime": 0.65, "wear_amount": 0.35},
		"accent": {"base": Color(0.5, 0.36, 0.17), "trim": Color(0.7, 0.45, 0.2), "wear": Color(0.8, 0.65, 0.4), "metallic": 0.6, "rough": 0.45, "grime": 0.45, "wear_amount": 0.4},
		"hair": {"base": Color(0.17, 0.095, 0.06), "trim": Color(0.7, 0.4, 0.18), "wear": Color(0.8, 0.45, 0.15), "rough": 0.55},
		"rim": Color(1.0, 0.45, 0.15),
		"cover": {"spine_01": 1.0, "spine_02": 1.0, "spine_03": 1.0, "pelvis": 1.0, "neck_01": 0.9, "clavicle_l": 1.0, "clavicle_r": 1.0, "upperarm_l": 1.0, "upperarm_r": 1.0, "lowerarm_l": 1.0, "lowerarm_r": 1.0, "calf_l": 1.0, "calf_r": 1.0, "foot_l": 1.0, "foot_r": 1.0, "ball_l": 1.0, "ball_r": 1.0, "thigh_l": 1.0, "thigh_r": 1.0},
	},
}

## Approximate torso cross-section in authored space (x radius, z radius, centre z) by height, for straps and sashes.
const CHEST_Y := [1.0, 1.12, 1.16, 1.25, 1.386, 1.47, 1.5]
const CHEST_RX := [0.2, 0.16, 0.168, 0.158, 0.19, 0.178, 0.15]
const CHEST_RZ := [0.16, 0.122, 0.128, 0.12, 0.145, 0.132, 0.112]
const CHEST_CZ := [-0.035, -0.015, -0.015, -0.015, 0.001, -0.005, -0.005]

static var _mesh_cache: Dictionary = {}

static func variants() -> Array[StringName]:
	var result: Array[StringName] = []
	for key in VARIANTS.keys():
		result.append(key as StringName)
	return result

## `palette` (optional) recolours the variant: {"metal": {...}, "cloth": {...}, "leather": {...}, "accent": {...},
## "rim": Color}; each material dict holds any of the VARIANTS keys (base, trim, wear, metallic, rough, grime,
## wear_amount) and overrides only those. A palette may also carry "pieces" (replaces the variant's piece list) and
## "cover" (bone -> strength overrides) and "under" ({"top": Color, "bottom": Color} body under-armor tones), which is how two skins share one variant with a different kit.
static func apply(skeleton: Skeleton3D, variant: StringName = &"heavy_plate", palette: Dictionary = {}) -> Node3D:
	clear(skeleton)
	if not VARIANTS.has(variant):
		push_warning("AshArmorKit: unknown variant %s, using heavy_plate" % variant)
		variant = &"heavy_plate"
	var data: Dictionary = _with_palette(VARIANTS[variant], palette)
	var root := Node3D.new()
	root.name = KIT_NAME
	root.set_meta("variant", variant)
	skeleton.add_child(root)
	var fit := _Fit.new(skeleton)
	var cloth: AshArmorCloth = AshArmorCloth.new()
	cloth.name = "Cloth"
	root.add_child(cloth)
	var materials: Array[ShaderMaterial] = []
	for kind in KINDS.size():
		materials.append(_make_material(kind, _kind_palette(data, kind), data["rim"]))
	var piece_entries := {}
	for group in _groups(data["pieces"]):
		var sides: Array[float] = [1.0]
		if group["sided"]:
			sides.append(-1.0)
		for side in sides:
			var bone_name := String(group["bone"])
			if group["sided"]:
				bone_name += "_l" if side > 0.0 else "_r"
			var bone := skeleton.find_bone(bone_name)
			if bone < 0:
				continue
			var attachment := BoneAttachment3D.new()
			attachment.name = String(group["name"])
			if group["sided"]:
				attachment.name = "%s_%s" % [group["name"], "r" if side < 0.0 else "l"]
			attachment.bone_name = bone_name
			attachment.use_external_skeleton = true
			attachment.external_skeleton = NodePath("../..")
			root.add_child(attachment)
			var instance := MeshInstance3D.new()
			instance.name = "Mesh"
			var mesh := _group_mesh(fit, skeleton, group, side, bone)
			instance.mesh = mesh
			var kinds: Array = mesh.get_meta("kinds")
			for surface in kinds.size():
				instance.set_surface_override_material(surface, materials[kinds[surface]])
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			attachment.add_child(instance)
			if group["sway"] != SWAY_NONE:
				var entry := cloth.add_piece(skeleton, attachment, instance, group["sway"], group["gain"], _clearance(group), _hang(group))
				for piece in group["pieces"]:
					piece_entries[piece] = entry
	for lower in SEAMS:
		if piece_entries.has(lower) and piece_entries.has(SEAMS[lower]):
			cloth.link_seam(piece_entries[lower], piece_entries[SEAMS[lower]])
	_cover_body(skeleton, data["cover"], data["cloth"], data["leather"], data.get("under", {}), data["rim"])
	return root

## Measured proportions the kit fits to (ratios against the reference male body); for tests and tooling.
static func fit_info(skeleton: Skeleton3D) -> Dictionary:
	var fit := _Fit.new(skeleton)
	return {"valid": fit.valid, "reference": fit.signature == "ref", "shoulder": fit.shoulder, "hip": fit.hip, "body": fit.body, "foot_len": fit.foot_len}

static func _with_palette(base: Dictionary, palette: Dictionary) -> Dictionary:
	if palette.is_empty():
		return base
	var data := base.duplicate()
	for kind in KINDS:
		if palette.has(kind):
			var merged: Dictionary = (base.get(kind, HAIR_DEFAULT) as Dictionary).duplicate()
			merged.merge(palette[kind] as Dictionary, true)
			data[kind] = merged
	if palette.has("rim"):
		data["rim"] = palette["rim"]
	if palette.has("under"):
		data["under"] = palette["under"]
	if palette.has("pieces"):
		data["pieces"] = palette["pieces"]
	if palette.has("cover"):
		var cover: Dictionary = (base["cover"] as Dictionary).duplicate()
		cover.merge(palette["cover"] as Dictionary, true)
		data["cover"] = cover
	return data

## Material dict of a kind; variants without a "hair" entry use HAIR_DEFAULT (full keys, so _make_material never misses one).
static func _kind_palette(data: Dictionary, kind: int) -> Dictionary:
	var palette: Dictionary = data.get(KINDS[kind], HAIR_DEFAULT)
	if kind != HAIR:
		return palette
	var merged: Dictionary = HAIR_DEFAULT.duplicate()
	merged.merge(palette, true)
	return merged

## Leg-clearance data for a group made of one LEG_CLEARANCE piece (empty: no leg avoidance).
static func _clearance(group: Dictionary) -> Array:
	for piece in group["pieces"]:
		if LEG_CLEARANCE.has(piece):
			return LEG_CLEARANCE[piece]
	return []

## Gravity hang of a group (its first piece that has an entry in HANG).
static func _hang(group: Dictionary) -> float:
	for piece in group["pieces"]:
		if HANG.has(piece):
			return HANG[piece]
	return 0.7

## Splits a piece list into attachment groups: same bone, fit region, sway mode and sway gain share one mesh.
static func _groups(pieces: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var by_key := {}
	for piece in pieces:
		var info: Array = PIECES[piece]
		var gain: float = info[5] if info.size() > 5 else 1.0
		var key := "%s|%s|%s|%s" % [info[0], info[3], info[4], gain]
		if not by_key.has(key):
			var group := {"name": piece, "bone": info[0], "sided": info[1], "region": info[3], "sway": info[4], "gain": gain, "pieces": []}
			by_key[key] = group
			result.append(group)
		(by_key[key]["pieces"] as Array).append(piece)
	return result

## Removes the kit and restores the original body mesh and material.
static func clear(skeleton: Skeleton3D) -> void:
	var existing := skeleton.get_node_or_null(KIT_NAME)
	if existing != null:
		skeleton.remove_child(existing)
		existing.queue_free()
	if skeleton.has_meta(META_BODY):
		var saved: Dictionary = skeleton.get_meta(META_BODY)
		var body := saved["instance"] as MeshInstance3D
		if is_instance_valid(body):
			body.mesh = saved["mesh"]
			body.set_surface_override_material(0, null)
		skeleton.remove_meta(META_BODY)

static func _make_material(kind: int, palette: Dictionary, rim: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("kind", kind)
	material.set_shader_parameter("base_color", palette["base"])
	material.set_shader_parameter("trim_color", palette["trim"])
	material.set_shader_parameter("wear_color", palette["wear"])
	material.set_shader_parameter("rim_color", rim)
	material.set_shader_parameter("metallic_amount", palette["metallic"])
	material.set_shader_parameter("roughness_amount", palette["rough"])
	material.set_shader_parameter("grime_amount", palette["grime"])
	material.set_shader_parameter("wear_amount", palette["wear_amount"])
	return material

# --- Body cover mask ---------------------------------------------------------------------------

static func _cover_body(skeleton: Skeleton3D, cover: Dictionary, cloth: Dictionary, leather: Dictionary, under: Dictionary, rim: Color) -> void:
	var body: MeshInstance3D = null
	for child in skeleton.get_children():
		var candidate := child as MeshInstance3D
		if candidate != null and candidate.skin != null and candidate.mesh != null and candidate.mesh.get_surface_count() == 1 and candidate.mesh.get_aabb().size.x > 1.0:
			body = candidate
	if body == null:
		return
	var original := body.mesh as ArrayMesh
	var source_material := original.surface_get_material(0) as BaseMaterial3D
	if original == null or source_material == null:
		return
	var skin := body.skin
	var strength := PackedFloat32Array()
	strength.resize(skin.get_bind_count())
	for i in skin.get_bind_count():
		var bind_name := String(skin.get_bind_name(i))
		if bind_name.is_empty():
			bind_name = skeleton.get_bone_name(skin.get_bind_bone(i))
		strength[i] = float(cover.get(bind_name, 0.0))
	var arrays := original.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var count := vertices.size()
	var per_vertex := bones.size() / maxi(count, 1)
	var colors := PackedColorArray()
	colors.resize(count)
	var rest := PackedFloat32Array()
	rest.resize(count * 3)
	for v in count:
		var mask := 0.0
		for k in per_vertex:
			var bind := bones[v * per_vertex + k]
			if bind >= 0 and bind < strength.size():
				mask += weights[v * per_vertex + k] * strength[bind]
		colors[v] = Color(clampf(mask, 0.0, 1.0), 0.0, 0.0, 1.0)
		rest[v * 3] = vertices[v].x
		rest[v * 3 + 1] = vertices[v].y
		rest[v * 3 + 2] = vertices[v].z
	arrays[Mesh.ARRAY_COLOR] = colors
	# Bind-pose position as custom data: the body shader patterns the under-armor in this stable space.
	arrays[Mesh.ARRAY_CUSTOM0] = rest
	var covered := ArrayMesh.new()
	covered.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	covered.custom_aabb = original.get_aabb()
	var material := ShaderMaterial.new()
	material.shader = BODY_SHADER
	material.set_shader_parameter("albedo_texture", source_material.albedo_texture)
	material.set_shader_parameter("rim_color", rim)
	# Padded tunic under the plate and trousers: the palette's "under" {top, bottom}, else the cloth and leather colours
	# darkened (so the bodysuit never reads as bare skin).
	material.set_shader_parameter("under_color", under.get("top", (cloth["base"] as Color).darkened(0.4)))
	material.set_shader_parameter("under_alt", under.get("bottom", (leather["base"] as Color).darkened(0.32)))
	skeleton.set_meta(META_BODY, {"instance": body, "mesh": original})
	body.mesh = covered
	body.set_surface_override_material(0, material)

# --- Piece meshes ------------------------------------------------------------------------------

## One mesh per attachment group: a surface per material kind present (in KINDS order); the kind of each surface
## is stored in the mesh meta "kinds".
static func _group_mesh(fit: _Fit, skeleton: Skeleton3D, group: Dictionary, side: float, bone: int) -> ArrayMesh:
	var key := "%s|%s|%s|%s" % [group["pieces"], side, fit.signature, group["bone"]]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var merged := ArrayMesh.new()
	var kinds: Array[int] = []
	var inverse := skeleton.get_bone_global_rest(bone).affine_inverse()
	for kind in KINDS.size():
		var builder := _Builder.new()
		for piece in group["pieces"]:
			if (PIECES[piece] as Array)[2] == kind:
				builder.begin_piece()
				_build_piece(builder, piece)
		if builder.points.is_empty():
			continue
		var part := builder.to_mesh(inverse, side < 0.0, fit, group["region"])
		merged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part.surface_get_arrays(0))
		kinds.append(kind)
	merged.set_meta("kinds", kinds)
	_mesh_cache[key] = merged
	return merged

## Interpolated torso cross-section at height y: Vector3(x radius, z radius, centre z).
static func _chest(y: float) -> Vector3:
	var last := CHEST_Y.size() - 1
	if y <= CHEST_Y[0]:
		return Vector3(CHEST_RX[0], CHEST_RZ[0], CHEST_CZ[0])
	if y >= CHEST_Y[last]:
		return Vector3(CHEST_RX[last], CHEST_RZ[last], CHEST_CZ[last])
	for i in last:
		var y0: float = CHEST_Y[i]
		var y1: float = CHEST_Y[i + 1]
		if y <= y1:
			var t := (y - y0) / (y1 - y0)
			return Vector3(lerpf(CHEST_RX[i], CHEST_RX[i + 1], t), lerpf(CHEST_RZ[i], CHEST_RZ[i + 1], t), lerpf(CHEST_CZ[i], CHEST_CZ[i + 1], t))
	return Vector3(CHEST_RX[last], CHEST_RZ[last], CHEST_CZ[last])

## A strap wrapped around the torso, going from angle `deg0` at height `y0` to `deg1` at `y1` (0 = left side, 90 =
## front, 180 = right side, 270 = back), held `off` metres off the cuirass surface.
static func _chest_band(b: _Builder, deg0: float, deg1: float, y0: float, y1: float, half_w: float, thick: float, off: float, mirror := false, mark := 0.0, steps := 12) -> void:
	var path: Array[Vector3] = []
	var normals: Array[Vector3] = []
	for i in steps + 1:
		var t := float(i) / float(steps)
		var y := lerpf(y0, y1, t)
		var th := deg_to_rad(lerpf(deg0, deg1, t))
		if mirror:
			th = PI - th
		var c := _chest(y)
		var n := Vector3(cos(th) / c.x, 0.0, sin(th) / c.y).normalized()
		path.append(Vector3(c.x * cos(th), y, c.z + c.y * sin(th)) + n * off)
		normals.append(n)
	b.band(path, normals, half_w, thick, mark)

## Geometry is authored for the reference (male) skeleton rest space (T-pose, +Z front, left = +X) for the
## left side; `_Fit` then warps it onto the actual skeleton's proportions. Only rounded forms: no spikes.
static func _build_piece(b: _Builder, piece: StringName) -> void:
	match piece:
		&"helm":
			b.lathe(Vector3(0, 1.62, -0.01), Vector3(0, 1.87, -0.012), [Vector4(0.0, 0.1, 0.112, 1.0), Vector4(0.05, 0.114, 0.126, 0.5), Vector4(0.3, 0.114, 0.132, 0.0), Vector4(0.55, 0.11, 0.13, 0.0), Vector4(0.76, 0.094, 0.112, 0.0), Vector4(0.9, 0.062, 0.075, 0.0), Vector4(0.97, 0.026, 0.032, 0.3), Vector4(1.0, 0.004, 0.005, 0.6)], 14)
			b.ellipsoid(Vector3(0, 1.735, 0.085), Vector3(0.108, 0.026, 0.05), 14, 7, 0.4)
		&"helm_trim":
			# Brow band, nose ridge and a median crest.
			b.lathe(Vector3(0, 1.695, -0.01), Vector3(0, 1.713, -0.011), [Vector4(0.0, 0.118, 0.138, 0.6), Vector4(0.5, 0.121, 0.141, 0.2), Vector4(1.0, 0.118, 0.138, 0.6)], 16, false)
			b.ellipsoid(Vector3(0, 1.845, -0.012), Vector3(0.011, 0.042, 0.115), 8, 6, 0.5)
			b.ellipsoid(Vector3(0, 1.68, 0.118), Vector3(0.012, 0.05, 0.012), 6, 5, 0.4)
		&"helm_plume":
			b.sway(1.9, 1.58, 1.0)
			b.cape(1.9, 1.58, -0.02, -0.18, 0.04, 0.095, 6, 4, true, 0.09, 0.0, 0.11)
		&"hood":
			b.lathe(Vector3(0, 1.5, -0.01), Vector3(0, 1.88, -0.03), [Vector4(0.0, 0.14, 0.15, 0.6), Vector4(0.12, 0.122, 0.134, 0.0), Vector4(0.4, 0.126, 0.146, 0.0), Vector4(0.68, 0.122, 0.142, 0.0), Vector4(0.88, 0.09, 0.106, 0.0), Vector4(0.97, 0.04, 0.05, 0.0), Vector4(1.0, 0.006, 0.008, 0.0)], 14, true, 0.66, 2)
		&"hood_ragged":
			b.lathe(Vector3(0, 1.44, -0.01), Vector3(0, 1.89, -0.045), [Vector4(0.0, 0.2, 0.19, 0.7), Vector4(0.13, 0.15, 0.162, 0.0), Vector4(0.33, 0.126, 0.146, 0.0), Vector4(0.6, 0.132, 0.152, 0.0), Vector4(0.84, 0.098, 0.116, 0.0), Vector4(0.96, 0.05, 0.06, 0.0), Vector4(1.0, 0.006, 0.01, 0.0)], 14, true, 0.6, 2)
		&"hood_tail":
			b.sway(1.78, 1.42, 1.3)
			# A broad, cupped drape that hugs the nape and flares to a ragged pennant end (never a thin edge-on strip).
			b.cape(1.78, 1.38, -0.15, -0.205, 0.085, 0.135, 7, 8, true, 0.07, 0.0, 0.03, 1.0, 0, 0.05)
		&"hair_cap":
			# Scalp under the hood: a hairline that dips into a side-swept fringe, plus a lock framing each cheek.
			b.scalp(Vector3(0, 1.742, -0.012), Vector3(0.109, 0.121, 0.12))
			for side in [-1.0, 1.0]:
				b.tube(_path([Vector3(0.08 * side, 1.79, 0.04), Vector3(0.082 * side, 1.73, 0.05), Vector3(0.08 * side, 1.665, 0.058), Vector3(0.076 * side, 1.615, 0.06)]), _radii([0.013, 0.014, 0.012, 0.004]), 6)
		&"hair_ponytail":
			# A ponytail tied at the nape: flares from the tie, swings back over the hood tail and cape, tapers to a point.
			b.sway(1.7, 1.12, 1.2)
			# A soft S-curve rather than a straight rod, and a thinner main body that splits into two loose locks at the end.
			var pony := _path([Vector3(0, 1.72, -0.15), Vector3(0.004, 1.68, -0.205), Vector3(0.016, 1.58, -0.235), Vector3(0.006, 1.45, -0.248), Vector3(-0.014, 1.32, -0.25), Vector3(-0.012, 1.2, -0.245), Vector3(0.0, 1.1, -0.24)])
			b.tube(pony, _radii([0.016, 0.03, 0.04, 0.045, 0.04, 0.026, 0.008]), 10, [1])
			for side in [-1.0, 1.0]:
				var lock := _path([Vector3(0.006 * side, 1.5, -0.252), Vector3(0.02 * side, 1.4, -0.254), Vector3(0.034 * side, 1.3, -0.252), Vector3(0.036 * side, 1.2, -0.248), Vector3(0.028 * side, 1.12, -0.244)])
				b.tube(lock, _radii([0.014, 0.022, 0.022, 0.015, 0.005]), 7)
		&"hair_braid":
			# A single thick braid with a tied tip, lying off-centre over the cloak: the zig-zag path and swelling radius read as plaits.
			b.sway(1.7, 1.12, 1.2)
			var braid_path: Array[Vector3] = []
			var braid_radii: Array[Vector2] = []
			var braid_ties: Array[int] = [1]
			for i in 17:
				var t := float(i) / 16.0
				var y := lerpf(1.62, 1.17, t)
				var x := 0.03 + 0.006 * sin(t * PI * 7.0) * smoothstep(0.1, 0.35, t)
				# Starts inside the hood (hidden by it) and comes out from under the hem at about y 1.46, then hangs over the cloak.
				var z := lerpf(-0.12, -0.235, smoothstep(0.1, 0.45, t))
				braid_path.append(Vector3(x, y, z))
				var radius := 0.029 * (0.8 + 0.2 * absf(sin(t * PI * 7.0))) * (1.0 if t < 0.88 else lerpf(1.0, 0.3, (t - 0.88) / 0.12))
				braid_radii.append(Vector2(radius * 1.1, radius))
			braid_radii[0] = Vector2(0.015, 0.014)
			braid_ties.append(14)
			b.tube(braid_path, braid_radii, 8, braid_ties)
		&"cowl":
			b.lathe(Vector3(0, 1.45, -0.03), Vector3(0, 1.6, -0.03), [Vector4(0.0, 0.2, 0.15, 0.6), Vector4(0.2, 0.16, 0.125, 0.0), Vector4(0.6, 0.118, 0.1, 0.0), Vector4(1.0, 0.098, 0.092, 0.2)], 14, false)
		&"scarf":
			b.mark_value = 1.0
			b.lathe(Vector3(0, 1.47, -0.03), Vector3(0, 1.62, -0.03), [Vector4(0.0, 0.17, 0.145, 0.6), Vector4(0.25, 0.14, 0.124, 0.0), Vector4(0.55, 0.125, 0.112, 0.0), Vector4(0.85, 0.122, 0.11, 0.0), Vector4(1.0, 0.106, 0.098, 0.6)], 14, false)
		&"gorget":
			b.lathe(Vector3(0, 1.49, -0.03), Vector3(0, 1.62, -0.03), [Vector4(0.0, 0.14, 0.12, 0.8), Vector4(0.12, 0.125, 0.108, 0.2), Vector4(0.5, 0.1, 0.092, 0.0), Vector4(0.88, 0.088, 0.084, 0.1), Vector4(1.0, 0.09, 0.086, 0.5)], 14, false)
		&"gorget_trim":
			b.lathe(Vector3(0, 1.602, -0.03), Vector3(0, 1.622, -0.03), [Vector4(0.0, 0.092, 0.088, 0.6), Vector4(0.5, 0.096, 0.092, 0.2), Vector4(1.0, 0.092, 0.088, 0.6)], 14, false)
			b.lathe(Vector3(0, 1.5, -0.03), Vector3(0, 1.512, -0.03), [Vector4(0.0, 0.146, 0.126, 0.6), Vector4(0.5, 0.148, 0.128, 0.2), Vector4(1.0, 0.144, 0.124, 0.6)], 14, false)
		&"pauldron_heavy":
			b.lathe(Vector3(0.085, 1.465, -0.07), Vector3(0.36, 1.455, -0.07), [Vector4(0.0, 0.05, 0.055, 0.6), Vector4(0.06, 0.1, 0.108, 0.1), Vector4(0.3, 0.14, 0.15, 0.0), Vector4(0.55, 0.15, 0.158, 0.0), Vector4(0.8, 0.13, 0.138, 0.0), Vector4(0.94, 0.1, 0.108, 0.1), Vector4(1.0, 0.07, 0.076, 0.6)], 14)
			b.lathe(Vector3(0.2, 1.425, -0.07), Vector3(0.42, 1.415, -0.07), [Vector4(0.0, 0.07, 0.075, 0.5), Vector4(0.12, 0.12, 0.128, 0.1), Vector4(0.5, 0.128, 0.136, 0.0), Vector4(0.88, 0.11, 0.118, 0.1), Vector4(1.0, 0.08, 0.086, 0.6)], 14)
		&"pauldron_mid":
			b.lathe(Vector3(0.1, 1.468, -0.07), Vector3(0.34, 1.456, -0.07), [Vector4(0.0, 0.05, 0.055, 0.6), Vector4(0.08, 0.094, 0.102, 0.1), Vector4(0.4, 0.124, 0.134, 0.0), Vector4(0.78, 0.112, 0.12, 0.0), Vector4(0.95, 0.085, 0.092, 0.1), Vector4(1.0, 0.062, 0.068, 0.6)], 14)
			b.lathe(Vector3(0.2, 1.43, -0.07), Vector3(0.4, 1.42, -0.07), [Vector4(0.0, 0.07, 0.075, 0.5), Vector4(0.15, 0.108, 0.116, 0.1), Vector4(0.6, 0.11, 0.118, 0.0), Vector4(1.0, 0.07, 0.076, 0.6)], 14)
		&"pauldron_trim":
			b.lathe(Vector3(0.328, 1.458, -0.07), Vector3(0.342, 1.457, -0.07), [Vector4(0.0, 0.118, 0.126, 0.6), Vector4(0.5, 0.114, 0.122, 0.2), Vector4(1.0, 0.108, 0.116, 0.6)], 14, false)
		&"pauldron_light":
			b.lathe(Vector3(0.12, 1.47, -0.07), Vector3(0.31, 1.455, -0.07), [Vector4(0.0, 0.05, 0.055, 0.5), Vector4(0.1, 0.092, 0.1, 0.1), Vector4(0.45, 0.118, 0.126, 0.0), Vector4(0.82, 0.104, 0.11, 0.0), Vector4(1.0, 0.07, 0.074, 0.5)], 12)
		&"cuirass_heavy":
			b.lathe(Vector3(0, 1.08, -0.015), Vector3(0, 1.52, -0.005), [Vector4(0.0, 0.158, 0.12, 0.8), Vector4(0.06, 0.168, 0.128, 0.2), Vector4(0.28, 0.156, 0.118, 0.0), Vector4(0.5, 0.176, 0.136, 0.0), Vector4(0.7, 0.2, 0.152, 0.0), Vector4(0.86, 0.2, 0.148, 0.0), Vector4(0.96, 0.172, 0.126, 0.2), Vector4(1.0, 0.145, 0.108, 0.7)], 16, false, 0.0, 99, [0.0, 0.0, 0.0, 0.01, 0.026, 0.026, 0.012, 0.0])
		&"cuirass_trim":
			# Chest medallion and a collar line.
			b.ellipsoid(Vector3(0, 1.385, 0.166), Vector3(0.04, 0.046, 0.012), 12, 6, 0.45)
			b.lathe(Vector3(0, 1.495, -0.005), Vector3(0, 1.525, -0.005), [Vector4(0.0, 0.148, 0.112, 0.6), Vector4(0.5, 0.15, 0.114, 0.2), Vector4(1.0, 0.145, 0.109, 0.6)], 16, false)
		&"cuirass_light":
			b.lathe(Vector3(0, 1.12, -0.015), Vector3(0, 1.5, -0.005), [Vector4(0.0, 0.16, 0.122, 0.7), Vector4(0.1, 0.168, 0.128, 0.1), Vector4(0.34, 0.158, 0.12, 0.0), Vector4(0.7, 0.19, 0.145, 0.0), Vector4(0.92, 0.178, 0.132, 0.1), Vector4(1.0, 0.15, 0.112, 0.6)], 14, false, 0.0, 99, [0.0, 0.0, 0.0, 0.016, 0.01, 0.0])
		&"bandolier":
			_chest_band(b, 35.0, 158.0, 1.51, 1.14, 0.034, 0.016, 0.03)
		&"harness":
			_chest_band(b, 40.0, 150.0, 1.51, 1.16, 0.03, 0.014, 0.03)
			_chest_band(b, 40.0, 150.0, 1.51, 1.16, 0.03, 0.014, 0.03, true)
		&"sash":
			_chest_band(b, 38.0, 152.0, 1.5, 1.1, 0.045, 0.02, 0.03, false, 1.0)
		&"mantle":
			b.sway(1.55, 1.37, 1.0)
			b.lathe(Vector3(0, 1.37, -0.01), Vector3(0, 1.56, -0.03), [Vector4(0.0, 0.27, 0.215, 0.8), Vector4(0.15, 0.245, 0.195, 0.2), Vector4(0.5, 0.2, 0.165, 0.0), Vector4(0.85, 0.14, 0.12, 0.0), Vector4(1.0, 0.105, 0.098, 0.2)], 14, false)
		&"scarf_tail_back":
			b.sway(1.56, 0.98, 1.2)
			b.cape(1.56, 0.96, -0.12, -0.21, 0.07, 0.09, 8, 5, true, 0.09, 0.08, 0.035, 1.0, 2, 0.03)
		&"scarf_tail_front":
			b.sway(1.5, 1.08, 1.2)
			b.cape(1.5, 1.0, 0.135, 0.185, 0.065, 0.08, 7, 5, true, 0.06, -0.08, 0.03, 1.0, 2, 0.025)
		&"fauld":
			b.lathe(Vector3(0, 0.84, -0.04), Vector3(0, 1.1, -0.03), [Vector4(0.0, 0.225, 0.175, 0.8), Vector4(0.12, 0.215, 0.168, 0.2), Vector4(0.5, 0.188, 0.148, 0.0), Vector4(0.85, 0.172, 0.132, 0.0), Vector4(1.0, 0.162, 0.124, 0.4)], 16, false)
			b.lathe(Vector3(0, 0.9, -0.04), Vector3(0, 1.08, -0.03), [Vector4(0.0, 0.205, 0.158, 0.6), Vector4(0.2, 0.196, 0.152, 0.1), Vector4(1.0, 0.17, 0.13, 0.3)], 16, false)
		&"skirt_plate":
			b.lathe(Vector3(0, 0.74, -0.04), Vector3(0, 1.0, -0.04), [Vector4(0.0, 0.26, 0.215, 0.7), Vector4(0.2, 0.245, 0.2, 0.15), Vector4(0.6, 0.215, 0.172, 0.0), Vector4(1.0, 0.19, 0.15, 0.3)], 32, false, 0.7, 0)
		&"belt":
			b.lathe(Vector3(0, 0.99, -0.035), Vector3(0, 1.06, -0.035), [Vector4(0.0, 0.2, 0.16, 0.6), Vector4(0.15, 0.206, 0.165, 0.2), Vector4(0.85, 0.206, 0.165, 0.2), Vector4(1.0, 0.2, 0.16, 0.6)], 20, false)
		&"belt_light":
			b.lathe(Vector3(0, 0.97, -0.03), Vector3(0, 1.04, -0.03), [Vector4(0.0, 0.185, 0.14, 0.6), Vector4(0.15, 0.19, 0.145, 0.2), Vector4(0.85, 0.19, 0.145, 0.2), Vector4(1.0, 0.185, 0.14, 0.6)], 20, false)
		&"pouches":
			_pouches(b, 0.2, 0.9)
		&"buckle":
			b.ellipsoid(Vector3(0, 1.025, 0.128), Vector3(0.034, 0.03, 0.012), 10, 6, 0.4)
		&"vambrace":
			b.lathe(Vector3(0.45, 1.4555, -0.07), Vector3(0.7, 1.4555, -0.07), [Vector4(0.0, 0.058, 0.058, 0.6), Vector4(0.1, 0.07, 0.07, 0.1), Vector4(0.4, 0.068, 0.068, 0.0), Vector4(0.85, 0.054, 0.054, 0.0), Vector4(1.0, 0.05, 0.05, 0.5)], 12, false)
			b.ellipsoid(Vector3(0.455, 1.4555, -0.07), Vector3(0.05, 0.062, 0.062), 12, 6, 0.3)
		&"bracer":
			b.lathe(Vector3(0.5, 1.4555, -0.07), Vector3(0.665, 1.4555, -0.07), [Vector4(0.0, 0.066, 0.066, 0.6), Vector4(0.15, 0.073, 0.073, 0.2), Vector4(0.85, 0.07, 0.07, 0.2), Vector4(1.0, 0.06, 0.06, 0.6)], 12, false)
		&"wrap_arm":
			b.lathe(Vector3(0.47, 1.4555, -0.07), Vector3(0.69, 1.4555, -0.07), [Vector4(0.0, 0.056, 0.056, 0.6), Vector4(0.4, 0.063, 0.063, 0.0), Vector4(1.0, 0.05, 0.05, 0.5)], 10, false)
		&"cuisse":
			b.lathe(Vector3(0.114, 0.97, -0.035), Vector3(0.114, 0.55, -0.035), [Vector4(0.0, 0.122, 0.126, 0.6), Vector4(0.12, 0.136, 0.14, 0.1), Vector4(0.55, 0.114, 0.118, 0.0), Vector4(1.0, 0.088, 0.09, 0.5)], 14, false)
		&"greave":
			b.lathe(Vector3(0.114, 0.52, -0.045), Vector3(0.114, 0.1, -0.06), [Vector4(0.0, 0.082, 0.084, 0.5), Vector4(0.18, 0.08, 0.092, 0.1), Vector4(0.8, 0.056, 0.062, 0.0), Vector4(1.0, 0.052, 0.054, 0.5)], 12, false)
			b.ellipsoid(Vector3(0.114, 0.55, 0.035), Vector3(0.06, 0.056, 0.05), 12, 6, 0.3)
		&"wrap_leg":
			# A cuff band just under the knee: the leather boot below it stays visible as a lighter shaft.
			b.lathe(Vector3(0.114, 0.47, -0.045), Vector3(0.114, 0.385, -0.053), [Vector4(0.0, 0.082, 0.082, 0.6), Vector4(0.5, 0.08, 0.086, 0.0), Vector4(1.0, 0.079, 0.084, 0.6)], 10, false)
		&"boot":
			b.ellipsoid(Vector3(0.114, 0.052, 0.025), Vector3(0.056, 0.052, 0.145), 12, 7, 0.4)
			b.lathe(Vector3(0.114, 0.07, -0.078), Vector3(0.114, 0.2, -0.068), [Vector4(0.0, 0.066, 0.07, 0.4), Vector4(0.5, 0.062, 0.066, 0.0), Vector4(1.0, 0.06, 0.062, 0.5)], 12, false)
		&"boot_leather":
			b.ellipsoid(Vector3(0.114, 0.052, 0.025), Vector3(0.058, 0.052, 0.147), 12, 7, 0.4)
			b.lathe(Vector3(0.114, 0.07, -0.078), Vector3(0.114, 0.4, -0.055), [Vector4(0.0, 0.068, 0.072, 0.4), Vector4(0.25, 0.062, 0.066, 0.0), Vector4(0.62, 0.068, 0.072, 0.0), Vector4(0.9, 0.075, 0.08, 0.0), Vector4(1.0, 0.078, 0.083, 0.6)], 12, false)
		&"boot_cloth":
			b.ellipsoid(Vector3(0.114, 0.05, 0.025), Vector3(0.052, 0.05, 0.14), 10, 6, 0.3)
			b.lathe(Vector3(0.114, 0.07, -0.078), Vector3(0.114, 0.17, -0.068), [Vector4(0.0, 0.062, 0.066, 0.4), Vector4(1.0, 0.056, 0.058, 0.5)], 10, false)
		# The upper and lower cape are one cloth: same plane, width and fold at the seam (y = 1.1 / 1.08), the upper hem
		# carries no trim band, soot runs over the whole length, and the lower top edge follows the upper hem at runtime.
		&"cape_upper":
			b.sway(1.5, 1.1, 1.4)
			b.soot(1.5, 0.6, 1.4)
			b.cape(1.5, 1.1, CAPE_Z_TOP, CAPE_Z_SEAM, 0.17, 0.21, 6, 12, false, 0.0, 0.0, 0.0, 1.6, 0, 0.0, true)
		&"cape_lower":
			b.sway(1.1, 0.6, 1.4)
			b.soot(1.5, 0.6, 1.4)
			b.cape(1.1, 0.6, CAPE_Z_SEAM, CAPE_Z_HEM, 0.21, 0.27, 7, 12, false, 0.0, 0.0, 0.0, 1.6, 0, 0.0, false, 1.0, 2.0)
		&"cape_upper_ragged":
			b.sway(1.5, 1.08, 1.4)
			b.soot(1.5, 0.48, 1.4)
			b.cape(1.5, 1.08, -0.17, -0.19, 0.18, 0.22, 6, 12, false, 0.0, 0.0, 0.0, 1.6, 0, 0.0, true)
		&"cape_lower_ragged":
			b.sway(1.08, 0.48, 1.4)
			b.soot(1.5, 0.48, 1.4)
			b.cape(1.08, 0.48, -0.19, -0.235, 0.22, 0.3, 7, 12, true, 0.08, 0.0, 0.0, 1.6, 0, 0.0, false, 1.0, 2.0)
		&"tabard_front":
			b.sway(1.03, 0.4, 1.3)
			b.cape(1.03, 0.4, 0.15, 0.13, 0.15, 0.19, 7, 8, false, 0.0, 0.0, 0.0, 0.6, 1, 0.03)
		&"tabard_back":
			b.sway(1.0, 0.42, 1.3)
			b.cape(1.0, 0.42, -0.23, -0.255, 0.15, 0.19, 7, 8, false, 0.0, 0.0, 0.0, 0.6, 1, 0.03)
		&"sash_tail":
			b.sway(1.1, 0.5, 1.3)
			b.cape(1.1, 0.5, 0.1, 0.13, 0.035, 0.045, 6, 2, true, 0.06, -0.16, 0.0, 0.8, 2)
		&"loin_back":
			b.sway(1.0, 0.56, 1.3)
			b.cape(1.0, 0.56, -0.18, -0.21, 0.09, 0.12, 5, 5, true, 0.05)
		&"loin_front":
			b.sway(1.0, 0.58, 1.3)
			b.cape(1.0, 0.58, 0.15, 0.135, 0.09, 0.11, 5, 5, true, 0.05)

static func _path(points: Array) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for p in points:
		result.append(p as Vector3)
	return result

static func _radii(values: Array) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for v in values:
		result.append(Vector2(float(v), float(v)))
	return result

## Belt pouches on both hips (x = +-`x`, centre height `y`).
static func _pouches(b: _Builder, x: float, y: float) -> void:
	for side in [1.0, -1.0]:
		b.ellipsoid(Vector3(x * side, y, 0.02), Vector3(0.036, 0.062, 0.056), 10, 6, 0.3)
		b.ellipsoid(Vector3(x * side, y + 0.04, 0.025), Vector3(0.04, 0.02, 0.06), 10, 5, 0.5)

## Maps authored (reference male) rest-space points onto the actual skeleton's proportions, measured from
## bone rest positions: heights by landmark (floor, ankle, knee, hip, chest, neck, head), shoulder and hip
## widths, arm and foot lengths. Identity on the reference body, generic for any body on the same rig.
class _Fit extends RefCounted:
	const REF_Y := [0.0, 0.0865, 0.5424, 0.9712, 1.3109, 1.5205, 1.5998, 1.9]
	const REF_ARM_X := [0.0, 0.212, 0.463, 0.7065, 0.8065]
	const REF_HIP_X := 0.1143
	const REF_ARM_Y := 1.4555
	const REF_ARM_Z := -0.0654
	const REF_FOOT_LEN := 0.1422
	var act_y: Array[float] = []
	var act_arm_x: Array[float] = []
	var dz_y: Array[float] = []
	var shoulder := 1.0
	var hip := 1.0
	var body := 1.0
	var foot_len := 1.0
	var arm_y := 0.0
	var arm_z := 0.0
	var hip_x := 0.0
	var signature := "ref"
	var valid := false

	func _init(skeleton: Skeleton3D) -> void:
		var need := ["foot_l", "calf_l", "thigh_l", "spine_03", "neck_01", "Head", "upperarm_l", "lowerarm_l", "hand_l", "ball_l"]
		for n in need:
			if skeleton.find_bone(n) < 0:
				return
		var foot := _rest(skeleton, "foot_l")
		var ball := _rest(skeleton, "ball_l")
		var head := _rest(skeleton, "Head")
		var thigh := _rest(skeleton, "thigh_l")
		var upper := _rest(skeleton, "upperarm_l")
		body = clampf(head.y / REF_Y[6], 0.7, 1.4)
		shoulder = clampf(upper.x / REF_ARM_X[1], 0.7, 1.4)
		hip = clampf(thigh.x / REF_HIP_X, 0.7, 1.4)
		foot_len = clampf((ball.z - foot.z) / REF_FOOT_LEN, 0.6, 1.5)
		hip_x = thigh.x
		arm_y = upper.y
		arm_z = upper.z
		act_y = [0.0, foot.y, _rest(skeleton, "calf_l").y, thigh.y, _rest(skeleton, "spine_03").y, _rest(skeleton, "neck_01").y, head.y, head.y + 0.3 * body]
		dz_y = [0.0, foot.z - (-0.0875), _rest(skeleton, "calf_l").z - (-0.0361), thigh.z - (-0.036), 0.0, 0.0, 0.0, 0.0]
		var lower := _rest(skeleton, "lowerarm_l")
		var hand := _rest(skeleton, "hand_l")
		act_arm_x = [0.0, upper.x, lower.x, hand.x, hand.x + 0.1 * clampf(hand.x - lower.x, 0.1, 0.4) / 0.2435]
		valid = true
		var parts: Array[String] = []
		for v in act_y:
			parts.append("%.3f" % v)
		for v in act_arm_x:
			parts.append("%.3f" % v)
		parts.append("%.3f" % foot_len)
		parts.append("%.3f" % arm_y)
		signature = ",".join(parts)
		if _is_reference():
			signature = "ref"

	func _is_reference() -> bool:
		for i in REF_Y.size():
			if absf(act_y[i] - REF_Y[i]) > 0.0015:
				return false
		for i in REF_ARM_X.size():
			if absf(act_arm_x[i] - REF_ARM_X[i]) > 0.0015:
				return false
		return absf(hip - 1.0) < 0.003 and absf(arm_y - REF_ARM_Y) < 0.0015 and absf(foot_len - 1.0) < 0.01

	static func _rest(skeleton: Skeleton3D, bone: String) -> Vector3:
		return skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin

	static func _map(value: float, ref: Array, act: Array) -> float:
		var n := ref.size()
		if value <= ref[0]:
			return value - ref[0] + act[0]
		for i in n - 1:
			if value <= ref[i + 1]:
				var t: float = (value - ref[i]) / (ref[i + 1] - ref[i])
				return lerpf(act[i], act[i + 1], t)
		return value - ref[n - 1] + act[n - 1]

	func map_y(y: float) -> float:
		return _map(y, REF_Y, act_y)

	## Remaps a left-side authored point for a piece region (&"head", &"torso", &"arm", &"leg").
	func warp(p: Vector3, region: StringName) -> Vector3:
		if signature == "ref" or not valid:
			return p
		var y := map_y(p.y)
		match region:
			&"arm":
				var g := clampf(0.5 * (shoulder + body), 0.7, 1.4)
				var ax := _map(absf(p.x), REF_ARM_X, act_arm_x)
				return Vector3(ax * signf(p.x if p.x != 0.0 else 1.0), arm_y + (p.y - REF_ARM_Y) * g, arm_z + (p.z - REF_ARM_Z) * g)
			&"leg":
				var g := clampf(0.5 * (hip + body), 0.7, 1.4)
				var dz := _map(p.y, REF_Y, dz_y)
				var zs := lerpf(foot_len, g, smoothstep(0.08, 0.25, p.y))
				return Vector3(hip_x + (p.x - REF_HIP_X) * g, y, -0.04 + dz + (p.z + 0.04) * zs)
			&"head":
				var g := clampf(body, 0.8, 1.25)
				return Vector3(p.x * g, y, -0.02 + (p.z + 0.02) * g)
			_:
				var t := smoothstep(0.97, 1.45, p.y)
				var wx := lerpf(hip, shoulder, t)
				var depth := 0.5 + 0.5 * wx
				return Vector3(p.x * wx, y, -0.01 + (p.z + 0.01) * depth)

class _Builder extends RefCounted:
	var points := PackedVector3Array()
	var edges := PackedFloat32Array()
	var sways := PackedFloat32Array()
	var soots := PackedFloat32Array() # cloth soot / scorch weight (UV.x); follows the sway weight unless soot() is set
	var dirts := PackedFloat32Array()
	var marks := PackedFloat32Array()
	var sway_top := 0.0
	var sway_bottom := 0.0
	var sway_power := 1.0
	var soot_top := 0.0
	var soot_bottom := 0.0
	var soot_power := 1.0
	## Trim-stripe mask written to vertices added next (shader: cloth shows trim colour, see armor_kit.gdshader).
	var mark_value := 0.0

	## Resets per-piece state (sway range, stripe mask) before a piece is added to a shared builder.
	func begin_piece() -> void:
		sway_top = 0.0
		sway_bottom = 0.0
		sway_power = 1.0
		soot_top = 0.0
		soot_bottom = 0.0
		soot_power = 1.0
		mark_value = 0.0

	## Ground dirt: strongest at the floor, fading out by the hips.
	func _dirt_weight(p: Vector3) -> float:
		return pow(clampf((0.7 - p.y) / 0.7, 0.0, 1.0), 1.4)

	## Vertices between y = sway_top (weight 0) and sway_bottom (weight 1) get cloth sway weight.
	func sway(top: float, bottom: float, power := 1.0) -> void:
		sway_top = top
		sway_bottom = bottom
		sway_power = power

	## Soot / scorch ramp on its own span, so two pieces that continue each other (upper and lower cape) share one gradient.
	func soot(top: float, bottom: float, power := 1.0) -> void:
		soot_top = top
		soot_bottom = bottom
		soot_power = power

	func _soot_weight(p: Vector3) -> float:
		if soot_top == soot_bottom:
			return _sway_weight(p)
		return pow(clampf((soot_top - p.y) / (soot_top - soot_bottom), 0.0, 1.0), soot_power)

	func _sway_weight(p: Vector3) -> float:
		if sway_top == sway_bottom:
			return 0.0
		return pow(clampf((sway_top - p.y) / (sway_top - sway_bottom), 0.0, 1.0), sway_power)

	## Adds a triangle wound so its front face points away from `inside`.
	## `ma`/`mb`/`mc` (>= 0) override the stripe mask per vertex; hair stores its strand coordinate there.
	func tri(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, ea := 0.0, eb := 0.0, ec := 0.0, ma := -1.0, mb := -1.0, mc := -1.0) -> void:
		var out := ((a + b + c) / 3.0) - inside
		if (b - a).cross(c - a).dot(out) > 0.0:
			var swap := b
			b = c
			c = swap
			var swap_edge := eb
			eb = ec
			ec = swap_edge
			var swap_mark := mb
			mb = mc
			mc = swap_mark
		points.append_array([a, b, c])
		edges.append_array([ea, eb, ec])
		sways.append_array([_sway_weight(a), _sway_weight(b), _sway_weight(c)])
		soots.append_array([_soot_weight(a), _soot_weight(b), _soot_weight(c)])
		dirts.append_array([_dirt_weight(a), _dirt_weight(b), _dirt_weight(c)])
		marks.append_array([mark_value if ma < 0.0 else ma, mark_value if mb < 0.0 else mb, mark_value if mc < 0.0 else mc])

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, e := 0.0) -> void:
		tri(a, b, c, inside, e, e, e)
		tri(a, c, d, inside, e, e, e)

	## Hair cap: the upper part of an ellipsoid whose lower boundary (hairline) is high and side-swept at the front
	## and low at the sides and back. Strand coordinate (around the crown) goes to the vertex mask.
	func scalp(center: Vector3, radii: Vector3, rings := 9, sides := 22) -> void:
		var grid: Array = []
		for r in rings + 1:
			var line: Array[Vector3] = []
			for s in sides:
				var theta := TAU * float(s) / float(sides)
				var front := sin(theta)
				var limit := lerpf(2.3, 1.16, smoothstep(-0.25, 0.85, front)) + 0.24 * cos(theta) * smoothstep(0.1, 0.9, front)
				var phi := limit * float(r) / float(rings)
				line.append(center + Vector3(radii.x * sin(phi) * cos(theta), radii.y * cos(phi), radii.z * sin(phi) * sin(theta)))
			grid.append(line)
		for r in rings:
			for s in sides:
				var n := (s + 1) % sides
				var u0 := float(s) / float(sides)
				var u1 := float(s + 1) / float(sides)
				tri(grid[r][s], grid[r][n], grid[r + 1][n], center, 0.0, 0.0, 0.0, u0, u1, u1)
				tri(grid[r][s], grid[r + 1][n], grid[r + 1][s], center, 0.0, 0.0, 0.0, u0, u1, u0)

	## A tube along `path` (one ring per point; `radii` = x / depth radius per ring). `tie_rings` are ring indices that
	## get edge value 0.6 (the shader draws the hair tie there). The strand coordinate (around the tube) goes to the
	## vertex mask, so strand streaks run along the tube. The last ring is closed.
	func tube(path: Array[Vector3], radii: Array[Vector2], sides := 8, tie_rings: Array = []) -> void:
		var count := path.size()
		var rings: Array = []
		var edge_of: Array[float] = []
		for i in count:
			var tangent := (path[mini(i + 1, count - 1)] - path[maxi(i - 1, 0)]).normalized()
			var right := (Vector3.RIGHT - tangent * tangent.x).normalized()
			var fwd := right.cross(tangent).normalized()
			var ps: Array[Vector3] = []
			for s in sides:
				var theta := TAU * float(s) / float(sides)
				ps.append(path[i] + right * cos(theta) * radii[i].x + fwd * sin(theta) * radii[i].y)
			rings.append(ps)
			edge_of.append(0.6 if tie_rings.has(i) else 0.0)
		for i in count - 1:
			var inside := (path[i] + path[i + 1]) * 0.5
			for s in sides:
				var n := (s + 1) % sides
				var u0 := float(s) / float(sides)
				var u1 := float(s + 1) / float(sides)
				var lo: Array = rings[i]
				var hi: Array = rings[i + 1]
				tri(lo[s], lo[n], hi[n], inside, edge_of[i], edge_of[i], edge_of[i + 1], u0, u1, u1)
				tri(lo[s], hi[n], hi[s], inside, edge_of[i], edge_of[i + 1], edge_of[i + 1], u0, u1, u0)
		var tip: Array = rings[count - 1]
		for s in sides:
			tri(path[count - 1], tip[s], tip[(s + 1) % sides], path[count - 2], 0.0, 0.0, 0.0, 0.5, 0.5, 0.5)

	## Smooth ellipsoid; `edge` is the wear/trim value at the poles, fading to 0 at the equator.
	func ellipsoid(center: Vector3, radii: Vector3, sides := 12, rings := 6, edge := 0.0) -> void:
		var grid: Array = []
		var edge_grid: Array = []
		for r in rings + 1:
			var phi := PI * float(r) / float(rings)
			var line: Array[Vector3] = []
			for s in sides:
				var theta := TAU * float(s) / float(sides)
				line.append(center + Vector3(radii.x * sin(phi) * cos(theta), radii.y * cos(phi), radii.z * sin(phi) * sin(theta)))
			grid.append(line)
			edge_grid.append(edge * absf(cos(phi)))
		for r in rings:
			for s in sides:
				var n := (s + 1) % sides
				var e0: float = edge_grid[r]
				var e1: float = edge_grid[r + 1]
				tri(grid[r][s], grid[r][n], grid[r + 1][n], center, e0, e0, e1)
				tri(grid[r][s], grid[r + 1][n], grid[r + 1][s], center, e0, e1, e1)

	## Rings are Vector4(t along a->b, radius along the sideways axis, radius along the front axis, edge).
	## `fwd_shift` (optional, one per ring) pushes a ring forward: chest curve.
	func lathe(a: Vector3, b: Vector3, rings: Array, sides := 8, caps := true, open_half_angle := 0.0, open_from := 99, fwd_shift: Array = []) -> void:
		var up := (b - a).normalized()
		var fwd := FRONT if absf(up.dot(FRONT)) < 0.9 else Vector3.UP
		fwd = (fwd - up * fwd.dot(up)).normalized()
		var right := up.cross(fwd)
		var inside := a.lerp(b, 0.5)
		var ring_points: Array = []
		for i in rings.size():
			var r: Vector4 = rings[i]
			var center := a.lerp(b, r.x)
			if not fwd_shift.is_empty():
				center += fwd * float(fwd_shift[i])
			var ps := PackedVector3Array()
			for s in sides:
				var theta := TAU * float(s) / float(sides)
				ps.append(center + right * cos(theta) * r.y + fwd * sin(theta) * r.z)
			ring_points.append(ps)
		for i in rings.size() - 1:
			var lo: PackedVector3Array = ring_points[i]
			var hi: PackedVector3Array = ring_points[i + 1]
			for s in sides:
				var n := (s + 1) % sides
				if open_half_angle > 0.0 and i >= open_from:
					var mid := TAU * (float(s) + 0.5) / float(sides)
					if absf(angle_difference(mid, PI * 0.5)) < open_half_angle:
						continue
				var e_lo: float = (rings[i] as Vector4).w
				var e_hi: float = (rings[i + 1] as Vector4).w
				tri(lo[s], lo[n], hi[n], inside, e_lo, e_lo, e_hi)
				tri(lo[s], hi[n], hi[s], inside, e_lo, e_hi, e_hi)
		if caps:
			for end in [0, rings.size() - 1]:
				var ps: PackedVector3Array = ring_points[end]
				var center := a.lerp(b, (rings[end] as Vector4).x)
				for s in sides:
					tri(center, ps[s], ps[(s + 1) % sides], inside, 0.5, 0.5, 0.5)

	## A hanging cloth strip behind (or in front of) the body, double sided via the shader. Folds are soft sine
	## waves (`fold` scales them); a ragged hem is a smooth scallop (`hem` = scallop depth), never spikes. `cx` shifts
	## the strip sideways, `bow` pushes its middle away from the body. The last row is a thin hem band (edge 0.5).
	## `stripe`: 0 none, 1 centre stripe in trim colour, 2 whole strip in trim colour.
	## `cup` bends the cross-section toward the body at both edges (a cupped ribbon keeps width from every side);
	## `open_hem` leaves the last row plain (an interior seam, no trim band); `fold0` / `phase0` start the fold envelope
	## and wave phase partway along, so a piece can continue another one's hem exactly.
	func cape(y0: float, y1: float, z0: float, z1: float, w0: float, w1: float, rows: int, cols: int, ragged: bool, hem: float, cx := 0.0, bow := 0.0, fold := 1.0, stripe := 0, cup := 0.0, open_hem := false, fold0 := 0.0, phase0 := 0.0) -> void:
		var grid: Array = []
		var out_sign := 1.0 if z0 > 0.0 else -1.0
		for r in rows + 1:
			var t := 1.0 if r == rows else float(r) / float(rows - 1) * 0.93
			var line: Array[Vector3] = []
			var envelope := lerpf(fold0, 1.0, t)
			for c in cols + 1:
				var u := float(c) / float(cols) * 2.0 - 1.0
				var y := lerpf(y0, y1, t)
				var z := lerpf(z0, z1, t) + out_sign * (fold * (0.012 * envelope * sin(u * 3.3 + phase0 + t * 2.0) + 0.011 * envelope * sin(u * 8.0 + 1.3) - 0.02 * (1.0 - u * u) * envelope) + bow * sin(PI * t))
				z -= out_sign * cup * u * u * smoothstep(0.0, 0.35, t)
				if ragged:
					y -= t * t * t * hem * (0.55 + 0.45 * sin(u * PI * 2.0 + 0.6))
					u *= 1.0 - 0.08 * t
				line.append(Vector3(cx + u * lerpf(w0, w1, t), y, z))
			grid.append(line)
		var inside := Vector3(cx, (y0 + y1) * 0.5, 1.0 if out_sign < 0.0 else -1.0)
		for r in rows:
			for c in cols:
				var e := 0.5 if r == rows - 1 and not open_hem else 0.0
				var centre := (float(c) + 0.5) / float(cols) * 2.0 - 1.0
				mark_value = 1.0 if stripe == 2 else (1.0 if stripe == 1 and absf(centre) < 0.2 else 0.0)
				quad(grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c], inside, e)
		mark_value = 0.0

	## A flat strap along `path` (points just off the body, `normals` pointing away from it): slightly domed
	## across its width, with edge values rising toward both borders (the shader draws leather seams there).
	## `mark` > 0 makes cloth straps trim-coloured.
	func band(path: Array[Vector3], normals: Array[Vector3], half_w: float, thick: float, mark := 0.0) -> void:
		var count := path.size()
		var left: Array[Vector3] = []
		var mid: Array[Vector3] = []
		var right: Array[Vector3] = []
		for i in count:
			var tangent := (path[mini(i + 1, count - 1)] - path[maxi(i - 1, 0)]).normalized()
			var lateral := tangent.cross(normals[i]).normalized()
			left.append(path[i] + lateral * half_w + normals[i] * thick * 0.4)
			mid.append(path[i] + normals[i] * thick)
			right.append(path[i] - lateral * half_w + normals[i] * thick * 0.4)
		mark_value = mark
		for i in count - 1:
			var inside := (mid[i] + mid[i + 1]) * 0.5 - normals[i]
			tri(left[i], mid[i], mid[i + 1], inside, 0.6, 0.0, 0.0)
			tri(left[i], mid[i + 1], left[i + 1], inside, 0.6, 0.0, 0.6)
			tri(mid[i], right[i], right[i + 1], inside, 0.0, 0.6, 0.6)
			tri(mid[i], right[i + 1], mid[i + 1], inside, 0.0, 0.6, 0.0)
		mark_value = 0.0

	func to_mesh(inverse: Transform3D, flipped: bool, fit: _Fit, region: StringName) -> ArrayMesh:
		var count := points.size()
		var pos: Array[Vector3] = []
		pos.resize(count)
		for i in count:
			var p := fit.warp(points[i], region)
			if flipped:
				p.x = -p.x
			pos[i] = inverse * p
		# Area-weighted smooth normals, welded by position.
		var accum := {}
		for i in range(0, count, 3):
			var n := (pos[i + 2] - pos[i]).cross(pos[i + 1] - pos[i])
			if flipped:
				n = -n
			for k in 3:
				var key := Vector3i(roundi(pos[i + k].x * 20000.0), roundi(pos[i + k].y * 20000.0), roundi(pos[i + k].z * 20000.0))
				accum[key] = (accum[key] as Vector3 if accum.has(key) else Vector3.ZERO) + n
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, count, 3):
			var order := [0, 1, 2]
			if flipped:
				order = [0, 2, 1]
			for k in order:
				var q := pos[i + k]
				var key := Vector3i(roundi(q.x * 20000.0), roundi(q.y * 20000.0), roundi(q.z * 20000.0))
				var normal: Vector3 = (accum[key] as Vector3).normalized()
				if normal.is_zero_approx():
					normal = Vector3.UP
				st.set_normal(normal)
				st.set_color(Color(edges[i + k], sways[i + k], dirts[i + k], marks[i + k]))
				st.set_uv(Vector2(soots[i + k], 0.0))
				st.add_vertex(q)
		return st.commit()

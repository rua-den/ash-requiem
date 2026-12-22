class_name AshPreviewKit
extends RefCounted
## Presentation helpers shared by the fighter select and armory character previews: the real Requiem Blade rig
## on the preview's sword mount, and the world-space bounds of the worn model (for camera framing).

const BUILTIN_SWORD_MESHES: Array[String] = ["Grip", "Tsuba", "Blade", "BladeEdge"]
const SWORD_PATH := "Motor/ArmRig/Forearm/Sword"
const RIG_NAME := "PreviewRig"
## The claymore at full size crosses the whole stage in a rest pose; chibi (KayKit) bodies are smaller still.
const WEAPON_SCALE := 0.7
const CHIBI_WEAPON_SCALE := 0.55
## Share of the model's height shown in a head-and-shoulders portrait.
const PORTRAIT_FRACTION := 0.5
## A chibi is mostly head: it needs most of its height to read as a figure.
const CHIBI_PORTRAIT_FRACTION := 0.95
## Share of the portrait span left empty above the head.
const PORTRAIT_HEADROOM := 0.07
const KEYCAP_FILL := Color(0.14, 0.1, 0.11, 0.95)
const KEYCAP_EDGE := Color(0.5, 0.38, 0.33, 0.8)

## Replaces the flat built-in sword boxes with the katana's real rig (dark steel, ember rim). Safe to call again after a re-skin.
static func mount_weapon(player: Node, chibi: bool) -> void:
	var sword := player.get_node_or_null(SWORD_PATH) as Node3D
	if sword == null:
		return
	var def := WeaponRegistry.get_def(WeaponRegistry.DEFAULT_ID)
	if def == null or def.rig_scene == null:
		return
	for mesh_name in BUILTIN_SWORD_MESHES:
		var mesh := sword.get_node_or_null(mesh_name) as Node3D
		if mesh != null:
			mesh.visible = false
	var old := sword.get_node_or_null(RIG_NAME)
	if old != null:
		sword.remove_child(old)
		old.free()
	var rig := def.rig_scene.instantiate() as Node3D
	rig.name = RIG_NAME
	rig.scale = Vector3.ONE * (CHIBI_WEAPON_SCALE if chibi else WEAPON_SCALE)
	sword.add_child(rig)

## One key-cap pill ("A", "Enter", "Esc"): the small keyboard-key look used instead of sentences of key hints.
static func keycap(text: String) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box := StyleBoxFlat.new()
	box.bg_color = KEYCAP_FILL
	box.border_color = KEYCAP_EDGE
	box.set_border_width_all(1)
	box.border_width_bottom = 3
	box.set_corner_radius_all(4)
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	box.content_margin_top = 1.0
	box.content_margin_bottom = 1.0
	cap.add_theme_stylebox_override("panel", box)
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", AshUiTheme.INK)
	cap.add_child(label)
	return cap

## Row of key hints. `entries` is a list of `[PackedStringArray keys, String action_word]` pairs.
static func hint_row(entries: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 22)
	for entry: Array in entries:
		var group := HBoxContainer.new()
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_theme_constant_override("separation", 4)
		for key_text: String in (entry[0] as PackedStringArray):
			group.add_child(keycap(key_text))
		var word := Label.new()
		word.text = String(entry[1]).to_upper()
		word.mouse_filter = Control.MOUSE_FILTER_IGNORE
		word.add_theme_font_size_override("font_size", 11)
		word.add_theme_color_override("font_color", AshUiTheme.MUTED)
		group.add_child(word)
		row.add_child(group)
	return row

## Camera placement for a head-and-shoulders portrait: the top `PORTRAIT_FRACTION` of the worn model's height.
static func frame_portrait(cam: Camera3D, player: Node, fov_degrees: float, fraction := PORTRAIT_FRACTION) -> void:
	var box := body_bounds(player)
	var top := 1.2
	var span := 0.8
	if box.size.y > 0.1:
		top = box.end.y
		span = box.size.y * fraction
	var centre_y := top - span * (0.5 - PORTRAIT_HEADROOM)
	var dist := maxf(span * 0.5 / tan(deg_to_rad(fov_degrees * 0.5)), 1.5)
	cam.look_at_from_position(Vector3(0.0, centre_y, -dist), Vector3(0.0, centre_y, 0.0), Vector3.UP)

## World-space AABB of the worn body model (weapons excluded); empty AABB when there is none.
static func body_bounds(player: Node) -> AABB:
	var model := player.get_node_or_null("Motor/Body/" + CharacterRegistry.MODEL_NODE)
	var box := AABB()
	var first := true
	if model == null:
		return box
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

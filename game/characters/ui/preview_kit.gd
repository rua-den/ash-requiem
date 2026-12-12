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

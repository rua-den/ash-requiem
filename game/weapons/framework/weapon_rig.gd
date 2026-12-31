class_name WeaponRig
extends Node3D
## Base for every rig scene root. Paths are relative to the rig root. Subclasses override the hooks.

@export var trail_base: NodePath
@export var trail_tip: NodePath
@export var trail_base_2: NodePath
@export var trail_tip_2: NodePath
## Further trail sources. STRIKE: fast points (other fist, feet) that leave their own wake. BLADE: nodes holding their
## own TrailBase / TrailTip markers (the orbiting blades), alternating main and secondary colours.
@export var trail_extra: Array[NodePath] = []

## Blades with authored wrist animation must not have their neutral basis replaced by the hand slot.
func preserves_authored_grip_basis() -> bool:
	return false

## For models with a compatible authored hand socket, request that frame
## instead of the common stock grip. Models without one keep the usual mount.
func requests_authored_hand_socket() -> bool:
	return false

## Rigs with their actual grip at the mount origin can use the anatomical palm on fingered bodies.
func mounts_at_palm_center() -> bool:
	return false

## Guard pose hook: a rig that poses itself while guarding (a bow held upright) returns the node to aim; null = the guard
## presenter turns the rig's mount instead.
func guard_pose_root() -> Node3D:
	return null

## Guard pose hook: true for chain rigs whose reach/curl/droop/wave the guard pose pulls taut (rig exposes those and _solve()).
func guard_reach_adjustable() -> bool:
	return false

## Display hook (armory stage, icon capture): strips what only makes sense on a living body, so the weapon reads
## alone. Hides particle emitters and the bare arm meshes and greaves that offhand rigs carry; rigs may override.
func prepare_for_display() -> void:
	for emitter in find_children("*", "CPUParticles3D", true, false):
		(emitter as Node3D).visible = false
	for emitter in find_children("*", "GPUParticles3D", true, false):
		(emitter as Node3D).visible = false
	for path in ["LArm/UpperArm", "LArm/LFore/Mesh", "GreaveL", "GreaveR"]:
		var arm := get_node_or_null(path) as Node3D
		if arm != null:
			arm.visible = false

func on_equipped(_player: Node) -> void:
	pass

func on_unequipped() -> void:
	pass

## Called every physics tick while the active action belongs to this weapon. phase: startup|active|recovery|neutral.
func on_action(_action_id: StringName, _phase: String, _elapsed: float) -> void:
	pass

func on_hit(_event: Dictionary) -> void:
	pass

## A grapple connected: rigs with a chain/rope end it ON this node for the pull/zip.
func on_grapple(_target: Node3D) -> void:
	pass

func on_charge(_level: int, _ratio: float) -> void:
	pass

## kind: "true" | "deflect" | "counter".
func on_issen(_kind: String) -> void:
	pass

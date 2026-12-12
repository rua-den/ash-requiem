class_name AshGuardPoses
extends RefCounted
## Per-weapon guard poses: the data lives on WeaponDef.guard_pose (this only looks it up). Directions are authored as
## Vector3(right, up, forward) relative to the player's body and describe where the weapon's long axis
## (hilt to tip, local +X of every rig) points. `main` = right hand, `off` = left hand (ZERO = none).
## `reach` >= 0 pulls a chain rig's reach in (taut chain). A rig that returns WeaponRig.guard_pose_root() is aimed by `main` instead.

static func for_weapon(id: StringName) -> Dictionary:
	var def := WeaponRegistry.get_def(id)
	if def == null or def.guard_pose.is_empty():
		def = WeaponRegistry.get_def(WeaponRegistry.DEFAULT_ID)
	return def.guard_pose

## (right, up, forward) -> motor local space (Godot forward is -Z).
static func to_local(authored: Vector3) -> Vector3:
	return Vector3(authored.x, authored.y, -authored.z).normalized()

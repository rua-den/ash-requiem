class_name AshGuardPoses
extends RefCounted
## Per-weapon guard poses (data only), keyed by weapon id. Directions are authored as
## Vector3(right, up, forward) relative to the player's body and describe where the weapon's long axis
## (hilt to tip, local +X of every rig) points. `main` = right hand, `off` = left hand (ZERO = none).
## `reach` >= 0 pulls a chain rig's reach in (taut chain); `bow` poses the bow rig vertically instead.

const POSES := {
	&"katana": {"main": Vector3(-0.55, 0.75, 0.35)}, # blade rises diagonally across the chest
	&"twin_blades": {"main": Vector3(-0.65, 0.65, 0.35), "off": Vector3(0.65, 0.65, 0.35)}, # X cross
	&"gauntlets": {"main": Vector3(-0.3, 0.8, 0.5), "off": Vector3(0.3, 0.8, 0.5)}, # fists up, forearms crossed
	&"chain_whip": {"main": Vector3(-0.88, 0.38, 0.25), "reach": 0.0}, # chain pulled taut and straight across the chest
	&"bow": {"bow": true, "main": Vector3(-0.5, 0.0, 0.85)}, # bow upright in front, angled across as a parry
}
const DEFAULT_ID := &"katana"

static func for_weapon(id: StringName) -> Dictionary:
	return POSES.get(id, POSES[DEFAULT_ID])

## (right, up, forward) -> motor local space (Godot forward is -Z).
static func to_local(authored: Vector3) -> Vector3:
	return Vector3(authored.x, authored.y, -authored.z).normalized()

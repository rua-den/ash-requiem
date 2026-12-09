class_name RigGlow
extends RefCounted
## Collects the glow/aura ShaderMaterials of a rig so a script can scale their energy together
## (charge build-up, hit flash, issen flare) without owning each node.

## Returns [{mat: ShaderMaterial, base: float}] for every distinct material exposing "energy".
static func collect(root: Node) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var mat := (node as GeometryInstance3D).material_override as ShaderMaterial
		if mat == null or seen.has(mat.get_instance_id()):
			continue
		var energy: Variant = mat.get_shader_parameter("energy")
		if energy == null:
			continue
		seen[mat.get_instance_id()] = true
		out.append({"mat": mat, "base": float(energy)})
	return out

static func set_mult(glows: Array, mult: float) -> void:
	for entry in glows:
		(entry["mat"] as ShaderMaterial).set_shader_parameter("energy", float(entry["base"]) * mult)

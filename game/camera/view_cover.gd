extends RefCounted
## Opt-in decorative counterpart of a static gameplay collider. Only the paired visual
## becomes translucent: never the solid collider, shared source materials or other scenery.
const GROUP := &"camera_view_cover"
const ART := &"camera_view_cover_art"
const GHOST_TEMPLATE := &"camera_view_cover_ghost_template"
const GHOST_ALPHA := 0.18
const CLEAR_HOLD := 0.12

var body: StaticBody3D
var art: Node3D
var _surfaces: Array[Dictionary] = []
var _clear_for := CLEAR_HOLD
var _ghosted := false

## Optional per-pair authored ghost material for a custom opaque shader.
## Unknown materials without this explicit local opt-in stay ordinary blockers.
static func mark(collider: StaticBody3D, visual: Node3D, ghost_template: StandardMaterial3D = null) -> void:
	collider.set_meta(ART, visual)
	if ghost_template != null:
		collider.set_meta(GHOST_TEMPLATE, ghost_template)
	collider.add_to_group(GROUP)

func prepare(collider: StaticBody3D) -> bool:
	body = collider
	art = collider.get_meta(ART, null) as Node3D
	if not is_instance_valid(art) or not art.is_inside_tree() or not art.visible:
		return false
	var meshes := art.find_children("*", "MeshInstance3D", true, false)
	if art is MeshInstance3D:
		meshes.push_front(art)
	for node: Node in meshes:
		var mi := node as MeshInstance3D
		if mi.mesh == null: continue
		if mi.material_override != null:
			if not _add(mi, -1, mi.material_override, mi.material_override): return false
		else:
			for i in mi.mesh.get_surface_count():
				if not _add(mi, i, mi.get_surface_override_material(i), mi.get_active_material(i)): return false
	return not _surfaces.is_empty()

func _add(mi: MeshInstance3D, surface: int, original: Material, active: Material) -> bool:
	# Unknown/custom materials are not silently hidden; this pair stays a normal solid
	# camera occluder if we can't represent its footprint translucently.
	var source := active as StandardMaterial3D
	if source == null:
		source = body.get_meta(GHOST_TEMPLATE, null) as StandardMaterial3D
	if source == null: return false
	var ghost := source.duplicate() as StandardMaterial3D
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tint := ghost.albedo_color
	tint.a = GHOST_ALPHA
	ghost.albedo_color = tint
	_surfaces.append({"mesh": mi, "surface": surface, "original": original, "ghost": ghost})
	return true

func valid() -> bool:
	return is_instance_valid(body) and body.is_inside_tree() and is_instance_valid(art) and art.is_inside_tree()

func update(obstructs: bool, delta: float) -> void:
	_clear_for = 0.0 if obstructs else _clear_for + delta
	_apply(obstructs or _clear_for < CLEAR_HOLD)

func restore() -> void:
	_clear_for = CLEAR_HOLD
	_apply(false)

func _apply(ghosted: bool) -> void:
	if _ghosted == ghosted: return
	_ghosted = ghosted
	for entry: Dictionary in _surfaces:
		var mi := entry.mesh as MeshInstance3D
		if not is_instance_valid(mi): continue
		var material: Material = entry.ghost if ghosted else entry.original
		if int(entry.surface) < 0:
			mi.material_override = material
		else:
			mi.set_surface_override_material(int(entry.surface), material)

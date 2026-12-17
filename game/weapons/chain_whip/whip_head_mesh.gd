class_name AshWhipHeadMesh
extends RefCounted
## Gravechain head and handle wrap, original procedural geometry. Mesh space: forward along +Y from the chain
## attach point (origin); build_head() turns it onto the rig's +X. A heavy faceted spiked weight: collar, ribbed
## body, a long kunai spike ahead and six back-swept barbs, so it reads as a hook at game zoom.

const SPIKE_TIP := 0.5
const BODY_Y := 0.15
const BARBS := 6

static func build_head(spec: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Head"
	var set := AshWeaponGeo.new_set()
	# collar + faceted weight
	var rings: Array = []
	for r in [[0.0, 0.04], [0.04, 0.052], [0.1, 0.1], [0.16, 0.112], [0.22, 0.07]]:
		rings.append(AshWeaponGeo.oval(6, r[1], r[1], r[0], 0.0, PI / 6.0))
	AshWeaponGeo.loft(set, [&"steel"], rings)
	AshWeaponGeo.cap(set, &"dark", rings[0], Vector3(0.0, 0.1, 0.0))
	# forward kunai spike with a bright edge on two facets
	var base := AshWeaponGeo.oval(4, 0.06, 0.03, 0.22, 0.0, PI / 4.0)
	var apex := Vector3(0.0, SPIKE_TIP, 0.0)
	var inside := Vector3(0.0, 0.3, 0.0)
	for j in 4:
		AshWeaponGeo.tri(set, &"edge" if j % 2 == 0 else &"steel", base[j], base[(j + 1) % 4], apex, inside)
	AshWeaponGeo.cap(set, &"steel", base, Vector3(0.0, 0.3, 0.0))
	# back-swept barbs around the weight
	for i in BARBS:
		var a := TAU * float(i) / float(BARBS)
		var dir := Vector3(cos(a), 0.0, sin(a))
		var root_pt := dir * 0.095 + Vector3(0.0, BODY_Y - 0.02, 0.0)
		var tip_pt := dir * 0.24 + Vector3(0.0, BODY_Y - 0.12, 0.0)
		AshWeaponGeo.spike(set, &"dark", root_pt, tip_pt, 0.045, 4)
	var built := AshWeaponGeo.finish(set)
	var node := MeshInstance3D.new()
	node.name = "Mesh"
	node.mesh = built["mesh"]
	node.transform = Transform3D(AshWeaponGeo.rig_basis(), Vector3.ZERO)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mats := {}
	var kinds: Array = built["kinds"]
	for i in kinds.size():
		var kind: StringName = kinds[i]
		if not mats.has(kind):
			var s := spec
			if kind == &"edge":
				s = spec.duplicate()
				s["steel"] = (spec["steel"] as Color).lightened(0.5)
				kind = &"steel"
			mats[kinds[i]] = AshWeaponModel.make_material(kind, s, 0.0, SPIKE_TIP)
		node.set_surface_override_material(i, mats[kinds[i]])
	root.add_child(node)
	return root

## Ribbed leather wrap for the handle: a lofted tube along mesh +Y, centred on the origin, `length` long.
static func handle_mesh(length: float, radius: float) -> ArrayMesh:
	var set := AshWeaponGeo.new_set()
	var rings: Array = []
	var n := 13
	for i in n:
		var t := float(i) / float(n - 1)
		var rib := 1.0 if i % 2 == 0 else 0.84
		var flare := 1.0 + 0.35 * pow(absf(t - 0.5) * 2.0, 4.0)
		var r := radius * rib * flare
		rings.append(AshWeaponGeo.oval(8, r, r, (t - 0.5) * length, 0.0, PI / 8.0))
	AshWeaponGeo.loft(set, [&"wood"], rings)
	AshWeaponGeo.cap(set, &"wood", rings[0], Vector3.ZERO)
	AshWeaponGeo.cap(set, &"wood", rings[n - 1], Vector3.ZERO)
	return AshWeaponGeo.finish(set)["mesh"]

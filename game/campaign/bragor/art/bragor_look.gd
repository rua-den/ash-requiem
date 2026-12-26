extends RefCounted
## Three detachable riveted bell skirts over the *live* hammer rig; the existing hands, hammer, gait, hit cues
## and bar stay attached. Simulation calls plates/opening with outcomes. The costume has no timer or hit logic.
const Surface := preload("res://game/campaign/bragor/art/forge_surface.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const CACHE := &"bragor_costume"
const IRON := Color("494955")
const STEEL := Color("747784")
const EDGE := Color("b0a298")
const RIVET := Color("b49778")
const JOINT := Color("d88b47")
const INNER := Color("392f37")
const LIGHT := Color("ffdf9e")
const SLICES := 24
# Bottom to top: the presentation loses the shoulder shell first, then ribs, then the long lower skirt.
# Bone, top/hem relative to the bone, crown/hem radii, fore-aft compression.
const TIERS: Array[Array] = [
	[&"pelvis", 0.19, -0.34, 0.23, 0.38, 0.71],
	[&"spine_02", 0.20, -0.16, 0.22, 0.35, 0.75],
	[&"spine_03", 0.23, -0.11, 0.14, 0.40, 0.70],
]

static func dress(body: Node3D) -> void:
	if body.has_meta(CACHE):
		return
	var model := body.get_node_or_null("Body/Model") as AshEnemyModel
	if model == null or model.skeleton == null:
		push_error("Bragor needs his rigged native hammer model before dress().")
		return
	var skeleton := model.skeleton
	var surface := Surface.hammered(2.4)
	var hot := StandardMaterial3D.new()
	hot.vertex_color_use_as_albedo = true
	hot.vertex_color_is_srgb = true
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var layers: Array[Node3D] = []
	var joints: Array[Node3D] = []
	for i: int in TIERS.size():
		var spec: Array = TIERS[i]
		var anchor := _upright(skeleton, spec[0])
		var layer := Node3D.new()
		layer.name = "BellPlate%d" % (i + 1)
		anchor.add_child(layer)
		var upper: float = spec[1]
		var hem: float = spec[2]
		var top_radius: float = spec[3]
		var radius: float = spec[4]
		var depth: float = spec[5]
		_layer(layer, surface, upper, hem, top_radius, radius, depth, i)
		var joint := Node3D.new()
		joint.name = "OpenSeam%d" % (i + 1)
		anchor.add_child(joint)
		var accents := Batch.new()
		# Three pairs of exposed pins around the joint. The additional pale bars lift *with* the parted shell;
		# the shape change reads even when colour and sound are absent.
		for pin: int in 6:
			var a := pin * TAU / 6.0
			var dir := Vector3(sin(a), 0, cos(a) * depth)
			var lip := dir * (radius + 0.045)
			var side := Vector3(cos(a), 0, -sin(a)) * 0.060
			var tip := lip + dir * 0.054 + Vector3.UP * (hem - 0.035)
			# A broken double clasp, not a tinted outline: from either side the two pale jaws point inward.
			for sign_value: float in [-1.0,1.0]:
				accents.limb(&"glow", lip + side * sign_value + Vector3.UP * (hem + 0.084),
					tip + side * sign_value * 0.28, 0.030, 0.018, LIGHT, 6)
			accents.box(&"glow", lip + Vector3.UP * (hem + 0.035), Vector3(0.17,0.053,0.047), JOINT, a)
		accents.commit(joint, {&"glow": hot})
		joint.hide()
		layers.append(layer)
		joints.append(joint)
	var head := _upright(skeleton, &"Head")
	var helm := Batch.new()
	helm.limb(&"stone", Vector3(0, -0.025, 0.015), Vector3(0, 0.18, 0.015), 0.142, 0.153, IRON, 12)
	helm.limb(&"stone", Vector3(0, 0.17, 0.015), Vector3(0, 0.29, 0.015), 0.154, 0.043, STEEL, 12)
	helm.box(&"stone", Vector3(0, 0.128, 0.154), Vector3(0.23, 0.042, 0.022), INNER)
	helm.box(&"stone", Vector3(0, 0.069, 0.159), Vector3(0.022, 0.152, 0.032), RIVET)
	helm.commit(head, {&"stone": surface})
	_forge_hammer(body, skeleton, surface)
	body.set_meta(CACHE, {"layers": layers, "joints": joints, "remaining": 3, "open": false})
	plates(body, 3)

static func plates(body: Node3D, remaining: int) -> void:
	if not body.has_meta(CACHE):
		return
	var costume: Dictionary = body.get_meta(CACHE)
	costume.remaining = clampi(remaining, 0, TIERS.size())
	for i: int in TIERS.size():
		(costume.layers[i] as Node3D).visible = i < int(costume.remaining)
	opening(body, bool(costume.open))

static func opening(body: Node3D, open: bool) -> void:
	if not body.has_meta(CACHE):
		return
	var costume: Dictionary = body.get_meta(CACHE)
	costume.open = open and int(costume.remaining) > 0
	for i: int in TIERS.size():
		var expose: bool = costume.open and i == int(costume.remaining) - 1
		var layer := costume.layers[i] as Node3D
		layer.position.y = 0.13 if expose else 0.0
		layer.scale = Vector3(1.075, 1.0, 1.075) if expose else Vector3.ONE
		(costume.joints[i] as Node3D).visible = expose

static func _upright(skeleton: Skeleton3D, bone: StringName) -> Node3D:
	var attachment := BoneAttachment3D.new()
	attachment.name = "BragorMount_" + String(bone)
	attachment.bone_name = String(bone)
	skeleton.add_child(attachment)
	var pivot := Node3D.new()
	attachment.add_child(pivot)
	pivot.basis = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).basis.orthonormalized().inverse()
	return pivot

static func _layer(root: Node3D, metal: Material, top: float, hem: float, r0: float, r1: float, depth: float, tier: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var studs := Batch.new()
	for i: int in SLICES:
		var a: float = TAU * i / SLICES
		var b: float = TAU * (i + 1) / SLICES
		var da := Vector3(sin(a), 0, cos(a) * depth)
		var db := Vector3(sin(b), 0, cos(b) * depth)
		var scallop_a := 0.054 * cos(4 * a + tier * 0.3)
		var scallop_b := 0.054 * cos(4 * b + tier * 0.3)
		var t0 := da * r0 + Vector3.UP * top
		var t1 := db * r0 + Vector3.UP * top
		var m0 := da * lerpf(r0, r1, 0.73) + Vector3.UP * lerpf(top, hem, 0.56)
		var m1 := db * lerpf(r0, r1, 0.73) + Vector3.UP * lerpf(top, hem, 0.56)
		var b0 := da * r1 + Vector3.UP * (hem + scallop_a)
		var b1 := db * r1 + Vector3.UP * (hem + scallop_b)
		var tint := IRON.lerp(STEEL, tier * 0.12 + (0.06 if i % 6 < 3 else 0.0))
		_quad(tool, t0, t1, m1, m0, tint)
		_quad(tool, m0, m1, b1, b0, tint.lightened(0.075))
		_quad(tool, b0, b1, b1 + Vector3.DOWN * 0.023, b0 + Vector3.DOWN * 0.023, EDGE)
		if i % 4 == 0:
			# Proud overlapping vertical panel joints give the bell a front and sides rather than a flat disk from overhead.
			studs.limb(&"stone", t0 + da * 0.003, m0 + da * 0.006, 0.014, 0.019, EDGE.darkened(0.17), 5)
			studs.limb(&"stone", m0 + da * 0.006, b0 + da * 0.005, 0.019, 0.013, EDGE.darkened(0.17), 5)
		if i % 3 == 1:
			var stub := b0.lerp(m0, 0.20)
			studs.limb(&"stone", stub - da * 0.006, stub + da * 0.030, 0.030, 0.020, RIVET, 6)
	var skin := MeshInstance3D.new()
	skin.mesh = tool.commit()
	skin.material_override = metal
	root.add_child(skin)
	studs.commit(root, {&"stone": metal})

static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, paint: Color) -> void:
	var facing := (c - a).cross(b - a).normalized()
	for at: Vector3 in [a, b, c, a, c, d]:
		tool.set_normal(facing)
		tool.set_color(paint)
		tool.add_vertex(at)

## The hammer mesh is skinned into the original rig. Match its baked right-hand grip (size .95) so the
## square shoe, links and Kagari's cosmetic whip endpoint follow the exact weapon animation.
static func _forge_hammer(body: Node3D, skeleton: Skeleton3D, metal: Material) -> void:
	var hand := BoneAttachment3D.new()
	hand.name = "RightHammerMount"
	hand.bone_name = "hand_r"
	skeleton.add_child(hand)
	var grip := Node3D.new()
	hand.add_child(grip)
	var baked := Basis.from_euler(Vector3(PI * 0.5, 0.0, PI * 0.5)) * Basis(Vector3.BACK, -PI * 0.5)
	grip.transform = Transform3D(baked.scaled_local(Vector3.ONE * 0.95), Vector3(0, 0.06, 0))
	var forge := Batch.new()
	forge.box(&"stone", Vector3(0.015, 0.92, 0), Vector3(0.62, 0.42, 0.37), IRON)
	for side: float in [-1.0, 1.0]:
		forge.box(&"stone", Vector3(side * 0.30, 0.92, 0), Vector3(0.05, 0.37, 0.33), EDGE)
		forge.box(&"stone", Vector3(side * 0.15, 0.92, 0), Vector3(0.050, 0.43, 0.38), RIVET)
	var end := Vector3(0.11,-0.66,0.12)
	for i: int in 4:
		var t := i / 3.0
		var link := Vector3(0,-0.265,0).lerp(end, t)
		link.x += sin(t * PI) * 0.10
		var across := Vector3.RIGHT if i % 2 == 0 else Vector3.BACK
		var points: Array[Vector3] = [link + Vector3.UP * 0.094, link + across * 0.055, link + Vector3.DOWN * 0.094, link - across * 0.055]
		for j: int in 4:
			forge.limb(&"stone", points[j], points[(j + 1) % 4], 0.019, 0.019, RIVET, 5)
	forge.commit(grip, {&"stone": metal})
	var tip := body.get_node_or_null("HammerChain") as Node3D
	if tip != null:
		# The route checks range to the boss, not this marker; only the drawn tip/tug uses it.
		tip.reparent(grip, false)
		tip.position = end

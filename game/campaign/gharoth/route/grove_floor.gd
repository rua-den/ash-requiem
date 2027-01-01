extends Node3D
const S := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const Socket := preload("res://game/campaign/gharoth/route/root_socket.gd")
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const Cart := preload("res://game/campaign/veyr/terrain/modules/ash_cart.glb")
const CartFamily := preload("res://game/campaign/gharoth/art/cart_family.gd")
const Terrain := preload("res://game/campaign/gharoth/art/grove_look.gd")
const RoadRepair := preload("res://game/campaign/gharoth/art/road_repair.gd")
const SideYard := preload("res://game/campaign/optional/side_yard.gd")
const CP := [Vector3(0,0,0),Vector3(0,0,-13),Vector3(0,0,-29),Vector3(0,0,-46)]
const STATION := Vector3(-3.9,0,-34)
const REPAIR := Vector3(-5,0,-28.2)
const DEMOS := {&"demo_a":Vector3(-1.4,0.8,-7.4),&"demo_b":Vector3(1.5,0.8,-8)}
## The two knots that hold the first gate of the required leg (gharoth/leg/supply_road.gd).
const GATE_ROOTS := {&"gate_w":Vector3(-4.6,0.8,46.5),&"gate_e":Vector3(4.6,0.8,46.5)}
const GATE_BITE := Vector3(0.0,0.35,45.15)
const TOW_HITCH := Vector3(0.42, 0.53, 0.0)
const TOW_WIDTH := 0.13
const TOW_MAX_SAG := 0.38
const TOW_SAG_PER_METRE := 0.20
const TOW_CURVE_STEPS := 12
const TOW_CORNERS := [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
signal struck(source: StringName)
var stage_gates: Array[StaticBody3D] = []
var repair_gate: StaticBody3D
var roots: Dictionary = {}
var roots_mat: Dictionary = {}
var cart: Node3D
var family: CartFamily
var tow: MeshInstance3D
var tracks: Dictionary = {}
var pulses: Dictionary = {}
var _t := 0.0
var _repair_art: Node3D
var _straight_tow: Mesh
var _slack_tow := ArrayMesh.new()
var _tow_bend := Vector3.ZERO

func build() -> void:
	_block("Loam",Vector3(0,-0.28,-25.5),Vector3(16,0.56,61))
	for x: int in [-1,1]: _block("Ravine"+str(x),Vector3(8.15*x,1,-25.5),Vector3(0.3,2,61))
	# No entry wall: the required leg's last gate stands at z +5.2 (gharoth/leg/supply_road.gd).
	_block("Hollow",Vector3(0,1,-56),Vector3(16,2,0.2))
	# The fallen trunk divides the rescue station from the main road. Repairing
	# its west shoulder opens the short gap; the east end is always passable.
	_block("SplitTrunk",Vector3(-1.7,0.75,-30.3),Vector3(5.6,1.5,1.3))
	repair_gate = Bars.make(self,"BrokenBridge",Vector3(-6.15,0,-30.3),3.3,0.9)
	for child: Node in repair_gate.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).hide()
	_repair_art = RoadRepair.make(self, repair_gate.position)
	for row: Array in [[-12.0,"Fork"],[-26.0,"Wheel"]]:
		stage_gates.append(Bars.make(self,row[1],Vector3(0,0,row[0]),16,1.05))
	for key: StringName in DEMOS:
		_socket(key,DEMOS[key],true)
	_socket(&"first",S.FIRST_CART+Vector3(0.8,0.7,-0.7),true)
	for key: StringName in S.ROOTS:
		_socket(key,S.ROOTS[key],key != S.HIGH)
	for key: StringName in GATE_ROOTS:
		_socket(key,GATE_ROOTS[key],true)
	for key: StringName in roots:
		var end: Vector3 = S.BOSS_HOME+Vector3.UP*1.16 if S.ROOTS.has(key) else DEMOS.get(&"demo_b") if key == &"demo_a" else Vector3(0,0.13,-11) if key == &"demo_b" else S.FIRST_CART+Vector3(1,0.12,-5)
		var start: Vector3 = roots[key].position
		if GATE_ROOTS.has(key):
			end = GATE_BITE + Vector3(start.x*0.25,0,0)
		var fiber := _link(self,start,end,0.15,Color("574c39"))
		tracks[key] = [fiber,start,end]
		pulses[key] = _orb(self,Vector3.ZERO,Vector3(0.27,0.18,0.36),Color("c0a67e"))
	cart = Cart.instantiate() as Node3D
	cart.name = "RationCart"
	add_child(cart)
	cart.hide()
	for i in 4: _orb(cart,Vector3(-0.29+i%2*0.58,0.75,-0.48+floori(i/2.0)*0.72),Vector3(0.58,0.43,0.66),Color("c0a477"))
	_link(cart,Vector3(-0.98,0.77,-0.55),Vector3(-0.90,0.87,0.85),0.07,Color("d5c5a7"))
	family = CartFamily.new()
	cart.add_child(family)
	family.dress()
	tow = _link(self,Vector3.ZERO,Vector3.FORWARD,TOW_WIDTH,Color("bb9671"))
	_straight_tow = tow.mesh
	tow.hide()
	for i in 4: _orb(self,S.COMMAND_LEDGE+Vector3(-0.42+0.28*i,0.06,0),Vector3(0.19,0.09,0.55),Color("d1c39e"))
	Terrain.dress(self)
	_watched_bypass()

## The name and lamp at the trunk's east end, and the load somebody dropped beside the road.
func _watched_bypass() -> void:
	var sack := Color("a8895c")
	var pole := Color("7a5c40")
	var blocks: Array = [
		[Vector3(7.35,0.09,-27.2),Vector3(1.9,0.11,0.11),pole],
		[Vector3(7.1,0.17,-27.55),Vector3(0.6,0.34,0.5),sack],
		[Vector3(7.65,0.11,-27.75),Vector3(0.45,0.22,0.55),sack.darkened(0.2)],
		[Vector3(1.55,0.9,-29.55),Vector3(0.16,1.8,0.16),pole],
		[Vector3(1.55,1.85,-29.55),Vector3(0.24,0.26,0.24),Color("e0b36a")],
	]
	SideYard.build(self,Rect2(),Vector2.ZERO,"WATCHED BYPASS",Vector3(2.6,2.2,-29.6),
		Color.BLACK,Color.BLACK,Color("e0b36a"),blocks)

func _block(id: String, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = id
	add_child(body)
	body.position = at
	var coll := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	coll.shape = shape
	body.add_child(coll)
	var box := BoxMesh.new()
	box.size = size
	body.add_child(AshGardenShape.instance(box,AshGardenShape.material(Color("5a5545"))))

func _socket(id: StringName, at: Vector3, melee: bool) -> void:
	var node := Node3D.new()
	add_child(node)
	node.name = id
	node.position = at
	roots[id] = node
	var pod := _orb(node,Vector3.ZERO,Vector3(0.8,0.98,0.72),Color("c9895b"))
	roots_mat[id] = pod
	for i in 3:
		var p := Vector3(cos(i*2.1)*0.36,-0.25,sin(i*2.1)*0.36)
		_link(node,p*2.4+Vector3.DOWN*0.23,p,0.11,Color("685b4b"))
	if not melee: return
	var receiver := Socket.new()
	receiver.receiver_id = 81001+roots.size()
	receiver.team_id = 2
	receiver.source = id
	receiver.name = "HitReceiver"
	node.add_child(receiver)
	receiver.touched.connect(func(source: StringName) -> void: struck.emit(source))
	var zone := Hurtbox.new()
	zone.collision_layer = 16
	zone.collision_mask = 0
	node.add_child(zone)
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.76
	col.shape = shape
	zone.add_child(col)

func active(id: StringName,on: bool) -> void:
	var node: Node3D = roots[id]
	node.visible = on
	var socket := node.get_node_or_null("HitReceiver")
	if socket != null: socket.enabled = on
	tracks[id][0].visible = on
	pulses[id].visible = on

## Called alongside authored gate state, so a cold entry and a live repair agree.
func sync_road(repaired: bool, rescued: bool) -> void:
	RoadRepair.sync(_repair_art, repaired, rescued)

func demo_pulse(id: StringName, lit: bool) -> void:
	roots_mat[id].scale = Vector3(0.96,1.21,0.88) if lit else Vector3(0.50,0.56,0.49)
	pulses[id].visible = lit and roots[id].visible

func flow_phase() -> float: return fposmod(_t,1.0)

func tick(delta: float) -> void:
	_t += delta*0.8
	for key: StringName in pulses:
		if pulses[key].visible:
			var row: Array = tracks[key]
			pulses[key].position = (row[1] as Vector3).lerp(row[2],flow_phase())

func show_cart(at: Vector3, attached: Variant = null, bowl_returned := false, tow_slack := false) -> void:
	cart.show()
	cart.position = at
	family.present(attached is Vector3,bowl_returned)
	tow.visible = attached is Vector3
	if not tow.visible:
		tow.mesh = _straight_tow
		return
	var hitch := at + TOW_HITCH
	_stretch(tow, hitch, attached, TOW_WIDTH)
	if tow_slack:
		_curve_tow(hitch, attached)
	else:
		tow.mesh = _straight_tow

func _curve_tow(start: Vector3, end: Vector3) -> void:
	var span := Vector2(end.x - start.x, end.z - start.z).length()
	# Reserve a full tow width above the flat loam even at the lower endpoint.
	var clearance := maxf(0.0, minf(start.y, end.y) - TOW_WIDTH)
	var depth := minf(TOW_MAX_SAG, minf(TOW_SAG_PER_METRE * span, clearance))
	if is_zero_approx(depth):
		tow.mesh = _straight_tow
		return
	# Keep the straight tow's transform and both end faces. Bend the
	# connected rings vertically between them, in the tow's local space.
	var bend := tow.basis.inverse() * (Vector3.DOWN * depth)
	if not bend.is_equal_approx(_tow_bend):
		_tow_bend = bend
		var vertices := PackedVector3Array()
		var indices := PackedInt32Array([0, 2, 1, 0, 3, 2])
		for ring: int in TOW_CURVE_STEPS + 1:
			var along := float(ring) / TOW_CURVE_STEPS
			var center := Vector3(0, 0, 0.5 - along) + bend * (4.0 * along * (1.0 - along))
			for corner: Vector2 in TOW_CORNERS:
				vertices.append(center + Vector3(corner.x, corner.y, 0))
		for ring: int in TOW_CURVE_STEPS:
			for side: int in TOW_CORNERS.size():
				var a := ring * TOW_CORNERS.size() + side
				var b := ring * TOW_CORNERS.size() + (side + 1) % TOW_CORNERS.size()
				var c := a + TOW_CORNERS.size()
				var d := b + TOW_CORNERS.size()
				indices.append_array([a, b, c, b, d, c])
		var last := vertices.size() - TOW_CORNERS.size()
		indices.append_array([last, last + 1, last + 2, last, last + 2, last + 3])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_INDEX] = indices
		_slack_tow.clear_surfaces()
		_slack_tow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	tow.mesh = _slack_tow

func _orb(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var orb := SphereMesh.new()
	orb.radial_segments = 10
	orb.rings = 4
	var view := AshGardenShape.instance(orb,AshGardenShape.material(tint))
	parent.add_child(view)
	view.position = at
	view.scale = size
	return view

func _link(parent: Node3D,a: Vector3,b: Vector3,width: float,tint: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var view := AshGardenShape.instance(box,AshGardenShape.material(tint))
	parent.add_child(view)
	_stretch(view,a,b,width)
	return view

func _stretch(view: MeshInstance3D,a: Vector3,b: Vector3,w: float) -> void:
	var d := b-a
	view.position = (a+b)*0.5
	if d.length_squared() > 0.00001:
		view.basis = Basis.looking_at(d.normalized(),Vector3.RIGHT if absf(d.normalized().y) > 0.98 else Vector3.UP).scaled_local(Vector3(w,w,d.length()))

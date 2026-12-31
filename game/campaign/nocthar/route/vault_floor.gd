extends Node3D
## Fixtures, case, balcony, separate column lanes; no hidden passage through an optional letter.
const Plan := preload("res://game/campaign/nocthar/logic/vault_plan.gd")
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const Look := preload("res://game/campaign/nocthar/art/vault_look.gd")
const Archive := preload("res://game/campaign/nocthar/art/archive_kit.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const SideYard := preload("res://game/campaign/optional/side_yard.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
# The one relocated west gallery pier creates an optional change of eye-line;
# the original ten hulls, two approaches, and station remain unchanged.
const GALLERY_WEST_PIER := Vector3(-0.8,1.4,-18.0)
const CP := [Vector3(0,0,0),Vector3(0,0,-12.8),Plan.LAST_LIFT,Plan.CASE_POINT+Vector3(0,0,2.6),Plan.CASE_POINT]
var gates: Array[StaticBody3D] = []
var case_node: Node3D
var lid: Node3D
var sword: Node3D
var papers: Node3D
var shutters: Array[MeshInstance3D] = []
var demo_trace: Node3D
var optional_note: Node3D

func build() -> void:
	_solid("Slate",Vector3(0,-0.25,-24.6),Vector3(16,0.5,59.2))
	_solid("Side-1",Vector3(-8.2,1,-24.5),Vector3(0.4,2,59.0))
	# The east wall opens once, into the watch alcove.
	_side("Side1",5.0,Posts.VAULT_MOUTH.y)
	_side("Side1Far",Posts.VAULT_MOUTH.x,-54.0)
	_watch_alcove()
	_solid("Rear",Vector3(0,1,5),Vector3(16,2,0.3))
	_solid("Apse",Vector3(0,1,-54),Vector3(16,2,0.3))
	for x: int in [-1,1]:
		for z: float in [-11.8,-18.0,-25.5,-34.0,-46.8]:
			var at := GALLERY_WEST_PIER if x < 0 and z == -18.0 else Vector3(x*5.8,1.4,z)
			_solid("Pier",at,Vector3(0.7,2.8,0.85))
	var amber := Archive.amber()
	for spot: Vector3 in [Plan.LAMP_HALL+Vector3(-1.2,0,0),Plan.COLUMNS+Vector3(-4.6,0,1),Plan.LAST_LIFT+Vector3(4.5,0,-1),Plan.STATION_CENTER+Vector3(-4.9,0,-3),Plan.STATION_CENTER+Vector3(4.9,0,-3)]:
		shutters.append(Archive.moving_glass(self,spot,amber))
	for row: Array in [[-12.1,"HallGrate"],[-28.0,"LiftGrate"]]:
		gates.append(Bars.make(self,row[1],Vector3(0,0,row[0]),16,1.1))
	# Slab, wax, broken blade and lid are all physical world-space shapes; the
	# case exists as evidence, not something sword damage or a skip can reward.
	case_node = Node3D.new()
	case_node.name = "PinnedCourierCase"
	add_child(case_node)
	case_node.position = Plan.CASE_POINT
	lid = Node3D.new()
	lid.name = "DispatchLid"
	case_node.add_child(lid)
	lid.position = Vector3(0,0.62,-0.4)
	sword = Node3D.new()
	sword.name = "PinnedDagger"
	lid.add_child(sword)
	sword.position = Vector3(-0.38,0.085,0.67)
	sword.rotation = Vector3(0.11,0.25,-0.39)
	papers = Node3D.new()
	papers.name = "SealedPetitions"
	case_node.add_child(papers)
	Archive.courier(case_node,lid,sword,papers)
	papers.hide()
	optional_note = Node3D.new()
	add_child(optional_note)
	optional_note.position = Plan.BALCONY
	box(optional_note,Vector3(0,0.53,0),Vector3(1,1,0.70),Color("57504b"))
	box(optional_note,Vector3(0,1.07,0),Vector3(0.45,0.052,0.23),Color("d0bea0"))
	# Three lamp shadows deceivingly point the same way, but just one pushes a tail of dust.
	demo_trace = Node3D.new()
	add_child(demo_trace)
	demo_trace.position = Plan.LAMP_HALL+Vector3(0.7,0,-1.5)
	for i in 3: box(self,Plan.LAMP_HALL+Vector3(i-1,0.033,-0.7),Vector3(0.22,0.026,1.3),Color("34323b")).rotation.y=0.22
	heel_marks(demo_trace)
	demo_trace.hide()
	Look.dress(self)
	Archive.dress(self,shutters)

func _side(id: String,near: float,far: float) -> void:
	_solid(id,Vector3(8.2,1,(near+far)*0.5),Vector3(0.4,2,near-far))

## The watch's stool and lamp stand, and the chalk tally nobody closed.
func _watch_alcove() -> void:
	var oak := Color("5a443c")
	var chalk := Color("d9d2c4")
	var blocks: Array = [
		[Vector3(15.45,1.0,-16.6),Vector3(0.1,1.1,1.9),Color("2d2a30")],
		[Vector3(13.9,0.26,-12.6),Vector3(0.55,0.5,0.55),oak],
		[Vector3(14.9,0.6,-12.6),Vector3(0.14,1.2,0.14),oak],
		[Vector3(14.9,1.3,-12.6),Vector3(0.28,0.3,0.28),Color("d99a4e")],
	]
	for i: int in 7:
		blocks.append([Vector3(15.38,1.15 if i<5 else 0.95,-17.3+i*0.22),Vector3(0.03,0.45 if i<5 else 0.16,0.055),chalk])
	SideYard.build(self,Posts.VAULT_ALCOVE,Posts.VAULT_MOUTH,"WATCH ALCOVE",Vector3(8.7,2.3,-17.0),
		Color("4a424c"),Color("5d525a"),Color("e2a352"),blocks)

func _solid(id: String,at: Vector3,size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = id
	add_child(body,true)
	body.position = at
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	box(body,Vector3.ZERO,size,Color("484554"))

static func box(parent: Node3D,at: Vector3,size: Vector3,tint: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var view := AshGardenShape.instance(mesh,AshGardenShape.material(tint))
	parent.add_child(view)
	view.position = at
	return view

static func heel_marks(root: Node3D) -> void:
	# Broken horseshoe lips and a dark heel bed survive both the oblique camera
	# and Low effects. The projections still have only their shared silhouettes.
	var b := Batch.new()
	var ash := Color("b9a989")
	for i in 3:
		var p := Vector3(0.18 if i % 2 == 0 else -0.18, 0.035, 0.19 + i * 0.37)
		b.box(&"base", p, Vector3(0.30, 0.049, 0.34), Color("2b252a"))
		b.limb(&"base", p + Vector3(0.14, 0.05, -0.15), p + Vector3(0.17, 0.057, 0.08), 0.052, 0.078, ash, 5)
		b.limb(&"base", p + Vector3(0.17, 0.057, 0.08), p + Vector3(0.07, 0.052, 0.21), 0.078, 0.068, ash, 5)
		b.limb(&"base", p + Vector3(0.07, 0.052, 0.21), p + Vector3(-0.12, 0.036, 0.17), 0.068, 0.035, ash, 5)
		b.box(&"base", p + Vector3(-0.17, 0.028, 0.027), Vector3(0.071, 0.045, 0.13), ash.darkened(0.17), 0.35)
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.vertex_color_use_as_albedo = true
	surface.vertex_color_is_srgb = true
	b.commit(root, {&"base": surface})

func light(fraction: float) -> void:
	Look.light(self,fraction)
	for pane in shutters: pane.scale = Vector3(1,clampf(fraction,0.08,1.0),1)
func open_case() -> void:
	lid.rotation.x = -1.42
	# The real pin remains in the existing hinged lid as it rises away from the treaties.
	papers.show()

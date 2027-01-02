extends SceneTree
## Rebuild only the three chapter-I husk meshes. Original Veyr geometry in
## skeleton rest space; retain just the native hand-held weapon from each bake.
## godot --headless --path . --script res://tests/tools/authoring/bake_veyr_husks.gd
const ROOT := "res://game/campaign/veyr/art/"
const BASE := "res://game/enemy/models/baked/"
const ROLES := {"watch": "guard", "weir": "shield", "kiln": "hammer"}
const CHAR := Color("#303c40")
const JOINT := Color("#526563")
const BONE := Color("#c0b69b")
const PALE := Color("#e3d7b1")
const ASH := Color("#847f70")
const RIDGE := Color("#414d53")
const GLEAM := Color("#baddd1")

var _rig: Skeleton3D
var _skin: Skin
var _st: SurfaceTool
var _role: String
var _mass: float
var _weapon_faces: int

func _initialize() -> void:
	for role: String in ROLES:
		var source := (load(BASE + String(ROLES[role]) + ".scn") as PackedScene).instantiate()
		_rig = source.find_child("Skeleton3D", true, false) as Skeleton3D
		var original := _rig.get_node("Body") as MeshInstance3D
		_skin = original.skin
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_role = role
		_mass = 1.28 if role == "kiln" else (1.12 if role == "weir" else 1.0)
		_weapon_faces = 0
		_keep_weapon(original.mesh)
		if _weapon_faces == 0:
			printerr("No native right-hand weapon for " + role)
			source.free(); quit(1); return
		_trunk()
		_limbs()
		_skull()
		_st.index()
		var mesh := _st.commit()
		mesh.resource_name = "Veyr %s husk" % role
		var path := ROOT + role + "_husk.res"
		var error := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("VEYR_HUSK ", role, " retained weapon faces=", _weapon_faces, " surface=", mesh.get_surface_count(),
			" vertices=", mesh.surface_get_array_len(0), " bounds=", mesh.get_aabb(), " save=", error)
		source.free()
		if error != OK:
			quit(1); return
	quit(0)

func _at(b: StringName) -> Vector3:
	return _rig.get_bone_global_rest(_rig.find_bone(b)).origin

## This three-part signature is shared by the baked sword and maul, but not the
## guard's cosmetic buckler, body, vambrace or original head. Preserve all
## triangle positions, normals, palette, finish, UVs, winding and hand bind.
func _keep_weapon(mesh: Mesh) -> void:
	for surface in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(surface)
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var binds: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var finish: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		for face in range(0, index.size(), 3):
			var keep := true
			for k in 3:
				var i := index[face+k]
				keep = keep and _skin.get_bind_name(binds[i*4]) == &"hand_r" and weights[i*4] > .999 \
					and colors[i].a < .5 and absf(finish[i].y - .4) < .001
			if keep:
				for k in 3:
					var i := index[face+k]
					_vertex(a[Mesh.ARRAY_VERTEX][i], a[Mesh.ARRAY_NORMAL][i], binds[i*4], colors[i], a[Mesh.ARRAY_TEX_UV][i], finish[i])
				_weapon_faces += 1

func _vertex(p: Vector3, n: Vector3, bind: int, color: Color, uv: Vector2, finish: Vector2) -> void:
	_st.set_normal(n)
	_st.set_color(color)
	_st.set_uv(uv)
	_st.set_uv2(finish)
	_st.set_bones(PackedInt32Array([bind, 0, 0, 0]))
	_st.set_weights(PackedFloat32Array([1, 0, 0, 0]))
	_st.add_vertex(p)

func _face(a: Vector3, b: Vector3, c: Vector3, center: Vector3, bind: int, tint: Color, lit: float) -> void:
	var normal := (b-a).cross(c-a)
	if normal.length_squared() < .0000000001: return
	normal = normal.normalized()
	if normal.dot((a+b+c)/3.0 - center) < 0.0:
		var swap := b; b = c; c = swap
		normal = -normal
	var dye := tint.srgb_to_linear()
	dye.a = .22  # existing enemy shader's solid-vertex contract; never a texture
	for point: Vector3 in [a, c, b]: # outward normals; Godot front faces wind clockwise
		_vertex(point, normal, bind, dye, Vector2(lit, 0), Vector2(.12, .72))

## A faceted, smoothly bending shaft with a different radius at every ring.
## Taper to actual points. Junctions sit at the native joint and follow its clip.
func _tube(bone: StringName, points: Array, widths: Array, tint: Color, depth := 1.0,
		sides := 7, lit := .03, tip := Color.TRANSPARENT) -> void:
	var bind := _rig.find_bone(bone)
	assert(bind >= 0 and _skin.get_bind_name(bind) == bone)
	var rings: Array[PackedVector3Array] = []
	for i in points.size():
		var delta: Vector3 = points[mini(i+1,points.size()-1)] - points[maxi(i-1,0)]
		var axis := delta.normalized()
		var side := Vector3.RIGHT.slide(axis)
		if side.length_squared() < .1: side = Vector3.BACK.slide(axis)
		side = side.normalized()
		# Keep ring correspondence through a bend rather than flipping at a corner.
		if i > 0 and side.dot(rings[i-1][0] - Vector3(points[i-1])) < 0.0: side = -side
		var second := side.cross(axis).normalized()
		var ring := PackedVector3Array()
		for j in sides:
			var theta := TAU * j / sides
			ring.append(Vector3(points[i]) + float(widths[i]) * (side*cos(theta) + second*depth*sin(theta)))
		rings.append(ring)
	for i in points.size()-1:
		var color := tint if tip.a == 0.0 else tint.lerp(tip, float(i)/maxf(points.size()-2,1))
		var center: Vector3 = (Vector3(points[i])+Vector3(points[i+1]))*.5
		for j in sides:
			var k := (j+1)%sides
			_face(rings[i][j],rings[i+1][j],rings[i+1][k],center,bind,color,lit)
			_face(rings[i][j],rings[i+1][k],rings[i][k],center,bind,color,lit)
	# Close flat socket ends (bones may separate when a shield arm folds).
	for j in range(1,sides-1):
		_face(rings[0][0], rings[0][j], rings[0][j+1], points[1], bind, tint, lit)
		_face(rings[-1][0], rings[-1][j], rings[-1][j+1], points[-2], bind, tint if tip.a == 0.0 else tip, lit)

func _trunk() -> void:
	var hip := _at(&"pelvis")
	_tube(&"pelvis", [hip+Vector3(0,-.12,.02),hip,hip+Vector3(0,.10,-.025)],
		[.10,.17*_mass,.08],ASH,.61)
	# Separate spine links, not an opaque human tunic. Daylight passes between the ribs.
	for part: StringName in [&"spine_01",&"spine_02",&"spine_03",&"neck_01"]:
		var h := _at(part)
		_tube(part,[h+Vector3(0,-.055,-.062),h+Vector3(0,.02,-.07),h+Vector3(0,.105,-.067)],
			[.052,.071,.047],JOINT,.88)
	for i in 3:
		var bone: StringName = [&"spine_02",&"spine_03",&"spine_03"][i]
		var y := 1.20 + .104*i
		var w: float = (.145 + .055*i) * _mass
		for s: float in [-1.0,1.0]:
			_tube(bone,[Vector3(s*.025,y+.038,-.08),Vector3(s*w*.76,y+.052,-.102),
				Vector3(s*w,y+.017,.001),Vector3(s*w*.80,y-.013,.132),
				Vector3(s*.044,y-.037,.171)], [.036,.045,.049,.036,.012],BONE,1.0,6,.04,PALE)
	# An inset dark seam, not an imitation HP/status light.
	_tube(&"spine_03",[Vector3(0,1.215,.145),Vector3(0,1.31,.167),Vector3(0,1.436,.136)],
		[.025,.038,.023],CHAR,.72,6)
	for s: float in [-1.0,1.0]:
		var shoulder := StringName("upperarm_l" if s>0 else "upperarm_r")
		var p := _at(shoulder)
		_tube(shoulder,[p+Vector3(-s*.09,-.04,-.045),p+Vector3(s*.032,.025,-.075),
			p+Vector3(s*.15*_mass,.036,-.13),p+Vector3(s*(.215 if _role=="kiln" else .152),.10,-.18)],
			[.04,.117*_mass,.073,.006],ASH,.88,7,.04,BONE)

func _limbs() -> void:
	for s: float in [-1.0,1.0]:
		var side := "_l" if s>0 else "_r"
		var upper := StringName("upperarm"+side); var fore := StringName("lowerarm"+side); var hand := StringName("hand"+side)
		var thigh := StringName("thigh"+side); var shin := StringName("calf"+side); var foot := StringName("foot"+side)
		var a := _at(upper); var b := _at(fore); var c := _at(hand)
		_tube(upper,[a,a.lerp(b,.32)+Vector3(0,-.012,.013),b],
			[.076*_mass,.076*_mass,.048],BONE,.82,7)
		_tube(fore,[b,b.lerp(c,.38)+Vector3(0,.008,-.015),c],[.079*_mass,.059*_mass,.032],ASH,.84,7,.04,BONE)
		_tube(fore,[b+Vector3(0,.018,.032),b.lerp(c,.54)+Vector3(0,.025,.034),c],[.024,.025,.018],PALE,.8,5)
		_tube(hand,[c+Vector3(-s*.025,0,0),c+Vector3(s*.065,.005,.003),c+Vector3(s*.119,-.012,.016)],
			[.032,.053,.025],BONE,.74,7)
		for j in 3:
			var z := float(j-1)*.031
			_tube(hand,[c+Vector3(s*.07,0,z),c+Vector3(s*(.145+.02*(1-absi(j-1))),-.006,z*1.22),
				c+Vector3(s*.16,-.059,z*1.30+.011)], [.018,.016,.001],PALE,.9,5)
		var h := _at(thigh); var k := _at(shin); var f := _at(foot)
		_tube(thigh,[h,h.lerp(k,.27)+Vector3(s*.025,0,-.025),h.lerp(k,.70),k],
			[.076,.096*_mass,.056,.05],ASH,.85,7,.03,BONE)
		_tube(shin,[k+Vector3(0,.026,0),k+Vector3(s*.012,-.04,.023),k.lerp(f,.63)+Vector3(s*.015,0,-.045),f],
			[.051,.073*_mass,.047,.037],BONE,.78,7)
		_tube(shin,[k+Vector3(s*.014,-.015,-.022),k+Vector3(s*.023,-.126,-.084),k+Vector3(s*.025,-.200,-.120)],
			[.033,.035,.001],RIDGE,.8,6,.025,ASH)
		_tube(foot,[f+Vector3(0,.01,-.040),f+Vector3(0,.002,.038),f+Vector3(0,-.01,.084)],
			[.048,.073,.051],CHAR,.74)
		for j: float in [-1.0,1.0]:
			_tube(foot,[f+Vector3(j*.025,-.001,.028),f+Vector3(j*.04,-.017,.084),f+Vector3(j*.055,-.030,.176)],
				[.035,.040,.003],ASH,.71,6,.025,BONE)

func _skull() -> void:
	var h := _at(&"Head")
	var p := h + Vector3(0,.105,.057)
	# Long cleft muzzle, black eye sockets under an overhanging bone brow, split tusks.
	_tube(&"Head",[p+Vector3(0,.035,-.150),p+Vector3(0,.042,-.045),p+Vector3(0,.018,.065),p+Vector3(0,-.026,.18)],
		[.085,.137,.122,.066],CHAR,.78,8)
	_tube(&"Head",[p+Vector3(0,.075,-.133),p+Vector3(0,.104,-.036),p+Vector3(0,.072,.095),p+Vector3(0,.009,.228)],
		[.058,.136,.083,.017],PALE,.55,7,.05,BONE)
	for s: float in [-1.0,1.0]:
		_tube(&"Head",[p+Vector3(s*.043,.081,.110),p+Vector3(s*.112,.072,.045),p+Vector3(s*.141,.036,-.041)],
			[.025,.052,.029],BONE,.72,6)
		_tube(&"Head",[p+Vector3(s*.059,.038,.123),p+Vector3(s*.096,.042,.093),p+Vector3(s*.126,.038,.059)],
			[.006,.014,.004],GLEAM,.72,5,.56)
		_tube(&"Head",[p+Vector3(s*.128,.017,-.016),p+Vector3(s*.113,-.022,.065),
			p+Vector3(s*.097,-.081,.131),p+Vector3(s*.075,-.116,.182)],
			[.035,.047,.025,.001],BONE,.77,6,.035,PALE)
		var horn: Array
		var width: Array
		if _role == "watch": # broken-crescent crown, swept back in profile
			horn = [h+Vector3(s*.094,.188,-.025),h+Vector3(s*.183,.243,-.048),h+Vector3(s*.306,.263,-.091),
				h+Vector3(s*.383,.324,-.142),h+Vector3(s*(.402 if s>0 else .372),.397 if s>0 else .365,-.191)]
			width=[.076,.084,.061,.031,.002]
		elif _role == "weir": # tall hooked tines remain visible above the tower shield
			horn = [h+Vector3(s*.104,.185,-.033),h+Vector3(s*.215,.23,-.071),
				h+Vector3(s*.287,.322,-.06),h+Vector3(s*.269,.403,.012),h+Vector3(s*.229,.412,.079)]
			width=[.081,.093,.063,.032,.002]
		else: # wide, descending ram curls counterbalance the broad maul
			horn = [h+Vector3(s*.088,.204,-.05),h+Vector3(s*.225,.272,-.085),h+Vector3(s*.363,.258,-.045),
				h+Vector3(s*.412,.180,.064),h+Vector3(s*.370,.117,.149),h+Vector3(s*.300,.132,.181)]
			width=[.084,.108,.100,.072,.039,.002]
		_tube(&"Head",horn,width,RIDGE,.90,8,.035,PALE)

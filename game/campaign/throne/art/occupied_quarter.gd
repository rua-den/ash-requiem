extends RefCounted
## The original ten lit panes belong to an occupied terrace, not a bright sign on a bracket.
## The city-facing cutaway is a single, collision-free relief built away from the combat lane.
const Batch:=preload("res://game/campaign/garden/art/garden_batch.gd")
const OLD_STONE:=preload("res://game/campaign/throne/art/quarter_masonry.gdshader")
const WALL:=Color("817269")
const PLINTH:=Color("625864")
const LIMESTONE:=Color("a39182")
const SLATE:=Color("42505c")
const PATINA:=Color("59736f")
const LEDGE:=Color("9a8775")
const RECESS:=Color("34353d")

static func build(frame:Node3D)->void:
	var b:=Batch.new()
	# Face of two inhabited houses. The ten real opaque panes, already in front at z=+0.13,
	# aren't copied, enlarged or moved. A party wall, roof pitch and stepped lower wall
	# turn the former isolated rectangle into the front of the settlement.
	b.box(&"stone",Vector3(0,-1.63,-0.49),Vector3(2.48,3.07,1.10),PLINTH)
	for i in 6:
		var y:float=-0.48-i*0.43
		b.box(&"stone",Vector3(0,y,0.061),Vector3(2.49,0.048,0.080),WALL)
		for k in 3:
			var x:float=-0.92+k*0.78+(0.30 if i%2 else 0.0)
			b.box(&"stone",Vector3(x,y-0.22,0.049),Vector3(0.022,0.39,0.047),RECESS)
	_house(b,-0.57,0.89,-0.57,1.18,1.04,1.18,0.59,SLATE)
	_house(b, 0.62,1.04,-0.62,1.23,1.32,1.33,0.72,PATINA.darkened(0.2))
	for x:float in [-1.15,-0.21,1.21]:
		b.box(&"stone",Vector3(x,-0.48,0.105),Vector3(0.09,2.58,0.11),LIMESTONE)
	b.box(&"stone",Vector3(0,-0.35,0.11),Vector3(2.52,0.11,0.19),LEDGE)
	# A continuation of streets rather than a self-contained decorative frame. Everything
	# beside the occupied ten windows is unlit: the inhabited facade remains unmistakable.
	var blocks:Array[Vector4]=[Vector4(-1.64,0.52,-1.02,1.02),Vector4(1.75,0.76,-0.51,1.05),
		Vector4(2.77,1.05,-0.88,1.24),Vector4(3.92,0.59,-0.59,1.04),Vector4(5.03,0.42,-0.86,1.24),
		Vector4(-1.00,0.76,-2.57,1.21),Vector4(0.29,1.19,-2.73,1.37),Vector4(1.58,1.11,-2.57,1.12),
		Vector4(2.62,1.53,-2.99,1.15),Vector4(4.06,1.08,-2.56,1.28)]
	for i in blocks.size():
		var q:=blocks[i]
		_house(b,q.x,q.y,q.z,q.w,1.15+0.18*(i%3),2.36,0.48+0.11*(i%3),[SLATE,PATINA.darkened(0.26),Color("665852")][i%3])
		if i in [0,3,7]: _flue(b,q.x-0.24,q.y+0.30,q.z-0.24)
	# Stepped retaining terrace visible below the houses, visually bonded to the court wall.
	for j in 5:
		var x:float=0.94+j*0.98
		b.box(&"stone",Vector3(x,-2.85,-0.38),Vector3(0.99,4.14,1.07),PLINTH.lerp(WALL,(j%3)*0.15))
		b.box(&"stone",Vector3(x,-0.81,-0.36),Vector3(1.01,0.12,1.12),LEDGE.darkened(0.22))
	# The inhabited facade is retained by a masonry pier which drops into the lower terraces.
	b.box(&"stone", Vector3(1.72, -5.6, -1.62), Vector3(7.05, 4.68, 3.96), PLINTH)
	b.box(&"stone", Vector3(1.72, -4.62, 0.34), Vector3(7.29, 0.17, 0.20), LEDGE.darkened(0.25))
	for x: float in [-1.2, 0.7, 2.7, 4.7]:
		b.box(&"stone", Vector3(x, -5.57, 0.25), Vector3(0.44, 4.28, 0.44), LIMESTONE.darkened(0.27))
		b.box(&"stone", Vector3(x, -3.41, 0.22), Vector3(0.62, 0.22, 0.56), LEDGE)
	# Two independent silhouettes: clustered chimneys, then the square watch bell and gutter.
	_flue(b,-0.98,1.23,-0.90)
	_flue(b,-0.69,1.08,-0.95)
	_belfry(b,Vector3(3.62,-1.17,-3.55))
	var masonry:=ShaderMaterial.new()
	masonry.shader=OLD_STONE
	b.commit(frame,{&"stone":masonry})

static func _house(b:RefCounted,x:float,eave:float,z:float,w:float,d:float,h:float,pitch:float,color:Color)->void:
	var center:=Vector3(x,eave-h*0.5,z)
	b.box(&"stone",center,Vector3(w,h,d),WALL)
	b.box(&"stone",Vector3(x,eave-0.09,z),Vector3(w+0.09,0.12,d+0.09),LIMESTONE)
	# Hipped slate roof; near and far planes differ in value while the ridge uses a capped coping.
	var ex:=w*0.54;var ez:=d*0.55;var a:=Vector3(x,eave,z)
	var c:=PackedVector3Array([Vector3(-ex*0.80,pitch,0.04),Vector3(ex*0.80,pitch,0.04),Vector3(ex*0.80,pitch,-0.04),Vector3(-ex*0.80,pitch,-0.04),Vector3(-ex,0,ez),Vector3(ex,0,ez),Vector3(ex,0,-ez),Vector3(-ex,0,-ez)])
	for i in c.size():c[i]+=a
	b.prism(&"stone",c,color)
	b.box(&"stone",a+Vector3.UP*(pitch+0.02),Vector3(w*0.91,0.055,0.12),LEDGE.darkened(0.23))
	# Openings in these unlit homes are narrow, recessed, and never emissive.
	if absf(x)>1.30:
		for sign_x:int in [-1,1]:
			b.box(&"stone",Vector3(x+w*0.20*sign_x,eave-0.38,z+d*0.50),Vector3(0.115,0.34,0.05),RECESS)

static func _flue(b:RefCounted,x:float,y:float,z:float)->void:
	b.box(&"stone",Vector3(x,y+0.21,z),Vector3(0.18,0.51,0.20),WALL.darkened(0.10))
	b.box(&"stone",Vector3(x,y+0.48,z),Vector3(0.25,0.075,0.26),LEDGE)

static func _belfry(b:RefCounted,a:Vector3)->void:
	b.box(&"stone",a+Vector3.UP*1.55,Vector3(1.05,3.12,0.97),WALL.darkened(0.08))
	b.box(&"stone",a+Vector3.UP*3.12,Vector3(1.20,0.15,1.13),LIMESTONE)
	for x:float in [-0.40,0.40]:
		for z:float in [-0.38,0.38]:
			b.box(&"stone",a+Vector3(x,3.58,z),Vector3(0.17,0.93,0.17),WALL)
	var roof: Vector3 = a + Vector3.UP * 3.95
	var corners := PackedVector3Array()
	for level: Vector2 in [Vector2(0.04, 1.92), Vector2(0.68, 0.0)]:
		for p: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			corners.append(roof + Vector3(p.x * level.x, level.y, p.y * level.x))
	b.prism(&"stone", corners, PATINA.darkened(0.14))
	b.box(&"stone", roof + Vector3.UP * 1.94, Vector3(0.06, 0.22, 0.06), LEDGE)

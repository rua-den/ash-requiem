extends SmokeBase
## Render-contract checks only. A separate input journey must prove that the caller uses real punish windows.
const Look := preload("res://game/campaign/nerissa/art/nerissa_look.gd")
const Lake := preload("res://game/campaign/nerissa/art/lake_look.gd")
const ELITE := preload("res://game/enemy/elite.tscn")
const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")

func _run() -> void:
	var shore := Node3D.new()
	root.add_child(shore)
	var placeholders: Array[MeshInstance3D] = []
	for label: String in ["Shale", "DryFooting"]:
		var slab := Node3D.new()
		slab.name = label
		shore.add_child(slab)
		var preview := MeshInstance3D.new()
		preview.mesh = BoxMesh.new()
		slab.add_child(preview)
		placeholders.append(preview)
	Lake.dress(shore)
	Lake.dress(shore)
	var scenery := shore.get_node("DrownedShoreArt") as Node3D
	_check(shore.get_child_count()==3 and scenery.find_children("*","CollisionObject3D",true,false).is_empty(), "one lake, no cosmetic collision")
	var shoreline := placeholders[0].material_override as ShaderMaterial
	var footing := placeholders[1].material_override as ShaderMaterial
	_check(shoreline.shader == footing.shader and shoreline != footing
		and shoreline.get_shader_parameter("dry_stone") == false and footing.get_shader_parameter("dry_stone") == true,
		"shoreline keeps its wet transition while the authored footing remains dry")
	# Here the same local light travels with a player as in Garden/Morthis,
	# never the arena camera, any receiver, or the hidden keeper.
	var hero_light := scenery.get_node_or_null("LakeHeroLight") as HeroLight
	_check(hero_light != null and hero_light.get_child_count()==2, "one chapter-local fill/rim rig")
	var fill: OmniLight3D = hero_light.get_node("Fill")
	var rim: OmniLight3D = hero_light.get_node("Rim")
	_check(not fill.shadow_enabled and not rim.shadow_enabled and fill.omni_range<=4.6 and rim.omni_range<=4.2,
		"only bounded non-shadow player lights, no extra global environment")
	var test_hero := Node3D.new()
	root.add_child(test_hero)
	test_hero.position = Vector3(0,0.9,-11)
	test_hero.reset_physics_interpolation()
	hero_light.follow(test_hero)
	hero_light._process(0.0)
	var start_fill := fill.global_position
	test_hero.position += Vector3(2.4,0,-1.3)
	test_hero.reset_physics_interpolation()
	await process_frame
	hero_light._process(0.0)
	_check(hero_light.body()==test_hero and fill.global_position.distance_to(start_fill)>1.0 and hero_light.visible,
		"camera-relative fill follows actual test target")
	var facade := scenery.get_node("HalfSunkenFacade").get_child(0) as MeshInstance3D
	var facade_bounds: AABB = facade.global_transform * facade.get_aabb()
	_check(facade_bounds.end.x < -8.0 and facade_bounds.position.y < -0.51 and facade_bounds.end.y > 2.8,
		"the façade rises out of the water behind the bank")
	var shelves := scenery.get_node("RecededTideShelves")
	for ledge: Node in shelves.get_children():
		var slab := ledge as MeshInstance3D
		var positions: PackedVector3Array = slab.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var clear: bool = true
		for at: Vector3 in positions:
			clear = clear and at.y < 0.0 and absf(at.x) > 7.45
		_check(clear, "exposed tide shelves stay below and outside the fight")
	var count := scenery.find_children("*","MeshInstance3D",true,false).size()
	_check(count>=2 and count<=16, "%d meshes cover the whole mirrored lake" % count)
	var body := ELITE.instantiate() as AshElite
	root.add_child(body)
	body.set_physics_process(false)
	var hp := body.receiver.health
	var before := body.state
	Look.dress(body)
	Look.dress(body)
	var left := body.find_child("PorcelainLeft",true,false) as Node3D
	var right := body.find_child("PorcelainRight",true,false) as Node3D
	_check(left != null and right != null and left.get_parent()==right.get_parent(), "two true head-bone mask pieces")
	var gap := 0.0
	for open: bool in [true,false,true,false]:
		Look.set_exposed(body,open)
		gap = right.position.x-left.position.x
		_check(gap>0.07 if open else is_zero_approx(gap),"mask gap follows actual caller %s (%s)" % [open,gap])
	_check(Look.SILVER.get_luminance()>Look.UNDER.get_luminance() and Look.VEIL.get_luminance()>Look.UNDER.get_luminance(),
		"silver and mauve fabric retains distinct midtones")
	_check(body.state==before and is_equal_approx(body.receiver.health,hp),"costume and exposure don't change state or HP")
	_finish("NERISSA_ART")

extends Node3D
## Authored metre-space geometry for the two Veyr maps. Positions are layout-local.
## The parent map owns encounter activation, interaction and gate state.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Sections := preload("res://game/campaign/veyr/terrain/section_paths.gd")
const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const ViewCover := preload("res://game/camera/view_cover.gd")
const ASHFIELD_GROUND := preload("res://game/campaign/veyr/terrain/ashfield_ground.gdshader")
const RETAINING_STONE := preload("res://game/campaign/veyr/terrain/weathered_works.gdshader")
const GROUND_SHEET := preload("res://game/campaign/surfaces/ground_sheet.png")
const STONEWORK := preload("res://game/campaign/veyr/terrain/stonework.gdshader")
const AQUEDUCT_STONE := preload("res://game/campaign/veyr/terrain/aqueduct_stone.gdshader")
const RITUAL_INLAY := preload("res://game/campaign/veyr/terrain/ritual_inlay.gdshader")
const BRIDGE_CHAIN := preload("res://game/campaign/veyr/terrain/modules/bridge_chain.glb")
const FURNACE_STACK := preload("res://game/campaign/veyr/terrain/modules/furnace_stack.glb")
const TRIP_HAMMER := preload("res://game/campaign/veyr/terrain/modules/trip_hammer.glb")
const RESERVOIR := preload("res://game/campaign/veyr/terrain/reservoir.gdshader")
const AshfieldRuins := preload("res://game/campaign/veyr/terrain/ashfield_ruins.gd")
const AqueductMasonry := preload("res://game/campaign/veyr/terrain/aqueduct_masonry.gd")
const FoundryWorks := preload("res://game/campaign/veyr/terrain/foundry_works.gd")
const LandEdges := preload("res://game/campaign/veyr/terrain/land_edges.gd")
const AqueductBanks := preload("res://game/campaign/veyr/terrain/aqueduct_banks.gd")
const SiegeWorks := preload("res://game/campaign/veyr/terrain/siege_works.gd")
const FLOWERS := preload("res://game/campaign/veyr/terrain/modules/red_flowers.glb")
const PILLAR := preload("res://game/campaign/veyr/terrain/modules/ashlar_pillar.glb")
const MOLD := preload("res://game/campaign/veyr/terrain/modules/bell_mold.glb")
const BROKEN_ARCH := preload("res://game/campaign/veyr/terrain/modules/broken_arch.glb")
const STANDARD := preload("res://game/campaign/veyr/terrain/modules/crimson_standard.glb")
const ARCH := preload("res://game/campaign/veyr/terrain/modules/gate_arch.glb")
const GRILLE := preload("res://game/campaign/veyr/terrain/modules/iron_portcullis.glb")
const WHEEL := preload("res://game/campaign/veyr/terrain/modules/sluice_wheel.glb")
const TOWER := preload("res://game/campaign/veyr/terrain/modules/weir_tower.glb")
const WINCH := preload("res://game/campaign/veyr/terrain/modules/winding_drum.glb")

const ASH := Color("5c5356")
const ROCK := Color("6a6059")
const CANAL := Color("547773")
const WEIR := Color("71695f")
const COURT := Color("77706f")
const FOUNDRY := Color("715f58")
const BANNER := Color("796961")
const WALL := Color("4b4645")
const WATER := Color("364f54")
const TEAL := Color("69b5ac")
const BRASS := Color("d7a55d")
## Physics layer of the unseen walls over both maps' parapets. Only the campaign's player
## motor collides with it, so bolts, arrows, sight lines and ground rays pass straight over.
const PLAYER_FENCE_LAYER := 1 << 5
## Above the parapet top; jumps and follow-jumps peak under 2 m.
const FENCE_HEIGHT := 6.0
const STONE_DEPOSITS := {
	ROCK: Color("403d47"), CANAL: Color("314e4d"), WEIR: Color("545052"),
	COURT: Color("50414a"), FOUNDRY: Color("443a42"), BANNER: Color("573a40"),
}
const STONE_INLAYS := {
	CANAL: Color("39484a"), WEIR: Color("584845"), COURT: Color("65504e"),
	FOUNDRY: Color("4f4448"),
}

const CAUSEWAY_POINTS := {
	"02a": Vector3(0, 1.5, -16), "02a_reverse": Vector3(0, 3, -20),
	"Veyr.02a.01": Vector3(-3.5, 3, -19), "Veyr.02a.02": Vector3(3.5, 3, -19),
	"02b": Vector3(0, 3, -27), "02b_reverse": Vector3(0, 3, -31),
	"Veyr.02b.01": Vector3(-4, 3, -30), "Veyr.02b.02": Vector3(4, 3, -30),
	"CPR": Vector3(0, 3, -32),
	"route_a": Vector3(-16, 3, -35), "route_b": Vector3(16, 3, -35),
	"waystone_a": Vector3(-8, 3, -33), "waystone_b": Vector3(8, 3, -33),
	"A1": Vector3(-16, -2, -46), "A1_reverse": Vector3(-16, -2, -53),
	"Veyr.A1.01": Vector3(-18, -2, -52), "pillar_a": Vector3(-18, -2, -49),
	"A2": Vector3(-16, -2, -56), "A2_reverse": Vector3(-16, -2, -65),
	"Veyr.A2.01": Vector3(-18.5, -2, -61), "Veyr.A2.02": Vector3(-13.5, -2, -61),
	"Veyr.A2.03": Vector3(-17.5, -2, -64),
	"A3": Vector3(-16, -2, -67), "A3_reverse": Vector3(-16, -2, -75),
	"Veyr.A3.01": Vector3(-18.5, -2, -72), "Veyr.A3.02": Vector3(-13.5, -2, -73),
	"A4": Vector3(-16, -2, -79), "A4_reverse": Vector3(-16, -2, -87),
	"Veyr.A4.01": Vector3(-13.8, -2, -83), "Veyr.A4.02": Vector3(-18, -2, -86),
	"pillar_a_reverse": Vector3(-18, -2, -84),
	"B1": Vector3(16, 8, -46), "B1_reverse": Vector3(16, 8, -53),
	"Veyr.B1.01": Vector3(16, 8, -51),
	"B2": Vector3(16, 8, -56), "B2_reverse": Vector3(16, 8, -65),
	"Veyr.B2.01": Vector3(16, 8, -60), "Veyr.B2.02": Vector3(13.5, 8, -61),
	"Veyr.B2.03": Vector3(18.5, 8, -63),
	"B3": Vector3(16, 8, -67), "B3_reverse": Vector3(16, 8, -76),
	"Veyr.B3.01": Vector3(14, 8, -69), "Veyr.B3.02": Vector3(18, 8, -69),
	"bridge_gate": Vector3(16, 8, -73), "bridge_winch": Vector3(17, 8, -88),
	"bridge_winch_forward": Vector3(18.6, 8, -68.4),
	"B4": Vector3(16, 8, -79), "B4_reverse": Vector3(16, 8, -87),
	"Veyr.B4.01": Vector3(13.5, 8, -84), "Veyr.B4.02": Vector3(17.8, 8, -86),
	"court_a": Vector3(-16, 0.5, -93), "court_b": Vector3(16, 6.928571, -93),
	"04a": Vector3(0, 5, -107), "04a_reverse": Vector3(0, 5, -114),
	"Veyr.04a.01": Vector3(-5, 5, -110), "Veyr.04a.02": Vector3(5, 5, -110),
	"Veyr.04a.03": Vector3(0, 5, -112),
	"04b": Vector3(0, 5, -118), "04b_reverse": Vector3(0, 5, -125),
	"Veyr.04b.01": Vector3(-5, 5, -121), "Veyr.04b.02": Vector3(5, 5, -121),
	"Veyr.04b.03": Vector3(0, 5, -124),
	"04c": Vector3(0, 5, -129), "04c_reverse": Vector3(0, 5, -137),
	"Veyr.04c.01": Vector3(0, 5, -134),
	"court_winch": Vector3(6.2, 5, -127.5), "CP1": Vector3(0, 5, -139),
	"shortcut_gate": Vector3(0, 3.061538, -38), "shortcut_gate_court": Vector3(0, 4.938462, -99),
	"shortcut_winch": Vector3(3, 5, -104), "map_exit": Vector3(0, 5, -145),
	"T01": Vector3(-19.5, -2, -55), "T02": Vector3(19.5, 8, -55),
	"T04": Vector3(-23, 0, -70), "wheel": Vector3(-24.5, 0, -71.7),
}

const ASH_FIELD_POINTS := {
	"CP0": Vector3(0, 0, 8),
	"01a": Vector3(0, 0, 2), "01a_reverse": Vector3(0, 0, -5),
	"footprints": Vector3(-0.8, 0, 3.5),
	"Veyr.01a.01": Vector3(2, 0, -3),
	"01b": Vector3(0, 0, -9), "01b_reverse": Vector3(0, 0, -13),
	"Veyr.01b.01": Vector3(-2, 0, -12),
}

const FOUNDRY_POINTS := {
	"map_return": Vector3(0, 8, 11), "map_entry": Vector3(0, 8, 8),
	"05a": Vector3(0, 8, 3), "05a_reverse": Vector3(0, 8, -8),
	"Veyr.05a.01": Vector3(-2, 8, -6), "pillar_forge": Vector3(-2, 8, -3.5),
	"05b": Vector3(0, 8, -12), "05b_reverse": Vector3(0, 8, -21),
	"Veyr.05b.01": Vector3(-5.5, 8, -16), "Veyr.05b.02": Vector3(5.5, 8, -17),
	"machine_stop": Vector3(5.7, 8, -20), "CPX": Vector3(-4, 8, -19),
	"05c": Vector3(0, 8, -27), "05c_reverse": Vector3(0, 8, -36),
	"Veyr.05c.01": Vector3(-4, 8, -30), "Veyr.05c.02": Vector3(4, 8, -32),
	"Veyr.05c.03": Vector3(-2, 8, -34),
	"05d": Vector3(0, 8, -42), "05d_reverse": Vector3(0, 8, -51),
	"Veyr.05d.01": Vector3(0, 8, -46), "Veyr.05d.02": Vector3(-4, 8, -47),
	"Veyr.05d.03": Vector3(4, 8, -48),
	"vault_gate": Vector3(8, 8, -42), "vault_winch": Vector3(6.5, 8, -46),
	"K": Vector3(13, 8, -42), "K_reverse": Vector3(23, 8, -42),
	"Veyr.K.01": Vector3(17, 8, -44.5), "Veyr.K.02": Vector3(19, 8, -38.5),
	"Veyr.K.03": Vector3(23, 8, -42), "T03": Vector3(25, 8, -42),
	"05e": Vector3(0, 8, -57), "05e_reverse": Vector3(0, 8, -64),
	"Veyr.05e.01": Vector3(-4, 8, -61), "Veyr.05e.02": Vector3(3, 8, -63),
	"Veyr.05e.03": Vector3(1, 8, -60), "CP2": Vector3(0, 8, -62),
	"red_door": Vector3(0, 8, -65), "boss_entry": Vector3(0, 12, -78),
	"06": Vector3(0, 12, -87), "06_reverse": Vector3(0, 12, -100),
	"Veyr.06.01": Vector3(0, 12, -96), "banner": Vector3(0, 12, -105),
}

var points: Dictionary[String, Vector3] = {}
var _geometry: Node3D
var _anchors: Node3D
var _materials: Dictionary[Color, Material] = {}
var _dressed: bool
var _veyr_stage: int = 0
var _broken_rims: Batch
var _rim_rng := RandomNumberGenerator.new()


func build(stage: int, dressed: bool = true) -> void:
	_veyr_stage = stage
	assert(stage == 1 or stage == 2, "Unknown Veyr terrain stage")
	for root: Node3D in [_geometry, _anchors]:
		if is_instance_valid(root):
			remove_child(root)
			root.queue_free()
	points.clear()
	_dressed = dressed
	_materials.clear()
	_broken_rims = Batch.new() if dressed else null
	_rim_rng.seed = 6832 + stage
	_geometry = Node3D.new()
	_geometry.name = "Geometry"
	add_child(_geometry)
	_anchors = Node3D.new()
	_anchors.name = "Anchors"
	add_child(_anchors)
	_build_light(stage)
	if stage == 1:
		_markers(ASH_FIELD_POINTS)
		_markers(CAUSEWAY_POINTS)
		_build_ash_field()
		_build_causeway()
	else:
		_markers(FOUNDRY_POINTS)
		_build_foundry()
	if dressed:
		_dress(stage)
		_commit_rims()


func point(id: String) -> Vector3:
	return points.get(id, Vector3.INF)


## Ground path through junctions and gate mouths, in the listed direction.
func path(id: String) -> PackedVector3Array:
	match id:
		"approach":
			return _path_through(["CP0", "01a", locate(Vector3(0, 0, -5)), "01b", "02a", "02b", "CPR"])
		"A":
			return _path_through(["CPR", "route_a", "A1", locate(Vector3(-16, -2, -52)), "A2", "A3", "A4", "court_a",
				Vector3(-16, 5, -104), Vector3(0, 5, -104), "04a", "04b", "04c", "CP1"])
		"B":
			return _path_through(["CPR", "route_b", "B1", locate(Vector3(16, 8, -53)), "B2", "B3", "B4", "court_b",
				Vector3(16, 5, -104), Vector3(0, 5, -104), "04a", "04b", "04c", "CP1"])
		"shortcut":
			return _path_through(["CP1", "04c", "04b", "04a", "shortcut_gate_court", "shortcut_gate", "CPR"])
		"wheel_access":
			return _path_through(["A3", Vector3(-16, -2, -78.7), Vector3(-23, -2, -78.7), "T04"])
		"forge":
			return _path_through(["map_entry", "05a", locate(Vector3(0, 8, -6.3)), "05b", "05c", "05d", "05e", "CP2"])
		"vault":
			return _path_through(["05d", "vault_gate", "K", "T03"])
		"boss":
			return _path_through(["CP2", "red_door", "boss_entry", "06", "banner"])
	return PackedVector3Array()


func _path_through(waypoints: Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	for waypoint: Variant in waypoints:
		result.append(waypoint if waypoint is Vector3 else point(waypoint))
	return result


func _markers(positions: Dictionary) -> void:
	for id: String in positions:
		var marker := Marker3D.new()
		marker.name = id.replace(".", "_")
		marker.set_meta("veyr_id", id)
		marker.position = locate(positions[id])
		_anchors.add_child(marker)
		points[id] = marker.position


## Shared by keyed anchors, fixtures, reverse spawns and the corresponding static props.
## Descendant layouts never set a Veyr stage, so inherited marker helpers stay neutral.
func locate(authored: Vector3) -> Vector3:
	return Sections.locate(_veyr_stage, authored)


## A/B encounter lane at the queried Z, not an AABB spanning two bends.
## On the unchanged A4/north ramp, use the original constant centre and width.
func branch_section(id: String, z: float) -> Vector4:
	if id.begins_with("A"):
		if z < -77.0:
			return Vector4(-16, -2, z, 8.6)
		return Sections.sample(Sections.CANAL, z)
	return Sections.sample(Sections.WEIR, z)


func encounter_spawn(id: String, reflected_z: float) -> Vector3:
	var authored: Vector3 = CAUSEWAY_POINTS[id]
	authored.z = reflected_z
	return locate(authored)


func _build_ash_field() -> void:
	_sectioned("AshField", Sections.FIELD, ASH)
	_strip("GateApproach", 0, [Vector3(14, 0, -14), Vector3(14, 3, -18),
		Vector3(14, 3, -31)], ASH)
	_parapet("SouthEmbankment", Vector3(0, 0.6, 13), Vector3(14, 1.2, 0.4))
	_box("BrokenCart", locate(Vector3(4.8, 0.45, -8)), Vector3(2.4, 0.9, 2.2), WALL)
	_box("GatePierWest", Vector3(-5.6, 4.4, -23.7), Vector3(1.3, 2.8, 2.1), WALL)
	_box("GatePierEast", Vector3(5.6, 4.4, -23.7), Vector3(1.3, 2.8, 2.1), WALL)


func _build_causeway() -> void:
	_strip("Fork", 0, [Vector3(41, 3, -31), Vector3(41, 3, -36)], ROCK, false)
	# Close the fork shoulder except where the three decks leave it.
	_parapet("ForkSouthWest", Vector3(-13.75, 3.5, -31), Vector3(13.5, 1, 0.3))
	_parapet("ForkSouthEast", Vector3(13.75, 3.5, -31), Vector3(13.5, 1, 0.3))
	_parapet("ForkOuterWest", Vector3(-20.5, 3.5, -33.5), Vector3(0.3, 1, 5))
	_parapet("ForkOuterEast", Vector3(20.5, 3.5, -33.5), Vector3(0.3, 1, 5))
	_parapet("ForkNorthWest", Vector3(-7, 3.5, -36), Vector3(9.4, 1, 0.3))
	_parapet("ForkNorthEast", Vector3(7, 3.5, -36), Vector3(9.4, 1, 0.3))

	_sectioned("Aqueduct", Sections.CANAL, CANAL)
	_strip("AqueductLedge", -16, [Vector3(8.6, -2, -77), Vector3(8.6, -2, -80.5)], CANAL, false)
	_parapet("LedgeEastParapet", Vector3(-11.7, -1.56, -78.75), Vector3(0.24, 0.95, 3.5))
	_strip("AqueductNorth", -16, [Vector3(8.6, -2, -80.5), Vector3(8.6, -2, -87),
		Vector3(6.4, -2, -88), Vector3(6.4, 5, -102)], CANAL)
	_sectioned("NorthWeir", Sections.WEIR, WEIR)
	_strip("Shortcut", 0, [Vector3(4.6, 3, -36), Vector3(4.6, 5, -101),
		Vector3(4.6, 5, -102)], ROCK)
	_box("A1Cover", point("pillar_a") + Vector3(0, 1.15, 0), Vector3(1.35, 2.3, 1.35), WALL)
	_box("CanalBaffle", locate(Vector3(-13.5, -1.1, -64.5)), Vector3(1.4, 1.8, 1.4), WALL)
	_box("A4Cover", point("pillar_a_reverse") + Vector3(0, 1.15, 0), Vector3(1.35, 2.3, 1.35), WALL)
	_box("LeftBridgePier", locate(Vector3(13.4, 8.8, -58)), Vector3(1.25, 1.6, 1.25), WALL)
	_box("RightBridgePier", locate(Vector3(18.7, 8.8, -64.5)), Vector3(1.25, 1.6, 1.25), WALL)

	# The reservoir is visual. Only the aqueduct ledge and its stone decks bear weight.
	_box("Water", Vector3(-1, -2.85, -67), Vector3(57, 0.12, 60), WATER, false)
	_box("WheelLedge", Vector3(-23, -0.25, -70), Vector3(5, 0.5, 6), CANAL)
	_parapet("WheelFront", Vector3(-22, 0.85, -67), Vector3(6.8, 1.7, 0.4))
	_parapet("WheelLip", Vector3(-25.5, 0.85, -70), Vector3(0.4, 1.7, 6))
	# A2 signalled detour into the gated relic ledge. The upper footprint lands in the ledge.
	_strip("WheelSteps", -23, [Vector3(4.5, 0, -73), Vector3(4.5, -2, -78)], CANAL)
	_box("WheelLanding", Vector3(-20.2, -2.28, -78.4), Vector3(6, 0.56, 3), CANAL)

	_strip("CourtShoulders", 0, [Vector3(39, 5, -102), Vector3(39, 5, -108)], COURT)
	_strip("Court", 0, [Vector3(39, 5, -108), Vector3(18, 5, -113), Vector3(18, 5, -147)], COURT)
	# The court's south edge between and beside the three route mouths.
	for span: Vector2 in [Vector2(-19.5, -19.2), Vector2(-12.8, -2.3), Vector2(2.3, 12.8), Vector2(19.2, 19.5)]:
		_parapet("CourtSouthParapet", Vector3((span.x + span.y) * 0.5, 5.425, -102),
			Vector3(span.y - span.x, 0.95, 0.24))
	_parapet("CourtNorthWallWest", Vector3(-5.9, 6.1, -145.5), Vector3(6.2, 2.2, 0.5))
	_parapet("CourtNorthWallEast", Vector3(5.9, 6.1, -145.5), Vector3(6.2, 2.2, 0.5))
	_parapet("CourtEnd", Vector3(0, 5.55, -147), Vector3(5.6, 1.1, 0.5))
	_route_signal(-6.6, 3, -32.75, 1, TEAL)
	_route_signal(6.6, 3, -32.75, 2, BRASS)
	_route_signal(-16, 3, -34, 1, TEAL)
	_route_signal(16, 3, -34, 2, BRASS)


func _build_foundry() -> void:
	_sectioned("Foundry", Sections.FORGE, FOUNDRY)
	_strip("FoundryVaultJunction", 0, [Vector3(16, 8, -39.2), Vector3(16, 8, -44.8)], FOUNDRY, false)
	_strip("FoundryApproach", 0, [Vector3(16, 8, -44.8), Vector3(16, 8, -63),
		Vector3(6, 8, -65)], FOUNDRY)
	_parapet("FoundrySouthWall", Vector3(0, 8.5, 12), Vector3(16, 1, 0.4))
	_parapet("VaultLeftRail", Vector3(-8, 8.5, -42), Vector3(0.3, 1, 5.6))
	_box("VaultPassage", Vector3(10.25, 7.6, -42), Vector3(4.5, 0.8, 5.6), FOUNDRY)
	_parapet("VaultPassageSouth", Vector3(10.25, 8.5, -39.2), Vector3(4.5, 1, 0.25))
	_parapet("VaultPassageNorth", Vector3(10.25, 8.5, -44.8), Vector3(4.5, 1, 0.25))
	_strip("Vault", 19.5, [Vector3(14, 8, -36), Vector3(14, 8, -48)], FOUNDRY, false)
	_parapet("VaultEast", Vector3(26.5, 8.7, -42), Vector3(0.4, 1.4, 12))
	_parapet("VaultNorth", Vector3(19.5, 8.7, -48), Vector3(14, 1.4, 0.4))
	_parapet("VaultSouth", Vector3(19.5, 8.7, -36), Vector3(14, 1.4, 0.4))
	_parapet("VaultWestNorth", Vector3(12.5, 8.7, -46.4), Vector3(0.4, 1.4, 3.2))
	_parapet("VaultWestSouth", Vector3(12.5, 8.7, -37.6), Vector3(0.4, 1.4, 3.2))
	_box("ForgeCover", point("pillar_forge") + Vector3(0, 1.15, 0), Vector3(1.4, 2.3, 1.4), WALL)
	_box("ForgeSidePier", locate(Vector3(5.6, 8.69, -6)), Vector3(1.08, 1.38, 1.08), WALL)
	_box("Furnace", locate(Vector3(5.9, 9.05, -28)), Vector3(2.9, 2.1, 4.3), WALL)
	_box("RedDoorCover", Vector3(3.1, 8.8, -58.3), Vector3(1.3, 1.6, 1.3), WALL)
	_strip("RedRamp", 0, [Vector3(6, 8, -65), Vector3(6, 12, -75), Vector3(6, 12, -79)], FOUNDRY)
	_sectioned("BannerCourt", Sections.COURT, BANNER)
	_parapet("BannerEnd", Vector3(0, 12.55, -108), Vector3(14, 1.1, 0.4))


func _build_light(stage: int) -> void:
	var world := WorldEnvironment.new()
	world.name = "VeyrAtmosphere"
	var atmosphere := Environment.new()
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color("282831") if stage == 1 else Color("29232e")
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("afc2c7") if stage == 1 else Color("b9b2bd")
	atmosphere.ambient_light_energy = 0.69 if stage == 1 else 0.65
	atmosphere.fog_enabled = true
	atmosphere.fog_mode = Environment.FOG_MODE_DEPTH
	atmosphere.fog_light_color = Color("655965") if stage == 1 else Color("514650")
	atmosphere.fog_density = 0.64
	atmosphere.fog_depth_begin = 36.0
	atmosphere.fog_depth_end = 88.0
	world.environment = atmosphere
	_geometry.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "AshLight"
	sun.rotation_degrees = Vector3(-53, -29, 11)
	sun.light_color = Color("f0e4d2") if stage == 1 else Color("e3c6ad")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 49.0
	_geometry.add_child(sun)
	if _dressed:
		HeroLight.mount(_geometry, Color("d4e7ed") if stage == 1 else Color("e4d6cc"),
			Color("deb589") if stage == 1 else Color("ffc27b"), Vector2(0.73, 1.47))


func _dress(stage: int) -> void:
	# Imported meshes are visual siblings. Existing footprints stay authoritative.
	_box("ValleyAsh", Vector3(0, -8, -69), Vector3(150, 1, 191), Color("413a44"), false)
	if stage == 1:
		_dress_causeway()
	else:
		_dress_foundry()


func _dress_causeway() -> void:
	_dress_ashfield()
	for step: int in range(5):
		var left: bool = step % 2 == 0
		var print_center := Vector3(-0.8 - (0.17 if left else -0.17), 0.013, 4.48 - step * 0.43)
		_box("AshTrack", locate(print_center), Vector3(0.12, 0.024, 0.24), Color("3e373d"), false)
	(_geometry.get_node("BrokenCart").get_child(0) as MeshInstance3D).hide()
	_replace("GatePierWest", PILLAR, Vector3(-5.6, 3, -23.7), 0, Vector3(0.97, 1.22, 1.3))
	_replace("GatePierEast", PILLAR, Vector3(5.6, 3, -23.7), 0, Vector3(0.97, 1.22, 1.3))
	var a1_art := AqueductMasonry.cover(_geometry, "A1Cover", point("pillar_a"))
	_mark_shader_cover("A1Cover", a1_art)
	var a4_art := AqueductMasonry.cover(_geometry, "A4Cover", point("pillar_a_reverse"))
	ViewCover.mark(_geometry.get_node("A4Cover") as StaticBody3D, a4_art)
	AqueductMasonry.cover(_geometry, "CanalBaffle", locate(Vector3(-13.5, -2, -64.5)), 0.78)
	AqueductMasonry.cover(_geometry, "LeftBridgePier", locate(Vector3(13.4, 8, -58)), 0.72)
	AqueductMasonry.cover(_geometry, "RightBridgePier", locate(Vector3(18.7, 8, -64.5)), 0.72)
	(_geometry.get_node("NorthWeirDeck").get_child(0) as MeshInstance3D).hide()
	_module(BROKEN_ARCH, Vector3(-10.9, -0.2, -24.8), -12)
	_module(TOWER, Vector3(10.7, -1.2, -29.6), 22)
	_module(WHEEL, point("wheel"), 90)
	_module(WINCH, point("bridge_winch") + Vector3(0.82, 0, 0.15), -80, Vector3(1.25, 1.18, 1.22))
	_module(WINCH, point("bridge_winch_forward") + Vector3(0.83, 0, 0.28), -82, Vector3(1.20, 1.12, 1.14))
	_module(BRIDGE_CHAIN, Vector3(13.53, 8, -72.5))
	_module(BRIDGE_CHAIN, Vector3(18.47, 8, -72.5))
	_module(WINCH, point("shortcut_winch") + Vector3(0.65, 0, 0.4), 18)
	_module(WINCH, point("court_winch") + Vector3(0.66, 0, -0.08), -25, Vector3(1.28, 1.28, 1.28))
	_module(BROKEN_ARCH, Vector3(-12.4, 4.15, -125), 8)
	_module(TOWER, Vector3(13.1, 3.4, -131), 17)
	_terrace(Vector3(-12.2, 3.26, -116), Vector2(5.5, 10.4), COURT)
	_terrace(Vector3(12.6, 3.26, -125), Vector2(6.3, 14.2), COURT)
	_terrace(Vector3(-12.7, 2.55, -137), Vector2(6.08, 9.2), COURT)
	_module(BROKEN_ARCH, Vector3(-11.7, 4.42, -113.5), 73, Vector3(0.74, 0.78, 0.74))
	_module(PILLAR, Vector3(-9.85, 4.42, -121.7))
	_module(PILLAR, Vector3(10.1, 4.42, -119.8))
	_module(STANDARD, Vector3(10.55, 4.42, -125.5), 10, Vector3(0.61, 0.61, 0.61))
	_module(ARCH, point("map_exit") + Vector3(0, 0, -0.3))
	for z: float in [-51.0, -62.0, -82.0]:
		_module(ARCH, locate(Vector3(16, 0.95, z)), 90, Vector3(1.1, 1.32, 1.1))
	for z: float in [-44.0, -53.0, -62.0, -80.0, -90.0]:
		var deck_y: float = lerpf(3.0, 5.0, (-z - 36.0) / 65.0)
		var support_y: float = (deck_y - 0.8 + 6.2) / 2.3
		_module(PILLAR, Vector3(0, -6.2, z), 0, Vector3(1.24, support_y, 1.24))
	AqueductMasonry.pier(_geometry, "CanalWaystoneFoot", point("waystone_a") + Vector3(0, 0, -1.3),
		Vector3(0.58, 0.42, 0.58))
	AqueductMasonry.pier(_geometry, "WeirWaystoneFoot", point("waystone_b") + Vector3(0, 0, -1.3),
		Vector3(0.58, 0.42, 0.58))
	_scree([Vector3(12.7, -1.3, -19), Vector3(-15, -2.65, -26), Vector3(16, -1.6, -27)], 3)
	AqueductMasonry.dress(_geometry)
	AqueductBanks.dress(_geometry, _geometry.get_node("Water") as MeshInstance3D)
	SiegeWorks.sluice_falls(_geometry)
	SiegeWorks.weir(_geometry)
	SiegeWorks.courtyard(_geometry)
	# Basalt outside the flood channel and its raised route.
	_scree([Vector3(23.5, 0.15, -58), Vector3(25, 0.25, -76), Vector3(24, 1.2, -92),
		Vector3(-22, 1.3, -106), Vector3(13.9, 1.5, -145)], 9)


## The first field is an ash-buried approach, not another tiled combat hall.
## Everything here is decorative and outside the authored 14 m walk span.
func _dress_ashfield() -> void:
	var ruins := AshfieldRuins.new()
	ruins.name = "AshFieldRuins"
	_geometry.add_child(ruins)
	ruins.build()
	SiegeWorks.ashfield(ruins)
	LandEdges.ashfield(ruins)


func _dress_foundry() -> void:
	FoundryWorks.dress(_geometry)
	SiegeWorks.foundry(_geometry)
	SiegeWorks.banner_court(_geometry)
	LandEdges.foundry(_geometry)
	LandEdges.banner_court(_geometry)
	var forge_art := FoundryWorks.cover(_geometry, "ForgeCover", point("pillar_forge"))
	_mark_shader_cover("ForgeCover", forge_art)
	FoundryWorks.cover(_geometry, "ForgeSidePier", locate(Vector3(5.6, 8, -6)), Vector3(0.72, 0.60, 0.72))
	_replace("Furnace", MOLD, locate(Vector3(5.9, 8, -28)), 90, Vector3(1.0, 1.16, 1.0))
	_replace("RedDoorCover", PILLAR, Vector3(3.1, 8, -58.3), 0, Vector3(0.95, 0.7, 0.95))
	_module(ARCH, point("map_return"))
	_module(ARCH, point("red_door"), 0, Vector3(1.12, 1, 1))
	_module(GRILLE, Vector3(-7.6, 8, -35.35), 90)
	_module(MOLD, locate(Vector3(5.98, 8, -13.0)), 0, Vector3(0.64, 0.85, 0.64))
	_module(MOLD, locate(Vector3(-6.2, 8, -21.4)), 30, Vector3(0.58, 0.66, 0.58))
	_module(WINCH, point("machine_stop") + Vector3(0.8, 0, -0.38), 21)
	_module(WINCH, point("vault_winch") + Vector3(0.8, 0, -0.25), -75)
	_terrace(Vector3(10.92, 6.84, -15.4), Vector2(6.2, 14.0), FOUNDRY)
	_terrace(Vector3(-10.64, 6.84, -20.6), Vector2(5.82, 13.2), FOUNDRY)
	_module(TRIP_HAMMER, Vector3(9.65, 8, -15.0), 0, Vector3(0.97, 1.0, 1.0))
	_module(FURNACE_STACK, Vector3(-10.25, 8, -16.80), 155, Vector3(0.92, 1.0, 0.92))
	_module(BROKEN_ARCH, Vector3(-10.3, 8, -23.2), 87, Vector3(0.9, 0.9, 0.9))
	_ritual_floor(locate(Vector3(0, 12, -94)))
	_terrace(Vector3(-14.88, 10.09, -98.9), Vector2(7.02, 16.35), BANNER)
	_terrace(Vector3(14.3, 10.09, -96.3), Vector2(6.35, 18), BANNER)
	AqueductMasonry.pier(_geometry, "WestCourtPier", Vector3(-12.89, 11.25, -90.3), Vector3(1.0, 1.15, 1.0))
	AqueductMasonry.pier(_geometry, "EastCourtPier", Vector3(12.9, 11.28, -92.6), Vector3(1.0, 1.15, 1.0))
	_module(STANDARD, point("banner"))
	_module(STANDARD, Vector3(-12.6, 11.25, -105), -5, Vector3(0.7, 0.7, 0.7))
	_module(STANDARD, Vector3(12.6, 11.25, -105), 12, Vector3(0.7, 0.7, 0.7))
	_scree([Vector3(-13, 5.4, -46), Vector3(25, 5.9, -52),
		Vector3(11, 5.15, -64), Vector3(11.5, 7.3, -81), Vector3(-11, 7.0, -84)], 4)
	for flowers: Vector3 in [Vector3(-2, 12, -105.5), Vector3(1.6, 12, -105.7),
			Vector3(2.3, 12, -104.7), Vector3(-1.7, 12, -103.4)]:
		_module(FLOWERS, flowers, flowers.x * 51)
	_glow(locate(Vector3(6.05, 9.46, -28)), Color("ffab66"), 0.95)
	_glow(Vector3(-5.8, 9.07, -17.8), Color("f1a761"), 0.65)
	_glow(Vector3(9.17, 9.54, -15.65), Color("ffb46d"), 0.83)


func _terrace(base: Vector3, footprint: Vector2, cap_color: Color) -> void:
	_box("TerraceFoundation", base, Vector3(footprint.x, 1.52, footprint.y), WALL, false)
	_box("TerraceCourse", base + 0.75 * Vector3.UP, Vector3(footprint.x - 0.37, 0.43, footprint.y - 0.37), ROCK, false)
	_box("TerraceCap", base + 1.05 * Vector3.UP, Vector3(footprint.x - 0.56, 0.22, footprint.y - 0.56), cap_color, false)


func _ritual_floor(at: Vector3) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(15, 15)
	var material := ShaderMaterial.new()
	material.shader = RITUAL_INLAY
	var mark := MeshInstance3D.new()
	mark.name = "BellRiteInlay"
	mark.mesh = mesh
	mark.material_override = material
	mark.position = at + Vector3.UP * 0.016
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_geometry.add_child(mark)


func _scree(positions: Array[Vector3], first_index: int = 0) -> void:
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3740 + first_index
	for center: Vector3 in positions:
		for plate: int in 9:
			var spread := Vector3(rng.randf_range(-1.84, 1.84), rng.randf_range(-0.44, 0.36), rng.randf_range(-1.66, 1.66))
			var slab := Vector3(rng.randf_range(0.52, 1.68), rng.randf_range(0.42, 1.39), rng.randf_range(0.43, 1.53))
			var shade: Color = Color("3b3b41").lerp(Color("706863"), rng.randf_range(0.16, 0.82))
			batch.clump(&"base", center + spread, slab, shade, rng)
	var outcrops := Node3D.new()
	outcrops.name = "BasaltOutcrops"
	_geometry.add_child(outcrops, true)
	var pigment := ShaderMaterial.new()
	pigment.shader = RETAINING_STONE
	pigment.set_shader_parameter("damp", 0.56 if _veyr_stage == 1 else 0.0)
	batch.commit(outcrops, {&"base": pigment})


func _glow(at: Vector3, color: Color, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = 7.2
	_geometry.add_child(lamp)


func _replace(block: String, scene: PackedScene, at: Vector3, yaw: float = 0.0,
		size: Vector3 = Vector3.ONE) -> Node3D:
	var body: StaticBody3D = _geometry.get_node(block)
	var old_mesh: MeshInstance3D = body.get_child(0)
	old_mesh.hide()
	return _module(scene, at, yaw, size)


func _module(scene: PackedScene, at: Vector3, yaw: float = 0.0, size: Vector3 = Vector3.ONE, parent: Node3D = null) -> Node3D:
	var visual: Node3D = scene.instantiate()
	visual.position = at
	visual.rotation_degrees.y = yaw
	visual.scale = size
	var host := _geometry if parent == null else parent
	host.add_child(visual, true)
	return visual


func _route_signal(x: float, y: float, z: float, bars: int, color: Color) -> void:
	for index: int in range(bars):
		var bar_x: float = x + (index - (bars - 1) * 0.5) * 0.6
		_box("RouteStroke", Vector3(bar_x, y + 0.012, z), Vector3(0.28, 0.024, 2.4), color, false)


## Cross-sections are (width, surface height, z); adjacent sections share exact endpoints.
func _strip(label: String, x: float, sections: Array[Vector3], color: Color, rails: bool = true) -> void:
	for index: int in range(sections.size() - 1):
		var start: Vector3 = sections[index]
		var finish: Vector3 = sections[index + 1]
		_strip_span(label, x, x, start, finish, color, rails)


func _sectioned(label: String, rows: Array[Vector4], color: Color) -> void:
	for index: int in range(1, rows.size()):
		var a: Vector4 = rows[index - 1]
		var b: Vector4 = rows[index]
		_strip_span(label, a.x, b.x, Vector3(a.w, a.y, a.z), Vector3(b.w, b.y, b.z), color, true)


func _strip_span(label: String, start_x: float, finish_x: float, start: Vector3,
		finish: Vector3, color: Color, rails: bool) -> void:
	var deck_name: String = "NorthWeirDeck" if label == "NorthWeir" and start.z == -71 else label
	_prism(deck_name, start_x, finish_x, start, finish, 0.8, color)
	if rails:
		for side: float in [-1.0, 1.0]:
			var start_rail := Vector3(0.24, start.y + 0.9, start.z)
			var finish_rail := Vector3(0.24, finish.y + 0.9, finish.z)
			_prism(label + "Parapet", start_x + side * start.x * 0.5, finish_x + side * finish.x * 0.5,
				start_rail, finish_rail, 0.95, WALL)
			if _broken_rims != null and color in [ASH, CANAL, WEIR, FOUNDRY, BANNER]:
				var rail := _geometry.get_child(-1).get_child(0) as MeshInstance3D
				rail.hide()
				_fractured_rim(Vector3(start_x + side * start.x * 0.5, start.y, start.z),
					Vector3(finish_x + side * finish.x * 0.5, finish.y, finish.z), side, color)
			var rise: Vector3 = Vector3.UP * FENCE_HEIGHT
			_fence(_prism_points(start_x + side * start.x * 0.5, finish_x + side * finish.x * 0.5,
					start_rail + rise, finish_rail + rise, FENCE_HEIGHT))
	if _dressed and STONE_INLAYS.has(color) and deck_name != "NorthWeirDeck":
		_lane_inlay(label, start_x, start, finish, STONE_INLAYS[color], finish_x)


## Split retaining stones stay on the authored rail line. Beneath it, the
## broken strata overlap the deck's straight underside and shorten into talus.
func _fractured_rim(a: Vector3, b: Vector3, side: float, color: Color) -> void:
	var along: Vector3 = b - a
	var normal := Vector3(-along.z, 0, along.x).normalized() * side
	var wet: bool = color == CANAL
	var crown: Color = Color("4d585b") if wet else Color("655b59")
	var cliff: Color = Color("323a42") if wet else Color("403940")
	if color == WEIR:
		crown = Color("75594f")
	var count: int = maxi(1, roundi(along.length() / (0.93 if wet else 1.12)))
	var joint: float = 0.0
	for i: int in count:
		var next_joint: float = 1.0 if i + 1 == count else (i + 1.0 + _rim_rng.randf_range(-0.32, 0.32)) / count
		var gap: float = _rim_rng.randf_range(0.008, 0.032) / count
		var lead: Vector3 = a.lerp(b, joint + gap)
		var tail: Vector3 = a.lerp(b, next_joint - gap)
		joint = next_joint
		var crest: float = _rim_rng.randf()
		var high: float = lerpf(0.02, 0.47, crest) if wet else lerpf(0.09, 0.70, crest)
		var chip: float = _rim_rng.randf_range(0.06, 0.53)
		var spur: float = _rim_rng.randf_range(0.35, 1.28)
		var intrusion: float = _rim_rng.randf_range(0.08, 0.33)
		var block := PackedVector3Array([
			lead - normal * intrusion + Vector3.UP * high,
			lead + normal * chip + Vector3.UP * high * 0.84,
			tail + normal * chip * 0.71 + Vector3.UP * high * _rim_rng.randf_range(0.41, 1.02),
			tail - normal * intrusion * 0.71 + Vector3.UP * high * 0.76,
		])
		var foot := PackedVector3Array([
			lead - normal * 0.10 - Vector3.UP * 0.68,
			lead + normal * spur - Vector3.UP * _rim_rng.randf_range(0.55, 0.91),
			tail + normal * spur * 0.79 - Vector3.UP * 0.95,
			tail - normal * 0.10 - Vector3.UP * 0.68,
		])
		if side < 0.0:
			block.reverse()
			foot.reverse()
		block.append_array(foot)
		var shade: Color = cliff.lerp(crown, _rim_rng.randf_range(0.45, 0.94))
		_broken_rims.prism(&"base", block, shade)
		if crest < 0.63:
			var reach: float = _rim_rng.randf_range(0.40, 0.94)
			var drop: float = _rim_rng.randf_range(0.65, 1.62) if not wet else _rim_rng.randf_range(0.41, 1.03)
			var at: Vector3 = (lead + tail) * 0.5 + normal * (spur * 0.62) - Vector3.UP * (drop + 0.32)
			_broken_rims.clump(&"base", at, Vector3(reach, drop, lead.distance_to(tail) * 0.62), cliff, _rim_rng)
		if crest > 0.49:
			# Shards at the inner base disappear into the worn shoulder.
			var at: Vector3 = (lead + tail) * 0.5 - normal * _rim_rng.randf_range(0.25, 0.58)
			var spread: float = _rim_rng.randf_range(0.18, 0.41)
			_broken_rims.clump(&"base", at - Vector3.UP * 0.02,
				Vector3(spread, 0.13, spread * 0.76), shade, _rim_rng)


func _commit_rims() -> void:
	var rim := Node3D.new()
	rim.name = "FracturedRetainingStone"
	_geometry.add_child(rim)
	var pigment := ShaderMaterial.new()
	pigment.shader = RETAINING_STONE
	pigment.set_shader_parameter("damp", 0.44 if _veyr_stage == 1 else 0.07)
	_broken_rims.commit(rim, {&"base": pigment})
	_broken_rims = null


func _lane_inlay(label: String, x: float, start: Vector3, finish: Vector3, color: Color, end_x: float = INF) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var edge_start: float = x + side * (start.x * 0.5 - 0.33)
		var edge_finish: float = (x if is_inf(end_x) else end_x) + side * (finish.x * 0.5 - 0.33)
		var start_left := Vector3(edge_start - 0.045, start.y + 0.009, start.z)
		var finish_left := Vector3(edge_finish - 0.045, finish.y + 0.009, finish.z)
		var bar_width: Vector3 = 0.09 * Vector3.RIGHT
		for vertex: Vector3 in [start_left, finish_left, finish_left + bar_width,
				start_left, finish_left + bar_width, start_left + bar_width]:
			surface.add_vertex(vertex)
		var span: float = start.z - finish.z
		for tick: int in range(1, floori(span / 1.72) + 1):
			var base: Vector3 = start_left.lerp(finish_left, tick * 1.67 / span)
			var along: Vector3 = (finish_left - start_left).normalized() * 0.07
			var lead: Vector3 = base - along
			var tail: Vector3 = base + along
			var tip: Vector3 = base + Vector3(-side * 0.26, 0, 0)
			for vertex: Vector3 in ([lead, tail, tip] if side < 0.0 else [lead, tip, tail]):
				surface.add_vertex(vertex)
	surface.generate_normals()
	_piece(label + "Engraving", Vector3.ZERO, surface.commit(), null, color)


func _prism(label: String, start_x: float, finish_x: float, start: Vector3, finish: Vector3,
		depth: float, color: Color) -> void:
	var vertices: PackedVector3Array = _prism_points(start_x, finish_x, start, finish, depth)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Godot front faces use clockwise winding.
	for face: Vector4i in [Vector4i(0, 3, 2, 1), Vector4i(4, 5, 6, 7), Vector4i(0, 1, 5, 4),
			Vector4i(1, 2, 6, 5), Vector4i(2, 3, 7, 6), Vector4i(3, 0, 4, 7)]:
		surface.set_smooth_group(-1)
		for index: int in [face.x, face.y, face.z, face.x, face.z, face.w]:
			var half_width: float = 0.5 * (start.x if index % 4 < 2 else finish.x)
			var side: float = -1.0 if index % 4 in [0, 3] else 1.0
			# Lateral metres and half width follow the deck through its bends.
			surface.set_uv(Vector2(side * half_width, half_width))
			surface.add_vertex(vertices[index])
	surface.generate_normals()
	var shape := ConvexPolygonShape3D.new()
	shape.points = vertices
	_piece(label, Vector3.ZERO, surface.commit(), shape, color)


## Top face first (four corners), then the same corners `depth` lower.
func _prism_points(start_x: float, finish_x: float, start: Vector3, finish: Vector3,
		depth: float) -> PackedVector3Array:
	var vertices := PackedVector3Array([
		Vector3(start_x - start.x * 0.5, start.y, start.z),
		Vector3(start_x + start.x * 0.5, start.y, start.z),
		Vector3(finish_x + finish.x * 0.5, finish.y, finish.z),
		Vector3(finish_x - finish.x * 0.5, finish.y, finish.z),
	])
	for corner: int in range(4):
		vertices.append(vertices[corner] - Vector3.UP * depth)
	return vertices


## A visible wall with the same unseen player wall above it as the deck rails.
func _parapet(label: String, center: Vector3, size: Vector3) -> void:
	_box(label, center, size, WALL)
	var top: Vector3 = center + Vector3.UP * (size.y * 0.5 + FENCE_HEIGHT)
	_fence(_prism_points(center.x, center.x, Vector3(size.x, top.y, top.z + size.z * 0.5),
		Vector3(size.x, top.y, top.z - size.z * 0.5), FENCE_HEIGHT))


func _fence(corners: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	body.name = "PlayerFence"
	body.collision_layer = PLAYER_FENCE_LAYER
	body.collision_mask = 0
	var shape := ConvexPolygonShape3D.new()
	shape.points = corners
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	_geometry.add_child(body, true)


func _box(label: String, center: Vector3, size: Vector3, color: Color, solid: bool = true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shape: BoxShape3D
	if solid:
		shape = BoxShape3D.new()
		shape.size = size
	_piece(label, center, mesh, shape, color)


func _piece(label: String, center: Vector3, mesh: Mesh, shape: Shape3D, color: Color) -> void:
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material(color)
	if shape == null:
		visual.name = label
		visual.position = center
		_geometry.add_child(visual, true)
		return
	var body := StaticBody3D.new()
	body.name = label
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	_geometry.add_child(body, true)
	body.add_child(visual)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)


func _material(color: Color) -> Material:
	if not _materials.has(color):
		if color == ASH and _dressed:
			var ashfield := ShaderMaterial.new()
			ashfield.shader = ASHFIELD_GROUND
			ashfield.set_shader_parameter("ground_sheet", GROUND_SHEET)
			ashfield.set_shader_parameter("lane_color", Color("573f35"))
			ashfield.set_shader_parameter("shoulder_color", Color("303338"))
			ashfield.set_shader_parameter("buried_stone", Color("555450"))
			_materials[color] = ashfield
		elif color == WATER:
			var water := ShaderMaterial.new()
			water.shader = RESERVOIR
			water.set_shader_parameter("canal_stations", PackedVector4Array(Sections.CANAL))
			_materials[color] = water
		elif color in [ROCK, CANAL, WEIR, COURT, FOUNDRY, BANNER, WALL]:
			var stone := ShaderMaterial.new()
			stone.shader = AQUEDUCT_STONE if color == CANAL else STONEWORK
			stone.set_shader_parameter("ground_sheet", GROUND_SHEET)
			stone.set_shader_parameter("stone_color", color)
			stone.set_shader_parameter("deposit_color", STONE_DEPOSITS.get(color, Color("3c3841")))
			if _dressed and color in [COURT, WEIR, ROCK, FOUNDRY, BANNER]:
				stone.set_shader_parameter("weathered_deck", true)
				stone.set_shader_parameter("weir_deck", color == WEIR)
				stone.set_shader_parameter("oxidized_soil", color == BANNER)
				stone.set_shader_parameter("exposed_rock", 0.71 if color == WEIR or color == ROCK else 0.24)
				stone.set_shader_parameter("iron_oxide", 0.38 if color == WEIR else 0.17)
			_materials[color] = stone
		else:
			var material := StandardMaterial3D.new()
			material.albedo_color = color
			material.roughness = 0.91
			_materials[color] = material
	return _materials[color]


## The two measured Veyr optical obstructions have vertex-coloured custom
## opaque shaders. Supply a transient, local ghost only; original art and
## shader overrides remain intact, with the same physical cover as A4.
func _mark_shader_cover(label: String, visual: Node3D) -> void:
	var ghost_template := StandardMaterial3D.new()
	ghost_template.vertex_color_use_as_albedo = true
	ghost_template.vertex_color_is_srgb = true
	ghost_template.roughness = 0.88
	ViewCover.mark(_geometry.get_node(label) as StaticBody3D, visual, ghost_template)

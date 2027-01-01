class_name BossRematch
extends RefCounted
## R05-08 (the menu flow is PROVISIONAL, the owner has not chosen a hub): fight a beaten campaign boss again with the
## campaign's own numbers, story weapons and fighter. The chapter plays a run held in memory only, placed at the boss,
## so no chapter save changes; the arena also keeps no Style record, reward, Mastery or play log.

## chapter -> [boss, place, map stage], in story order.
const BOSSES := {
	VeyrChapter.ID: ["VARKHAN", "Veyr", 2],
	GardenChapter.ID: ["KAGARI", "the Garden", 4],
	MorthisChapter.ID: ["MORTHIS", "Morthis", 5],
	BragorChapter.ID: ["BRAGOR", "the Foundry", 6],
	NerissaChapter.ID: ["NERISSA", "the Forgetting Sea", 7],
	GharothChapter.ID: ["GHAROTH", "the Flesh Forest", 8],
	NoctharChapter.ID: ["NOCTHAR", "the Night Kingdom", 9],
	AzrakarChapter.ID: ["AZRAKAR", "the First Abyss", 10],
	ThroneChapter.ID: ["MALACHAR", "the Ash Throne", 11],
}

## The chapter whose boss is being fought again; &"" outside a rematch.
static var chapter := &""
## Set on the way back from a rematch: the title screen opens the boss list.
static var reopen_list := false

static func active() -> bool:
	return chapter != &"" and PlaytestSession.is_campaign()

static func leave() -> void:
	chapter = &""

static func title(id: StringName) -> String:
	return "%s  ·  %s" % [BOSSES[id][0], BOSSES[id][1]]

static func boss_name(id: StringName) -> String:
	return BOSSES[id][0]

## Bosses the chapter saves prove beaten, in story order. Reads only.
static func beaten() -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in BOSSES:
		if _is_beaten(id):
			found.append(id)
	return found

## A Seal outlives a chapter Replay. VII and VIII give theirs after the fight, so the fight's own step counts too.
static func _is_beaten(id: StringName) -> bool:
	match id:
		VeyrChapter.ID:
			var veyr := VeyrChapter.Run.new(VeyrChapter.save_path)
			return veyr.load_save() == OK and veyr.has_entitlement(VeyrChapter.Run.SEAL_I)
		GardenChapter.ID:
			return _holds(GardenChapter.peek(), GardenChapter.Run.SEAL_II)
		MorthisChapter.ID:
			return _holds(MorthisChapter.peek(), MorthisChapter.Run.SEAL_III)
		BragorChapter.ID:
			return _holds(BragorChapter.peek(), BragorChapter.Run.SEAL_IV)
		NerissaChapter.ID:
			return _holds(NerissaChapter.peek(), NerissaChapter.Run.SEAL_V)
		GharothChapter.ID:
			return _holds(GharothChapter.peek(), GharothChapter.Run.SEAL_VI)
		NoctharChapter.ID:
			var vault := NoctharChapter.peek()
			return vault.save_error == OK and (vault.rooms >= 3 or vault.has_entitlement(NoctharChapter.Run.SEAL_VII))
		AzrakarChapter.ID:
			var abyss := AzrakarChapter.peek()
			return abyss.save_error == OK and (abyss.rooms >= 3 or abyss.has_entitlement(AzrakarChapter.Run.SEAL_VIII))
		ThroneChapter.ID:
			# The throne route itself stays shut without the eight seals.
			var throne := ThroneChapter.peek()
			return throne.save_error == OK and (throne.crown_held or throne.part_i_complete) and ThroneChapter.unlocked()
	return false

static func _holds(run: RefCounted, seal: String) -> bool:
	return run.get("save_error") == OK and run.call("has_entitlement", seal)

## From the title screen straight to the boss's arena.
static func start(tree: SceneTree, id: StringName) -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	VowRun.set_picked([])
	CampaignBook.reset()
	chapter = id
	CampaignBook.chapter = id
	prepare()
	AshLoadingScreen.enter_arena(tree)

## Gives the chapter a fresh run with no file, standing just before its boss. The arena calls it before it builds the
## route, so Retry starts the whole fight again.
static func prepare() -> void:
	match chapter:
		VeyrChapter.ID:
			var veyr := VeyrChapter.Run.new()
			veyr.complete_opening()
			veyr.current_map = 2
			for group: String in VeyrChapter.Run.DATA.groups:
				if group != "06":
					veyr.cleared_groups[group] = true
			veyr.stop_machine()
			veyr.open_red_door()
			veyr.checkpoint = "CP2"
			VeyrChapter.run = veyr
			VeyrChapter.arrival = "boss_entry"  # past the red door; CP2 is a long walk short of the fight
		GardenChapter.ID:
			var garden := GardenChapter.Run.new()
			garden.current_map = int(BOSSES[chapter][2])
			_clear_road(garden.cleared_groups, GardenChapter.Run.DATA.groups)
			garden.open_gate("winch")
			GardenChapter.run = garden
			GardenChapter.arrival = ""
		MorthisChapter.ID:
			var morthis := MorthisChapter.Run.new()
			_clear_road(morthis.cleared_groups, MorthisChapter.Run.DATA.groups)
			MorthisChapter.run = morthis
			MorthisChapter.arrival = ""
		BragorChapter.ID:
			var foundry := BragorChapter.Run.new()
			foundry.leg = 3
			foundry.rooms = 2
			foundry.mark_seen = true
			BragorChapter.run = foundry
		NerissaChapter.ID:
			var lake := NerissaChapter.Run.new()
			lake.leg = 3
			lake.rooms = 2
			NerissaChapter.run = lake
		GharothChapter.ID:
			var grove := GharothChapter.Run.new()
			grove.leg = 3
			grove.rooms = 2
			grove.guard_bits = 3
			grove.road = true
			GharothChapter.run = grove
		NoctharChapter.ID:
			var vault := NoctharChapter.Run.new()
			vault.leg = 3
			vault.rooms = 2
			NoctharChapter.run = vault
		AzrakarChapter.ID:
			var abyss := AzrakarChapter.Run.new()
			abyss.leg = 3
			abyss.rooms = 2
			abyss.ladder = true
			AzrakarChapter.run = abyss
		ThroneChapter.ID:
			var throne := ThroneChapter.Run.new()
			throne.rooms = 1
			ThroneChapter.run = throne

## Every group on the way is cleared; the optional ones and the boss are left.
static func _clear_road(cleared: Dictionary, groups: Dictionary) -> void:
	for group: String in groups:
		if not groups[group].get("boss", false) and not groups[group].get("optional", false):
			cleared[group] = true

## The boss is down in the memory run. VII, VIII and the finale have story steps left after it; a rematch has none.
static func won() -> bool:
	match chapter:
		VeyrChapter.ID: return VeyrChapter.run.chapter_complete
		GardenChapter.ID: return GardenChapter.run.chapter_complete
		MorthisChapter.ID: return MorthisChapter.run.chapter_complete
		BragorChapter.ID: return BragorChapter.run.chapter_complete
		NerissaChapter.ID: return NerissaChapter.run.chapter_complete
		GharothChapter.ID: return GharothChapter.run.chapter_complete
		NoctharChapter.ID: return NoctharChapter.run.rooms >= 3
		AzrakarChapter.ID: return AzrakarChapter.run.rooms >= 3
		ThroneChapter.ID: return ThroneChapter.run.crown_held
	return false

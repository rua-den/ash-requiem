class_name AshLateChapters
extends RefCounted
## A catalogue of the post-Morthis routes actually shipped. Every region owns its own mechanics and
## persistence; only map lookup, menu labels and the common chapter API are shared.
class Entry:
	var id: StringName
	var previous: StringName
	var stage: int
	var heading: String
	var place: String
	var mode_title: String
	var start_point: String
	var loading_hint: String
	var arrival_plate: String
	var adapter: GDScript

	func _init(script: GDScript, prior: StringName, number: int, title: String, area: String, first: String, hint: String) -> void:
		adapter = script
		id = script.get_script_constant_map()["ID"]
		previous = prior
		stage = number
		heading = title
		place = area
		start_point = first
		loading_hint = hint
		arrival_plate = script.resource_path.get_base_dir().path_join("art/arrival.webp")
		mode_title = "CAMPAIGN · " + area.to_upper()

	func available() -> bool:
		return adapter.call("unlocked")

	func peek() -> RefCounted:
		return adapter.call("peek")

	func enter(restart: bool) -> Error:
		# Replay from the Results of an F6 preview: its run has no file, and must not turn into the real save.
		var held: RefCounted = adapter.get("run")
		if restart and held != null and String(held.get("_store").get("_path")).is_empty():
			adapter.call("reset")
			return OK
		if not available():
			return ERR_UNAUTHORIZED
		return adapter.call("replay" if restart else "resume")

	func checkpoint(key: String) -> String:
		var script: GDScript = adapter.get_script_constant_map()["Run"]
		return script.call("checkpoint_name", key)

static var entries: Array[Entry] = [
	Entry.new(BragorChapter, MorthisChapter.ID, 6, "IV  ·  THE FOUNDRY", "the foundry", "the start of the casting road",
		"Watch the riveter. He can close a loose seam, but not replace a broken plate."),
	Entry.new(NerissaChapter, BragorChapter.ID, 7, "V  ·  THE FORGETTING SEA", "the Forgetting Sea", "the start of the broken pier",
		"A reflection repeats what you just did. When the ring opens, move toward Kagari’s hand."),
	Entry.new(GharothChapter, NerissaChapter.ID, 8, "VI  ·  THE FLESH FOREST", "the Flesh Forest", "the knotted gate",
		"Watch where each root feeds. The sacks on the cart are food, not targets."),
	Entry.new(NoctharChapter, GharothChapter.ID, 9, "VII  ·  THE NIGHT KINGDOM", "the Night Kingdom", "the dark lamps",
		"Trace the light down to the heel. A shadow can wear a crown but cannot plant its foot."),
	Entry.new(AzrakarChapter, NoctharChapter.ID, 10, "VIII  ·  THE FIRST ABYSS", "the First Abyss", "the falling palms",
		"A hand that can crush the fallen can also be held up for one more person."),
	Entry.new(ThroneChapter, AzrakarChapter.ID, 11, "FINALE  ·  THE ASH THRONE", "the Ash Throne", "the eight grooves",
		"Beyond the throne are lit windows. Watch the hand that never leaves them."),
]

static func by_id(id: StringName) -> Entry:
	for entry: Entry in entries:
		if entry.id == id:
			return entry
	return null

static func by_stage(stage: int) -> Entry:
	for entry: Entry in entries:
		if entry.stage == stage:
			return entry
	return null

static func after(previous: StringName) -> Entry:
	for entry: Entry in entries:
		if entry.previous == previous:
			return entry
	return null

static func unlocked_entries() -> Array[Entry]:
	var found: Array[Entry] = []
	for entry: Entry in entries:
		if entry.available():
			found.append(entry)
	return found

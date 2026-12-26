extends RefCounted
## Optional QA continuations must never target the player's profile, or overwrite a prior receipt.
static func safe_outputs(chapter: String, scratch: String, report: String) -> bool:
	var home := OS.get_environment("ASH_PART1_TEST_HOME").simplify_path()
	if not home.is_absolute_path() or home.length() < 11 or home != OS.get_environment("HOME").simplify_path(): return false
	if home != OS.get_environment("XDG_DATA_HOME").simplify_path() or not OS.get_user_data_dir().simplify_path().begins_with(home + "/"): return false
	var dest := home.path_join("part1-harness")
	return FileAccess.file_exists(home.path_join(".ash-part1-test")) and scratch.simplify_path() == dest and DirAccess.dir_exists_absolute(dest) and report.simplify_path() == dest.path_join(chapter + ".json") and not FileAccess.file_exists(report)

## Compare an optional caller-pinned handoff digest to the test file actually read at entry.
static func expected(name: String, actual: String) -> bool:
	if actual.length() != 64: return false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(name + "=") and arg.get_slice("=",1).to_lower() != actual: return false
	return true

static func native_paths() -> bool:
	return VeyrChapter.save_path == VeyrChapter.Run.DEFAULT_SAVE_PATH and GardenChapter.save_path == GardenChapter.Run.DEFAULT_SAVE_PATH and MorthisChapter.save_path == MorthisChapter.Run.DEFAULT_SAVE_PATH

## Check the actual imported presentation before spending a full fight on a clone with an incomplete cache.
## This node is never attached: no _ready, presentation timeline or chapter transaction can run.
static func presentation_ready(path: String, timeline: StringName, count: int) -> bool:
	if not ResourceLoader.exists(path, "PackedScene"): return false
	var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
	if packed == null: return false
	var card := packed.instantiate()
	if card == null: return false
	var source := card.get_script() as GDScript
	var ok := source != null and source.can_instantiate() and card.has_signal("finished")
	var beats: Variant = source.get_script_constant_map().get(timeline) if ok else null
	ok = ok and beats is Array and beats.size() == count
	if ok:
		for row: Variant in beats:
			var texture: Variant = row.get("plate") if row is Dictionary else row
			if not texture is Texture2D or texture.get_width() < 1 or texture.get_height() < 1:
				ok = false; break
	card.free()
	return ok

extends RefCounted
## Isolated validated owner-format seal prefix, NOT an organically cleared campaign.
## Leave the fixture open while a native arena uses paths[earned_count], and free the arena before close().
const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")

var paths: Array[String] = []
var _saved_paths: Array[String] = []
var _saved_runs: Array[RefCounted] = []
var _owners: Array[GDScript] = []

func setup(earned_count: int, tag: String) -> bool:
	if earned_count < 0 or earned_count > Gate.IDS.size() or not paths.is_empty():
		return false
	var stem := "user://r3-prefix-%s-%d-%d-" % [tag.validate_filename(), OS.get_process_id(), Time.get_ticks_usec()]
	# Redirect ALL eight before any read or fixture write. The unearned suffix is missing.
	for i: int in Gate.IDS.size():
		var owner := load(Gate.ADAPTERS[i]) as GDScript
		if owner == null:
			close()
			return false
		var path := stem + str(i) + ".cfg"
		if FileAccess.file_exists(path):
			close()
			return false
		_owners.append(owner)
		_saved_paths.append(owner.save_path)
		_saved_runs.append(owner.run)
		owner.run = null
		paths.append(path)
		owner.save_path = path
	for i: int in earned_count:
		var owner: GDScript = _owners[i]
		var run: RefCounted = owner.Run.new(paths[i])
		var state: Dictionary = run.call("_snapshot")
		# Same valid owner snapshot format as throne_home_fixture: durable entitlement carried on replay.
		if i < 3:
			state.entitlements[Gate.IDS[i]] = true
			if i == 1:
				state.kagari_reborn = true
			if i == 2:
				state.entitlements[MorthisChapter.Run.ENDING_ACK] = true
		else:
			state.seal = true
			state.ending_ack = true
		if run.get("_store").write(state) != OK:
			close()
			return false
	AshWeaponPower.invalidate()
	var verdict := Gate.inspect()
	if verdict.earned != Gate.IDS.slice(0, earned_count) or verdict.missing != Gate.IDS.slice(earned_count) \
			or not verdict.pending.is_empty() or not verdict.unavailable.is_empty() \
			or not verdict.unreadable.is_empty() or verdict.malformed or verdict.ready() != (earned_count == Gate.IDS.size()):
		close()
		return false
	return true

func close() -> void:
	for i: int in _owners.size():
		var owner: GDScript = _owners[i]
		owner.run = null
		owner.save_path = _saved_paths[i]
		owner.run = _saved_runs[i]
		# Only our unique isolated paths and their owner-generated siblings.
		var path: String = paths[i]
		for file: String in DirAccess.get_files_at(path.get_base_dir()):
			if file == path.get_file() or file.begins_with(path.get_file() + "."):
				DirAccess.remove_absolute(path.get_base_dir().path_join(file))
	paths.clear()
	_owners.clear()
	_saved_paths.clear()
	_saved_runs.clear()
	AshWeaponPower.invalidate()

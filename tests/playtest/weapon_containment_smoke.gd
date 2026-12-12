extends SceneTree

# Containment guard: adding a weapon must only need game/weapons/<id>/ plus one WeaponRegistry line. Fails when a
# registered weapon id literal or a rig type check (`is BowRig`) shows up in production code outside game/weapons/,
# and when a registered weapon lacks the data the presentation layers read (guard pose).
#   godot --headless --path . --script res://tests/playtest/weapon_containment_smoke.gd

const SCAN_ROOT := "res://game"
const SKIP_DIRS: Array[String] = ["res://game/weapons"]
## Known leftovers owned by another lane; remove the entry when the literal is gone.
const KNOWN: Array[String] = ["res://game/player/player.gd"]

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _scan(dir: String, out: Array[String]) -> void:
	if SKIP_DIRS.has(dir):
		return
	for sub in DirAccess.get_directories_at(dir):
		_scan(dir + "/" + sub, out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)

func _code_of(line: String) -> String:
	var hash_at := line.find("#")
	return line if hash_at < 0 else line.substr(0, hash_at)

func _run() -> void:
	var files: Array[String] = []
	_scan(SCAN_ROOT, files)
	var ids := WeaponRegistry.owned_ids()
	var rig_check := RegEx.create_from_string("\\bis\\s+(?!WeaponRig\\b)\\w*Rig\\b")
	var hits: Array[String] = []
	for path in files:
		if KNOWN.has(path):
			continue
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var code := _code_of(lines[i])
			for id in ids:
				if code.contains("\"%s\"" % id):
					hits.append("%s:%d weapon id \"%s\"" % [path, i + 1, id])
			if rig_check.search(code) != null:
				hits.append("%s:%d rig type check" % [path, i + 1])
	for h in hits:
		print("  outside game/weapons: " + h)
	_check(files.size() > 50, "scanned %d production scripts" % files.size())
	_check(hits.is_empty(), "no weapon id literal or rig type check outside game/weapons (%d found)" % hits.size())
	for id in ids:
		var def := WeaponRegistry.get_def(id)
		_check(def != null and not def.guard_pose.is_empty(), "%s declares a guard pose" % id)
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)

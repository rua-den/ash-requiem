extends SceneTree

# Writes GODOT_ENGINE_NOTICES.txt from the licence data compiled into the running engine binary, so the text always
# matches the engine that is shipped. Run again after changing the Godot version, with the same binary as the export:
#   godot --headless --path . --script res://scripts/generate_engine_notices.gd

const OUTPUT := "res://GODOT_ENGINE_NOTICES.txt"
const RULE := "================================================================================"

func _initialize() -> void:
	var out: Array[String] = [
		"GODOT ENGINE NOTICES",
		"",
		"ASH REQUIEM is built with Godot Engine %s (https://godotengine.org)." % Engine.get_version_info()["string"],
		"The text below is generated from that engine by scripts/generate_engine_notices.gd. Do not edit it by hand.",
		"",
		RULE,
		"Godot Engine licence",
		RULE,
		"",
		Engine.get_license_text().strip_edges(),
		"",
		RULE,
		"Third-party components in the engine",
		RULE,
	]
	for component: Dictionary in Engine.get_copyright_info():
		out.append_array(["", String(component["name"])])
		for part: Dictionary in component["parts"]:
			for holder: String in part["copyright"]:
				out.append("    Copyright (c) " + holder)
			out.append("    License: " + String(part["license"]))
	out.append_array(["", RULE, "Licence texts", RULE])
	var licences := Engine.get_license_info()
	for id: String in licences:
		out.append_array(["", "---- %s ----" % id, "", String(licences[id]).strip_edges()])
	var file := FileAccess.open(OUTPUT, FileAccess.WRITE)
	if file == null:
		push_error("cannot write %s (error %d)" % [OUTPUT, FileAccess.get_open_error()])
		quit(1)
		return
	file.store_string("\n".join(out).replace("\r\n", "\n") + "\n")
	file.close()
	print("wrote %s: %d components, %d licence texts" % [OUTPUT, Engine.get_copyright_info().size(), licences.size()])
	quit()

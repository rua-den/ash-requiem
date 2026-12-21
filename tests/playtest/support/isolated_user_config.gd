class_name IsolatedUserConfig
extends RefCounted
## Redirects every persisted-config path (input/game/audio settings, character, loadout) to
## throwaway files so a smoke never reads or writes the player's real user:// files.
##   IsolatedUserConfig.begin("my_smoke") ... IsolatedUserConfig.end()

static var _saved: Dictionary = {}
static var _tag := ""

static func _paths(tag: String) -> Dictionary:
	return {
		"input": "user://iso_%s_input.cfg" % tag,
		"character": "user://iso_%s_character.cfg" % tag,
		"loadout": "user://iso_%s_loadout.cfg" % tag,
		"skills": "user://iso_%s_skills.cfg" % tag,
	}

static func _wipe() -> void:
	for p in _paths(_tag).values():
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

static func begin(tag: String) -> void:
	if _saved.is_empty():
		_saved = {
			"input": InputSettings.config_path,
			"character": CharacterRegistry.config_path,
			"loadout": WeaponRegistry.config_path,
			"skills": SkillProfile.config_path,
			"skill_cache": SkillRuntime.profile,
		}
	_tag = tag
	var p := _paths(tag)
	InputSettings.config_path = p["input"]
	CharacterRegistry.config_path = p["character"]
	WeaponRegistry.config_path = p["loadout"]
	SkillProfile.config_path = p["skills"]
	SkillRuntime.profile = null
	_wipe()
	GameSettings.reload()

static func end() -> void:
	if _saved.is_empty():
		return
	_wipe()
	InputSettings.config_path = _saved["input"]
	CharacterRegistry.config_path = _saved["character"]
	WeaponRegistry.config_path = _saved["loadout"]
	SkillProfile.config_path = _saved["skills"]
	SkillRuntime.profile = _saved["skill_cache"]
	_saved = {}
	GameSettings.reload()

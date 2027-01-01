class_name AshSkillSet
extends Resource
## A weapon's two Active Skills, kept beside the weapon: <weapon folder>/skills/skill_set.tres.
## Switching weapon switches the set.

const FILE := "skills/skill_set.tres"

@export var a: AshSkillDef
@export var b: AshSkillDef

static var _cache: Dictionary = {}

## null when the weapon has no skills (a test override, or not authored yet).
static func for_weapon(def: WeaponDef) -> AshSkillSet:
	if def == null:
		return null
	var source := def
	if source.resource_path == "":
		source = WeaponRegistry.get_def(def.id) # a skill-tree copy of a registered weapon has no path of its own
	if source == null or source.resource_path == "":
		return null
	var path := source.resource_path.get_base_dir().path_join(FILE)
	if not _cache.has(path):
		_cache[path] = load(path) as AshSkillSet if ResourceLoader.exists(path) else null
	return _cache[path] as AshSkillSet

## The two skills in slot order.
func list() -> Array[AshSkillDef]:
	return [a, b]

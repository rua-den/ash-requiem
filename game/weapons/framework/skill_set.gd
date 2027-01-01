class_name AshSkillSet
extends Resource
## A weapon's two Active Skills, kept beside the weapon: <weapon folder>/skills/skill_set.tres.
## Switching weapon switches the set.

const FILE := "skills/skill_set.tres"

@export var a: AshSkillDef
@export var b: AshSkillDef

## null when the weapon has no skills (a test override, or not authored yet).
static func for_weapon(def: WeaponDef) -> AshSkillSet:
	if def == null or def.resource_path == "":
		return null
	var path := def.resource_path.get_base_dir().path_join(FILE)
	return load(path) as AshSkillSet if ResourceLoader.exists(path) else null

class_name AshResistances
extends Resource
## Damage multiplier per enemy kind against each weapon (data: resistances.tres, TEMPORARY values).
## A kind is the enemy's script file name, so campaign subclasses and bosses stay neutral unless listed.
## Issen and status damage are never scaled.

const DATA_PATH := "res://game/enemy/resistances.tres"
const WEAK_COLOR := Color(0.55, 1.0, 0.7)
const RESIST_COLOR := Color(0.6, 0.68, 0.8)

static var _data: AshResistances

## kind -> {weapon id -> multiplier}. Missing = 1.
@export var table: Dictionary = {}


func multiplier(kind: StringName, weapon: StringName) -> float:
	return float((table.get(kind, {}) as Dictionary).get(weapon, 1.0))


## The weapon a hit came from: its style_event prefix (a late arrow is still the bow's), else the one in hand
## (the katana's moves and the shared aerial set carry no weapon name). &"" when the player cannot tell.
static func weapon_of(style: String, player: Node) -> StringName:
	for id: StringName in WeaponRegistry.owned_ids():
		if style.begins_with(String(id) + "_"):
			return id
	if player == null or not is_instance_valid(player) or not player.has_method("active_weapon"):
		return &""
	var def: WeaponDef = player.active_weapon()
	return def.id if def != null else &""


## Called by the enemy as it reacts to an accepted hit: corrects its health for the matchup and returns the
## multiplier used. The accepted event is read-only, so callers show `damage * multiplier`.
static func settle(enemy: Node, receiver: HitReceiver, event: Dictionary, player: Node) -> float:
	var style := String(event.get("style_event", ""))
	if style.begins_with("issen") or EnemyStatus.is_status_damage(style):
		return 1.0
	var kind := StringName((enemy.get_script() as Script).resource_path.get_file().get_basename())
	if _data == null:
		_data = load(DATA_PATH) as AshResistances # held, so a hit never reads the disk
	var mult := _data.multiplier(kind, weapon_of(style, player))
	if is_equal_approx(mult, 1.0):
		return 1.0
	var damage := float(event.get("damage", 0.0))
	var before := float(event.get("health_before", receiver.health))
	var taken := before - float(event.get("health_after", receiver.health))
	receiver.health = clampf(receiver.health + taken - minf(damage * mult, before), 0.0, receiver.max_health)
	return mult


## Number colour and word for a scaled hit, so the matchup reads without a chart.
static func cue_color(mult: float, otherwise: Color) -> Color:
	if mult > 1.0:
		return WEAK_COLOR
	return RESIST_COLOR if mult < 1.0 else otherwise


static func cue_word(mult: float) -> String:
	if mult > 1.0:
		return " WEAK"
	return " RESIST" if mult < 1.0 else ""

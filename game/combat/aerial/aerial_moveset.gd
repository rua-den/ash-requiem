class_name AshAerialMoveset
extends RefCounted
## The shared aerial action set (launcher, 3-hit air chain, air finisher, slam) authored as CombatAction
## resources in game/combat/moveset/aerial/. Every weapon gets it appended to its own actions; weapons whose
## animation library lacks the katana clip names reuse their own light/heavy clips instead.

const LAUNCHER := &"launcher"
const AIR_OPENER := &"air_light_1"
const AIR_FINISHER := &"air_finisher"
const SLAM := &"slam"
const TEMPLATES: Array[String] = [
	"res://game/combat/moveset/aerial/launcher.tres",
	"res://game/combat/moveset/aerial/air_light_1.tres",
	"res://game/combat/moveset/aerial/air_light_2.tres",
	"res://game/combat/moveset/aerial/air_light_3.tres",
	"res://game/combat/moveset/aerial/air_finisher.tres",
	"res://game/combat/moveset/aerial/slam.tres",
]
## Template ids that play the weapon's heavy clip when the katana clip is missing (the rest use the opener clip).
const HEAVY_IDS: Array[StringName] = [&"air_finisher", &"slam"]

static var _templates: Array[CombatAction] = []

static func templates() -> Array[CombatAction]:
	if _templates.is_empty():
		for path in TEMPLATES:
			var action := load(path) as CombatAction
			if action != null:
				_templates.append(action)
	return _templates

## Returns `actions` plus the aerial set (skipping ids the weapon authored itself). Returns `actions`
## unchanged when no usable clip can be found for the template animation keys.
static func augment(actions: Array[CombatAction], library: AnimationLibrary, opener_id: StringName, heavy_id: StringName, dive_pitch := 90.0) -> Array[CombatAction]:
	if library == null:
		return actions
	var by_id: Dictionary = {}
	for action in actions:
		if action != null:
			by_id[action.action_id] = action
	var light_key := _clip_of(by_id.get(opener_id), library)
	var heavy_key := _clip_of(by_id.get(heavy_id), library)
	if heavy_key == &"":
		heavy_key = light_key
	if light_key == &"":
		return actions
	var out: Array[CombatAction] = actions.duplicate()
	for template in templates():
		if by_id.has(template.action_id):
			continue
		var pitch_differs := template.dive_pitch_degrees > 0.0 and not is_equal_approx(template.dive_pitch_degrees, dive_pitch)
		if library.has_animation(template.animation_key) and not pitch_differs:
			out.append(template)
			continue
		var copy := template.duplicate() as CombatAction
		if template.dive_pitch_degrees > 0.0:
			copy.dive_pitch_degrees = dive_pitch
		if not library.has_animation(template.animation_key):
			copy.animation_key = heavy_key if HEAVY_IDS.has(template.action_id) else light_key
		out.append(copy)
	return out

## Points a runner at the aerial ids it should use for neutral presses while airborne.
static func configure_runner(runner: ActionRunner) -> void:
	if runner == null:
		return
	if runner.has_action(AIR_OPENER):
		runner.air_opener_id = AIR_OPENER
	if runner.has_action(AIR_FINISHER):
		runner.air_heavy_id = AIR_FINISHER

static func _clip_of(action: CombatAction, library: AnimationLibrary) -> StringName:
	if action != null and library.has_animation(action.animation_key):
		return action.animation_key
	return &""

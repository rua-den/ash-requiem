class_name WeaponDef
extends Resource
## Everything the player needs to wield one weapon. See game/weapons/framework for the contract.

enum SkillGesture { OPEN_BLADE, KNUCKLE_FACETS, PAIRED_ARCS, FLEXIBLE_ARC, NOCK_GLINT }

const ROLES: Array[StringName] = [&"dash", &"heavy", &"charge", &"grapple", &"light", &"finish"]

@export var id: StringName = &""
@export var display_name := ""
@export var epithet := ""
@export_multiline var lore := ""
## none | light | fire_ice
@export var element: StringName = &"none"
@export var icon: Texture2D

@export var actions: Array[CombatAction] = []
## Must contain idle_anim and move_anim plus every action's animation_key.
@export var animation_library: AnimationLibrary
@export var opener_id: StringName = &""
@export var neutral_heavy_id: StringName = &""
@export var dash_action_id: StringName = &"dash_attack"
@export var light_chain: Array[StringName] = []
@export var heavy_by_step: Array[StringName] = []
## action_id -> [arc_angle_samples, arc_radius, arc_min, arc_max, arc_half_angle_deg, knockback_mps, hitstun_s] (hitstun < 0 keeps the authored value).
@export var reach_profiles: Dictionary = {}
## Scales the forward lunge of light/heavy swings (1 = melee default). A ranged weapon sets 0 so a shot never drags the player toward the enemy.
@export_range(0.0, 2.0, 0.05) var lunge_scale := 1.0

## True for weapons whose offense is projectile/ranged rather than a melee swing.
## A zero lunge scale is the authored ranged marker for weapons whose projectile
## action payload is resolved by their weapon-specific rig.
func is_ranged() -> bool:
	if lunge_scale <= 0.0:
		return true
	for action in actions:
		if action != null and (action.tags.has(&"projectile") or action.tags.has(&"ranged")):
			return true
	return false

## Charge: charge_action_id freezes at the end of its startup while heavy is held; release starts charge_release_ids[level].
@export var charge_action_id: StringName = &""
@export var charge_release_ids: Array[StringName] = []
@export var charge_level_ticks: PackedInt32Array = PackedInt32Array()

## Grapple-tagged actions call candidate.grapple_response(player, event) on their first hit.
@export var grapple_action_ids: Array[StringName] = []
@export var grapple_zip_ticks := 10

## Empty payloads fall back to the player defaults. Style strings must begin with "issen_".
@export var issen_true_payload: Dictionary = {}
@export var issen_deflect_payload: Dictionary = {}
@export var issen_range_m := 3.5
## issen | counter_action
@export var deflect_mode: StringName = &"issen"
@export var deflect_counter_action_id: StringName = &""
@export var perfect_guard_ticks := 12
## Fraction of an enemy hit's damage taken through a guard (never lethal).
@export var guard_chip := 0.0
@export var guard_walk_factor := 0.35
## Issen slow-motion seconds after a strike; measured in unscaled, pausable combat ticks.
@export var issen_slowmo_seconds := 0.25
## Ticks before the Issen dash ends at which the slow-motion already starts (0 = starts on the strike).
@export var issen_slowmo_lead_ticks := 0
## Extra posture on a True Issen that hits an elite, as a multiple of a Deflect Issen's posture. 0 = none.
@export var elite_true_issen_posture := 0.0

## Per-action adjustments, ADDED to the authored value by WeaponActionTuning (0 = authored). Tick offsets are
## simulation ticks (60/s); startup/recovery shorten with negative values. Windows after startup shift with it.
@export var first_light_startup_ticks := 0
@export var first_light_recovery_ticks := 0
@export var third_light_startup_ticks := 0
## Added to the third light's arc_max_distance (metres).
@export var third_light_reach_m := 0.0
@export var launcher_startup_ticks := 0
## Added to the launcher's arc_max_distance (metres).
@export var launcher_arc_m := 0.0

## Null = the built-in katana meshes under Motor/ArmRig/Forearm/Sword.
@export var rig_scene: PackedScene
@export var offhand_rig_scene: PackedScene
## Same format as WeaponPresenter.POSES; entries are merged over the defaults.
@export var pose_overrides: Dictionary = {}
@export var trail: WeaponTrailStyle
## Active-skill gesture geometry is presentation only. Paired arcs use both equipped hands;
## optional per-hand tints override the skill's authored fx_color.
@export var skill_gesture: SkillGesture = SkillGesture.OPEN_BLADE
@export var skill_gesture_tints: Array[Color] = []

## Guard pose (AshGuardPoses): directions are Vector3(right, up, forward) relative to the body and give where the weapon's
## long axis (hilt to tip) points. Keys: "main" (right hand), "off" (left hand, optional), "reach" >= 0 (pulls a chain rig
## taut). Empty = the default weapon's pose.
@export var guard_pose: Dictionary = {}
## style_event -> status/posture profile applied to an enemy the action hits (read by EnemyStatus). Keys of a profile:
## posture_gain (float), burn {dps, seconds}, chill {slow 0..1, seconds}, grapple {pull_m}.
@export var status_profiles: Dictionary = {}
## True when the rig animates the attack itself (a bow draw): the rigged body plays idle instead of a melee swing clip.
@export var rig_drives_attack := false
## Silhouette of the shared ground launcher. Presentation only: the CombatAction still owns its hit.
@export var launcher_pose: StringName = &"rising_cut"
## Rigged-body (superhero / UAL) attack clips, as clip kinds the body animator resolves: sword | jab | cross | cast.
## light cycles by combo step; empty = the animator default. Heavy, dive, spin and orbit actions use heavy, counters use counter.
## Angle below the horizontal of the aerial Heavy dive: 90 = cleave straight down (swords), 45 = diagonal kick (gauntlets).
@export_range(30.0, 90.0, 1.0) var air_dive_pitch_degrees := 90.0
@export var body_light_clips: Array[StringName] = []
@export var body_heavy_clip: StringName = &"sword"
@export var body_counter_clip: StringName = &"jab"

## dash/heavy/charge/grapple/light/finish from the action tags, falling back to the id text.
static func role_of(action: CombatAction) -> StringName:
	if action == null:
		return &""
	for role in ROLES:
		if action.tags.has(role):
			return role
	var text := String(action.action_id)
	for role in [&"dash", &"heavy", &"light"]:
		if text.contains(String(role)):
			return role
	return &""

## Collapses roles to light / heavy / dash for lunge, armor and trail colour.
static func swing_role(action: CombatAction) -> StringName:
	var role := role_of(action)
	if role == &"charge" or role == &"grapple":
		return &"heavy"
	if role == &"finish":
		return &"light"
	return role

func find_action(action_id: StringName) -> CombatAction:
	for action in actions:
		if action != null and action.action_id == action_id:
			return action
	return null

## Contract check used by tests; returns a list of problems (empty = ok).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id == &"":
		problems.append("id is empty")
	if animation_library == null:
		problems.append("animation_library is null")
	else:
		for key in [&"idle_anim", &"move_anim"]:
			if not animation_library.has_animation(key):
				problems.append("library lacks %s" % key)
		for action in actions:
			if action != null and not animation_library.has_animation(action.animation_key):
				problems.append("library lacks clip %s" % action.animation_key)
	for ref in [opener_id, neutral_heavy_id, dash_action_id]:
		if ref != &"" and find_action(ref) == null:
			problems.append("unresolved action %s" % ref)
	var refs: Array[StringName] = []
	refs.append_array(light_chain)
	refs.append_array(heavy_by_step)
	refs.append_array(charge_release_ids)
	refs.append_array(grapple_action_ids)
	for ref in refs:
		if find_action(ref) == null:
			problems.append("unresolved action %s" % ref)
	if charge_action_id != &"" and (find_action(charge_action_id) == null or charge_release_ids.is_empty() or charge_level_ticks.size() != charge_release_ids.size()):
		problems.append("charge configuration inconsistent")
	if deflect_mode == &"counter_action" and find_action(deflect_counter_action_id) == null:
		problems.append("deflect counter action unresolved")
	return problems

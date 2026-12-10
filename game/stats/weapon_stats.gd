class_name AshWeaponStats
extends RefCounted
## Derived, read-only weapon sheet for the UI. Every number comes from the WeaponDef and its
## CombatAction resources (60 ticks/s); nothing is authored here. Ratings are 1..5, min-max
## normalised across every weapon in WeaponRegistry (plus the def being asked about).
##
## Keys of for_weapon(def): id, display_name, epithet, lore, element, damage {light, heavy, finisher},
## light_chain {hits, damage_total, duration_ticks, dps}, attack_speed_ticks,
## reach {light_m, heavy_m, max_m, min_m, arc_half_angle_deg}, posture {light, heavy, finisher, per_chain},
## statuses [{id, kind, strength, text}], special [String], charge_levels, ratings {power, speed, reach,
## control, difficulty}.

const TICKS_PER_SECOND := 60.0
const RATING_KEYS: Array[String] = ["power", "speed", "reach", "control", "difficulty"]
const LEGACY_SPHERE_REACH := 1.25
## Optional payload extras a weapon (e.g. a bow) may carry; read when present, never required.
const PROJECTILE_KEYS: Array[StringName] = [&"projectile_speed_mps", &"projectile_range_m", &"pierce", &"pierce_count", &"projectile_count"]

static func for_weapon(def: WeaponDef) -> Dictionary:
	var out := _describe(def)
	var raws: Dictionary = {}
	var own_id: StringName = def.id if def != null else &""
	raws[own_id] = out["_raw"]
	for id in WeaponRegistry.owned_ids():
		var other := WeaponRegistry.get_def(id)
		if other == null or other.id == own_id:
			continue
		raws[other.id] = _describe(other)["_raw"]
	var ratings: Dictionary = {}
	for key in RATING_KEYS:
		ratings[key] = _rate(raws, own_id, key)
	out["ratings"] = ratings
	out.erase("_raw")
	return out

static func _ticks(seconds: float) -> int:
	return int(round(seconds * TICKS_PER_SECOND))

static func _action_ticks(action: CombatAction) -> int:
	return _ticks(action.startup_seconds) + _ticks(action.active_seconds) + _ticks(action.recovery_seconds)

static func _num(action: CombatAction, key: StringName) -> float:
	return float(action.payload.get(key, 0.0)) if action != null else 0.0

## Damage instances one use of the action can land on one target.
static func _hits(action: CombatAction) -> int:
	if action == null:
		return 0
	if action.multi_hit and action.hit_reset_policy == CombatAction.HitResetPolicy.RESET_PER_WINDOW:
		return maxi(action.hit_windows.size(), 1)
	return 1

static func _damage(action: CombatAction) -> float:
	return _num(action, &"damage") * float(_hits(action))

static func _reach_of(action: CombatAction) -> float:
	if action == null:
		return 0.0
	if action.arc_angle_samples <= 1:
		return LEGACY_SPHERE_REACH
	return action.arc_max_distance + action.arc_radius

static func _posture_of(action: CombatAction) -> float:
	if action == null:
		return 0.0
	var style := String(action.payload.get(&"style_event", ""))
	var gain := EnemyStatus.posture_for_event({"style_event": style})
	if gain < 0.0:
		gain = AshElite.posture_for_style(style)
	return gain + _num(action, &"poise_damage")

static func _status_of(action: CombatAction) -> Dictionary:
	var event := {"style_event": String(action.payload.get(&"style_event", ""))}
	var explicit: Variant = action.payload.get(&"status", null)
	if explicit is Dictionary:
		event["status"] = explicit
	return EnemyStatus.profile_for(event)

static func _describe(def: WeaponDef) -> Dictionary:
	var out: Dictionary = {
		"id": &"", "display_name": "", "epithet": "", "lore": "", "element": &"none",
		"damage": {"light": 0.0, "heavy": 0.0, "finisher": 0.0},
		"light_chain": {"hits": 0, "damage_total": 0.0, "duration_ticks": 0, "dps": 0.0},
		"attack_speed_ticks": 0,
		"reach": {"light_m": 0.0, "heavy_m": 0.0, "max_m": 0.0, "min_m": 0.0, "arc_half_angle_deg": 0.0},
		"posture": {"light": 0.0, "heavy": 0.0, "finisher": 0.0, "per_chain": 0.0},
		"statuses": [], "special": [] as Array[String], "charge_levels": 0,
		"ratings": {},
		"_raw": {"power": 0.0, "speed": 0.0, "reach": 0.0, "control": 0.0, "difficulty": 0.0},
	}
	if def == null:
		return out
	out["id"] = def.id
	out["display_name"] = def.display_name if def.display_name != "" else String(def.id).capitalize()
	out["epithet"] = def.epithet
	out["lore"] = def.lore
	out["element"] = def.element

	var chain: Array[CombatAction] = []
	for id in def.light_chain:
		var step := def.find_action(id)
		if step != null:
			chain.append(step)
	if chain.is_empty():
		var opener := def.find_action(def.opener_id)
		if opener != null:
			chain.append(opener)
	var heavy := def.find_action(def.neutral_heavy_id)
	if heavy == null and not def.heavy_by_step.is_empty():
		heavy = def.find_action(def.heavy_by_step[0])
	var finisher: CombatAction = chain.back() if not chain.is_empty() else null
	var first: CombatAction = chain.front() if not chain.is_empty() else null

	var total := 0.0
	var hits := 0
	var ticks := 0
	var posture_chain := 0.0
	for step in chain:
		total += _damage(step)
		hits += _hits(step)
		ticks += _action_ticks(step)
		posture_chain += _posture_of(step)
	var dps := total / (float(ticks) / TICKS_PER_SECOND) if ticks > 0 else 0.0
	var first_startup := _ticks(first.startup_seconds) if first != null else 0
	out["damage"] = {"light": _damage(first), "heavy": _damage(heavy), "finisher": _damage(finisher)}
	out["light_chain"] = {"hits": hits, "damage_total": total, "duration_ticks": ticks, "dps": dps}
	out["attack_speed_ticks"] = first_startup
	out["posture"] = {"light": _posture_of(first), "heavy": _posture_of(heavy), "finisher": _posture_of(finisher), "per_chain": posture_chain}

	var reach_light := 0.0
	var reach_max := 0.0
	var half_angle := 0.0
	var reach_min := INF
	for step in chain:
		reach_light = maxf(reach_light, _reach_of(step))
	for action in def.actions:
		if action == null or (action.hit_windows.is_empty() and _num(action, &"damage") <= 0.0):
			continue
		reach_max = maxf(reach_max, _reach_of(action))
		half_angle = maxf(half_angle, action.arc_half_angle_degrees)
		reach_min = minf(reach_min, action.arc_min_distance if action.arc_angle_samples > 1 else 0.0)
	out["reach"] = {"light_m": reach_light, "heavy_m": _reach_of(heavy), "max_m": reach_max, "min_m": 0.0 if reach_min == INF else reach_min, "arc_half_angle_deg": half_angle}

	# Statuses (first sighting per kind wins) and projectile extras, over every action.
	var statuses: Array = []
	var kinds: Dictionary = {}
	var special: Array[String] = []
	var projectile := false
	var pierce := false
	for action in def.actions:
		if action == null:
			continue
		var profile := _status_of(action)
		for kind in ["burn", "chill", "grapple"]:
			if profile.has(kind) and not kinds.has(kind):
				kinds[kind] = true
				statuses.append(_status_entry(kind, profile[kind], action.action_id))
		for key in PROJECTILE_KEYS:
			if action.payload.has(key):
				projectile = true
				if key == &"pierce" or key == &"pierce_count":
					pierce = pierce or float(action.payload[key]) > 0.0
		if action.tags.has(&"projectile") or action.tags.has(&"ranged"):
			projectile = true
		if action.tags.has(&"pierce"):
			pierce = true
	out["statuses"] = statuses
	if projectile:
		special.append("Projectile" + _projectile_text(def))
	if pierce:
		special.append("Pierce")
	var levels := def.charge_release_ids.size() if def.charge_action_id != &"" else 0
	out["charge_levels"] = levels
	if levels > 0:
		special.append("Charge: %d levels" % levels)
	if not def.grapple_action_ids.is_empty():
		special.append("Grapple")
	if def.deflect_mode == &"counter_action":
		special.append("Counter on perfect guard")
	if def.guard_chip > 0.0:
		special.append("Guard chip %d%%" % int(round(def.guard_chip * 100.0)))
	out["special"] = special

	var control := float(statuses.size()) + posture_chain / 20.0 + _num(heavy, &"hitstun_seconds") + float(levels) * 0.5
	var difficulty := 0.5 * float(chain.size()) + float(levels) + maxf(12.0 - float(def.perfect_guard_ticks), 0.0) / 4.0
	difficulty += 1.0 if not def.grapple_action_ids.is_empty() else 0.0
	difficulty += 1.0 if def.deflect_mode == &"counter_action" else 0.0
	difficulty += 1.0 if projectile else 0.0
	var cadence := float(first_startup) / TICKS_PER_SECOND + 0.25 * float(ticks) / TICKS_PER_SECOND / maxf(float(hits), 1.0)
	out["_raw"] = {
		"power": dps + _damage(heavy) * 0.25,
		"speed": 1.0 / (cadence + 0.01),
		"reach": reach_max,
		"control": control,
		"difficulty": difficulty,
	}
	return out

static func _projectile_text(def: WeaponDef) -> String:
	for action in def.actions:
		if action != null and action.payload.has(&"projectile_speed_mps"):
			return " (%.0f m/s)" % float(action.payload[&"projectile_speed_mps"])
	return ""

static func _status_entry(kind: String, data: Variant, action_id: StringName) -> Dictionary:
	var strength := 0.0
	var text := kind.capitalize()
	if data is Dictionary:
		var d := data as Dictionary
		if kind == "burn":
			strength = float(d.get("dps", 0.0)) * float(d.get("seconds", 0.0))
			text = "Burn %.0f dps for %.0f s" % [float(d.get("dps", 0.0)), float(d.get("seconds", 0.0))]
		elif kind == "chill":
			strength = float(d.get("slow", 0.0))
			text = "Chill %d%% slow for %.0f s" % [int(round(strength * 100.0)), float(d.get("seconds", 0.0))]
		elif kind == "grapple":
			strength = float(d.get("pull_m", 0.0))
			text = "Grapple pull %.1f m" % strength
	return {"id": action_id, "kind": StringName(kind), "strength": strength, "text": text}

## Min-max rating of one metric among all raws; a flat pool maps to 3.
static func _rate(raws: Dictionary, id: StringName, key: String) -> int:
	var lo := INF
	var hi := -INF
	for k in raws:
		var v := float((raws[k] as Dictionary).get(key, 0.0))
		lo = minf(lo, v)
		hi = maxf(hi, v)
	if not raws.has(id) or hi - lo < 0.000001:
		return 3
	var mine := float((raws[id] as Dictionary).get(key, 0.0))
	return clampi(int(round(1.0 + 4.0 * (mine - lo) / (hi - lo))), 1, 5)

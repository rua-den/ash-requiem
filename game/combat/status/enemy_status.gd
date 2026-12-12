class_name EnemyStatus
extends Node3D
## Burn / chill / shatter state for one enemy (AshGrunt and AshElite), plus its visuals.
##
## Status data rides on the hit event. CombatActionValidator only allows the seven declared payload
## keys, so weapon actions name their effect through style_event and PROFILES maps it; a hit event may
## also carry an explicit "status" dictionary and/or "posture_gain" which win over the table.
##
## Profile keys: posture_gain (float), burn {dps, seconds}, chill {slow 0..1, seconds}, grapple {pull_m}.
## Rules: a fire hit on a chilled enemy or an ice hit on a burning one shatters: burn and chill are
## consumed together for +SHATTER_DAMAGE damage, +SHATTER_POSTURE posture and a steam burst.

const BURN_TICK_SECONDS := 0.25
const SHATTER_DAMAGE := 15.0
const SHATTER_POSTURE := 20.0
const MIN_SPEED_SCALE := 0.15
const BURN_STYLE := "burn_tick"
const SHATTER_STYLE := "shatter"

const FIRE := {"burn": {"dps": 5.0, "seconds": 3.0}}
const ICE := {"chill": {"slow": 0.4, "seconds": 3.0}}
const BOTH := {"burn": {"dps": 5.0, "seconds": 3.0}, "chill": {"slow": 0.4, "seconds": 3.0}}

const PROFILES := {
	"gauntlets_light_1_hit": {"posture_gain": 10.0},
	"gauntlets_light_2_hit": {"posture_gain": 10.0},
	"gauntlets_light_3_hit": {"posture_gain": 10.0},
	"gauntlets_light_finish_hit": {"posture_gain": 18.0},
	"gauntlets_heavy_rise_hit": {"posture_gain": 20.0},
	"gauntlets_heavy_rise_2_hit": {"posture_gain": 35.0},
	"gauntlets_heavy_dive_hit": {"posture_gain": 55.0},
	"gauntlets_dash_attack_hit": {"posture_gain": 15.0},
	"gauntlets_heavy_counter_hit": {"posture_gain": 45.0},
	"twin_blades_light_1_hit": FIRE,
	"twin_blades_light_2_hit": ICE,
	"twin_blades_light_3_hit": FIRE,
	"twin_blades_light_4_hit": ICE,
	"twin_blades_light_finish_hit": FIRE,
	"twin_blades_heavy_orbit_hit": BOTH,
	"twin_blades_dash_attack_hit": BOTH,
	"chain_whip_heavy_grapple_hit": {"grapple": {"pull_m": 1.2}},
	"chain_whip_dash_attack_hit": {"posture_gain": 12.0},
	"chain_whip_heavy_spin_hit": {"posture_gain": 14.0},
}

var host: Node3D
var burn_dps := 0.0
var burn_ticks_left := 0
var chill_left := 0.0
var chill_slow := 0.0
var shatter_count := 0
var burn_damage_dealt := 0.0
var fx: AshStatusFx
var _accum := 0.0
var _time := 0.0

static func attach(p_host: Node3D) -> EnemyStatus:
	var status := EnemyStatus.new()
	status.name = "EnemyStatus"
	status.host = p_host
	p_host.add_child(status)
	return status

static func profile_for(event: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var style := String(event.get("style_event", ""))
	if PROFILES.has(style):
		out = (PROFILES[style] as Dictionary).duplicate(true)
	var explicit: Variant = event.get("status", null)
	if explicit is Dictionary:
		out.merge(explicit, true)
	if event.has("posture_gain"):
		out["posture_gain"] = float(event["posture_gain"])
	return out

## Posture an enemy should take from this event, or -1.0 when the profile does not specify one.
static func posture_for_event(event: Dictionary) -> float:
	var p := profile_for(event)
	return float(p.get("posture_gain", -1.0))

static func is_status_damage(style: String) -> bool:
	return style == BURN_STYLE or style == SHATTER_STYLE

func _ready() -> void:
	fx = AshStatusFx.new()
	add_child(fx)
	if host.has_method("is_broken"):
		fx.set_height_scale(1.5)
	_sync_process()

## Extra slows from outside sources (e.g. a ward), keyed by source; the strongest wins.
var external_slows: Dictionary = {}

func set_external_slow(source: StringName, scale: float) -> void:
	if scale >= 1.0:
		external_slows.erase(source)
	else:
		external_slows[source] = clampf(scale, MIN_SPEED_SCALE, 1.0)

func clear_external_slow(source: StringName) -> void:
	external_slows.erase(source)

func speed_scale() -> float:
	var s := 1.0
	if chill_left > 0.0:
		s = maxf(1.0 - chill_slow, MIN_SPEED_SCALE)
	for v in external_slows.values():
		s = minf(s, float(v))
	return s

func is_burning() -> bool:
	return burn_ticks_left > 0

func is_chilled() -> bool:
	return chill_left > 0.0

func get_status() -> Dictionary:
	return {
		"burn_s": float(burn_ticks_left) * BURN_TICK_SECONDS - _accum if burn_ticks_left > 0 else 0.0,
		"chill_s": maxf(chill_left, 0.0),
		"slow": chill_slow if chill_left > 0.0 else 0.0,
	}

func apply_burn(dps: float, seconds: float) -> void:
	if dps <= 0.0 or seconds <= 0.0:
		return
	var ticks := maxi(int(round(seconds / BURN_TICK_SECONDS)), 1)
	if burn_ticks_left <= 0:
		_accum = 0.0
	burn_dps = maxf(burn_dps, dps) if burn_ticks_left > 0 else dps
	burn_ticks_left = maxi(burn_ticks_left, ticks)
	_sync_process()

func apply_chill(slow: float, seconds: float) -> void:
	if slow <= 0.0 or seconds <= 0.0:
		return
	chill_slow = maxf(chill_slow, clampf(slow, 0.0, 0.95)) if chill_left > 0.0 else clampf(slow, 0.0, 0.95)
	chill_left = maxf(chill_left, seconds)
	_sync_process()

func clear() -> void:
	burn_ticks_left = 0
	burn_dps = 0.0
	chill_left = 0.0
	chill_slow = 0.0
	_accum = 0.0
	if fx != null:
		fx.set_burning(false)
		fx.set_chilled(false)
	_sync_process()

## Full reset for a recycled enemy (also forgets counters and external slows).
func reset() -> void:
	clear()
	external_slows.clear()
	shatter_count = 0
	burn_damage_dealt = 0.0
	_time = 0.0

## Called by the enemy after it survived a real (non-status) hit.
func on_hit(event: Dictionary) -> void:
	var p := profile_for(event)
	var burn: Dictionary = p.get("burn", {})
	var chill: Dictionary = p.get("chill", {})
	var fire := not burn.is_empty()
	var ice := not chill.is_empty()
	if (fire and is_chilled()) or (ice and is_burning()):
		shatter()
		return
	if fire:
		apply_burn(float(burn.get("dps", 0.0)), float(burn.get("seconds", 0.0)))
	if ice:
		apply_chill(float(chill.get("slow", 0.0)), float(chill.get("seconds", 0.0)))

func shatter() -> void:
	clear()
	shatter_count += 1
	var receiver: HitReceiver = host.get("receiver")
	if receiver != null and receiver.is_alive():
		receiver.apply_damage({"damage": SHATTER_DAMAGE, "style_event": SHATTER_STYLE, "posture_gain": SHATTER_POSTURE})
	var scale_factor := 1.5 if host.has_method("is_broken") else 1.0
	AshStatusFx.shatter_burst(host.get_parent(), host.global_position + Vector3(0, 1.1 * scale_factor, 0), scale_factor)

func _physics_process(delta: float) -> void:
	if host == null or not is_instance_valid(host):
		return
	var receiver: HitReceiver = host.get("receiver")
	if receiver == null or not receiver.is_alive():
		if burn_ticks_left > 0 or chill_left > 0.0:
			clear()
		return
	if receiver.is_feedback_held():
		return
	if chill_left > 0.0:
		chill_left -= delta
		if chill_left <= 0.0:
			chill_left = 0.0
			chill_slow = 0.0
	if burn_ticks_left > 0:
		_accum += delta
		while _accum >= BURN_TICK_SECONDS - 1e-6 and burn_ticks_left > 0:
			_accum -= BURN_TICK_SECONDS
			burn_ticks_left -= 1
			var amount := burn_dps * BURN_TICK_SECONDS
			if not receiver.apply_damage({"damage": amount, "style_event": BURN_STYLE}).is_empty():
				burn_damage_dealt += amount
		if burn_ticks_left <= 0:
			burn_dps = 0.0
			_accum = 0.0
	if fx != null:
		fx.set_burning(burn_ticks_left > 0)
		fx.set_chilled(chill_left > 0.0)
	_sync_process()

## The visual clock (_process) only matters while a status is on; idle enemies pay no per-frame callback.
func _sync_process() -> void:
	set_process(burn_ticks_left > 0 or chill_left > 0.0)

func _process(delta: float) -> void:
	_time += delta

## Blends status colour into the enemy materials after the enemy has chosen its own tint/glow.
func apply_tint(mats: Array) -> void:
	var burning := burn_ticks_left > 0
	var chilled := chill_left > 0.0
	if not burning and not chilled:
		return
	var flick := 0.5 + 0.5 * sin(_time * 19.0) * sin(_time * 7.3)
	for e in mats:
		var m: ShaderMaterial = e["mat"]
		var albedo: Color = m.get_shader_parameter(&"albedo")
		var energy := float(m.get_shader_parameter(&"hit_energy"))
		if chilled:
			albedo = albedo.lerp(Color(0.55, 0.82, 1.0), 0.45)
			if energy < 1.0:
				m.set_shader_parameter(&"hit_glow", Color(0.3, 0.65, 1.0))
				m.set_shader_parameter(&"hit_energy", 0.7)
				energy = 0.7
		if burning and energy < 1.5:
			m.set_shader_parameter(&"hit_glow", Color(1.0, 0.4, 0.08))
			m.set_shader_parameter(&"hit_energy", 0.6 + 1.1 * flick)
			albedo = albedo.lerp(Color(1.0, 0.45, 0.2), 0.18)
		m.set_shader_parameter(&"albedo", albedo)

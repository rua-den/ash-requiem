class_name AshAirborneBody
extends RefCounted
## Vertical state of a launched enemy: launch, per-hit hang, juggle budget, forced fall, landing, get-up.
## Owned by an enemy (grunt, caster); the enemy applies `height` to its node. Ticks with the enemy's delta.

var tuning: AshAerialTuning
var airborne := false
var height := 0.0
var vy := 0.0
var hang_left := 0.0
## Hits taken since the launch (juggle counter).
var air_hits := 0
var air_time := 0.0
var forced_fall := false
var knocked_down := false
var getup_left := 0.0
var immune_left := 0.0
var launches := 0
var last_air_hits := 0
var last_landing_knockdown := false

func _init(p_tuning: AshAerialTuning = null) -> void:
	tuning = p_tuning if p_tuning != null else AshAerialTuning.shared()

func reset() -> void:
	airborne = false
	height = 0.0
	vy = 0.0
	hang_left = 0.0
	air_hits = 0
	air_time = 0.0
	forced_fall = false
	knocked_down = false
	getup_left = 0.0
	immune_left = 0.0
	launches = 0
	last_air_hits = 0
	last_landing_knockdown = false

static func launch_y(event: Dictionary) -> float:
	var value: Variant = event.get("launch_velocity_mps", Vector3.ZERO)
	return (value as Vector3).y if value is Vector3 else 0.0

## Applies a hit event. launch y > 0 launches an eligible grounded body; any hit on an airborne body is a
## juggle hit; launch y < 0 spikes it. Returns &"launched", &"juggled", &"spiked" or &"none" (ordinary hit).
func apply_event(event: Dictionary, eligible: bool) -> StringName:
	var y := launch_y(event)
	if airborne:
		if y < 0.0:
			spike(-y)
			return &"spiked"
		juggle_hit()
		return &"juggled"
	if y > 0.0 and eligible and can_launch():
		launch(y)
		return &"launched"
	return &"none"

## A grounded body may be launched when it is neither getting up nor inside the relaunch immunity.
func can_launch() -> bool:
	return not airborne and getup_left <= 0.0 and immune_left <= 0.0

func launch(launch_vy: float) -> void:
	airborne = true
	vy = maxf(launch_vy, 0.0)
	hang_left = 0.0
	air_hits = 0
	air_time = 0.0
	forced_fall = false
	knocked_down = false
	getup_left = 0.0
	launches += 1

## Any hit on a suspended body: refreshes the (decaying) hang, or forces the fall once the budget is spent.
func juggle_hit() -> void:
	if not airborne:
		return
	air_hits += 1
	var hang := tuning.hang_seconds * pow(tuning.hang_decay, float(air_hits - 1))
	if air_hits > tuning.max_air_hits or hang < tuning.min_hang_seconds:
		force_fall()
		return
	hang_left = hang
	var pop := tuning.hit_pop_mps * pow(tuning.hang_decay, float(air_hits - 1))
	vy = maxf(vy, pop)

func force_fall() -> void:
	forced_fall = true
	hang_left = 0.0
	vy = minf(vy, 0.0)

## Air finisher / slam: knocks the body down hard.
func spike(speed: float) -> void:
	if not airborne:
		return
	air_hits += 1
	forced_fall = true
	knocked_down = true
	hang_left = 0.0
	vy = -maxf(speed, tuning.spike_min_speed_mps)

## Advances the air arc. Returns true on the tick the body lands.
func step(delta: float) -> bool:
	if not airborne:
		return false
	air_time += delta
	var gravity_scale := 1.0
	if forced_fall:
		gravity_scale = tuning.forced_fall_gravity_scale
	elif hang_left > 0.0:
		gravity_scale = tuning.hang_gravity_scale
		hang_left = maxf(hang_left - delta, 0.0)
	vy = maxf(vy - tuning.gravity_mps2 * gravity_scale * delta, -tuning.fall_speed_max_mps)
	if air_time >= tuning.max_air_seconds and not forced_fall:
		force_fall()
	height += vy * delta
	if height >= tuning.max_height_m:
		height = tuning.max_height_m
		vy = minf(vy, 0.0)
	if height <= 0.0 and vy <= 0.0:
		_land()
		return true
	return false

func _land() -> void:
	last_air_hits = air_hits
	last_landing_knockdown = knocked_down or forced_fall
	airborne = false
	height = 0.0
	vy = 0.0
	hang_left = 0.0
	getup_left = tuning.knockdown_getup_seconds if last_landing_knockdown else tuning.getup_seconds
	immune_left = getup_left + tuning.relaunch_immunity_seconds
	air_hits = 0

## Get-up and immunity timers (runs every frame the enemy is alive, hitstop excepted).
func tick_timers(delta: float) -> void:
	if getup_left > 0.0:
		getup_left = maxf(getup_left - delta, 0.0)
	if immune_left > 0.0 and not airborne:
		immune_left = maxf(immune_left - delta, 0.0)

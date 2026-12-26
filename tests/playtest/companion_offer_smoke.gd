extends SmokeBase
## Offering souls to Kagari (Morthis plan 2.3) in the real arena: tap heals, holding offers, letting go heals, a hit
## loses it, a ready Kagari takes nothing, and the shared tuning is never touched.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/companion_offer_smoke.gd

const Room := preload("res://game/campaign/morthis/companion/test_room.gd")

var _room: Node
var _she: AshCompanionKagari
var _souls: AshSoulDirector
var _player: Node3D
var _key_code := 0
var _given := 0
var _lost := 0

func _run() -> void:
	_room = Room.new()
	root.add_child(_room)
	await _room.ready_room
	_she = _room.companion
	_souls = _room.arena.souls
	_player = _room.player
	input_target = _player
	for event: InputEvent in InputMap.action_get_events(&"absorb_souls"):
		if event is InputEventKey:
			_key_code = (event as InputEventKey).physical_keycode
	_souls.offered.connect(func(_count: int, value: int) -> void: _given += value)
	_souls.absorb_lost.connect(func(_reason: String) -> void: _lost += 1)
	await _frames(10)
	var startup := _souls.rules.tuning.absorb_startup_ticks
	_check(_souls.rules.tuning.offer_ticks == 18 and (load(AshSoulDirector.TUNING_PATH) as AshSoulTuning).offer_ticks == 0,
		"the run offers on a copy; the shared tuning stays at 0")

	# Ready: holding heals.
	await _drop(2)
	_key(_key_code, true)
	await _frames(startup + 60)
	_key(_key_code, false)
	_check(_given == 0 and _player.health == 62.0, "with her ready, holding heals (hp %.0f)" % _player.health)

	await _spend_her()
	# A tap heals as ever.
	await _drop(2)
	var ratio: float = _she.recharge_ratio()
	_tap(_key_code)
	await _frames(startup + 40)
	_check(_given == 0 and _player.health == 62.0 and _she.recharge_ratio() - ratio < 0.06, "a tap heals (hp %.0f)" % _player.health)
	# Let go during the offer: an ordinary absorb.
	await _drop(2)
	_key(_key_code, true)
	await _frames(startup + 8)
	_check(_souls.rules.offering and _room.arena.hud.absorb_ring.offering, "past the wind-up the hold is an offer, and the ring says so")
	_check(_player.absorbing, "Kane stays rooted")
	_key(_key_code, false)
	await _frames(40)
	_check(_given == 0 and _player.health == 62.0, "letting go on the way heals (hp %.0f)" % _player.health)
	# A hit loses it.
	await _drop(2)
	_key(_key_code, true)
	await _frames(startup + 8)
	_player.receive_enemy_attack({"damage": 5.0, "attacker_position": Vector3(0, 0, -2), "attacker_id": 77, "unblockable": true, "attack": "test"})
	await _frames(3)
	_key(_key_code, false)
	await _frames(40)
	_check(_lost == 1 and _given == 0 and _souls.rules.souls.size() == 1 and not _souls.rules.offering, "a hit loses the offer; the soul stays")
	# Held through: it goes to her.
	_player.reset_player()
	_player.health = 50.0
	_room.place(Vector3.ZERO)
	await _frames(3)
	ratio = _she.recharge_ratio()
	var before_offer: Dictionary = _she.command_state()
	var health: float = _player.health
	_key(_key_code, true)
	await _frames(startup + _she.offer_ticks() + 3)
	_check(not _player.absorbing and not _souls.rules.souls.is_empty(), "the souls set off and Kane is free")
	var pickup := _souls.get_child(0) as Node3D
	var first: float = pickup.global_position.distance_to(_she.global_position)
	await _frames(6)
	_check(not is_instance_valid(pickup) or pickup.global_position.distance_to(_she.global_position) < first, "they fly to her")
	await _frames(60)
	_key(_key_code, false)
	var gained: float = (_she.recharge_ratio() - ratio) * AshCompanionKagari.TUNING.recharge_ticks
	var waited := startup + _she.offer_ticks() + 69
	_check(_given == 2 and _player.health == health, "the offer completes and heals nothing (%d, hp %.0f)" % [_given, _player.health])
	_check(absf(gained - (2.0 * 300.0 + waited)) <= 6.0, "each value takes 300 ticks off (%.0f over %d)" % [gained, waited])
	var after_offer: Dictionary = _she.command_state()
	var ticks_gained: float = (before_offer.seconds_left - after_offer.seconds_left) * AshGardenClock.PER_SECOND
	_check(before_offer.phase == "recharge" and after_offer.phase == "recharge"
		and absf(ticks_gained - gained) <= 0.001 and after_offer.ratio < before_offer.ratio,
		"an offered soul reduces the displayed seconds and remaining ratio immediately")
	_souls.offer_to(null)
	_check(_souls.rules.tuning.offer_ticks == 0, "offering switches off again")
	await _offer_during_crack()
	_finish("COMPANION_OFFER")

func _offer_during_crack() -> void:
	_she.clear()
	_tap(KEY_U)
	for i in 400:
		if _she._zone_spent():
			break
		await physics_frame
	var tuning: AshCompanionTuning = AshCompanionKagari.TUNING
	_she.offer(ceili(tuning.recharge_ticks / tuning.offer_value_ticks))
	var waiting: Dictionary = _she.command_state()
	_check(waiting.phase == "spent" and waiting.reason == "WAIT FOR ZONE" and waiting.seconds_left > 0.0
		and _she.command() == "not_ready", "a full recharge during the crack still waits for the zone")
	await _frames(ceili(tuning.zone.crack_ticks) + 2)
	_check(_she.command_state().phase == "still" and _she.command_state().ratio == 0.0,
		"the next STILL is ready when the cracked zone goes away")

## STILL, then wait out the zone: she is now recharging.
func _spend_her() -> void:
	_tap(KEY_U)
	for i in 400:
		if _she._zone_spent():
			break
		await physics_frame
	await _frames(30)

## A hurt Kane at the origin with one soul of `value` at his side.
func _drop(value: int) -> void:
	_player.reset_player()
	_player.health = 50.0
	_room.place(Vector3.ZERO)
	_souls.rules.souls.clear()
	await _frames(3)
	_souls.rules.spawn(Vector3(2.5, 0.0, 0.0), value, _souls.tick)
	await _frames(2)

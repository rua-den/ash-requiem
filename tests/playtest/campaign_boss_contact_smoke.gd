extends "res://tests/playtest/support/issen_arena_harness.gd"
## Exercises the native receivers and their reaction queues. The full chapter
## smokes drive the physical attacks and verify each campaign settlement.

const Watch := preload("res://game/campaign/nocthar/boss/watch.gd")
const Keeper := preload("res://game/campaign/azrakar/boss/keeper.gd")
const Royal := preload("res://game/campaign/throne/boss/malachar.gd")
const AZRAKAR: PackedScene = preload("res://game/campaign/azrakar/boss/azrakar.tscn")
const MALACHAR: PackedScene = preload("res://game/campaign/throne/boss/malachar.tscn")
const BossContact := preload("res://game/campaign/feedback/boss_contact.gd")

var _receipts: Array[Dictionary] = []

func _run() -> void:
	IsolatedUserConfig.begin("campaign_boss_contact")
	GameSettings.set_damage_numbers_enabled(true)
	await _open_arena(&"katana", 22)
	_nocthar()
	_azrakar()
	_malachar()
	_check(_arena.kills == 0 and _arena.mastery._moves_seen.is_empty() and _arena.mastery.absorbed_base_value == 0,
		"feedback sends no kill, Mastery, or cinder credit")
	await _close_arena()
	IsolatedUserConfig.end()
	_finish("CAMPAIGN_BOSS_CONTACT_SMOKE")

func _nocthar() -> void:
	var watch: Watch = Watch.new()
	_arena.add_child(watch)
	watch.setup(_player, 7)
	watch.hit_taken.connect(_observe)
	watch.begin(true)
	var gallery: HitReceiver = watch.forms[watch.real_slot].socket
	var silent: Dictionary = _feedback()
	_check(gallery.apply_damage(_hit(1)).is_empty() and watch.finished and watch.pool.health == 181.25,
		"the gallery lesson advances without an accepted damage receipt")
	_check(not watch._health_panel.visible and _feedback() == silent, "gallery leaves the meter and hit feedback off")
	watch.begin(false)
	var true_slot: int = watch.real_slot
	var actual: HitReceiver = watch.forms[true_slot].socket
	var decoy: HitReceiver = watch.forms[(true_slot + 1) % watch.count].socket
	var panel: Rect2 = watch._health_panel.get_rect()
	_check(watch._health_panel.visible and watch._health_meter.value == watch.pool.health, "one meter shows the shared pool")
	_check(decoy.apply_damage(_hit(2)).is_empty()
		and actual.apply_damage(_hit(2, &"burn_tick")).is_empty(), "projection and status contacts are refused")
	watch.darkened = true
	_check(actual.apply_damage(_hit(3)).is_empty() and _feedback() == silent and watch.pool.health == 181.25,
		"dark, false, and status contacts never produce paid feedback")
	watch._relight()
	actual = watch.forms[watch.real_slot].socket
	var before: Dictionary = _feedback()
	var paid: Dictionary = actual.apply_damage(_hit(4))
	_check(not paid.is_empty() and actual.apply_damage(_hit(4)).is_empty(), "exactly one accepted result per authentic swing")
	_check(_one_feedback(before) and watch._health_meter.value == 169.25, "authentic hit feeds one cue, number and combo increment")
	_check(_is_receipt(paid, watch.pool.receiver_id), "Nocthar publishes immutable canonical HP and attack identity")
	watch._relight()
	actual = watch.forms[watch.real_slot].socket
	_check(watch._health_panel.get_rect() == panel and watch._health_meter.value == 169.25,
		"relight moves no health UI and never resets vitality")
	before = _feedback()
	paid = actual.apply_damage(_hit(5, &"heavy_finish_hit", 200.0))
	_check(_one_feedback(before) and _is_receipt(paid, watch.pool.receiver_id), "different heel shares the same accepted identity")
	_check(watch.finished and not watch._health_panel.visible and watch._health_meter.value == 0.0,
		"subdual hides the shared health meter")

func _azrakar() -> void:
	var keeper: Keeper = _arena._spawn_grunt(AZRAKAR, Vector3(4.0, 0.0, 0.0)) as Keeper
	keeper.set_physics_process(false)
	keeper.hit_taken.connect(_observe)
	var receiver: HitReceiver = keeper.receiver
	var before: Dictionary = _feedback()
	_check(receiver.apply_damage(_hit(6, &"burn_tick")).is_empty() and _feedback() == before,
		"Azrakar refuses a status tick with no feedback")
	var paid: Dictionary = receiver.apply_damage(_hit(7))
	receiver.drain_reactions(keeper._received)
	receiver.drain_reactions(keeper._received)
	_check(_one_feedback(before) and _is_receipt(paid, receiver.receiver_id), "Azrakar drains an accepted hit exactly once")
	_check(is_equal_approx(keeper._look.bar._hp_ratio, receiver.health / receiver.max_health),
		"Azrakar's native meter follows the authoritative receiver")
	before = _feedback()
	paid = receiver.apply_damage(_hit(8, &"heavy_finish_hit", 1000.0))
	receiver.drain_reactions(keeper._received)
	_check(_one_feedback(before) and _is_receipt(paid, receiver.receiver_id) and keeper.yielded and not keeper._look.bar.visible,
		"last hit is fed before Azrakar surrenders and hides his health")
	before = _feedback()
	_check(receiver.apply_damage(_hit(9)).is_empty() and _feedback() == before, "surrendered Azrakar refuses further hits")

func _malachar() -> void:
	var royal: Royal = _arena._spawn_grunt(MALACHAR, Vector3(-4.0, 0.0, 0.0)) as Royal
	royal.set_physics_process(false)
	royal.hit_taken.connect(_observe)
	royal.set_wings()
	var receiver: HitReceiver = royal.receiver
	var before: Dictionary = _feedback()
	_check(receiver.apply_damage(_hit(10)).is_empty() and _feedback() == before and receiver.health == 80.0,
		"sealed Stone Wings hold HP, style, and feedback")
	royal.set_window(true)
	_check(receiver.apply_damage(_hit(11, &"burn_tick")).is_empty() and _feedback() == before,
		"an open ward still turns away status-only damage")
	var paid: Dictionary = receiver.apply_damage(_hit(12))
	royal.set_window(false)
	royal.set_window(false)
	_check(_one_feedback(before) and _is_receipt(paid, receiver.receiver_id) and not royal.open,
		"closing the window drains the last accepted hit exactly once")
	_check(is_equal_approx(royal._look.bar._hp_ratio, receiver.health / receiver.max_health),
		"Stone Wings' one health row follows the accepted hit")
	before = _feedback()
	royal.set_window(true)
	paid = receiver.apply_damage(_hit(13, &"heavy_finish_hit", 1000.0))
	royal.set_window(false)
	_check(_one_feedback(before) and _is_receipt(paid, receiver.receiver_id) and royal.submitted and not royal._look.bar.visible,
		"final accepted contact feeds feedback before crown surrender")

func _hit(instance: int, style: StringName = &"light_opener_hit", damage: float = 12.0) -> Dictionary:
	return {"damage": damage, "style_event": style, "attack_instance": instance, "latched_direction": Vector3.FORWARD}

func _observe(_boss: Node, accepted: Dictionary) -> void:
	_receipts.append(accepted)

func _is_receipt(source: Dictionary, receiver_id: int) -> bool:
	var receipt: Dictionary = _receipts.back() if not _receipts.is_empty() else {}
	return not source.is_empty() and receipt.is_read_only() and receipt.get(BossContact.MARKER, false) \
		and receipt.get("receiver_id") == receiver_id and receipt.get("attack_instance") == source.get("attack_instance") \
		and receipt.get("health_before") == source.get("health_before") and receipt.get("health_after") == source.get("health_after")

func _feedback() -> Dictionary:
	var audio_hits: int = 0
	for sound: String in ["hit_armor", "hit_armor_heavy", "hit_flesh_light", "hit_flesh_heavy", "hit_armored_clank"]:
		audio_hits += int(root.get_node("AudioDirector").play_counts.get(sound, 0))
	return {
		"receipts": _receipts.size(), "sounds": audio_hits,
		"numbers": get_nodes_in_group(AshDamageNumber.LABEL_GROUP).size(), "combo": _arena.style_meter.combo,
	}

func _one_feedback(before: Dictionary) -> bool:
	var after: Dictionary = _feedback()
	for key: String in ["receipts", "sounds", "numbers", "combo"]:
		if int(after[key]) != int(before[key]) + 1:
			print("CONTACT_COUNT ", key, " before=", before[key], " after=", after[key])
			return false
	return true

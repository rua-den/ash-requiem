extends RefCounted
## Style hookup of the playtest arena: read-only listeners that feed combat events into the StyleMeter, the run stats
## and the skill tree mastery tracker. Nothing here writes combat state. The arena binds the player once and every
## enemy it spawns (pooled enemies keep their connections, hence the is_connected guards).

const BossContact := preload("res://game/campaign/feedback/boss_contact.gd")

var _style: StyleMeter
var _stats: AshRunStats
var _mastery: MasteryTracker
## The bound player's Demon Energy: offence and Issen rows fill it (the meter decides what counts).
var _energy: AshDemonEnergy
## Presentation listener; it binds the same player and enemies, bosses included.
var fx: AshCombatFx

func _init(style: StyleMeter, stats: AshRunStats, mastery: MasteryTracker) -> void:
	_style = style
	_stats = stats
	_mastery = mastery

func bind_player(player: Node) -> void:
	_energy = player.get("demon_energy")
	if fx != null:
		fx.bind_player(player, _style)
	if player.has_signal("damaged"):
		player.connect("damaged", _on_damaged)
	if player.has_signal("issen_performed"):
		player.connect("issen_performed", _on_issen)
	if player.has_signal("issen_chain"):
		player.connect("issen_chain", _on_issen_chain)
	if player.has_signal("weapon_switched"):
		player.connect("weapon_switched", _on_weapon_switched)

func bind_enemy(enemy: Node) -> void:
	if fx != null:
		fx.bind_enemy(enemy)
	bind_hit_source(enemy)
	if enemy.has_signal("died") and not enemy.is_connected("died", _on_died):
		enemy.connect("died", _on_died)

func bind_hit_source(source: Node) -> void:
	if source.has_signal("hit_taken") and not source.is_connected("hit_taken", _on_hit):
		source.connect("hit_taken", _on_hit)

func _on_damaged(result: Dictionary) -> void:
	match String(result.get("outcome", "")):
		"hit":
			_style.record(&"damage_taken")
		"dodge":
			_style.record(&"dodge")
		"perfect_guard":
			_style.record(&"perfect_guard")
			_mastery.on_perfect_guard()
	_stats.observe_style(_style.snapshot())

func _on_weapon_switched(_slot: int, def: WeaponDef, _cancel: bool) -> void:
	if def != null:
		_style.note_weapon_switch(def.id)
		_mastery.on_weapon_used(def.id)

func _on_issen_chain(count: int, _kind: String, _target: Node) -> void:
	_feed(_style.record(&"issen_chain"))
	if count > 1:
		_stats.on_issen("chain")  # The primary strike already updated mastery and its kind.
	_stats.observe_style(_style.snapshot())

func _on_issen(kind: String, _target: Node) -> void:
	_feed(_style.record(StringName("issen_" + kind)))
	_mastery.on_issen()
	_stats.on_issen(kind)
	_stats.observe_style(_style.snapshot())

func _on_hit(enemy: Variant, event: Dictionary) -> void:
	var move := String(event.get("style_event", ""))
	# Issen strikes score through issen_performed; burn/shatter ticks are not player moves.
	if move.begins_with("issen") or EnemyStatus.is_status_damage(move):
		return
	# Farming protection is per life: the pool reuses nodes, the arena gives every spawn a fresh stable id.
	var target := &""
	if enemy is Object and is_instance_valid(enemy):
		var life: Variant = (enemy as Object).get("stable_id")
		target = StringName(str(life if life != null else (enemy as Object).get_instance_id()))
	_feed(_style.record(&"hit", StringName(move), target, int(event.get("attack_instance", 0))))
	if not event.get(BossContact.MARKER, false):
		_mastery.on_hit(move)
	_stats.observe_style(_style.snapshot())

func _feed(row: Dictionary) -> void:
	if _energy != null and not row.is_empty():
		_energy.on_style_row(row)

func _on_died(enemy: Node = null) -> void:
	if is_instance_valid(enemy) and enemy.has_meta(AshBurster.SELF_BURST):
		return  # the burster killed itself: not the player's kill
	var finisher := &""
	var receiver := enemy.get_node_or_null("HitReceiver") as HitReceiver if is_instance_valid(enemy) else null
	# Live health, not the event's health_after: the weapon matchup corrects it after the event was written.
	if receiver != null and receiver.health <= 0.0:
		finisher = StringName(receiver.last_event.get("style_event", &""))
	_style.record(&"kill", finisher)
	_stats.observe_style(_style.snapshot())

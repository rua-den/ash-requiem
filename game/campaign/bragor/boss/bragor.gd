extends AshElite
## Damage travels through the normal hit receiver and receipt. Plates may react only to
## accepted hits, one plate per opening. Its final state emits subdued, not an arena kill.
signal subdued(body: Node3D)
signal plate_broken(remaining: int)

const RULES := preload("res://game/campaign/bragor/boss/forge_rules.tres")
const LOOK_PATH := "res://game/campaign/bragor/art/bragor_look.gd"
const PLATE_COUNT := 3
var plates_left := PLATE_COUNT
var dents := 0
var yielded := false
var _spent := false
var _was_open := false
var _chain_secured := false
var chain: Node3D
var _view: GDScript
var _caption: Label3D

func _ready() -> void:
	super._ready()
	chain = Node3D.new()
	chain.name = "HammerChain"
	chain.position = Vector3(0.75, 1.5, 0.2)
	add_child(chain)
	_caption = _look.make_label(self, "", 70, 18, Color("#ffd9a4"), Color("#201822"), 4.3)
	if ResourceLoader.exists(LOOK_PATH):
		_view = load(LOOK_PATH) as GDScript
		_view.call("dress", self)
	_show_plates()

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	plates_left = PLATE_COUNT
	dents = 0
	yielded = false
	_spent = false
	_was_open = false
	_show_plates()

func _show_plates() -> void:
	if _view != null:
		_view.call("plates", self, plates_left)
		_view.call("opening", self, seam_open())
	if _caption != null:
		_caption.text = "BRAGOR   ·   %d / 3" % plates_left if plates_left > 0 else "BRAGOR   ·   EXPOSED"

func seam_open() -> bool:
	return not _spent and plates_left > 0 and state in [State.RECOVERY, State.STAGGER] and not yielded

func _pick_kind(dist: float) -> void:
	if dist > LUNGE_MIN_DIST:
		_kind = "lunge"
	else:
		_kind = "sweep" if attacks_started % 2 == 0 else "combo"

func chain_available() -> bool:
	return state == State.WINDUP and not yielded and not _chain_secured and plates_left > 0

## Interrupt only the telegraphed hammer swing. A pull does no HP or plate damage,
## never repositions Bragor and never resets the next plate during this opening.
func catch_chain() -> bool:
	if not chain_available():
		return false
	_chain_secured = true
	_end_attack()
	state = State.RECOVERY
	_timer = 0.0
	return true

func _begin_windup(kind: String) -> void:
	_spent = false
	_chain_secured = false
	super._begin_windup(kind)

func _recovery_len() -> float:
	return RULES.recovery_seconds if plates_left > 1 else RULES.last_recovery_seconds

func _apply_visuals() -> void:
	super._apply_visuals()
	var open := seam_open()
	if open != _was_open:
		_was_open = open
		if _view != null:
			_view.call("opening", self, open)

func adjust_campaign_hit(payload: Dictionary) -> Dictionary:
	var style := String(payload.get("style_event", ""))
	var damage := float(payload.get("damage", 0.0))
	var status_tick := EnemyStatus.is_status_damage(style)
	if not yielded and not status_tick and plates_left == 0:
		return payload
	var adapted := payload.duplicate()
	adapted.damage = 0.0
	adapted["plate_contact"] = true
	var precise := style.begins_with("issen")
	var eligible := not _spent and (seam_open() or precise) and damage > 0.0 and not status_tick
	adapted["dent"] = RULES.fast_hits_per_plate if eligible and (precise or style.contains("heavy") or style.contains("slam")) else int(eligible)
	return adapted

func _on_hit(event: Dictionary) -> void:
	if not event.get("plate_contact", false):
		super._on_hit(event)
		return
	if yielded:
		return
	var hit_dents := int(event.get("dent", 0))
	if hit_dents > 0 and not _spent and plates_left > 0:
		dents += hit_dents
		if dents >= RULES.fast_hits_per_plate:
			dents = 0
			_spent = true
			plates_left -= 1
			_show_plates()
			plate_broken.emit(plates_left)
	if plates_left > 0 and hit_dents == 0 and float(event.get("damage", 0.0)) == 0 and not EnemyStatus.is_status_damage(String(event.get("style_event", ""))):
		# Allow posture as a second way to open the seam, but never grind through its HP.
		add_posture(posture_for_style(String(event.get("style_event", ""))))
	hit_taken.emit(self, event)

func _die() -> void:
	if yielded:
		return
	yielded = true
	alive = false
	_end_attack()
	state = State.DEAD
	receiver.enabled = false
	if _director != null:
		_director.unregister(self)
	AshEnemyLifecycle.disable_hurtbox_for_death(hurtbox)
	_show_plates()
	if _caption != null:
		_caption.text = "BRAGOR   ·   YIELDED"
	set_physics_process(false)
	subdued.emit(self)

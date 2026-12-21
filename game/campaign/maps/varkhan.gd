extends AshElite
## A campaign-only Elite variant. Its scene is a separate pool key; the Lab's elites are untouched.
const KIT := preload("res://game/campaign/maps/map_two_boss.gd")
const BELL_RADIUS := 4.05
const EDGE_REACH := 3.12
const CHARGE_REACH := 2.65
var bell_ring: MeshInstance3D
var nameplate: Label3D

func _ready() -> void:
	# Before the stock presenter registers meshes: new armor then shares hits, cues and death dissolve.
	KIT.mount_regalia(model)
	super._ready()
	bell_ring = KIT.make_sweep_ring(self, BELL_RADIUS)
	nameplate = KIT.make_nameplate(self)
	_look.bar.position.y = 5.86
	_look.stagger_label.position.y = 4.58
	_look.armor_label.position.y = 4.76
	for mark in [_cone_tele, _sweep_tele]:
		# Keep attack punctuation near the shoulders in a close camera, not high off-screen.
		mark.mark_height = 4.70
		mark._mark.position.y = 4.70
	KIT.configure(self)

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	if bell_ring != null:
		bell_ring.hide()
	if nameplate != null:
		nameplate.show()

func _pick_kind(dist: float) -> void:
	# At range, close with a rush. Up close, alternate three-cut pressure and an avoidable bell sweep.
	if dist > LUNGE_MIN_DIST:
		_kind = "lunge"
	else:
		_kind = "sweep" if attacks_started % 2 == 0 else "combo"

func _strike_at(target: Variant, dist: float, dmg: float, reach: float, cone_dot: float, unblockable: bool) -> void:
	var actual := reach
	match _kind:
		"sweep":
			actual = BELL_RADIUS
		"combo":
			actual = EDGE_REACH
		"lunge":
			actual = CHARGE_REACH
	super._strike_at(target, dist, dmg, actual, cone_dot, unblockable)

func _recovery_len() -> float:
	# The long recovery after the bell sweep is a deliberate single-weapon punish window.
	return 1.65 if last_kind == "sweep" else super._recovery_len() + 0.10

func _apply_visuals() -> void:
	super._apply_visuals()
	if bell_ring != null:
		bell_ring.visible = _kind == "sweep" and (state == State.WINDUP or state == State.ACTIVE)

func _end_attack() -> void:
	super._end_attack()
	if bell_ring != null:
		bell_ring.hide()

func _die() -> void:
	if nameplate != null:
		nameplate.hide()
	super._die()

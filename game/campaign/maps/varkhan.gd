extends AshElite
## A campaign-only Elite variant. Its scene is a separate pool key; the Lab's elites are untouched.
const KIT := preload("res://game/campaign/maps/map_two_boss.gd")
const BELL_RADIUS := 4.05
const EDGE_REACH := 3.12
const CHARGE_REACH := 2.65
var nameplate: Label3D

func _ready() -> void:
	super._ready()
	nameplate = KIT.make_nameplate(self)
	_look.bar.position.y = 4.45
	_look.stagger_label.position.y = 2.85
	_look.armor_label.position.y = 3.05
	KIT.configure(self)

func reset_for_reuse() -> void:
	super.reset_for_reuse()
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

func _die() -> void:
	if nameplate != null:
		nameplate.hide()
	super._die()

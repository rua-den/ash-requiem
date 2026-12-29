extends AshTargetCandidate
## Stand-in Morthis (M4): the frozen boss calls; a smoke emits his signals.

signal wants_string(at: Vector3, kind: String, tag: String)
signal phase_changed(phase: int)
signal last_knot(at: Vector3)
signal subdued(body)
signal hit_taken(body, event: Dictionary)

var extra_strings := 0
var string_spots: Array[Vector3] = []
var court_rim := PackedVector2Array()
var begun := 0
var raised: Array[Node] = []
var knots_cut := 0
var threatening := false
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var receiver: HitReceiver = $HitReceiver

func setup(_player: Node, _director: Variant, p_stable_id: int, _delay: float, _center: Vector3) -> void:
	stable_id = p_stable_id

func begin() -> void:
	begun += 1
	for i in 2 + extra_strings:
		wants_string.emit(string_spots[i], "g", "0730" if i == 0 else "soldier")

func string_raised(body: Node) -> void:
	raised.append(body)

func knot_cut() -> void:
	knots_cut += 1

func get_threat() -> Dictionary:
	return {"threatening": threatening, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false,
		"position": global_position}

func is_dead() -> bool:
	return false

func get_state_label() -> String:
	return "idle"

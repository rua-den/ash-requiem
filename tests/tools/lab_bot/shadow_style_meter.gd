extends StyleMeter
## Read-only measurement wrapper for the lab bot. The arena's meter behaves exactly like StyleMeter; a second meter
## gets the same event stream without the damage_taken penalty, so habits can be compared apart from being hit.
## It is a re-scoring of the same fight, not a second fight.

var hitless := StyleMeter.new()
## Score gained per event id (before any clamp), for the arena's meter.
var gained_by_event: Dictionary = {}
## Gains of hit events per move id.
var gained_by_move: Dictionary = {}
## Scoring events of the arena's meter, and how many of them the repeated-chain rule scaled down (loop < 1).
var scoring_events := 0
var looped_events := 0


func advance(ticks: int = 1) -> void:
	super(ticks)
	hitless.advance(ticks)


func record(event: StringName, move: StringName = &"", target: StringName = &"", attack: int = 0) -> Dictionary:
	var row := super(event, move, target, attack)
	if not config.penalty_weights.has(event):
		hitless.record(event, move, target, attack)
		if not row.is_empty():
			scoring_events += 1
			looped_events += int(float(row.get("loop", 1.0)) < 1.0)
			var amount := float(row.get("delta", 0.0)) + float(row.get("route_bonus", 0.0))
			gained_by_event[String(event)] = float(gained_by_event.get(String(event), 0.0)) + amount
			if event == &"hit":
				gained_by_move[String(move)] = float(gained_by_move.get(String(move), 0.0)) + amount
	return row


func note_weapon_switch(weapon_id: StringName) -> void:
	super(weapon_id)
	hitless.note_weapon_switch(weapon_id)

extends RefCounted
## Read a boss receiver's accepted loss and feed the existing hit listeners.
## These fights end by subdual, mercy, or surrender. The receipt gives combat
## style and presentation without a death notification or Mastery award.

const MARKER: StringName = &"campaign_boss_contact"

static func present(boss: Node3D, contact: Vector3, receiver: HitReceiver, accepted: Dictionary) -> void:
	var move: String = String(accepted.get("style_event", ""))
	var loss: float = float(accepted.get("health_before", 0.0)) - float(accepted.get("health_after", 0.0))
	if not is_finite(loss) or loss <= 0.0 or EnemyStatus.is_status_damage(move):
		return
	var strong: bool = move.contains("heavy") or move.contains("finish") or move.contains("dash") or move.contains("slam")
	var facing: Vector3 = accepted.get("latched_direction", -boss.global_basis.z)
	var host: Node = boss.get_parent()
	if not move.begins_with("issen"):
		AshHitSpark.spawn(host, contact, facing, Color("dfc59a"), 18 if strong else 14, 6.5, 0.085)
	AshDamageNumber.spawn(host, contact + Vector3.UP * 1.1, loss, strong, AshUiTheme.INK)
	var receipt: Dictionary = accepted.duplicate()
	receipt[MARKER] = true
	receipt["receiver_id"] = receiver.receiver_id
	receipt.make_read_only()
	boss.emit_signal(&"hit_taken", boss, receipt)

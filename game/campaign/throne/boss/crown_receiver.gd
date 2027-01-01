extends HitReceiver
const STONE_HEALTH:=80.0
## STONE_HEALTH is the authored (Normal) threshold; the pool it cuts scales with difficulty.
static func stone_health()->float: return STONE_HEALTH*AshDifficulty.enemy_hp()
func apply_damage(payload:Dictionary)->Dictionary:
	var raw:Variant=payload.get("damage",0)
	if typeof(raw) not in [TYPE_INT,TYPE_FLOAT]: return {}
	var incoming:=float(raw)
	if not is_finite(incoming) or incoming<=0.0: return {}
	var royal:=get_parent()
	if royal.submitted or royal.transferring or EnemyStatus.is_status_damage(String(payload.get("style_event",""))): return {}
	if royal.winged and not royal.open: return {}
	# A single giant strike cannot jump from the human duel straight to a crown.
	if not royal.winged:
		var actual:=minf(incoming,maxf(0,health-stone_health()))
		if actual<=0 or not is_finite(actual): return {}
		var bounded:=payload.duplicate()
		bounded.damage=actual
		bounded.make_read_only()
		return super.apply_damage(bounded)
	return super.apply_damage(payload)

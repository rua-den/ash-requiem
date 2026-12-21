extends KatanaRig
## The chapter sword keeps the stock grip/tip and combat actions but the original Requiem mesh.

const WEAPON_ID := &"katana"
const RequiemMesh := preload("res://game/weapons/katana/requiem/requiem_mesh.gd")

func _build_model() -> Node3D:
	return RequiemMesh.build(SPEC)

extends RefCounted
## Local ground for the campaign's planar combatants. Never snap onto the roof
## of a pillar, across a broken bridge, or down to a different playable level.

static func step(body: Node3D, offset: Vector3, height: float) -> Vector3:
	var floor_y: float = body.get_meta(&"veyr_ground")
	var origin := body.global_position
	origin.y = floor_y
	if offset.is_zero_approx():
		return origin + Vector3.UP * height
	var space := body.get_world_3d().direct_space_state
	var chest := origin + Vector3.UP * 0.82
	var barrier := PhysicsRayQueryParameters3D.create(chest, chest + offset + offset.normalized() * 0.34, 1)
	var hit := space.intersect_ray(barrier)
	if not hit.is_empty():
		offset = offset.slide(hit.normal)
		offset.y = 0.0
	var dest := origin + offset
	var sample := PhysicsRayQueryParameters3D.create(dest + Vector3.UP * 0.46, dest - Vector3.UP * 0.51, 1)
	var ground := space.intersect_ray(sample)
	if ground.is_empty() or ground.normal.y < 0.70:
		return origin + Vector3.UP * height
	body.set_meta(&"veyr_ground", ground.position.y)
	return ground.position + Vector3.UP * height

extends RefCounted
## Enemy roster mechanics of the playtest arena: where a new enemy goes (the spawn ring), pool acquire, placement,
## setup and the stable id counter, plus returning an enemy to its pool. The arena keeps the `grunts` array (shared by
## reference with the player's target candidates), the signal connections and the kill bookkeeping.
##
## Determinism: `ring_position` consumes the arena's seeded RNG in a fixed order (one randf only when the player is
## near the centre, then one randf_range) and does so even when the caller passes an explicit position, so seeded
## runs and the tutorial keep identical spawn sequences.

var rng: RandomNumberGenerator
var next_id: int
var spawn_radius: float

func _init(p_rng: RandomNumberGenerator, first_id: int, p_spawn_radius: float) -> void:
	rng = p_rng
	next_id = first_id
	spawn_radius = p_spawn_radius

## A point of the spawn ring, biased to the side away from the player (anywhere when the player stands near the centre).
func ring_position(player_pos: Vector3) -> Vector3:
	var away := Vector2(-player_pos.x, -player_pos.z)
	var base_angle := away.angle() if away.length() > 1.0 else rng.randf() * TAU
	var angle := base_angle + rng.randf_range(-0.9, 0.9)
	var pos := Vector3(cos(angle) * spawn_radius, 0.0, sin(angle) * spawn_radius)
	pos.x = clampf(pos.x, -spawn_radius, spawn_radius)
	pos.z = clampf(pos.z, -spawn_radius, spawn_radius)
	return pos

## Acquires an enemy of `scene` from the pool and puts it into play at `at`, or on the ring when `at` is not finite.
func spawn(pool: AshEnemyPool, scene: PackedScene, at: Vector3, arena: Node3D, player: Node3D, director: Node, arena_radius: float) -> Node:
	var enemy: Node = pool.acquire(scene)
	var player_pos := Vector3.ZERO
	var motor := player.get_node_or_null("Motor") as Node3D
	if motor != null:
		player_pos = motor.global_position
	var pos := ring_position(player_pos)
	if at.is_finite():
		pos = at
	if enemy.has_method("unpark"):
		enemy.unpark(pos)
	else:
		enemy.position = pos
		arena.add_child(enemy)
	if enemy.has_method("setup"):
		enemy.setup(player, director, next_id, arena_radius)
	enemy.set("speed_mult", VowRun.enemy_speed_mult())  # Hastened Dead Vow; 1.0 unless the tree flag, a Vow and a non-Training run
	next_id += 1
	return enemy

## Hands an enemy back to its pool (its `recycler`), or frees it when it has none. Does not touch the director: a
## token holder removed this way stays in the director until its reset (existing behaviour, see the plan doc).
static func recycle(enemy: Node) -> void:
	var recycler: Variant = enemy.get("recycler")
	if recycler is Callable and (recycler as Callable).is_valid():
		(recycler as Callable).call(enemy)
	else:
		enemy.queue_free()

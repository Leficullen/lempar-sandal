extends RefCounted
## Help for your own aim. The simulation is not touched: these only choose the
## angle that is sent to it, so bots get none of it.

const TALL := 1.45  # about to the top of a child's head
const WIDE := 0.4
const NEAR := deg_to_rad(8.0)  # how close an aim has to be before it is helped
const LEAD := 0.5  # of the way to where a runner is heading


## The other child drawn under `mouse`, or {}. The camera looks down at a slant,
## so the ground behind the cursor is well beyond the feet of whoever is under it.
static func under(camera: Camera3D, mouse: Vector2, players: Array, me: int) -> Dictionary:
	var best := {}
	var near := INF
	for p: Dictionary in players:
		if p.id == me or not p.alive:
			continue
		var feet := camera.unproject_position(Vector3(p.x, 0, p.z))
		var head := camera.unproject_position(Vector3(p.x, TALL, p.z))
		var wide := absf(camera.unproject_position(Vector3(p.x + WIDE, 0, p.z)).x - feet.x)
		var off := mouse.distance_to(Geometry2D.get_closest_point_to_segment(mouse, feet, head))
		if off <= wide and off < near:
			best = p
			near = off
	return best


## `angle`, unless it is close to an enemy: then toward that enemy, part of the
## way ahead if they are running. `speed` is the sandal's and `run` the enemy's.
static func assist(angle: float, players: Array, me: Dictionary, speed: float, run: float) -> float:
	var best := angle
	var near := NEAR
	for p: Dictionary in players:
		if p.team == me.team or not p.alive:
			continue
		var to := Vector2(p.x - me.x, p.z - me.z)
		var ahead := to
		if p.moving:
			ahead += Vector2.from_angle(p.yaw) * run * (to.length() / speed) * LEAD
		var off := minf(absf(angle_difference(to.angle(), angle)), absf(angle_difference(ahead.angle(), angle)))
		if off < near:
			near = off
			best = ahead.angle()
	return best

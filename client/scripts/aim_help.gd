extends RefCounted
## Help for your own aim. The simulation is not touched: these only choose the
## angle and strength that are sent to it, so bots get none of it.

const TALL := 1.45  # about to the top of a child's head
const WIDE := 0.4
const NEAR := deg_to_rad(8.0)  # how close an aim has to be before it is helped
const LEAD := 0.5  # of the way to where a runner is heading
const FINGER := 0.055  # of the screen's height: how near a tap counts
## The flight of a thrown sandal, as in server/game.
const AHEAD := 0.45  # in front of the thrower
const AIRBORNE := 0.73  # seconds before it first lands
const REACH := 13.5  # about as far as the hardest throw still knocks a child out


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


## The other child a tap or click at `at` means, or {}: like `under`, but
## forgiving, as children are small on a phone.
static func tapped(camera: Camera3D, at: Vector2, players: Array, me: int) -> Dictionary:
	var reach := camera.get_viewport().get_visible_rect().size.y * FINGER
	var best := {}
	var near := reach
	for p: Dictionary in players:
		if p.id == me or not p.alive:
			continue
		var feet := camera.unproject_position(Vector3(p.x, 0, p.z))
		var head := camera.unproject_position(Vector3(p.x, TALL, p.z))
		var off := at.distance_to(Geometry2D.get_closest_point_to_segment(at, feet, head))
		if off < near:
			best = p
			near = off
	return best


## The strength, 0 to 1, that carries a sandal to a child `distance` away while
## it is still in the air, without sending it much further.
static func power_to(distance: float, slowest: float, fastest: float) -> float:
	var speed := (distance - AHEAD) / AIRBORNE + 1.0
	return clampf((speed - slowest) / (fastest - slowest), 0.0, 1.0)


## Whether a tapped throw can get from `from` to `to`: near enough, and with no
## obstacle in the way for it to bounce off.
static func reachable(from: Vector2, to: Vector2, obstacles: Array) -> bool:
	return from.distance_to(to) <= REACH and obstacles.all(func(o: Dictionary) -> bool:
		return Geometry2D.segment_intersects_circle(from, to, Vector2(o.x, o.z), o.r) < 0.0)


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

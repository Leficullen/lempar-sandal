extends Node3D
## Dust at running feet, and for a dodge a burst of dust with speed lines behind.
## It only reads the players' state; the server decides how they move.
## All dust is one MultiMesh, so fourteen children cost two draw calls.

signal dodged(id: int)

const CAPACITY := 160
const STEP_GAP := 0.19  # seconds between puffs behind a running child
const LINE_TIME := 0.24
const SPRAY := Color(0.93, 0.98, 1.0)
const DUST := Color(0.97, 0.85, 0.66)
## Speed lines: height, sideways offset, width.
const LINES := [[0.25, -0.26, 0.09], [0.7, 0.05, 0.14], [1.1, 0.26, 0.09]]
const TINTS := [Color("ffd6c8"), Color("cfe0ff")]  # a little of each team's colour

var water := -INF  # the z of the water's edge: feet beyond it splash

var _many := MultiMesh.new()
var _puffs: Array[Dictionary] = []  # a ring buffer as long as the MultiMesh
var _next := 0
var _ribbons := ImmediateMesh.new()
var _kids := {}  # id -> {"wait": float, "dodging": bool, "trail": Array, "team": int}


func _init() -> void:
	var dot := SphereMesh.new()
	dot.radius = 0.5
	dot.height = 1.0
	dot.radial_segments = 8
	dot.rings = 4
	var mat := _flat()
	dot.material = mat
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_colors = true
	_many.mesh = dot
	_many.instance_count = CAPACITY
	_puffs.resize(CAPACITY)
	for i in CAPACITY:
		_hide(i)
		_puffs[i] = {}
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = _many
	var lines := MeshInstance3D.new()
	lines.mesh = _ribbons
	lines.material_override = mat
	for node in [dust, lines]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-30, -1, -20), Vector3(60, 4, 40))
		add_child(node)


func _flat() -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	out.vertex_color_use_as_albedo = true
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	return out


## Call once a frame with the drawn children and their simulation state.
func update(kids: Array, players: Array, delta: float) -> void:
	for i in kids.size():
		var p: Dictionary = players[i]
		var kid: Node3D = kids[i]
		var memo: Dictionary = _kids.get_or_add(i, {"wait": 0.0, "dodging": false, "trail": [], "team": p.team})
		var running: bool = p.alive and p.moving
		var dodging: bool = running and p.dodging
		var forward := Vector3(cos(p.yaw), 0, sin(p.yaw))
		if dodging and not memo.dodging:
			dodged.emit(i)
			for n in 6:
				var aside := Vector3(-forward.z, 0, forward.x) * randf_range(-1.6, 1.6)
				_puff(kid.position, aside - forward * randf_range(0.4, 2.0) + Vector3.UP * randf_range(0.3, 0.9),
					randf_range(0.24, 0.38), randf_range(0.3, 0.45), 0.6)
		memo.dodging = dodging
		memo.wait -= delta
		if running and memo.wait <= 0.0:
			memo.wait = 0.03 if dodging else STEP_GAP * randf_range(0.85, 1.15)
			var at := kid.position - forward * 0.25 + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12))
			_puff(at, -forward * 0.6 + Vector3.UP * randf_range(0.25, 0.55),
				randf_range(0.16, 0.26) * (1.3 if dodging else 1.0), randf_range(0.25, 0.4), 0.5)
		for point in memo.trail:
			point.age += delta
		while memo.trail and memo.trail[0].age > LINE_TIME:
			memo.trail.pop_front()
		if dodging:
			memo.trail.append({"at": kid.position, "age": 0.0})
	_step_puffs(delta)
	_draw_lines()


## A ring of dust where something heavy lands.
func burst(at: Vector3, count: int, size: float) -> void:
	for i in count:
		var a := TAU * i / count + randf()
		_puff(at, Vector3(cos(a), 0.3, sin(a)) * randf_range(0.8, 1.7) * size,
			randf_range(0.2, 0.34) * size, randf_range(0.35, 0.55), 0.6)


## Forgets everything, for when the children are put back for a new round.
func clear() -> void:
	_kids.clear()
	_ribbons.clear_surfaces()
	for i in CAPACITY:
		_hide(i)
		_puffs[i] = {}


func _puff(at: Vector3, velocity: Vector3, size: float, life: float, alpha: float) -> void:
	_puffs[_next] = {"at": Vector3(at.x, 0.09, at.z), "v": velocity, "size": size, "life": life,
		"alpha": alpha, "age": 0.0, "wet": at.z < water}
	if at.z < water:  # up rather than along the ground
		_puffs[_next].v = velocity * 0.7 + Vector3.UP * 1.6
		_puffs[_next].alpha = 0.9
	_next = (_next + 1) % CAPACITY


func _hide(i: int) -> void:
	_many.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	_many.set_instance_color(i, Color(DUST, 0.0))


func _step_puffs(delta: float) -> void:
	for i in CAPACITY:
		var puff := _puffs[i]
		if puff.is_empty():
			continue
		puff.age += delta
		var t: float = puff.age / puff.life
		if t >= 1.0:
			_hide(i)
			_puffs[i] = {}
			continue
		puff.v *= exp(-3.5 * delta)
		puff.at += puff.v * delta
		var size: float = puff.size * (0.65 + t * 1.1)
		_many.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(size, size * 0.7, size)), puff.at))
		_many.set_instance_color(i, Color(SPRAY if puff.wet else DUST, puff.alpha * (1.0 - t)))


func _draw_lines() -> void:
	_ribbons.clear_surfaces()
	for memo in _kids.values():
		var trail: Array = memo.trail
		if trail.size() < 2:
			continue
		var along: Vector3 = trail[-1].at - trail[0].at
		var side := Vector3(-along.z, 0, along.x).normalized()
		for line in LINES:
			_ribbons.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in trail.size():
				var strength := 1.0 - clampf(trail[i].age / LINE_TIME, 0.0, 1.0)
				# Thin and faint at the tail, and stopping short of the child.
				var k := strength * (0.2 if i == trail.size() - 1 else 1.0)
				var at: Vector3 = trail[i].at + Vector3.UP * line[0] + side * line[1]
				var half: Vector3 = Vector3.UP * line[2] * 0.5 * k
				for edge in [-half, half]:
					_ribbons.surface_set_color(Color(TINTS[memo.team], 0.95 * strength))
					_ribbons.surface_add_vertex(at + edge)
			_ribbons.surface_end()

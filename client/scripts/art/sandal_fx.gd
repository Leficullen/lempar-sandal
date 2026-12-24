extends Node3D
## How sandals move on screen: tumbling flight, ground shadow, landing dust and
## the stack scattering and rising again. Positions still come from the server;
## this only decides how a sandal looks while it is there.

const MeshKit := preload("res://scripts/art/meshkit.gd")

const RELEASE_TIME := 0.09  # the sandal leaves the hand with the arm, not before
const SCATTER_TIME := 0.62
const RISE_TIME := 0.34
const TRAIL_TIME := 0.4  # long enough to read the whole path of a throw
const STACK_SIZE := 1.4
# The built stack: three sandals on their heels, toes leaning together.
const LEAN := 0.42  # radians from upright
const TOE_GAP := 0.052  # from the middle to each toe, so that they never cross

var _puffs: Array[Dictionary] = []
var _trail: Array[Dictionary] = []
var _ribbon := ImmediateMesh.new()
var _dot: SphereMesh
var _disc: CylinderMesh


func _init() -> void:
	_dot = SphereMesh.new()
	_dot.radial_segments = 8
	_dot.rings = 4
	_dot.radius = 0.5
	_dot.height = 1.0
	_disc = CylinderMesh.new()
	_disc.top_radius = 0.5
	_disc.bottom_radius = 0.5
	_disc.height = 0.002
	_disc.radial_segments = 20
	_disc.rings = 1
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = _ribbon
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := _flat(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ribbon.material_override = mat
	add_child(ribbon)


func _flat(color: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	out.albedo_color = color
	return out


## A dark spot under an airborne sandal, so its height can be read.
func shadow() -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = _disc
	out.material_override = _flat(Color(0.12, 0.05, 0.02, 0.45))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)
	return out


func place_shadow(spot: MeshInstance3D, at: Vector3) -> void:
	var height := maxf(at.y - 0.06, 0.0)
	spot.visible = height > 0.05
	spot.position = Vector3(at.x, 0.012, at.z)
	spot.scale = Vector3.ONE * lerpf(0.42, 0.22, clampf(height / 2.0, 0.0, 1.0))


## Orientation in flight. A throw tumbles; a pass floats nearly flat.
func flight_basis(age: float, heading: float, thrown: bool) -> Basis:
	if thrown:
		return Basis(Vector3.UP, -heading) * Basis(Vector3.UP, age * 11.0) * Basis(Vector3.BACK, age * 17.0)
	return Basis(Vector3.UP, -heading + age * 5.0) * Basis(Vector3.BACK, sin(age * 9.0) * 0.18)


func dust(at: Vector3, count: int, strength: float) -> void:
	for i in count:
		var a := TAU * i / count + randf() * 0.7
		var node := MeshInstance3D.new()
		node.mesh = _dot
		node.material_override = _flat(Color(0.86, 0.68, 0.48, 0.8))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(at.x, 0.07, at.z)
		add_child(node)
		_puffs.append({"node": node, "age": 0.0, "life": randf_range(0.35, 0.6),
			"v": Vector3(cos(a), randf_range(0.25, 0.8), sin(a)) * strength,
			"size": randf_range(0.14, 0.3) * sqrt(strength)})


## Call every frame with the sandal's position; `fast` adds to the trail behind it.
func trail(at: Vector3, fast: bool, delta: float) -> void:
	for point in _trail:
		point.age += delta
	while _trail and _trail[0].age > TRAIL_TIME:
		_trail.pop_front()
	if fast:
		_trail.append({"at": at, "age": 0.0})
	_ribbon.clear_surfaces()
	if _trail.size() < 2:
		return
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _trail.size():
		var along: Vector3 = _trail[mini(i + 1, _trail.size() - 1)].at - _trail[maxi(i - 1, 0)].at
		var side := along.cross(Vector3.UP).normalized()
		var strength := 1.0 - clampf(_trail[i].age / TRAIL_TIME, 0.0, 1.0)
		_ribbon.surface_set_color(Color(1.0, 0.95, 0.6, 0.85 * strength))
		_ribbon.surface_add_vertex(_trail[i].at - side * 0.13 * strength)
		_ribbon.surface_set_color(Color(1.0, 0.95, 0.6, 0.85 * strength))
		_ribbon.surface_add_vertex(_trail[i].at + side * 0.13 * strength)
	_ribbon.surface_end()


func tick(delta: float) -> void:
	for puff in _puffs.duplicate():
		puff.age += delta
		var t: float = puff.age / puff.life
		var node: MeshInstance3D = puff.node
		if t >= 1.0:
			node.queue_free()
			_puffs.erase(puff)
			continue
		puff.v *= exp(-3.5 * delta)
		node.position += puff.v * delta
		node.scale = Vector3(1, 0.7, 1) * puff.size * (0.6 + t * 1.2)
		(node.material_override as StandardMaterial3D).albedo_color.a = 0.8 * (1.0 - t)


## Where stack sandal `i` sits: leaning in the tent, or lying around it.
static func stack_pose(i: int, built: bool) -> Transform3D:
	var a := i * TAU / 3.0 + PI / 2.0  # one faces the usual view
	if built:
		var up := Vector3(-sin(LEAN), cos(LEAN), 0)  # heel to toe
		var face := Vector3(cos(LEAN), sin(LEAN), 0)  # the straps face outward
		var round_it := Basis(Vector3.UP, -a)
		var lean := round_it * Basis(up, face, up.cross(face))
		var length := 0.46 * STACK_SIZE
		var at := round_it * Vector3(TOE_GAP * STACK_SIZE + sin(LEAN) * length / 2.0, cos(LEAN) * length / 2.0 + 0.01, 0)
		return Transform3D(lean.scaled_local(Vector3.ONE * STACK_SIZE), at)
	return Transform3D(Basis(Vector3.UP, a * 2.0).scaled_local(Vector3.ONE * STACK_SIZE),
		Vector3(cos(a + 0.6) * 0.85, 0.024 * STACK_SIZE, sin(a + 0.6) * 0.85))


## Sandal `i`, `age` seconds after the stack is hit: it arcs out, spins, lands
## and bounces once. It ends exactly where `stack_pose(i, false)` puts it.
static func scatter_pose(i: int, age: float) -> Transform3D:
	var from := stack_pose(i, true)
	var to := stack_pose(i, false)
	var t := clampf(age / SCATTER_TIME, 0.0, 1.0)
	var fly := minf(t / 0.75, 1.0)
	var bounce := clampf((t - 0.75) / 0.25, 0.0, 1.0)
	var at := from.origin.lerp(to.origin, 1.0 - pow(1.0 - fly, 2.0))
	at.y = lerpf(from.origin.y, to.origin.y, fly) + sin(PI * fly) * (1.0 + i * 0.3) + sin(PI * bounce) * 0.14
	var turn := from.basis.orthonormalized().slerp(to.basis.orthonormalized(), fly)
	turn = Basis(Vector3(cos(i * 2.1), 0, sin(i * 2.1)), sin(PI * fly * 0.5) * TAU * (1.0 if fly < 1.0 else 0.0)) * turn
	return Transform3D(turn.scaled_local(Vector3.ONE * STACK_SIZE), at)


## Sandal `i` part of the way from the ground to its place; `k` from 0 to 1.
static func lift_pose(i: int, k: float) -> Transform3D:
	var from := stack_pose(i, false)
	var to := stack_pose(i, true)
	var at := from.origin.lerp(to.origin, smoothstep(0.0, 1.0, k))
	at.y += sin(PI * k) * 0.55
	var turn := from.basis.orthonormalized().slerp(to.basis.orthonormalized(), smoothstep(0.1, 0.9, k))
	return Transform3D(turn.scaled_local(Vector3.ONE * STACK_SIZE), at)


## Sandal `i` hopping into the stack, `age` seconds after it is placed. It
## starts from wherever the builder had lifted it to.
static func rise_pose(i: int, age: float, from_k := 0.0) -> Transform3D:
	var t := clampf(age / RISE_TIME, 0.0, 1.0)
	var out := lift_pose(i, lerpf(from_k, 1.0, t))
	var squash := 1.0 + sin(PI * clampf((age - RISE_TIME) / 0.16, 0.0, 1.0)) * 0.18
	out.basis = out.basis.scaled_local(Vector3.ONE * squash)
	return out

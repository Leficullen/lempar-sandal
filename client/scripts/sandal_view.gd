class_name SandalView
extends Node3D
## Draws the throwing sandal and the stack: what they do between the positions
## the simulation reports. Nothing here decides a hit or a point.

signal landed

const Props := preload("res://scripts/art/props.gd")
const Looks := preload("res://scripts/looks.gd")
const Fx := preload("res://scripts/art/sandal_fx.gd")

# The model is 0.46 m long; a child is about 1.6 m tall.
const HAND_SIZE := 0.55  # sized to the palm that holds it
const AIR_SIZE := 1.25  # larger once thrown, so it can be followed
const GROUND := 0.03
const CATCH_UP := 0.18  # from the hand back onto the real path
const BUILD_LIFT := 0.6  # how far up a sandal is when the progress bar is full

var shake := 0.0  # 0 to 1, for the camera
var travel := Vector3.ZERO  # how the loose sandal is moving, metres a second
var flying: Node3D
var stack: Array[Node3D] = []

var _made := {}  # the sandals thrown so far, by their place in Looks.SANDALS
var _fx := Fx.new()
var _shadow: MeshInstance3D
var _stack_shadows: Array[MeshInstance3D] = []
var _release := 0.0  # time left before the throwing arm lets go
var _releaser: Kid
var _hand_offset := Vector3.ZERO
var _catch := 0.0
var _age := 0.0  # seconds since the sandal left a hand
var _was_high := false
var _scatter := -1.0  # seconds since the stack was hit
var _placed: Array[float] = [-1.0, -1.0, -1.0]  # seconds since each was placed
var _lift := 0.0  # how far the builder has raised the next one
var _placed_from := [0.0, 0.0, 0.0]
var _last := Vector3.ZERO
var _heading := 0.0
var _skid_dust := 0.0
var _spin := 0.0  # of a sandal being tossed for fun


func _ready() -> void:
	add_child(_fx)
	flying = Node3D.new()
	add_child(flying)
	show_design(0)
	_shadow = _fx.shadow()
	for strap in [Color("d94a36"), Color("2a78c8"), Color("3d9a52")]:
		var holder := Node3D.new()
		add_child(holder)
		Props.sandal(holder, Color("f4efe2"), strap, strap)
		stack.append(holder)
		_stack_shadows.append(_fx.shadow())


## The one sandal in play looks like that of whoever holds it or last threw it.
func show_design(which: int) -> void:
	if not _made.has(which):
		_made[which] = Looks.make_sandal(flying, which)
	for other in _made:
		_made[other].visible = other == which


## A sandal held by the heel: it carries on from the fingers, flat on the palm.
static func held_pose(kid: Kid) -> Transform3D:
	var hand := kid.hand_transform()
	var along := hand.basis.y
	var face := hand.basis.z
	var turn := Basis(along, face, along.cross(face))
	var grip := along * 0.46 * HAND_SIZE * 0.24 + face * 0.034  # clear of the fingers
	return Transform3D(turn.scaled_local(Vector3.ONE * HAND_SIZE), hand.origin + grip)


## Forget running effects: a new round has started.
func reset() -> void:
	_release = 0.0
	_catch = 0.0
	_scatter = -1.0
	_placed = [-1.0, -1.0, -1.0]
	_lift = 0.0
	shake = 0.0
	travel = Vector3.ZERO


## `kid` is the child the event is about, if any. `swung` is how long ago their
## arm already started throwing, so the sandal does not wait for a second swing.
func on_event(type: String, kid: Kid, state: Dictionary, swung := 0.0) -> void:
	match type:
		"throw", "pass":
			_releaser = kid
			_release = maxf(Fx.RELEASE_TIME - swung, 0.001)
			_age = 0.0
		"knockdown":
			_finish_release()
			_scatter = 0.0
			shake = 0.5
			_fx.dust(Vector3.ZERO, 7, 0.8)
		"hit":
			_finish_release()
			shake = 0.3  # felt, without throwing the view around
			_fx.dust(kid.position, 4, 0.45)
		"place":
			var i := clampi(state.placed - 1, 0, 2)
			_placed[i] = 0.0
			_placed_from[i] = _lift
			_lift = 0.0
		"pickup", "miss", "out", "recover":
			_release = 0.0


func _finish_release() -> void:
	_release = 0.0
	_catch = 0.0


func update(state: Dictionary, kids: Array[Kid], delta: float) -> void:
	shake = maxf(shake - delta * 2.6, 0.0)
	_update_flying(state, kids, delta)
	_update_stack(state, delta)
	_fx.tick(delta)


func _update_flying(state: Dictionary, kids: Array[Kid], delta: float) -> void:
	var s: Dictionary = state.sandal
	var held: bool = s.holder >= 0
	if _release > 0.0:  # still in the hand while the arm swings through
		_release -= delta
		flying.transform = held_pose(_releaser)
		if _release <= 0.0:
			_hand_offset = flying.position - Vector3(s.x, maxf(s.y, GROUND), s.z)
			_catch = CATCH_UP
			_last = flying.position
	elif held:
		show_design(Looks.sandal_of(kids[s.holder].get_meta("look")))
		flying.transform = held_pose(kids[s.holder])
		var lift: float = kids[s.holder].toss_lift()
		if lift > 0.0:  # tossed up for fun, and caught again
			flying.position.y += lift
			flying.rotate_object_local(Vector3.RIGHT, _spin)
			_spin += delta * 20.0
		else:
			_spin = 0.0
		travel = Vector3.ZERO
		_was_high = false
		_last = flying.position
	else:
		_age += delta
		_catch = maxf(_catch - delta, 0.0)
		var real := Vector3(s.x, maxf(s.y, GROUND), s.z)
		var at := real + _hand_offset * (_catch / CATCH_UP)
		if flying.position.distance_to(at) > 4.0:  # put back by the simulation
			flying.position = at
			_last = at
		else:
			flying.position = flying.position.lerp(at, 1.0 - exp(-35.0 * delta))
			if delta > 0.0:
				travel = (flying.position - _last) / delta
		_pose_loose(s.state, delta)
	var airborne: bool = not held and _release <= 0.0 and flying.position.y > GROUND + 0.03
	_fx.place_shadow(_shadow, flying.position)
	_shadow.visible = airborne
	var moved := flying.position - _last
	_fx.trail(flying.position, airborne and s.state in ["shot", "pass"] and moved.length() > 6.0 * delta, delta)
	_last = flying.position


## Turns a sandal that is in the air or on the ground.
func _pose_loose(sandal_state: String, delta: float) -> void:
	var size := Vector3.ONE * minf(AIR_SIZE, HAND_SIZE + _age * 8.0)
	var moved := flying.position - _last
	var speed := Vector2(moved.x, moved.z).length() / maxf(delta, 0.001)
	if speed > 0.5:
		_heading = atan2(moved.z, moved.x)
	if flying.position.y > GROUND + 0.03:
		var turn: Basis = _fx.flight_basis(_age, _heading, sandal_state != "pass")
		flying.basis = turn.scaled_local(size)
		_was_high = flying.position.y > 0.2 or _was_high
		return
	if _was_high:
		_was_high = false
		_fx.dust(flying.position, 4, 0.45)
		landed.emit()
	_skid_dust -= delta
	if speed > 2.0 and _skid_dust <= 0.0:
		_skid_dust = 0.07
		_fx.dust(flying.position, 1, 0.25)
	# Settle flat, keeping the way it was pointing when it landed.
	var flat := Basis(Vector3.UP, flying.basis.get_euler().y)
	flying.basis = flying.basis.orthonormalized().slerp(flat, 1.0 - exp(-24.0 * delta)).scaled_local(size)


func _update_stack(state: Dictionary, delta: float) -> void:
	var scattering: bool = _scatter >= 0.0 and not state.standing
	var before := _scatter
	if _scatter >= 0.0:
		_scatter += delta
	# The next sandal rises with the progress bar and drops if the work stops.
	if state.progress > 0.0:
		_lift = state.progress * BUILD_LIFT
	else:
		_lift = maxf(_lift - delta * 3.0, 0.0)
	for i in 3:
		var node := stack[i]
		if _placed[i] >= 0.0:
			var age: float = _placed[i]
			_placed[i] += delta
			node.transform = _fx.rise_pose(i, _placed[i], _placed_from[i])
			if age < Fx.RISE_TIME and _placed[i] >= Fx.RISE_TIME:
				_fx.dust(Vector3(node.position.x, 0, node.position.z), 3, 0.4)
			if _placed[i] > 0.6:
				_placed[i] = -1.0
		elif state.standing or i < state.placed:
			node.transform = _fx.stack_pose(i, true)
		elif scattering and _scatter < Fx.SCATTER_TIME:
			node.transform = _fx.scatter_pose(i, _scatter)
			var land := Fx.SCATTER_TIME * 0.75
			if before < land and _scatter >= land:
				_fx.dust(node.position, 3, 0.45)
		elif i == state.placed and _lift > 0.0:
			node.transform = _fx.lift_pose(i, _lift)
		else:
			node.transform = _fx.stack_pose(i, false)
		var up: bool = node.position.y > 0.12 and not (state.standing or i < state.placed)
		_fx.place_shadow(_stack_shadows[i], node.position)
		_stack_shadows[i].visible = up

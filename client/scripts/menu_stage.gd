extends Node3D
## Behind the menu, a few children play a short round over and over: one
## throws, the stack scatters, one rebuilds it while another fetches the sandal
## and tosses it back. It is a show only; no game rules run here.

const Props := preload("res://scripts/art/props.gd")
const Fx := preload("res://scripts/art/sandal_fx.gd")
const Looks := preload("res://scripts/looks.gd")
const CREAM := Color("fff3d6")
const LOOP := 6.2  # seconds
const MENU_WIDTH := 560.0  # of the screen, on the left, that the signs cover
const MIDDLE := 1.4  # where along the field the children are gathered
const STACK := Vector3(1.9, 0, 0.9)
const POSE := Vector3(MIDDLE, 0, 2.2)  # where your child stands to be dressed
const LANDING := Vector3(3.0, 0.03, 1.7)
const SCATTER := [Vector3(1.35, 0.03, 1.5), Vector3(2.45, 0.03, 1.45), Vector3(2.25, 0.03, 0.2)]
const STRAPS := [Color("d8432f"), Color("2f6fd1"), Color("3d9a52")]
# team, place in team (which decides the looks), where each stands
const THROWER := [0, 0, Vector3(0.1, 0, 0.35)]
const BUILDER := [0, 1, Vector3(-0.15, 0, -1.5)]
const FETCHER := [1, 0, Vector3(3.3, 0, 0.1)]
const WATCHER := [1, 2, Vector3(2.5, 0, -1.8)]

var camera := Camera3D.new()

var _kids: Array[Kid] = []
var _stack: Array[Node3D] = []
var _thrown := Node3D.new()
var _time := 0.0
var _place := "kampung"
var _look := []  # your own child's, who is the thrower
var _poser: Kid  # your child alone, while you dress them


func _ready() -> void:
	camera.fov = 30
	add_child(camera)
	_cast()
	for i in 3:
		var one := Node3D.new()
		add_child(one)
		Props.sandal(one, CREAM, STRAPS[i], STRAPS[i])
		_stack.append(one)
	add_child(_thrown)
	Looks.make_sandal(_thrown, Looks.sandal_of(_look))


## The four children, each at their place and watching the thrown sandal.
func _cast() -> void:
	for kid in _kids:
		kid.queue_free()
	_kids.clear()
	for who in [THROWER, BUILDER, FETCHER, WATCHER]:
		var kid := Kid.new()
		add_child(kid)
		kid.setup(who[0], who[1], _place, -1, _look if who == THROWER else [])
		kid.position = who[2]
		kid.head_look.target = _thrown
		_kids.append(kid)
		kid.visible = _poser == null
	_face(_kids[0], STACK)
	_face(_kids[1], STACK)
	_face(_kids[2], _kids[0].position + Vector3(0, 0, 2.0))
	_face(_kids[3], STACK + Vector3(-1.0, 0, 1.0))


## Puts them in the clothes of the map: see Kid.setup.
func dress(place: String) -> void:
	if place != _place:
		_place = place
		_cast()


## How your own child looks, or [] for no choice.
func wear(look: Array) -> void:
	if look == _look:
		return
	_look = look
	for old in _thrown.get_children():
		old.queue_free()
	Looks.make_sandal(_thrown, Looks.sandal_of(look))
	if _poser:
		pose(true)
	else:
		_cast()


## Your child alone and close by, in their own clothes, or all of them playing
## again. Call frame() after it.
func pose(on: bool) -> void:
	if _poser:
		_poser.queue_free()
		_poser = null
	for part in _stack:
		part.visible = not on
	if not on:
		_cast()
		return
	for kid in _kids:
		kid.hide()
	_poser = Kid.new()
	add_child(_poser)
	_poser.setup(0, 0, "kampung", -1, _look)
	_poser.position = POSE
	_poser.rotation.y = -PI / 2 + 0.15
	_act(_poser, "hold")  # showing the sandal they throw


## Shows or hides the show, taking the view with it.
func set_shown(on: bool) -> void:
	visible = on
	set_process(on)
	if on:
		camera.make_current()


## Frames the children in the part of the screen that the signs leave free.
func frame(view: Vector2, env: Environment) -> void:
	# Pull back on narrower windows, so that all of them stay in the picture.
	var back := clampf(1.78 / (view.x / view.y), 1.0, 1.5)
	var offset := Vector3(0, 3.2, 10.6) * back
	var per_metre := view.y / 2.0 / (offset.length() * tan(deg_to_rad(camera.fov / 2.0)))
	var target := Vector3(MIDDLE - MENU_WIDTH / 2.0 / per_metre, 0.7, 0)
	if _poser:  # to the left of the board, and larger
		offset *= 0.52
		per_metre /= 0.52
		target = POSE + Vector3(330.0 / per_metre, 0.78, 0)
	camera.position = target + offset
	camera.look_at(target)
	env.fog_depth_begin = offset.length() + 15.0
	env.fog_depth_end = env.fog_depth_begin + 55.0


func _face(kid: Kid, at: Vector3) -> void:
	var toward := at - kid.position
	kid.rotation.y = -atan2(toward.z, toward.x)


func _act(kid: Kid, animation: String) -> void:
	if kid.current == animation:
		return
	kid.current = animation
	kid.player.speed_scale = 1.35 if animation == "run" else 1.0
	kid.player.play(animation, 0.12)


## How far into a stretch of the loop, 0 to 1.
func _part(from: float, to: float) -> float:
	return clampf((_time - from) / (to - from), 0.0, 1.0)


func _arc(from: Vector3, to: Vector3, t: float, height: float) -> Vector3:
	return from.lerp(to, t) + Vector3(0, sin(t * PI) * height, 0)


## Runs a child out from where they stand and, later, back again.
func _go(kid: Kid, home: Vector3, to: Vector3, out_from: float, out_to: float, back_from: float, back_to: float) -> bool:
	var running := false
	if _time >= out_from and _time < out_to:
		_face(kid, to)
		running = true
	elif _time >= back_from and _time < back_to:
		_face(kid, home)
		running = true
	kid.position = home.lerp(to, _part(out_from, out_to)) if _time < back_from else to.lerp(home, _part(back_from, back_to))
	if running:
		_act(kid, "run")
	return running


func _process(delta: float) -> void:
	_time = fmod(_time + delta, LOOP)
	if _poser:
		_thrown.transform = SandalView.held_pose(_poser)
		return
	var thrower := _kids[0]
	var builder := _kids[1]
	var fetcher := _kids[2]

	# The thrower: waits with the sandal, throws, cheers, and catches it again.
	if _time < 0.9 or _time >= 5.5:
		_face(thrower, STACK)
		_act(thrower, "hold")
	elif _time < 1.6:
		_act(thrower, "throw")
	elif _time < 2.7:
		_act(thrower, "cheer")
	else:
		_act(thrower, "idle")

	# The builder cheers, runs in, stacks the sandals and runs back.
	if not _go(builder, BUILDER[2], STACK + Vector3(0, 0, -0.6), 2.4, 3.1, 4.7, 5.4):
		if _time >= 1.6 and _time < 2.4:
			_act(builder, "cheer")
		elif _time >= 3.1 and _time < 4.7:
			_face(builder, STACK)
			_act(builder, "build")
		else:
			_face(builder, STACK)
			_act(builder, "idle")

	# The fetcher goes for the sandal and tosses it back.
	if not _go(fetcher, FETCHER[2], Vector3(LANDING.x, 0, LANDING.z - 0.25), 2.0, 2.8, 3.3, 4.1):
		if _time >= 2.8 and _time < 3.3:
			_act(fetcher, "pickup")
		elif _time >= 4.8 and _time < 5.4:
			_face(fetcher, thrower.position)
			_act(fetcher, "throw")
		elif _time >= 4.1 and _time < 4.8:
			_face(fetcher, thrower.position)
			_act(fetcher, "hold")
		else:
			_act(fetcher, "idle")
	_act(_kids[3], "idle")
	_move_thrown()
	_move_stack()


func _move_thrown() -> void:
	var hit := STACK + Vector3(0, 0.3, 0)
	var holder := -1
	var at := LANDING
	var spin := 0.0
	if _time < 1.12:
		holder = 0
	elif _time < 1.57:
		at = _arc(_kids[0].hand_position(), hit, _part(1.12, 1.57), 0.55)
		spin = _time * 18.0
	elif _time < 1.95:
		at = _arc(hit, LANDING, _part(1.57, 1.95), 0.5)
		spin = _time * 12.0
	elif _time < 3.05:
		at = LANDING
	elif _time < 5.0:
		holder = 2
	elif _time < 5.5:
		at = _arc(_kids[2].hand_position(), _kids[0].hand_position(), _part(5.0, 5.5), 1.2)
		spin = _time * 14.0
	else:
		holder = 0
	if holder >= 0:
		_thrown.transform = SandalView.held_pose(_kids[holder])
		return
	_thrown.position = at
	_thrown.rotation = Vector3(spin * 0.4, spin, 0.0)
	_thrown.scale = Vector3.ONE * SandalView.AIR_SIZE


func _move_stack() -> void:
	for i in 3:
		var built := Fx.stack_pose(i, true)
		built.origin += STACK
		var lying := Transform3D(Basis(Vector3.UP, i * 2.6).scaled_local(Vector3.ONE * Fx.STACK_SIZE), SCATTER[i])
		var out := _part(1.57, 1.95)
		var back := _part(3.45 + i * 0.45, 3.75 + i * 0.45)
		var from := built
		var to := lying
		var t := out
		var height := 0.8 - 0.15 * i
		if back > 0.0:
			from = lying
			to = built
			t = back
			height = 0.3
		var turn := from.basis.orthonormalized().slerp(to.basis.orthonormalized(), t)
		_stack[i].transform = Transform3D(turn.scaled_local(Vector3.ONE * Fx.STACK_SIZE),
			_arc(from.origin, to.origin, t, height))

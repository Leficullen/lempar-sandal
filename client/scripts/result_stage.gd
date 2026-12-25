extends Node3D
## Behind the result: the winning team cheers on both sides of the board, and
## one of the others sits it out. A show only; no game rules run here.

# Where each stands and which way they face: three winners, then one loser.
const PLACES := [
	[Vector3(-2.3, 0, 1.2), -1.25], [Vector3(-3.3, 0, -0.3), -1.0], [Vector3(5.1, 0, 1.0), -1.9],
	[Vector3(6.0, 0, -0.5), -2.1],
]

var camera := Camera3D.new()
var _kids: Array[Kid] = []


func _ready() -> void:
	camera.fov = 30
	add_child(camera)


## Casts the scene for the winning team, or for a draw (below zero).
func celebrate(winner: int, place := "kampung") -> void:
	for kid in _kids:
		kid.queue_free()
	_kids.clear()
	for i in PLACES.size():
		var lost := i == 3
		var team := i % 2 if winner < 0 else (1 - winner if lost else winner)
		var kid := Kid.new()
		add_child(kid)
		kid.setup(team, i % 3, place)
		kid.position = PLACES[i][0]
		kid.rotation.y = PLACES[i][1]
		var animation := "idle" if winner < 0 else ("sit" if lost else "cheer")
		kid.current = animation
		kid.player.play(animation)
		kid.player.seek(i * 0.21, true)  # not all in step
		_kids.append(kid)


## Shows or hides the scene, taking the view with it when shown.
func set_shown(on: bool) -> void:
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if on:
		camera.make_current()


func frame(view: Vector2, env: Environment) -> void:
	# Pull back on narrower windows, so that all of them stay in the picture.
	var back := clampf(1.78 / (view.x / view.y), 1.0, 1.5)
	var offset := Vector3(0, 3.0, 10.6) * back
	var target := Vector3(1.4, 0.9, 0)
	camera.position = target + offset
	camera.look_at(target)
	env.fog_depth_begin = offset.length() + 15.0
	env.fog_depth_end = env.fog_depth_begin + 55.0

extends Node3D
## Behind the result: the best of each team in the middle, with some of the
## winners cheering beside them. A show only; no game rules run here.

const MIDDLE := 1.4
# Where each stands and which way they face: the best of each team, then three
# winners round them.
const BEST := [[Vector3(-0.3, 0, 0.6), -PI / 2 + 0.12], [Vector3(3.1, 0, 0.6), -PI / 2 - 0.12]]
const CROWD := [[Vector3(-2.9, 0, -0.6), -1.2], [Vector3(5.7, 0, -0.6), -1.95], [Vector3(6.6, 0, 0.5), -2.1]]

var camera := Camera3D.new()
var _kids: Array[Kid] = []


func _ready() -> void:
	camera.fov = 30
	add_child(camera)


## Casts the scene for the winning team, or for a draw (below zero). `best` has
## for each team the {slot, look} of its best child, or null.
func celebrate(winner: int, place: String, best: Array) -> void:
	for kid in _kids:
		kid.queue_free()
	_kids.clear()
	for team in 2:
		if best[team] != null:
			_cast(team, best[team].slot, place, best[team].look, BEST[team], "clap" if winner == 1 - team else "cheer")
	for i in CROWD.size():
		var team := i % 2 if winner < 0 else winner
		var slot := i
		if best[team] != null and best[team].slot == slot:
			slot = 3  # not the same child twice
		_cast(team, slot, place, [], CROWD[i], "idle" if winner < 0 else "cheer")


func _cast(team: int, slot: int, place: String, look: Array, spot: Array, animation: String) -> void:
	var kid := Kid.new()
	add_child(kid)
	kid.setup(team, slot, place, -1, look)
	kid.position = spot[0]
	kid.rotation.y = spot[1]
	kid.current = animation
	if animation == "cheer":
		kid.feel("juara", INF)
	kid.player.play(animation)
	kid.player.animation_finished.connect(func(_done: StringName): kid.player.play(animation))  # again and again
	kid.player.seek(_kids.size() * 0.21, true)  # not all in step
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
	var target := Vector3(MIDDLE, 0.9, 0)
	camera.position = target + offset
	camera.look_at(target)
	env.fog_depth_begin = offset.length() + 15.0
	env.fog_depth_end = env.fog_depth_begin + 55.0

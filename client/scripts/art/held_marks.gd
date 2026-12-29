extends Node3D
## What tells everybody a child is held: a dashed ring on the ground, a tag with
## the time left, sweat and tug marks. Also where the grabber's hands go.

const Ui := preload("res://scripts/art/ui_style.gd")
const MeshKit := preload("res://scripts/art/meshkit.gd")
const TAG := Color("ff8a2a")
const HANDS := 0.68  # how high the shirt is taken hold of

var _rings := {}  # the held child's number -> MeshInstance3D
var _grips := {}  # the same -> Node3D, where the hands are
var _list: Array = []  # [the held child, share of the time left]
var _camera: Camera3D
var _marker := Vector2.INF  # where your own "KAMU" marker points
var _over := Control.new()  # under the HUD's layer, over the field
var _clock := 0.0


func _ready() -> void:
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_paint)
	add_child(_over)


## Where the hands of whoever holds child `held` go.
func grip(held: int) -> Node3D:
	if held not in _grips:
		var node := Node3D.new()
		add_child(node)
		_grips[held] = node
	return _grips[held]


## `holds` is [held child, grabber's number, held child's number, share of the
## hold's time left] for every hold there is. `marker` is where the "KAMU" marker
## points on screen, which a tag keeps above.
func show_holds(holds: Array, kids: Array, camera: Camera3D, delta: float, marker := Vector2.INF) -> void:
	_clock += delta
	_camera = camera
	_marker = marker
	_list.clear()
	var seen := {}
	for hold in holds:
		var held: int = hold[1]
		var kid: Node3D = kids[held]
		var at := grip(held)
		# Just short of the held child's middle: the back of the shirt.
		var from: Vector3 = kids[hold[0]].position
		var share := 1.0 - 0.1 / maxf(from.distance_to(kid.position), 0.2)
		at.position = from.lerp(kid.position, share) + Vector3.UP * HANDS
		var ring := _ring(held)
		ring.position = Vector3(kid.position.x, 0.02, kid.position.z)
		ring.rotation.y = _clock * 1.2
		ring.visible = true
		seen[held] = true
		_list.append([kid, hold[2], at])
	for held in _rings:
		if held not in seen:
			_rings[held].visible = false
	_over.queue_redraw()


func _ring(held: int) -> MeshInstance3D:
	if held not in _rings:
		var kit := MeshKit.new()
		for i in 12:
			var from := TAU * i / 12.0
			for j in 3:
				var a := from + TAU * j * 0.018
				kit.blob(Vector3(cos(a) * 0.46, 0.0, sin(a) * 0.46), Vector3(0.035, 0.008, 0.035), TAG, 0.0, 6, 4)
		var node := kit.node(self, 0.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings[held] = node
	return _rings[held]


func _paint() -> void:
	for one in _list:
		var kid: Node3D = one[0]
		var top := kid.position + Vector3.UP * 1.74
		if not kid.visible or _camera.is_position_behind(top):
			continue
		var head := _camera.unproject_position(top)
		# Drawn to the children's size on this screen.
		var k := head.distance_to(_camera.unproject_position(top - Vector3.UP * 0.6)) / 46.0
		k = clampf(k, 0.55, 1.5)
		_tag(head, maxf(k, 0.9), one[1])  # the words stay readable on a phone
		_sweat(head, k)
		_tugs(_camera.unproject_position(one[2].position), k)


func _tag(head: Vector2, k: float, left: float) -> void:
	var at := head + Vector2(0, -20) * k
	if absf(_marker.x - at.x) < 66.0 * k + 45.0 and at.y > _marker.y - 82.0 and at.y - 42.0 * k < _marker.y:
		at.y = _marker.y - 82.0  # above your marker, not under it
	var box := Rect2(at + Vector2(-64, -42) * k, Vector2(128, 42) * k)
	_over.draw_style_box(Ui.box(TAG, int(12 * k), int(3 * k), int(4 * k)), box)
	_over.draw_colored_polygon(PackedVector2Array([at + Vector2(-8, -2) * k, at + Vector2(8, -2) * k,
		at + Vector2(0, 11) * k]), Ui.INK)
	var words := box.position + Vector2(0, 22) * k
	_over.draw_string_outline(Ui.font(), words, "DITAHAN!", HORIZONTAL_ALIGNMENT_CENTER, box.size.x,
		int(18 * k), int(6 * k), Ui.INK)
	_over.draw_string(Ui.font(), words, "DITAHAN!", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, int(18 * k),
		Color("fff3d6"))
	var bar := Rect2(box.position + Vector2(13, 29) * k, Vector2(102, 8) * k)  # runs out as the grip does
	_over.draw_rect(bar, Ui.INK)
	_over.draw_rect(Rect2(bar.position + Vector2.ONE * 1.5 * k,
		Vector2((bar.size.x - 3 * k) * clampf(left, 0.0, 1.0), bar.size.y - 3 * k)), Color("fff3a0"))


func _sweat(head: Vector2, k: float) -> void:
	var bob := sin(_clock * 9.0) * 2.0
	for drop in [[Vector2(36, 22), 0.9], [Vector2(43, 42), 1.4], [Vector2(-37, 27), -1.0]]:
		var p: Vector2 = head + (drop[0] + Vector2(0, bob)) * k
		var points := PackedVector2Array()
		for corner in [[0, -9], [4, -2], [5, 2], [3, 6], [0, 7], [-3, 6], [-5, 2], [-4, -2]]:
			points.append(p + Vector2(corner[0], corner[1]).rotated(drop[1]) * k)
		_over.draw_colored_polygon(points, Color("bfe8ff"))
		points.append(points[0])
		_over.draw_polyline(points, Ui.INK, 2.0 * k, true)


## The shirt pulled taut, and the jerk of it.
func _tugs(at: Vector2, k: float) -> void:
	var jerk := 1.0 + 0.18 * sin(_clock * 14.0)
	for degrees in [-112, -90, -68, 68, 90, 112]:
		var way := Vector2.from_angle(deg_to_rad(degrees))
		var from := at + way * 16.0 * k * jerk
		var to := at + way * 29.0 * k * jerk
		_over.draw_line(from, to, Ui.INK, 6.0 * k, true)
		_over.draw_line(from, to, Color("fff3a0"), 3.0 * k, true)

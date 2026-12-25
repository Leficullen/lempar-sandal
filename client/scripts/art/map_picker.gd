extends Control
## The places to play, side by side as signs; the chosen one is painted
## green.

signal picked(map: String)

const Signs := preload("res://scripts/art/signs.gd")
const MAPS := ["kampung", "sekolah", "stulo"]  # as the server names them
const NAMES := ["KAMPUNG", "SEKOLAH", "STULO"]
const GAP := 10.0

var _signs: Array[Signs.Sign] = []


func _init(sign_size: Vector2, cap: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(sign_size.x * MAPS.size() + GAP * (MAPS.size() - 1), sign_size.y)
	for i in MAPS.size():
		var rect := Rect2(Vector2(i * (sign_size.x + GAP), 0), sign_size)
		var one := Signs.sign_button(self, rect, NAMES[i], cap, Signs.TAN, 0.018 if i else -0.015, 0.0, 30 + i)
		one.pressed.connect(func(): picked.emit(MAPS[i]))
		_signs.append(one)


func choose(map: String) -> void:
	for i in MAPS.size():
		_signs[i].repaint(Signs.GREEN if MAPS[i] == map else Signs.TAN)


## Greys the signs for someone who may not choose.
func lock(locked: bool) -> void:
	for one in _signs:
		one.disabled = locked

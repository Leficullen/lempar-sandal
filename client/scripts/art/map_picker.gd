extends Control
## The places to play, side by side as signs; the chosen one is painted
## green.

signal picked(map: String)

const Signs := preload("res://scripts/art/signs.gd")
const MAPS := ["kampung", "sekolah", "nelayan", "stulo"]  # as the server names them
const NAMES := ["KAMPUNG", "SEKOLAH", "NELAYAN", "STULO"]
const GAP := 10.0
## Maps on hold: still in the game, but not offered. To bring one back, take it
## out of this list, for example `const HELD := []`.
const HELD := ["stulo"]

var _signs: Array[Signs.Sign] = []
var _shown := MAPS.filter(offered)


static func offered(map: String) -> bool:
	return map in MAPS and map not in HELD


## `room` is how wide the row may be: the signs narrow to fit in it.
func _init(sign_size: Vector2, cap: float, room := INF) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_size.x = minf(sign_size.x, (room - GAP * (_shown.size() - 1)) / _shown.size())
	size = Vector2(sign_size.x * _shown.size() + GAP * (_shown.size() - 1), sign_size.y)
	for i in _shown.size():
		var map: String = _shown[i]
		var rect := Rect2(Vector2(i * (sign_size.x + GAP), 0), sign_size)
		var one := Signs.sign_button(self, rect, NAMES[MAPS.find(map)], cap, Signs.TAN,
			0.018 if i else -0.015, 0.0, 30 + i)
		one.pressed.connect(func(): picked.emit(map))
		_signs.append(one)


func choose(map: String) -> void:
	for i in _shown.size():
		_signs[i].repaint(Signs.GREEN if _shown[i] == map else Signs.TAN)


## Greys the signs for someone who may not choose.
func lock(locked: bool) -> void:
	for one in _signs:
		one.disabled = locked

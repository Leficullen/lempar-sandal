extends Panel
## The connection at a glance, as phone games show it: signal bars, ping, how
## much it wavers, and the frame rate. When something is off it says which side
## the trouble is on: the network, this device or the server.

const Ui := preload("res://scripts/art/ui_style.gd")
const SIZE := Vector2(186, 34)
const TALL := Vector2(186, 58)  # with the cause underneath
const COLORS := [Color("d8432f"), Color("e09a12"), Color("3d9a52")]  # bad to good

# ping and jitter in ms: above the first is fair, above the second is bad
const PING := [80, 150]
const JITTER := [50, 100]
const SERVER_LATE := 25  # ms a server step may run late before it is its fault
const SLOW_FPS := 40

var level := 2  # 0 bad, 1 fair, 2 good

var _numbers: Label
var _cause: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Ui.box(Ui.PAPER, 14, 3, 4))
	_numbers = Ui.label(self, "", 14)
	_numbers.position = Vector2(34, 5)
	_numbers.size = Vector2(SIZE.x - 38, 22)
	_cause = Ui.label(self, "", 14, Ui.RED)
	_cause.position = Vector2(0, 29)
	_cause.size = Vector2(SIZE.x, 22)


## `ping` is -1 until the first answer and while answers have stopped.
func update(ping: int, jitter: int, server_late: int, fps: int) -> void:
	var network := 0 if ping < 0 else mini(_grade(ping, PING), _grade(jitter, JITTER))
	var slow := fps > 0 and fps < SLOW_FPS
	var cause := ""
	if server_late > SERVER_LATE:
		cause = "Server lambat"
	elif network == 0 and slow:
		cause = "Jaringan & perangkat"
	elif slow:
		cause = "Perangkat berat"
	elif network == 0:
		cause = "Jaringan tidak stabil" if ping >= 0 and ping < PING[1] else "Jaringan lemah"
	var text := "%s ms ±%d · %d fps" % ["--" if ping < 0 else str(ping), jitter, fps]
	if _numbers.text == text and _cause.text == cause and level == network:
		return
	_numbers.text = text
	_cause.text = cause
	level = network
	size = TALL if cause != "" else SIZE
	queue_redraw()


func _grade(value: int, limits: Array) -> int:
	if value >= limits[1]:
		return 0
	return 1 if value >= limits[0] else 2


func _draw() -> void:
	for i in 3:
		var height := 7.0 + i * 6.0
		var bar := Rect2(10.0 + i * 7.0, 26.0 - height, 5.0, height)
		draw_rect(bar, COLORS[level] if i <= level else Color("c9b893"))

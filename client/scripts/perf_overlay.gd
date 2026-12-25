class_name PerfOverlay
extends CanvasLayer
## F3, or `?fps=1` in the address, shows real speed numbers, and writes them to
## the console once a second.

var note := ""  # said after the numbers
var _label := Label.new()
var _time := 0.0
var _frames := 0
var _worst := 0.0


func _ready() -> void:
	layer = 10
	visible = false
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_left = 10
	_label.offset_top = -30
	_label.text = "..."
	add_child(_label)
	if OS.has_feature("web") and str(JavaScriptBridge.eval("location.search", true)).contains("fps=1"):
		visible = true  # a phone has no F3
		_label.add_theme_font_size_override("font_size", 26)  # readable on a small screen
		_label.anchor_top = 0.0  # under the corner card, clear of the thumb controls and hints
		_label.anchor_bottom = 0.0
		_label.offset_top = 132


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		visible = not visible


func _process(delta: float) -> void:
	_frames += 1
	_time += delta
	_worst = maxf(_worst, delta)
	if _time < 1.0:
		return
	_label.text = "%d fps   slowest frame %.0f ms   %d draw calls   %dk triangles" % [
		roundi(_frames / _time), _worst * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0]
	if note:
		_label.text += "   " + note
	if visible:
		print(_label.text)
	_time = 0.0
	_frames = 0
	_worst = 0.0

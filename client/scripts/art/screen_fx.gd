extends Control
## What the whole screen does when something big happens: a quick wash of colour,
## and when you are knocked out a red screen with a sandal slapped across it.

const Ui := preload("res://scripts/art/ui_style.gd")
const RED := Color("b3150d")
const SLAP := 2.6  # seconds the sandal and the words stay

var _out := -1.0  # seconds since you were knocked out, or below zero
var _why := ""
var _flash := 0.0  # 1 down to 0
var _colour := Color.WHITE
var _strength := 0.0
var _vignette: GradientTexture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# White, to be tinted: clear in the middle, solid at the edges.
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.62, 0.84, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 0.45),
		Color(1, 1, 1, 0.95)])
	_vignette = GradientTexture2D.new()
	_vignette.gradient = ramp
	_vignette.fill = GradientTexture2D.FILL_RADIAL
	_vignette.fill_from = Vector2(0.5, 0.5)
	_vignette.fill_to = Vector2(1.08, 0.86)
	_vignette.width = 256
	_vignette.height = 256
	visible = false


## One wash of colour from the edges, `strength` 0 to 1.
func flash(colour: Color, strength: float) -> void:
	_colour = colour
	_strength = strength
	_flash = 1.0
	visible = true


## `watching` if the round goes on without you.
func knocked_out(watching: bool) -> void:
	_why = "Kamu tereliminasi. Menonton sampai babak selesai." if watching else "Kamu tereliminasi."
	_out = 0.0
	visible = true


func clear() -> void:
	_out = -1.0
	_flash = 0.0
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_flash = maxf(_flash - delta * 2.2, 0.0)
	if _out >= 0.0:
		_out += delta
	elif _flash <= 0.0:
		visible = false
	queue_redraw()


func _edges(colour: Color, strength: float) -> void:
	draw_texture_rect(_vignette, Rect2(Vector2.ZERO, size), false, Color(colour, strength))


func _draw() -> void:
	if _flash > 0.0:
		_edges(_colour, _strength * 1.6 * _flash)
		draw_rect(Rect2(Vector2.ZERO, size), Color(_colour, _strength * 0.3 * _flash * _flash))
	if _out < 0.0:
		return
	# Red all over, twice like a throb, then a faint frame while you watch.
	var hit := 1.0 - clampf(_out / 1.4, 0.0, 1.0)
	var throb := 0.5 + 0.5 * cos(_out * TAU * 1.6)
	draw_rect(Rect2(Vector2.ZERO, size), Color(RED, 0.5 * hit * (0.55 + 0.45 * throb)))
	var frame := lerpf(0.3, 1.0, 1.0 - smoothstep(1.2, 3.2, _out))
	_edges(RED, frame)
	_stamp()


## A sandal slaps the screen with the news under it, then both fade away.
func _stamp() -> void:
	var leave := smoothstep(SLAP - 0.4, SLAP, _out)
	if leave >= 1.0:
		return
	var alpha := 1.0 - leave
	var fit := minf(1.0, size.y / 640.0)  # smaller on a phone's short screen
	var drop := 1.0 + 1.6 * (1.0 - clampf(_out / 0.12, 0.0, 1.0))
	var at := Vector2(0, size.y * 0.62)
	var big := int(68 * fit)
	var height := minf(230.0, size.y * 0.26)  # clear of the banner above
	draw_set_transform(Vector2(size.x * 0.5, at.y - big - height * 0.45), -0.35, Vector2.ONE * drop)
	_sandal(height, alpha)
	draw_set_transform(Vector2.ZERO)
	var font := Ui.font(1.1)
	draw_string_outline(font, at, "KAMU KENA!", HORIZONTAL_ALIGNMENT_CENTER, size.x, big, 16, Color(Ui.PAPER, alpha))
	draw_string(font, at, "KAMU KENA!", HORIZONTAL_ALIGNMENT_CENTER, size.x, big, Color(Ui.RED, alpha))
	at.y += 46.0 * fit
	var small := int(26 * maxf(fit, 0.8))
	draw_string_outline(font, at, _why, HORIZONTAL_ALIGNMENT_CENTER, size.x, small, 9, Color(Ui.INK, alpha))
	draw_string(font, at, _why, HORIZONTAL_ALIGNMENT_CENTER, size.x, small, Color(Ui.PAPER, alpha))


## A sandal seen from above: sole and thong.
func _sandal(height: float, alpha: float) -> void:
	var shape := [Vector2(0.0, -1.0), Vector2(0.3, -0.94), Vector2(0.45, -0.68), Vector2(0.4, -0.3),
		Vector2(0.28, 0.0), Vector2(0.32, 0.45), Vector2(0.34, 0.75), Vector2(0.22, 0.95), Vector2(0.0, 1.0)]
	var points := PackedVector2Array()
	for p in shape:
		points.append(Vector2(p.x, p.y) * height / 2.0)
	for i in range(shape.size() - 2, 0, -1):
		points.append(Vector2(-shape[i].x, shape[i].y) * height / 2.0)
	draw_colored_polygon(points, Color(Ui.PAPER, 0.95 * alpha))
	points.append(points[0])
	draw_polyline(points, Color(Ui.INK, alpha), height * 0.035, true)
	var post := Vector2(0.0, -0.3) * height
	for side in [-1.0, 1.0]:
		var strap := PackedVector2Array([post, Vector2(side * 0.11, -0.2) * height,
			Vector2(side * 0.16, 0.02) * height])
		draw_polyline(strap, Color(Ui.INK, alpha), height * 0.1, true)
		draw_polyline(strap, Color(Ui.RED, alpha), height * 0.065, true)
	draw_circle(post, height * 0.045, Color(Ui.INK, alpha))

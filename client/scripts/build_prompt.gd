extends Control
## Over your child when they can rebuild: the key to hold, with a ring that
## fills as the sandal goes back. The control's position is the child's head.

const Ui := preload("res://scripts/art/ui_style.gd")

var touch := false  # the key is a button on the screen instead

var _progress := 0.0
var _caption := ""
var _time := 0.0
var _font := Ui.font()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func update(progress: float, placed: int, someone_else: bool, delta: float) -> void:
	_time += delta
	_progress = progress
	if someone_else:
		_caption = "Temanmu sedang menyusun"
	elif progress > 0.0:
		_caption = "Menyusun %d/3..." % (placed + 1)
	elif touch:
		_caption = "Tahan tombol SUSUN"
	else:
		_caption = "TAHAN E untuk menyusun"
	queue_redraw()


func _draw() -> void:
	var centre := Vector2(0, -78)
	var beat := 1.0 + (0.08 * sin(_time * 7.0) if _progress <= 0.0 else 0.0)
	draw_circle(centre + Vector2(3, 5), 34 * beat, Color(0, 0, 0, 0.3), true, -1.0, true)
	draw_circle(centre, 34 * beat, Ui.INK, true, -1.0, true)
	draw_arc(centre, 29 * beat, 0, TAU, 40, Color(1, 1, 1, 0.25), 7.0, true)
	if _progress > 0.0:
		draw_arc(centre, 29, -PI / 2, -PI / 2 + TAU * _progress, 40, Color("7ed957"), 7.0, true)
	draw_circle(centre, 23 * beat, Ui.YELLOW, true, -1.0, true)
	var key := "SUSUN" if touch else "E"
	var size_of := 13 if touch else 30
	draw_string(_font, centre + Vector2(-30, size_of * 0.36), key, HORIZONTAL_ALIGNMENT_CENTER, 60, size_of, Ui.INK)

	var width := _font.get_string_size(_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 28
	var chip := Rect2(-width / 2.0, -36, width, 30)
	draw_style_box(Ui.box(Ui.PAPER, 14, 3, 3), chip)
	draw_string(_font, Vector2(chip.position.x, chip.position.y + 21), _caption,
		HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 17, Ui.INK)

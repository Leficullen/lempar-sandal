extends Control
## How far the stack is rebuilt: one slot for each sandal, filling as it goes.

const Ui := preload("res://scripts/art/ui_style.gd")
const SIZE := Vector2(470, 88)
const SLOT := Vector2(140, 34)
const COLORS := [Color("d94a36"), Color("2a78c8"), Color("3d9a52")]  # as the stack
const FILLING := Color("ffd23f")

var placed := 0
var progress := 0.0

var _title: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	pivot_offset = SIZE / 2.0
	_title = Ui.label(self, "", 22)
	_title.position = Vector2(0, 6)
	_title.size = Vector2(SIZE.x, 30)
	hide()


## `building` says that someone is at work on the next sandal right now.
func update(now_placed: int, now_progress: float) -> void:
	var rose := now_placed > placed
	if now_placed == placed and is_equal_approx(now_progress, progress) and _title.text != "":
		return
	placed = now_placed
	progress = now_progress
	if placed >= 3:
		_title.text = "SUSUNAN JADI!  3/3"
	elif progress > 0.0:
		_title.text = "MENYUSUN SANDAL KE-%d  (%d/3 terpasang)" % [placed + 1, placed]
	else:
		_title.text = "SUSUN SANDAL  %d/3" % placed
	queue_redraw()
	if rose:  # each sandal placed gives the meter a knock
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector2.ONE * 1.14, 0.09)
		tween.tween_property(self, "scale", Vector2.ONE, 0.18)


func _draw() -> void:
	draw_style_box(Ui.box(Ui.PAPER, 18, 4, 6), Rect2(Vector2.ZERO, SIZE))
	for i in 3:
		var slot := Rect2(Vector2(14 + i * (SLOT.x + 11), 42), SLOT)
		draw_style_box(Ui.box(Ui.PAPER_DARK, 10, 3, 0), slot)
		var part := 1.0 if i < placed else (progress if i == placed else 0.0)
		if part > 0.0:
			var fill := Rect2(slot.position + Vector2(3, 3), Vector2((SLOT.x - 6) * part, SLOT.y - 6))
			draw_rect(fill, COLORS[i] if i < placed else FILLING)
		if i == placed:  # the one to do next
			draw_style_box(_outline(), slot.grow(3))
		var centre := slot.get_center()
		if i < placed:  # a tick
			draw_polyline(PackedVector2Array([centre + Vector2(-11, 0), centre + Vector2(-3, 8), centre + Vector2(12, -8)]),
				Color.WHITE, 5.0, true)
		else:
			draw_string(Ui.font(), Vector2(slot.position.x, centre.y + 7), str(i + 1),
				HORIZONTAL_ALIGNMENT_CENTER, SLOT.x, 20, Ui.INK)


func _outline() -> StyleBoxFlat:
	var style := Ui.box(Color(0, 0, 0, 0), 13, 3, 0)
	style.draw_center = false
	style.border_color = Ui.RED
	return style

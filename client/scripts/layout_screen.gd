extends Control
## Arranging the thumb controls: drag each to where it suits the hand, and make
## the one last touched larger or smaller.

signal saved(layout: Dictionary)

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")
const MOVABLE := ["throw", "pass", "build", "stick"]
const TITLES := {"throw": "LEMPAR dan HINDAR", "pass": "OPER", "build": "SUSUN dan PEGANG", "stick": "Jalan"}
const STEP := 0.1

var _controls := TouchControls.new()
var _chosen := "throw"
var _dragged := ""
var _grip := Vector2.ZERO  # from the finger to the middle of what it drags
var _last_free: Array = []  # where that last did not overlap another
var _panel := Control.new()
var _what: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.12, 0.06, 0.03, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_controls.arranging = true
	add_child(_controls)
	_controls.visible = true
	_controls.offer(true, true, false, true, 0.0)
	_build_panel()
	hide()


func open(layout: Dictionary) -> void:
	_controls.set_layout(layout)
	_choose("throw")
	show()


func _build_panel() -> void:
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Signs.board(_panel, Rect2(-330, 20, 660, 210), false, 210)
	Signs.title(_panel, "ATUR TOMBOL", Vector2(0, 58), 30, Ui.YELLOW)
	_what = Ui.label(Signs.card(_panel, Rect2(-300, 88, 600, 38), Signs.SLATE), "", 17, Signs.PALE)
	_what.size = Vector2(600, 38)
	for row in [["KECIL", -306, 140, Signs.TAN, func(): _resize(-STEP)], ["BESAR", -158, 140, Signs.TAN, func(): _resize(STEP)],
			["ULANG", -10, 140, Signs.TAN, func(): open({})], ["SIMPAN", 138, 164, Signs.GREEN, _save]]:
		Signs.sign_button(_panel, Rect2(row[1], 144, row[2], 60), row[0], 20, row[3], 0.0, 0.0, 215).pressed.connect(row[4])


func _save() -> void:
	saved.emit(_controls.layout.duplicate(true))
	hide()


func _choose(button: String) -> void:
	_chosen = button
	_what.text = "Geser tombol sesukamu. Dipilih: %s, ukuran %d%%" % [TITLES[button],
		roundi(_controls.layout[_controls.PLACE_OF[button]][2] * 100.0)]


func _resize(by: float) -> void:
	var place: Array = _controls.layout[_controls.PLACE_OF[_chosen]]
	var was: float = place[2]
	place[2] = clampf(snappedf(was + by, STEP), TouchControls.SMALLEST, TouchControls.LARGEST)
	if _overlaps(_chosen):
		place[2] = was
	_choose(_chosen)
	_controls.queue_redraw()


func _overlaps(button: String) -> bool:
	return MOVABLE.any(func(other: String) -> bool:
		return other != button and _controls.at(other).distance_to(_controls.at(button)) \
			< _controls.radius_of(other) + _controls.radius_of(button))


## A finger arrives here as a mouse, so both can do it.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for button: String in MOVABLE:
				if event.position.distance_to(_controls.at(button)) <= _controls.radius_of(button) * 1.1:
					_dragged = button
					_grip = _controls.at(button) - event.position
					_last_free = _controls.layout[_controls.PLACE_OF[button]].duplicate()
					_choose(button)
					return
		elif _dragged != "":  # not on top of another
			_controls.layout[_controls.PLACE_OF[_dragged]] = _last_free
			_dragged = ""
			_controls.queue_redraw()
	elif event is InputEventMouseMotion and _dragged != "":
		_controls.put(_dragged, event.position + _grip)
		_controls.put(_dragged, _controls.at(_dragged))  # not further than the edge
		if not _overlaps(_dragged):
			_last_free = _controls.layout[_controls.PLACE_OF[_dragged]].duplicate()

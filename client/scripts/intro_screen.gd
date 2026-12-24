extends Control
## The opening of a match: the camera circles the stack, a signboard names the
## two sides and your part, and a count leads into play.

signal counted(number: int)  # 3, 2, 1, as each comes up

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")
const LENGTH := 4.0  # seconds; a room holds its match this long (room.go)
const COUNT_FROM := 2.2  # when "3" comes up
const COUNT_STEP := 0.6

var running := false
var _time := 0.0
var _began := 0  # on the clock, so a slow phone cannot fall behind the server
var _skippable := false
var _count_shown := 0
var _page := Control.new()
var _teams := Control.new()
var _part := Control.new()
var _number: Control
var _skip: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.size = Vector2(1280, 720)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	resized.connect(func(): _page.position = ((size - _page.size) / 2.0).round())
	for part in [_teams, _part]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.size = _page.size
		_page.add_child(part)
	hide()


## `seconds` is how much of the opening is left; less than all of it for a
## player who joins while it runs.
func start(round_name: String, team: int, attacking: bool, seconds: float, skippable: bool) -> void:
	running = true
	_time = maxf(LENGTH - seconds, 0.0)
	_began = Time.get_ticks_msec() - int(_time * 1000.0)
	_skippable = skippable
	_count_shown = 0
	for part in [_teams, _part]:
		for child in part.get_children():
			part.remove_child(child)
			child.queue_free()
	_clear_number()

	_sign(_teams, Rect2(560, 26, 160, 52), round_name, 22, Signs.TAN, 31)
	_sign(_teams, Rect2(252, 92, 320, 92), "TIM MERAH", 40, Signs.RED, 32, -0.025)
	_sign(_teams, Rect2(708, 92, 320, 92), "TIM BIRU", 40, Signs.BLUE, 33, 0.025)
	_sign(_teams, Rect2(586, 108, 108, 60), "VS", 30, Signs.GOLD, 34)
	Ui.sandal_icon(_teams, Vector2(222, 134), 100, Ui.YELLOW, Ui.RED, -0.6)
	Ui.sandal_icon(_teams, Vector2(1060, 134), 100, Signs.CREAM, Ui.BLUE, 0.6)

	var colour := Signs.RED if team == 0 else Signs.BLUE
	_sign(_part, Rect2(360, 524, 560, 92), "KAMU PENYERANG" if attacking else "KAMU PENJAGA", 40, colour, 35)
	Signs.card(_part, Rect2(380, 628, 520, 46), Signs.SLATE,
		"Robohkan tumpukan sandal, lalu susun lagi!" if attacking else "Jaga tumpukan, lalu kenai para penyerang!", 19)

	if _skip == null:
		_skip = Ui.label(self, "Ketuk untuk lewati", 17, Signs.CREAM, 6)
		_skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_skip.offset_left = -240
		_skip.offset_top = -44
		_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip.visible = skippable
	_drop(_teams, -220.0, 0.0)
	_drop(_part, 260.0, 0.9)
	show()


func stop() -> void:
	running = false
	hide()


## How far the camera has come back from the stack to the playing view, 0 to 1.
func camera_blend() -> float:
	return smoothstep(1.3, 3.2, _time)


## Seconds into the opening, for the camera's circling.
func elapsed() -> float:
	return _time


func advance() -> void:
	if not running:
		return
	_time = (Time.get_ticks_msec() - _began) / 1000.0
	_teams.modulate.a = 1.0 - clampf((_time - COUNT_FROM + 0.3) / 0.3, 0.0, 1.0)
	var number := 3 - int(floorf((_time - COUNT_FROM) / COUNT_STEP))
	if _time >= COUNT_FROM and number >= 1 and number != _count_shown:
		_count_shown = number
		_show_number(number)
		counted.emit(number)
	if _time >= LENGTH:
		stop()


func _input(event: InputEvent) -> void:
	if not running or not _skippable or _time < 0.4:
		return
	var tapped: bool = (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventKey and event.pressed and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE])
	if tapped:
		stop()
		get_viewport().set_input_as_handled()


func _sign(parent: Control, rect: Rect2, value: String, cap: float, wood: Color, seed_value: int, turn := 0.0) -> void:
	var art := Control.new()
	Signs.plank(art, rect, wood, turn, 0.0, seed_value, rect.size.x > 200)  # small ones: no room for nails
	Signs.letters(art, value, rect.get_center(), cap)
	Signs.bake(parent, art, rect.grow(20))


func _drop(part: Control, from: float, delay: float) -> void:
	part.modulate.a = 1.0
	part.position.y = from
	var tween := part.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(part, "position:y", 0.0, 0.45).set_delay(delay)


func _clear_number() -> void:
	if _number:
		_number.queue_free()
		_number = null


func _show_number(number: int) -> void:
	_clear_number()
	_number = Signs.title(_page, str(number), Vector2(640, 300), 150, Ui.YELLOW)
	_number.scale = Vector2.ONE * 1.6
	var tween := _number.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_number, "scale", Vector2.ONE, 0.25)

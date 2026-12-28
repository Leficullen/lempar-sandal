extends Control
## Ready-made phrases for a room: a button that opens them, and the bubbles over
## whoever says one. Keys 1 to 6 say them too. The phrases are numbered as in
## the server's messages.

signal said(phrase: int)

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")
const PHRASES := ["Oper!", "Awas!", "Ayo susun!", "Mantap!", "Maaf!", "Wkwkwk"]
const SHOWN_FOR := 2.4
const HUSH := 1.0  # as on the server

var touch := false:
	set(value):
		touch = value
		_name_phrases()

var button: Signs.Press
var tray := Control.new()
var _signs: Array[Button] = []
var _over := Control.new()  # the bubbles, under the button and its tray
var _bubbles := {}  # player -> [bubble, seconds left]
var _hush := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_over)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button = Signs.Press.new(Rect2(0, 0, 66, 66))
	add_child(button)
	_to_the_right(button, Rect2(-364, 22, 66, 66))
	Signs.lid(button, 31.0).size = Vector2(66, 66)
	var picture := Balloon.new()
	picture.size = Vector2(66, 66)
	button.add_child(picture)
	button.pressed.connect(func(): tray.visible = not tray.visible)
	add_child(tray)
	_to_the_right(tray, Rect2(-560, 98, 356, 172))
	var back := Signs.card(tray, Rect2(0, 0, 356, 172), Signs.SLATE)
	for i in PHRASES.size():
		var one := Ui.button(back, "", Signs.CREAM, Ui.INK, 18, Vector2(160, 44))
		one.position = Vector2(12 + (i % 2) * 170, 10 + (i / 2) * 52)
		one.pressed.connect(func(): say(i))
		_signs.append(one)
	_name_phrases()
	tray.hide()
	hide()


func _to_the_right(node: Control, rect: Rect2) -> void:
	node.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	node.offset_left = rect.position.x
	node.offset_top = rect.position.y
	node.offset_right = rect.end.x
	node.offset_bottom = rect.end.y


func _name_phrases() -> void:
	for i in _signs.size():
		_signs[i].text = PHRASES[i] if touch else "%d  %s" % [i + 1, PHRASES[i]]


func say(phrase: int) -> void:
	tray.hide()
	if _hush > 0.0:
		return
	_hush = HUSH
	said.emit(phrase)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.pressed or event.echo:
		return
	var phrase: int = event.physical_keycode - KEY_1
	if phrase >= 0 and phrase < PHRASES.size():
		say(phrase)


## `player` says a phrase, in their team's colour.
func bubble(player: int, phrase: int, team: int) -> void:
	if phrase < 0 or phrase >= PHRASES.size():
		return
	if _bubbles.has(player):
		_bubbles[player][0].queue_free()
	var words: String = PHRASES[phrase]
	var wide := Ui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 34.0
	var one := Ui.chip(_over, Rect2(0, 0, wide, 40), words, 20, Ui.PAPER, [Ui.RED, Ui.BLUE][team], 18)
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	one.pivot_offset = Vector2(wide / 2.0, 40)
	one.scale = Vector2.ONE * 0.5
	one.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(one, "scale", Vector2.ONE, 0.18)
	_bubbles[player] = [one, SHOWN_FOR]


## Keeps the bubbles over their children: `over` gives a player's place on the
## screen.
func follow(over: Callable, delta: float) -> void:
	_hush = maxf(_hush - delta, 0.0)
	for player in _bubbles.keys():
		var entry: Array = _bubbles[player]
		entry[1] -= delta
		if entry[1] <= 0.0:
			entry[0].queue_free()
			_bubbles.erase(player)
			continue
		var one: Control = entry[0]
		one.modulate.a = minf(1.0, entry[1] / 0.3)
		one.position = (over.call(player) - Vector2(one.size.x / 2.0, one.size.y)).clamp(Vector2(8, 8), size - one.size)


func clear() -> void:
	for entry in _bubbles.values():
		entry[0].queue_free()
	_bubbles.clear()
	tray.hide()


## A speech balloon with three dots.
class Balloon extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, -2)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 8), c + Vector2(3, 8), c + Vector2(-11, 19)]), Ui.INK)
		draw_style_box(Ui.box(Ui.INK, 9, 0, 0), Rect2(c - Vector2(17, 12), Vector2(34, 23)))
		for x in [-9.0, 0.0, 9.0]:
			draw_circle(c + Vector2(x, 0), 2.8, Ui.PAPER, true, -1.0, true)

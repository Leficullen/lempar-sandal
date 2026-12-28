extends LineEdit
## A one-line box on a board. On a phone it is filled in with the browser's own
## box, as the game has no keyboard of its own there.

const Ui := preload("res://scripts/art/ui_style.gd")
const Signs := preload("res://scripts/art/signs.gd")

signal written(value: String)  # typed in full, or given to the browser's box

var question := ""  # what the browser's box asks
var touch := false:
	set(value):
		touch = value
		editable = not value


func _init(rect: Rect2, hint: String, length: int, ask: String) -> void:
	question = ask
	placeholder_text = hint
	max_length = length
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	position = rect.position
	size = rect.size
	add_theme_font_override("font", Ui.font())
	add_theme_font_size_override("font_size", 20)
	add_theme_color_override("font_color", Ui.INK)
	add_theme_color_override("font_uneditable_color", Ui.INK)
	add_theme_color_override("font_placeholder_color", Color("8a7a66"))
	add_theme_color_override("caret_color", Ui.INK)
	for state in ["normal", "read_only"]:
		add_theme_stylebox_override(state, Ui.box(Signs.CREAM, 10, 4, 5))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	text_changed.connect(func(value: String): written.emit(value))


func _gui_input(event: InputEvent) -> void:
	if not touch or not event is InputEventMouseButton or event.pressed:
		return
	var window = JavaScriptBridge.get_interface("window")
	if window == null:
		return
	var value = window.prompt(question, text)
	if value != null:
		text = str(value).strip_edges().left(max_length)
		written.emit(text)

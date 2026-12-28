extends "res://scripts/art/signs.gd".Screen
## "Anakku": the player's name and what their own child looks like. The child
## itself stands beside the board, on the menu's stage.

signal changed(look: Array)
signal name_written(nickname: String)

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")
const Looks := preload("res://scripts/looks.gd")
const TextBox := preload("res://scripts/art/text_box.gd")

var nickname: TextBox

var _look: Array = Looks.DEFAULT.duplicate()
var _hairs: Array[Signs.Sign] = []
var _skins: Array[Swatch] = []
var _shorts: Array[Swatch] = []


func _init() -> void:
	super(0.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	Signs.board(page, Rect2(610, 34, 620, 654))
	Signs.title(page, "ANAKKU", Vector2(920, 84), 42, Ui.YELLOW)
	nickname = TextBox.new(Rect2(720, 122, 400, 58), "nama panggilanmu", 12, "Nama panggilanmu")
	page.add_child(nickname)
	nickname.written.connect(func(value: String): name_written.emit(value))
	Signs.card(page, Rect2(640, 196, 120, 32), Signs.SLATE, "RAMBUT", 16)
	for i in Looks.HAIRS.size():
		var one := Signs.sign_button(page, Rect2(642 + (i % 4) * 140, 236 + (i / 4) * 62, 132, 54), Looks.HAIRS[i][1],
			15, Signs.TAN, 0.014 if i % 2 else -0.014, 0.0, 180 + i)
		one.pressed.connect(func(): _pick(0, i))
		_hairs.append(one)
	Signs.card(page, Rect2(640, 370, 120, 32), Signs.SLATE, "KULIT", 16)
	for i in Looks.SKINS.size():
		var light: float = Looks.SKINS[i]
		_skins.append(_swatch(Vector2(812 + i * 76, 386), 28.0,
			Color(Looks.SKIN_SWATCH.r * light, Looks.SKIN_SWATCH.g * light, Looks.SKIN_SWATCH.b * light), 1, i))
	Signs.card(page, Rect2(640, 438, 120, 32), Signs.SLATE, "CELANA", 16)
	for i in Looks.SHORTS.size():
		_shorts.append(_swatch(Vector2(676 + i * 70, 508), 27.0, Looks.SHORTS[i], 2, i))
	var note := Ui.label(Signs.card(page, Rect2(640, 552, 560, 36), Signs.SLATE), "", 15, Signs.PALE)
	note.size = Vector2(560, 36)
	note.text = "Warna baju ikut tim. Di SEKOLAH semua memakai seragam."
	Signs.sign_button(page, Rect2(790, 604, 260, 70), "SELESAI", 26, Signs.GREEN, -0.012, 0.0, 190).pressed.connect(hide)


func _swatch(at: Vector2, radius: float, fill: Color, part: int, index: int) -> Swatch:
	var out := Swatch.new(at, radius, fill)
	page.add_child(out)
	out.pressed.connect(func(): _pick(part, index))
	return out


func _pick(part: int, index: int) -> void:
	_look[part] = index
	show_look(_look)
	changed.emit(_look.duplicate())


func show_look(look: Array) -> void:
	_look = look.duplicate()
	for i in _hairs.size():
		_hairs[i].repaint(Signs.GREEN if i == _look[0] else Signs.TAN)
	for i in _skins.size():
		_skins[i].choose(i == _look[1])
	for i in _shorts.size():
		_shorts[i].choose(i == _look[2])


## A tin lid in the colour to be picked, ringed in yellow once it is.
class Swatch extends Signs.Press:
	const Signs := preload("res://scripts/art/signs.gd")
	const Ui := preload("res://scripts/art/ui_style.gd")
	var _lid := Signs.Lid.new()
	var _on := false

	func _init(centre: Vector2, radius: float, fill: Color) -> void:
		var whole := Vector2.ONE * (radius + 6.0) * 2.0
		super(Rect2(centre - whole / 2.0, whole))
		_lid.fill = fill
		_lid.radius = radius
		_lid.size = whole
		add_child(_lid)

	func choose(on: bool) -> void:
		_on = on
		queue_redraw()

	func _draw() -> void:
		if _on:
			draw_circle(size / 2.0, _lid.radius + 8.0, Ui.INK, true, -1.0, true)
			draw_circle(size / 2.0, _lid.radius + 6.0, Ui.YELLOW, true, -1.0, true)

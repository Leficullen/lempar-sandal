extends "res://scripts/art/signs.gd".Screen
## "Anakku": the player's name and what their own child looks like. The child
## itself stands beside the board, on the menu's stage.

signal changed(look: Array)
signal name_written(nickname: String)

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")
const Looks := preload("res://scripts/looks.gd")
const TextBox := preload("res://scripts/art/text_box.gd")
const SANDALS := preload("res://pictures/sandals.png")  # by scripts/sandal_pictures.gd

var nickname: TextBox

var _look: Array = Looks.DEFAULT.duplicate()
var _hairs: Array[Signs.Sign] = []
var _skins: Array[Swatch] = []
var _shorts: Array[Swatch] = []
var _sandals: Array[Sandal] = []


func _init() -> void:
	super(0.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	Signs.board(page, Rect2(610, 34, 620, 654), true, 40, "child", Rect2(720, 40, 400, 78))
	Signs.title(page, "ANAKKU", Vector2(920, 76), 40, Ui.YELLOW)
	nickname = TextBox.new(Rect2(720, 106, 400, 54), "nama panggilanmu", 12, "Nama panggilanmu")
	page.add_child(nickname)
	nickname.written.connect(func(value: String): name_written.emit(value))
	Signs.card(page, Rect2(640, 170, 120, 30), Signs.SLATE, "RAMBUT", 16)
	# The boys' hair on the upper row, the girls' below.
	var order: Array = Looks.BOY_HAIRS + range(Looks.HAIRS.size()).filter(func(i): return i not in Looks.BOY_HAIRS)
	_hairs.resize(Looks.HAIRS.size())
	for place in order.size():
		var i: int = order[place]
		var one := Signs.sign_button(page, Rect2(639 + (place % 6) * 94, 206 + (place / 6) * 56, 92, 50), Looks.HAIRS[i][1],
			13, Signs.TAN, 0.014 if place % 2 else -0.014, 0.0, 180 + i)
		one.pressed.connect(func(): _pick(0, i))
		_hairs[i] = one
	Signs.card(page, Rect2(640, 326, 120, 30), Signs.SLATE, "KULIT", 16)
	for i in Looks.SKINS.size():
		var light: float = Looks.SKINS[i]
		_skins.append(_swatch(Vector2(812 + i * 76, 342), 25.0,
			Color(Looks.SKIN_SWATCH.r * light, Looks.SKIN_SWATCH.g * light, Looks.SKIN_SWATCH.b * light), 1, i))
	Signs.card(page, Rect2(640, 374, 120, 30), Signs.SLATE, "CELANA", 16)
	for i in Looks.SHORTS.size():
		_shorts.append(_swatch(Vector2(676 + i * 70, 436), 25.0, Looks.SHORTS[i], 2, i))
	Signs.card(page, Rect2(640, 472, 120, 30), Signs.SLATE, "SANDAL", 16)
	for i in Looks.SANDALS.size():
		var one := Sandal.new(Rect2(645 + i * 70, 506, 62, 76), i)
		page.add_child(one)
		one.pressed.connect(func(): _pick(3, i))
		_sandals.append(one)
	var note := Ui.label(Signs.card(page, Rect2(640, 588, 560, 30), Signs.SLATE), "", 15, Signs.PALE)
	note.size = Vector2(560, 30)
	note.text = "Warna baju ikut tim. Di SEKOLAH semua memakai seragam."
	Signs.sign_button(page, Rect2(800, 622, 240, 58), "SELESAI", 26, Signs.GREEN, -0.012, 0.0, 190).pressed.connect(hide)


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
	for i in _sandals.size():
		_sandals[i].choose(i == _look[3])


## A sandal to be picked, on a paper card that turns yellow once it is.
class Sandal extends Signs.Press:
	const Ui := preload("res://scripts/art/ui_style.gd")
	var _which := 0
	var _on := false

	func _init(rect: Rect2, which: int) -> void:
		super(rect)
		_which = which

	func choose(on: bool) -> void:
		_on = on
		queue_redraw()

	func _draw() -> void:
		var card := StyleBoxFlat.new()
		card.bg_color = Ui.YELLOW if _on else Ui.PAPER
		card.border_color = Ui.INK
		card.set_border_width_all(4 if _on else 2)
		card.set_corner_radius_all(10)
		draw_style_box(card, Rect2(Vector2.ZERO, size) if _on else Rect2(Vector2.ZERO, size).grow(-3.0))
		var each := SANDALS.get_size() / Vector2(Looks.SANDALS.size(), 1)
		var shown := each * (size.y - 6.0) / each.y
		draw_texture_rect_region(SANDALS, Rect2((size - shown) / 2.0, shown), Rect2(Vector2(each.x * _which, 0), each))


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

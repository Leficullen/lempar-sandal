extends "res://scripts/art/signs.gd".Screen
## The graphics levels as cards, each with a picture of the game at that level
## (made by scripts/graphics_pictures.gd) and what it means.

signal picked(choice: String)

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")
const AUTO := "OTOMATIS"
const CARDS := [
	["RINGAN", "Paling lancar. Tanpa garis tepi dan rumput.", preload("res://pictures/graphics_ringan.jpg")],
	["SEDANG", "Pemandangan lengkap, gambar sedikit lebih lembut.", preload("res://pictures/graphics_sedang.jpg")],
	["BAGUS", "Tajam dan lengkap.", preload("res://pictures/graphics_bagus.jpg")],
	["MANTAP", "Cahaya sore, daun gugur, rumput lebat. Butuh komputer kuat.", preload("res://pictures/graphics_mantap.jpg")],
]
const WIDE := 262.0
const TALL := WIDE / 1.5

var _signs := {}
var _frames := {}


func _init() -> void:
	super(0.45)


func _ready() -> void:
	Signs.board(page, Rect2(60, 52, 1160, 604), true, 40, "graphics")
	Signs.title(page, "GRAFIS", Vector2(640, 104), 44, Ui.YELLOW)
	for i in CARDS.size():
		var choice: String = CARDS[i][0]
		var x := 97.0 + i * 275.0
		var at := Rect2(x, 158, WIDE, TALL)
		var view := Signs.Press.new(at)
		page.add_child(view)
		_frames[choice] = Signs.card(view, Rect2(Vector2.ZERO, at.size).grow(7), Ui.YELLOW)
		var picture := TextureRect.new()
		picture.texture = CARDS[i][2]
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.size = at.size
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.add_child(picture)
		view.pressed.connect(func(): picked.emit(choice))
		_add_sign(choice, Rect2(x + 21, 344, WIDE - 42, 62), i)
		_describe(CARDS[i][1], Rect2(x, 416, WIDE, 86))
	_add_sign(AUTO, Rect2(118, 560, 262, 66), 4)
	_describe("Mulai dari Bagus, lalu turun sendiri kalau permainan tersendat.", Rect2(396, 562, 500, 62))
	Signs.sign_button(page, Rect2(936, 558, 236, 70), "TUTUP", 26, Signs.RED, -0.014, 0.0, 140).pressed.connect(hide)


func _add_sign(choice: String, rect: Rect2, i: int) -> void:
	var one := Signs.sign_button(page, rect, choice, 23, Signs.TAN, 0.012 if i % 2 else -0.012, 0.0, 130 + i)
	one.pressed.connect(func(): picked.emit(choice))
	_signs[choice] = one


func _describe(words: String, rect: Rect2) -> void:
	var label := Ui.label(Signs.card(page, rect, Signs.SLATE), "", 17, Signs.PALE)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(12, 4)
	label.size = rect.size - Vector2(24, 8)
	label.text = words  # after the size, which a long line would stretch


func show_choice(choice: String) -> void:
	for one in _signs:
		_signs[one].repaint(Signs.GREEN if one == choice else Signs.TAN)
	for one in _frames:
		_frames[one].self_modulate = Color.WHITE if one == choice else Color(0.35, 0.22, 0.14)

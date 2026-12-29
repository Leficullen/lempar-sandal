extends "res://scripts/art/signs.gd".Screen
## Everything for getting better: the lesson, the two exercises of the training
## field, and the rules.

signal lesson_pressed
signal drill_pressed(kind: String)
signal help_pressed

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")


func _init() -> void:
	super(0.45)


func _ready() -> void:
	Signs.board(page, Rect2(230, 50, 820, 620), true, 40, "learn", Rect2(440, 62, 400, 92))
	Signs.title(page, "LATIHAN", Vector2(640, 108), 48, Ui.YELLOW)
	var rows := [
		["LATIHAN DASAR", Signs.RED, "Belajar semua gerakan, selangkah demi selangkah. Sekitar 2 menit.",
			func(): lesson_pressed.emit()],
		["LATIH LEMPAR", Signs.GOLD, "Kenai anak-anak yang berdiri, jalan, atau lari. Sepuasnya!",
			func(): drill_pressed.emit("drillThrow")],
		["LATIH HINDAR", Signs.BLUE, "Tiga anak melemparimu bergantian. Tahan berapa kali?",
			func(): drill_pressed.emit("drillDodge")],
		["CARA BERMAIN", Signs.TAN, "Aturan dan tombol, dengan gambar.",
			func(): help_pressed.emit()],
	]
	for i in rows.size():
		var row: Array = rows[i]
		var y := 164.0 + i * 98.0
		Signs.sign_button(page, Rect2(262, y, 330, 78), row[0], 24, row[1], 0.012 if i % 2 else -0.012, 26.0,
			160 + i).pressed.connect(row[3])
		var words := Ui.label(Signs.card(page, Rect2(642, y + 6, 372, 66), Signs.SLATE), "", 17, Signs.PALE)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.position = Vector2(14, 4)
		words.size = Vector2(344, 58)
		words.text = row[2]
	Signs.sign_button(page, Rect2(530, 574, 220, 64), "KEMBALI", 21, Signs.TAN, -0.016, 0.0, 165).pressed.connect(hide)

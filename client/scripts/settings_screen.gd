extends "res://scripts/art/signs.gd".Screen
## What is about the machine rather than the game: sound, graphics and, with
## thumbs, where the buttons are. Opened from the menu and from the pause board.

signal music_pressed
signal effects_pressed
signal graphics_pressed
signal layout_pressed

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")

var touch := false:
	set(value):
		touch = value
		_layout.visible = value

var _music: Signs.Sign
var _effects: Signs.Sign
var _graphics: Signs.Sign
var _layout: Signs.Sign


func _init() -> void:
	super(0.5)


func _ready() -> void:
	Signs.board(page, Rect2(400, 92, 480, 560), true, 40, "settings", Rect2(440, 112, 400, 82))
	Signs.title(page, "PENGATURAN", Vector2(640, 152), 38, Ui.YELLOW)
	_music = _row(0, "MUSIK: NYALA", 0.012, 170)
	_music.pressed.connect(func(): music_pressed.emit())
	_effects = _row(1, "EFEK: NYALA", -0.012, 171)
	_effects.pressed.connect(func(): effects_pressed.emit())
	_graphics = _row(2, "GRAFIS: OTOMATIS", 0.01, 172)
	_graphics.pressed.connect(func(): graphics_pressed.emit())
	_layout = _row(3, "ATUR TOMBOL", -0.01, 173)
	_layout.pressed.connect(func(): layout_pressed.emit())
	_layout.hide()
	Signs.sign_button(page, Rect2(530, 556, 220, 66), "TUTUP", 24, Signs.RED, -0.014, 0.0, 174).pressed.connect(hide)


func _row(i: int, value: String, turn: float, seed_value: int) -> Signs.Sign:
	return Signs.sign_button(page, Rect2(456, 208 + i * 84, 368, 70), value, 24, Signs.GOLD, turn, 0.0, seed_value)


func show_levels(music: String, effects: String) -> void:
	_music.write("MUSIK: " + music)
	_effects.write("EFEK: " + effects)


func show_graphics(choice: String) -> void:
	_graphics.write("GRAFIS: " + choice)

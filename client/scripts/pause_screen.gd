extends "res://scripts/art/signs.gd".Screen
## Shown over a match: carry on, read the rules, set the music, effects and
## graphics, or leave.

signal help_pressed
signal music_pressed
signal effects_pressed
signal graphics_pressed
signal leave_pressed

const Ui := preload("res://scripts/art/ui_style.gd")
const Signs := preload("res://scripts/art/signs.gd")

var _title: Signs.Baked
var _music: Signs.Sign
var _effects: Signs.Sign
var _graphics: Signs.Sign
var _leave: Signs.Sign


func _init() -> void:
	super(0.55)


func _ready() -> void:
	Signs.board(page, Rect2(420, 92, 440, 604))
	_write_title("JEDA")
	Signs.sign_button(page, Rect2(450, 224, 368, 90), "LANJUT", 40, Signs.RED, -0.018, 40.0, 101).pressed.connect(hide)
	Signs.sign_button(page, Rect2(474, 328, 332, 60), "CARA BERMAIN", 22, Signs.TAN, 0.016, 0.0, 102).pressed.connect(
		func(): help_pressed.emit())
	_music = Signs.sign_button(page, Rect2(474, 398, 332, 60), "MUSIK: NYALA", 22, Signs.GOLD, -0.012, 0.0, 103)
	_music.pressed.connect(func(): music_pressed.emit())
	_effects = Signs.sign_button(page, Rect2(474, 468, 332, 60), "EFEK: NYALA", 22, Signs.GOLD, 0.01, 0.0, 105)
	_effects.pressed.connect(func(): effects_pressed.emit())
	_graphics = Signs.sign_button(page, Rect2(474, 538, 332, 60), "GRAFIS: OTOMATIS", 22, Signs.GOLD, -0.01, 0.0, 106)
	_graphics.pressed.connect(func(): graphics_pressed.emit())
	_leave = Signs.sign_button(page, Rect2(474, 614, 332, 60), "MENU UTAMA", 22, Signs.BLUE, 0.014, 0.0, 104)
	_leave.pressed.connect(func(): leave_pressed.emit())
	Ui.sandal_icon(page, Vector2(422, 126), 118, Ui.YELLOW, Ui.RED, -0.55)


func _write_title(value: String) -> void:
	if _title:
		_title.queue_free()
	_title = Signs.title(page, value, Vector2(640, 162), 58, Ui.YELLOW)


## In a room there is no pausing, and leaving means leaving the room.
func set_online(online: bool) -> void:
	_write_title("MENU" if online else "JEDA")
	_leave.write("KELUAR DARI RUANG" if online else "MENU UTAMA")


func show_levels(music: String, effects: String) -> void:
	_music.write("MUSIK: " + music)
	_effects.write("EFEK: " + effects)


func show_graphics(choice: String) -> void:
	_graphics.write("GRAFIS: " + choice)

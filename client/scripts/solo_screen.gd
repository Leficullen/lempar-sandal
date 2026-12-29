extends "res://scripts/art/signs.gd".Screen
## Setting up a match against bots: how many, where, and how good the rivals are.

signal play_pressed
signal size_picked(team_size: int)
signal map_picked(map: String)
signal level_picked(level: String)

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")
const MapPicker := preload("res://scripts/art/map_picker.gd")
## As the server names them, with what to expect.
const LEVELS := {"santai": "Lawan pelan dan sering meleset. Cocok buat baru belajar.",
	"biasa": "Lawan seimbang dengan timmu.",
	"jago": "Lawan cepat, jitu, dan pintar menghindar. Siap-siap!"}
const PLACES := {"kampung": "Lapangan terbuka, sedikit tempat sembunyi.",
	"sekolah": "Banyak tempat sembunyi: pot, toren air, tumpukan kursi.",
	"nelayan": "Awas ombak! Di air jalanmu pelan, tapi menghindar tetap cepat.",
	"stulo": "Ruang mahasiswa, sehabis kelas."}

var start: Signs.Sign

var _sizes := {}
var _maps := MapPicker.new(Vector2(208, 66), 21.0)
var _place: Label
var _levels := {}
var _level: Label


func _init() -> void:
	super(0.45)


func _ready() -> void:
	Signs.board(page, Rect2(270, 40, 740, 650), true, 40, "solo", Rect2(390, 46, 500, 92))
	Signs.title(page, "MAIN SENDIRI", Vector2(640, 92), 44, Ui.YELLOW)
	Signs.card(page, Rect2(300, 134, 150, 34), Signs.SLATE, "PEMAIN", 16)
	var group := ButtonGroup.new()
	for i in 3:
		var n: int = [3, 5, 7][i]
		var tag := Signs.Tag.new(Vector2(520 + i * 120, 164), 36.0, "%d vs %d" % [n, n], 18)
		tag.button_group = group
		page.add_child(tag)
		tag.pressed.connect(func(): size_picked.emit(n))
		_sizes[n] = tag
	Signs.card(page, Rect2(300, 218, 150, 34), Signs.SLATE, "TEMPAT MAIN", 16)
	_maps.position = Vector2(640 - _maps.size.x / 2.0, 262)
	page.add_child(_maps)
	_maps.picked.connect(func(map: String): map_picked.emit(map))
	_place = Ui.label(Signs.card(page, Rect2(318, 338, 644, 36), Signs.SLATE), "", 16, Signs.PALE)
	_place.size = Vector2(644, 36)
	Signs.card(page, Rect2(300, 392, 150, 34), Signs.SLATE, "LAWAN", 16)
	for i in LEVELS.size():
		var level: String = LEVELS.keys()[i]
		var one := Signs.sign_button(page, Rect2(318 + i * 218, 436, 208, 62), level.to_upper(), 21, Signs.TAN,
			0.014 if i % 2 else -0.014, 0.0, 150 + i)
		one.pressed.connect(func(): level_picked.emit(level))
		_levels[level] = one
	_level = Ui.label(Signs.card(page, Rect2(318, 508, 644, 36), Signs.SLATE), "", 16, Signs.PALE)
	_level.size = Vector2(644, 36)
	start = Signs.sign_button(page, Rect2(560, 566, 380, 94), "MULAI!", 46, Signs.GREEN, -0.012, 40.0, 155)
	start.pressed.connect(func(): play_pressed.emit())
	Signs.sign_button(page, Rect2(312, 582, 210, 64), "KEMBALI", 20, Signs.TAN, 0.016, 0.0, 156).pressed.connect(hide)


func show_choices(team_size: int, map: String, level: String) -> void:
	for n in _sizes:
		_sizes[n].set_pressed_no_signal(n == team_size)
		_sizes[n].light(n == team_size)
	_maps.choose(map)
	_place.text = PLACES.get(map, "")
	for one in _levels:
		_levels[one].repaint(Signs.GREEN if one == level else Signs.TAN)
	_level.text = LEVELS.get(level, "")

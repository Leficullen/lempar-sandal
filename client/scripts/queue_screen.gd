extends Control
## Looking for opponents: a board to start, a strip that stays in sight while
## something else is played, and the question whether you are ready.

signal search_pressed
signal cancel_pressed
signal play_pressed  # a match against bots meanwhile
signal ready_pressed
signal toggled  # the board opened or closed

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")
const TextBox := preload("res://scripts/art/text_box.gd")
const NEED := 6

var nickname: TextBox
var searching := false
var asking: bool:
	get:
		return _ask.visible

var _board: Signs.Screen
var _form := Control.new()
var _wait := Control.new()
var _count: Label
var _clock: Label
var _seats: Seats
var _strip: Panel
var _strip_text: Label
var _ask: Signs.Screen
var _ask_seats: Seats
var _ask_text: Label
var _ready_sign: Signs.Sign
var _message: Label
var _free := true
var _found := 0
var _busy := false
var _time := 0.0
var _left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_strip()
	_build_board()
	_build_ask()


func board_open() -> bool:
	return _board.visible


## The board as it stands: to start searching, or searching already.
func open() -> void:
	_form.visible = not searching
	_wait.visible = searching
	_board.show()
	_tell("")


## The search has begun, or has begun again.
func begin() -> void:
	searching = true
	_time = 0.0
	found(0, false)
	open()


## Over, for whatever reason; `message` says why, if it was not the player.
func finish(message := "") -> void:
	searching = false
	_ask.hide()
	_strip.hide()
	_board.hide()
	if message != "":
		open()
		_tell(message)


func found(people: int, busy: bool) -> void:
	_found = people
	_busy = busy
	_ask.hide()
	_seats.taken = people
	_seats.queue_redraw()


## `mine` is whether you have said yes, `left` the seconds to do so.
func ask(yes: int, need: int, mine: bool, left: float) -> void:
	_left = left
	_board.hide()
	_ask.show()
	_ask_seats.taken = yes
	_ask_seats.seats = need
	_ask_seats.queue_redraw()
	_ready_sign.visible = not mine


## Out of the way, but still searching.
func minimize() -> void:
	_board.hide()


func _tell(message: String) -> void:
	_message.text = message
	_message.get_parent().visible = message != ""


## Where the strip goes: under a match's clock, or beside the menu's signpost.
## Nowhere while another board is open.
func place(free: bool, on_menu: bool) -> void:
	_free = free
	_strip.offset_left = -215 + (270 if on_menu else 0)
	_strip.offset_right = _strip.offset_left + 430


func _process(delta: float) -> void:
	if not searching:
		return
	_time += delta
	_strip.visible = _free and not _board.visible and not _ask.visible
	var clock := "%d:%02d" % [int(_time) / 60, int(_time) % 60]
	_clock.text = "Sudah menunggu %s" % clock
	_count.text = "Lengkap! Menunggu lapangan kosong..." if _busy else "%d dari %d pemain" % [_found, NEED]
	_strip_text.text = "Mencari lawan  %d/%d   %s" % [_found, NEED, clock]
	if _ask.visible:
		_left = maxf(_left - delta, 0.0)
		_ask_text.text = "Tekan SIAP sebelum %d detik!" % ceili(_left) if _ready_sign.visible \
			else "Menunggu yang lain... %d" % ceili(_left)


func _build_board() -> void:
	_board = Signs.Screen.new(0.45)
	add_child(_board)
	_board.visibility_changed.connect(func(): toggled.emit())
	var page := _board.page
	Signs.board(page, Rect2(320, 60, 640, 600), true, 40, "queue", Rect2(410, 74, 460, 92))
	Signs.title(page, "CARI LAWAN", Vector2(640, 120), 46, Ui.YELLOW)
	Signs.card(page, Rect2(350, 166, 580, 40), Signs.SLATE, "3 lawan 3. Semuanya pemain asli, tanpa bot.", 18)
	for part in [_form, _wait]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(part)

	nickname = TextBox.new(Rect2(440, 240, 400, 62), "nama panggilanmu", 12, "Nama panggilanmu")
	_form.add_child(nickname)
	Signs.sign_button(_form, Rect2(430, 336, 400, 96), "CARI!", 46, Signs.BLUE, -0.014, 40.0, 200).pressed.connect(
		func(): search_pressed.emit())
	var note := Ui.label(Signs.card(_form, Rect2(390, 456, 500, 60), Signs.SLATE), "", 16, Signs.PALE)
	note.size = Vector2(500, 60)
	note.text = "Tempat main diacak. Sambil menunggu kamu\nbisa main lawan bot dulu."
	Signs.sign_button(_form, Rect2(530, 578, 220, 60), "KEMBALI", 20, Signs.TAN, 0.016, 0.0, 201).pressed.connect(
		func(): _board.hide())

	_seats = Seats.new()
	_seats.position = Vector2(400, 222)
	_wait.add_child(_seats)
	_count = Ui.label(_wait, "", 24, Signs.CREAM, 6)
	_count.position = Vector2(340, 306)
	_count.size = Vector2(600, 34)
	_clock = Ui.label(_wait, "", 17, Signs.CREAM, 5)
	_clock.position = Vector2(340, 342)
	_clock.size = Vector2(600, 26)
	Signs.sign_button(_wait, Rect2(400, 388, 450, 88), "MAIN SAMBIL MENUNGGU", 27, Signs.GREEN, -0.012, 34.0, 202).pressed.connect(
		func(): play_pressed.emit())
	var tip := Ui.label(Signs.card(_wait, Rect2(390, 496, 500, 60), Signs.SLATE), "", 16, Signs.PALE)
	tip.size = Vector2(500, 60)
	tip.text = "Kami panggil kalau lawannya sudah lengkap.\nJangan tutup atau sembunyikan halaman ini, ya."
	Signs.sign_button(_wait, Rect2(400, 578, 220, 60), "BATAL", 20, Signs.RED, 0.016, 0.0, 203).pressed.connect(
		func(): cancel_pressed.emit())
	Signs.sign_button(_wait, Rect2(660, 578, 220, 60), "KE MENU", 20, Signs.TAN, -0.016, 0.0, 204).pressed.connect(
		func(): _board.hide())
	var slate := Signs.card(page, Rect2(370, 526, 540, 40), Signs.SLATE)
	_message = Ui.label(slate, "", 15, Color("ffd9c2"))
	_message.size = Vector2(540, 40)
	slate.hide()
	_board.hide()


## Clear of the score, the clock and the thumbs' buttons.
func _build_strip() -> void:
	_strip = Signs.card(self, Rect2(0, 0, 430, 58), Signs.SLATE)
	_strip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_strip.offset_left = -215
	_strip.offset_right = 215
	_strip.offset_top = 184
	_strip.offset_bottom = 242
	_strip_text = Ui.label(_strip, "", 17, Signs.PALE)
	_strip_text.position = Vector2(12, 0)
	_strip_text.size = Vector2(296, 58)
	var stop := Ui.button(_strip, "Batal", Signs.RED, Signs.CREAM, 16, Vector2(100, 36))
	stop.position = Vector2(320, 5)
	stop.pressed.connect(func(): cancel_pressed.emit())
	_strip.hide()


func _build_ask() -> void:
	_ask = Signs.Screen.new(0.6)
	add_child(_ask)
	var page := _ask.page
	Signs.board(page, Rect2(340, 150, 600, 420), true, 40, "queue")
	Signs.title(page, "LAWAN DITEMUKAN!", Vector2(640, 214), 38, Ui.YELLOW)
	_ask_seats = Seats.new()
	_ask_seats.position = Vector2(400, 262)
	page.add_child(_ask_seats)
	_ask_text = Ui.label(Signs.card(page, Rect2(410, 352, 460, 42), Signs.SLATE), "", 19, Signs.PALE)
	_ask_text.size = Vector2(460, 42)
	_ready_sign = Signs.sign_button(page, Rect2(440, 420, 380, 110), "SIAP!", 56, Signs.GREEN, -0.012, 40.0, 205)
	_ready_sign.pressed.connect(func(): ready_pressed.emit())
	_ask.hide()


## Six sandals: the ones found or ready in colour, the others grey.
class Seats extends Control:
	const Ui := preload("res://scripts/art/ui_style.gd")
	var seats := NEED:
		set(value):
			if value != seats:
				seats = value
	var taken := 0
	var _icons := []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(480, 76)
		for i in NEED:
			_icons.append(Ui.sandal_icon(self, Vector2(40 + i * 80, 38), 72, Ui.YELLOW, Ui.RED, 0.12))

	func _draw() -> void:
		for i in _icons.size():
			var on := i < taken
			_icons[i].fill = Ui.YELLOW if on else Color("7a6a58")
			_icons[i].strap = ([Ui.RED, Ui.BLUE][i % 2]) if on else Color("5a4c3e")
			_icons[i].visible = i < seats
			_icons[i].queue_redraw()

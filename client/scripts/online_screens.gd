extends Control
## Creating and joining a room, its lobby, and the notice for a lost connection.

signal create_pressed(nickname: String)
signal join_pressed(nickname: String, code: String)
signal team_pressed(team: int)
signal size_pressed(size: int)
signal map_pressed(map: String)
signal start_pressed
signal copy_pressed
signal leave_pressed
signal entry_toggled  # the join screen opened or closed

const Ui := preload("res://scripts/art/ui_style.gd")
const Signs := preload("res://scripts/art/signs.gd")
const MapPicker := preload("res://scripts/art/map_picker.gd")
const PALE_RED := Color("ffd9c2")  # a problem, chalked on a slate
const TEAMS := ["MERAH", "BIRU"]
const TEAM_COLORS := [Ui.RED, Ui.BLUE]

var _entry: Signs.Screen
var _lobby: Signs.Screen
var _lost: Control
## On a phone the fields are filled in with the browser's own box: the game has
## no keyboard of its own there.
var touch := false:
	set(value):
		touch = value
		for one in [_name, _code]:
			if one:
				one.editable = not value
var _name: LineEdit
var _code: LineEdit
var _code_shown := ""
var _letters: Array[Signs.Baked] = []
var _link: Label
var _sizes: Array[Signs.Tag] = []
var _maps := MapPicker.new(Vector2(118, 52), 15.0, 440.0)
var _rows: Array[Control] = []  # each team's names
var _switch: Signs.Sign
var _start: Signs.Sign
var _waiting: Panel
var _messages: Array[Label] = []
var _my_team := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_entry()
	_build_lobby()
	_build_lost()
	close()


func close() -> void:
	for screen in [_entry, _lobby, _lost]:
		screen.hide()


func show_entry(nickname: String, code: String) -> void:
	close()
	_name.text = nickname
	_code.text = code
	set_message("")
	_entry.show()


func set_message(message: String) -> void:
	for label in _messages:
		label.text = message
		label.get_parent().visible = message != ""


func entry_open() -> bool:
	return _entry.visible


func show_lost(lost: bool) -> void:
	_lost.visible = lost


func show_lobby(room: Dictionary, me: int, link: String) -> void:
	if not _lobby.visible:
		set_message("")
	close()
	_lobby.show()
	var host := int(room.host) == me
	var waiting_for_result: bool = room.phase != "lobby"
	_write_code(room.code)
	_link.text = link
	for i in 3:
		var n: int = [3, 5, 7][i]
		_sizes[i].set_pressed_no_signal(n == room.size)
		_sizes[i].light(n == room.size)
		_sizes[i].disabled = not host or waiting_for_result
	_maps.choose(room.get("map", "kampung"))
	_maps.lock(not host or waiting_for_result)
	for team in 2:
		for child in _rows[team].get_children():
			child.queue_free()
		var people: Array = room.members.filter(func(m): return m.team == team)
		for i in int(room.size):
			var text := "(bot)"
			var you := false
			if i < people.size():
				var m: Dictionary = people[i]
				text = m.name
				if int(m.id) == me:
					_my_team = team
					you = true
					text += " (kamu)"
				if int(m.id) == int(room.host):
					text += " - tuan rumah"
				if not m.online:
					text += " (terputus)"
			_name_row(team, i, int(room.size), text, i < people.size(), you)
	_switch.disabled = waiting_for_result
	_start.visible = host and not waiting_for_result
	_waiting.visible = not _start.visible
	_waiting.get_child(0).text = "Menunggu tuan rumah memulai..." if not waiting_for_result \
		else "Pertandingan baru saja selesai. Tunggu tuan rumah."


## The room code, one wooden tile per letter.
func _write_code(code: String) -> void:
	if code == _code_shown:
		return
	_code_shown = code
	for letter in _letters:
		letter.queue_free()
	_letters.clear()
	for i in code.length():
		_letters.append(Signs.title(_lobby.page, code[i], Vector2(111 + i * 84, 121), 46))


## One seat in a team: a person, or the bot that will fill it.
func _name_row(team: int, index: int, seats: int, text: String, person: bool, you: bool) -> void:
	var step := minf(60.0, 314.0 / seats)
	var rect := Rect2(160 + team * 572, 272 + index * step, 388, step - (10.0 if step >= 60.0 else 6.0))
	var fill := Color(0.93, 0.85, 0.68, 0.45)
	if person:
		fill = Ui.YELLOW if you else Signs.CREAM
	var row := Ui.panel(_rows[team], rect, fill, 10, 3)
	var width := 284.0  # clear of the sandal at the left, and centred
	var wide := Ui.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var label := Ui.label(row, text, int(20.0 * minf(1.0, width / wide)), Ui.INK if person else Color("5a4636"))
	label.position = Vector2((rect.size.x - width) / 2.0, 0)
	label.size = Vector2(width, rect.size.y)
	if person:
		Ui.sandal_icon(row, Vector2(30, rect.size.y / 2.0), rect.size.y * 0.76, TEAM_COLORS[team], Signs.CREAM, 0.5)


## A slate that shows what went wrong, hidden while there is nothing to say.
func _message_slate(page: Control, rect: Rect2) -> void:
	var slate := Signs.card(page, rect, Signs.SLATE)
	var label := Ui.label(slate, "", 15, PALE_RED)
	label.size = rect.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slate.hide()
	_messages.append(label)


func _field(page: Control, placeholder: String, length: int, rect: Rect2) -> LineEdit:
	var out := Ui.field(page, placeholder, length, rect.size)
	out.add_theme_stylebox_override("normal", Ui.box(Signs.CREAM, 10, 4, 5))
	out.position = rect.position
	out.size = rect.size
	out.add_theme_stylebox_override("read_only", Ui.box(Signs.CREAM, 10, 4, 5))
	out.add_theme_color_override("font_uneditable_color", Ui.INK)
	out.gui_input.connect(func(event: InputEvent):
		if touch and event is InputEventMouseButton and not event.pressed:
			_ask(out, placeholder))
	return out


func _ask(field: LineEdit, placeholder: String) -> void:
	var window = JavaScriptBridge.get_interface("window")
	if window == null:
		return
	var value = window.prompt("Kode ruang (5 huruf)" if field == _code else "Nama panggilanmu", field.text)
	if value != null:
		field.text = str(value).strip_edges().left(field.max_length)
		if field == _code:
			field.text = field.text.to_upper()


func _build_entry() -> void:
	_entry = Signs.Screen.new(0.45)
	add_child(_entry)
	_entry.visibility_changed.connect(func(): entry_toggled.emit())
	var page := _entry.page
	Signs.board(page, Rect2(360, 56, 560, 632))
	Signs.title(page, "MAIN BARENG", Vector2(640, 116), 44)
	Ui.label(page, "Nama panggilanmu", 18, Signs.CREAM, 5).position = Vector2(556, 164)
	_name = _field(page, "misalnya: Budi", 12, Rect2(440, 200, 400, 60))
	Signs.sign_button(page, Rect2(420, 286, 440, 80), "BUAT RUANG BARU", 27, Signs.RED, -0.012, 0.0, 51).pressed.connect(
		func(): create_pressed.emit(_name.text))
	Signs.card(page, Rect2(420, 396, 440, 36), Signs.SLATE, "atau gabung dengan kode dari teman")
	_code = _field(page, "KODE", 5, Rect2(420, 456, 236, 68))
	_code.add_theme_font_size_override("font_size", 26)
	_code.text_changed.connect(func(text: String):
		var caret := _code.caret_column
		_code.text = text.to_upper()
		_code.caret_column = caret)
	_code.text_submitted.connect(func(_text: String): _join())
	Signs.sign_button(page, Rect2(676, 456, 176, 68), "GABUNG", 19, Signs.BLUE, 0.02, 26.0, 52).pressed.connect(_join)
	_message_slate(page, Rect2(420, 536, 440, 40))
	Signs.sign_button(page, Rect2(530, 592, 220, 60), "KEMBALI", 20, Signs.TAN, -0.018, 0.0, 53).pressed.connect(
		func(): _entry.hide())
	Ui.sandal_icon(page, Vector2(362, 96), 112, Ui.YELLOW, Ui.RED, -0.6)
	Ui.sandal_icon(page, Vector2(930, 640), 112, Signs.CREAM, Ui.BLUE, 0.7)


func _join() -> void:
	var code := _code.text.strip_edges().to_upper()
	if code.length() != 5:
		set_message("Kode ruang terdiri dari 5 huruf.")
		return
	join_pressed.emit(_name.text, code)


func _build_lobby() -> void:
	_lobby = Signs.Screen.new(0.5)
	add_child(_lobby)
	var page := _lobby.page
	Signs.hang(page, [108, 456], 80)
	Signs.card(page, Rect2(74, 28, 196, 36), Signs.SLATE, "KODE RUANG", 18)
	for i in 5:
		Signs.plank(page, Rect2(74 + i * 84, 76, 74, 90), Color("e9c487"), 0.03 if i % 2 else -0.035, 0.0, 60 + i, false)
	Signs.sign_button(page, Rect2(520, 92, 250, 58), "SALIN TAUTAN", 18, Signs.TAN, 0.015, 0.0, 61).pressed.connect(
		func(): copy_pressed.emit())
	_link = Ui.label(page, "", 13, Signs.CREAM, 5)
	_link.position = Vector2(445, 168)
	_link.size = Vector2(400, 22)
	var group := ButtonGroup.new()
	for i in 3:
		var n: int = [3, 5, 7][i]
		var tag := Signs.Tag.new(Vector2(908 + i * 112, 86), 33.0, "%d vs %d" % [n, n], 17)
		tag.button_group = group
		tag.pressed.connect(func(): size_pressed.emit(n))
		page.add_child(tag)
		_sizes.append(tag)
	_maps.position = Vector2(997 - _maps.size.x / 2.0, 134)  # centred, however many there are
	page.add_child(_maps)
	_maps.picked.connect(func(map: String): map_pressed.emit(map))
	for team in 2:
		var left := 96.0 + team * 572.0
		Signs.board(page, Rect2(left, 204, 516, 382), false, 70 + team * 10)
		Signs.plank(page, Rect2(left + 98, 194, 320, 66), [Signs.RED, Signs.BLUE][team], -0.012 + team * 0.024, 0.0, 80 + team)
		Signs.title(page, TEAMS[team], Vector2(left + 258, 227), 30)
		var rows := Control.new()
		rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(rows)
		_rows.append(rows)
	_message_slate(page, Rect2(390, 586, 500, 28))
	_switch = Signs.sign_button(page, Rect2(96, 624, 250, 68), "PINDAH TIM", 22, Signs.TAN, -0.015, 0.0, 91)
	_switch.pressed.connect(func(): team_pressed.emit(1 - _my_team))
	_start = Signs.sign_button(page, Rect2(430, 616, 380, 88), "MULAI!", 44, Signs.GREEN, 0.012, 42.0, 92)
	_start.pressed.connect(func(): start_pressed.emit())
	_waiting = Signs.card(page, Rect2(380, 630, 520, 56), Signs.SLATE, "Menunggu tuan rumah...", 18)
	Signs.sign_button(page, Rect2(934, 624, 250, 68), "KELUAR", 22, Signs.TAN, 0.018, 0.0, 93).pressed.connect(
		func(): leave_pressed.emit())


func _build_lost() -> void:
	_lost = Ui.full(self, 0.6)
	var box := Ui.card(_lost, 14)
	Ui.label(box, "Koneksi terputus", 32)
	Ui.label(box, "Menyambung lagi... temanmu tetap bermain.", 18)
	Ui.button(box, "Menu Utama", Ui.PAPER, Ui.INK, 20, Vector2(360, 46)).pressed.connect(func(): leave_pressed.emit())

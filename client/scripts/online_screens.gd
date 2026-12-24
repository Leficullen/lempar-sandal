extends Control
## Creating and joining a room, its lobby, and the notice for a lost connection.

signal create_pressed(nickname: String)
signal join_pressed(nickname: String, code: String)
signal team_pressed(team: int)
signal size_pressed(size: int)
signal start_pressed
signal copy_pressed
signal leave_pressed

const Ui := preload("res://scripts/art/ui_style.gd")
const TEAMS := ["MERAH", "BIRU"]
const TEAM_COLORS := [Ui.RED, Ui.BLUE]

var _entry: Control
var _lobby: Control
var _lost: Control
var _name: LineEdit
var _code: LineEdit
var _code_shown: Label
var _link: Label
var _sizes: Array[Button] = []
var _columns: Array[VBoxContainer] = []
var _switch: Button
var _start: Button
var _waiting: Label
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
		label.visible = message != ""


func show_lost(lost: bool) -> void:
	_lost.visible = lost


func show_lobby(room: Dictionary, me: int, link: String) -> void:
	if not _lobby.visible:
		set_message("")
	close()
	_lobby.show()
	var host := int(room.host) == me
	var waiting_for_result: bool = room.phase != "lobby"
	_code_shown.text = room.code
	_link.text = link
	for i in 3:
		var n: int = [3, 5, 7][i]
		_sizes[i].set_pressed_no_signal(n == room.size)
		_sizes[i].disabled = not host or waiting_for_result
		# The chosen size keeps its colour for guests, who cannot press it.
		_sizes[i].add_theme_stylebox_override("disabled", Ui.box(Ui.YELLOW if n == room.size else Ui.PAPER_DARK, 16, 3, 2))
	for team in 2:
		for child in _columns[team].get_children():
			child.queue_free()
		var people: Array = room.members.filter(func(m): return m.team == team)
		for i in room.size:
			var text := "(bot)"
			var color := Color("8a7a66")
			if i < people.size():
				var m: Dictionary = people[i]
				text = m.name
				color = Ui.INK
				if int(m.id) == me:
					_my_team = team
					text += " (kamu)"
				if int(m.id) == int(room.host):
					text += " - tuan rumah"
				if not m.online:
					text += " (terputus)"
			Ui.label(_columns[team], text, 17, color)
	_switch.disabled = waiting_for_result
	_start.visible = host and not waiting_for_result
	_waiting.visible = not _start.visible
	_waiting.text = "Menunggu tuan rumah memulai..." if not waiting_for_result else "Pertandingan baru saja selesai. Tunggu tuan rumah."


func _card(shade: float, separation: int) -> Array:
	var screen := Ui.full(self, shade)
	return [screen, Ui.card(screen, separation)]


func _message_label(box: VBoxContainer) -> void:
	var label := Ui.label(box, "", 15, Ui.RED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(440, 0)
	label.hide()
	_messages.append(label)


func _build_entry() -> void:
	var made := _card(0.5, 10)
	_entry = made[0]
	var box: VBoxContainer = made[1]
	Ui.label(box, "Main Bareng", 40)
	Ui.label(box, "Nama panggilanmu", 16)
	_name = Ui.field(box, "misalnya: Budi", 12, Vector2(440, 46))
	Ui.button(box, "Buat Ruang Baru", Ui.RED, Ui.PAPER, 24, Vector2(440, 56)).pressed.connect(
		func(): create_pressed.emit(_name.text))
	Ui.label(box, "atau gabung dengan kode dari teman", 16)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_code = Ui.field(row, "KODE", 5, Vector2(280, 50))
	_code.text_changed.connect(func(text: String):
		var caret := _code.caret_column
		_code.text = text.to_upper()
		_code.caret_column = caret)
	_code.text_submitted.connect(func(_text: String): _join())
	Ui.button(row, "Gabung", Ui.BLUE, Ui.PAPER, 22, Vector2(150, 50)).pressed.connect(_join)
	_message_label(box)
	Ui.button(box, "Kembali", Ui.PAPER, Ui.INK, 19, Vector2(440, 42)).pressed.connect(func(): _entry.hide())


func _join() -> void:
	var code := _code.text.strip_edges().to_upper()
	if code.length() != 5:
		set_message("Kode ruang terdiri dari 5 huruf.")
		return
	join_pressed.emit(_name.text, code)


func _build_lobby() -> void:
	var made := _card(0.5, 8)
	_lobby = made[0]
	var box: VBoxContainer = made[1]
	Ui.label(box, "Kode ruang", 16)
	_code_shown = Ui.label(box, "", 46, Ui.YELLOW, 14)
	Ui.button(box, "Salin Tautan Undangan", Ui.PAPER, Ui.INK, 18, Vector2(560, 40)).pressed.connect(
		func(): copy_pressed.emit())
	_link = Ui.label(box, "", 13, Color("8a7a66"))
	var sizes := HBoxContainer.new()
	sizes.alignment = BoxContainer.ALIGNMENT_CENTER
	sizes.add_theme_constant_override("separation", 10)
	box.add_child(sizes)
	var group := ButtonGroup.new()
	for n in [3, 5, 7]:
		var b := Ui.button(sizes, "%d vs %d" % [n, n], Ui.PAPER_DARK, Ui.INK, 19, Vector2(110, 38))
		b.toggle_mode = true
		b.button_group = group
		for style in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(style, Ui.box(Ui.YELLOW, 16, 3, 2))
		b.pressed.connect(func(): size_pressed.emit(n))
		_sizes.append(b)
	var teams := HBoxContainer.new()
	teams.add_theme_constant_override("separation", 16)
	box.add_child(teams)
	for team in 2:
		var column := VBoxContainer.new()
		column.custom_minimum_size = Vector2(272, 0)
		teams.add_child(column)
		var head := Ui.chip(column, Rect2(0, 0, 272, 34), "Tim " + TEAMS[team], 19, TEAM_COLORS[team], Ui.PAPER, 12)
		head.custom_minimum_size = Vector2(272, 34)
		var people := VBoxContainer.new()
		people.custom_minimum_size = Vector2(272, 168)  # seven names
		people.add_theme_constant_override("separation", 0)
		column.add_child(people)
		_columns.append(people)
	_start = Ui.button(box, "Mulai", Ui.RED, Ui.PAPER, 28, Vector2(560, 56))
	_start.pressed.connect(func(): start_pressed.emit())
	_waiting = Ui.label(box, "", 17)
	_message_label(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_switch = Ui.button(row, "Pindah Tim", Ui.PAPER, Ui.INK, 18, Vector2(272, 40))
	_switch.pressed.connect(func(): team_pressed.emit(1 - _my_team))
	Ui.button(row, "Keluar", Ui.PAPER, Ui.INK, 18, Vector2(272, 40)).pressed.connect(func(): leave_pressed.emit())


func _build_lost() -> void:
	var made := _card(0.6, 14)
	_lost = made[0]
	var box: VBoxContainer = made[1]
	Ui.label(box, "Koneksi terputus", 32)
	Ui.label(box, "Menyambung lagi... temanmu tetap bermain.", 18)
	Ui.button(box, "Menu Utama", Ui.PAPER, Ui.INK, 20, Vector2(360, 46)).pressed.connect(func(): leave_pressed.emit())

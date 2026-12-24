class_name Hud
extends CanvasLayer
## Menus, help, in-match status and results. Indonesian UI text.

signal play_pressed(team_size: int)
signal menu_pressed
signal rematch_pressed

const TEAMS := ["MERAH", "BIRU"]
const HELP := """[b]Tujuan[/b]
Tim penyerang merobohkan tumpukan tiga sandal, lalu menyusunnya lagi.
Tim penjaga mengambil sandal lempar dan mengenai penyerang.

[b]Babak[/b]
Tiap penyerang punya 3 kesempatan melempar. Setelah roboh, ada 90 detik untuk
menyusun. Kena lemparan = keluar sampai babak berikutnya. Susunan selesai = 1 poin.
Penjaga yang memegang sandal tidak boleh berjalan.

[b]Kontrol[/b]
WASD / panah: jalan        Mouse: arah
Tahan klik kiri lalu lepas: lempar
Klik kanan / Q: oper ke teman
Tahan E: ambil sandal (penjaga) atau susun sandal (penyerang)
Spasi: menghindar          Esc: menu
Roda mouse: perbesar / perkecil"""

var menu: Control
var help_panel: Control
var match_ui: Control
var result: Control
var pause_panel: Control
var score_label: Label
var timer_label: Label
var info_label: Label
var hint_label: Label
var banner: Label
var build_bar: ProgressBar
var charge_bar: ProgressBar
var result_label: Label
var status_label: Label
var play_button: Button
var team_size := 3
var banner_time := 0.0


func _ready() -> void:
	menu = _panel()
	var box := _column(menu)
	_label(box, "LEMPAR SANDAL", 64, Color("ffe08a"))
	_label(box, "Main di lapangan kampung, seperti dulu.", 20)
	var sizes := HBoxContainer.new()
	sizes.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(sizes)
	var group := ButtonGroup.new()
	for n in [3, 5, 7]:
		var b := _button(sizes, "%d vs %d" % [n, n], func(): team_size = n)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = n == 3
	play_button = _button(box, "Main Sendiri", func(): play_pressed.emit(team_size))
	_button(box, "Buat / Gabung Ruang (segera hadir)", func(): pass).disabled = true
	_button(box, "Cara Bermain", func(): help_panel.show())
	status_label = _label(box, "", 16, Color("ffb4a2"))

	match_ui = Control.new()
	_full(match_ui)
	match_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(match_ui)
	score_label = _hud_label(28, Vector2(20, 14))
	info_label = _hud_label(18, Vector2(20, 56))
	timer_label = _label(match_ui, "", 40)
	timer_label.anchor_left = 1.0
	timer_label.anchor_right = 1.0
	timer_label.offset_left = -120
	timer_label.offset_right = -20
	timer_label.offset_top = 10
	hint_label = _centered(match_ui, 22, 1.0, -70)
	banner = _centered(match_ui, 40, 0.0, 110)
	build_bar = _bar(-120, Color("7ed957"))
	charge_bar = _bar(-100, Color("ffb627"))

	result = _panel()
	var rbox := _column(result)
	result_label = _label(rbox, "", 36, Color("ffe08a"))
	_button(rbox, "Main Lagi", func(): rematch_pressed.emit())
	_button(rbox, "Menu Utama", func(): menu_pressed.emit())

	pause_panel = _panel()
	var pbox := _column(pause_panel)
	_label(pbox, "Jeda", 36)
	_button(pbox, "Lanjut", func(): pause_panel.hide())
	_button(pbox, "Cara Bermain", func(): help_panel.show())
	_button(pbox, "Menu Utama", func(): menu_pressed.emit())

	help_panel = _panel(0.97)
	var hbox := _column(help_panel)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.text = HELP
	text.fit_content = true
	text.custom_minimum_size = Vector2(760, 0)
	hbox.add_child(text)
	_button(hbox, "Tutup", func(): help_panel.hide())
	show_menu()


func show_menu() -> void:
	_show_only(menu)


func show_match() -> void:
	_show_only(match_ui)


func show_result(state: Dictionary) -> void:
	var title := "SERI!"
	if state.winner >= 0:
		title = "Tim %s MENANG!" % TEAMS[state.winner]
	result_label.text = "%s\nMERAH %d - %d BIRU" % [title, state.score[0], state.score[1]]
	result.show()


func flash(message: String, seconds := 1.8) -> void:
	banner.text = message
	banner_time = seconds


func update_match(state: Dictionary, you: Dictionary, delta: float) -> void:
	banner_time -= delta
	banner.visible = banner_time > 0.0
	score_label.text = "MERAH %d - %d BIRU" % [state.score[0], state.score[1]]
	var attacking: bool = state.attackTeam == you.team
	var round_name := "Babak %d/%d" % [state.round + 1, state.rounds]
	if state.round >= state.rounds:
		round_name = "Babak tambahan"
	var alive := 0
	for p in state.players:
		if p.team == state.attackTeam and p.alive:
			alive += 1
	info_label.text = "%s\nKamu: tim %s (%s)\nPenyerang tersisa: %d   Susunan: %d/3" % [
		round_name, TEAMS[you.team], "PENYERANG" if attacking else "PENJAGA", alive, state.placed]
	timer_label.text = "%d" % ceili(maxf(state.timer, 0.0))
	timer_label.visible = state.phase in ["throw", "chase"]
	build_bar.visible = state.phase == "chase" and state.progress > 0.0
	build_bar.value = state.progress
	var holding: bool = state.sandal.holder == you.id
	var hint := ""
	if state.phase == "throw":
		if holding:
			hint = "Giliranmu! Bidik tumpukan, tahan klik kiri lalu lepas. Sisa: %d" % state.attempts
		else:
			hint = "Menunggu lemparan... (sisa %d)" % state.attempts
	elif state.phase == "chase":
		if not you.alive:
			hint = "Kamu kena! Menonton dulu sampai babak selesai."
		elif attacking:
			hint = "Susun sandal: berdiri di lingkaran, tahan E. Awas lemparan!"
		elif holding:
			hint = "Klik kiri: lempar ke lawan. Klik kanan / Q: oper."
		else:
			hint = "Dekati sandal lempar dan tahan E untuk mengambil."
	hint_label.text = hint


func _show_only(which: Control) -> void:
	for c in [menu, match_ui, result, pause_panel, help_panel]:
		c.visible = c == which


func _full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _panel(opacity := 0.82) -> Control:
	var bg := ColorRect.new()
	bg.color = Color(0.11, 0.08, 0.06, opacity)
	_full(bg)
	add_child(bg)
	return bg


func _column(parent: Control) -> VBoxContainer:
	var center := CenterContainer.new()
	_full(center)
	parent.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	return box


func _label(parent: Control, value: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("2b1c12"))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _hud_label(size: int, at: Vector2) -> Label:
	var l := _label(match_ui, "", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.position = at
	return l


func _centered(parent: Control, size: int, anchor_y: float, offset_y: float) -> Label:
	var l := _label(parent, "", size)
	l.anchor_right = 1.0
	l.anchor_top = anchor_y
	l.anchor_bottom = anchor_y
	l.offset_top = offset_y
	return l


func _bar(offset_y: float, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = 1.0
	b.step = 0.01
	b.show_percentage = false
	b.anchor_left = 0.5
	b.anchor_right = 0.5
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = -130
	b.offset_right = 130
	b.offset_top = offset_y
	b.offset_bottom = offset_y + 14
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	b.add_theme_stylebox_override("fill", fill)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match_ui.add_child(b)
	return b


func _button(parent: Control, value: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size = Vector2(150, 46)
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b

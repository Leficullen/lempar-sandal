class_name Hud
extends CanvasLayer
## Menus, help, in-match status, shouts and results. Indonesian UI text.

signal play_pressed(team_size: int)
signal menu_pressed
signal rematch_pressed
signal sound_toggled
signal clicked  # any button, for the tap sound
signal online_pressed
signal lobby_pressed
signal lesson_pressed

const Ui := preload("res://scripts/art/ui_style.gd")
const OnlineScreens := preload("res://scripts/online_screens.gd")
const LessonScreens := preload("res://scripts/lesson_screens.gd")
const NetBadge := preload("res://scripts/net_badge.gd")
const TEAMS := ["MERAH", "BIRU"]
const TEAM_COLORS := [Ui.RED, Ui.BLUE]
const STACK_COLORS := [Color("d94a36"), Color("2a78c8"), Color("3d9a52")]
const FADED := Color("b5a58a")
const HELP := """[b]Tujuan[/b]
Tim penyerang merobohkan tumpukan tiga sandal, lalu menyusunnya lagi.
Tim penjaga mengambil sandal lempar dan mengenai penyerang.

[b]Babak[/b]
Tiap penyerang punya 3 kesempatan melempar dari belakang garis lempar. Setelah
roboh, ada 90 detik untuk menyusun. Kena lemparan = keluar sampai babak
berikutnya. Susunan selesai = 1 poin. Penjaga yang memegang sandal tidak boleh
berjalan.

[b]Kontrol[/b]
WASD / panah: jalan        Mouse: arah
Tahan klik kiri lalu lepas: lempar
Klik kanan / Q: oper ke teman
Penjaga: dekati sandal lempar untuk mengambilnya
Tahan E: susun sandal (penyerang)
Spasi: menghindar          Esc: menu
Roda mouse: perbesar / perkecil          M: suara nyala / mati"""
## Shouts: size, burst colour, text colour, tilt. Kept small, so that they
## never hide the sandal.
const SHOUTS := {
	"brak": [24, Ui.YELLOW, Ui.RED, -0.12],
	"plak": [17, Ui.YELLOW, Ui.RED, 0.1],
	"syuut": [14, Ui.PAPER, Ui.BLUE, 0.08],
	"tangkap": [16, Ui.PAPER, Ui.RED, -0.08],
	"susun": [17, Ui.PAPER, Ui.RED, -0.06],
	"jadi": [21, Ui.GREEN, Ui.PAPER, -0.06],
	"meleset": [16, Ui.PAPER_DARK, Ui.INK, 0.05],
	"awas": [20, Ui.RED, Ui.PAPER, -0.06],
}

var menu: Control
var help_panel: Control
var match_ui: Control
var result: Control
var pause_panel: Control
var status_label: Label
var play_button: Button
var build_bar: ProgressBar
var charge_bar: ProgressBar
var team_size := 3
var online := OnlineScreens.new()
var online_button: Button
var lesson := LessonScreens.new()

var _score: Array[Label] = []
var _timer: Label
var _timer_chip: Panel
var _round: Label
var _hint: PanelContainer
var _hint_text: Label
var _banner: PanelContainer
var _banner_text: Label
var _banner_time := 0.0
var _stack_title: Label
var _stack_icons := []
var _side_title: Label
var _side_icons := []
var _side_count: Label
var _marker: Control
var _dodge_card: Panel
var _dodge_title: Label
var _dodge_bar: ProgressBar
var _dodge_ready := true
var _shouts: Control
var _result_title: Label
var _result_score: Array[Label] = []
var _again_button: Button
var _lobby_button: Button
var _leave_button: Button
var _waiting: Label
var _pause_title: Label
var _pause_leave: Button
var _tags: Control
var _net: NetBadge
var _sound_buttons: Array[Button] = []


func _ready() -> void:
	_build_match()
	_build_menu()
	_build_result()
	add_child(lesson)  # under the pause menu, over everything before it
	_build_pause()
	add_child(online)
	_build_help()
	for button in find_children("*", "Button", true, false):
		button.pressed.connect(func(): clicked.emit())
	show_menu()


func show_menu() -> void:
	_show_only(menu)


## In a room there is no pausing, and leaving means leaving the room.
func set_online(value: bool) -> void:
	_pause_title.text = "Menu" if value else "Jeda"
	_pause_leave.text = "Keluar dari Ruang" if value else "Menu Utama"
	if not value:
		_net.hide()
		set_tags([])


func show_lobby(room: Dictionary, me: int, link: String) -> void:
	_show_only(null)
	online.show_lobby(room, me, link)


## The connection, shown only in a room.
func set_net(ping: int, jitter: int, server_late: int) -> void:
	_net.show()
	_net.update(ping, jitter, server_late, int(Engine.get_frames_per_second()))


## Names over other people's children: [screen position, name] pairs.
func set_tags(tags: Array) -> void:
	while _tags.get_child_count() < tags.size():
		var label := Ui.label(_tags, "", 15, Ui.PAPER, 6)
		label.size = Vector2(160, 22)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in _tags.get_child_count():
		var label: Label = _tags.get_child(i)
		label.visible = i < tags.size()
		if label.visible:
			label.text = tags[i][1]
			label.position = tags[i][0] - Vector2(80, 22)


func show_match() -> void:
	_banner_time = 0.0
	_show_only(match_ui)


## Offline the player may always play again; in a room only the host decides.
func result_buttons(in_room: bool, host: bool) -> void:
	_again_button.visible = not in_room or host
	_lobby_button.visible = in_room and host
	_waiting.visible = in_room and not host
	_leave_button.text = "Keluar dari Ruang" if in_room else "Menu Utama"


func show_result(state: Dictionary) -> void:
	var winner: int = state.winner
	_result_title.text = "SERI!" if winner < 0 else "Tim %s MENANG!" % TEAMS[winner]
	_result_title.add_theme_color_override("font_color", Ui.INK if winner < 0 else TEAM_COLORS[winner])
	for team in 2:
		_result_score[team].text = "%s  %d" % [TEAMS[team], state.score[team]]
	result.show()


func flash(message: String, seconds := 1.8) -> void:
	_banner_text.text = message
	_banner_time = seconds
	_banner.size = Vector2.ZERO  # shrink to the new text


## A problem to tell the player about on the menu.
func set_status(message: String) -> void:
	status_label.text = message
	status_label.visible = message != ""


func show_sound(on: bool) -> void:
	for button in _sound_buttons:
		button.text = "Suara: %s" % ("Nyala" if on else "Mati")


## A comic burst at a point on the screen.
func shout(value: String, kind: String, at: Vector2) -> void:
	var style: Array = SHOUTS[kind]
	var view := get_viewport().get_visible_rect().size
	var margin := Vector2(60, 40)
	var burst := Ui.shout(_shouts, value, at.clamp(margin, view - margin), style[0], style[1], style[2], style[3])
	burst.scale = Vector2.ONE * 0.7
	var tween := burst.create_tween()
	tween.tween_property(burst, "scale", Vector2.ONE * 1.08, 0.08)
	tween.tween_property(burst, "scale", Vector2.ONE, 0.06)
	tween.tween_property(burst, "modulate:a", 0.0, 0.18).set_delay(0.26)
	tween.tween_callback(burst.queue_free)


## Where the arrow over your child points to, in screen coordinates.
func place_marker(at: Vector2) -> void:
	var view := get_viewport().get_visible_rect().size
	_marker.position = at.clamp(Vector2(60, 70), view - Vector2(60, 60))


func update_match(state: Dictionary, you: Dictionary, delta: float) -> void:
	_banner_time -= delta
	_banner.visible = _banner_time > 0.0
	for team in 2:
		_score[team].text = "%s  %d" % [TEAMS[team], state.score[team]] if team == 0 \
			else "%d  %s" % [state.score[team], TEAMS[team]]
	var attacking: bool = state.attackTeam == you.team
	var round_name := "Babak %d/%d" % [state.round + 1, state.rounds]
	if state.round >= state.rounds:
		round_name = "Babak tambahan"
	_round.text = "%s · Tim %s, %s" % [round_name, TEAMS[you.team], "menyerang" if attacking else "menjaga"]
	var seconds := ceili(maxf(state.timer, 0.0))
	_timer.text = "%d" % seconds if seconds < 60 else "%d:%02d" % [seconds / 60, seconds % 60]
	_timer_chip.visible = state.phase in ["throw", "chase"]

	_stack_title.text = "SUSUNAN  %d/3" % state.placed
	for i in 3:
		var built: bool = state.standing or i < state.placed
		_set_icon(_stack_icons[i], Ui.PAPER if built else Ui.PAPER_DARK, STACK_COLORS[i] if built else FADED)

	# Throws left while throwing; attackers still in once the stack is down.
	var throwing: bool = state.phase == "throw"
	_side_title.text = "LEMPARAN" if throwing else "PENYERANG"
	_side_count.visible = not throwing
	for i in 3:
		_side_icons[i].visible = throwing
		var left: bool = i < state.attempts
		_set_icon(_side_icons[i], Ui.YELLOW if left else Ui.PAPER_DARK, Ui.RED if left else FADED)
	var alive := 0
	var total := 0
	for p in state.players:
		if p.team == state.attackTeam:
			total += 1
			if p.alive:
				alive += 1
	_side_count.text = "%d / %d" % [alive, total]

	build_bar.visible = state.phase == "chase" and state.progress > 0.0
	build_bar.value = state.progress
	var holding: bool = state.sandal.holder == you.id
	_update_dodge(state.phase == "chase" and you.alive, holding, float(you.get("dodgeCool", 0.0)))
	var hint := ""
	if state.phase == "throw":
		if holding:
			hint = "Giliranmu! Bidik tumpukan, tahan klik kiri lalu lepas."
		else:
			hint = "Menunggu lemparan..."
	elif state.phase == "chase":
		if not you.alive:
			hint = "Kamu kena! Menonton dulu sampai babak selesai."
		elif attacking:
			hint = "Susun sandal: berdiri di lingkaran, tahan E. Awas lemparan!"
		elif holding:
			hint = "Klik kiri: lempar ke lawan. Klik kanan / Q: oper."
		else:
			hint = "Dekati sandal lempar untuk mengambilnya."
	if _hint_text.text != hint:
		_hint_text.text = hint
		_hint.size = Vector2.ZERO
	_hint.visible = hint != ""


## The lesson has its own instructions, so the match's score, clock and hints
## stay away. `value` false brings them back.
func set_lesson(value: bool) -> void:
	for part in [_score[0].get_parent(), _score[1].get_parent(), _timer_chip, _round.get_parent(),
			_stack_title.get_parent(), _side_title.get_parent(), _hint]:
		part.visible = not value
	_dodge_card.visible = false
	build_bar.visible = false


## The lesson's counterpart of update_match.
func update_lesson(state: Dictionary, you: Dictionary, delta: float) -> void:
	_banner_time -= delta
	_banner.visible = _banner_time > 0.0
	var step: String = state.lesson.step
	lesson.update(state.lesson)
	_stack_title.get_parent().visible = step == "build"
	_stack_title.text = "SUSUNAN  %d/3" % state.placed
	for i in 3:
		var built: bool = state.standing or i < state.placed
		_set_icon(_stack_icons[i], Ui.PAPER if built else Ui.PAPER_DARK, STACK_COLORS[i] if built else FADED)
	build_bar.visible = state.progress > 0.0
	build_bar.value = state.progress
	_update_dodge(step == "dodge" and you.alive, false, float(you.get("dodgeCool", 0.0)))


## Seconds the dodge needs to recharge, from the match config.
var dodge_cooldown := 2.5


func _update_dodge(shown: bool, holding: bool, cool: float) -> void:
	_dodge_card.visible = shown
	if not shown:
		_dodge_ready = true
		return
	var ready := cool <= 0.0 and not holding
	if holding:
		_dodge_title.text = "PEGANG SANDAL"  # the holder cannot move
	elif ready:
		_dodge_title.text = "MENGHINDAR: SIAP"
	else:
		_dodge_title.text = "TUNGGU %.1f dtk" % cool
	_dodge_bar.value = 1.0 - clampf(cool / dodge_cooldown, 0.0, 1.0)
	if ready != _dodge_ready:
		_dodge_ready = ready
		var fill: StyleBoxFlat = _dodge_bar.get_theme_stylebox("fill")
		fill.bg_color = Color("7ed957") if ready else Ui.PAPER_DARK
		if ready:  # a small bounce, noticed from the corner of the eye
			_dodge_card.pivot_offset = _dodge_card.size / 2.0
			var tween := _dodge_card.create_tween()
			tween.tween_property(_dodge_card, "scale", Vector2.ONE * 1.1, 0.08)
			tween.tween_property(_dodge_card, "scale", Vector2.ONE, 0.12)


func _set_icon(icon: Control, fill: Color, strap: Color) -> void:
	if icon.fill != fill or icon.strap != strap:
		icon.fill = fill
		icon.strap = strap
		icon.queue_redraw()


func _show_only(which: Control) -> void:
	for c in [menu, match_ui, result, pause_panel, help_panel]:
		c.visible = c == which
	online.close()
	lesson.close()
	if which != match_ui:
		for burst in _shouts.get_children():
			burst.queue_free()


# --- building the screens ------------------------------------------------------

## Puts a control at a fixed rectangle measured from a point on the screen's edge.
func _pin(node: Control, anchor: Vector2, rect: Rect2) -> void:
	node.anchor_left = anchor.x
	node.anchor_right = anchor.x
	node.anchor_top = anchor.y
	node.anchor_bottom = anchor.y
	node.offset_left = rect.position.x
	node.offset_top = rect.position.y
	node.offset_right = rect.end.x
	node.offset_bottom = rect.end.y
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE


## A card as wide as its text, centred at a height on the screen.
func _strip(anchor_y: float, top: float, size: int) -> Array:
	var card := PanelContainer.new()
	var style := Ui.box(Ui.PAPER, 20, 3, 4)
	style.set_content_margin_all(7)
	style.content_margin_left = 20
	style.content_margin_right = 20
	card.add_theme_stylebox_override("panel", style)
	match_ui.add_child(card)
	_pin(card, Vector2(0.5, anchor_y), Rect2(0, top, 0, 0))
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var text := Ui.label(card, "", size)
	return [card, text]


func _chip(anchor: Vector2, rect: Rect2, fill: Color, color: Color, size: int, radius := 16) -> Array:
	var card := Ui.chip(match_ui, Rect2(Vector2.ZERO, rect.size), "", size, fill, color, radius)
	_pin(card, anchor, rect)
	return [card, card.get_child(0)]


func _side_panel(anchor: Vector2, rect: Rect2) -> Label:
	var card := Ui.panel(match_ui, Rect2(Vector2.ZERO, rect.size))
	_pin(card, anchor, rect)
	var title := Ui.label(card, "", 16)
	title.position = Vector2(0, 6)
	title.size = Vector2(rect.size.x, 22)
	return title


func _bar(top: float, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.01
	bar.show_percentage = false
	var back := Ui.box(Ui.INK, 12, 3, 0)
	back.set_content_margin_all(0)
	bar.add_theme_stylebox_override("background", back)
	var fill := Ui.box(color, 12, 3, 0)
	fill.set_content_margin_all(0)
	bar.add_theme_stylebox_override("fill", fill)
	match_ui.add_child(bar)
	_pin(bar, Vector2(0.5, 1.0), Rect2(-144, top, 288, 22))
	bar.visible = false
	return bar


func _build_match() -> void:
	match_ui = Ui.full(self)
	var top := Vector2(0.5, 0.0)
	_score = [_chip(top, Rect2(-224, 16, 176, 58), Ui.RED, Ui.PAPER, 27)[1],
		_chip(top, Rect2(48, 16, 176, 58), Ui.BLUE, Ui.PAPER, 27)[1]]
	var timer := _chip(top, Rect2(-60, 8, 120, 80), Ui.PAPER, Ui.INK, 36, 40)
	_timer_chip = timer[0]
	_timer = timer[1]
	_round = _chip(top, Rect2(-170, 94, 340, 34), Ui.PAPER, Ui.INK, 16, 17)[1]

	_stack_title = _side_panel(Vector2.ZERO, Rect2(18, 18, 186, 104))
	_side_title = _side_panel(Vector2(1, 0), Rect2(-204, 18, 186, 104))
	for i in 3:
		_stack_icons.append(Ui.sandal_icon(_stack_title.get_parent(), Vector2(45 + i * 48, 66), 58))
		_side_icons.append(Ui.sandal_icon(_side_title.get_parent(), Vector2(45 + i * 48, 66), 58))
	_side_count = Ui.label(_side_title.get_parent(), "", 34)
	_side_count.position = Vector2(0, 38)
	_side_count.size = Vector2(186, 54)

	_dodge_card = Ui.panel(match_ui, Rect2(0, 0, 208, 92))
	_pin(_dodge_card, Vector2(1, 1), Rect2(-226, -110, 208, 92))
	_dodge_title = Ui.label(_dodge_card, "", 16)
	_dodge_title.position = Vector2(0, 8)
	_dodge_title.size = Vector2(208, 22)
	_dodge_bar = ProgressBar.new()
	_dodge_bar.max_value = 1.0
	_dodge_bar.step = 0.01
	_dodge_bar.show_percentage = false
	_dodge_bar.position = Vector2(16, 34)
	_dodge_bar.size = Vector2(176, 16)
	_dodge_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in [["background", Ui.INK], ["fill", Color("7ed957")]]:
		var style := Ui.box(part[1], 8, 2, 0)
		style.set_content_margin_all(0)
		_dodge_bar.add_theme_stylebox_override(part[0], style)
	_dodge_card.add_child(_dodge_bar)
	var keys := Ui.label(_dodge_card, "Spasi + arah", 15)
	keys.position = Vector2(0, 58)
	keys.size = Vector2(208, 22)

	var banner := _strip(0.0, 138, 22)
	_banner = banner[0]
	_banner_text = banner[1]
	var hint := _strip(1.0, -52, 17)
	_hint = hint[0]
	_hint_text = hint[1]
	build_bar = _bar(-112, Color("7ed957"))
	charge_bar = _bar(-84, Ui.YELLOW)

	_marker = Control.new()
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match_ui.add_child(_marker)
	Ui.you_marker(_marker, Vector2.ZERO)
	for part in _marker.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tags = Ui.full(match_ui)
	_shouts = Ui.full(match_ui)
	_net = NetBadge.new()
	match_ui.add_child(_net)
	_pin(_net, Vector2(1, 0), Rect2(-204, 132, 186, 34))  # under the right card
	_net.hide()


func _build_menu() -> void:
	menu = Ui.full(self, 0.45)
	var box := Ui.card(menu, 10)
	var title := Ui.label(box, "LEMPAR\nSANDAL", 76, Ui.YELLOW, 20)
	title.custom_minimum_size = Vector2(440, 180)
	title.add_theme_constant_override("line_spacing", -18)
	Ui.sandal_icon(title, Vector2(34, 82), 110, Ui.YELLOW, Ui.RED, -0.45)
	Ui.sandal_icon(title, Vector2(406, 100), 110, Ui.PAPER_DARK, Ui.BLUE, 0.5)
	Ui.label(box, "Main di lapangan kampung, seperti dulu.", 18)
	var sizes := HBoxContainer.new()
	sizes.alignment = BoxContainer.ALIGNMENT_CENTER
	sizes.add_theme_constant_override("separation", 10)
	box.add_child(sizes)
	var group := ButtonGroup.new()
	for n in [3, 5, 7]:
		var b := Ui.button(sizes, "%d vs %d" % [n, n], Ui.PAPER_DARK, Ui.INK, 22, Vector2(120, 46))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = n == 3
		b.add_theme_stylebox_override("pressed", Ui.box(Ui.YELLOW, 16, 3, 2))
		b.add_theme_stylebox_override("hover_pressed", Ui.box(Ui.YELLOW, 16, 3, 2))
		b.pressed.connect(func(): team_size = n)
	play_button = Ui.button(box, "Main Sendiri", Ui.RED, Ui.PAPER, 30, Vector2(380, 66))
	play_button.pressed.connect(func(): play_pressed.emit(team_size))
	online_button = Ui.button(box, "Main Bareng (Buat / Gabung Ruang)", Ui.BLUE, Ui.PAPER, 19, Vector2(380, 50))
	online_button.pressed.connect(func(): online_pressed.emit())
	var learn := HBoxContainer.new()
	learn.add_theme_constant_override("separation", 10)
	box.add_child(learn)
	Ui.button(learn, "Latihan", Ui.YELLOW, Ui.INK, 21, Vector2(185, 46)).pressed.connect(func(): lesson_pressed.emit())
	Ui.button(learn, "Cara Bermain", Ui.PAPER, Ui.INK, 21, Vector2(185, 46)).pressed.connect(func(): help_panel.show())
	status_label = Ui.label(box, "", 15, Ui.RED)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(440, 0)
	status_label.hide()  # takes no room on the card until there is something to say
	var sound := _sound_button(menu, Vector2(160, 44))
	_pin(sound, Vector2(1, 0), Rect2(-176, 16, 160, 44))
	sound.mouse_filter = Control.MOUSE_FILTER_STOP


func _build_result() -> void:
	result = Ui.full(self, 0.45)
	var box := Ui.card(result, 16)
	_result_title = Ui.label(box, "", 42)
	_result_title.custom_minimum_size = Vector2(440, 0)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for team in 2:
		var card := Ui.chip(row, Rect2(0, 0, 190, 66), "", 28, TEAM_COLORS[team], Ui.PAPER)
		card.custom_minimum_size = Vector2(190, 66)
		_result_score.append(card.get_child(0))
	_again_button = Ui.button(box, "Main Lagi", Ui.RED, Ui.PAPER, 28, Vector2(380, 62))
	_again_button.pressed.connect(func(): rematch_pressed.emit())
	_lobby_button = Ui.button(box, "Kembali ke Lobi", Ui.BLUE, Ui.PAPER, 21, Vector2(380, 46))
	_lobby_button.pressed.connect(func(): lobby_pressed.emit())
	_waiting = Ui.label(box, "Menunggu tuan rumah...", 18)
	_leave_button = Ui.button(box, "Menu Utama", Ui.PAPER, Ui.INK, 21, Vector2(380, 46))
	_leave_button.pressed.connect(func(): menu_pressed.emit())
	result_buttons(false, false)


func _build_pause() -> void:
	pause_panel = Ui.full(self, 0.5)
	var box := Ui.card(pause_panel)
	_pause_title = Ui.label(box, "Jeda", 40)
	Ui.button(box, "Lanjut", Ui.RED, Ui.PAPER, 26, Vector2(320, 58)).pressed.connect(func(): pause_panel.hide())
	Ui.button(box, "Cara Bermain", Ui.PAPER, Ui.INK, 21, Vector2(320, 46)).pressed.connect(func(): help_panel.show())
	_sound_button(box, Vector2(320, 46))
	_pause_leave = Ui.button(box, "Menu Utama", Ui.PAPER, Ui.INK, 21, Vector2(320, 46))
	_pause_leave.pressed.connect(func(): menu_pressed.emit())


func _sound_button(parent: Node, min_size: Vector2) -> Button:
	var button := Ui.button(parent, "Suara: Nyala", Ui.PAPER, Ui.INK, 19, min_size)
	button.pressed.connect(func(): sound_toggled.emit())
	_sound_buttons.append(button)
	return button


func _build_help() -> void:
	help_panel = Ui.full(self, 0.6)
	var box := Ui.card(help_panel)
	Ui.label(box, "Cara Bermain", 32)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.text = HELP
	text.fit_content = true
	text.custom_minimum_size = Vector2(700, 0)
	text.add_theme_color_override("default_color", Ui.INK)
	text.add_theme_font_size_override("normal_font_size", 16)
	text.add_theme_font_size_override("bold_font_size", 17)
	box.add_child(text)
	Ui.button(box, "Tutup", Ui.RED, Ui.PAPER, 22, Vector2(220, 46)).pressed.connect(func(): help_panel.hide())
	box.get_child(box.get_child_count() - 1).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

class_name Hud
extends CanvasLayer
## Menus, help, in-match status, shouts and results. Indonesian UI text.

signal play_pressed
signal choices_changed  # of the size, map or level to play next
signal drill_pressed(kind: String, pace: int)
signal look_changed(look: Array)
signal name_written(nickname: String)
signal child_toggled(shown: bool)  # the board to dress your own child
signal queue_pressed
signal layout_saved(layout: Dictionary)
signal menu_pressed
signal rematch_pressed
signal sound_toggled
signal level_pressed(which: String)  # "music" or "effects"
signal graphics_picked(choice: String)
signal clicked  # any button, for the tap sound
signal online_pressed
signal lobby_pressed
signal lesson_pressed
signal film_pressed

const Ui := preload("res://scripts/art/ui_style.gd")
const OnlineScreens := preload("res://scripts/online_screens.gd")
const LessonScreens := preload("res://scripts/lesson_screens.gd")
const NetBadge := preload("res://scripts/net_badge.gd")
const MenuScreen := preload("res://scripts/menu_screen.gd")
const PauseScreen := preload("res://scripts/pause_screen.gd")
const HelpScreen := preload("res://scripts/help_screen.gd")
const GraphicsScreen := preload("res://scripts/graphics_screen.gd")
const ResultScreen := preload("res://scripts/result_screen.gd")
const IntroScreen := preload("res://scripts/intro_screen.gd")
const BuildMeter := preload("res://scripts/build_meter.gd")
const BuildPrompt := preload("res://scripts/build_prompt.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")
const Signs := preload("res://scripts/art/signs.gd")
const FacePop := preload("res://scripts/art/face_pop.gd")
const SoloScreen := preload("res://scripts/solo_screen.gd")
const LearnScreen := preload("res://scripts/learn_screen.gd")
const ChildScreen := preload("res://scripts/child_screen.gd")
const SettingsScreen := preload("res://scripts/settings_screen.gd")
const LayoutScreen := preload("res://scripts/layout_screen.gd")
const QueueScreen := preload("res://scripts/queue_screen.gd")
const QuickChat := preload("res://scripts/quick_chat.gd")
const DrillPanel := preload("res://scripts/drill_panel.gd")
const ScreenFx := preload("res://scripts/art/screen_fx.gd")
const TEAMS := ["MERAH", "BIRU"]
const TEAM_COLORS := [Ui.RED, Ui.BLUE]
const STACK_COLORS := [Color("d94a36"), Color("2a78c8"), Color("3d9a52")]
const FADED := Color("b5a58a")
const TAG_COLORS := [Color("ffc2b5"), Color("bfe0ff")]  # names over children, by team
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
	"ombak": [22, Ui.BLUE, Ui.PAPER, -0.06],
	"tamat": [34, Ui.RED, Ui.YELLOW, -0.05],
}

var menu: MenuScreen
var help_panel: HelpScreen
var graphics_panel: GraphicsScreen
var match_ui: Control
var result: ResultScreen
var pause_panel: PauseScreen
var solo := SoloScreen.new()
var learn := LearnScreen.new()
var child := ChildScreen.new()
var settings := SettingsScreen.new()
var layout := LayoutScreen.new()
var queue := QueueScreen.new()
var chat := QuickChat.new()
var drill := DrillPanel.new()
var charge_bar: ProgressBar
var face_pop := FacePop.new()
var intro := IntroScreen.new()
var controls := TouchControls.new()  # thumbs, on a touch screen
var screen_fx := ScreenFx.new()  # red when you are knocked out, and other washes
var touch := false
var build_reach := 1.4  # from the match config
var team_size := 3
var map := "kampung"  # where to play next: see MapPicker.MAPS
var level := "biasa"  # how good the bots across are: see SoloScreen.LEVELS
var online := OnlineScreens.new()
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
var _current: Control  # the screen _show_only last chose
var _marker: Control
var _dodge_card: Panel
var _dodge_title: Label
var _dodge_bar: ProgressBar
var _dodge_keys: Label
var _dodge_ready := true
var _shouts: Control
var _tags: Control
var _net: NetBadge
var _meter := BuildMeter.new()
var _prompt := BuildPrompt.new()
var _meter_time := 0.0  # keeps the meter up a moment after a sandal is placed
var _placed := 0
var _pause_button: Button
var _pause_icon: PauseIcon
var _rotate: Control


func _ready() -> void:
	_build_match()
	_build_menu()
	_build_result()
	add_child(screen_fx)
	add_child(lesson)  # under the pause menu, over everything before it
	add_child(intro)
	_build_pause()
	add_child(online)
	online.entry_toggled.connect(_update_menu)
	_build_boards()
	_build_help()
	_build_settings()
	_build_graphics()
	_build_queue()
	_build_rotate()
	for button in find_children("*", "Button", true, false):
		button.pressed.connect(func(): clicked.emit())
	show_menu()


func show_menu() -> void:
	_show_only(menu)


## In a room there is no pausing, and leaving means leaving the room.
func set_online(value: bool) -> void:
	pause_panel.set_online(value)
	_pause_icon.online = value
	_pause_icon.queue_redraw()
	if not value:
		_net.hide()
		set_tags([])
	chat.clear()
	chat.visible = value


func show_lobby(room: Dictionary, me: int, link: String) -> void:
	_show_only(null)
	online.show_lobby(room, me, link)


## The connection, shown only in a room.
func set_net(ping: int, jitter: int, server_late: int) -> void:
	_net.show()
	_net.update(ping, jitter, server_late, int(Engine.get_frames_per_second()))


## Names over other people's children: [screen position, name, team] each.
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
			label.add_theme_color_override("font_color", TAG_COLORS[tags[i][2]])
			label.position = tags[i][0] - Vector2(80, 22)


## A touch screen: thumb controls, bigger words and no key names.
func set_touch(value: bool) -> void:
	touch = value
	_prompt.touch = value
	lesson.touch = value
	help_panel.touch = value
	online.touch = value
	chat.touch = value
	drill.touch = value
	settings.touch = value
	for box in [child.nickname, queue.nickname]:
		box.touch = value
	_hint_text.add_theme_font_size_override("font_size", 23 if value else 17)
	_hint.size = Vector2.ZERO
	if not value:
		controls.enabled = false
	_place_rotate()


## Out of the way while the opening scene plays.
func set_playing_view(shown: bool) -> void:
	match_ui.visible = shown and _current == match_ui


func show_match() -> void:
	_banner_time = 0.0
	_meter_time = 0.0
	_placed = 0
	_show_only(match_ui)


## `people` is as in ResultScreen.announce.
func show_result(state: Dictionary, people: Array) -> void:
	match_ui.hide()  # the board takes the whole screen
	screen_fx.clear()
	intro.stop()
	result.announce(int(state.winner), state.score, people)
	_update_menu()


func flash(message: String, seconds := 1.8) -> void:
	_banner_text.text = message
	_banner_time = seconds
	_banner.size = Vector2.ZERO  # shrink to the new text


func set_choices(size: int, where: String, rivals: String) -> void:
	team_size = size
	map = where
	level = rivals
	menu.show_map(where)
	solo.show_choices(size, where, rivals)


## The graphics choice, in the settings and on its own board.
func show_graphics(choice: String) -> void:
	settings.show_graphics(choice)
	graphics_panel.show_choice(choice)


## A problem to tell the player about on the menu.
func set_status(message: String) -> void:
	menu.set_status(message)


func show_sound(on: bool, music: String, effects: String) -> void:
	menu.show_sound(on)
	settings.show_levels(music if on else "MATI", effects if on else "MATI")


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
	_prompt.position = at.clamp(Vector2(140, 130), view - Vector2(140, 60))
	_marker.visible = not _prompt.visible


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

	_update_build(state, you, delta)
	var holding: bool = state.sandal.holder == you.id
	var gripping: bool = you.get("holds", -1) >= 0
	var caught: bool = you.get("heldBy", -1) >= 0
	_update_dodge(state.phase == "chase" and you.alive, holding, float(you.get("dodgeCool", 0.0)))
	_say_keys(state.phase == "chase" and not attacking and not holding and you.alive, caught, gripping,
		float(you.get("grabCool", 0.0)))
	if caught:
		_dodge_title.text = "KAMU DIPEGANG!"
	elif gripping:
		_dodge_title.text = "MEMEGANG!"
	var hint := ""
	if state.phase == "throw":
		if holding:
			hint = "Giliranmu! Geser tombol LEMPAR ke arah tumpukan." if touch \
				else "Giliranmu! Bidik tumpukan, tahan klik kiri lalu lepas."
		else:
			hint = "Menunggu lemparan..."
	elif state.phase == "chase":
		if not you.alive:
			hint = "Kamu kena! Menonton dulu sampai babak selesai."
		elif caught:
			hint = "Dipegang! Tekan %s buat lepas." % ("LEPAS" if touch else "SPASI")
		elif gripping:
			hint = "Tahan dia! Biar temanmu yang melempar."
		elif attacking:
			hint = "Susun sandal: berdiri di lingkaran, tahan %s. Awas lemparan!" % ("SUSUN" if touch else "E")
		elif holding:
			hint = "Sentuh teman untuk oper, atau lawan yang diam untuk melempar." if touch \
				else "Klik teman: oper. Klik lawan yang diam: lempar. Lawan lari? Tahan, bidik."
		else:
			hint = "Ambil sandal lempar, atau dekati lawan lalu tekan %s." % ("PEGANG" if touch else "E")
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
	drill.hide()
	_banner.offset_top = 138
	_dodge_card.visible = false
	_meter.hide()
	_prompt.hide()


## The lesson's counterpart of update_match.
func update_lesson(state: Dictionary, you: Dictionary, delta: float) -> void:
	_banner_time -= delta
	_banner.visible = _banner_time > 0.0
	var step: String = state.lesson.step
	lesson.update(state.lesson)
	if state.lesson.has("drill"):
		drill.update(step, state.lesson.drill)
		_banner.offset_top = 172  # under the drill's own card
	_stack_title.get_parent().visible = step == "build"
	_stack_title.text = "SUSUNAN  %d/3" % state.placed
	for i in 3:
		var built: bool = state.standing or i < state.placed
		_set_icon(_stack_icons[i], Ui.PAPER if built else Ui.PAPER_DARK, STACK_COLORS[i] if built else FADED)
	_update_build(state, you, delta)
	_update_dodge(step in ["dodge", "drillDodge"] and you.alive, false, float(you.get("dodgeCool", 0.0)))


## Whether `you` could be putting a sandal back right now, standing still.
func can_build(state: Dictionary, you: Dictionary) -> bool:
	return state.phase == "chase" and you.alive and you.team == state.attackTeam and not state.standing \
		and state.placed < 3 and Vector2(you.x, you.z).length() <= build_reach


## The meter shows whenever rebuilding is on someone's mind, and the prompt
## when it is yours to do.
func _update_build(state: Dictionary, you: Dictionary, delta: float) -> void:
	var near := can_build(state, you)
	var placed := int(state.placed)
	if placed > _placed:
		_meter_time = 2.0
	_placed = placed
	_meter_time = maxf(_meter_time - delta, 0.0)
	var working: bool = state.phase == "chase" and state.progress > 0.0
	_meter.visible = working or near or (_meter_time > 0.0 and state.phase in ["chase", "roundEnd"])
	_meter.update(placed, state.progress if working else 0.0)
	_prompt.visible = near
	if near:
		var other: bool = state.players.any(func(p: Dictionary) -> bool:
			return p.id != you.id and p.get("building", false))
		_prompt.update(0.0 if other else state.progress, placed, other, delta)


## Seconds the dodge needs to recharge, from the match config.
var dodge_cooldown := 2.5


func _update_dodge(shown: bool, holding: bool, cool: float) -> void:
	_dodge_card.visible = shown and not touch  # the HINDAR button shows it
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
	var fill: StyleBoxFlat = _dodge_bar.get_theme_stylebox("fill")
	fill.bg_color = Color("7ed957") if ready else Ui.PAPER_DARK
	if ready != _dodge_ready:
		_dodge_ready = ready
		if ready:  # a small bounce, noticed from the corner of the eye
			_dodge_card.pivot_offset = _dodge_card.size / 2.0
			var tween := _dodge_card.create_tween()
			tween.tween_property(_dodge_card, "scale", Vector2.ONE * 1.1, 0.08)
			tween.tween_property(_dodge_card, "scale", Vector2.ONE, 0.12)


## The line under the dodge meter: its key, and the grab's while defending.
func _say_keys(may_grab: bool, caught: bool, gripping: bool, grab_cool: float) -> void:
	var keys := "Spasi + arah"
	if caught or gripping:
		keys = "Spasi: lepas"
	elif may_grab:
		keys = "E: pegang" if grab_cool <= 0.0 else "E: tunggu %d dtk" % ceili(grab_cool)
	if _dodge_keys.text != keys:
		_dodge_keys.text = keys


func _set_icon(icon: Control, fill: Color, strap: Color) -> void:
	if icon.fill != fill or icon.strap != strap:
		icon.fill = fill
		icon.strap = strap
		icon.queue_redraw()


func _show_only(which: Control) -> void:
	_current = which
	for c in [menu, match_ui, result, pause_panel, help_panel, graphics_panel, solo, learn, child, settings, layout]:
		c.visible = c == which
	queue.minimize()
	online.close()
	lesson.close()
	intro.stop()
	if which != match_ui:
		screen_fx.clear()
		for burst in _shouts.get_children():
			burst.queue_free()
	_update_menu()


## The menu's signs stay out of the way of a board opened over them.
func _update_menu() -> void:
	# In the order they lie on each other; only the topmost is seen.
	var boards := [pause_panel, solo, learn, settings, help_panel, graphics_panel, layout]
	var top: Control = null
	for board in boards:
		if board.visible:
			top = board
	for board in [pause_panel, learn, settings]:
		board.page.visible = board == top
		board.self_modulate.a = 1.0 if board == top else 0.0
	var alone: bool = top == null and not child.visible and not online.entry_open() and not queue.board_open()
	menu.visible = _current == menu and alone
	queue.place(alone and not result.visible, _current == menu)


## Closes the topmost board over a match, or opens the pause board: Esc.
func back() -> void:
	for board in [layout, graphics_panel, help_panel, settings]:
		if board.visible:
			board.hide()
			return
	pause_panel.visible = not pause_panel.visible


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
	_dodge_keys = Ui.label(_dodge_card, "Spasi + arah", 15)
	_dodge_keys.position = Vector2(0, 58)
	_dodge_keys.size = Vector2(208, 22)

	var banner := _strip(0.0, 138, 22)
	_banner = banner[0]
	_banner_text = banner[1]
	var hint := _strip(1.0, -52, 17)
	_hint = hint[0]
	_hint_text = hint[1]
	charge_bar = _bar(-84, Ui.YELLOW)
	match_ui.add_child(_meter)
	_pin(_meter, Vector2(0.5, 1.0), Rect2(-235, -182, 470, 88))

	_marker = Control.new()
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match_ui.add_child(_marker)
	Ui.you_marker(_marker, Vector2.ZERO)
	for part in _marker.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match_ui.add_child(_prompt)
	match_ui.add_child(drill)
	_tags = Ui.full(match_ui)
	_shouts = Ui.full(match_ui)
	_net = NetBadge.new()
	match_ui.add_child(_net)
	_pin(_net, Vector2(1, 0), Rect2(-204, 132, 186, 34))  # under the right card
	_net.hide()
	match_ui.add_child(face_pop)
	match_ui.add_child(controls)
	_build_pause_button()
	_paint_boards()
	match_ui.add_child(chat)
	controls.keep_off = [chat.button, chat.tray, _pause_button]


## The match display is small boards of the same kind as the menu's.
func _paint_boards() -> void:
	for pair in [[_score[0], "score_red"], [_score[1], "score_blue"], [_timer, "clock"], [_round, "strip"],
			[_stack_title, "panel"], [_side_title, "panel"], [_dodge_title, "panel"], [_banner_text, "strip"],
			[_hint_text, "strip"]]:
		var card: Control = pair[0].get_parent()
		var kind: String = pair[1]
		var plain: StyleBox = card.get_theme_stylebox("panel")
		var bare := StyleBoxEmpty.new()
		if card is PanelContainer:  # it keeps the room its words need
			for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				bare.set_content_margin(side, plain.get_content_margin(side))
		card.add_theme_stylebox_override("panel", bare)
		var skin := Signs.scenery(kind)
		skin.show_behind_parent = true
		if card is PanelContainer:  # which fits it inside the margins
			skin.bleed = Vector2(bare.get_content_margin(SIDE_LEFT), bare.get_content_margin(SIDE_TOP))
		card.add_child(skin)
		skin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if kind in ["panel", "strip"]:
			for label in card.find_children("*", "Label", true, false):
				label.add_theme_color_override("font_color", Signs.CREAM)
				label.add_theme_color_override("font_outline_color", Ui.INK)
				label.add_theme_constant_override("outline_size", 6)


## Esc does the same, but nobody would guess it.
func _build_pause_button() -> void:
	_pause_button = Signs.Press.new(Rect2(0, 0, 66, 66))
	match_ui.add_child(_pause_button)
	_pin(_pause_button, Vector2(1, 0), Rect2(-284, 22, 66, 66))
	_pause_button.mouse_filter = Control.MOUSE_FILTER_STOP
	Signs.lid(_pause_button, 31.0).size = Vector2(66, 66)
	_pause_icon = PauseIcon.new()
	_pause_icon.size = Vector2(66, 66)
	_pause_button.add_child(_pause_icon)
	_pause_button.pressed.connect(func(): pause_panel.show())


## A touch screen held upright is too narrow for the field.
func _build_rotate() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_rotate = Ui.full(layer, 0.96)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 40)
	_rotate.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Ui.label(column, "Putar HP-mu", 110, Ui.PAPER)
	Ui.label(column, "Lempar Sandal dimainkan mendatar.", 52, Ui.PAPER)
	get_viewport().size_changed.connect(_place_rotate)
	_place_rotate()


func _place_rotate() -> void:
	var view := get_viewport().get_visible_rect().size
	_rotate.visible = touch and view.y > view.x


func _build_menu() -> void:
	menu = MenuScreen.new()
	add_child(menu)
	menu.solo_pressed.connect(func(): solo.show())
	menu.queue_pressed.connect(func(): queue.open())
	menu.online_pressed.connect(func(): online_pressed.emit())
	menu.learn_pressed.connect(func(): learn.show())
	menu.child_pressed.connect(func(): child.show())
	menu.settings_pressed.connect(func(): settings.show())
	menu.film_pressed.connect(func(): film_pressed.emit())
	menu.sound_pressed.connect(func(): sound_toggled.emit())


func _build_result() -> void:
	result = ResultScreen.new()
	add_child(result)
	result.rematch_pressed.connect(func(): rematch_pressed.emit())
	result.lobby_pressed.connect(func(): lobby_pressed.emit())
	result.leave_pressed.connect(func(): menu_pressed.emit())


func _build_pause() -> void:
	pause_panel = PauseScreen.new()
	add_child(pause_panel)
	pause_panel.help_pressed.connect(func(): help_panel.show())
	pause_panel.settings_pressed.connect(func(): settings.show())
	pause_panel.leave_pressed.connect(func(): menu_pressed.emit())
	pause_panel.visibility_changed.connect(_update_menu)


## The boards that open over the menu.
func _build_boards() -> void:
	for board in [solo, learn, child]:
		add_child(board)
		board.hide()
		board.visibility_changed.connect(_update_menu)
	solo.play_pressed.connect(func(): play_pressed.emit())
	solo.size_picked.connect(func(n: int): _choose(n, map, level))
	solo.map_picked.connect(func(where: String): _choose(team_size, where, level))
	solo.level_picked.connect(func(rivals: String): _choose(team_size, map, rivals))
	set_choices(team_size, map, level)
	learn.lesson_pressed.connect(func(): lesson_pressed.emit())
	learn.drill_pressed.connect(func(kind: String): drill_pressed.emit(kind, 0))
	learn.help_pressed.connect(func(): help_panel.show())
	drill.chosen.connect(func(kind: String, pace: int): drill_pressed.emit(kind, pace))
	child.changed.connect(func(look: Array): look_changed.emit(look))
	child.name_written.connect(func(nickname: String): name_written.emit(nickname))
	child.visibility_changed.connect(func(): child_toggled.emit(child.visible))


func _choose(size: int, where: String, rivals: String) -> void:
	set_choices(size, where, rivals)
	choices_changed.emit()


func _build_settings() -> void:
	add_child(settings)
	settings.hide()
	settings.visibility_changed.connect(_update_menu)
	settings.music_pressed.connect(func(): level_pressed.emit("music"))
	settings.effects_pressed.connect(func(): level_pressed.emit("effects"))
	settings.graphics_pressed.connect(func(): graphics_panel.show())
	settings.layout_pressed.connect(func(): layout.open(controls.layout.duplicate(true)))
	add_child(layout)
	layout.visibility_changed.connect(_update_menu)
	layout.saved.connect(func(places: Dictionary):
		controls.set_layout(places)
		layout_saved.emit(places))


func _build_queue() -> void:
	add_child(queue)
	queue.toggled.connect(_update_menu)
	queue.search_pressed.connect(func(): queue_pressed.emit())
	queue.play_pressed.connect(func():
		queue.minimize()
		if _current == menu:
			solo.show())


func _build_help() -> void:
	help_panel = HelpScreen.new()
	add_child(help_panel)
	help_panel.hide()
	help_panel.visibility_changed.connect(_update_menu)


func _build_graphics() -> void:
	graphics_panel = GraphicsScreen.new()
	add_child(graphics_panel)
	graphics_panel.hide()
	graphics_panel.picked.connect(func(choice: String): graphics_picked.emit(choice))
	graphics_panel.visibility_changed.connect(_update_menu)


## Two bars in a match of your own; three lines in a room, which cannot pause.
class PauseIcon extends Control:
	var online := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		if online:
			for y in [-10.0, 0.0, 10.0]:
				draw_line(c + Vector2(-13, y), c + Vector2(13, y), Ui.INK, 5.0, true)
		else:
			for x in [-8.0, 8.0]:
				draw_line(c + Vector2(x, -13), c + Vector2(x, 13), Ui.INK, 8.0, true)

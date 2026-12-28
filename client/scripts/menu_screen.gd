extends Control
## The main menu: a village signpost down the left of the screen, with the
## children playing beside it (menu_stage.gd). What there is to choose for each
## way to play is on that way's own board.

signal solo_pressed
signal queue_pressed
signal online_pressed
signal learn_pressed
signal child_pressed
signal settings_pressed
signal sound_pressed

const Ui := preload("res://scripts/art/ui_style.gd")
const Signs := preload("res://scripts/art/signs.gd")
const MOTTOS := {"kampung": "main di lapangan kampung, seperti dulu.",
	"sekolah": "main di halaman sekolah, seperti dulu.", "stulo": "main di Stulo Pacil, sehabis kelas.",
	"nelayan": "main di pantai, sampai perahu pulang."}
const DESIGN_HEIGHT := 720.0

var solo_button: Signs.Press
var queue_button: Signs.Press
var online_button: Signs.Press
var status: Label

var _post := Control.new()  # everything on the signpost, centred by height
var _title := Control.new()
var _hanging: Array[Control] = []  # what drops into place when the menu opens
var _speaker := Signs.Speaker.new()
var _others: Label  # how many are looking for opponents
var _time := 0.0
var _motto: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_shade()
	add_child(_post)
	# The post the signs are nailed to, long enough for a tall window.
	Signs.plank(_post, Rect2(268, 150, 34, 1400), Color("7c5230"), 0.0, 0.0, 3, false)
	_build_title()
	_build_signs()
	_build_status()
	_build_sound()
	_build_settings()
	resized.connect(_place)
	visibility_changed.connect(func():
		if visible:
			_drop_in())
	_place()
	_drop_in()


## Darkens the left, under the signs, and leaves the children in the light.
func _build_shade() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.16, 0.08, 0.03, 0.55))
	gradient.set_color(1, Color(0.16, 0.08, 0.03, 0.0))
	gradient.set_offset(0, 0.12)
	gradient.set_offset(1, 0.56)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 4
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_title() -> void:
	_title.position = Vector2(286, -40)  # hangs from above the screen
	_post.add_child(_title)
	_hanging.append(_title)
	var ropes := Control.new()
	ropes.position = -_title.position
	_title.add_child(ropes)
	var board := Control.new()  # everything else on it is painted once
	for x in [96.0, 474.0]:
		for rope in [[Ui.INK, 13.0], [Color("e8c992"), 7.0]]:
			var line := Line2D.new()
			line.points = PackedVector2Array([Vector2(x + 8, -400), Vector2(x, 44)])
			line.default_color = rope[0]
			line.width = rope[1]
			line.antialiased = true
			ropes.add_child(line)
	Signs.plank(board, Rect2(58, 34, 452, 112), Color("8a5a33"), -0.018, 0.0, 11)
	Signs.plank(board, Rect2(46, 142, 478, 112), Color("96633a"), 0.012, 0.0, 12)
	Signs.letters(board, "LEMPAR", Vector2(286, 90), 64)
	Signs.letters(board, "SANDAL", Vector2(286, 199), 70, Ui.YELLOW)
	Ui.sandal_icon(board, Vector2(46, 130), 118, Ui.YELLOW, Ui.RED, -0.55)
	Ui.sandal_icon(board, Vector2(532, 152), 118, Signs.CREAM, Ui.BLUE, 0.6)
	# The motto, chalked on a slate.
	Signs.plank(board, Rect2(96, 262, 380, 38), Color("2f4439"), -0.012, 0.0, 5, false)
	Signs.bake(ropes, board, Rect2(-20, 0, 640, 320))
	# Written over the painted board, as it changes with the place to play.
	_motto = Ui.label(ropes, "", 17, Color("eef3e6"))
	_motto.position = Vector2(96, 264)
	_motto.size = Vector2(380, 34)
	_motto.pivot_offset = _motto.size / 2.0
	_motto.rotation = -0.012


func _build_signs() -> void:
	solo_button = Signs.sign_button(_post, Rect2(66, 318, 420, 82), "MAIN SENDIRI", 34, Signs.RED, -0.018, 40.0, 21)
	solo_button.pressed.connect(func(): solo_pressed.emit())
	queue_button = Signs.sign_button(_post, Rect2(88, 412, 396, 78), "CARI LAWAN", 32, Signs.BLUE, 0.014, 38.0, 22)
	queue_button.pressed.connect(func(): queue_pressed.emit())
	online_button = Signs.sign_button(_post, Rect2(66, 502, 402, 74), "MAIN BARENG", 29, Signs.GREEN, -0.012, 36.0, 26)
	online_button.pressed.connect(func(): online_pressed.emit())
	var learn := Signs.sign_button(_post, Rect2(62, 590, 214, 64), "LATIHAN", 22, Signs.GOLD, 0.02, 0.0, 23)
	learn.pressed.connect(func(): learn_pressed.emit())
	var child := Signs.sign_button(_post, Rect2(292, 586, 214, 64), "ANAKKU", 23, Signs.TAN, -0.022, 0.0, 24)
	child.pressed.connect(func(): child_pressed.emit())
	_hanging.append_array([solo_button, queue_button, online_button, learn, child])
	# Tacked to the sign's end, only when somebody is there.
	var note := Signs.card(_post, Rect2(500, 430, 176, 40), Ui.YELLOW)
	_others = Ui.label(note, "", 15)
	_others.size = Vector2(176, 40)
	note.hide()


## Tells who opens the menu that others are looking for opponents right now.
func show_waiting(people: int) -> void:
	_others.text = "%d orang menunggu!" % people
	_others.get_parent().visible = people > 0


func _build_status() -> void:
	var slate := PanelContainer.new()
	slate.add_theme_stylebox_override("panel", Ui.box(Color("2f4439"), 8, 3, 4))
	slate.position = Vector2(62, 662)
	slate.hide()
	_post.add_child(slate)
	status = Ui.label(slate, "", 15, Color("ffd9c2"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(440, 0)


func set_status(message: String) -> void:
	status.text = message
	status.get_parent().visible = message != ""


func _build_sound() -> void:
	var button := Signs.Press.new(Rect2(Vector2.ZERO, Vector2(64, 64)))
	add_child(button)
	button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	button.offset_left = -80
	button.offset_top = 16
	button.offset_right = -16
	button.offset_bottom = 80
	var lid := Signs.lid(button, 30.0)
	lid.position = (button.size - lid.size) / 2.0
	_speaker.size = button.size
	button.add_child(_speaker)
	button.tooltip_text = "Suara"
	button.pressed.connect(func(): sound_pressed.emit())


## Beside the speaker, with the other things that are about the machine.
func _build_settings() -> void:
	var corner := Control.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	corner.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	corner.offset_left = -318
	corner.offset_top = 20
	corner.offset_right = -96
	corner.offset_bottom = 76
	var settings := Signs.sign_button(corner, Rect2(0, 0, 222, 56), "PENGATURAN", 18, Signs.GOLD, -0.012, 0.0, 25)
	settings.pressed.connect(func(): settings_pressed.emit())
	_hanging.append(settings)


func show_map(map: String) -> void:
	_motto.text = MOTTOS.get(map, MOTTOS.kampung)


func show_sound(on: bool) -> void:
	_speaker.on = on
	_speaker.queue_redraw()


## A taller window leaves the signpost in the middle of its height.
func _place() -> void:
	_post.position = Vector2(0, maxf(0.0, (size.y - DESIGN_HEIGHT) / 2.0))


## The signs fall into place one after another.
func _drop_in() -> void:
	for i in _hanging.size():
		var part := _hanging[i]
		part.scale = Vector2.ONE * 0.6
		part.modulate.a = 0.0
		var tween := part.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(part, "scale", Vector2.ONE, 0.35).set_delay(0.05 * i)
		tween.parallel().tween_property(part, "modulate:a", 1.0, 0.2).set_delay(0.05 * i)


## The hanging board sways a little in the afternoon air.
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_title.rotation = sin(_time * 1.3) * 0.008

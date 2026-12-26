extends Control
## The main menu: a village signpost down the left of the screen, with the
## children playing beside it (menu_stage.gd).

signal play_pressed
signal online_pressed
signal lesson_pressed
signal help_pressed
signal sound_pressed
signal graphics_pressed
signal size_picked(team_size: int)
signal map_picked(map: String)

const Ui := preload("res://scripts/art/ui_style.gd")
const Signs := preload("res://scripts/art/signs.gd")
const MapPicker := preload("res://scripts/art/map_picker.gd")
const MOTTOS := {"kampung": "main di lapangan kampung, seperti dulu.",
	"sekolah": "main di halaman sekolah, seperti dulu.", "stulo": "main di Stulo Pacil, sehabis kelas.",
	"nelayan": "main di pantai, sampai perahu pulang."}
const DESIGN_HEIGHT := 720.0

var play_button: Signs.Press
var online_button: Signs.Press
var status: Label

var _post := Control.new()  # everything on the signpost, centred by height
var _title := Control.new()
var _hanging: Array[Control] = []  # what drops into place when the menu opens
var _speaker := Signs.Speaker.new()
var _graphics: Signs.Sign
var _maps := MapPicker.new(Vector2(136, 58), 17.0)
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
	_build_sizes()
	_build_signs()
	_build_status()
	_build_sound()
	_build_graphics()
	_build_maps()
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


func _build_sizes() -> void:
	var group := ButtonGroup.new()
	for i in 3:
		var n: int = [3, 5, 7][i]
		var tag := Signs.Tag.new(Vector2(170 + 116 * i, 343), 31.0, "%d vs %d" % [n, n], 16)
		tag.button_group = group
		tag.button_pressed = n == 3
		tag.light(n == 3)
		_post.add_child(tag)
		tag.toggled.connect(func(on: bool):
			if on:
				size_picked.emit(n))
		_hanging.append(tag)


func _build_signs() -> void:
	play_button = Signs.sign_button(_post, Rect2(70, 388, 412, 82), "MAIN SENDIRI", 34, Signs.RED, -0.022, 40.0, 21)
	play_button.pressed.connect(func(): play_pressed.emit())
	online_button = Signs.sign_button(_post, Rect2(92, 484, 388, 76), "MAIN BARENG", 30, Signs.BLUE, 0.018, 36.0, 22)
	online_button.pressed.connect(func(): online_pressed.emit())
	var lesson := Signs.sign_button(_post, Rect2(62, 576, 204, 62), "LATIHAN", 21, Signs.GOLD, 0.02, 0.0, 23)
	lesson.pressed.connect(func(): lesson_pressed.emit())
	var help := Signs.sign_button(_post, Rect2(284, 572, 248, 62), "CARA BERMAIN", 17, Signs.TAN, -0.025, 0.0, 24)
	help.pressed.connect(func(): help_pressed.emit())
	_hanging.append_array([play_button, online_button, lesson, help])


func _build_status() -> void:
	var slate := PanelContainer.new()
	slate.add_theme_stylebox_override("panel", Ui.box(Color("2f4439"), 8, 3, 4))
	slate.position = Vector2(62, 650)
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
func _build_graphics() -> void:
	var corner := Control.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	corner.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	corner.offset_left = -348
	corner.offset_top = 20
	corner.offset_right = -96
	corner.offset_bottom = 76
	_graphics = Signs.sign_button(corner, Rect2(0, 0, 252, 56), "GRAFIS: OTOMATIS", 17, Signs.GOLD, -0.012, 0.0, 25)
	_graphics.pressed.connect(func(): graphics_pressed.emit())
	_hanging.append(_graphics)


## Where to play, on the ground at the bottom right, clear of the children.
func _build_maps() -> void:
	var corner := Control.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	corner.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.offset_left = -_maps.size.x - 28.0
	corner.offset_top = -_maps.size.y - 28.0
	Signs.card(corner, Rect2(_maps.size.x / 2.0 - 90.0, -44.0, 180, 32), Signs.SLATE, "TEMPAT MAIN", 16)
	corner.add_child(_maps)
	_maps.picked.connect(func(map: String): map_picked.emit(map))
	_hanging.append(corner)


func show_map(map: String) -> void:
	_maps.choose(map)
	_motto.text = MOTTOS.get(map, MOTTOS.kampung)


func show_graphics(choice: String) -> void:
	_graphics.write("GRAFIS: " + choice)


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

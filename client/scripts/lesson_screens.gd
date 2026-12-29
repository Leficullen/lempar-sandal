extends Control
## The practice lesson's screens: what to do now, with the keys drawn; the
## offer to a first visitor; and the card at the end. The steps themselves are
## run by the simulation.

signal start_pressed
signal offer_declined
signal skip_pressed
signal play_pressed
signal menu_pressed

const Ui := preload("res://scripts/art/ui_style.gd")

## Per step: title, what to do, and the keys as [picture, caption]. A touch
## version only has to draw other pictures.
const STEPS := {
	"walk": ["Jalan", "Jalan ke lingkaran hijau.",
		[["wasd", "atau tombol panah"]]],
	"throw": ["Lempar", "Robohkan tumpukan sandal. Arahkan mouse, tahan klik kiri sampai bar kira-kira setengah lebih sedikit, lalu lepas.",
		[["mouse_move", "bidik"], ["mouse_left", "tahan, lepas"]]],
	"build": ["Susun lagi", "Berdiri di lingkaran dan tahan E sampai ketiga sandal tersusun.",
		[["wasd", "masuk lingkaran"], ["E", "tahan"]]],
	"dodge": ["Menghindar", "Anak biru akan melemparmu. Saat sandalnya datang, tekan SPASI sambil berjalan.",
		[["wasd", "sambil jalan"], ["SPASI", "tekan"]]],
	"pickup": ["Sekarang kamu PENJAGA", "Dekati sandal lempar. Kamu langsung mengambilnya.",
		[["wasd", "dekati sandal"]]],
	"pass": ["Oper", "Yang memegang sandal tidak bisa jalan. Klik temanmu (atau arahkan mouse, lalu klik kanan / Q).",
		[["mouse_right", "klik kanan"], ["Q", "atau Q"]]],
	"hit": ["Kenai lawan", "Lempar sandal ke anak biru yang berlari. Bidik sedikit di depannya.",
		[["mouse_move", "bidik di depan"], ["mouse_left", "tahan, lepas"]]],
}
## The same steps with thumbs.
const TOUCH_STEPS := {
	"walk": ["Jalan", "Geser jempol kirimu untuk berjalan ke lingkaran hijau.",
		[["stick", "geser"]]],
	"throw": ["Lempar", "Robohkan tumpukan sandal. Geser tombol LEMPAR ke arahnya sampai bar kira-kira setengah lebih sedikit, lalu lepas.",
		[["LEMPAR", "geser, lepas"]]],
	"build": ["Susun lagi", "Berdiri di lingkaran dan tahan tombol SUSUN sampai ketiga sandal tersusun.",
		[["stick", "masuk lingkaran"], ["SUSUN", "tahan"]]],
	"dodge": ["Menghindar", "Anak biru akan melemparmu. Saat sandalnya datang, tekan HINDAR sambil berjalan.",
		[["stick", "sambil jalan"], ["HINDAR", "tekan"]]],
	"pickup": ["Sekarang kamu PENJAGA", "Dekati sandal lempar. Kamu langsung mengambilnya.",
		[["stick", "dekati sandal"]]],
	"pass": ["Oper", "Yang memegang sandal tidak bisa jalan. Sentuh temanmu (atau arahkan jempol kiri, lalu tekan OPER).",
		[["stick", "arahkan"], ["OPER", "tekan"]]],
	"hit": ["Kenai lawan", "Lempar sandal ke anak biru yang berlari. Geser tombol LEMPAR sedikit ke depannya.",
		[["LEMPAR", "geser, lepas"]]],
}
const TOUCH_TIPS := {
	"useDodge": "Hampir! Tekan HINDAR sambil berjalan saat sandal datang.",
	"usePass": "Sandalnya jatuh. Oper dengan tombol OPER.",
	"aimFriend": "Arahkan jempol kirimu ke temanmu dulu.",
}
const TIPS := {
	"missed": "Meleset. Coba lagi, tidak ada batasnya.",
	"tooSoft": "Kurang kencang, sandalnya tidak sampai. Tahan sedikit lebih lama.",
	"tooHard": "Kekencangan, sandalnya melayang. Lepas sedikit lebih cepat.",
	"hit": "Kena! Tidak apa-apa, coba lagi.",
	"useDodge": "Hampir! Tekan SPASI sambil berjalan saat sandal datang.",
	"usePass": "Sandalnya jatuh. Oper dengan klik kanan atau Q.",
	"aimFriend": "Arahkan mouse ke temanmu dulu.",
}

var touch := false:
	set(value):
		touch = value
		_step = ""  # written again with the other controls
var done_shown: bool:
	get:
		return _done.visible

var _card: PanelContainer
var _title: Label
var _text: Label
var _keys: HBoxContainer
var _tip: Label
var _offer: Control
var _done: Control
var _step := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_card()
	_build_offer()
	_build_done()
	close()


func close() -> void:
	_step = ""
	_card.hide()
	_offer.hide()
	_done.hide()


func offer() -> void:
	_offer.show()


## `lesson` is the simulation's: {step, index, total, solved, tip}.
func update(lesson: Dictionary) -> void:
	var step: String = lesson.step
	if step != _step:
		_step = step
		_card.visible = STEPS.has(step)
		_done.visible = step == "done"
		if STEPS.has(step):
			_fill(step)
	if not _card.visible:
		return
	_title.text = "Latihan %d dari %d: %s" % [int(lesson.index) + 1, int(lesson.total), STEPS[step][0]]
	var tip: String = "Bagus!" if lesson.solved else TIPS.get(lesson.tip, "")
	if touch and not lesson.solved:
		tip = TOUCH_TIPS.get(lesson.tip, tip)
	if _tip.text != tip:
		_tip.text = tip
		_tip.add_theme_color_override("font_color", Ui.GREEN if lesson.solved else Ui.RED)
		_tip.visible = tip != ""
		_card.size = Vector2.ZERO  # shrink to what is left


func _fill(step: String) -> void:
	var words: Array = (TOUCH_STEPS if touch else STEPS)[step]
	_text.text = words[1]
	for child in _keys.get_children():
		_keys.remove_child(child)
		child.queue_free()
	for key in words[2]:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 2)
		_keys.add_child(column)
		var art := KeyArt.new()
		art.kind = key[0]
		column.add_child(art)
		Ui.label(column, key[1], 14)
	_card.size = Vector2.ZERO


func _build_card() -> void:
	_card = PanelContainer.new()
	var style := Ui.box(Ui.PAPER, 22, 4, 6)
	style.set_content_margin_all(10)
	style.content_margin_left = 22
	style.content_margin_right = 22
	_card.add_theme_stylebox_override("panel", style)
	add_child(_card)
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.offset_top = 12
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_card.add_child(column)

	var head := HBoxContainer.new()
	column.add_child(head)
	_title = Ui.label(head, "", 22, Ui.RED)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var skip := Ui.button(head, "Lewati", Ui.PAPER_DARK, Ui.INK, 18, Vector2(120, 44))
	skip.pressed.connect(func(): skip_pressed.emit())
	# The keys beside the words, so that the card stays low over the field.
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	column.add_child(body)
	_keys = HBoxContainer.new()
	_keys.add_theme_constant_override("separation", 14)
	body.add_child(_keys)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(words)
	_text = Ui.label(words, "", 18)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(470, 0)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tip = Ui.label(words, "", 17, Ui.RED)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tip.hide()


func _build_offer() -> void:
	_offer = Ui.full(self, 0.55)
	var box := Ui.card(_offer, 14)
	Ui.label(box, "Baru pertama kali main?", 34)
	Ui.label(box, "Coba latihan dulu. Sekitar 2 menit, sambil langsung dimainkan.", 18)
	Ui.button(box, "Mulai Latihan", Ui.RED, Ui.PAPER, 28, Vector2(380, 62)).pressed.connect(func():
		start_pressed.emit())
	Ui.button(box, "Nanti Saja", Ui.PAPER, Ui.INK, 21, Vector2(380, 46)).pressed.connect(func():
		_offer.hide()
		offer_declined.emit())


func _build_done() -> void:
	_done = Ui.full(self, 0.45)
	var box := Ui.card(_done, 14)
	Ui.label(box, "Latihan selesai!", 40, Ui.GREEN)
	Ui.label(box, "Kamu sudah bisa melempar, menyusun, menghindar,\nmengoper, dan mengenai lawan.", 18)
	Ui.button(box, "Main Sekarang", Ui.RED, Ui.PAPER, 28, Vector2(380, 62)).pressed.connect(func():
		play_pressed.emit())
	Ui.button(box, "Ulangi Latihan", Ui.BLUE, Ui.PAPER, 21, Vector2(380, 46)).pressed.connect(func():
		start_pressed.emit())
	Ui.button(box, "Menu Utama", Ui.PAPER, Ui.INK, 21, Vector2(380, 46)).pressed.connect(func():
		menu_pressed.emit())


## One key, the walking keys, or a mouse with what to do on it lit.
class KeyArt extends Control:
	var kind := ""
	var _font := Ui.font()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var wide := {"wasd": 100.0, "SPASI": 130.0}
		custom_minimum_size = Vector2(wide.get(kind, 62.0), 56)

	func _draw() -> void:
		var middle := size / 2.0
		match kind:
			"wasd":
				_key(Rect2(middle.x - 15, 1, 30, 26), "W")
				for i in 3:
					_key(Rect2(middle.x - 49 + i * 34, 29, 30, 26), "ASD"[i])
			"SPASI":
				_key(Rect2(middle.x - 62, 12, 124, 32), kind)
			"E", "Q":
				_key(Rect2(middle.x - 21, 7, 42, 42), kind)
			"stick":
				draw_circle(middle, 27, Ui.PAPER_DARK, true, -1.0, true)
				draw_circle(middle, 27, Ui.INK, false, 3.0, true)
				draw_circle(middle + Vector2(8, -6), 13, Ui.YELLOW, true, -1.0, true)
				draw_circle(middle + Vector2(8, -6), 13, Ui.INK, false, 3.0, true)
			"LEMPAR", "HINDAR", "SUSUN", "OPER":
				var fill: Color = {"LEMPAR": Color("d99a2b"), "HINDAR": Color("2f66b5"),
					"SUSUN": Color("c4412f"), "OPER": Color("3d9a52")}[kind]
				draw_circle(middle, 29, fill, true, -1.0, true)
				draw_circle(middle, 29, Ui.INK, false, 3.0, true)
				draw_string_outline(_font, Vector2(middle.x - 29, middle.y + 5), kind, HORIZONTAL_ALIGNMENT_CENTER, 58, 13, 5, Ui.INK)
				draw_string(_font, Vector2(middle.x - 29, middle.y + 5), kind, HORIZONTAL_ALIGNMENT_CENTER, 58, 13, Color.WHITE)
			_:
				_mouse(middle)

	func _key(rect: Rect2, value: String) -> void:
		draw_style_box(Ui.box(Ui.YELLOW, 7, 3, 3), rect)
		var height := 18
		var at := Vector2(rect.position.x, rect.get_center().y + height * 0.36)
		draw_string(_font, at, value, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, height, Ui.INK)

	func _mouse(middle: Vector2) -> void:
		var body := Rect2(middle.x - 19, 2, 38, 52)
		draw_style_box(Ui.box(Color.WHITE, 17, 3, 2), body)
		if kind == "mouse_left" or kind == "mouse_right":
			var x := body.position.x + 4 if kind == "mouse_left" else middle.x + 2
			draw_style_box(Ui.box(Ui.RED, 7, 2, 0), Rect2(x, body.position.y + 4, 13, 19))
		draw_line(Vector2(middle.x, 3), Vector2(middle.x, 26), Ui.INK, 2.0)
		draw_line(Vector2(body.position.x + 2, 26), Vector2(body.end.x - 2, 26), Ui.INK, 2.0)
		if kind != "mouse_move":
			return
		for side in [-1.0, 1.0]:  # arrows either side: slide it about
			var tip := Vector2(middle.x + side * 31, 32)
			draw_colored_polygon(PackedVector2Array([tip, tip - Vector2(side * 9, 8),
				tip - Vector2(side * 9, -8)]), Ui.RED)

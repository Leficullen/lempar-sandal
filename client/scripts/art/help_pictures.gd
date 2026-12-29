extends Control
## The drawings of "Cara Bermain". Everything is shapes, so it adds nothing to
## the download.

const Ui := preload("res://scripts/art/ui_style.gd")
const GROUND := Color("c98f5c")
const CHALK := Color("fff6e2")

var page := 0
var touch := false  # thumbs instead of keys and a mouse


func _draw() -> void:
	match page:
		0:
			_goal()
		1:
			_attack()
		2:
			_defend()
		3:
			if touch:
				_thumbs()
			else:
				_controls()


# Parts.

func _ground(rect: Rect2) -> void:
	draw_style_box(Ui.box(GROUND, 16, 3, 0), rect)


func _words(at: Vector2, value: String, font_size := 17, color := Ui.INK, outline := Ui.PAPER, width := 260.0) -> void:
	var font := Ui.font()
	var from := at - Vector2(width / 2.0, 0)
	draw_string_outline(font, from, value, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 6, outline)
	draw_string(font, from, value, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)


## A child seen from the front; `at` is between the feet.
func _child(at: Vector2, shirt: Color, scale_by := 1.0, out := false) -> void:
	var fade := 0.45 if out else 1.0
	draw_set_transform(at, 0.0, Vector2.ONE * scale_by)
	draw_circle(Vector2(0, 2), 17, Color(0, 0, 0, 0.18))
	for side in [-7.0, 7.0]:
		draw_line(Vector2(side, -18), Vector2(side * 1.2, 0), Color(Ui.INK, fade), 8.0, true)
	draw_style_box(Ui.box(Color(shirt, fade), 10, 3, 0), Rect2(-15, -48, 30, 32))
	for side in [-1.0, 1.0]:
		draw_line(Vector2(side * 14, -40), Vector2(side * 23, -26), Color("c98a5e", fade), 7.0, true)
	draw_circle(Vector2(0, -64), 19, Color(Ui.INK, fade))
	draw_circle(Vector2(0, -61), 15, Color("e3a778", fade))
	for side in [-6.0, 6.0]:
		draw_circle(Vector2(side, -62), 3.0, Color(Ui.INK, fade))
	draw_set_transform(Vector2.ZERO)


func _sandal(at: Vector2, height: float, fill: Color, turn := 0.0) -> void:
	var shape := [Vector2(0.0, -1.0), Vector2(0.3, -0.94), Vector2(0.44, -0.68), Vector2(0.38, -0.2),
		Vector2(0.3, 0.3), Vector2(0.34, 0.72), Vector2(0.22, 0.95), Vector2(0.0, 1.0)]
	var points := PackedVector2Array()
	for p in shape:
		points.append(Vector2(p.x, p.y) * height / 2.0)
	for i in range(shape.size() - 2, 0, -1):
		points.append(Vector2(-shape[i].x, shape[i].y) * height / 2.0)
	draw_set_transform(at, turn)
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, Ui.INK, 2.0, true)
	var post := Vector2(0, -0.55) * height / 2.0
	for side in [-1.0, 1.0]:
		draw_line(post, Vector2(side * 0.3, 0.05) * height / 2.0, Ui.PAPER, height * 0.1, true)
	draw_set_transform(Vector2.ZERO)


## The chalk circle, with the three sandals standing or lying about.
func _stack(at: Vector2, standing: int) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.55))
	draw_arc(Vector2.ZERO, 44, 0, TAU, 48, CHALK, 5.0, true)
	draw_set_transform(Vector2.ZERO)
	var colors := [Ui.RED, Ui.BLUE, Ui.GREEN]
	var up := [[Vector2(-12, -18), 0.42], [Vector2(12, -18), -0.42], [Vector2(0, -23), 0.0]]
	var lying := [[Vector2(-55, 16), 1.9], [Vector2(48, -24), 0.7], [Vector2(30, 26), -1.3]]
	for i in 3:
		var pose: Array = up[i] if i < standing else lying[i]
		_sandal(at + pose[0], 42, colors[i], pose[1])


## A dashed curve with an arrow head at its end.
func _arc(from: Vector2, to: Vector2, lift: float, color: Color) -> void:
	var middle := (from + to) / 2.0 - Vector2(0, lift)
	var last := from
	for i in range(1, 25):
		var k := i / 24.0
		var point := from.lerp(middle, k).lerp(middle.lerp(to, k), k)
		if i % 2 == 1:
			draw_line(last, point, color, 5.0, true)
		last = point
	var along := (to - middle).normalized()
	draw_colored_polygon(PackedVector2Array([to + along * 10, to - along * 8 + along.orthogonal() * 10,
		to - along * 8 - along.orthogonal() * 10]), color)


func _burst(at: Vector2, value: String, radius: float) -> void:
	var points := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22
		var r := radius * (1.0 if i % 2 == 0 else 0.68)
		points.append(at + Vector2(cos(a) * r * 1.5, sin(a) * r))
	draw_colored_polygon(points, Ui.YELLOW)
	points.append(points[0])
	draw_polyline(points, Ui.INK, 2.0, true)
	_words(at + Vector2(0, 7), value, 20, Ui.RED, Ui.PAPER)


func _step(rect: Rect2, number: int, title: String) -> void:
	_ground(rect)
	var chip := Rect2(rect.position + Vector2(12, 12), Vector2(rect.size.x - 24, 36))
	draw_style_box(Ui.box(Ui.PAPER, 12, 3, 0), chip)
	_words(chip.position + Vector2(chip.size.x / 2.0, 25), "%d. %s" % [number, title], 18)


## A key cap or a mouse button's name.
func _key(rect: Rect2, value: String, lit := false) -> void:
	draw_style_box(Ui.box(Ui.YELLOW if lit else Color.WHITE, 9, 3, 4), rect)
	_words(rect.get_center() + Vector2(0, 7), value, 18, Ui.INK, Color(0, 0, 0, 0), rect.size.x)


func _mouse(at: Vector2, left: bool, right: bool, scale_by := 1.0) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * scale_by)
	draw_style_box(Ui.box(Color.WHITE, 40, 3, 0), Rect2(-36, -54, 72, 108))
	if left:
		draw_style_box(Ui.box(Ui.YELLOW, 20, 3, 0), Rect2(-33, -51, 32, 42))
	if right:
		draw_style_box(Ui.box(Ui.YELLOW, 20, 3, 0), Rect2(1, -51, 32, 42))
	draw_line(Vector2(0, -54), Vector2(0, -8), Ui.INK, 3.0)
	draw_line(Vector2(-36, -8), Vector2(36, -8), Ui.INK, 3.0)
	draw_style_box(Ui.box(Ui.INK, 5, 0, 0), Rect2(-5, -40, 10, 22))
	draw_set_transform(Vector2.ZERO)


# Pages.

func _goal() -> void:
	var field := Rect2(0, 0, size.x, size.y)
	_ground(field)
	draw_line(Vector2(235, 18), Vector2(235, size.y - 18), CHALK, 6.0)
	_words(Vector2(300, size.y - 26), "garis lempar", 16, Ui.INK, CHALK)
	_stack(Vector2(470, 190), 3)
	_words(Vector2(470, 252), "tumpukan sandal", 16, Ui.INK, CHALK)
	for at in [Vector2(75, 130), Vector2(150, 205), Vector2(75, 280)]:
		_child(at, Ui.RED)
	for at in [Vector2(630, 120), Vector2(730, 215), Vector2(605, 290)]:
		_child(at, Ui.BLUE)
	_words(Vector2(112, 36), "PENYERANG", 22, Ui.RED)
	_words(Vector2(690, 36), "PENJAGA", 22, Ui.BLUE)
	_arc(Vector2(178, 165), Vector2(448, 160), 120, Ui.PAPER)
	_sandal(Vector2(315, 101), 34, Ui.YELLOW, 1.3)


func _attack() -> void:
	var w := (size.x - 24) / 3.0
	for i in 3:
		_step(Rect2(i * (w + 12), 0, w, size.y), i + 1, ["Lempar", "Roboh!", "Susun lagi"][i])
	var x := w / 2.0
	_child(Vector2(62, 270), Ui.RED)
	draw_line(Vector2(102, 70), Vector2(102, size.y - 56), CHALK, 5.0)
	_stack(Vector2(200, 250), 3)
	_arc(Vector2(90, 220), Vector2(196, 208), 105, Ui.PAPER)
	_key(Rect2(x - 100, size.y - 46, 200, 32), "geser LEMPAR, lepas" if touch else "tahan klik kiri, lepas")
	x += w + 12
	_stack(Vector2(x, 215), 0)
	_burst(Vector2(x, 112), "BRAK!", 34)
	_words(Vector2(x, size.y - 24), "waktu mulai: 90 detik", 17)
	x += w + 12
	_stack(Vector2(x + 30, 235), 2)
	_child(Vector2(x - 68, 250), Ui.RED)
	draw_style_box(Ui.box(Ui.INK, 7, 0, 0), Rect2(x - 40, 104, 120, 16))
	draw_style_box(Ui.box(Ui.GREEN, 7, 0, 0), Rect2(x - 37, 107, 76, 10))
	_words(Vector2(x + 20, 90), "diam di lingkaran", 16)
	_key(Rect2(x - 70, size.y - 46, 140, 32), "tahan SUSUN" if touch else "tahan  E")


func _defend() -> void:
	var w := (size.x - 24) / 3.0
	for i in 3:
		_step(Rect2(i * (w + 12), 0, w, size.y), i + 1, ["Ambil", "Oper", "Kenai!"][i])
	var x := w / 2.0
	_child(Vector2(x - 30, 248), Ui.BLUE)
	_sandal(Vector2(x + 45, 236), 52, Ui.YELLOW, 1.1)
	_key(Rect2(x - 90, size.y - 46, 180, 32), "cukup dekati")
	x += w + 12
	_child(Vector2(x - 78, 250), Ui.BLUE)
	_child(Vector2(x + 78, 190), Ui.BLUE)
	_arc(Vector2(x - 52, 190), Vector2(x + 52, 140), 55, Ui.PAPER)
	_sandal(Vector2(x - 6, 128), 34, Ui.YELLOW, 1.0)
	_key(Rect2(x - 100, size.y - 46, 200, 32), "tombol OPER" if touch else "klik kanan atau Q")
	x += w + 12
	_child(Vector2(x - 82, 260), Ui.BLUE)
	_child(Vector2(x + 72, 236), Ui.RED, 1.0, true)
	_arc(Vector2(x - 54, 205), Vector2(x + 44, 190), 60, Ui.PAPER)
	_burst(Vector2(x + 60, 112), "PLAK!", 28)
	_words(Vector2(x + 66, 262), "keluar", 17, Ui.RED)
	_key(Rect2(x - 100, size.y - 46, 200, 32), "geser LEMPAR, lepas" if touch else "tahan klik kiri, lepas")


func _round(at: Vector2, radius: float, fill: Color, value: String) -> void:
	draw_circle(at, radius, fill, true, -1.0, true)
	draw_circle(at, radius, Ui.INK, false, 4.0, true)
	_words(at + Vector2(0, 6), value, 17, Color.WHITE, Ui.INK, radius * 2.4)


func _thumbs() -> void:
	draw_style_box(Ui.box(Ui.PAPER_DARK, 16, 3, 0), Rect2(Vector2.ZERO, size))
	var stick := Vector2(160, 140)
	draw_circle(stick, 82, Color.WHITE, true, -1.0, true)
	draw_circle(stick, 82, Ui.INK, false, 4.0, true)
	draw_circle(stick + Vector2(26, -22), 36, Ui.YELLOW, true, -1.0, true)
	draw_circle(stick + Vector2(26, -22), 36, Ui.INK, false, 4.0, true)
	_words(Vector2(160, 262), "Jempol kiri: jalan", 18)
	_words(Vector2(160, 290), "(saat memegang sandal: arah)", 15)
	_round(Vector2(440, 90), 52, Color("d99a2b"), "LEMPAR")
	_words(Vector2(440, 170), "tahan, geser, lepas", 16)
	_round(Vector2(640, 90), 52, Color("2f66b5"), "HINDAR")
	_words(Vector2(640, 170), "sambil berjalan", 16)
	_round(Vector2(440, 236), 44, Color("3d9a52"), "OPER")
	_words(Vector2(440, 308), "ke teman", 16)
	_round(Vector2(600, 236), 44, Color("c4412f"), "SUSUN")
	_words(Vector2(600, 308), "tahan di lingkaran", 16)
	_round(Vector2(748, 236), 44, Color("d9682b"), "PEGANG")
	_words(Vector2(748, 308), "tahan lawan", 16)


func _controls() -> void:
	draw_style_box(Ui.box(Ui.PAPER_DARK, 16, 3, 0), Rect2(Vector2.ZERO, size))
	_key(Rect2(92, 36, 54, 50), "W", true)
	_key(Rect2(32, 94, 54, 50), "A", true)
	_key(Rect2(92, 94, 54, 50), "S", true)
	_key(Rect2(152, 94, 54, 50), "D", true)
	_words(Vector2(119, 172), "Jalan (atau panah)")
	_key(Rect2(244, 36, 54, 50), "Q")
	_words(Vector2(271, 112), "Oper", 16, Ui.INK, Ui.PAPER, 80)
	_key(Rect2(372, 36, 54, 50), "E", true)
	_words(Vector2(399, 112), "Tahan: susun", 16, Ui.INK, Ui.PAPER, 140)
	_words(Vector2(399, 132), "Jaga: pegang", 16, Ui.INK, Ui.PAPER, 140)
	_key(Rect2(32, 214, 354, 50), "SPASI", true)
	_words(Vector2(209, 292), "Menghindar (sambil berjalan)")
	_mouse(Vector2(515, 104), true, false)
	_words(Vector2(515, 190), "Klik kiri: tahan,")
	_words(Vector2(515, 212), "arahkan, lepas")
	_words(Vector2(515, 234), "= LEMPAR", 17, Ui.RED)
	_mouse(Vector2(715, 104), false, true)
	_words(Vector2(715, 190), "Klik kanan:")
	_words(Vector2(715, 212), "OPER", 17, Ui.RED)
	_words(Vector2(615, 278), "Gerakkan mouse: membidik  ·  Roda: perbesar", 16, Ui.INK, Ui.PAPER, 420)
	_key(Rect2(668, 290, 56, 30), "Esc")
	_words(Vector2(756, 312), "menu", 16)
	_key(Rect2(528, 290, 44, 30), "M")
	_words(Vector2(606, 312), "suara", 16)

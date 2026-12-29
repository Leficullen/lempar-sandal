extends Control
## Drawings for the painted boards: planks, bamboo, twine, the children's toys
## and the logo. Each board has its own paint and things lying about it, all of
## one family. Set `kind`, and `rect` for a board; it is painted once.

const INK := Color("2a1a12")
const CREAM := Color("fff3d6")
const YELLOW := Color("ffd23f")
const RED := Color("d8432f")
const BLUE := Color("2f6fd1")
const GREEN := Color("3d9a52")

var kind := ""
var rect := Rect2()
var title := Rect2()  # the darker plank a board's name is painted on
var bleed := Vector2.ZERO  # how far the strip reaches beyond this control
var glyphs: Dictionary  # the sign lettering, for the logo
var widths: Dictionary


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	call("_" + kind)


static func rng_for(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r

func ink_poly(pts: PackedVector2Array, fill: Color, line := 3.5) -> void:
	draw_colored_polygon(pts, fill)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, INK, line, true)

func plank(r: Rect2, paint: Color, seed_value: int, chips := true, nails := true) -> void:
	var rng := rng_for(seed_value)
	var pts := PackedVector2Array()
	var n := 9
	for i in n + 1:
		pts.append(Vector2(r.position.x + r.size.x * i / n, r.position.y + rng.randf_range(-2.5, 2.5)))
	for i in n + 1:
		pts.append(Vector2(r.end.x - r.size.x * i / n, r.end.y + rng.randf_range(-2.5, 2.5)))
	var shadow := PackedVector2Array()
	for p in pts:
		shadow.append(p + Vector2(5, 9))
	draw_colored_polygon(shadow, Color(0.08, 0.04, 0.01, 0.42))
	draw_colored_polygon(pts, paint)
	for i in 8:  # grain
		var y := r.position.y + rng.randf_range(9, maxf(10, r.size.y - 9))
		var x := r.position.x + rng.randf_range(8, r.size.x * 0.6)
		var line := PackedVector2Array()
		var long := rng.randf_range(r.size.x * 0.12, r.size.x * 0.36)
		for k in 11:
			line.append(Vector2(minf(x + long * k / 10.0, r.end.x - 8), y + sin(k * 0.8 + i) * 1.8))
		draw_polyline(line, paint.darkened(0.2) if i % 3 else paint.lightened(0.17), 2.0, true)
	for i in 2:  # knots
		var c := Vector2(r.position.x + rng.randf_range(40, r.size.x - 40), r.position.y + rng.randf_range(14, maxf(15, r.size.y - 14)))
		draw_set_transform(c, 0.0, Vector2(1.9, 1.0))
		draw_circle(Vector2.ZERO, 5.0, paint.darkened(0.3))
		draw_arc(Vector2.ZERO, 8.5, 0, TAU, 20, paint.darkened(0.2), 1.6, true)
		draw_set_transform(Vector2.ZERO)
	if chips:  # paint worn off at the ends, showing the wood
		for i in 7:
			var left := i % 2 == 0
			var y := r.position.y + rng.randf_range(6, r.size.y - 6)
			var x := r.position.x + 3.0 if left else r.end.x - 3.0
			var side := 1.0 if left else -1.0
			var d := rng.randf_range(8, 30)
			draw_colored_polygon(PackedVector2Array([Vector2(x, y - 6), Vector2(x + side * d * 0.5, y - 3),
				Vector2(x + side * d, y + 1), Vector2(x + side * d * 0.35, y + 3), Vector2(x, y + 6)]), Color("b98556"))
	draw_line(r.position + Vector2(7, 7), Vector2(r.end.x - 7, r.position.y + 7), paint.lightened(0.24), 3.0, true)
	draw_line(Vector2(r.position.x + 7, r.end.y - 7), r.end - Vector2(7, 7), paint.darkened(0.26), 4.0, true)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, INK, 4.0, true)
	if nails:
		for x in [r.position.x + 17.0, r.end.x - 17.0]:
			nail(Vector2(x, r.get_center().y))

func nail(at: Vector2) -> void:
	draw_circle(at + Vector2(1, 2), 6.5, Color(0, 0, 0, 0.35))
	draw_circle(at, 6.0, Color("b9bcc4"), true, -1.0, true)
	draw_circle(at, 6.0, INK, false, 2.0, true)
	draw_line(at + Vector2(-3, -1), at + Vector2(3, 1), Color("6a6e78"), 1.8, true)

func bamboo(r: Rect2, seed_value: int) -> void:
	var rng := rng_for(seed_value)
	var each := r.size.y / 3.0
	for i in 3:
		var c := Rect2(r.position + Vector2(rng.randf_range(-8, 8), each * i), Vector2(r.size.x, each - 1))
		draw_rect(Rect2(c.position + Vector2(5, 8), c.size), Color(0.08, 0.04, 0.01, 0.35))
		var base := Color("d8b45a") if i % 2 == 0 else Color("cda24b")
		draw_rect(c, base)
		draw_rect(Rect2(c.position + Vector2(0, c.size.y * 0.16), Vector2(c.size.x, c.size.y * 0.18)), base.lightened(0.28))
		draw_rect(Rect2(c.position + Vector2(0, c.size.y * 0.7), Vector2(c.size.x, c.size.y * 0.3)), base.darkened(0.2))
		var x := c.position.x + rng.randf_range(60, 200)
		while x < c.end.x - 30:
			draw_rect(Rect2(x - 4, c.position.y, 8, c.size.y), base.darkened(0.3))
			draw_line(Vector2(x - 6, c.position.y + 2), Vector2(x - 6, c.end.y - 2), base.lightened(0.3), 2.0)
			x += rng.randf_range(150, 260)
		draw_rect(c, INK, false, 3.5)
		for end in [c.position.x, c.end.x]:
			draw_set_transform(Vector2(end, c.get_center().y), 0.0, Vector2(0.32, 1.0))
			draw_circle(Vector2.ZERO, c.size.y / 2.0, Color("ead9a0"))
			draw_circle(Vector2.ZERO, c.size.y / 2.0, INK, false, 6.0, true)
			draw_circle(Vector2.ZERO, c.size.y / 4.0, Color("7a5a26"))
			draw_set_transform(Vector2.ZERO)

func twine(x: float, top: float, bottom: float) -> void:
	var y := top
	while y < bottom:
		draw_line(Vector2(x - 11, y), Vector2(x + 11, y + 9), INK, 8.0, true)
		draw_line(Vector2(x - 11, y), Vector2(x + 11, y + 9), Color("e8c992"), 4.0, true)
		y += 13.0

func rope(a: Vector2, b: Vector2) -> void:
	draw_line(a, b, INK, 13.0, true)
	draw_line(a, b, Color("e8c992"), 7.0, true)
	var n := int(a.distance_to(b) / 12.0)
	for i in n:
		var p := a.lerp(b, float(i) / n)
		draw_line(p + Vector2(-4, 0), p + Vector2(4, 5), Color("a8854f"), 1.8, true)

func bunting(a: Vector2, b: Vector2, sag: float, count: int) -> void:
	var at := func(t: float) -> Vector2: return a.lerp(b, t) + Vector2(0, sag * 4.0 * t * (1.0 - t))
	var line := PackedVector2Array()
	for i in 41:
		line.append(at.call(i / 40.0))
	draw_polyline(line, INK, 3.0, true)
	var colours := [Color("d8432f"), Color("fff3d6"), Color("ffd23f"), Color("2f6fd1"), Color("3d9a52")]
	for i in count:
		var p: Vector2 = at.call((i + 0.15) / count)
		var q: Vector2 = at.call((i + 0.85) / count)
		ink_poly(PackedVector2Array([p, q, (p + q) / 2.0 + Vector2(0, 30)]), colours[i % colours.size()], 2.5)

func flipflop(at: Vector2, turn: float, length: float, sole: Color, strap: Color) -> void:
	var s := length / 100.0
	draw_set_transform(at, turn, Vector2(s, s))
	var shape := PackedVector2Array()
	for p in [[0, -50], [14, -47], [23, -36], [25, -20], [20, -2], [18, 14], [21, 30], [17, 44], [6, 50], [-7, 50], [-18, 43], [-21, 29], [-19, 13], [-22, -3], [-26, -21], [-23, -37], [-13, -47]]:
		shape.append(Vector2(p[0], p[1]))
	var under := PackedVector2Array()
	for p in shape:
		under.append(p + Vector2(5, 8))
	ink_poly(under, sole.darkened(0.45), 4.0)
	ink_poly(shape, sole, 4.0)
	var inner := PackedVector2Array()
	for p in shape:
		inner.append(p * 0.78)
	draw_colored_polygon(inner, sole.lightened(0.2))
	for y in [22, 30, 38]:
		for x in [-8, 0, 8]:
			draw_circle(Vector2(x, y), 1.7, sole.darkened(0.2))
	var post := Vector2(2, -27)
	for side in [-1, 1]:
		var line := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			line.append(post.lerp(Vector2(22.0 * side, 6), t) + Vector2(5.0 * side * sin(PI * t), -5.0 * sin(PI * t)))
		draw_polyline(line, INK, 13.0, true)
		draw_polyline(line, strap, 8.0, true)
		draw_polyline(line, strap.lightened(0.35), 2.0, true)
		draw_circle(line[-1], 5.5, strap)
	draw_circle(post, 6.5, INK)
	draw_circle(post, 4.0, strap.lightened(0.25))
	draw_set_transform(Vector2.ZERO)

func star(c: Vector2, r: float, fill: Color, points := 5, turn := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in points * 2:
		var a := turn - PI / 2.0 + PI * i / points
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.46))
	ink_poly(pts, fill, 3.0)

func marble(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c + Vector2(3, 5), r, Color(0, 0, 0, 0.3))
	draw_circle(c, r, col, true, -1.0, true)
	draw_arc(c, r * 0.55, 0.4, 3.6, 14, col.lightened(0.45), r * 0.24, true)
	draw_circle(c + Vector2(-r, -r) * 0.32, r * 0.2, Color.WHITE)
	draw_circle(c, r, INK, false, 3.0, true)

func kite(c: Vector2, r: float, turn: float) -> void:
	var up := Vector2(0, -r).rotated(turn)
	var side := Vector2(r * 0.72, 0).rotated(turn)
	var tail := PackedVector2Array()
	for i in 24:
		tail.append(c - up * (1.0 + i * 0.07) + side * sin(i * 0.55) * 0.3)
	draw_polyline(tail, INK, 2.5, true)
	for i in [6, 12, 18]:
		ink_poly(PackedVector2Array([tail[i] + Vector2(-9, -6), tail[i], tail[i] + Vector2(-9, 6)]), Color("ffd23f"), 2.0)
		ink_poly(PackedVector2Array([tail[i] + Vector2(9, -6), tail[i], tail[i] + Vector2(9, 6)]), Color("ffd23f"), 2.0)
	ink_poly(PackedVector2Array([c + up, c + side - up * 0.2, c, c - side - up * 0.2]), Color("d8432f"))
	ink_poly(PackedVector2Array([c - side - up * 0.2, c, c + side - up * 0.2, c - up]), Color("fff3d6"))
	draw_line(c + up, c - up, INK, 2.0, true)

func top_toy(c: Vector2, r: float) -> void:  # a gasing
	ink_poly(PackedVector2Array([c + Vector2(-r, -r * 0.3), c + Vector2(-r * 0.6, -r * 0.7), c + Vector2(r * 0.6, -r * 0.7), c + Vector2(r, -r * 0.3), c + Vector2(0, r)]), Color("c98b45"))
	for i in 3:
		var y := -r * 0.3 + i * r * 0.26
		var half := r * (1.0 - i * 0.24)
		draw_line(c + Vector2(-half, y), c + Vector2(half, y), [Color("d8432f"), Color("3d9a52"), Color("ffd23f")][i], 6.0, true)
	draw_rect(Rect2(c + Vector2(-4, -r), Vector2(8, r * 0.32)), INK)

func word(text: String, centre: Vector2, cap: float, face: Color, arch: float, depth: float) -> void:
	var weight := cap * 0.24
	var unit := cap / 6.0
	var total := -cap * 0.37
	for ch in text:
		total += widths.get(ch, 4.0) * unit + cap * 0.37
	var x := centre.x - total / 2.0
	var strokes := []
	for ch in text:
		var w: float = widths.get(ch, 4.0) * unit
		var mid := x + w / 2.0
		var k := (mid - centre.x) / (total / 2.0)
		var c := Vector2(mid, centre.y + arch * k * k)
		var turn := atan(2.0 * arch * k / (total / 2.0))
		for line in glyphs.get(ch, []):
			var pts := PackedVector2Array()
			for p in line:
				pts.append(c + Vector2(p[0] * unit - w / 2.0, p[1] * unit - cap / 2.0).rotated(turn))
			strokes.append(pts)
		x += w + cap * 0.37
	var layer := func(offset: Vector2, width: float, color: Color) -> void:
		for s in strokes:
			for i in s.size() - 1:
				draw_line(s[i] + offset, s[i + 1] + offset, color, width, true)
			for p in s:
				draw_circle(p + offset, width / 2.0, color, true, -1.0, true)
	layer.call(Vector2(6, depth + 9), weight + cap * 0.24, Color(0.1, 0.04, 0.01, 0.4))
	for d in range(int(depth), -1, -3):
		layer.call(Vector2(0, d), weight + cap * 0.22, INK)
	for d in range(int(depth), 0, -2):
		layer.call(Vector2(0, d), weight + cap * 0.06, face.darkened(0.42))
	layer.call(Vector2.ZERO, weight + cap * 0.1, INK)
	layer.call(Vector2.ZERO, weight, face.darkened(0.08))
	layer.call(Vector2(0, -weight * 0.14), weight * 0.68, face)
	layer.call(Vector2(0, -weight * 0.3), weight * 0.14, face.lightened(0.6))


# --- the boards ----------------------------------------------------------------

func _rows(colours: Array, seed_value: int, chips := true) -> void:
	var count := maxi(1, roundi(rect.size.y / 112.0))
	var h := rect.size.y / count
	for i in count:
		var slide := 7.0 if i % 2 else -5.0
		plank(Rect2(rect.position + Vector2(slide, h * i), Vector2(rect.size.x, h - 2)), colours[i % colours.size()],
			seed_value + i, chips)


func _name_plank(paint := Color("8a5a33")) -> void:
	if title.has_area():
		plank(title, paint, 90, false, false)


func _solo() -> void:  # green paint, bunting and marbles
	_rows([Color("2f7a5b"), Color("36876a")], 10)
	_name_plank()
	bunting(rect.position + Vector2(-30, -26), Vector2(rect.end.x + 30, rect.position.y - 26), 18, 16)
	marble(Vector2(rect.position.x + 2, rect.end.y - 20), 23, BLUE)
	marble(Vector2(rect.position.x + 40, rect.end.y + 2), 17, RED)
	marble(Vector2(rect.position.x - 24, rect.end.y + 6), 14, GREEN)
	flipflop(Vector2(rect.end.x - 2, rect.end.y - 40), 0.5, 120, YELLOW, RED)


func _learn() -> void:  # bamboo lashed with twine
	var count := maxi(1, roundi(rect.size.y / 112.0))
	var h := rect.size.y / count
	for i in count:
		bamboo(Rect2(rect.position + Vector2(7.0 if i % 2 else -5.0, h * i), Vector2(rect.size.x, h - 3)), 30 + i)
	twine(rect.position.x + 30, rect.position.y - 6, rect.end.y)
	twine(rect.end.x - 30, rect.position.y - 6, rect.end.y)
	_name_plank(Color("7c5230"))
	for leaf in [[Vector2(2, 4), -2.5], [Vector2(20, -12), -1.9], [Vector2(-14, 22), 2.9],
			[Vector2(rect.size.x - 4, 0), -0.7], [Vector2(rect.size.x + 14, 20), 0.2],
			[Vector2(rect.size.x - 26, -14), -1.3]]:
		_leaf(rect.position + leaf[0], leaf[1])


func _leaf(at: Vector2, angle: float) -> void:
	var d := Vector2.from_angle(angle)
	var points := PackedVector2Array()
	for i in 9:
		points.append(at + d * i * 9.0 + d.orthogonal() * sin(PI * i / 8.0) * 12.0)
	for i in range(7, 0, -1):
		points.append(at + d * i * 9.0 - d.orthogonal() * sin(PI * i / 8.0) * 12.0)
	ink_poly(points, Color("4f9a3f"), 2.5)
	draw_line(at, at + d * 68.0, Color("cfe59a"), 2.0, true)


func _queue() -> void:  # red paint, the stack of sandals to aim for
	_rows([Color("a8412f"), Color("b54a35")], 50)
	_name_plank(Color("7c5230"))
	for p in [Vector2(rect.position.x, rect.position.y + 8), Vector2(rect.end.x, rect.position.y + 8)]:
		star(p, 36, YELLOW, 8, 0.2)
		star(p, 18, CREAM, 5)
	var base := Vector2(rect.position.x - 20, rect.end.y - 16)
	for i in 3:
		flipflop(base + Vector2(0, -i * 27), 1.45 + (0.18 if i % 2 else -0.14), 124, [BLUE, GREEN, RED][i], CREAM)
	top_toy(Vector2(rect.end.x + 16, rect.end.y - 40), 52)


func _online() -> void:  # blue paint, a kite
	_rows([Color("2f66a8"), Color("3873b8")], 70)
	_name_plank()
	kite(Vector2(rect.end.x + 24, rect.position.y + 66), 62, 0.45)
	marble(Vector2(rect.position.x + 6, rect.end.y - 8), 22, YELLOW)
	marble(Vector2(rect.position.x + 42, rect.end.y + 4), 16, RED)


func _child() -> void:  # teal paint, a skipping rope of rubber bands
	_rows([Color("2b7c7a"), Color("338a86")], 110)
	_name_plank()
	_bands(rect.position + Vector2(-26, -8), Vector2(rect.end.x + 26, rect.position.y - 8), 34)
	flipflop(Vector2(rect.position.x + 4, rect.end.y - 26), -0.6, 108, Color("e86a9a"), CREAM)
	marble(Vector2(rect.end.x - 6, rect.end.y - 4), 20, Color("e0a92e"))


func _bands(a: Vector2, b: Vector2, sag: float) -> void:
	var count := int(a.distance_to(b) / 23.0)
	for i in count + 1:
		var t := i / float(count)
		var at := a.lerp(b, t) + Vector2(0, sag * 4.0 * t * (1.0 - t))
		var turn := atan2(sag * 4.0 * (1.0 - 2.0 * t), b.x - a.x) + (0.35 if i % 2 else -0.35)
		var loop := PackedVector2Array()
		for k in 17:
			var angle := TAU * k / 16.0
			loop.append(at + Vector2(cos(angle) * 17.0, sin(angle) * 8.0).rotated(turn))
		draw_polyline(loop, INK, 8.0, true)
		draw_polyline(loop, [YELLOW, RED, GREEN, BLUE, Color("e86a9a")][i % 5], 4.0, true)


func _settings() -> void:  # plum paint, a yoyo on its string
	_rows([Color("6a4a78"), Color("765585")], 130)
	_name_plank()
	_yoyo(Vector2(rect.end.x + 6, rect.position.y + 250), 34, rect.position.y - 20)
	marble(Vector2(rect.position.x + 4, rect.end.y - 6), 21, GREEN)
	marble(Vector2(rect.position.x + 38, rect.end.y + 5), 15, YELLOW)
	star(Vector2(rect.position.x + 2, rect.position.y + 6), 30, YELLOW, 5, -0.3)


func _yoyo(at: Vector2, r: float, from: float) -> void:
	draw_line(Vector2(at.x, from), at, INK, 4.0, true)
	draw_line(Vector2(at.x, from), at, CREAM, 2.0, true)
	draw_circle(at + Vector2(4, 7), r, Color(0, 0, 0, 0.3))
	draw_circle(at, r, RED, true, -1.0, true)
	draw_circle(at, r * 0.66, YELLOW, true, -1.0, true)
	star(at, r * 0.45, CREAM, 6)
	draw_circle(at, r, INK, false, 3.5, true)


func _pause() -> void:  # warm wood, a gasing and marbles set down for now
	_rows([Color("8a5a33"), Color("96633a")], 150)
	_name_plank(Color("7c5230"))
	top_toy(Vector2(rect.end.x + 8, rect.end.y - 44), 44)
	marble(Vector2(rect.position.x + 2, rect.end.y - 12), 20, BLUE)
	marble(Vector2(rect.position.x + 34, rect.end.y + 4), 14, RED)


func _graphics() -> void:  # navy paint, stars at the corners
	_rows([Color("2e4a6b"), Color("35557a")], 170)
	for corner in [[rect.position + Vector2(20, 14), 30.0, YELLOW], [Vector2(rect.end.x - 20, rect.position.y + 14), 24.0, CREAM],
			[rect.end - Vector2(12, 12), 28.0, YELLOW], [Vector2(rect.position.x + 14, rect.end.y - 8), 22.0, CREAM]]:
		star(corner[0], corner[1], corner[2], 5, 0.25)


func _help() -> void:  # plain wood under bunting
	_rows([Color("8a5a33"), Color("96633a")], 190)
	bunting(rect.position + Vector2(-34, -8), Vector2(rect.end.x + 34, rect.position.y - 8), 14, 20)


func _pop() -> void:  # the small board a face is held up on
	_rows([Color("96633a"), Color("8a5a33")], 250, false)
	var middle := rect.position + Vector2(rect.size.x / 2.0, 82)
	draw_circle(middle, 74.0, Color("fff3d6"), true, -1.0, true)
	for i in 12:  # a burst behind the head
		var a := TAU * i / 12.0
		draw_colored_polygon(PackedVector2Array([middle, middle + Vector2.from_angle(a - 0.13) * 72.0,
			middle + Vector2.from_angle(a + 0.13) * 72.0]), Color("ffe08a"))
	draw_circle(middle, 74.0, INK, false, 4.0, true)
	plank(Rect2(rect.position.x - 4, rect.end.y - 46, rect.size.x + 8, 44), Color("c4412f"), 251, false, false)


func _red() -> void:
	_rows([Color("8f3f31"), Color("9b4737")], 210)


func _blue() -> void:
	_rows([Color("2c5688"), Color("335f95")], 230)

# --- the logo, in the signpost's own space ------------------------------------

func _logo() -> void:
	plank(Rect2(52, 40, 466, 102), Color("9a5f30"), 11, false)
	plank(Rect2(40, 138, 490, 118), Color("2f7a5b"), 12, true)
	for i in 14:  # a burst behind the second word
		var a := TAU * i / 14.0
		draw_colored_polygon(PackedVector2Array([Vector2(285, 196), Vector2(285, 196) + Vector2(cos(a - 0.09) * 232, sin(a - 0.09) * 54), Vector2(285, 196) + Vector2(cos(a + 0.09) * 232, sin(a + 0.09) * 54)]), Color(1, 0.93, 0.6, 0.13))
	bunting(Vector2(36, 14), Vector2(534, 14), 12, 16)
	word("LEMPAR", Vector2(282, 94), 55, CREAM, 7.0, 8.0)
	word("SANDAL", Vector2(296, 190), 68, Color("ffd23f"), 8.0, 11.0)
	for i in 3:  # speed lines behind the thrown sandal
		var from := Vector2(460 + i * 12, 82 + i * 14)
		draw_line(from, from + Vector2(46, -20), INK, 8.0, true)
		draw_line(from, from + Vector2(46, -20), CREAM, 4.0, true)
	flipflop(Vector2(536, 62), 1.1, 100, Color("fff3d6"), Color("2f6fd1"))
	for i in 3:  # the stack it is aimed at
		flipflop(Vector2(58, 282 - i * 16), 1.57 + (0.2 if i % 2 else -0.16), 74, [Color("2f6fd1"), Color("3d9a52"), Color("d8432f")][i], Color("fff3d6"))
	star(Vector2(76, 82), 16, Color("ffd23f"), 5, 0.3)
	star(Vector2(510, 250), 15, CREAM, 5, -0.2)
	plank(Rect2(96, 262, 380, 38), Color("2f4439"), 5, false, false)

# --- the match display: small boards of the same kind --------------------------

func _score_red() -> void:
	_score(Color("b84432"))


func _score_blue() -> void:
	_score(Color("2f66b5"))


func _score(paint: Color) -> void:
	for x in [28.0, size.x - 28.0]:
		rope(Vector2(x, -60), Vector2(x, 8))
	plank(Rect2(0, 0, size.x, size.y), paint, 61, true, false)
	nail(Vector2(14, 14))
	nail(Vector2(size.x - 14, 14))

func _clock() -> void:  # a slice of a tree
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 + 8.0
	var pts := PackedVector2Array()
	var rng := rng_for(4)
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r + rng.randf_range(-2, 2)))
	draw_circle(c + Vector2(4, 8), r, Color(0, 0, 0, 0.35))
	ink_poly(pts, Color("7c5230"), 4.0)
	draw_circle(c, r - 9, Color("f3deae"), true, -1.0, true)
	for k in [0.82, 0.62]:
		draw_arc(c, (r - 9) * k, 0.3, TAU - 0.4, 48, Color(0.55, 0.36, 0.18, 0.28), 2.0, true)

func _panel() -> void:
	var h := size.y / 2.0
	plank(Rect2(-4, 0, size.x, h - 1), Color("8a5a33"), 81, false, false)
	plank(Rect2(4, h, size.x, h - 1), Color("96633a"), 82, false, false)
	for p in [Vector2(9, 11), Vector2(size.x - 17, 11), Vector2(17, size.y - 11), Vector2(size.x - 9, size.y - 11)]:
		draw_circle(p, 4.0, Color("d7dbe0"), true, -1.0, true)
		draw_circle(p, 4.0, INK, false, 1.5, true)

func _strip() -> void:
	plank(Rect2(-bleed, size + bleed * 2.0), Color("7c5230"), 83, false, false)

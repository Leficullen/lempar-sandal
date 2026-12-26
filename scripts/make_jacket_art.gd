extends SceneTree
## Paints the two faculty jackets, one sheet each, for the Stulo Pacil map:
## front, back and both sleeves with their seams, pockets, snaps, zips, folds and
## prints (scripts/jacket.py lays the panels on the model). Run with:
##
##     godot --path client -s $PWD/scripts/make_jacket_art.gd
##
## Drawn after photos of real jackets, without the wearer's name or number.

const NAVY := Color("17224f")
const RED := Color("c4362c")
const BLUE := Color("1d43a8")
const CREAM := Color("efe9da")


class Sheet:
	extends Control
	## Everything is drawn in units of 0.2 mm on the jacket. On the body x is
	## from the middle, y is down from the neck; on a sleeve x is from its
	## outer side, y is down from the shoulder.
	const U := 5000.0  # units to a metre
	const HALF := 0.17  # as in jacket.py
	const ABOVE := 0.03
	const DEEP := 0.425  # top of the panel to its bottom
	const AROUND := 0.25  # a sleeve's way round
	const ARM := 0.32

	var white := true  # the white jacket, else the blue one
	var base: Color
	var lining: Color
	var seam: Color
	var stitch: Color
	var metal: Color
	var _soft: GradientTexture2D

	func _ready() -> void:
		base = CREAM if white else Color("1a2552")
		lining = NAVY if white else Color("e9e2d0")
		seam = Color("a69d8a") if white else Color("080d26")
		stitch = Color("bdb4a0") if white else Color("47558c")
		metal = Color("26305c") if white else Color("cfd2da")
		var fade := Gradient.new()
		fade.set_color(0, Color.WHITE)
		fade.set_color(1, Color(1, 1, 1, 0))
		_soft = GradientTexture2D.new()
		_soft.gradient = fade
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)

	func m(x: float, y: float) -> Vector2:  # metres to units
		return Vector2(x, y) * U

	## A soft patch of shade or light: folds.
	func soft(x: float, y: float, wide: float, tall: float, color: Color, turn := 0.0) -> void:
		var keep := _panel_transform
		draw_set_transform_matrix(keep * Transform2D(turn, m(x, y)))
		draw_texture_rect(_soft, Rect2(-m(wide, tall) / 2, m(wide, tall)), false, color)
		draw_set_transform_matrix(keep)

	func fold(x: float, y: float, long: float, thick: float, turn := 0.0) -> void:
		soft(x, y, long, thick, Color(0, 0, 0, 0.20 if white else 0.42), turn)
		soft(x, y + thick * 0.45, long * 0.85, thick * 0.6, Color(1, 1, 1, 0.45 if white else 0.10), turn)

	func path(points: Array, color: Color, wide: float) -> void:
		var line := PackedVector2Array()
		for p: Vector2 in points:
			line.append(p * U)
		draw_polyline(line, color, wide * U, true)

	func dashes(points: Array, color := Color.TRANSPARENT) -> void:
		var c := stitch if color == Color.TRANSPARENT else color
		for i in points.size() - 1:
			draw_dashed_line(points[i] * U, points[i + 1] * U, c, 0.0011 * U, 0.0045 * U, true, true)

	## A seam: the groove, and the row of stitches beside it.
	func sewn(points: Array, beside := Vector2(0.0042, 0.0)) -> void:
		path(points, seam, 0.0022)
		dashes(points.map(func(p: Vector2) -> Vector2: return p + beside))

	func shape(points: Array, color: Color) -> void:
		var poly := PackedVector2Array()
		for p: Vector2 in points:
			poly.append(p * U)
		draw_colored_polygon(poly, color)

	func box(x0: float, y0: float, x1: float, y1: float, color: Color) -> void:
		draw_rect(Rect2(m(x0, y0), m(x1 - x0, y1 - y0)), color)

	func disc(x: float, y: float, r: float, color: Color) -> void:
		draw_circle(m(x, y), r * U, color, true, -1.0, true)

	func snap(x: float, y: float, r := 0.0085) -> void:
		disc(x + 0.001, y + 0.0025, r * 1.1, Color(0, 0, 0, 0.3))
		disc(x, y, r, metal.darkened(0.25))
		disc(x, y, r * 0.72, metal)
		disc(x - r * 0.25, y - r * 0.28, r * 0.24, metal.lightened(0.55))

	func words(x: float, y: float, value: String, tall: float, color: Color, centred := true) -> void:
		var font := ThemeDB.fallback_font
		var size := int(tall * U)
		var wide := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var from := m(x, y) - Vector2(wide / 2 if centred else 0.0, -size * 0.36)
		draw_string_outline(font, from, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.08), color)
		draw_string(font, from, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

	func star(x: float, y: float, r: float, color: Color) -> void:
		var pts := []
		for i in 8:
			var a := TAU * i / 8.0 - PI / 2
			pts.append(Vector2(x, y) + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.28))
		shape(pts, color)

	## A zip: tape, teeth and the pull hanging at its foot.
	func zip(from: Vector2, to: Vector2) -> void:
		path([from, to], seam, 0.0085)
		var steps := int(from.distance_to(to) / 0.0035)
		var across := (to - from).normalized().orthogonal() * 0.0026
		for i in steps:
			var at := from.lerp(to, (i + 0.5) / steps)
			path([at - across, at + across], metal, 0.0014)
		box(to.x - 0.0035, to.y - 0.002, to.x + 0.0035, to.y + 0.015, metal.darkened(0.15))
		box(to.x - 0.0015, to.y + 0.007, to.x + 0.0015, to.y + 0.012, base)

	## A pocket flap, pointed below, buttoned with a snap.
	func flap(x: float, y: float) -> void:
		var shade := Color(0, 0, 0, 0.25 if white else 0.45)
		var outline := [Vector2(x - 0.038, y), Vector2(x + 0.038, y), Vector2(x + 0.038, y + 0.026),
			Vector2(x, y + 0.043), Vector2(x - 0.038, y + 0.026)]
		shape(outline.map(func(p: Vector2) -> Vector2: return p + Vector2(0.001, 0.007)), shade)
		shape(outline, base.lightened(0.25 if white else 0.07))
		path(outline + [outline[0]], seam, 0.0024)
		dashes([Vector2(x - 0.033, y + 0.005), Vector2(x + 0.033, y + 0.005), Vector2(x + 0.033, y + 0.023),
			Vector2(x, y + 0.037), Vector2(x - 0.033, y + 0.023), Vector2(x - 0.033, y + 0.005)])
		snap(x, y + 0.025, 0.0075)

	var _panel_transform: Transform2D

	func panel(origin: Vector2, size: Vector2, at: Vector2) -> void:
		var per_unit := Vector2(1024.0 / (size.x * U), 1024.0 / (size.y * U))
		_panel_transform = Transform2D(0.0, per_unit, 0.0, origin + at * per_unit)
		draw_set_transform_matrix(_panel_transform)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 2048, 2048), base)
		var body := Vector2(HALF * 2, DEEP)
		var sleeve := Vector2(AROUND, ARM)
		panel(Vector2.ZERO, body, m(HALF, ABOVE))
		_front()
		panel(Vector2(1024, 0), body, m(HALF, ABOVE))
		_back()
		panel(Vector2(0, 1024), sleeve, m(AROUND / 2, 0))
		_sleeve(false)
		panel(Vector2(1024, 1024), sleeve, m(AROUND / 2, 0))
		_sleeve(true)
		# The collar's two colours, where jacket.py looks for them.
		draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_rect(Rect2(0, 0, 72, 72), lining)
		draw_rect(Rect2(80, 0, 72, 72), Color("ded6c4") if white else Color("101936"))

	func _band(foot: float) -> void:
		box(-HALF, foot, HALF, foot + 0.06, base.darkened(0.07 if white else 0.2))
		path([Vector2(-HALF, foot), Vector2(HALF, foot)], seam, 0.003)
		dashes([Vector2(-HALF, foot + 0.007), Vector2(HALF, foot + 0.007)])
		dashes([Vector2(-HALF, foot + 0.034), Vector2(HALF, foot + 0.034)])

	func _front() -> void:
		# Folds under the arms and where the cloth gathers above the waist.
		for side in [-1.0, 1.0]:
			fold(side * 0.105, 0.135, 0.085, 0.024, side * -0.6)
			fold(side * 0.09, 0.165, 0.07, 0.018, side * -0.4)
			fold(side * 0.085, 0.325, 0.11, 0.020, side * 0.18)
			fold(side * 0.045, 0.342, 0.08, 0.014, side * -0.12)
			soft(side * 0.135, 0.2, 0.05, 0.36, Color(0, 0, 0, 0.16))
			sewn([Vector2(side * 0.128, 0.09), Vector2(side * 0.122, 0.352)], Vector2(side * -0.0042, 0))
			sewn([Vector2(side * 0.17, 0.05), Vector2(side * 0.11, 0.058), Vector2(side * 0.03, 0.05)], Vector2(0, 0.0042))
			soft(side * 0.06, 0.12, 0.09, 0.10, Color(1, 1, 1, 0.22 if white else 0.05))
		# The open neck, showing the lining, with the zip down its edges.
		shape([Vector2(-0.040, -0.012), Vector2(0.040, -0.012), Vector2(0.008, 0.128), Vector2(-0.008, 0.128)], lining)
		soft(0.0, 0.03, 0.06, 0.09, Color(0, 0, 0, 0.35))
		zip(Vector2(-0.034, 0.012), Vector2(-0.007, 0.112))
		path([Vector2(0.041, -0.012), Vector2(0.008, 0.128)], seam, 0.003)
		dashes([Vector2(0.048, -0.008), Vector2(0.015, 0.130)])
		# The placket and its snaps.
		box(-0.014, 0.128, 0.014, 0.352, base.lightened(0.2 if white else 0.04))
		sewn([Vector2(-0.014, 0.128), Vector2(-0.014, 0.352)], Vector2(0.0045, 0))
		sewn([Vector2(0.014, 0.128), Vector2(0.014, 0.352)], Vector2(-0.0045, 0))
		for y in [0.142, 0.200, 0.258, 0.316]:
			snap(0.0, y)
		for side in [-1.0, 1.0]:
			flap(side * 0.073, 0.212)
			zip(Vector2(side * 0.062, 0.272), Vector2(side * 0.084, 0.318))
			dashes([Vector2(side * 0.034, 0.262), Vector2(side * 0.038, 0.345), Vector2(side * 0.112, 0.345),
				Vector2(side * 0.110, 0.262)])
		_band(0.352)
		if white:
			# The racing stripes over the wearer's right shoulder.
			box(-0.102, -0.03, -0.087, 0.062, BLUE)
			box(-0.087, -0.03, -0.072, 0.062, Color.WHITE)
			box(-0.072, -0.03, -0.057, 0.062, RED)
			dashes([Vector2(-0.106, -0.03), Vector2(-0.106, 0.062)])
			# Name on that side, patch on the other.
			box(-0.116, 0.074, -0.024, 0.109, Color("c8ccd8"))
			box(-0.114, 0.076, -0.026, 0.107, NAVY)
			box(-0.109, 0.082, -0.105, 0.101, RED)
			box(-0.104, 0.082, -0.100, 0.101, Color.WHITE)
			box(-0.099, 0.082, -0.095, 0.101, BLUE)
			words(-0.060, 0.0915, "PACIL", 0.022, Color.WHITE)
			box(0.026, 0.074, 0.108, 0.111, NAVY)
			box(0.028, 0.089, 0.106, 0.109, Color.WHITE)
			words(0.067, 0.0818, "FASILKOM", 0.012, Color.WHITE)
			words(0.067, 0.0995, "UI · 25", 0.0145, RED)
		else:
			words(-0.072, 0.089, "PACIL", 0.028, RED)
			words(-0.072, 0.112, "FASILKOM · UI", 0.0115, CREAM)
			star(0.074, 0.095, 0.014, CREAM)

	func _back() -> void:
		for side in [-1.0, 1.0]:
			fold(side * 0.11, 0.12, 0.08, 0.022, side * -0.5)
			fold(side * 0.08, 0.322, 0.12, 0.020, side * 0.15)
			soft(side * 0.135, 0.2, 0.05, 0.36, Color(0, 0, 0, 0.16))
			sewn([Vector2(side * 0.105, 0.225), Vector2(side * 0.105, 0.352)], Vector2(side * -0.0042, 0))
			snap(side * 0.115, 0.376, 0.007)
		sewn([Vector2(-HALF, 0.052), Vector2(-0.07, 0.038), Vector2(0.07, 0.038), Vector2(HALF, 0.052)], Vector2(0, 0.0045))
		_band(0.352)
		if white:
			_swirl(-0.072, 0.108, 0.029)
			words(-0.036, 0.094, "Computer", 0.030, NAVY, false)
			words(-0.036, 0.124, "Science", 0.030, RED, false)
			words(-0.035, 0.147, "UNIVERSITAS INDONESIA", 0.0095, Color("a8842c"), false)
			box(-HALF, 0.186, HALF, 0.199, BLUE)
			box(-HALF, 0.199, HALF, 0.212, RED)
			dashes([Vector2(-HALF, 0.181), Vector2(HALF, 0.181)])
			dashes([Vector2(-HALF, 0.217), Vector2(HALF, 0.217)])
			star(0.088, 0.262, 0.013, NAVY)
		else:
			_shield()
			sewn([Vector2(-HALF, 0.228), Vector2(HALF, 0.228)], Vector2(0, 0.0045))

	func _swirl(x: float, y: float, r: float) -> void:
		for i in 3:
			var a := TAU * i / 3.0
			draw_arc(m(x, y), r * U, a, a + 1.75, 24, RED if i != 1 else BLUE, r * 0.46 * U, true)
			draw_arc(m(x, y), r * 0.48 * U, a + 1.0, a + 2.65, 20, BLUE if i != 1 else RED, r * 0.32 * U, true)
		disc(x, y, r * 0.18, NAVY)

	func _shield() -> void:
		var hexagon := [Vector2(-0.078, 0.048), Vector2(0.078, 0.048), Vector2(0.098, 0.078), Vector2(0.090, 0.158),
			Vector2(0.0, 0.172), Vector2(-0.090, 0.158), Vector2(-0.098, 0.078)]
		shape(hexagon, Color("0d1330"))
		path(hexagon + [hexagon[0]], RED, 0.0048)
		dashes(hexagon.map(func(p: Vector2) -> Vector2: return (p - Vector2(0, 0.11)) * 0.9 + Vector2(0, 0.11)), CREAM)
		words(0.0, 0.081, "FASILKOM", 0.034, RED)
		shape([Vector2(0.002, 0.102), Vector2(0.009, 0.102), Vector2(-0.004, 0.120), Vector2(0.036, 0.140),
			Vector2(0.012, 0.164), Vector2(-0.030, 0.158), Vector2(0.006, 0.140), Vector2(-0.022, 0.120)], Color("8d93ad"))
		path([Vector2(0.005, 0.103), Vector2(-0.012, 0.120), Vector2(0.022, 0.140), Vector2(-0.006, 0.160)], CREAM, 0.0016)
		for side in [-1.0, 1.0]:
			for i in 3:
				var from := Vector2(side * 0.034, 0.108 + i * 0.012)
				var bend := from + Vector2(side * (0.016 + i * 0.007), 0)
				var to := bend + Vector2(side * 0.008, 0.008)
				path([from, bend, to], Color("5f6790"), 0.0014)
				disc(to.x, to.y, 0.0026, CREAM)
				disc(from.x, from.y, 0.002, RED)
		words(0.0, 0.188, "FAKULTAS ILMU KOMPUTER", 0.0115, CREAM)
		words(0.0, 0.203, "UNIVERSITAS INDONESIA", 0.0115, CREAM)

	## One sleeve. `right` is the wearer's: its front is to the right of the
	## panel's middle, the other's to the left.
	func _sleeve(right: bool) -> void:
		var front := 0.02 if right else -0.02
		soft(-0.09, 0.16, 0.08, 0.34, Color(0, 0, 0, 0.18))
		soft(0.09, 0.16, 0.08, 0.34, Color(0, 0, 0, 0.18))
		# The elbow bunches the cloth.
		fold(front, 0.152, 0.10, 0.016, 0.22)
		fold(front - 0.008, 0.172, 0.12, 0.018, -0.16)
		fold(front + 0.010, 0.194, 0.09, 0.014, 0.12)
		fold(front, 0.262, 0.10, 0.012, -0.10)
		for x in [-0.055, 0.055]:
			sewn([Vector2(x, 0.0), Vector2(x * 0.82, 0.284)], Vector2(0.0042 * signf(x), 0))
		# Cuff, with its tab and snap.
		box(-0.125, 0.286, 0.125, ARM, base.darkened(0.07 if white else 0.2))
		path([Vector2(-0.125, 0.286), Vector2(0.125, 0.286)], seam, 0.003)
		dashes([Vector2(-0.125, 0.293), Vector2(0.125, 0.293)])
		box(front - 0.028, 0.296, front + 0.026, 0.312, base.lightened(0.2 if white else 0.06))
		path([Vector2(front - 0.028, 0.296), Vector2(front + 0.026, 0.296), Vector2(front + 0.026, 0.312),
			Vector2(front - 0.028, 0.312), Vector2(front - 0.028, 0.296)], seam, 0.0018)
		snap(front + 0.016, 0.304, 0.0055)
		if white:
			if right:
				words(front, 0.092, "25", 0.058, NAVY)
				star(front, 0.262, 0.009, RED)
			else:
				_badge(front, 0.082, 0.031, RED)
				star(front, 0.252, 0.016, NAVY)
		else:
			if right:
				words(front, 0.058, "25", 0.052, RED)
				_badge(front - 0.008, 0.108, 0.022, BLUE)
				box(front - 0.022, 0.130, front + 0.030, 0.150, Color("f2c230"))
				box(front - 0.019, 0.133, front + 0.027, 0.147, NAVY)
				words(front + 0.004, 0.140, "PACIL", 0.0105, CREAM)
				shape([Vector2(front - 0.018, 0.156), Vector2(front + 0.020, 0.156), Vector2(front + 0.001, 0.188)], RED)
				disc(front + 0.001, 0.166, 0.007, CREAM)
			else:
				box(front - 0.022, 0.050, front + 0.022, 0.094, Color("0d1330"))
				draw_arc(m(front, 0.072), 0.013 * U, 0, TAU, 24, CREAM, 0.003 * U, true)
				star(front, 0.072, 0.008, RED)
				for y in [0.122, 0.152]:
					shape([Vector2(-0.125, y + 0.006), Vector2(0.125, y - 0.006), Vector2(0.125, y + 0.010),
						Vector2(-0.125, y + 0.022)], RED)
				star(front, 0.240, 0.019, CREAM)
				star(front - 0.022, 0.266, 0.009, CREAM)

	func _badge(x: float, y: float, r: float, rim: Color) -> void:
		disc(x + 0.001, y + 0.003, r, Color(0, 0, 0, 0.25))
		disc(x, y, r, rim)
		disc(x, y, r * 0.82, CREAM)
		disc(x, y, r * 0.63, NAVY)
		words(x, y - r * 0.18, "PACIL", r * 0.40, CREAM)
		words(x, y + r * 0.28, "2025", r * 0.36, Color("f2c230"))
		draw_arc(m(x, y), r * 0.91 * U, 0, TAU, 32, Color(CREAM, 0.8), r * 0.04 * U, true)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for white in [true, false]:
		var view := SubViewport.new()
		view.size = Vector2i(2048, 2048)
		view.transparent_bg = true
		view.msaa_2d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var sheet := Sheet.new()
		sheet.white = white
		view.add_child(sheet)
		for i in 6:
			await process_frame
			RenderingServer.force_draw(false)
		var name := "jaket_white" if white else "jaket_blue"
		var image := view.get_texture().get_image()
		image.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
		image.save_png("res://models/%s.png" % name)
		view.queue_free()
	quit()

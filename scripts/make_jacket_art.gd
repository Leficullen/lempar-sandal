extends SceneTree
## Paints the two faculty jackets' sheets of patches and prints, for the Stulo
## Pacil map (scripts/jacket.py lays them on the model). Run with:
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
	var white := true  # the white jacket, else the blue one

	func _text(at: Vector2, value: String, size: int, color: Color, wide := -1.0, centred := false) -> void:
		var font := ThemeDB.fallback_font
		var from := at
		var align := HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT
		draw_string_outline(font, from, value, align, wide, size, int(size * 0.08), color)
		draw_string(font, from, value, align, wide, size, color)

	func _ring(c: Vector2, r: float, from: float, to: float, color: Color, width: float) -> void:
		draw_arc(c, r, from, to, 40, color, width, true)

	func _star(c: Vector2, r: float, color: Color) -> void:
		var pts := PackedVector2Array()
		for i in 8:
			var a := TAU * i / 8.0 - PI / 2
			pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.28))
		draw_colored_polygon(pts, color)

	func _draw() -> void:
		draw_rect(Rect2(960, 960, 64, 64), Color.WHITE)
		if white:
			_back_white()
		else:
			_back_blue()
		# Snaps.
		draw_circle(Vector2(984, 644), 22, Color("c9ccd4") if not white else NAVY)
		draw_circle(Vector2(984, 644), 9, Color("8d909a") if not white else Color("8f97c0"))
		if white:
			# The blue, white and red stripes.
			draw_rect(Rect2(646, 620, 30, 128), BLUE)
			draw_rect(Rect2(676, 620, 28, 128), Color.WHITE)
			draw_rect(Rect2(704, 620, 30, 128), RED)
			draw_rect(Rect2(8, 628, 304, 104), NAVY)
			draw_rect(Rect2(22, 650, 14, 60), RED)
			draw_rect(Rect2(40, 650, 14, 60), Color.WHITE)
			draw_rect(Rect2(58, 650, 14, 60), BLUE)
			_text(Vector2(84, 702), "PACIL", 66, Color.WHITE)
			draw_rect(Rect2(328, 632, 240, 96), Color.WHITE)
			draw_rect(Rect2(328, 632, 240, 40), NAVY)
			_text(Vector2(328, 664), "FASILKOM", 32, Color.WHITE, 240, true)
			_text(Vector2(328, 716), "UI · 25", 40, RED, 240, true)
		else:
			_text(Vector2(0, 690), "PACIL", 80, RED, 320, true)
			_text(Vector2(0, 732), "FASILKOM UI", 34, CREAM, 320, true)
			draw_rect(Rect2(332, 636, 232, 88), Color("2a2f45"))
			_star(Vector2(380, 680), 34, CREAM)
			_text(Vector2(420, 694), "25", 46, CREAM)
		# Sleeve number.
		_text(Vector2(0, 960), "25", 190, NAVY if white else RED, 256, true)
		# Round badge.
		var c := Vector2(384, 888)
		draw_circle(c, 112, RED if white else BLUE)
		draw_circle(c, 92, CREAM)
		draw_circle(c, 70, NAVY)
		_text(Vector2(272, 878), "PACIL", 44, CREAM, 224, true)
		_text(Vector2(272, 930), "2025", 40, Color("f2c230"), 224, true)
		# Two bands round the sleeve, and the star on the cuff.
		if not white:
			draw_rect(Rect2(512, 800, 256, 56), RED)
			draw_rect(Rect2(512, 900, 256, 56), RED)
			_star(Vector2(864, 856), 90, CREAM)
		else:
			_star(Vector2(864, 856), 70, NAVY)

	func _back_white() -> void:
		# A two-colour swirl beside the department's name.
		var c := Vector2(230, 190)
		for i in 3:
			var a := TAU * i / 3.0
			_ring(c, 92, a, a + 1.7, RED if i != 1 else BLUE, 46)
			_ring(c, 44, a + 1.0, a + 2.6, BLUE if i != 1 else RED, 30)
		draw_circle(c, 17, NAVY)
		_text(Vector2(372, 170), "Computer", 118, NAVY)
		_text(Vector2(372, 280), "Science", 118, RED)
		_text(Vector2(374, 330), "UNIVERSITAS INDONESIA", 40, Color("a8842c"))
		draw_rect(Rect2(8, 420, 1008, 40), BLUE)
		draw_rect(Rect2(8, 460, 1008, 40), RED)
		_star(Vector2(880, 556), 36, NAVY)

	func _back_blue() -> void:
		var hexagon := PackedVector2Array([Vector2(190, 70), Vector2(834, 70), Vector2(912, 180), Vector2(880, 420),
			Vector2(512, 468), Vector2(144, 420), Vector2(112, 180)])
		draw_colored_polygon(hexagon, Color("101736"))
		var edge := hexagon.duplicate()
		edge.append(hexagon[0])
		draw_polyline(edge, RED, 16, true)
		# A winding road with circuit lines branching off it.
		draw_colored_polygon(PackedVector2Array([Vector2(520, 296), Vector2(544, 296), Vector2(500, 344),
			Vector2(640, 392), Vector2(560, 458), Vector2(420, 444), Vector2(520, 392), Vector2(430, 344)]), Color("8d93ad"))
		draw_polyline(PackedVector2Array([Vector2(532, 300), Vector2(466, 344), Vector2(578, 392), Vector2(490, 450)]),
			CREAM, 6, true)
		for side in [-1.0, 1.0]:
			for i in 3:
				var from := Vector2(512 + side * 120, 318 + i * 40)
				var bend := from + Vector2(side * (60 + i * 26), 0)
				var to := bend + Vector2(side * 30, 28)
				draw_polyline(PackedVector2Array([from, bend, to]), Color("5f6790"), 5, true)
				draw_circle(to, 9, CREAM)
				draw_circle(from, 7, RED)
		_text(Vector2(112, 270), "FASILKOM", 156, RED, 800, true)
		_text(Vector2(0, 522), "FAKULTAS ILMU KOMPUTER", 52, CREAM, 1024, true)
		_text(Vector2(0, 586), "UNIVERSITAS INDONESIA", 52, CREAM, 1024, true)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for white in [true, false]:
		var view := SubViewport.new()
		view.size = Vector2i(1024, 1024)
		view.transparent_bg = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var sheet := Sheet.new()
		sheet.white = white
		view.add_child(sheet)
		for i in 6:
			await process_frame
			RenderingServer.force_draw(false)
		var name := "jaket_white" if white else "jaket_blue"
		view.get_texture().get_image().save_png("res://models/%s.png" % name)
	quit()

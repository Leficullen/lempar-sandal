extends RefCounted
## Painted village signs: wooden planks, hand-drawn lettering and the buttons
## made of them. The letters are strokes defined here, so no font is needed.

const Ui := preload("res://scripts/art/ui_style.gd")
const Scenery := preload("res://scripts/art/scenery.gd")
const INK := Ui.INK
const CREAM := Color("fff3d6")
# Paint and wood.
const RED := Color("c4412f")
const BLUE := Color("2f66b5")
const GREEN := Color("3d9a52")
const GOLD := Color("d99a2b")
const TAN := Color("b0804e")
const SLATE := Color("2f4439")
const PALE := Color("eef3e6")  # chalk
const CORK := Color("c99b66")

# Each letter is a list of strokes on a grid 4 wide and 6 tall.
const BOWL := [[0, 6], [0, 0], [2.8, 0], [4, 1], [4, 2.4], [2.8, 3.3], [0, 3.3]]
const GLYPHS := {
	"A": [[[0, 6], [2, 0], [4, 6]], [[0.8, 4], [3.2, 4]]],
	"B": [[[0, 0], [0, 6]], [[0, 0], [2.6, 0], [3.6, 0.8], [3.6, 2], [2.6, 2.9], [0, 2.9]], [[2.6, 2.9], [4, 3.8], [4, 5.1], [2.9, 6], [0, 6]]],
	"C": [[[4, 1.1], [2.9, 0], [1.2, 0], [0, 1.3], [0, 4.7], [1.2, 6], [2.9, 6], [4, 4.9]]],
	"D": [[[0, 0], [0, 6], [2.4, 6], [4, 4.4], [4, 1.6], [2.4, 0], [0, 0]]],
	"E": [[[3.7, 0], [0, 0], [0, 6], [3.7, 6]], [[0, 2.9], [2.9, 2.9]]],
	"F": [[[3.7, 0], [0, 0], [0, 6]], [[0, 2.9], [2.9, 2.9]]],
	"G": [[[4, 1.1], [2.9, 0], [1.2, 0], [0, 1.3], [0, 4.7], [1.2, 6], [2.9, 6], [4, 4.8], [4, 3.3], [2.3, 3.3]]],
	"H": [[[0, 0], [0, 6]], [[4, 0], [4, 6]], [[0, 3], [4, 3]]],
	"I": [[[0.4, 0], [0.4, 6]]],
	"J": [[[4, 0], [4, 4.6], [2.7, 6], [1.3, 6], [0, 4.7]]],
	"K": [[[0, 0], [0, 6]], [[3.8, 0], [0, 3.5]], [[1.4, 2.4], [4, 6]]],
	"L": [[[0, 0], [0, 6], [3.5, 6]]],
	"M": [[[0, 6], [0.2, 0], [2.2, 3.4], [4.2, 0], [4.4, 6]]],
	"N": [[[0, 6], [0, 0], [4, 6], [4, 0]]],
	"O": [[[1.3, 0], [2.7, 0], [4, 1.4], [4, 4.6], [2.7, 6], [1.3, 6], [0, 4.6], [0, 1.4], [1.3, 0]]],
	"P": [BOWL],
	"Q": [[[1.3, 0], [2.7, 0], [4, 1.4], [4, 4.6], [2.7, 6], [1.3, 6], [0, 4.6], [0, 1.4], [1.3, 0]], [[2.4, 4.2], [4.2, 6.2]]],
	"R": [BOWL, [[1.9, 3.3], [4, 6]]],
	"S": [[[3.8, 0.9], [2.8, 0], [1.1, 0], [0.1, 1], [0.1, 2.1], [1.1, 2.9], [3, 3.1], [4, 3.9], [4, 5], [2.9, 6], [1.1, 6], [0, 5]]],
	"T": [[[0, 0], [4, 0]], [[2, 0], [2, 6]]],
	"U": [[[0, 0], [0, 4.6], [1.3, 6], [2.7, 6], [4, 4.6], [4, 0]]],
	"V": [[[0, 0], [2, 6], [4, 0]]],
	"W": [[[0, 0], [1.1, 6], [2.2, 2.2], [3.3, 6], [4.4, 0]]],
	"X": [[[0, 0], [4, 6]], [[4, 0], [0, 6]]],
	"Y": [[[0, 0], [2, 2.9], [4, 0]], [[2, 2.9], [2, 6]]],
	"Z": [[[0, 0], [4, 0], [0, 6], [4, 6]]],
	"0": [[[1.1, 0], [2.5, 0], [3.6, 1.3], [3.6, 4.7], [2.5, 6], [1.1, 6], [0, 4.7], [0, 1.3], [1.1, 0]]],
	"1": [[[0.2, 1.4], [1.8, 0], [1.8, 6]]],
	"2": [[[0, 1.2], [1.1, 0], [2.9, 0], [4, 1.1], [4, 2.2], [0, 6], [4, 6]]],
	"3": [[[0, 0.9], [1.1, 0], [2.9, 0], [4, 1], [4, 2], [2.9, 2.9], [1.4, 2.9]], [[2.9, 2.9], [4, 3.9], [4, 5], [2.9, 6], [1.1, 6], [0, 5.1]]],
	"4": [[[3, 6], [3, 0], [0, 4.1], [4, 4.1]]],
	"5": [[[3.7, 0], [0.3, 0], [0, 2.8], [2.6, 2.6], [4, 3.7], [4, 4.8], [2.8, 6], [1, 6], [0, 5.2]]],
	"6": [[[3.5, 0.3], [2.6, 0], [1.2, 0], [0, 1.5], [0, 4.8], [1.2, 6], [2.8, 6], [4, 4.8], [4, 3.8], [2.8, 2.7], [0, 2.9]]],
	"7": [[[0, 0], [4, 0], [1.4, 6]]],
	"8": [[[1.2, 0], [2.8, 0], [3.7, 0.9], [3.7, 2.1], [2.8, 3], [1.2, 3], [0.3, 2.1], [0.3, 0.9], [1.2, 0]], [[1.2, 3], [0, 4], [0, 5], [1.1, 6], [2.9, 6], [4, 5], [4, 4], [2.8, 3]]],
	"9": [[[4, 3.1], [1.2, 3.3], [0, 2.2], [0, 1.2], [1.2, 0], [2.8, 0], [4, 1.2], [4, 4.5], [2.8, 6], [1.4, 6], [0.5, 5.7]]],
	"!": [[[0.4, 0], [0.4, 3.9]], [[0.4, 5.9], [0.4, 6]]],
	"?": [[[0, 1.2], [1.1, 0], [2.9, 0], [4, 1.1], [4, 2], [2, 3.4], [2, 4.1]], [[2, 5.9], [2, 6]]],
	":": [[[0.4, 1.9], [0.4, 2]], [[0.4, 4.7], [0.4, 4.8]]],
}
const WIDTHS := {"I": 0.8, "L": 3.6, "M": 4.4, "W": 4.4, "0": 3.6, "1": 1.9, "!": 0.8, ":": 0.8, " ": 2.0}


## Painted letters with a dark rim and a drop shadow, a little uneven.
class Lettering extends Control:
	const WEIGHT := 0.2  # stroke width, as a share of the height
	const RIM := 0.09
	const DROP := 0.09

	var value := ""
	var cap := 60.0  # height of a capital
	var fill := CREAM
	var printed := false  # flat, without the shadow

	func _init(text: String, height: float, color: Color) -> void:
		value = text
		cap = height
		fill = color
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(text_width() + cap, cap * 1.8)
		pivot_offset = size / 2.0

	func text_width() -> float:
		var width := 0.0
		for letter in value:
			width += WIDTHS.get(letter, 4.0) * cap / 6.0 + cap * (WEIGHT + 0.12)
		return maxf(width - cap * (WEIGHT + 0.12), 0.0)

	func _strokes() -> Array:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(value)  # the same unevenness every time
		var unit := cap / 6.0
		var x := (size.x - text_width()) / 2.0
		var y := (size.y - cap) / 2.0
		var all := []
		for letter in value:
			var width: float = WIDTHS.get(letter, 4.0) * unit
			var tilt := rng.randf_range(-0.045, 0.045)
			var lift := rng.randf_range(-0.03, 0.03) * cap
			var centre := Vector2(x + width / 2.0, y + cap / 2.0 + lift)
			for line in GLYPHS.get(letter, []):
				var points := PackedVector2Array()
				for p in line:
					var at := Vector2(x + p[0] * unit, y + p[1] * unit + lift)
					at += Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * cap * 0.012
					points.append(centre + (at - centre).rotated(tilt))
				all.append(points)
			x += width + cap * (WEIGHT + 0.12)
		return all

	func _stroke(points: PackedVector2Array, width: float, color: Color) -> void:
		# One segment at a time: a joined line sprouts spikes at sharp turns.
		for i in points.size() - 1:
			draw_line(points[i], points[i + 1], color, width, true)
		for p in points:
			draw_circle(p, width / 2.0, color, true, -1.0, true)

	func _draw() -> void:
		var strokes := _strokes()
		var width := cap * WEIGHT
		var rimmed := width + cap * RIM * 2.0
		if not printed:
			draw_set_transform(Vector2(0, cap * DROP))
			for s in strokes:
				_stroke(s, rimmed, Color(0.1, 0.05, 0.02, 0.45))
			draw_set_transform(Vector2.ZERO)
		for s in strokes:
			_stroke(s, rimmed, INK)
		for s in strokes:
			_stroke(s, width, fill)
			var shine := PackedVector2Array()
			for p in s:
				shine.append(p - Vector2(0, width * 0.2))
			_stroke(shine, width * 0.18, fill.lightened(0.45))


static func letters(parent: Node, value: String, centre: Vector2, cap: float, color := CREAM) -> Lettering:
	var out := Lettering.new(value, cap, color)
	out.position = centre - out.size / 2.0
	parent.add_child(out)
	return out


## A plank with wavy edges, grain and nails. `point` > 0 gives it an arrow end.
class Plank extends Control:
	var wood := Color("a8713f")
	var point := 0.0
	var nails := true
	var seed_value := 1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var w := size.x
		var h := size.y
		var steps := 9
		var edge := PackedVector2Array()
		for i in steps + 1:
			edge.append(Vector2(w * i / steps, rng.randf_range(-2.5, 2.5)))
		if point > 0.0:
			edge.append(Vector2(w + point, h * 0.5))
		for i in steps + 1:
			edge.append(Vector2(w - w * i / steps, h + rng.randf_range(-2.5, 2.5)))
		var shadow := PackedVector2Array()
		for p in edge:
			shadow.append(p + Vector2(5, 9))
		draw_colored_polygon(shadow, Color(0.08, 0.04, 0.01, 0.4))
		draw_colored_polygon(edge, wood)
		# Grain runs along the longer side.
		var tall := h > w
		for i in 9:
			var across := rng.randf_range(8, (w if tall else h) - 8)
			var long := h if tall else w
			var from := rng.randf_range(6, long * 0.6)
			var length := rng.randf_range(long * 0.15, long * 0.4)
			var line := PackedVector2Array()
			for k in 9:
				var along := minf(from + length * k / 8.0, long - 6)
				var wave := across + sin(k * 0.9 + i) * 1.6
				line.append(Vector2(wave, along) if tall else Vector2(along, wave))
			draw_polyline(line, wood.darkened(0.28) if i % 3 else wood.lightened(0.18), 2.0, true)
		edge.append(edge[0])
		draw_polyline(edge, INK, 4.0, true)
		if nails:
			for x in [16.0, w - 16.0]:
				draw_circle(Vector2(x + 1, h / 2.0 + 2), 6.5, Color(0, 0, 0, 0.35), true, -1.0, true)
				draw_circle(Vector2(x, h / 2.0), 6.0, Color("b9bcc4"), true, -1.0, true)
				draw_circle(Vector2(x, h / 2.0), 6.0, INK, false, 2.0, true)
				draw_circle(Vector2(x - 1.5, h / 2.0 - 1.5), 1.8, Color.WHITE, true, -1.0, true)


static func plank(parent: Node, rect: Rect2, wood: Color, turn := 0.0, point := 0.0, seed_value := 1, nails := true) -> Plank:
	var out := Plank.new()
	out.position = rect.position
	out.size = rect.size
	out.pivot_offset = rect.size / 2.0
	out.rotation = turn
	out.wood = wood
	out.point = point
	out.seed_value = seed_value
	out.nails = nails
	parent.add_child(out)
	return out


## Paints a drawing once into a picture and shows that from then on. Redrawing
## hundreds of strokes every frame would slow a weak device down.
class Baked extends TextureRect:
	func _init(art: Control, area: Rect2, sharp := 2.0) -> void:  # twice the size stays crisp
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		position = area.position
		size = area.size
		var view := SubViewport.new()
		view.size = Vector2i(area.size * sharp)
		view.transparent_bg = true
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		var holder := Node2D.new()
		holder.scale = Vector2.ONE * sharp
		holder.position = -area.position * sharp
		holder.add_child(art)
		view.add_child(holder)
		add_child(view)
		texture = view.get_texture()
		var blend := CanvasItemMaterial.new()  # as a viewport stores transparency
		blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		material = blend


## Shows `area` of the drawing `art` in `parent`, painted once.
static func bake(parent: Node, art: Control, area: Rect2) -> Baked:
	var out := Baked.new(art, area)
	parent.add_child(out)
	return out


## A button that swells under the pointer and gives when pressed. Whatever it
## looks like is added as children by the caller.
class Press extends Button:
	var turn := 0.0

	func _init(rect: Rect2, tilt := 0.0) -> void:
		position = rect.position
		size = rect.size
		pivot_offset = rect.size / 2.0
		turn = tilt
		rotation = tilt
		focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		mouse_entered.connect(func(): _to(1.06, -turn))
		mouse_exited.connect(func(): _to(1.0, turn))
		button_down.connect(func(): _to(0.94, turn))
		button_up.connect(func(): _to(1.06 if is_hovered() else 1.0, turn))

	func _to(size_factor: float, tilt: float) -> void:
		if disabled:
			return
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "scale", Vector2.ONE * size_factor, 0.18)
		tween.parallel().tween_property(self, "rotation", tilt, 0.18)


## A named sign that is a button. Its name can be changed later.
class Sign extends Press:
	var wood := Color("a8713f")
	var cap := 24.0
	var point := 0.0
	var seed_value := 1
	var value := ""
	var _face: Baked

	func _init(rect: Rect2, tilt := 0.0) -> void:
		super(rect, tilt)
		draw.connect(_grey)

	## Paints the sign with a name, smaller if it would not fit between the nails.
	func write(text: String) -> void:
		if text == value:
			return
		value = text
		if _face:
			_face.queue_free()
		var art := Control.new()
		var board := Plank.new()
		board.size = size
		board.wood = wood
		board.point = point
		board.seed_value = seed_value
		art.add_child(board)
		var letters := Lettering.new(text, cap, CREAM)
		var room := size.x - 52.0 - cap * 0.2
		if letters.text_width() > room:
			var smaller := Lettering.new(text, cap * room / letters.text_width(), CREAM)
			letters.free()
			letters = smaller
		letters.position = (size - letters.size) / 2.0
		art.add_child(letters)
		_face = Baked.new(art, Rect2(Vector2.ZERO, size).grow_individual(8, 8, point + 12, 16))
		add_child(_face)
		_grey()

	func repaint(color: Color) -> void:
		if color == wood:
			return
		wood = color
		var text := value
		value = ""
		write(text)

	## Greyed out when there is nothing it can do.
	func _grey() -> void:
		if _face:
			_face.modulate = Color(0.6, 0.6, 0.6) if disabled else Color.WHITE


static func sign_button(parent: Node, rect: Rect2, value: String, cap: float, wood: Color, turn := 0.0, point := 0.0, seed_value := 1) -> Sign:
	var out := Sign.new(rect, turn)
	out.cap = cap
	out.wood = wood
	out.point = point
	out.seed_value = seed_value
	out.write(value)
	parent.add_child(out)
	return out


## Lettering painted once, centred on a point.
static func title(parent: Node, value: String, centre: Vector2, cap: float, color := CREAM) -> Baked:
	var art := Control.new()
	var painted := letters(art, value, centre, cap, color)
	var out := bake(parent, art, Rect2(painted.position, painted.size).grow(8))
	out.pivot_offset = out.size / 2.0
	return out


## Ropes from above the window down to each place along `xs`.
static func hang(parent: Node, xs: Array, to_y: float) -> void:
	for x in xs:
		for rope in [[INK, 13.0], [Color("e8c992"), 7.0]]:
			var line := Line2D.new()
			line.points = PackedVector2Array([Vector2(x + 8, -400), Vector2(x, to_y)])
			line.default_color = rope[0]
			line.width = rope[1]
			line.antialiased = true
			parent.add_child(line)


## A drawing from scenery.gd, to be painted once.
static func scenery(kind: String, rect := Rect2(), title := Rect2()) -> Control:
	var art := Scenery.new()
	art.kind = kind
	art.rect = rect
	art.title = title
	art.glyphs = GLYPHS
	art.widths = WIDTHS
	# A control of no size set off its canvas would not be drawn at all.
	art.size = rect.end if rect.has_area() else Vector2(640, 360)
	return art


## Paints its drawing the first time it is seen, and not before: a board never
## opened costs neither time nor memory.
class Painted extends Control:
	var art: Control
	var area: Rect2

	func _init(drawing: Control, over: Rect2) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		art = drawing
		area = over

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			if art.get_parent() == null:
				art.free()
		elif what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_ENTER_TREE] and art.get_parent() == null \
				and is_visible_in_tree():
			add_child.call_deferred(Baked.new(art, area, 1.5))


## A wide board made of planks, hung on two ropes unless `roped` is false.
## With a `style` it is painted as scenery.gd has it, `title` being the darker
## plank for its name.
static func board(parent: Node, rect: Rect2, roped := true, seed_value := 40, style := "", title := Rect2()) -> void:
	if roped:
		hang(parent, [rect.position.x + 60, rect.end.x - 60], rect.position.y + 10)
	if style != "":
		# Room around it for the bunting, the toys and the kite.
		parent.add_child(Painted.new(scenery(style, rect, title), rect.grow_individual(100, 50, 100, 50)))
		return
	var count := maxi(1, roundi(rect.size.y / 112.0))
	var height := rect.size.y / count
	for i in count:
		var slide := 7.0 if i % 2 else -5.0
		plank(parent, Rect2(rect.position + Vector2(slide, height * i), Vector2(rect.size.x, height - 2)),
			Color("8a5a33") if i % 2 == 0 else Color("96633a"), 0.004 if i % 2 else -0.003, 0.0, seed_value + i)


## A flat card: a chalk slate or a strip of paper, with `words` on it.
static func card(parent: Node, rect: Rect2, fill: Color, words := "", size := 17, color := PALE) -> Panel:
	var out := Ui.panel(parent, rect, fill, 10, 3)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if words != "":
		var label := Ui.label(out, words, size, color)
		label.size = rect.size
	return out


## A screen laid out on a 1280 by 720 page, kept in the middle of any window,
## over a dimmed view.
class Screen extends ColorRect:
	var page := Control.new()

	func _init(shade: float) -> void:
		color = Color(0.12, 0.06, 0.03, shade)
		set_anchors_preset(Control.PRESET_FULL_RECT)
		page.size = Vector2(1280, 720)
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(page)
		resized.connect(func(): page.position = ((size - page.size) / 2.0).round())


## A round tin lid: the team size tags and the sound switch.
class Lid extends Control:
	var fill := Color("c99b66")
	var radius := 31.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var centre := size / 2.0
		draw_circle(centre + Vector2(4, 6), radius, Color(0.08, 0.04, 0.01, 0.4), true, -1.0, true)
		draw_circle(centre, radius, fill, true, -1.0, true)
		draw_arc(centre, radius * 0.78, 0, TAU, 40, fill.darkened(0.2), 2.5, true)
		draw_circle(centre, radius, INK, false, 4.0, true)


static func lid(parent: Node, radius: float, fill := CORK) -> Lid:
	var out := Lid.new()
	out.radius = radius
	out.fill = fill
	out.size = Vector2.ONE * radius * 2.0
	parent.add_child(out)
	return out


## A lid with words on it that can be picked, such as a team size.
class Tag extends Press:
	var lid := Lid.new()

	func _init(centre: Vector2, radius: float, words: String, font_size: int) -> void:
		var whole := Vector2.ONE * (radius + 2.0) * 2.0
		super(Rect2(centre - whole / 2.0, whole))
		toggle_mode = true
		lid.radius = radius
		lid.size = Vector2.ONE * radius * 2.0
		lid.position = (whole - lid.size) / 2.0
		add_child(lid)
		var label := Ui.label(self, words, font_size)
		label.size = whole
		toggled.connect(light)

	func light(on: bool) -> void:
		lid.fill = Ui.YELLOW if on else CORK
		lid.queue_redraw()


## The sound switch's picture: waves when on, a cross when off.
class Speaker extends Control:
	var on := true

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -6), c + Vector2(-6, -6), c + Vector2(3, -13),
			c + Vector2(3, 13), c + Vector2(-6, 6), c + Vector2(-13, 6)]), INK)
		if on:
			for r in [8.0, 14.0]:
				draw_arc(c + Vector2(3, 0), r, -0.8, 0.8, 12, INK, 3.0, true)
		else:
			draw_line(c + Vector2(7, -7), c + Vector2(19, 7), INK, 3.5, true)
			draw_line(c + Vector2(19, -7), c + Vector2(7, 7), INK, 3.5, true)

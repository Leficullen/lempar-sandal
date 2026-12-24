extends RefCounted
## The look of menus, match display and shouts: warm paper panels, thick dark
## lines and the two team colours.

const INK := Color("2a1a12")
const PAPER := Color("fbf0d4")
const PAPER_DARK := Color("ecd9ab")
const RED := Color("d8432f")
const BLUE := Color("2f6fd1")
const YELLOW := Color("ffd23f")
const GREEN := Color("3d9a52")


static func box(fill: Color, radius := 18, border := 4, shadow := 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0, 0, 0, 0.3)
	style.shadow_size = 1 if shadow > 0 else 0
	style.shadow_offset = Vector2(0, shadow)
	style.set_content_margin_all(14)
	return style


static func font(weight := 0.8) -> FontVariation:
	var out := FontVariation.new()
	out.base_font = ThemeDB.fallback_font
	out.variation_embolden = weight
	return out


static func label(parent: Node, value: String, size: int, color := INK, outline := 0, outline_color := INK) -> Label:
	var out := Label.new()
	out.text = value
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	out.add_theme_font_override("font", font())
	out.add_theme_font_size_override("font_size", size)
	out.add_theme_color_override("font_color", color)
	out.add_theme_color_override("font_outline_color", outline_color)
	out.add_theme_constant_override("outline_size", outline)
	parent.add_child(out)
	return out


static func panel(parent: Node, rect: Rect2, fill := PAPER, radius := 18, border := 4) -> Panel:
	var out := Panel.new()
	out.position = rect.position
	out.size = rect.size
	out.add_theme_stylebox_override("panel", box(fill, radius, border))
	parent.add_child(out)
	return out


## Text centred in a panel.
static func chip(parent: Node, rect: Rect2, value: String, size: int, fill := PAPER, color := INK, radius := 16) -> Panel:
	var out := panel(parent, rect, fill, radius)
	var text := label(out, value, size, color)
	text.size = rect.size
	return out


## A sandal seen from above, pointing up.
class SandalIcon extends Control:
	var fill := YELLOW
	var strap := RED

	func _draw() -> void:
		var shape := [Vector2(0.0, -1.0), Vector2(0.28, -0.95), Vector2(0.42, -0.72), Vector2(0.4, -0.4),
			Vector2(0.29, -0.05), Vector2(0.31, 0.45), Vector2(0.33, 0.75), Vector2(0.22, 0.95), Vector2(0.0, 1.0)]
		var points := PackedVector2Array()
		for p in shape:
			points.append(size / 2.0 + Vector2(p.x, p.y) * size.y / 2.0)
		for i in range(shape.size() - 2, 0, -1):
			points.append(size / 2.0 + Vector2(-shape[i].x, shape[i].y) * size.y / 2.0)
		draw_colored_polygon(points, fill)
		points.append(points[0])
		draw_polyline(points, INK, maxf(2.0, size.y * 0.045), true)
		var post := size / 2.0 + Vector2(0, -0.55) * size.y / 2.0
		for side in [-1.0, 1.0]:
			var end: Vector2 = size / 2.0 + Vector2(side * 0.3, 0.05) * size.y / 2.0
			draw_polyline(PackedVector2Array([post, post.lerp(end, 0.5) + Vector2(side * size.y * 0.045, 0), end]), strap, size.y * 0.085, true)


static func sandal_icon(parent: Node, at: Vector2, height: float, fill := YELLOW, strap := RED, turn := 0.0) -> SandalIcon:
	var out := SandalIcon.new()
	out.fill = fill
	out.strap = strap
	out.size = Vector2(height * 0.5, height)
	out.position = at - out.size / 2.0
	out.pivot_offset = out.size / 2.0
	out.rotation = turn
	parent.add_child(out)
	return out


## A comic burst behind a shout.
class Burst extends Control:
	var fill := YELLOW
	var spikes := 13

	func _draw() -> void:
		var points := PackedVector2Array()
		for i in spikes * 2:
			var a := TAU * i / (spikes * 2)
			var r := 1.0 if i % 2 == 0 else 0.7 + 0.08 * sin(i * 2.7)
			points.append(size / 2.0 + Vector2(cos(a), sin(a)) * size / 2.0 * r)
		draw_colored_polygon(points, fill)
		points.append(points[0])
		draw_polyline(points, INK, 6.0, true)


static func shout(parent: Node, value: String, at: Vector2, size: int, fill := YELLOW, color := RED, turn := -0.12) -> void:
	var burst := Burst.new()
	burst.fill = fill
	burst.size = Vector2(size * value.length() * 0.95, size * 2.3)
	burst.position = at - burst.size / 2.0
	burst.pivot_offset = burst.size / 2.0
	burst.rotation = turn
	parent.add_child(burst)
	var text := label(burst, value, size, color, size / 5, PAPER)
	text.size = burst.size


## The arrow that says which child is yours.
class Pointer extends Control:
	func _draw() -> void:
		var points := PackedVector2Array([Vector2(0, 0), Vector2(size.x / 2.0, size.y * 0.42), Vector2(size.x, 0),
			Vector2(size.x / 2.0, size.y), Vector2(0, 0)])
		draw_colored_polygon(points.slice(0, 4), YELLOW)
		draw_polyline(points, INK, 4.0, true)


static func you_marker(parent: Node, at: Vector2) -> void:
	var arrow := Pointer.new()
	arrow.size = Vector2(34, 30)
	arrow.position = at - Vector2(17, 30)
	parent.add_child(arrow)
	chip(parent, Rect2(at - Vector2(48, 74), Vector2(96, 38)), "KAMU", 22, YELLOW)

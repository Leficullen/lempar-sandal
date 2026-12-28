extends SceneTree
## Draws the print on the front of the children's T-shirts: the game's name in
## the menu's lettering, with a sandal flying over it. Run from the repository
## root, then build the model again with scripts/make_character.py:
##
##     godot --path client -s $PWD/scripts/make_shirt_print.gd

const OUT := "../scripts/shirt_print.png"
const SIZE := Vector2i(960, 640)  # 0.27 by 0.18 m: see make_print
const SHARP := 2  # drawn larger and shrunk, for smooth edges
const INK := Color("2a1a12")
const CREAM := Color("fff6e2")
const GOLD := Color("ffd23f")

var Signs: GDScript


func _initialize() -> void:
	Signs = load("res://scripts/art/signs.gd")
	var view := SubViewport.new()
	view.size = SIZE * SHARP
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var art := Control.new()
	art.scale = Vector2.ONE * SHARP
	view.add_child(art)
	art.draw.connect(_draw_sandal.bind(art))
	_word("LEMPAR", art, Vector2(480, 322), CREAM)
	_word("SANDAL", art, Vector2(480, 470), GOLD)
	for i in 10:
		await process_frame
	RenderingServer.force_draw(false)
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	# The edges come out mixed with black: give them back their own colour.
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.0 and c.a < 1.0:
				image.set_pixel(x, y, Color(minf(c.r / c.a, 1), minf(c.g / c.a, 1), minf(c.b / c.a, 1), c.a))
	image.fix_alpha_edges()
	image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	image.save_png(ProjectSettings.globalize_path("res://").path_join(OUT))
	quit()


## A word as on the menu's planks, without the shadow: this is ink on cloth.
func _word(text: String, art: Control, centre: Vector2, color: Color) -> void:
	var word: Control = Signs.Lettering.new(text, 104.0, color)
	word.position = centre - word.size / 2.0
	word.printed = true
	art.add_child(word)


func _draw_sandal(art: Control) -> void:
	# Three streaks behind it.
	for line in [[235, 150, 345], [195, 188, 325], [245, 226, 340]]:
		for pass_ in [[INK, 30.0], [CREAM, 14.0]]:
			var from := Vector2(line[0], line[1])
			var to := Vector2(line[2], line[1])
			art.draw_line(from, to, pass_[0], pass_[1], true)
			art.draw_circle(from, pass_[1] / 2.0, pass_[0], true, -1.0, true)
			art.draw_circle(to, pass_[1] / 2.0, pass_[0], true, -1.0, true)
	art.draw_set_transform(Vector2(540, 176), PI / 2 - 0.16, Vector2(0.46, 0.46))
	# Right half of the sole, heel to toe, as on the game's icon.
	var half := [Vector2(0, 390), Vector2(100, 372), Vector2(146, 300), Vector2(140, 180), Vector2(112, 40),
		Vector2(148, -110), Vector2(184, -230), Vector2(170, -318), Vector2(108, -376), Vector2(0, -392)]
	var corners := half.duplicate()
	for i in range(half.size() - 2, 0, -1):
		corners.append(Vector2(-half[i].x, half[i].y))
	var sole := PackedVector2Array()
	var count := corners.size()
	for i in count:  # round the corners off
		for j in 6:
			sole.append(corners[i].cubic_interpolate(corners[(i + 1) % count],
				corners[i - 1], corners[(i + 2) % count], j / 6.0))
	art.draw_colored_polygon(sole, CREAM)
	sole.append(sole[0])
	sole.append(sole[1])
	art.draw_polyline(sole, INK, 44.0, true)
	var post := Vector2(0, -232)
	for pass_ in [[INK, 100.0], [GOLD, 58.0]]:
		for side in [-1.0, 1.0]:
			var strap := PackedVector2Array()
			for i in 17:
				var t := i / 16.0
				var bend := Vector2(side * 128, -170)
				strap.append(post.lerp(bend, t).lerp(bend.lerp(Vector2(side * 126, 40), t), t))
			art.draw_polyline(strap, pass_[0], pass_[1], true)
			art.draw_circle(strap[strap.size() - 1], pass_[1] / 2.0, pass_[0], true, -1.0, true)
		art.draw_circle(post, pass_[1] / 2.0, pass_[0], true, -1.0, true)

extends SceneTree
## Draws the game's icons, loading picture and link preview with the game's own
## art. Run from the repository root:
##
##   godot --path client -s ../scripts/make_brand.gd --resolution 640x360

const INK := Color("2a1a12")
const CHALK := Color("fff6e2")

var Signs: GDScript
var Ui: GDScript


func _initialize() -> void:
	Signs = load("res://scripts/art/signs.gd")
	Ui = load("res://scripts/art/ui_style.gd")
	await _icons()
	await _splash()
	await _preview()
	quit()


func _view(size: Vector2i, transparent := false) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.transparent_bg = transparent
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	return view


func _picture(view: SubViewport) -> Image:
	for i in 10:
		await process_frame
	RenderingServer.force_draw(false)
	return view.get_texture().get_image()


## A sandal jepit on the chalk circle. Drawn at twice the size and shrunk, for
## smooth edges. It fills the square, so that phones may round the corners.
func _icons() -> void:
	var view := _view(Vector2i(1024, 1024))
	var art := Control.new()
	view.add_child(art)
	art.draw.connect(_draw_icon.bind(art))
	var full: Image = await _picture(view)
	for target in [["res://icon.png", 512], ["res://web/icon-512.png", 512], ["res://web/icon-192.png", 192]]:
		var out: Image = full.duplicate()
		out.resize(target[1], target[1], Image.INTERPOLATE_LANCZOS)
		out.convert(Image.FORMAT_RGB8)
		out.save_png(target[0])
	view.queue_free()


func _draw_icon(art: Control) -> void:
	art.draw_rect(Rect2(0, 0, 1024, 1024), Color("c4412f"))
	art.draw_arc(Vector2(512, 512), 350, 0, TAU, 96, CHALK, 44.0, true)
	art.draw_set_transform(Vector2(512, 512), 0.55)
	# Right half of the sole, heel to toe, on a sandal 780 long.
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
	var shadow := PackedVector2Array()
	for p in sole:
		shadow.append(p + Vector2(34, 30))
	art.draw_colored_polygon(shadow, Color(0.1, 0.04, 0.02, 0.4))
	art.draw_colored_polygon(sole, Color("ffd23f"))
	sole.append(sole[0])
	art.draw_polyline(sole, INK, 30.0, true)
	var post := Vector2(0, -232)
	for side in [-1.0, 1.0]:
		var strap := PackedVector2Array()
		for i in 17:
			var t := i / 16.0
			var bend := Vector2(side * 128, -170)
			strap.append(post.lerp(bend, t).lerp(bend.lerp(Vector2(side * 126, 40), t), t))
		for pass_ in [[INK, 82.0], [Color("2f6fd1"), 54.0]]:
			art.draw_polyline(strap, pass_[0], pass_[1], true)
			art.draw_circle(strap[strap.size() - 1], pass_[1] / 2.0, pass_[0], true, -1.0, true)
	art.draw_circle(post, 44, INK, true, -1.0, true)
	art.draw_circle(post, 30, Color("2f6fd1"), true, -1.0, true)


## The name on its two planks, shown while the game loads.
func _splash() -> void:
	var view := _view(Vector2i(1280, 720), true)
	var art := Node2D.new()
	art.scale = Vector2.ONE * 1.3
	art.position = Vector2(286, 191)
	view.add_child(art)
	var board := Control.new()
	art.add_child(board)
	Signs.plank(board, Rect2(40, 20, 452, 112), Color("8a5a33"), -0.018, 0.0, 11)
	Signs.plank(board, Rect2(28, 128, 478, 112), Color("96633a"), 0.012, 0.0, 12)
	Signs.letters(board, "LEMPAR", Vector2(268, 76), 64)
	Signs.letters(board, "SANDAL", Vector2(268, 185), 70, Ui.YELLOW)
	Ui.sandal_icon(board, Vector2(28, 116), 118, Ui.YELLOW, Ui.RED, -0.55)
	Ui.sandal_icon(board, Vector2(514, 138), 118, Signs.CREAM, Ui.BLUE, 0.6)
	var out: Image = await _picture(view)
	out.save_png("res://splash.png")
	view.queue_free()


## The main menu as it looks, for chat apps to show beside a link.
func _preview() -> void:
	var view := _view(Vector2i(1371, 720))
	var main: Node = load("res://main.tscn").instantiate()
	view.add_child(main)
	for i in 10:
		await process_frame
	main.hud.menu.set_status("")  # a note that only desktop builds show
	main.hud.play_button.disabled = false
	main.hud.online_button.disabled = false
	for i in 90:  # until the signs have dropped into place
		await process_frame
	var out: Image = await _picture(view)
	out.resize(1200, 630, Image.INTERPOLATE_LANCZOS)
	out.convert(Image.FORMAT_RGB8)
	out.save_jpg("res://web/og.jpg", 0.86)  # small enough for chat apps

extends SceneTree
## Draws the README's banner with the game's own art: the children playing on
## the kampung field, with the title board. Run from the repository root:
##
##   godot --path client -s ../scripts/make_readme_art.gd --resolution 640x360

const SIZE := Vector2i(1600, 640)


func _initialize() -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var main: Node = load("res://main.tscn").instantiate()
	view.add_child(main)
	for i in 10:
		await process_frame
	main.hud.visible = false

	# The loading picture is the title board on nothing: trim it to the board.
	var board: Image = load("res://splash.png").get_image()
	board.decompress()
	var art := board.get_region(board.get_used_rect())
	var title := TextureRect.new()
	title.texture = ImageTexture.create_from_image(art)
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.size = Vector2(660.0, 660.0 * art.get_height() / art.get_width())
	title.position = Vector2(56, (SIZE.y - title.size.y) / 2.0 - 20)
	var layer := CanvasLayer.new()
	layer.layer = 10
	layer.add_child(title)
	view.add_child(layer)

	for i in 150:  # let the show behind the menu reach a lively moment
		await process_frame
	RenderingServer.force_draw(false)
	var out := view.get_texture().get_image()
	out.convert(Image.FORMAT_RGB8)
	out.save_jpg("res://../docs/readme/banner.jpg", 0.9)
	quit()

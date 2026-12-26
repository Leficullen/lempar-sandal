extends SceneTree
## Photographs the menu's scene at each graphics level, for the cards of
## client/scripts/graphics_screen.gd: by the sea, where they differ most. Run it again when the look changes:
##   godot --path client --rendering-driver opengl3_angle -s ../scripts/graphics_pictures.gd

const PART := Rect2i(660, 0, 600, 400)  # of a 1280 by 720 picture, dot for dot


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.hud.hide()
	main.hud.set_map("nelayan")
	main._dress_menu()
	# The same moment in all of them.
	var stage: Node = main.stage
	stage._time = 1.75
	stage._process(0.0)
	stage.set_process(false)
	for kid in stage._kids:
		kid.set_process(false)
		kid.player.seek(0.45, true)
		kid.player.pause()
	DirAccess.make_dir_absolute("res://pictures")
	for level in main.quality.LEVELS.size():
		main.quality.level = level
		main.quality.apply()
		for f in 30:
			await process_frame
			RenderingServer.force_draw(false)
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.get_region(PART).save_jpg("res://pictures/graphics_%s.jpg" % main.quality.LEVELS[level].to_lower(), 0.9)
	quit()

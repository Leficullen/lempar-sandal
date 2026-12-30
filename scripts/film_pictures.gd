extends SceneTree
## Paints the two pictures client/web/film.js throws across the page when the title gives
## way to the menu: a sandal, and the film's PLAK!
##   godot --path client --rendering-driver opengl3_angle -s ../scripts/film_pictures.gd

const Fx := preload("res://../docs/intro/film/fx.gd")


func _initialize() -> void:
	await process_frame
	var word := Fx.Word.new("PLAK!", 170.0, Color("ffd23f"), true)
	await _save(word, "plak", Vector2i(1300, 560))
	await _save(_sandal(), "sandal", Vector2i(900, 900))
	quit()


## The game's own, from above, toes up.
func _sandal() -> Node3D:
	var all := Node3D.new()
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("cdbfe0")
	world.environment.ambient_light_energy = 0.75
	all.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, -52, 0)
	sun.light_color = Color("ffe2c0")
	sun.light_energy = 1.05
	all.add_child(sun)
	var spot := Node3D.new()
	all.add_child(spot)
	spot.rotation.y = PI / 2
	load("res://scripts/looks.gd").make_sandal(spot, 0)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.5
	camera.position = Vector3(0, 1, 0.5)
	camera.rotation.x = -atan2(1.0, 0.5)
	all.add_child(camera)
	return all


func _save(what: Node, name: String, size: Vector2i) -> void:
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.msaa_2d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(what)
	view.own_world_3d = true
	if what is Control:
		what.position = (Vector2(size) - what.size) / 2.0
	for i in 4:
		await process_frame
	var shot := view.get_texture().get_image()
	shot = shot.get_region(shot.get_used_rect())
	shot.save_webp("res://web/%s.webp" % name, true, 0.9)

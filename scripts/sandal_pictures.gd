extends SceneTree
## Photographs the sandals a player can choose, side by side, for the board of
## client/scripts/child_screen.gd. Run it again when Looks.SANDALS or the model
## changes:
##   godot --path client --rendering-driver opengl3_angle -s ../scripts/sandal_pictures.gd

const EACH := Vector2i(150, 200)
const SHARP := 4  # photographed larger and shrunk, for smooth edges


func _initialize() -> void:
	await process_frame
	var looks: GDScript = load("res://scripts/looks.gd")
	var view := SubViewport.new()
	view.size = Vector2i(EACH.x * looks.SANDALS.size(), EACH.y) * SHARP
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("cdbfe0")
	world.environment.ambient_light_energy = 0.75
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, -52, 0)
	sun.light_color = Color("ffe2c0")
	sun.light_energy = 1.05
	view.add_child(sun)
	var wide := 0.5 * EACH.x / EACH.y  # metres to each picture, half a metre high
	for i in looks.SANDALS.size():
		var spot := Node3D.new()
		view.add_child(spot)
		spot.position.x = (i - (looks.SANDALS.size() - 1) / 2.0) * wide
		spot.rotation.y = PI / 2 - 0.42  # toes up, leaning
		looks.make_sandal(spot, i)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.5
	view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2, 0.0), Vector3.ZERO, Vector3.FORWARD)
	camera.make_current()
	for f in 6:
		await process_frame
	RenderingServer.force_draw(false)
	var shot := view.get_texture().get_image()
	shot.convert(Image.FORMAT_RGBA8)
	shot.resize(shot.get_width() / SHARP, shot.get_height() / SHARP, Image.INTERPOLATE_LANCZOS)
	shot.save_png("res://pictures/sandals.png")
	quit()

extends Node
## Paints a field's ground once into a picture, which is far less work to show
## than to make again for every dot of every frame. Until the picture is there
## the ground is drawn the long way, and looks the same.

const PAINTER := preload("res://shaders/ground_painter.gdshader")
const EDGE := 2.0  # metres past the field; only grass from there on
const NUMBERS := ["half_size", "line_x", "ring", "paved"]
const COLOURS := ["earth_dark", "earth_light", "grass_dark", "grass_light", "chalk"]
const WIDEST := 3072  # dots across, for a big field: more would be a long wait
const KEPT := 2  # pictures: the menu's field and the match's

static var _pictures := {}  # what is on it -> the picture, the last used at the end


## Gives `ground` a picture with so many dots to a metre, or takes it away with 0.
func lay(ground: MeshInstance3D, dots: float) -> void:
	var look: ShaderMaterial = ground.material_override
	if look.shader != Field.GROUND:
		dots = 0.0  # the lounge's boards, or Mantap's moving light
	if dots == 0.0:
		ground.remove_meta("picture")
		look.set_shader_parameter("painted_area", Vector4.ZERO)
		return
	var half: Vector2 = look.get_shader_parameter("half_size") + Vector2.ONE * EDGE
	var area := Vector4(-half.x, -half.y, half.x * 2.0, half.y * 2.0)
	var brush := ShaderMaterial.new()
	brush.shader = PAINTER
	brush.set_shader_parameter("painted_area", area)
	dots = minf(dots, WIDEST / area.z)
	var size := Vector2i(area.z * dots, area.w * dots)
	var key := str(size)
	for name: String in NUMBERS + COLOURS:
		var value = look.get_shader_parameter(name)
		key += " " + str(value)
		if name in COLOURS:
			if value == null:  # the shader's own
				value = RenderingServer.shader_get_parameter_default(look.shader.get_rid(), name)
			value = Vector3(value.r, value.g, value.b)
		if value != null:
			brush.set_shader_parameter(name, value)
	if ground.get_meta("picture", "") == key:
		return  # there, or being painted
	ground.set_meta("picture", key)
	if not _pictures.has(key):
		var picture := await _paint(brush, size)
		_pictures[key] = picture
		if not is_instance_valid(ground) or ground.get_meta("picture", "") != key:
			return
	var picture: Texture2D = _pictures[key]
	_pictures.erase(key)
	_pictures[key] = picture
	while _pictures.size() > KEPT:
		_pictures.erase(_pictures.keys()[0])
	look.set_shader_parameter("painted", picture)
	look.set_shader_parameter("painted_area", area)


func _paint(brush: ShaderMaterial, size: Vector2i) -> Texture2D:
	var view := SubViewport.new()
	view.size = size
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas := ColorRect.new()
	canvas.size = size
	canvas.material = brush
	view.add_child(canvas)
	add_child(view)
	await RenderingServer.frame_post_draw
	# Smaller copies of it keep the far side from shimmering.
	var image := view.get_texture().get_image()
	view.queue_free()
	image.convert(Image.FORMAT_RGB8)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

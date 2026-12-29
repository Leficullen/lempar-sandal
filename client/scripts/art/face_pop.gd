extends Control
## For the big moments, a small board slides in from the left with your own
## child's face on it, pulling the right expression, and a word to go with it.
## It stays at the edge, clear of the sandal.

const Signs := preload("res://scripts/art/signs.gd")
const Kid := preload("res://scripts/kid.gd")
const SIZE := Vector2(172, 196)
const LEFT := 18.0
const STAY := 1.5  # seconds
const HEAD := 0.13  # from the head bone to the middle of the face

var _board := Control.new()
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _face := TextureRect.new()
var _word: Control
var _kid: Kid
var _worn := []  # what _kid was made from
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_studio()
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.size = SIZE
	_board.pivot_offset = SIZE / 2.0
	add_child(_board)
	var painted := Signs.scenery("pop", Rect2(Vector2.ZERO, SIZE))
	_board.add_child(Signs.Painted.new(painted, Rect2(Vector2.ZERO, SIZE).grow(14)))
	_face.texture = _view.get_texture()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.position = Vector2(8, 4)
	_face.size = Vector2(156, 156)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blend := CanvasItemMaterial.new()  # as a viewport stores transparency
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_face.material = blend
	_board.add_child(_face)
	_board.hide()


## A little room of its own, where the child is looked at from close up.
func _build_studio() -> void:
	_view.size = Vector2i(312, 312)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_CLEAR_COLOR
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("cdbfe0")
	sky.ambient_light_energy = 0.4
	var world := WorldEnvironment.new()
	world.environment = sky
	_view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 70, 0)
	sun.light_color = Color("ffd19a")
	sun.light_energy = 0.8
	_view.add_child(sun)
	_camera.fov = 20.0
	_view.add_child(_camera)


## Makes ready your child: [team, slot, place, how they are dressed]. Done as a
## match begins, so that nothing stutters later.
func dress(as_what: Array) -> void:
	if as_what == _worn and is_instance_valid(_kid):
		return
	_worn = as_what.duplicate(true)
	if is_instance_valid(_kid):
		_kid.queue_free()
	_kid = Kid.new()
	_kid.setup(as_what[0], as_what[1], as_what[2], -1, as_what[3])
	_view.add_child(_kid)
	_kid.set_process(false)
	_kid.player.play("idle")
	_kid.player.seek(0.0, true)
	_kid.player.pause()


func pop(mood: String, word: String) -> void:
	if not is_instance_valid(_kid):
		return
	_kid._wear(mood)
	var head: Vector3 = _kid.skeleton.global_transform \
		* _kid.skeleton.get_bone_global_pose(_kid.skeleton.find_bone("head")).origin
	var middle := head + Vector3.UP * HEAD
	_camera.position = middle + Vector3(1.35, 0.06, 0.45)  # a little to one side
	_camera.look_at(middle)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _word:
		_word.queue_free()
	_word = Signs.title(_board, word, Vector2(SIZE.x / 2.0, 172), minf(30.0, 150.0 / maxf(word.length(), 1) * 1.15),
		Signs.CREAM)
	if _tween:
		_tween.kill()
	var at := Vector2(LEFT, size.y * 0.34 - SIZE.y / 2.0 + 20.0)
	_board.show()
	_board.position = Vector2(-SIZE.x - 40.0, at.y)
	_board.rotation = -0.14
	_tween = create_tween()
	_tween.tween_property(_board, "position", at, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_board, "rotation", 0.035, 0.24)
	_tween.tween_interval(STAY)
	_tween.tween_property(_board, "position:x", -SIZE.x - 40.0, 0.2).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_IN)
	_tween.tween_callback(_board.hide)


func put_away() -> void:
	if _tween:
		_tween.kill()
	_board.hide()

extends Node
## How much of the 3D picture is drawn. "Otomatis" starts with all of it and
## steps down while the frame rate stays low; "Bagus" and "Ringan" hold still.
## Menus and words are always drawn sharp.

signal changed

const SETTINGS := "user://graphics.cfg"
const NAMES := ["OTOMATIS", "BAGUS", "RINGAN"]
const AUTO := 0
const LIGHTEST := 2
# For each level, from everything to the least.
const SHARPNESS := [1.0, 0.75, 0.6]
const SHADOW_SIZE := [4096, 2048, 1024]
const MOST_DOTS := 2560.0 * 1440.0  # of 3D: a big dense screen has far more than it needs
const SLOW := 45.0  # frames a second
const JUDGED := 3.0  # seconds at a time; two slow ones in a row count

var choice := AUTO
var level := 0
var phone := false
var scene: Node  # whose 3D this looks after
var sun: DirectionalLight3D
var watching := false  # a match is on screen, so the frame rate means something

var _time := 0.0
var _frames := 0
var _slow := 0
var _settle := 5.0  # the first seconds are slow anyway


func _ready() -> void:
	var settings := ConfigFile.new()
	settings.load(SETTINGS)  # missing on the first visit
	choice = clampi(settings.get_value("graphics", "choice", AUTO), 0, NAMES.size() - 1)
	level = LIGHTEST if choice == 2 else 0
	get_viewport().size_changed.connect(apply)
	apply()


## Steps through automatic, good and light.
func cycle() -> void:
	choice = (choice + 1) % NAMES.size()
	level = LIGHTEST if choice == 2 else 0
	_start_over(2.0)
	var settings := ConfigFile.new()
	settings.set_value("graphics", "choice", choice)
	settings.save(SETTINGS)
	apply()


func apply() -> void:
	var view := get_viewport()
	var dense := DisplayServer.screen_get_scale()
	var window := Vector2(DisplayServer.window_get_size())
	# Many phones have three dots or more to a point; two are plenty.
	var sharp := minf(1.0, 2.0 / dense) if phone else 1.0
	sharp = minf(sharp, sqrt(MOST_DOTS / maxf(window.x * window.y, 1.0)))
	view.scaling_3d_scale = clampf(sharp * SHARPNESS[level], 0.4, 1.0)
	if level == LIGHTEST:
		view.msaa_3d = Viewport.MSAA_DISABLED
	elif level == 0 and not phone and dense < 2.0:  # big dots need more smoothing
		view.msaa_3d = Viewport.MSAA_4X
	else:
		view.msaa_3d = Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZE[level], true)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level == LIGHTEST \
		else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	dress()
	changed.emit()


## The part that lives on the models, to be done again for any new ones. The
## lightest level has no outlines, which without smoothing break into dots, and
## no grass.
func dress() -> void:
	var bare := level == LIGHTEST
	for thing: GeometryInstance3D in scene.find_children("*", "GeometryInstance3D", true, false):
		var materials: Array[Material] = [thing.material_override]
		if thing is MeshInstance3D and thing.mesh:
			for i in thing.mesh.get_surface_count():
				materials.append(thing.get_active_material(i))
		for material in materials:
			if material == null:
				continue
			if bare and material.next_pass:
				material.set_meta("outline", material.next_pass)
				material.next_pass = null
			elif not bare and material.has_meta("outline"):
				material.next_pass = material.get_meta("outline")
	for thing in get_tree().get_nodes_in_group("extra"):
		thing.visible = not bare


func _process(delta: float) -> void:
	if choice != AUTO or level == LIGHTEST or not watching:
		return
	if delta > 0.5:  # a tab that was away, not a slow machine
		_start_over(1.0)
		return
	if _settle > 0.0:
		_settle -= delta
		return
	_time += delta
	_frames += 1
	if _time < JUDGED:
		return
	_slow = _slow + 1 if _frames / _time < SLOW else 0
	_time = 0.0
	_frames = 0
	if _slow >= 2:
		level += 1
		_start_over(2.0)
		apply()


func _start_over(settle: float) -> void:
	_time = 0.0
	_frames = 0
	_slow = 0
	_settle = settle

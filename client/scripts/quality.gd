extends Node
## How much of the 3D picture is drawn. "Otomatis" starts at "Bagus", or at
## "Sedang" on a phone, which "Bagus" makes hot, and steps down while the frame
## rate stays low; the others hold still. "Mantap" asks more than most machines
## have, so it is only ever chosen by hand. Menus and words are always drawn sharp.

signal changed

const SETTINGS := "user://graphics.cfg"
const GoldenHour := preload("res://scripts/art/golden_hour.gd")
const GroundPaint := preload("res://scripts/art/ground_paint.gd")
const AUTO := "OTOMATIS"
enum {MANTAP, BAGUS, SEDANG, RINGAN}
# For each level, from everything to the least.
const LEVELS := ["MANTAP", "BAGUS", "SEDANG", "RINGAN"]
const SHARPNESS := [1.5, 1.0, 0.75, 0.6]
const SHADOW_SIZE := [8192, 4096, 2048, 1024]
const GROUND_DOTS := [0.0, 96.0, 64.0, 48.0]  # a metre, in the picture of the ground
const OLD_CHOICES := [AUTO, "BAGUS", "RINGAN"]  # kept as numbers before there were five
const MOST_DOTS := 2560.0 * 1440.0  # of 3D: a big dense screen has far more than it needs
const MANTAP_DOTS := 1.5  # times as many
const SLOW := 45.0  # frames a second
const SLOW_PHONE := 52.0  # by touch, less than smooth shows sooner
const JUDGED := 2.0  # seconds at a time; two slow ones in a row count

var choice := AUTO
var level := BAGUS
var phone := false
var scene: Node  # whose 3D this looks after
var sun: DirectionalLight3D
var env: Environment
var place := {}  # the config of the field now standing
var watching := false  # a match is on screen, so the frame rate means something

var _time := 0.0
var _frames := 0
var _slow := 0
var _settle := 5.0  # the first seconds are slow anyway
var _golden := GoldenHour.new()
var _ground := GroundPaint.new()
var _rich := {}  # a shader -> the same with Mantap's light
var _plain := {}  # and back


func _ready() -> void:
	var settings := ConfigFile.new()
	settings.load(SETTINGS)  # missing on the first visit
	var kept = settings.get_value("graphics", "choice", AUTO)
	if kept is int:
		kept = OLD_CHOICES[clampi(kept, 0, 2)]
	choice = kept if kept in LEVELS else AUTO
	level = _level_of(choice)
	add_child(_golden)
	add_child(_ground)
	get_viewport().size_changed.connect(apply)
	apply()


func _level_of(what: String) -> int:
	if what == AUTO:
		return SEDANG if phone else BAGUS
	return LEVELS.find(what)


func choose(what: String) -> void:
	if what == choice:
		return
	choice = what
	level = _level_of(choice)
	_start_over(2.0)
	var settings := ConfigFile.new()
	settings.set_value("graphics", "choice", choice)
	settings.save(SETTINGS)
	apply()


func apply() -> void:
	var view := get_viewport()
	var dense := DisplayServer.screen_get_scale()
	var window := Vector2(DisplayServer.window_get_size())
	# Phones draw at most two dots to a point: see web/boot.js, and this for others.
	var sharp := minf(1.0, 2.0 / dense) if phone else 1.0
	var full := sqrt(MOST_DOTS / maxf(window.x * window.y, 1.0))
	if level == MANTAP:
		# Shrinks a bigger picture on large dots; small ones hide the difference.
		sharp = minf(sharp if phone else SHARPNESS[level] if dense < 2.0 else 1.0, full * sqrt(MANTAP_DOTS))
	else:
		sharp = minf(sharp, full) * SHARPNESS[level]
	view.scaling_3d_scale = clampf(sharp, 0.4, 1.5)
	if level == RINGAN:
		view.msaa_3d = Viewport.MSAA_DISABLED
	elif level <= BAGUS and not phone and dense < 2.0:  # big dots need more smoothing
		view.msaa_3d = Viewport.MSAA_4X
	else:
		view.msaa_3d = Viewport.MSAA_2X
	# Many phones take no picture larger than 4096.
	RenderingServer.directional_shadow_atlas_set_size(mini(SHADOW_SIZE[level], 4096 if phone else 8192), true)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level == RINGAN \
		else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_light()
	dress()
	changed.emit()


## Mantap's glow, darker corners and richer colours.
func _light() -> void:
	var best := level == MANTAP
	env.glow_enabled = best
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_intensity = 0.8
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.82
	env.ssao_enabled = best
	env.ssao_radius = 0.9
	env.ssao_intensity = 5.0
	env.ssao_power = 1.6
	env.adjustment_enabled = best
	env.adjustment_saturation = 1.06
	env.adjustment_contrast = 1.04
	env.adjustment_brightness = 1.03


## The same shader with or without the light only Mantap has: the parts under
## `#ifdef MANTAP`.
func _shader_for(shader: Shader) -> Shader:
	if level != MANTAP:
		return _plain.get(shader, shader)
	if shader in _plain:
		return shader
	if shader not in _rich:
		_rich[shader] = shader
		if shader.code.contains("#ifdef MANTAP"):
			var rich := Shader.new()
			rich.code = shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define MANTAP")
			_rich[shader] = rich
			_plain[rich] = shader
	return _rich[shader]


## The part that lives on the models, to be done again for any new ones. The
## lightest level has no outlines, which without smoothing break into dots, and
## no grass.
func dress() -> void:
	var bare := level == RINGAN
	if level == MANTAP and place:
		_golden.lay(place)
	else:
		_golden.clear()
	for thing: GeometryInstance3D in scene.find_children("*", "GeometryInstance3D", true, false):
		var materials: Array[Material] = [thing.material_override]
		if thing is MeshInstance3D and thing.mesh:
			for i in thing.mesh.get_surface_count():
				materials.append(thing.get_active_material(i))
		for material in materials:
			if material == null:
				continue
			if material is ShaderMaterial and material.shader:
				var wanted := _shader_for(material.shader)
				if wanted != material.shader:
					material.shader = wanted
			if bare and material.next_pass:
				material.set_meta("outline", material.next_pass)
				material.next_pass = null
			elif not bare and material.has_meta("outline"):
				material.next_pass = material.get_meta("outline")
	for ground in get_tree().get_nodes_in_group("ground"):
		if not ground.is_queued_for_deletion():
			_ground.lay(ground, minf(GROUND_DOTS[level], 64.0) if phone else GROUND_DOTS[level])
	for thing in get_tree().get_nodes_in_group("extra"):
		thing.visible = not bare


func _process(delta: float) -> void:
	if choice != AUTO or level == RINGAN or not watching:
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
	_slow = _slow + 1 if _frames / _time < (SLOW_PHONE if phone else SLOW) else 0
	_time = 0.0
	_frames = 0
	if _slow >= 2:
		level += 1
		_start_over(2.0)
		apply()


## The least there is, for this visit only: what was chosen stays saved.
func lighten() -> void:
	level = RINGAN
	apply()


## Judges nothing for a while.
func settle(seconds := 4.0) -> void:
	_start_over(seconds)


func _start_over(settle: float) -> void:
	_time = 0.0
	_frames = 0
	_slow = 0
	_settle = settle

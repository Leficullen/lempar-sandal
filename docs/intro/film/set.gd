extends SceneTree
## The film's set: the kampung, the sun and the lens, lit and shot like a film
## with the full renderer, which the game itself does not use. act_1.gd to
## act_4.gd play shots on it; look.gd takes stills.

const Props := preload("res://scripts/art/props.gd")
const MeshKit := preload("res://scripts/art/meshkit.gd")
const Fx := preload("res://scripts/art/sandal_fx.gd")
const Looks := preload("res://scripts/looks.gd")

const Actor := preload("actor.gd")

const SKY := """
shader_type sky;
uniform float dusk = 0.0;  // 1 for the last minutes of the sun: gold under rose under violet
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 6; i++) { v += a * noise(p); p = p * 2.03 + 7.1; a *= 0.5; }
	return v;
}
void sky() {
	vec3 d = normalize(EYEDIR);
	float up = max(d.y, 0.0);
	float near = max(dot(d, LIGHT0_DIRECTION), 0.0);
	vec3 low = mix(vec3(0.72, 0.20, 0.12), vec3(1.0, 0.42, 0.10), pow(near, 3.0));
	vec3 c = mix(low, vec3(0.42, 0.13, 0.20), smoothstep(0.02, 0.30, up));
	c = mix(c, vec3(0.09, 0.07, 0.20), smoothstep(0.20, 0.75, up));
	vec3 late = mix(vec3(0.95, 0.30, 0.13), vec3(1.05, 0.46, 0.08), pow(near, 2.0));
	late = mix(late, vec3(0.86, 0.20, 0.24), smoothstep(0.05, 0.26, up));
	late = mix(late, vec3(0.46, 0.13, 0.36), smoothstep(0.20, 0.44, up));
	late = mix(late, vec3(0.13, 0.08, 0.30), smoothstep(0.40, 0.80, up));
	c = mix(c, late, dusk);
	// Long cumulus banks, lit from below by the sun.
	vec2 p = d.xz / (up + 0.16);
	float n = fbm(p * vec2(1.1, 1.1) + vec2(3.0, 1.0));
	float n2 = fbm(p * 1.1 + vec2(3.0, 1.0) + LIGHT0_DIRECTION.xz * 0.16);
	float cloud = smoothstep(0.47, 0.62, n) * smoothstep(0.03, 0.16, up);
	float lit = clamp((n - n2) * 5.0 + 0.35, 0.0, 1.0);
	vec3 shade = mix(vec3(0.24, 0.10, 0.24), vec3(0.42, 0.14, 0.17), pow(near, 2.0));
	vec3 bright = mix(vec3(0.95, 0.40, 0.28), vec3(1.5, 0.80, 0.32), pow(near, 3.0));
	shade = mix(shade, mix(vec3(0.36, 0.10, 0.32), vec3(0.66, 0.18, 0.22), pow(near, 2.0)), dusk);
	bright = mix(bright, mix(vec3(1.10, 0.42, 0.36), vec3(1.25, 0.62, 0.20), pow(near, 2.0)), dusk);
	c = mix(c, mix(shade, bright, smoothstep(0.25, 0.75, lit)), cloud * 0.9);
	// The rim of every cloud burns where the sun is behind it.
	float rim = smoothstep(0.44, 0.50, n) * (1.0 - smoothstep(0.50, 0.585, n)) * smoothstep(0.03, 0.12, up);
	c += vec3(1.6, 0.72, 0.26) * rim * dusk * (0.25 + 1.3 * pow(near, 3.0));
	c += vec3(1.0, 0.45, 0.12) * pow(near, 14.0) * mix(0.55, 0.30, dusk);
	c += vec3(1.0, 0.70, 0.32) * pow(near, 160.0) * 1.6;
	c = mix(c, vec3(9.0, 6.2, 3.2), smoothstep(0.99905, 0.99935, near));
	COLOR = c;
}
"""

## Shading for a child: two tones with a warm edge between them, and the low sun
## catching the outline of hair and shoulders.
const TOON_LIGHT := """
void light() {
	vec4 look = looks[part];
	float facing = dot(NORMAL, LIGHT);
	float seen = mix(1.0, smoothstep(0.15, 0.85, ATTENUATION), clamp(look.z * 2.0, 0.0, 1.0));
	float edge = max(look.x * 0.45, 0.07);
	float band = smoothstep(-edge, edge, facing) * seen;
	float skin = step(0.3, look.y);
	vec3 warm = vec3(1.0, 0.30, 0.12) * band * (1.0 - band) * 1.6 * skin;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * smoothstep(-0.25, 0.35, facing)
		* smoothstep(0.1, -0.7, dot(VIEW, LIGHT)) * ATTENUATION;
	// An orange sun would turn blue cloth grey: there it only makes the blue brighter.
	float blue = smoothstep(0.02, 0.25, ALBEDO.b - ALBEDO.r) * 0.75;
	vec3 sun = mix(LIGHT_COLOR, dot(LIGHT_COLOR, vec3(0.34)) * vec3(0.70, 0.92, 1.25), blue);
	DIFFUSE_LIGHT += (vec3(band) + warm + vec3(look.y * 0.10)) * sun / PI;
	SPECULAR_LIGHT += rim * LIGHT_COLOR * vec3(1.0, 0.72, 0.45) * 0.42;
}
"""
const PROP_LIGHT := """
void light() {
	float band = smoothstep(-0.10, 0.22, dot(NORMAL, LIGHT)) * smoothstep(0.1, 0.9, ATTENUATION);
	float through = max(dot(-NORMAL, LIGHT), 0.0) * COLOR_sway * ATTENUATION * 0.7;
	DIFFUSE_LIGHT += (band + through) * LIGHT_COLOR / PI;
}
"""
const GROUND := """
shader_type spatial;
render_mode specular_disabled;
%s
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float bumps(vec2 p) {
	float h = fbm(p * 1.7) * 0.05 + fbm(p * 7.0) * 0.016 + fbm(p * 45.0 + 4.0) * 0.0032;
	vec2 c = floor(p * 23.0); vec2 q = fract(p * 23.0) - 0.5 - (vec2(hash(c), hash(c + 9.0)) - 0.5) * 0.5;
	h += step(0.80, hash(c + 2.0)) * smoothstep(0.24, 0.0, length(q)) * 0.010;
	float r = length(p + (vec2(noise(p * 2.2), noise(p * 2.2 + 40.0)) - 0.5) * 0.09);
	h -= smoothstep(0.045, 0.0, abs(r - ring)) * 0.020;            // scratched with a stick
	h += smoothstep(0.05, 0.0, abs(abs(r - ring) - 0.065)) * 0.010;  // and the earth it threw up
	return h;
}
void fragment() {
	vec2 p = world.xz;
	vec3 c = ground_at(p);
	c *= 0.93 + 0.14 * fbm(p * 13.0);
	c *= mix(0.93, 1.05, noise(p * 70.0));
	float r = length(p + (vec2(noise(p * 2.2), noise(p * 2.2 + 40.0)) - 0.5) * 0.09);
	c = mix(c, earth_light * 1.15, smoothstep(0.06, 0.0, abs(abs(r - ring) - 0.065)) * 0.55);
	c = mix(c, earth_dark * 0.62, smoothstep(0.04, 0.012, abs(r - ring)) * 0.75);
	ALBEDO = c * vec3(0.98, 0.80, 0.66);
	float e = 0.004 + 0.002 * length(VERTEX);
	float far = smoothstep(16.0, 4.0, length(VERTEX));
	float h = bumps(p);
	vec3 n = normalize(vec3(-(bumps(p + vec2(e, 0)) - h) / e * far, 1.0, -(bumps(p + vec2(0, e)) - h) / e * far));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
void light() {
	// Low sun over level ground: lift it, but keep every bump's shade.
	float lit = smoothstep(-0.05, 0.62, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += lit * smoothstep(0.05, 0.95, ATTENUATION) * LIGHT_COLOR / PI * 0.92;
}
"""


var view := SubViewport.new()
var stage := Node3D.new()
var camera := Camera3D.new()
var lens := CameraAttributesPractical.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
var fill := DirectionalLight3D.new()
var heavens := ShaderMaterial.new()
var toon: Shader
var outline: Shader
var cast_line: Shader
var prop: Shader


## Builds it all, for pictures this wide. Needs one frame to have passed.
var mown := []  # [where, how wide]: no grass there, in front of the camera

func _build(width: int, fine := 2.0) -> void:
	view.size = Vector2i(width, width * 9 / 16)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = fine  # drawn larger, then brought down: clean lines
	view.mesh_lod_threshold = 0.0
	view.positional_shadow_atlas_size = 4096
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH, true)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)
	RenderingServer.environment_set_volumetric_fog_volume_size(160, 128)
	_shaders()
	_light()
	_yard()
	_vignette()


## The game's own shaders with the film's lighting in place of the game's.
func _shaders() -> void:
	var read := func(name: String) -> String: return FileAccess.get_file_as_string("res://shaders/%s.gdshader" % name)
	var no_light := func(code: String) -> String: return code.substr(0, code.find("void light()"))
	toon = Shader.new()
	toon.code = (no_light.call(read.call("toon")) + TOON_LIGHT).replace("uniform sampler2D overlay : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;",
		"uniform sampler2D overlay : hint_default_transparent, filter_linear, repeat_disable;").replace("color.rgb = mix(color.rgb, paint.rgb, paint.a);",
		"color.rgb = mix(color.rgb, pow(paint.rgb / max(paint.a, 0.001), vec3(2.2)), paint.a);")  # face.gd's picture has its colours multiplied by how solid they are
	# The wind by the film's clock, not the computer's: a cut is drawn in several goes.
	RenderingServer.global_shader_parameter_add("breeze", RenderingServer.GLOBAL_VAR_TYPE_VEC2, Vector2.ZERO)
	prop = Shader.new()
	prop.code = (no_light.call(read.call("prop")).replace("void vertex() {", "varying float COLOR_sway;\nvoid vertex() {\n\tCOLOR_sway = step(0.02, COLOR.a);")
		.replace("uniform float sway_amount", "global uniform vec2 breeze;\nuniform float sway_amount").replace("TIME * 1.7 + ", "").replace("sin(phase)", "sin(phase + breeze.x)").replace("cos(phase * 0.8)", "cos(phase * 0.8 + breeze.y)")
		.replace("ALBEDO = COLOR.rgb;", "ALBEDO = pow(COLOR.rgb, vec3(2.2));") + PROP_LIGHT)
	# A line that stays thin up close.
	outline = Shader.new()
	outline.code = read.call("outline").replace("VERTEX += NORMAL * width;",
		"VERTEX += NORMAL * min(width, 0.0016 * length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));").replace("vec3(0.09, 0.045, 0.035)", "vec3(0.012, 0.005, 0.006)")
	cast_line = Shader.new()
	cast_line.code = read.call("child_outline").replace("VERTEX += NORMAL * widths[part];",
		"VERTEX += NORMAL * min(widths[part], 0.0015 * length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));").replace("vec3(0.09, 0.045, 0.035)", "vec3(0.016, 0.006, 0.007)")


## Gives everything under `node` the film's shaders, and shadows.
func _film(node: Node) -> void:
	for mesh: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		var mat := mesh.material_override as ShaderMaterial
		while mat:
			var path := mat.shader.resource_path
			if path.ends_with("child_outline.gdshader"):
				mat.shader = cast_line
			elif path.ends_with("outline.gdshader"):
				mat.shader = outline
			elif path.ends_with("toon.gdshader"):
				mat.shader = toon
			elif path.ends_with("prop.gdshader"):
				mat.shader = prop
			mat = mat.next_pass as ShaderMaterial


func _light() -> void:
	var world := WorldEnvironment.new()
	var sky := Sky.new()
	heavens.shader = Shader.new()
	heavens.shader.code = SKY
	sky.sky_material = heavens
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a6a9a")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.35
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 2.6
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color("ffd2a8")
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_ambient_inject = 0.15
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.12
	world.environment = env
	view.add_child(world)
	sun.light_color = Color("ffa65c")
	sun.light_energy = 2.5
	sun.light_angular_distance = 0.7
	sun.light_volumetric_fog_energy = 0.7
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 34.0
	sun.directional_shadow_split_1 = 0.12
	view.add_child(sun)
	_sun_from(Vector3(-0.90, 0.27, -0.30))
	fill.light_color = Color("8d9be0")
	fill.light_energy = 0.0
	fill.light_volumetric_fog_energy = 0.0
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	view.add_child(fill)
	lens.dof_blur_amount = 0.09
	camera.attributes = lens
	camera.near = 0.02
	view.add_child(camera)
	camera.make_current()


## Darker corners, over the picture.
func _vignette() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type canvas_item;
void fragment() { COLOR = vec4(0.05, 0.01, 0.04, smoothstep(0.42, 0.98, length((UV - 0.5) * vec2(1.25, 1.05))) * 0.72); }"""
	shade.material = mat
	var layer := CanvasLayer.new()
	layer.add_child(shade)
	view.add_child(layer)


func _sun_from(where: Vector3) -> void:
	sun.basis = Basis.looking_at(-where.normalized())


func _yard() -> void:
	var field := Field.new()
	view.add_child(field)
	field.build({"fieldHalfW": 10.0, "fieldHalfH": 5.6, "lineX": 60.0, "buildReach": 1.25,
		"obstacles": [{"kind": "tong", "x": 5.6, "z": -3.6}, {"kind": "bangku", "x": -4.4, "z": -5.0}]})
	var pattern := FileAccess.get_file_as_string("res://shaders/ground_pattern.gdshaderinc").replace(
		"min(min(d, throwing), circle)", "9.0")  # no chalk: only what a stick scratched
	var ground := ShaderMaterial.new()
	ground.shader = Shader.new()
	ground.shader.code = GROUND % pattern
	ground.set_shader_parameter("half_size", Vector2(10.0, 5.6))
	ground.set_shader_parameter("line_x", 60.0)
	ground.set_shader_parameter("ring", 0.85)
	for mesh: GeometryInstance3D in field.find_children("*", "GeometryInstance3D", true, false):
		if mesh.is_in_group("ground"):
			mesh.material_override = ground
		else:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Pebbles, tufts and dead leaves for the camera on the ground to look past.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var s := MeshKit.new()
	var l := MeshKit.new()
	for i in 520:
		var at := Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-5.4, 6.5))
		s.xform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at)
		Props.rock(s, rng.randf_range(0.008, 0.028), Color("a98a6c").darkened(rng.randf() * 0.35))
	for i in 210:
		var at := Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-5.6, 7))
		if Vector2(at.x, at.z).length() < 2.6 and i % 9:
			continue
		var clear := mown.all(func(spot: Array) -> bool: return Vector2(at.x - spot[0].x, at.z - spot[0].z).length() > spot[1])
		var tuft := l if clear else MeshKit.new()  # grown all the same, so that the rest stays where it is
		tuft.xform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.35, 0.85)), at)
		Props.grass(tuft, rng)
	for i in 70:
		var at := Vector3(rng.randf_range(-6, 6), 0.012, rng.randf_range(-4, 5))
		l.xform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at)
		l.leaf(Vector3.ZERO, Vector3(1, 0.12, 0), Vector3.UP, rng.randf_range(0.07, 0.13), 0.035,
			[Color("a8752e"), Color("7c4a22"), Color("8f8a3a")][i % 3])
	s.node(view, 0.002)
	l.node(view, 0.0)
	_film(view)


func _stack(straps := [Color("d94a36"), Color("2a78c8"), Color("3d9a52")]) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for i in 3:
		var holder := Node3D.new()
		stage.add_child(holder)
		Props.sandal(holder, Color("e9e0cc"), straps[i], straps[i])
		holder.transform = Fx.stack_pose(i, true)
		out.append(holder)
	return out


func _loose(design: int, at: Vector3, turn: Vector3, size := 1.0) -> Node3D:
	var holder := Node3D.new()
	stage.add_child(holder)
	Looks.make_sandal(holder, design)
	holder.position = at
	holder.rotation = turn * PI / 180.0
	holder.scale = Vector3.ONE * size
	return holder


func _shoot(from: Vector3, to: Vector3, fov: float, focus: float, sharp := 0.35, roll := 0.0, blur := 0.09) -> void:
	camera.position = from
	camera.look_at(to)
	camera.rotate_object_local(Vector3.BACK, deg_to_rad(roll))
	camera.fov = fov
	lens.dof_blur_amount = blur * view.size.x * view.scaling_3d_scale / 1600.0  # the renderer blurs by the pixel
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = focus + sharp
	lens.dof_blur_far_transition = focus * 1.3
	lens.dof_blur_near_enabled = true
	lens.dof_blur_near_distance = maxf(0.05, focus - sharp)
	lens.dof_blur_near_transition = focus * 0.5


const SQUAT := {"pelvis": Vector3(0, 0.235, -0.10), "tilt": Vector3(0.30, 0, 0), "spine": Vector3(0.42, 0, 0),
	"foot_l": Vector3(0.17, 0.05, 0.03), "foot_r": Vector3(-0.17, 0.05, 0.03),
	"knee_l": Vector3(0.55, 0.45, 1.0), "knee_r": Vector3(-0.55, 0.45, 1.0),
	"toe_l": Vector3(0, 0.55, 0), "toe_r": Vector3(0, -0.55, 0)}

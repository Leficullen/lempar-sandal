extends Node3D
## What only the best graphics add to a field: thicker grass, leaves coming
## down, birds, dust and beams in the low sun, and a painted evening sky. All of
## it moves in shaders and none of it is part of the game.

const MeshKit := preload("res://scripts/art/meshkit.gd")
const Props := preload("res://scripts/art/props.gd")

const NOISE := """
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
"""
const FLAT := "shader_type spatial;\nrender_mode unshaded, shadows_disabled, fog_disabled, cull_disabled"
# In these, INSTANCE_CUSTOM is (where in its loop, size, own number, kind).
const DUST := FLAT + """, blend_add, depth_draw_never;
varying float shine;
void vertex() {
	float own = INSTANCE_CUSTOM.b * 6.283;
	vec3 at = vec3(sin(TIME * 0.21 + own) * 0.7, sin(TIME * 0.33 + own * 3.0) * 0.35, cos(TIME * 0.17 + own * 2.0) * 0.6);
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * INSTANCE_CUSTOM.g;
	shine = 0.35 + 0.65 * max(0.0, sin(TIME * 0.6 + own * 5.0));
}
void fragment() {
	ALBEDO = vec3(1.0, 0.82, 0.5);
	ALPHA = pow(max(0.0, 1.0 - length(UV - 0.5) * 2.0), 1.6) * 0.7 * shine;
}"""
const LEAF := FLAT + """;
varying vec3 tint;
void vertex() {
	float own = INSTANCE_CUSTOM.b * 6.283;
	float part = fract(INSTANCE_CUSTOM.r + TIME * 0.085);
	float down = min(part / 0.75, 1.0);  // then it lies a while
	float loose = 1.0 - smoothstep(0.94, 1.0, down);
	float a = own + down * 9.0;
	float b = sin(down * 22.0 + own) * 1.1 * loose;
	vec3 v = VERTEX * INSTANCE_CUSTOM.g * smoothstep(0.0, 0.04, part) * (1.0 - smoothstep(0.94, 1.0, part));
	v = vec3(v.x, v.y * cos(b) - v.z * sin(b), v.y * sin(b) + v.z * cos(b));
	v = vec3(v.x * cos(a) - v.z * sin(a), v.y, v.x * sin(a) + v.z * cos(a));
	v += vec3(down * 1.8 + sin(down * 14.0 + own) * 0.35, 0.03 + (1.0 - down) * 3.2, cos(down * 11.0 + own) * 0.3);
	VERTEX = v;
	tint = INSTANCE_CUSTOM.a < 0.33 ? vec3(0.50, 0.61, 0.23) : INSTANCE_CUSTOM.a < 0.66 ? vec3(0.85, 0.65, 0.23) : vec3(0.73, 0.41, 0.18);
}
void fragment() { ALBEDO = tint; }"""
# Birds cross behind the field, never over the play.
const BIRD := FLAT + """;
uniform vec3 color : source_color;
uniform float reach = 30.0;
void vertex() {
	float own = INSTANCE_CUSTOM.b * 6.283;
	float beat = sin(TIME * 7.0 + own) * smoothstep(-0.3, 0.4, sin(TIME * 0.7 + own));  // flaps, then glides
	VERTEX.y += abs(VERTEX.z) * (0.18 + 0.55 * beat);
	VERTEX.x += (fract(INSTANCE_CUSTOM.r + TIME * 0.022) - 0.5) * 2.0 * reach;
	VERTEX.y += sin(TIME * 0.5 + own) * 0.3;
}
void fragment() { ALBEDO = color; }"""
const BEAM := FLAT + """, blend_add, depth_draw_never;
void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.74, 0.42);
	ALPHA = smoothstep(0.0, 0.7, across) * smoothstep(1.0, 0.45, UV.y) * smoothstep(0.0, 0.25, UV.y) * 0.11;
}"""
const SKY := "shader_type spatial;\nrender_mode unshaded, fog_disabled, shadows_disabled;\n" + NOISE + """
void fragment() {
	float up = 1.0 - UV.y;
	vec3 c = mix(vec3(1.0, 0.66, 0.36), vec3(0.98, 0.52, 0.40), smoothstep(0.25, 0.42, up));
	c = mix(c, vec3(0.55, 0.44, 0.62), smoothstep(0.38, 0.75, up));
	vec2 p = vec2(UV.x * 26.0 + TIME * 0.05, up * 26.0);
	float n = noise(p * vec2(0.5, 1.2)) * 0.6 + noise(p * vec2(1.3, 2.6)) * 0.4;
	c = mix(c, vec3(1.0, 0.84, 0.62), smoothstep(0.60, 0.63, n) * 0.75);
	c = mix(c, vec3(1.0, 0.93, 0.76), smoothstep(0.69, 0.72, n) * 0.8);
	float d = length((UV - vec2(0.448, 0.728)) * vec2(3.16, 1.0));  // from the sun
	c += vec3(1.0, 0.65, 0.3) * exp(-d * 9.0) * 0.6;
	c = mix(c, vec3(1.0, 0.95, 0.78), smoothstep(0.056, 0.050, d));
	ALBEDO = c;
}"""

var _laid := ""  # what this was last laid for


func clear() -> void:
	_laid = ""
	for child in get_children():
		child.queue_free()


## Dresses the field built from this config, unless that is already done.
func lay(cfg: Dictionary) -> void:
	var map: String = cfg.get("map", "kampung")
	var key := str([map, cfg.fieldHalfW, cfg.fieldHalfH, cfg.obstacles])
	if key == _laid:
		return
	clear()
	_laid = key
	var w: float = cfg.fieldHalfW
	var h: float = cfg.fieldHalfH
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_dust(w, h, rng)
	if map == "stulo":  # indoors
		return
	_sky(h)
	_grass(w, h, map, rng)
	_birds(h, Color("fff6e6") if map == "nelayan" else Color("4a3a3c"), rng)
	if map != "nelayan":
		_beams(w, h, rng)
		_leaves(cfg.obstacles, rng)


func _material(code: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = code
	return mat


func _show(node: GeometryInstance3D, mat: Material) -> void:
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## The mesh once at each place, moved by its shader within `room` of there.
func _scatter(mesh: Mesh, mat: Material, spots: Array, sizes := Vector2.ZERO, room := Vector3.ZERO, rng: RandomNumberGenerator = null) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = rng != null
	many.mesh = mesh
	many.instance_count = spots.size()
	var around := AABB()
	for i in spots.size():
		var at: Transform3D = spots[i]
		many.set_instance_transform(i, at)
		if rng:
			many.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(sizes.x, sizes.y), rng.randf(), rng.randf()))
		around = AABB(at.origin, Vector3.ZERO) if i == 0 else around.expand(at.origin)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	if rng:
		node.custom_aabb = AABB(around.position - room, around.size + room * 2.0)
	_show(node, mat)


func _dust(w: float, h: float, rng: RandomNumberGenerator) -> void:
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE
	var spots := []
	for i in int(w * h * 0.7):
		spots.append(Transform3D(Basis(), Vector3(rng.randf_range(-w, w), rng.randf_range(0.5, 3.4), rng.randf_range(-h, h))))
	_scatter(dot, _material(DUST), spots, Vector2(0.05, 0.12), Vector3.ONE, rng)


func _grass(w: float, h: float, map: String, rng: RandomNumberGenerator) -> void:
	var area := (w * 2 + 14.0) * (h * 2 + 6.0) - w * h * 4
	for shape in 3:
		var tuft := MeshKit.new()
		Props.grass(tuft, rng)
		var spots := []
		var wanted := int(area * (0.25 if map == "nelayan" else 1.9))
		while spots.size() < wanted:
			var x := rng.randf_range(-w - 8.0, w + 8.0)
			var z := rng.randf_range(-h - 2.5, h + 4.5)
			if maxf(absf(x) - w, absf(z) - h) < 1.6:
				continue
			if z < -h - 1.3 and absf(x) < w + 1.0 and map != "kampung":  # the classrooms; the tide
				continue
			var size := rng.randf_range(0.7, 1.7)
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(
				Vector3(size, size * rng.randf_range(0.8, 1.3), size)), Vector3(x, 0, z)))
		_scatter(tuft.mesh(), MeshKit.material(0.0), spots)


## Leaves drift down from each tree on the field.
func _leaves(obstacles: Array, rng: RandomNumberGenerator) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector3(-0.5, 0, 0), Vector3(-0.2, 0.05, 0.17), Vector3(0.15, 0.05, 0.15), Vector3(0.55, -0.03, 0),
		Vector3(0.15, 0.05, -0.15), Vector3(-0.2, 0.05, -0.17)]
	for k in [0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5]:
		tool.add_vertex(rim[k])
	var spots := []
	for o in obstacles:
		if o.kind == "pohon":
			for i in 22:
				var out := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.4, 2.2)
				spots.append(Transform3D(Basis(), Vector3(o.x + out.x, 0, o.z + out.y)))
	if spots:
		_scatter(tool.commit(), _material(LEAF), spots, Vector2(0.16, 0.25), Vector3(3, 4, 3), rng)


func _birds(h: float, color: Color, rng: RandomNumberGenerator) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		for p in [Vector3(-0.14, 0, 0), Vector3(0.14, 0, 0), Vector3(0.02, 0, side * 0.5),
				Vector3(0.08, 0, side * 0.42), Vector3(-0.05, 0, side * 0.42), Vector3(-0.16, 0, side * 0.95)]:
			tool.add_vertex(p)
	for p in [Vector3(0.3, 0, 0), Vector3(-0.28, 0, 0.07), Vector3(-0.28, 0, -0.07)]:
		tool.add_vertex(p)
	var spots := []
	for i in 6:
		spots.append(Transform3D(Basis().scaled(Vector3.ONE * 0.6),
			Vector3(0, rng.randf_range(4.2, 6.0), -h - rng.randf_range(2.5, 7.0))))
	var mat := _material(BIRD)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("reach", 45.0)
	_scatter(tool.commit(), mat, spots, Vector2.ONE, Vector3(30, 2, 2), rng)


## Low sun through the trees at the far side.
func _beams(w: float, h: float, rng: RandomNumberGenerator) -> void:
	var mat := _material(BEAM)
	for i in 6:
		var beam := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(rng.randf_range(0.7, 1.7), 11.0)
		beam.mesh = quad
		beam.position = Vector3(w * (i / 5.0 * 1.4 - 0.73) + rng.randf(), 3.6, -h + 2.2 + rng.randf() * 1.2)
		beam.rotation = Vector3(-0.35, 0, 0.62)
		_show(beam, mat)


func _sky(h: float) -> void:
	var board := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(190, 60)
	board.mesh = quad
	board.position = Vector3(0, 14, -h - 53.0)
	_show(board, _material(SKY))

extends Node3D
## The film's drawn effects, in the manner of anime: impact flashes, speed lines,
## streaks behind whatever is fast, dramatic grounds behind a face, and words
## painted like the game's board. Everything is asked for anew for each picture,
## between clear() and the drawing, and depends only on the times it is given.

const Signs := preload("res://scripts/art/signs.gd")
const TEAM := {"red": Color("ff5b30"), "blue": Color("4fb0ff"), "white": Color("fff4dc"), "gold": Color("ffc93c")}

const POST := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 centre = vec2(0.5);
uniform float zoom = 0.0;
uniform vec2 drag = vec2(0.0);
uniform float split = 0.0;
uniform vec4 wash : source_color = vec4(0.0);
uniform float ink = 0.0;
uniform vec4 light : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.05, 0.02, 0.05, 1.0);
uniform float dark = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	float jitter = hash(FRAGCOORD.xy) - 0.5;
	vec3 c = vec3(0.0);
	vec2 out_of = uv - centre;
	for (int i = 0; i < 14; i++) {
		float k = (float(i) + jitter) / 13.0 - 0.5;
		vec2 p = uv - out_of * zoom * k * smoothstep(0.02, 0.45, length(out_of)) + drag * k;
		c += vec3(texture(screen, p + out_of * split).r, texture(screen, p).g, texture(screen, p - out_of * split).b);
	}
	c /= 14.0;
	c *= 1.0 - dark * smoothstep(0.15, 0.75, length(out_of));
	if (ink > 0.5) {
		float l = dot(c, vec3(0.35, 0.5, 0.15));
		float t = smoothstep(0.30, 0.36, l);
		c = mix(shade.rgb, light.rgb, ink > 1.5 ? 1.0 - t : t);
	}
	COLOR = vec4(mix(c, wash.rgb, wash.a), 1.0);
}
"""
## Lines rushing out of a point, or along one way.
const LINES := """
shader_type canvas_item;
uniform vec2 centre = vec2(0.5);
uniform float strength = 0.0;
uniform float along = 0.0;
uniform float angle = 0.0;
uniform float reach = 0.42;
uniform float tick = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void fragment() {
	vec2 p = (UV - centre) * vec2(1.7778, 1.0);
	float a = 0.0;
	if (along > 0.5) {
		vec2 q = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * p;
		float row = floor(q.y * 64.0);
		float h = hash(row + tick * 7.0);
		float where = fract(q.x * 0.30 + hash(row * 3.1) + tick * (0.23 + 0.2 * h));
		float thick = 1.0 - smoothstep(0.10, 0.5, abs(fract(q.y * 64.0) - 0.5) / (0.35 + h));
		a = step(0.72, h) * thick * smoothstep(0.0, 0.25, where) * smoothstep(0.62, 0.30, where) * smoothstep(reach * 0.45, reach * 1.1, abs(p.y));
	} else {
		float turn = atan(p.y, p.x) / 6.28318 * 110.0;
		float row = floor(turn);
		float h = hash(row + tick * 13.0);
		float far = length(p);
		float from = reach * (0.75 + 0.7 * hash(row * 5.7 + tick * 3.0));
		float width = 0.5 * smoothstep(from, from + 0.7, far) * (0.35 + 0.9 * h);
		a = step(0.42, h) * (1.0 - smoothstep(width * 0.7, width, abs(fract(turn) - 0.5))) * step(from, far);
	}
	COLOR = vec4(tint.rgb, a * strength * tint.a);
}
"""
## Colour with nothing to light it. The renderer would take it for paint, so it is made linear here.
const SOLID := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)); ALPHA = COLOR.a; }
"""
const GLOW := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 1.6; ALPHA = COLOR.a; }
"""
## Behind a face when it matters: strokes flying out of the middle, or rushing past.
const GROUND := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 deep : source_color;
uniform vec4 bright : source_color;
uniform float tick = 0.0;
uniform float rush = 0.0;
uniform float fade = 1.0;
float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.7778, 1.0);
	float v = 0.0;
	for (int i = 0; i < 3; i++) {
		float n = i == 0 ? 60.0 : i == 1 ? 130.0 : 26.0;
		float turn = rush > 0.5 ? (p.y + p.x * 0.12) * n * 0.55 : atan(p.y, p.x) / 6.28318 * n;
		float row = floor(turn);
		float h = hash(row + float(i) * 37.0 + tick * 5.0);
		float edge = 1.0 - smoothstep(0.18, 0.5, abs(fract(turn) - 0.5));
		v += h * h * edge * (i == 2 ? 0.55 : 0.75);
	}
	float far = length(p);
	v *= rush > 0.5 ? 1.0 : smoothstep(0.05, 0.60, far);
	vec3 c = mix(deep.rgb, bright.rgb, clamp(v, 0.0, 1.0));
	c += bright.rgb * smoothstep(0.55, 0.0, far) * 0.55 * (1.0 - rush);
	ALBEDO = c;
	ALPHA = fade;
}
"""
## Beams from the sun, turning slowly.
const RAYS := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strength = 0.0;
uniform float turn = 0.0;
void fragment() {
	vec2 p = UV - 0.5;
	float a = atan(p.y, p.x) + turn;
	float beam = smoothstep(0.25, 0.95, 0.5 + 0.5 * sin(a * 14.0)) * 0.7 + smoothstep(0.5, 1.0, 0.5 + 0.5 * sin(a * 9.0 + 1.3 - turn * 2.4)) * 0.5;
	float far = length(p) * 2.0;
	ALBEDO = vec3(1.0, 0.50, 0.16);
	ALPHA = beam * strength * smoothstep(1.0, 0.15, far) * smoothstep(0.02, 0.12, far);
}
"""

var camera: Camera3D
var wide := 1920.0

var _post := ColorRect.new()
var _lines := ColorRect.new()
var _paper := CanvasLayer.new()  # where the words are
var _words := {}
var _meshes := {}
var _ground := MeshInstance3D.new()
var _rays := MeshInstance3D.new()
var _paths := {}  # where hands have been


func build(view: SubViewport, eye: Camera3D) -> void:
	camera = eye
	wide = view.size.x
	for one in [[_post, POST, 0], [_lines, LINES, 3]]:
		var layer := CanvasLayer.new()
		layer.layer = one[2]
		view.add_child(layer)
		var rect: ColorRect = one[0]
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.material = _made(one[1])
		layer.add_child(rect)
	_paper.layer = 5
	view.add_child(_paper)
	for one in [[_ground, GROUND], [_rays, RAYS]]:
		var node: MeshInstance3D = one[0]
		node.mesh = QuadMesh.new()
		node.material_override = _made(one[1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	clear(0.0)


## Hidden from the renderer only: a CanvasItem that is itself hidden never draws,
## and these come and go within one picture.
static func _show(item: CanvasItem, on: bool) -> void:
	RenderingServer.canvas_item_set_visible(item.get_canvas_item(), on)


static func _made(code: String) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = Shader.new()
	out.shader.code = code
	return out


## Nothing on the picture `t` seconds in, until asked for again.
func clear(t: float) -> void:
	_show(_post, false)
	for one in [["zoom", 0.0], ["drag", Vector2.ZERO], ["split", 0.0], ["wash", Color(0, 0, 0, 0)], ["ink", 0.0], ["dark", 0.0], ["centre", Vector2(0.5, 0.5)]]:
		_post.material.set_shader_parameter(one[0], one[1])
	_show(_lines, false)
	_ground.visible = false
	_rays.visible = false
	var tick := floorf(t * 24.0)
	_lines.material.set_shader_parameter("tick", fposmod(tick, 97.0))
	_ground.material_override.set_shader_parameter("tick", fposmod(floorf(t * 15.0), 89.0))
	for word in _words.values():
		_show(word, false)
	for mesh in _meshes.values():
		(mesh.mesh as ImmediateMesh).clear_surfaces()


# ------------------------------------------------------------------ over the picture

func _ask(key: String, value: Variant) -> void:
	_show(_post, true)
	_post.material.set_shader_parameter(key, value)


## Where a place in the world is on the picture, from 0 to 1.
func on_screen(at: Vector3) -> Vector2:
	if camera.is_position_behind(at):
		return Vector2(0.5, 0.5)
	return camera.unproject_position(at) / Vector2(wide, wide * 9.0 / 16.0)


## Blurred out of `centre`, as when the camera dives.
func dive(amount: float, centre := Vector2(0.5, 0.5)) -> void:
	if amount > 0.004:
		_ask("zoom", amount)
		_ask("centre", centre)


## Blurred along, as when it is whipped round.
func whip(along: Vector2) -> void:
	if along.length() > 0.002:
		_ask("drag", along)


func wash(color: Color, amount: float) -> void:
	if amount > 0.003:
		_ask("wash", Color(color, amount))


## Colours pulled apart at the edges, for a jolt.
func split(amount: float) -> void:
	if amount > 0.0003:
		_ask("split", amount)


func gloom(amount: float, centre := Vector2(0.5, 0.5)) -> void:
	if amount > 0.01:
		_ask("dark", amount)
		_ask("centre", centre)


## The hit itself: two pictures in nothing but two colours, turned over, then a
## flash that is gone in a blink. `age` in seconds.
func hit(age: float, team := "white", strong := 1.0) -> void:
	if age < 0.0 or age > 0.25:
		return
	var i := int(age * 60.0 + 0.5)
	if i < 2:
		_ask("ink", 2.0)
		_ask("light", TEAM[team].lightened(0.55))
	elif i < 4:
		_ask("ink", 1.0)
		_ask("light", Color.WHITE)
	else:
		wash(Color("fff1d0"), 0.55 * strong * (1.0 - age / 0.16) if age < 0.16 else 0.0)
		split(0.018 * strong * (1.0 - age / 0.25))


func lines(strength: float, centre := Vector2(0.5, 0.5), reach := 0.42, color := Color.WHITE) -> void:
	_draw_lines(strength, centre, reach, color, 0.0, 0.0)


func rush(strength: float, angle := 0.0, reach := 0.42, color := Color.WHITE) -> void:
	_draw_lines(strength, Vector2(0.5, 0.5), reach, color, 1.0, angle)


func _draw_lines(strength: float, centre: Vector2, reach: float, color: Color, along: float, angle: float) -> void:
	if strength < 0.01:
		return
	_show(_lines, true)
	for one in [["strength", strength], ["centre", centre], ["reach", reach], ["tint", color], ["along", along], ["angle", angle]]:
		_lines.material.set_shader_parameter(one[0], one[1])


## A word painted across the picture: `at` from 0 to 1, `cap` the height of its
## letters as a share of the picture's, `age` seconds old and staying for `stay`.
func word(text: String, at: Vector2, age: float, cap := 0.16, color := Color("ffd23f"), turn := -0.08, stay := 0.6, burst := true) -> void:
	if not _words.has(text):  # made well before it is seen
		var made := Word.new(text, cap * wide * 9.0 / 16.0, color, burst)
		_paper.add_child(made)
		_words[text] = made
		_show(made, false)
	if age < 0.0 or age > stay + 0.12:
		return
	var w: Word = _words[text]
	_show(w, true)
	var size := 1.0
	if age < 0.05:
		size = lerpf(0.45, 1.28, age / 0.05)
	elif age < 0.13:
		size = lerpf(1.28, 1.0, (age - 0.05) / 0.08)
	size += 0.05 * age
	if age > stay:
		size *= 1.0 + (age - stay) * 3.0
	w.modulate.a = 1.0 - clampf((age - stay) / 0.12, 0.0, 1.0)
	var shake := 0.012 * exp(-age * 9.0) * wide
	w.scale = Vector2.ONE * size
	w.rotation = turn + 0.03 * sin(age * 60.0) * exp(-age * 9.0)
	w.position = at * Vector2(wide, wide * 9.0 / 16.0) - w.size / 2.0 + Vector2(sin(age * 97.0), cos(age * 83.0)) * shake


class Word extends Signs.Lettering:
	var burst := true

	func _init(text: String, height: float, color: Color, spiky: bool) -> void:
		super(text, height, color)
		burst = spiky

	func _draw() -> void:
		var strokes := _strokes()
		var thick := cap * 0.25
		var middle := size / 2.0
		if burst:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(value)
			var around := PackedVector2Array()
			var n := 26
			for i in n:
				var a := i * TAU / n
				var r := Vector2(text_width() * 0.5 + cap * 0.55, cap * 0.95) * (1.32 + rng.randf() * 0.22 if i % 2 == 0 else 0.98)
				around.append(Vector2(cos(a), sin(a)) * r)
			for one in [[1.07, Signs.INK], [1.0, Color("d8341f") if fill.b < 0.5 else Color("2467bd")], [0.88, Color("ff7a2e") if fill.b < 0.5 else Color("4a9be8")]]:
				var out := PackedVector2Array()
				for p in around:
					out.append(middle + p * one[0])
				draw_colored_polygon(out, one[1])
				out.append(out[0])
				draw_polyline(out, one[1], 2.0, true)
		draw_set_transform(Vector2(cap * 0.05, cap * 0.10))
		for s in strokes:
			_stroke(s, thick + cap * 0.22, Color(0.08, 0.03, 0.03, 0.55) if not burst else Signs.INK)
		draw_set_transform(Vector2.ZERO)
		for s in strokes:
			_stroke(s, thick + cap * 0.22, Signs.INK)
		for s in strokes:
			_stroke(s, thick + cap * 0.08, Color.WHITE)
		for s in strokes:
			_stroke(s, thick, fill)
		for s in strokes:
			var low := PackedVector2Array()
			for p in s:
				low.append(p + Vector2(0, thick * 0.22))
			_stroke(low, thick * 0.35, fill.darkened(0.18))


# ------------------------------------------------------------------ in the yard

func _sheet(name: String, code: String) -> ImmediateMesh:
	if not _meshes.has(name):
		var made := MeshInstance3D.new()
		made.mesh = ImmediateMesh.new()
		made.material_override = _made(code)
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made.extra_cull_margin = 100.0
		add_child(made)
		_meshes[name] = made
	return _meshes[name].mesh


static func _fill(mesh: ImmediateMesh, middle: Vector3, rim: Array, inner: Color, outer: Color) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rim.size():
		mesh.surface_set_color(inner)
		mesh.surface_add_vertex(middle)
		mesh.surface_set_color(outer)
		mesh.surface_add_vertex(rim[i])
		mesh.surface_set_color(outer)
		mesh.surface_add_vertex(rim[(i + 1) % rim.size()])
	mesh.surface_end()


## The spiky burst where something hits, facing the camera.
func burst(name: String, where: Vector3, age: float, size := 1.0, team := "gold", stay := 0.20) -> void:
	if age < 0.0 or age > stay:
		return
	var u := age / stay
	var grown := size * (0.55 + 0.55 * (1.0 - pow(1.0 - u, 3.0)))
	var gone := 1.0 - smoothstep(0.55, 1.0, u)
	var at := where + (camera.global_position - where).normalized() * 0.22
	var i := 0
	for one in [[1.0, Color("2a0d08")], [0.90, TEAM[team]], [0.62, Color("fff6d8")]]:
		var rim := []
		for k in 22:
			var a := k * TAU / 22.0 + 0.3 + floorf(age * 24.0) * 0.4
			var r: float = 0.40 * grown * one[0] * (0.42 if k % 2 else 0.82 + 0.45 * fposmod(k * 0.618, 1.0))
			r *= 1.0 if i == 0 else lerpf(1.0, 0.55, u)
			rim.append(at + camera.global_basis * Vector3(cos(a) * r, sin(a) * r, 0.01 * i))
		_fill(_sheet(name + str(i), SOLID), at + camera.global_basis * Vector3(0, 0, 0.01 * i), rim, Color(one[1], gone), Color(one[1], gone))
		i += 1
	# Sparks thrown out of it.
	var mesh := _sheet(name + "_sparks", GLOW)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 15:
		var a := k * 2.39996
		var way := camera.global_basis * Vector3(cos(a), sin(a), 0)
		var side := camera.global_basis * Vector3(-sin(a), cos(a), 0)
		var near := size * (0.25 + 0.75 * u) * (0.7 + 0.6 * fposmod(k * 0.38, 1.0))
		for p in [way * near + side * 0.012 * size, way * near - side * 0.012 * size, way * (near + 0.28 * size * (1.0 - u))]:
			mesh.surface_set_color(Color(1.0, 0.86, 0.5, 1.0 - u))
			mesh.surface_add_vertex(at + p)
	mesh.surface_end()


## A ring running out over the ground, or facing `up`.
func ring(name: String, where: Vector3, age: float, size := 1.0, up := Vector3.UP, color := Color("fff0d0"), stay := 0.45) -> void:
	if age < 0.0 or age > stay:
		return
	var u := age / stay
	var far := size * (1.0 - pow(1.0 - u, 2.6))
	var thick := size * 0.16 * (1.0 - u)
	var x := up.cross(Vector3(0.3, 0.1, 1)).normalized()
	var z := x.cross(up).normalized()
	var mesh := _sheet(name, GLOW)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 49:
		var a := i * TAU / 48.0
		var way := x * cos(a) + z * sin(a)
		for one in [[far, 0.75 * (1.0 - u)], [maxf(0.0, far - thick), 0.0]]:
			mesh.surface_set_color(Color(color, one[1]))
			mesh.surface_add_vertex(where + up * 0.02 + way * one[0])
	mesh.surface_end()


## Behind something thrown: a broad ribbon in the team's colour with a white
## heart. `at` gives its place at a time.
func streak(name: String, at: Callable, t: float, long := 0.16, team := "blue", thick := 0.085, bright := 1.0) -> void:
	if bright <= 0.0 or long <= 0.001:
		return
	var eye := camera.global_position
	for one in [["", 1.0, TEAM[team], 0.62], ["_heart", 0.36, Color("ffffff"), 0.85]]:
		var mesh := _sheet(name + one[0], GLOW)
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 21:
			var k := i / 20.0
			var here: Vector3 = at.call(t - long * k)
			var along: Vector3 = here - (at.call(t - long * k - 0.004) as Vector3)
			var side: Vector3 = along.cross(eye - here).normalized() * thick * one[1] * pow(1.0 - k, 0.7)
			for edge in [-1.0, 1.0]:
				mesh.surface_set_color(Color(one[2], one[3] * bright * pow(1.0 - k, 1.2)))
				mesh.surface_add_vertex(here + side * edge)
		mesh.surface_end()


## Thin lines of a team's colour drawn out behind somebody at speed.
func wake(name: String, where: Vector3, way: Vector3, team: String, bright := 0.6, long := 1.3, high := 0.42) -> void:
	if bright < 0.02:
		return
	var mesh := _sheet("wake_" + name, GLOW)
	var eye := camera.global_position
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var off := Vector3(0, high * (i / 2.5 - 1.0), 0) - way * 0.16 * fposmod(i * 0.618, 1.0)
		var from := where + off - way * 0.10
		var to := from - way * long * (0.55 + 0.45 * fposmod(i * 0.382, 1.0))
		var side: Vector3 = way.cross(eye - from).normalized() * (0.022 if i % 2 else 0.011)
		for p in [from + side, from - side, to]:
			mesh.surface_set_color(Color(TEAM[team], 0.0 if p == to else bright))
			mesh.surface_add_vertex(p)
	mesh.surface_end()


## Keeps where a hand is, once for every picture, for sweep() to draw.
func follow(name: String, hand: Vector3, shoulder: Vector3) -> void:
	if not _paths.has(name):
		_paths[name] = []
	_paths[name].push_front([hand, (hand - shoulder).normalized()])
	if _paths[name].size() > 11:
		_paths[name].pop_back()


## The air an arm has just cut through. It lies a little further off than the hand,
## so that it goes behind heads and never over a face.
func sweep(name: String, team: String, bright := 1.0, long := 0.16, count := 9) -> void:
	if not _paths.has(name) or _paths[name].size() < 3 or bright < 0.02:
		return
	var path: Array = _paths[name]
	var n := mini(count, path.size())
	var eye := camera.global_position
	for one in [["", 1.0, TEAM[team], 0.45], ["_heart", 0.35, Color.WHITE, 0.45]]:
		var mesh := _sheet("sweep_" + name + one[0], GLOW)
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in (n - 1) * 5 + 1:  # five to a picture, or it would have corners
			var i := mini(j / 5, n - 2)
			var u := j / 5.0 - i
			var k := j / float((n - 1) * 5)
			var before: Array = path[maxi(i - 1, 0)]
			var after: Array = path[mini(i + 2, path.size() - 1)]
			var at: Vector3 = path[i][0].cubic_interpolate(path[i + 1][0], before[0], after[0], u)
			var way: Vector3 = path[i][1].cubic_interpolate(path[i + 1][1], before[1], after[1], u).normalized()
			var out := at + way * long
			for p: Vector3 in [out, out - way * long * 1.5 * one[1] * (1.0 - k * 0.8)]:
				mesh.surface_set_color(Color(one[2], one[3] * bright * pow(1.0 - k, 1.1) * (1.0 if p == out else 0.15)))
				mesh.surface_add_vertex(eye + (p - eye) * 1.28)
		mesh.surface_end()


## A glint: four points that open and shut.
func glint(name: String, where: Vector3, age: float, size := 0.3, stay := 0.32) -> void:
	if age < 0.0 or age > stay:
		return
	var open := sin(PI * age / stay)
	var at := where + (camera.global_position - where).normalized() * 0.12
	var mesh := _sheet(name, GLOW)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a := i * PI / 2.0 + 0.25 + age * 1.5
		var way := camera.global_basis * Vector3(cos(a), sin(a), 0)
		var side := camera.global_basis * Vector3(-sin(a), cos(a), 0)
		for p in [way * size * open * (1.0 if i % 2 == 0 else 0.7), side * 0.07 * size * open, side * -0.07 * size * open]:
			mesh.surface_set_color(Color(1.0, 0.95, 0.75, 1.0))
			mesh.surface_add_vertex(at + p)
	mesh.surface_end()


## Threads of wind, drawn along `way` round `where`.
func wind(name: String, where: Vector3, way: Vector3, t: float, strength := 0.5, count := 9, spread := 0.6, speed := 5.0) -> void:
	if strength < 0.02:
		return
	var mesh := _sheet(name, GLOW)
	var along := way.normalized()
	var x := along.cross(Vector3.UP).normalized()
	var y := x.cross(along)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var a := i * 2.4
		var off := (x * cos(a) + y * sin(a)) * spread * (0.35 + 0.65 * fposmod(i * 0.618, 1.0))
		var u := fposmod(t * speed / 3.0 + i * 0.382, 1.0)
		var from := where + off + along * (u * 3.0 - 1.5)
		var long := 0.7 + 0.5 * fposmod(i * 0.71, 1.0)
		var side: Vector3 = along.cross(camera.global_position - from).normalized() * 0.007
		var fade := sin(PI * u) * strength
		for p in [from + along * long, from + side, from - side]:
			mesh.surface_set_color(Color(1.0, 0.95, 0.85, 0.0 if p == from + along * long else fade))
			mesh.surface_add_vertex(p)
	mesh.surface_end()


## A drawn ground behind whoever is at `where`, `behind` metres further from the camera.
func ground(where: Vector3, deep: Color, bright: Color, behind := 1.2, rushing := false, fade := 1.0) -> void:
	if fade < 0.02:
		return
	var way := (where - camera.global_position).normalized()
	var far := (where - camera.global_position).length() + behind
	_ground.visible = true
	_ground.global_transform = Transform3D(camera.global_basis * Basis.from_scale(Vector3(1.0, 1.0, 1.0)), camera.global_position - camera.global_basis.z * far * (-camera.global_basis.z).dot(way))
	var tall := 2.0 * far * tan(deg_to_rad(camera.fov / 2.0)) * 1.25
	(_ground.mesh as QuadMesh).size = Vector2(tall * 16.0 / 9.0, tall)
	_ground.force_update_transform()
	for one in [["deep", deep], ["bright", bright], ["rush", 1.0 if rushing else 0.0], ["fade", fade]]:
		_ground.material_override.set_shader_parameter(one[0], one[1])


func rays(sun_way: Vector3, t: float, strength := 0.4, size := 30.0, far := 14.0) -> void:
	if strength < 0.01:
		return
	_rays.visible = true
	_rays.global_transform = Transform3D(camera.global_basis, camera.global_position + sun_way.normalized() * far)
	_rays.force_update_transform()
	(_rays.mesh as QuadMesh).size = Vector2(size, size)
	_rays.material_override.set_shader_parameter("strength", strength)
	_rays.material_override.set_shader_parameter("turn", t * 0.22)

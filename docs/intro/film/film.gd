extends "set.gd"
## The opening film, shot by shot: see ../screenplay.md. Writes one picture for
## each frame; render.py runs this, adds the sound and makes the video.
##
##   godot --path client -s ../docs/intro/film/film.gd --rendering-method forward_plus --fixed-fps 24 \
##       --resolution 64x64 -- <folder> <shot> [width] [every nth frame] [fineness]

const E := preload("ease.gd")
const FPS := 24.0
const LENGTH := {"1": 3.2, "2": 3.0, "3": 3.4}
const HIT := 0.72  # in shot 3
const BIG := 1.4  # the sandals of the stack

## A squat with the arms on the knees, as everyone waits their turn.
const SIT := {"pelvis": Vector3(0, 0.235, -0.10), "tilt": Vector3(0.30, 0, 0), "spine": Vector3(0.38, 0, 0), "head": Vector3(-0.50, 0, 0),
	"foot_l": Vector3(0.17, 0.05, 0.03), "foot_r": Vector3(-0.17, 0.05, 0.03), "knee_l": Vector3(0.55, 0.45, 1.0), "knee_r": Vector3(-0.55, 0.45, 1.0),
	"toe_l": Vector3(0, 0.55, 0), "toe_r": Vector3(0, -0.55, 0),
	"hand_l": Vector3(0.24, 0.38, 0.32), "hand_r": Vector3(-0.24, 0.38, 0.32), "elbow_l": Vector3(1.0, -0.3, -0.6), "elbow_r": Vector3(-1.0, -0.3, -0.6),
	"fingers_l": Vector3(-0.2, -0.75, 0.6), "fingers_r": Vector3(0.2, -0.75, 0.6), "palm_l": Vector3(-0.2, -0.6, -0.7), "palm_r": Vector3(0.2, -0.6, -0.7),
	"curl_l": 0.25, "curl_r": 0.25}
const STAND := {"pelvis": Vector3(0, 0.635, 0), "tilt": Vector3.ZERO, "spine": Vector3(0.05, 0, 0), "head": Vector3.ZERO,
	"foot_l": Vector3(0.12, 0.05, 0.0), "foot_r": Vector3(-0.12, 0.05, 0.0), "knee_l": Vector3(0.2, 0.0, 1.0), "knee_r": Vector3(-0.2, 0.0, 1.0),
	"toe_l": Vector3(0, 0.3, 0), "toe_r": Vector3(0, -0.3, 0),
	"hand_l": Vector3(0.24, 0.66, 0.08), "hand_r": Vector3(-0.24, 0.66, 0.08), "elbow_l": Vector3(0.6, -0.2, -1.0), "elbow_r": Vector3(-0.6, -0.2, -1.0),
	"fingers_l": Vector3(0.1, -0.9, 0.3), "fingers_r": Vector3(-0.1, -0.9, 0.3), "palm_l": Vector3(-0.9, -0.1, 0), "palm_r": Vector3(0.9, -0.1, 0),
	"curl_l": 0.3, "curl_r": 0.3}
## Arms up in front of the face against whatever is coming.
const SHIELD := {"tilt": Vector3(0.05, 0, 0), "spine": Vector3(0.10, 0, 0), "head": Vector3(0.25, 0, 0),
	"hand_l": Vector3(0.05, 0.78, 0.30), "hand_r": Vector3(-0.05, 0.72, 0.33), "elbow_l": Vector3(0.7, -0.8, 0.3), "elbow_r": Vector3(-0.7, -0.8, 0.3),
	"fingers_l": Vector3(-0.4, 0.9, 0.1), "fingers_r": Vector3(0.4, 0.9, 0.1), "palm_l": Vector3(0.1, 0, 1), "palm_r": Vector3(-0.1, 0, 1), "curl_l": 0.1, "curl_r": 0.1}
## On their bottom, propped up on their hands.
const FALLEN := {"pelvis": Vector3(0, 0.115, -0.34), "tilt": Vector3(-0.30, 0, 0), "spine": Vector3(0.10, 0, 0), "head": Vector3(0.05, 0, 0),
	"foot_l": Vector3(0.20, 0.06, 0.10), "foot_r": Vector3(-0.16, 0.06, 0.22), "knee_l": Vector3(0.5, 1.0, 0.4), "knee_r": Vector3(-0.4, 1.0, 0.4),
	"toe_l": Vector3(-0.25, 0.4, 0), "toe_r": Vector3(-0.35, -0.4, 0),
	"hand_l": Vector3(0.27, 0.05, -0.62), "hand_r": Vector3(-0.27, 0.05, -0.62), "elbow_l": Vector3(0.8, 0.2, -0.6), "elbow_r": Vector3(-0.8, 0.2, -0.6),
	"fingers_l": Vector3(0.5, -0.1, -0.8), "fingers_r": Vector3(-0.5, -0.1, -0.8), "palm_l": Vector3(0, -1, 0), "palm_r": Vector3(0, -1, 0), "curl_l": 0.05, "curl_r": 0.05}
## Fists up beside the ears.
const HOORAY := {"spine": Vector3(0.12, 0, 0), "head": Vector3(-0.32, 0, 0),
	"hand_l": Vector3(0.23, 0.80, 0.16), "hand_r": Vector3(-0.23, 0.80, 0.16), "elbow_l": Vector3(0.8, -0.8, 0.2), "elbow_r": Vector3(-0.8, -0.8, 0.2),
	"fingers_l": Vector3(0, 1, 0.1), "fingers_r": Vector3(0, 1, 0.1), "palm_l": Vector3(-1, 0, 0.2), "palm_r": Vector3(1, 0, 0.2), "curl_l": 1.0, "curl_r": 1.0}

const PUFF := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float fade = 0.0;
uniform float own = 0.0;
uniform vec3 tint : source_color = vec3(0.86, 0.50, 0.27);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV - 0.5;
	float n = noise(p * 5.0 + own * 17.0) * 0.6 + noise(p * 11.0 + own * 31.0) * 0.4;
	float body = smoothstep(0.5, 0.16, length(p) + (n - 0.5) * 0.34);
	ALBEDO = tint * mix(0.62, 1.30, smoothstep(0.25, -0.35, p.y * 0.8 + p.x * 0.5 + (n - 0.5) * 0.4));
	ALPHA = body * fade;
}
"""
const STREAK := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
void fragment() { ALBEDO = COLOR.rgb; ALPHA = COLOR.a; }
"""

var actors := {}
var things := {}
var puffs: Array[MeshInstance3D] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var shot := args[1]
	var every := int(args[3]) if args.size() > 3 else 1
	await process_frame  # until then nothing has a place in the world
	_build(int(args[2]) if args.size() > 2 else 1920, float(args[4]) if args.size() > 4 else 2.0)
	view.add_child(stage)
	call("set_" + shot)
	_film(stage)
	var play := Callable(self, "shot_" + shot)
	# Drawn by hand: macOS stops drawing a window that others cover, and then
	# waiting for the next picture never ends.
	RenderingServer.render_loop_enabled = false
	for i in 20:  # let the haze settle
		play.call(0.0)
		await process_frame
		RenderingServer.force_draw(false, 1.0 / FPS)
	for i in range(0, roundi(LENGTH[shot] * FPS), every):
		play.call(i / FPS)
		await process_frame  # the children take their poses
		RenderingServer.force_draw(false, 1.0 / FPS)
		view.get_texture().get_image().save_png(args[0].path_join("%s_%03d.png" % [shot, i / every]))
	quit()


# ------------------------------------------------------------------ helpers

func _cast(who: String, at: Vector3, yaw: float) -> void:
	var kid := Actor.new()
	stage.add_child(kid)
	kid.cast(who, at, yaw)
	actors[who] = kid


func _act(who: String, pose: Dictionary, mood: String, lift := 0.0) -> void:
	var kid: Actor = actors[who]
	kid.play("idle", 0.2)
	if lift != 0.0:
		pose = pose.duplicate()
		for key in ["pelvis", "hand_l", "hand_r"]:
			pose[key] += Vector3(0, lift, 0)
	kid.puppet.pose = pose
	kid.face(mood)


static func _sit(more: Dictionary) -> Dictionary:
	return SIT.merged(more, true)


static func _with(pose: Dictionary, more: Dictionary) -> Dictionary:
	return pose.merged(more, true)


func _sandal(name: String, top: Color, strap: Color, size: float) -> Node3D:
	var holder := Node3D.new()
	stage.add_child(holder)
	Props.sandal(holder, top, strap, strap)
	holder.scale = Vector3.ONE * size
	things[name] = holder
	return holder


func _three() -> void:
	_sandal("red", Color("e9e0cc"), Color("d94a36"), BIG)
	_sandal("green", Color("e9e0cc"), Color("3d9a52"), BIG)
	_sandal("blue", Color("e9e0cc"), Color("2a78c8"), BIG)


func _five() -> void:
	_cast("jagoan", Vector3(-0.70, 0, -0.26), -24)
	_cast("cepol", Vector3(0.92, 0, -0.46), 212)
	_cast("jilbab", Vector3(-0.36, 0, -1.42), -78)
	_cast("klimis", Vector3(0.44, 0, -1.50), -102)
	_cast("lurus", Vector3(1.72, 0, -1.05), 196)


## Lying flat at `at`, pointing `yaw` degrees round from +X.
static func _flat(at: Vector3, yaw: float, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * size), at)


## Thrown up at `s` = 0, tumbling, landing flat with one hop and a slide.
static func _thrown(from: Transform3D, v: Vector3, axis: Vector3, rate: float, size: float, s: float) -> Transform3D:
	if s <= 0.0:
		return from
	var floor_at := 0.024 * size
	var land := (v.y + sqrt(v.y * v.y + 2.0 * 9.8 * (from.origin.y - floor_at))) / 9.8
	var start := from.basis.orthonormalized()
	var ahead := (Basis(axis.normalized(), rate * land) * start).x
	var flat := Basis(Vector3.UP, atan2(-ahead.z, ahead.x))
	var u := minf(s, land)
	var at := from.origin + v * u - Vector3(0, 4.9 * u * u, 0)
	var turn := Basis(axis.normalized(), rate * u) * start
	turn = turn.orthonormalized().slerp(flat, E.span(s, land * 0.80, land * 1.02))
	if s > land:
		var after := s - land
		at = from.origin + Vector3(v.x, 0, v.z) * (land + 0.21 * (1.0 - exp(-after * 4.0)))
		at.y = floor_at + maxf(0.0, 1.1 * after - 4.9 * after * after)
		turn = Basis(Vector3.UP, 0.7 * (1.0 - exp(-after * 5.0))) * Basis(flat.x, E.ring(s, land, 0.25, 18.0, 7.0)) * flat
	return Transform3D(turn.scaled_local(Vector3.ONE * size), at)


func _make_puffs(count: int) -> void:
	var quad := QuadMesh.new()
	var shader := Shader.new()
	shader.code = PUFF
	for i in count:
		var puff := MeshInstance3D.new()
		puff.mesh = quad
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("own", fposmod(i * 0.618, 1.0))
		puff.material_override = mat
		stage.add_child(puff)
		puffs.append(puff)


func _puff(i: int, at: Vector3, size: float, fade: float) -> void:
	puffs[i].visible = fade > 0.003 and size > 0.001
	puffs[i].transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), at)
	(puffs[i].material_override as ShaderMaterial).set_shader_parameter("fade", fade)


## A small cloud from a foot or a landing, `age` seconds old.
func _kick_up(i: int, at: Vector3, age: float, size: float) -> void:
	var u := clampf(age / 0.7, 0.0, 1.0)
	_puff(i, at + Vector3(0, 0.05 + 0.13 * E.curve(u, "out"), 0) * size * 2.0, size * (0.5 + E.curve(u, "out")), 0.0 if age < 0.0 else 0.5 * (1.0 - u))


func _hand_held(t: float, size: float) -> Vector3:
	return Vector3(sin(t * 1.9) + sin(t * 3.1 + 1.0) * 0.5, sin(t * 2.3 + 2.0) + sin(t * 3.7) * 0.4, 0.0) * size


# ------------------------------------------------------------------ the hen

func _hen(name: String) -> void:
	var hen := Node3D.new()
	stage.add_child(hen)
	var parts := {"all": hen}
	var brown := Color("a4502a")
	var dark := Color("3a2424")
	var gold := Color("d98a3c")
	var body := MeshKit.new()
	var tail := MeshKit.new()
	body.blob(Vector3(0, 0.20, 0), Vector3(0.13, 0.10, 0.095), brown, 0.0, 18, 12, Basis(Vector3.BACK, 0.18))
	body.blob(Vector3(0.09, 0.235, 0), Vector3(0.075, 0.085, 0.07), gold.darkened(0.12), 0.0, 14, 10)
	for i in 7:
		var side := (i - 3) / 3.0
		tail.leaf(Vector3(-0.09, 0.23, side * 0.025), Vector3(-0.6 - 0.15 * absf(side), 1.0 - 0.5 * absf(side), side * 0.5), Vector3(0.6, 0.3, 0), 0.19, 0.05, dark, 0.5, 0.0)
	parts.body = Node3D.new()
	hen.add_child(parts.body)
	body.node(parts.body, 0.004)
	tail.node(parts.body, 0.003)
	parts.head = Node3D.new()
	parts.body.add_child(parts.head)
	parts.head.position = Vector3(0.11, 0.26, 0)
	var head := MeshKit.new()
	head.tube([Vector3(-0.01, -0.03, 0), Vector3(0.025, 0.05, 0), Vector3(0.035, 0.10, 0)], [0.055, 0.040, 0.034], gold)
	head.blob(Vector3(0.042, 0.125, 0), Vector3(0.040, 0.038, 0.034), gold)
	head.tube([Vector3(0.075, 0.125, 0), Vector3(0.115, 0.112, 0)], [0.015, 0.002], Color("e8b23a"))
	for i in 3:
		head.blob(Vector3(0.022 + i * 0.020, 0.166 - absf(i - 1) * 0.006, 0), Vector3(0.013, 0.018, 0.007), Color("d5302a"))
	head.blob(Vector3(0.072, 0.092, 0), Vector3(0.010, 0.018, 0.009), Color("d5302a"))
	for side in [-1.0, 1.0]:
		head.blob(Vector3(0.058, 0.133, side * 0.030), Vector3(0.008, 0.009, 0.005), Color("140d10"))
	head.node(parts.head, 0.003)
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		parts.body.add_child(wing)
		wing.position = Vector3(0.05, 0.24, side * 0.075)
		var feather := MeshKit.new()
		for i in 6:  # folded back along the body; opened by turning them
			feather.leaf(Vector3(0.02 - i * 0.012, 0, 0), Vector3(-0.55 - i * 0.10, -0.12, side * (0.42 - i * 0.05)), Vector3.UP, 0.19 - i * 0.010, 0.07,
				brown.darkened(0.08 * i), 0.15, 0.0)
		feather.node(wing, 0.003)
		parts["wing_l" if side < 0.0 else "wing_r"] = wing
		var leg := Node3D.new()
		hen.add_child(leg)
		leg.position = Vector3(0.0, 0.13, side * 0.04)
		var shin := MeshKit.new()
		shin.rod(Vector3.ZERO, Vector3(0.0, -0.115, 0), 0.007, Color("d9a03a"))
		for a in [-0.6, 0.0, 0.6]:
			shin.rod(Vector3(0, -0.118, 0), Vector3(cos(a) * 0.05, -0.124, sin(a) * 0.05), 0.005, Color("d9a03a"))
		shin.node(leg, 0.002)
		parts["leg_l" if side < 0.0 else "leg_r"] = leg
	hen.scale = Vector3.ONE * 1.25
	things[name] = parts


## `peck` 0 to 1 puts her beak to the ground; `flap` in radians beats her wings.
func _hen_at(name: String, at: Vector3, yaw: float, peck := 0.0, step := 0.0, flap := 0.0, open := 0.0, pitch := 0.0) -> void:
	var hen: Dictionary = things[name]
	hen.all.position = at + Vector3(0, absf(sin(step)) * 0.008, 0)
	hen.all.rotation = Vector3(0, deg_to_rad(yaw), 0)
	hen.body.rotation = Vector3(0, 0, -0.55 * peck + pitch)
	hen.body.position = Vector3(0.04 * peck, 0.05 * peck, 0)
	hen.head.rotation = Vector3(0, 0, -1.35 * peck + sin(step) * 0.10 * (1.0 - open))
	hen.head.position = Vector3(0.11 + sin(step * 2.0) * 0.012, 0.26, 0)
	for side in [["l", -1.0], ["r", 1.0]]:
		hen["wing_" + side[0]].rotation = Vector3(-side[1] * flap * open, side[1] * 0.95 * open, 0)
		hen["wing_" + side[0]].scale = Vector3.ONE * (1.0 + 0.75 * open)
		hen["leg_" + side[0]].rotation = Vector3(0, 0, sin(step) * 0.6 * side[1] - 0.9 * open + sin(flap * 2.0 + side[1]) * 0.5 * open)


# ------------------------------------------------------------------ shot 1

func set_1() -> void:
	_five()
	_three()
	_hen("hen")
	_hen("far")
	_make_puffs(8)
	_sandal("kicked", Color("f3a6bd"), Color("d9688c"), 0.56)
	# Everyone's own, left where they were kicked off.
	for one in [["a", Vector3(-1.62, 0.02, -0.25), 35.0, "ffd23f", "d5352c"], ["b", Vector3(-1.45, 0.02, -0.02), 80.0, "ffd23f", "d5352c"],
			["c", Vector3(1.55, 0.02, 0.35), 200.0, "9fd0f2", "2f6fd1"], ["d", Vector3(1.05, 0.02, -1.55), 130.0, "b5dd8c", "3d9a52"]]:
		_sandal(one[0], Color(one[3]), Color(one[4]), 0.62).transform = _flat(one[1], one[2], 0.62)
	things.red.transform = Fx.stack_pose(0, true)
	things.blue.transform = Fx.stack_pose(2, true)
	things.ground = _flat(Vector3(-0.27, 0.034, -0.02), 160, BIG)
	# By the toe, palm on the footbed: the sandal carries on from the fingers.
	things.grip = actors.jagoan.hold(things.green, "l", Transform3D(
		Basis(Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)).scaled_local(Vector3.ONE * BIG), Vector3(0, 0.19, 0.055)), things.ground)
	var skeleton: Skeleton3D = actors.lurus.skeleton
	var sole := Transform3D(Basis(Vector3(-0.1, 0, 1).normalized(), Vector3.UP, Vector3(-1, 0, -0.1).normalized()).scaled_local(Vector3.ONE * 0.56),
		Vector3(-0.150, -0.012, 0.055))
	things.worn = actors.lurus.tie(things.kicked, "foot_r", skeleton.get_bone_global_rest(skeleton.find_bone("foot_r")).affine_inverse() * sole)
	fill.light_energy = 0.45
	fill.basis = Basis.looking_at(Vector3(-0.35, -0.35, -1.0))


func shot_1(t: float) -> void:
	# Lurus runs in and kicks her sandal off over Si Cepol.
	var lurus: Actor = actors.lurus
	lurus.position = Vector3(E.keys(t, [[0.0, 4.05], [0.90, 1.86, "line"], [1.05, 1.72, "out"]]), 0, -1.05)
	lurus.rotation.y = deg_to_rad(E.keys(t, [[0.0, 182.0], [0.8, 182.0], [1.05, 200.0], [1.9, 212.0]]))
	var laugh := E.giggle(t, 1.8, 3.6, 0.022)
	var wind := _with(STAND, {"pelvis": Vector3(0, 0.60, -0.03), "spine": Vector3(0.22, -0.2, 0), "head": Vector3(-0.1, 0, 0), "foot_r": Vector3(-0.10, 0.36, -0.36), "toe_r": Vector3(1.1, 0, 0),
		"hand_l": Vector3(0.32, 0.94, 0.24), "hand_r": Vector3(-0.36, 0.86, -0.14), "curl_l": 0.7, "curl_r": 0.7})
	var kick := _with(STAND, {"pelvis": Vector3(0, 0.63, 0.04), "tilt": Vector3(-0.25, 0, 0), "spine": Vector3(-0.22, 0.3, 0), "head": Vector3(0.35, 0, 0),
		"foot_r": Vector3(-0.05, 0.74, 0.50), "knee_r": Vector3(-0.1, 1.0, 0.6), "toe_r": Vector3(-0.8, 0, 0), "foot_l": Vector3(0.06, 0.08, 0.0), "toe_l": Vector3(0.35, 0.3, 0),
		"hand_l": Vector3(0.42, 1.10, -0.04), "hand_r": Vector3(-0.40, 1.14, -0.10), "elbow_l": Vector3(0.5, -0.6, -0.6), "elbow_r": Vector3(-0.5, -0.6, -0.6), "curl_l": 0.0, "curl_r": 0.0})
	var hoot := _with(STAND, {"pelvis": Vector3(0, 0.585, -0.09), "tilt": Vector3(0.25, 0, 0), "spine": Vector3(0.30, 0, 0), "head": Vector3(-0.62, 0, 0.12),
		"hand_l": Vector3(0.10, 0.72, 0.27), "hand_r": Vector3(-0.10, 0.68, 0.27), "elbow_l": Vector3(1, -0.4, 0), "elbow_r": Vector3(-1, -0.4, 0),
		"fingers_l": Vector3(-0.9, 0.1, 0.1), "fingers_r": Vector3(0.9, 0.1, 0.1), "palm_l": Vector3(0, 0, -1), "palm_r": Vector3(0, 0, -1)})
	_act("lurus", E.keys(t, [[0.9, wind], [1.03, wind], [1.14, kick, "in"], [1.34, kick], [1.62, STAND, "smooth"], [1.86, hoot, "over"]]),
		E.steps(t, [[0.0, "semangat"], [0.92, "fokus"], [1.1, "semangat"], [1.55, "senang"]]), laugh)
	lurus.play("run", t * 1.35 + 0.1)
	lurus.puppet.weight = E.span(t, 0.84, 1.0)
	things.worn.on = t < 1.13
	if t >= 1.13:
		var u := clampf((t - 1.13) / 0.62, 0.0, 1.0)
		var to := Vector3(0.62, 0.02, 0.62)
		var at := Vector3(1.22, 0.86, -0.86).lerp(to, u) + Vector3(0, 4.0 * u * (1.0 - u) * 0.86, 0)
		var turn := Basis(Vector3(0.6, 0.35, 0.7).normalized(), 13.0 * u) * Basis(Vector3.UP, 2.6)
		if u >= 1.0:
			var hop := t - 1.75
			at = to + Vector3(-0.22, 0, 0.10) * (1.0 - exp(-hop * 6.0)) + Vector3(0, maxf(0.0, hop - 4.9 * hop * hop), 0)
			turn = Basis(Vector3.UP, 0.6 + 0.9 * (1.0 - exp(-hop * 5.0)))
		else:
			turn = turn.orthonormalized().slerp(Basis(Vector3.UP, 0.6), E.span(u, 0.85, 1.0))
		things.kicked.transform = Transform3D(turn.scaled(Vector3.ONE * lerpf(0.56, 0.80, u)), at)

	# Jilbab claps, Klimis slaps his knees.
	var clap := absf(sin(t * 11.0)) * E.span(t, 1.75, 1.95)
	var hands := _sit({"spine": Vector3(0.28, 0, 0), "head": Vector3(-0.42, 0.25, 0), "hand_l": Vector3(0.04 + 0.10 * clap, 0.50, 0.38), "hand_r": Vector3(-0.04 - 0.10 * clap, 0.50, 0.38),
		"fingers_l": Vector3(-0.1, 0.7, 0.7), "fingers_r": Vector3(0.1, 0.7, 0.7), "palm_l": Vector3(-1, 0, 0), "palm_r": Vector3(1, 0, 0), "curl_l": 0.05, "curl_r": 0.05})
	var turned := _sit({"head": Vector3(-0.42, 1.0, 0), "spine": Vector3(0.36, 0.25, 0)})
	var over := _sit({"head": Vector3(-0.60, 0.15, 0)})
	_act("jilbab", E.keys(t, [[0.35, SIT], [0.65, turned], [1.2, turned], [1.36, over, "out"], [1.62, over], [1.9, hands, "over"]]),
		E.blink(t, [0.3, 1.66], E.steps(t, [[0, "biasa"], [0.6, "senang"], [1.14, "kaget"], [1.7, "senang"]])), sin(t * 2.6) * 0.004 + E.giggle(t, 1.8, 3.6, 0.020))
	var slap := absf(sin(t * 8.0 + 0.6)) * E.span(t, 1.8, 2.0)
	var pat := _sit({"spine": Vector3(0.62 - 0.12 * slap, 0, 0), "head": Vector3(-0.70, -0.1, 0.1), "hand_l": Vector3(0.21, 0.42 + 0.13 * slap, 0.36), "hand_r": Vector3(-0.21, 0.42 + 0.13 * (1.0 - slap), 0.36)})
	_act("klimis", E.keys(t, [[0.45, SIT], [0.75, turned], [1.2, turned], [1.36, over, "out"], [1.6, over], [1.9, pat, "over"]]),
		E.blink(t, [0.95], E.steps(t, [[0, "biasa"], [0.7, "semangat"], [1.18, "kaget"], [1.75, "senang"]])), sin(t * 2.3 + 1.0) * 0.004 + E.giggle(t, 1.8, 3.6, 0.018, 15.0))

	# Si Cepol ducks, then laughs behind her hands.
	var back := _sit({"head": Vector3(-0.42, -1.0, 0), "spine": Vector3(0.36, -0.35, 0)})
	var duck := _sit({"pelvis": Vector3(0, 0.205, -0.06), "spine": Vector3(0.95, 0, 0), "head": Vector3(0.25, 0, 0), "hand_l": Vector3(0.10, 0.60, 0.42), "hand_r": Vector3(-0.10, 0.60, 0.42),
		"elbow_l": Vector3(1.0, 0.2, 0.2), "elbow_r": Vector3(-1.0, 0.2, 0.2), "fingers_l": Vector3(-0.6, 0.5, -0.3), "fingers_r": Vector3(0.6, 0.5, -0.3), "palm_l": Vector3(0, -0.4, -0.9), "palm_r": Vector3(0, -0.4, -0.9)})
	var shy := _sit({"spine": Vector3(0.30, 0, 0), "head": Vector3(-0.42, 0.15, 0.08), "hand_l": Vector3(0.05, 0.50, 0.36), "hand_r": Vector3(-0.04, 0.48, 0.36),
		"fingers_l": Vector3(-0.35, 0.85, 0.1), "fingers_r": Vector3(0.35, 0.85, 0.1), "palm_l": Vector3(-0.3, 0, -0.9), "palm_r": Vector3(0.3, 0, -0.9)})
	_act("cepol", E.keys(t, [[0.5, SIT], [0.8, back], [1.12, back], [1.28, duck, "out"], [1.66, duck], [1.98, shy, "over"]]),
		E.blink(t, [0.4], E.steps(t, [[0, "senang"], [0.8, "semangat"], [1.14, "panik"], [1.68, "biasa"], [1.95, "senang"]])), sin(t * 2.5) * 0.004 + E.giggle(t, 2.0, 3.6, 0.018))

	# Jagoan reaches for the last sandal and holds it up.
	var boy: Actor = actors.jagoan
	var pick := _sit({"pelvis": Vector3(0, 0.25, -0.04), "tilt": Vector3(0.45, 0, 0), "spine": Vector3(0.80, 0, 0), "head": Vector3(-0.35, 0, 0), "hand_l": boy.here(Vector3(-0.47, 0.10, 0.03)),
		"elbow_l": Vector3(1, 0.4, 0), "fingers_l": Vector3(0.0, -0.45, 0.9), "palm_l": Vector3(0, -0.9, -0.45), "curl_l": 0.15})
	var high := _sit({"spine": Vector3(0.12, -0.2, 0), "head": Vector3(-0.42, 0, 0.05), "hand_l": Vector3(0.12, 0.80, 0.30), "elbow_l": Vector3(0.9, -0.5, 0.1),
		"fingers_l": Vector3(-0.15, 0.95, 0.25), "palm_l": Vector3(-0.35, -0.25, 0.9), "curl_l": 0.08})
	_act("jagoan", E.keys(t, [[0.4, SIT], [0.7, _sit({"head": Vector3(-0.52, 0.22, 0)})], [1.68, _sit({"head": Vector3(-0.52, 0.10, 0), "spine": Vector3(0.32, 0, 0)})], [2.08, pick], [2.2, pick],
		[2.58, high, "over"]]), E.blink(t, [0.55, 1.95], E.steps(t, [[0, "biasa"], [1.18, "kaget"], [1.6, "senang"], [1.95, "biasa"], [2.42, "juara"]])), sin(t * 2.4 + 2.0) * 0.004 + E.giggle(t, 2.7, 3.7, 0.012))
	things.grip.share = E.span(t, 2.14, 2.34)

	# Chickens go about their day.
	var peck := func(at: float, n: int) -> float:
		var out := 0.0
		for i in n:
			out += clampf(1.0 - absf(t - at - i * 0.28) / 0.14, 0.0, 1.0)
		return E.curve(minf(out, 1.0), "smooth")
	var walk: float = E.span(t, 0.95, 1.8)
	_hen_at("hen", Vector3(-1.62 + 0.35 * walk, 0, 0.75), -12, peck.call(0.3, 2) + peck.call(2.1, 3), walk * 20.0)
	var away: float = E.span(t, 0.9, 1.5)
	_hen_at("far", Vector3(2.45 + 0.5 * away, 0, -1.9), 20, peck.call(0.25, 2) + peck.call(2.0, 3), away * 22.0)

	for i in 4:
		_kick_up(i, Vector3([3.55, 2.95, 2.35, 1.8][i], 0, -1.0), t - [0.16, 0.42, 0.67, 0.95][i], 0.17)
	_kick_up(4, Vector3(0.62, 0, 0.62), t - 1.76, 0.15)
	_kick_up(5, Vector3(0.48, 0, 0.68), t - 1.95, 0.09)
	_kick_up(6, Vector3(-0.25, 0, 0.0), t - 2.22, 0.10)

	var push: float = E.span(t, 0.0, 3.6)
	_shoot(Vector3(0.62, 0.80, 3.95).lerp(Vector3(0.22, 0.56, 3.05), push) + _hand_held(t, 0.004), Vector3(0.36, 0.56, -0.3).lerp(Vector3(0.20, 0.52, -0.3), push), 37,
		lerpf(4.1, 3.25, push), 1.1, 0.0, 0.05)


# ------------------------------------------------------------------ shot 2

func set_2() -> void:
	_five()
	_three()
	# Seen only by its shadow.
	var passing := _sandal("over", Color.WHITE, Color.WHITE, 4.2)
	for mesh: GeometryInstance3D in passing.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	fill.light_energy = 0.45
	fill.basis = Basis.looking_at(Vector3(-0.35, -0.35, -1.0))


func shot_2(t: float) -> void:
	var tok := 0.92
	# The last sandal comes down, trembling, and the stack rocks as it touches.
	var slot := Fx.stack_pose(1, true)
	var shiver: float = (1.0 - E.span(t, tok - 0.12, tok)) * 0.007
	var off: Vector3 = E.keys(t, [[0.0, Vector3(-0.07, 0.17, 0.02)], [0.45, Vector3(-0.045, 0.055, 0.01)], [0.66, Vector3(-0.05, 0.065, 0.01)], [tok, Vector3.ZERO, "in"]])
	off += Vector3(sin(t * 47.0), sin(t * 39.0 + 1.0), 0) * shiver
	var tilt: float = E.keys(t, [[0.0, 0.20], [0.5, 0.05], [tok, 0.0]])
	var rock := Transform3D(Basis(Vector3(0.3, 0, 1).normalized(), E.ring(t, tok, 0.055, 13.0, 2.6)), Vector3.ZERO)
	var at := Transform3D(Basis(Vector3.BACK, tilt) * slot.basis, slot.origin + off)
	things.green.transform = rock * at if t >= tok else at
	things.red.transform = rock * Fx.stack_pose(0, true)
	things.blue.transform = rock * Fx.stack_pose(2, true)

	# Jagoan: tongue out, the fingers round its near edge.
	var boy: Actor = actors.jagoan
	var turn := at.basis.orthonormalized()
	var near := turn.z if turn.z.z > 0.0 else -turn.z
	var into := boy.skeleton.global_transform.basis.orthonormalized().inverse()
	var spot: Vector3 = at.origin + turn.x * 0.10 + turn.y * 0.050 + near * 0.055
	var grip := _sit({"tilt": Vector3(0.34, 0, 0), "spine": Vector3(0.52, -0.42, 0), "head": Vector3(-0.72, 0.40, 0.10), "hand_l": boy.here(spot - near * 0.075), "elbow_l": Vector3(0.9, 0.2, -0.2),
		"fingers_l": into * near, "palm_l": into * -turn.y, "curl_l": 0.62})
	var open := _with(grip, {"curl_l": 0.0, "hand_l": boy.here(spot - near * 0.075 + Vector3(-0.09, 0.03, -0.03))})
	var hover := _sit({"tilt": Vector3(0.30, 0, 0), "spine": Vector3(0.36, -0.1, 0), "head": Vector3(-0.55, 0, 0), "hand_l": Vector3(0.17, 0.60, 0.36), "hand_r": Vector3(-0.17, 0.60, 0.36),
		"fingers_l": Vector3(0, 0.75, 0.65), "fingers_r": Vector3(0, 0.75, 0.65), "palm_l": Vector3(-0.2, -0.6, 0.75), "palm_r": Vector3(0.2, -0.6, 0.75), "curl_l": 0.1, "curl_r": 0.1})
	var yes := _sit(HOORAY)
	var up := _with(yes, {"head": Vector3(-0.55, -0.15, 0), "spine": Vector3(0.05, 0, 0), "hand_l": Vector3(0.29, 0.56, 0.26), "hand_r": Vector3(-0.29, 0.50, 0.26), "curl_l": 0.4, "curl_r": 0.4})
	_act("jagoan", E.keys(t, [[tok + 0.10, grip], [tok + 0.30, open, "out"], [tok + 0.48, hover], [1.46, hover], [1.68, yes, "over"], [2.42, yes], [2.62, up, "out"]]),
		E.steps(t, [[0, "melet"], [tok, "fokus"], [tok + 0.24, "kaget"], [1.44, "kedip"], [1.54, "juara"], [2.52, "kaget"]]), E.giggle(t, 1.62, 2.55, 0.022, 26.0) + sin(t * 2.4) * 0.002)

	# Si Cepol: fists to her mouth, not breathing.
	var held := _sit({"spine": Vector3(0.36, 0, 0), "head": Vector3(-0.50, 0, 0), "hand_l": Vector3(0.055, 0.44, 0.38), "hand_r": Vector3(-0.055, 0.44, 0.38), "elbow_l": Vector3(0.7, -0.9, 0.1), "elbow_r": Vector3(-0.7, -0.9, 0.1),
		"fingers_l": Vector3(-0.3, 0.9, 0.1), "fingers_r": Vector3(0.3, 0.9, 0.1), "palm_l": Vector3(-0.8, -0.2, -0.5), "palm_r": Vector3(0.8, -0.2, -0.5), "curl_l": 0.85, "curl_r": 0.85})
	var tight := _with(held, {"pelvis": Vector3(0, 0.225, -0.10), "spine": Vector3(0.44, 0, 0), "head": Vector3(-0.60, 0, 0)})
	var see := _sit({"spine": Vector3(0.10, 0.50, 0), "head": Vector3(-0.50, 0.75, 0), "hand_l": Vector3(0.31, 0.42, 0.20), "hand_r": Vector3(-0.24, 0.44, 0.32), "curl_l": 0.1, "curl_r": 0.1,
		"fingers_l": Vector3(0, 0.9, 0.2), "fingers_r": Vector3(0, 0.9, 0.2), "palm_l": Vector3(-0.3, 0, 0.9), "palm_r": Vector3(0.3, 0, 0.9)})
	_act("cepol", E.keys(t, [[0.0, held], [0.85, tight], [1.30, tight], [1.60, yes, "over"], [2.36, yes], [2.56, see, "out"]]),
		E.blink(t, [1.34], E.steps(t, [[0, "kaget"], [1.44, "juara"], [2.46, "kaget"]])), E.giggle(t, 1.55, 2.45, 0.020, 24.0) + sin(t * 41.0) * 0.0012 * (1.0 - E.span(t, 0.8, 1.0)))

	# The others lean in, then forget themselves too.
	var lean := _sit({"spine": Vector3(0.52, 0, 0), "head": Vector3(-0.70, 0, 0)})
	var gasp := _sit({"spine": Vector3(0.14, 0.2, 0), "head": Vector3(-0.50, 0.55, 0)})
	for one in [["jilbab", 0.05], ["klimis", 0.12]]:
		var late: float = one[1]
		_act(one[0], E.keys(t, [[0.0, SIT], [0.8, lean], [1.40 + late, lean], [1.68 + late, yes, "over"], [2.42 + late, yes], [2.62 + late, gasp, "out"]]),
			E.steps(t, [[0, "fokus"], [tok + 0.3, "kaget"], [1.5 + late, "senang"], [2.5 + late, "kaget"]]), E.giggle(t, 1.65 + late, 2.6, 0.02, 22.0))
	var peep := _with(STAND, {"pelvis": Vector3(0, 0.56, -0.08), "tilt": Vector3(0.3, 0, 0), "spine": Vector3(0.45, 0, 0), "head": Vector3(-0.60, 0, 0), "hand_l": Vector3(0.13, 0.36, 0.14), "hand_r": Vector3(-0.13, 0.36, 0.14)})
	_act("lurus", E.keys(t, [[1.5, peep], [1.8, _with(STAND, {"hand_l": Vector3(0.22, 1.24, 0.12), "hand_r": Vector3(-0.22, 1.24, 0.12), "curl_l": 1.0, "curl_r": 1.0}), "over"]]),
		E.steps(t, [[0, "fokus"], [1.55, "senang"], [2.55, "kaget"]]))

	# A shadow slides over them: something is in the air.
	var pass_by: float = E.span(t, 2.22, 2.78, "line")
	var to_sun := sun.basis.z
	var across := to_sun.cross(Vector3.UP).normalized()
	things.over.transform = Transform3D(Basis(to_sun, 0.5 + pass_by * 1.5) * Basis(across, to_sun, across.cross(to_sun)).scaled_local(Vector3.ONE * 4.2),
		Vector3(0, 0.45, 0) + to_sun * 3.2 + across * lerpf(-3.4, 3.4, pass_by))

	var push: float = E.span(t, 0.0, tok) * 0.7 + E.span(t, tok, 3.0) * 0.3
	_shoot(Vector3(0.03, 0.17, 2.28).lerp(Vector3(0.0, 0.18, 2.02), push) + _hand_held(t, 0.0035) + Vector3(0, E.ring(t, tok, 0.004, 30.0, 9.0), 0),
		Vector3(0.0, 0.50, 0), 37, lerpf(2.36, 2.10, push), 0.55, -1.2, 0.10)


# ------------------------------------------------------------------ shot 3

func set_3() -> void:
	_five()
	_three()
	_sandal("thrown", Color("9fd0f2"), Color("2f6fd1"), 1.2)
	_hen("hen")
	_make_puffs(46)
	var trail := MeshInstance3D.new()
	trail.mesh = ImmediateMesh.new()
	var glow := ShaderMaterial.new()
	glow.shader = Shader.new()
	glow.shader.code = STREAK
	trail.material_override = glow
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(trail)
	things.trail = trail
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var clods := []
	for i in 46:
		var clod := MeshKit.new()
		Props.rock(clod, rng.randf_range(0.008, 0.026), Color("8a5a38").darkened(rng.randf() * 0.3))
		var a := rng.randf() * TAU
		clods.append([clod.node(stage, 0.0015), Vector3(cos(a) * rng.randf_range(0.6, 2.4), rng.randf_range(1.6, 4.4), sin(a) * rng.randf_range(0.6, 2.2)), rng.randf() * TAU])
	things.clods = clods
	things.fell = [-1.0, -1.0, -1.0]
	for who in actors:
		actors[who].set_meta("home", actors[who].position)
	fill.light_energy = 0.45
	fill.basis = Basis.looking_at(Vector3(-0.35, -0.35, -1.0))


## Time after the hit: a burst, a long slow moment, then real speed again.
static func _slow(age: float) -> float:
	if age < 0.1:
		return maxf(age, 0.0) * 1.5
	if age < 1.05:
		return 0.15 + (age - 0.1) * 0.17
	if age < 1.30:
		var u := (age - 1.05) / 0.25
		return 0.3115 + 0.25 * (0.17 * u + 0.415 * u * u)
	return 0.4578 + (age - 1.30)


static func _incoming(way: float) -> Vector3:
	return Vector3(2.35, 1.75, 1.55).lerp(Vector3(0.10, 0.42, 0.10), way) + Vector3(0, 0.62 * way * (1.0 - way), 0)


static func _tumbling(way: float) -> Transform3D:
	var turn := Basis(Vector3(0.25, 0.3, 0.92).normalized(), 2.4 + way * 9.5) * Basis(Vector3.RIGHT, 0.7)
	return Transform3D(turn.scaled_local(Vector3.ONE * 1.2), _incoming(way))


func shot_3(t: float) -> void:
	var age := t - HIT
	var s := _slow(age)
	var way: float = E.keys(t, [[0.0, 0.0], [0.13, 0.32, "line"], [0.50, 0.60, "line"], [HIT, 1.0, "in"]])
	things.red.transform = _thrown(Fx.stack_pose(0, true), Vector3(-0.42, 3.3, 0.95), Vector3(0.8, 0.2, 0.5), -9.5, BIG, s)
	things.green.transform = _thrown(Fx.stack_pose(1, true), Vector3(-2.0, 2.7, -0.55), Vector3(0.2, 0.4, 0.9), 10.5, BIG, s)
	things.blue.transform = _thrown(Fx.stack_pose(2, true), Vector3(0.85, 3.7, -1.0), Vector3(0.3, -0.3, 0.9), -8.0, BIG, s)
	things.thrown.transform = _tumbling(way) if age < 0.0 else _thrown(_tumbling(1.0), Vector3(0.55, 2.2, 1.05), Vector3(0.3, 0.9, 0.3), 9.0, 1.2, s)

	# Hands up, over they go, and there they sit.
	var out: float = E.span(age, 0.02, 0.10, "out")
	for one in [["jagoan", 0.0, Vector3(-0.17, 0, -0.07), 0.05], ["cepol", 0.04, Vector3(0.17, 0, -0.10), 0.35], ["jilbab", 0.10, Vector3(0, 0, -0.16), 0.45], ["klimis", 0.13, Vector3(0, 0, -0.16), 0.45]]:
		var who: String = one[0]
		var late: float = one[1]
		var kid: Actor = actors[who]
		var stare := _sit(HOORAY.merged({"head": Vector3(-0.50, one[3] * 1.6, 0), "spine": Vector3(0.08, one[3] * 0.8, 0), "hand_l": Vector3(0.31, 0.44, 0.22), "hand_r": Vector3(-0.27, 0.48, 0.28),
			"curl_l": 0.3, "curl_r": 0.3}, true))
		var shield := _sit(SHIELD)
		var tip := _with(shield, {"pelvis": Vector3(0, 0.30, -0.24), "tilt": Vector3(-0.35, 0, 0), "foot_l": Vector3(0.19, 0.16, 0.12), "foot_r": Vector3(-0.17, 0.13, 0.16), "toe_l": Vector3(-0.5, 0.4, 0), "toe_r": Vector3(-0.4, -0.4, 0),
			"hand_l": Vector3(0.30, 0.68, 0.06), "hand_r": Vector3(-0.30, 0.66, 0.08), "elbow_l": Vector3(0.8, -0.4, -0.5), "elbow_r": Vector3(-0.8, -0.4, -0.5)})
		_act(who, E.keys(age - late, [[0.02, stare], [0.11, shield, "out"], [0.48, shield], [0.98, tip], [1.34, FALLEN, "in"]]),
			E.blink(t, [HIT + 2.15 + late * 2.0], E.steps(age - late, [[-9, "kaget"], [0.03, "aduh"], [1.62, "pusing" if who == "klimis" else "kaget"]])),
			E.ring(age, 1.34 + late, 0.02, 20.0, 8.0))
		kid.position = kid.get_meta("home") + (one[2] as Vector3) * (out * 0.35 + E.span(age, 0.7, 1.35) * 0.65)
	_act("lurus", E.keys(age, [[0.02, STAND], [0.16, _with(STAND, {"pelvis": Vector3(0, 0.58, -0.10), "spine": Vector3(-0.15, 0, 0), "hand_l": Vector3(0.08, 1.16, 0.32), "hand_r": Vector3(-0.08, 1.10, 0.34),
		"fingers_l": Vector3(-0.3, 0.9, 0.1), "fingers_r": Vector3(0.3, 0.9, 0.1), "palm_l": Vector3(0, 0, 1), "palm_r": Vector3(0, 0, 1)}), "out"], [1.2, _with(STAND, {"spine": Vector3(-0.1, 0, 0)})],
		[1.55, _with(STAND, {"spine": Vector3(0.12, 0, 0), "head": Vector3(0.05, 0.25, 0), "hand_l": Vector3(0.15, 1.20, 0.14), "hand_r": Vector3(-0.15, 1.20, 0.14), "elbow_l": Vector3(1, -0.2, 0.1), "elbow_r": Vector3(-1, -0.2, 0.1),
		"fingers_l": Vector3(-0.2, 1, -0.3), "fingers_r": Vector3(0.2, 1, -0.3), "palm_l": Vector3(-1, 0, 0), "palm_r": Vector3(1, 0, 0), "curl_l": 0.2, "curl_r": 0.2}), "over"]]), "kaget" if age < 0.03 else "panik")

	# The hen wants no part of it.
	var fly: float = E.span(age, 0.16, 2.5, "line")
	if fly <= 0.0:
		_hen_at("hen", Vector3(-1.62, 0, -1.25), 8, E.span(t, 0.1, 0.25) * (1.0 - E.span(t, 0.4, 0.5)))
	else:
		_hen_at("hen", Vector3(-1.62, 0, -1.25).lerp(Vector3(1.75, 0, 0.55), fly) + Vector3(0, sin(minf(fly * 1.15, 1.0) * PI * 0.62) * 0.98, 0),
			-22, 0.0, 0.0, sin(age * 30.0) * 1.15, minf(1.0, fly * 14.0), 0.35 - fly * 0.5)

	# Earth thrown out in a ring, and a column of it over the stack.
	var u := 1.0 - exp(-s * 4.2)
	var gone: float = 1.0 - E.span(age, 1.1, 2.75)
	for i in 34:
		var a := i * 2.39996
		var share := fposmod(i * 0.618, 1.0)
		var far := (0.35 + 0.75 * share) * u
		var tall := 0.10 + 0.55 * fposmod(i * 0.382, 1.0) * u * (1.0 - share * 0.6)
		_puff(i, Vector3(cos(a) * far * 1.25, tall, sin(a) * far) + Vector3(0.10, 0.03, 0) * maxf(0.0, age), 0.12 + 0.52 * u * (0.7 + 0.5 * fposmod(i * 0.77, 1.0)),
			(0.0 if age < 0.0 else 0.40) * gone * E.span(age, 0.0, 0.05))
	for i in 3:
		var node: Node3D = things[["red", "green", "blue"][i]]
		if age > 0.5 and node.position.y < 0.05 and things.fell[i] < 0.0:
			things.fell[i] = t
		_kick_up(36 + i, Vector3(node.position.x, 0, node.position.z), t - things.fell[i] if things.fell[i] > 0.0 else -1.0, 0.20)
	for one in [["jagoan", 40], ["cepol", 41]]:
		_kick_up(one[1], actors[one[0]].position + actors[one[0]].basis.orthonormalized() * Vector3(-0.35, 0, 0), age - 1.36, 0.24)
	for clod in things.clods:
		var v: Vector3 = clod[1]
		var high := 0.05 + v.y * s - 4.9 * s * s
		var fell := (v.y + sqrt(v.y * v.y + 0.98)) / 9.8
		var flown := minf(s, fell)
		clod[0].visible = age > 0.0
		clod[0].position = Vector3(v.x * flown, maxf(high, 0.004), v.z * flown)
		clod[0].rotation = Vector3(clod[2] + flown * 9.0, clod[2], flown * 7.0)

	var jolt := exp(-5.0 * age) if age >= 0.0 else 0.0
	var pull: float = E.keys(t, [[0.0, 0.0], [HIT, 0.75], [HIT + 0.06, 1.0, "out"], [HIT + 0.6, 0.85], [HIT + 1.9, 0.0]])
	_shoot(Vector3(0.38, 0.20, 2.62).lerp(Vector3(0.30, 0.20, 2.15), pull) + _hand_held(t, 0.004) + Vector3(sin(age * 71.0), cos(age * 59.0), 0) * 0.045 * jolt,
		Vector3(0.06, 0.60, 0).lerp(Vector3(0.06, 0.52, 0), E.span(age, 0.6, 1.6)), 40, lerpf(2.66, 2.2, pull), 0.8, 1.5 + sin(age * 47.0) * 1.6 * jolt, 0.07)
	_trail(way, age)


## Light streaming off the thrown sandal, and the flash where it hits.
func _trail(way: float, age: float) -> void:
	var mesh: ImmediateMesh = things.trail.mesh
	mesh.clear_surfaces()
	var eye := camera.global_position
	if age < 0.0 and way > 0.03:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 15:
			var k := i / 14.0
			var w := maxf(way - 0.30 * k, 0.0)
			var at := _incoming(w)
			var along := (_incoming(w + 0.02) - at).normalized()
			var side := along.cross((eye - at).normalized()).normalized() * 0.13 * pow(1.0 - k, 0.8)
			for edge in [-1.0, 1.0]:
				mesh.surface_set_color(Color(0.55, 0.75, 1.0, 0.30 * pow(1.0 - k, 1.5)))
				mesh.surface_add_vertex(at + side * edge)
		mesh.surface_end()
	elif age >= 0.0 and age < 0.13:
		var u := age / 0.13
		var at := _incoming(1.0) + (eye - _incoming(1.0)).normalized() * 0.35
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 13:
			var a := i * TAU / 13.0 + 0.2
			var ray := camera.global_basis * Vector3(cos(a), sin(a), 0)
			var side := camera.global_basis * Vector3(-sin(a), cos(a), 0)
			var long := (0.28 + 0.30 * fposmod(i * 0.618, 1.0)) * (0.5 + u)
			for point in [side * 0.045, side * -0.045, ray * long]:
				mesh.surface_set_color(Color(1.0, 0.72, 0.36, 0.0 if point == ray * long else 0.75 * (1.0 - u)))
				mesh.surface_add_vertex(at + point)
		mesh.surface_end()

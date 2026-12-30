extends "set.gd"
## What every act of the opening film works with: the poses, the sandals, dust,
## and running a shot. The shots are in act_1.gd to act_4.gd; see
## ../screenplay.md. Writes one picture for each frame; render.py runs the acts,
## adds the sound and makes the video.
##
##   godot --path client -s ../docs/intro/film/act_1.gd --rendering-method forward_plus --fixed-fps 60 \
##       --resolution 64x64 -- <folder> <cut> [width] [every nth frame] [fineness] [from] [to]

const E := preload("ease.gd")
const Hen := preload("hen.gd")
const Stride := preload("stride.gd")
const Hand := preload("hand.gd")
const Effects := preload("fx.gd")
const FPS := 60.0
## The film as it is cut: name, script, scene, seconds, and how the scene's own time
## runs in it, as marks of [time in the cut, time in the scene]. Nothing goes faster than
## it would; three moments go slower. The lengths keep to the drums of sounds.py: from 06
## on every one is a round number of fifths of a second.
const CUTS := [
	["01", "act_1", "open", 5.7, [[0.0, 0.0], [5.7, 5.7]]],
	["04", "act_1", "incoming", 0.6, [[0.0, 0.0], [0.6, 0.53]]],
	["05", "act_1", "3", 2.7, [[0.0, 0.50], [0.22, 0.72], [0.32, 0.725], [0.44, 0.82], [1.1, 1.77], [2.7, 3.37]]],
	["06", "act_2", "4", 1.6, [[0.0, 0.0], [1.6, 1.6]]],
	["07", "act_2", "5", 1.4, [[0.0, 0.3], [1.4, 1.7]]],
	["08", "act_2", "6", 1.6, [[0.0, 0.25], [1.6, 1.85]]],
	["09", "act_2", "6", 0.8, [[0.0, 1.85], [0.8, 2.65]]],
	["10", "act_2", "chief", 1.2, [[0.0, 0.0], [1.2, 1.2]]],
	["11", "act_2", "7", 2.2, [[0.0, 0.1], [2.2, 2.3]]],
	["13", "act_2", "front", 1.2, [[0.0, 0.0], [1.2, 1.2]]],
	["14", "act_2", "throw_kepang", 0.6, [[0.0, 0.0], [0.6, 0.6]]],
	["15", "act_2", "8", 2.0, [[0.0, 0.2], [0.35, 0.55], [1.2, 1.62], [2.0, 2.36]]],
	["16", "act_2", "throw_cepak", 0.6, [[0.0, 0.0], [0.6, 0.6]]],
	["17", "act_2", "9", 1.8, [[0.0, 0.2], [0.5, 0.72], [0.95, 1.42], [1.8, 2.27]]],
	["18", "act_3", "10", 1.6, [[0.0, 0.1], [1.6, 1.7]]],
	["19", "act_3", "ring", 1.0, [[0.0, 0.0], [1.0, 0.9]]],
	["20", "act_3", "lurus", 2.0, [[0.0, 0.0], [0.42, 0.42], [0.55, 0.423], [2.0, 1.873]]],
	["22", "act_3", "grab", 1.4, [[0.0, 0.0], [1.4, 1.4]]],
	["24", "act_3", "grab", 2.0, [[0.0, 1.4], [0.64, 2.04], [0.76, 2.045], [2.0, 3.285]]],
	["25", "act_3", "13", 1.8, [[0.0, 0.0], [1.8, 1.74]]],
	["27", "act_3", "throw_ketua", 1.0, [[0.0, 0.0], [0.4, 0.27], [1.0, 0.66]]],
	["28", "act_3", "13", 1.2, [[0.0, 1.42], [0.6, 1.8], [1.2, 1.869]]],
	["29", "act_3", "13", 1.8, [[0.0, 1.856], [0.1, 1.862], [0.7, 2.12], [1.8, 3.1]]],
	["30", "act_3", "14", 2.6, [[0.0, 0.1], [2.6, 2.7]]],
	["31", "act_4", "eyes_red", 0.6, [[0.0, 0.0], [0.6, 0.6]]],
	["32", "act_4", "eyes_girl", 0.6, [[0.0, 0.0], [0.6, 0.6]]],
	["33", "act_4", "order", 0.8, [[0.0, 0.0], [0.8, 0.7]]],
	["34", "act_4", "15", 2.4, [[0.0, 0.3], [2.4, 2.7]]],
	["40", "act_4", "build", 2.2, [[0.0, 0.1], [2.2, 2.3]]],
	["41", "act_4", "hooray", 1.2, [[0.0, 0.0], [1.2, 1.2]]],
	["42", "act_4", "last", 1.8, [[0.0, 0.1], [1.8, 1.9]]],
	["37", "act_4", "lift_blue", 0.6, [[0.0, 0.0], [0.6, 0.5]]],
	["38", "act_4", "lift_red", 0.6, [[0.0, 0.0], [0.6, 0.5]]],
	["39", "act_4", "leap", 7.2, [[0.0, 0.0], [7.2, 7.2]]],
]
## Not in the film: what goes round and round behind the title once it has ended. The
## scene is played for two seconds first, for hair to find its swing.
const LOOP := [
	["43", "act_4", "title", 8.0, [[0.0, 2.0], [8.0, 10.0]]],
]
const SIZE := 0.64  # of every sandal: as long as a child's foot, and a little over
const RUN := 2.75  # ground covered by one round of the running movement
const WALK := 1.05  # and of the heavy walk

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
## Both fists thrown up and out.
const HOORAY := {"spine": Vector3(-0.06, 0, 0), "head": Vector3(-0.18, 0, 0),
	"hand_l": Vector3(0.36, 1.23, 0.06), "hand_r": Vector3(-0.36, 1.23, 0.06), "elbow_l": Vector3(1.0, -0.5, -0.3), "elbow_r": Vector3(-1.0, -0.5, -0.3),
	"fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "curl_l": 0.95, "curl_r": 0.95}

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
const MOWN := {"5": [[Vector3(-2.6, 0, 0.0), 1.1]], "9": [[Vector3(1.5, 0, 2.6), 0.9]]}

var actors := {}
var things := {}
var puffs: Array[MeshInstance3D] = []
var fx := Effects.new()
var _marks := []  # of the cut being made


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var cut: Array = (CUTS + LOOP).filter(func(one: Array) -> bool: return one[0] == args[1])[0]
	var every := int(args[3]) if args.size() > 3 else 1
	var frames := roundi(cut[3] * FPS)
	var first := int(args[5]) if args.size() > 5 else 0
	var last := mini(int(args[6]), frames) if args.size() > 6 else frames
	await process_frame  # until then nothing has a place in the world
	mown = MOWN.get(cut[2], [])
	_marks = cut[4]
	_build(int(args[2]) if args.size() > 2 else 1920, float(args[4]) if args.size() > 4 else 2.0)
	view.add_child(stage)
	stage.add_child(fx)
	fx.build(view, camera)
	call("set_" + cut[2])
	_film(stage)
	Actor.Puppet.tick = every / FPS
	# Drawn by hand: macOS stops drawing a window that others cover, and then
	# waiting for the next picture never ends.
	RenderingServer.render_loop_enabled = false
	# The scene is played up to where the cut comes in, so that whatever was thrown is on
	# its way. The last few pictures before the first are drawn too: the haze settles.
	var before := maxi(24, ceili((cut[4][0][1] + 0.4) * FPS / every))
	for i in range(-before, ceili(last / float(every))):
		var t := i * every / FPS
		var w := E.line(t, cut[4])
		for puff in puffs:
			puff.visible = false
		fx.clear(t)
		for who in actors:
			actors[who].gaze = null
		RenderingServer.global_shader_parameter_set("breeze", Vector2(t * 1.7, t * 1.36))
		call("shot_" + cut[2], w)
		if has_method("cam_" + cut[0]):
			call("cam_" + cut[0], t, w)
		await process_frame  # the children take their poses
		for who in actors:
			var kid: Actor = actors[who]
			kid.feel_on(every / FPS, camera, view.size.x * view.scaling_3d_scale)
			for side in ["l", "r"]:
				fx.follow(who + side, kid.hand_at.get(side, Vector3.ZERO), kid.shoulder(side))
		if has_method("fx_" + cut[0]):
			call("fx_" + cut[0], t, w)
			camera.force_update_transform()
		if OS.has_environment("FILM_CHECK"):
			_check(t)
			continue
		if i >= first / every - 16:
			RenderingServer.force_draw(false, every / FPS)
		if i * every >= first:
			view.get_texture().get_image().save_jpg(args[0].path_join("%s_%04d.jpg" % [cut[0], i * every]), 0.97)
	quit()


# ------------------------------------------------------------------ helpers

## When in the cut the scene comes to `w`.
func _at(w: float) -> float:
	for i in range(1, _marks.size()):
		if w <= _marks[i][1] or i == _marks.size() - 1:
			return lerpf(_marks[i - 1][0], _marks[i][0], (w - _marks[i - 1][1]) / (_marks[i][1] - _marks[i - 1][1]))
	return 0.0


func _cast(who: String, at: Vector3, yaw: float) -> void:
	var kid := Actor.new()
	stage.add_child(kid)
	kid.cast(who, at, yaw)
	actors[who] = kid


func _act(who: String, pose: Dictionary, mood: String, lift := 0.0) -> void:
	var kid: Actor = actors[who]
	kid.play("idle", 0.2)
	kid.puppet.pose = _lifted(pose, lift)
	kid.puppet.weight = 1.0
	kid.face(mood)


static func _lifted(pose: Dictionary, lift: float) -> Dictionary:
	if lift == 0.0:
		return pose
	var out := pose.duplicate()
	for key in ["pelvis", "hand_l", "hand_r"]:
		out[key] += Vector3(0, lift, 0)
	return out


static func _sit(more: Dictionary) -> Dictionary:
	return SIT.merged(more, true)


## Cheering with the hips `high`: 0.235 squatting to 0.635 standing.
static func _cheer(high: float, more := {}) -> Dictionary:
	var low := clampf((0.635 - high) / 0.4, 0.0, 1.0)
	var pose: Dictionary = E.mix(STAND, SIT, low)
	return pose.merged(HOORAY, true).merged({"pelvis": Vector3(0, high, -0.08 * low), "tilt": Vector3(0.18 * low, 0, 0),
		"hand_l": Vector3(0.35, high + 0.595, 0.06), "hand_r": Vector3(-0.35, high + 0.595, 0.06)}, true).merged(more, true)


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
	_sandal("red", Color("e9e0cc"), Color("d94a36"), SIZE)
	_sandal("green", Color("e9e0cc"), Color("3d9a52"), SIZE)
	_sandal("blue", Color("e9e0cc"), Color("2a78c8"), SIZE)


## Where each sandal of the finished stack stands: red, green, blue.
static func _slot(i: int) -> Transform3D:
	var full := Fx.stack_pose(i, true)
	var share := SIZE / Fx.STACK_SIZE
	return Transform3D(full.basis.scaled(Vector3.ONE * share), full.origin * share)


## The third sandal on its way to its place against the others, touching at `tok`,
## with a hand that is not quite steady; and what the whole stack does then.
func _ease_in(t: float, tok: float) -> void:
	var slot := _slot(1)
	var shiver: float = (1.0 - E.span(t, tok - 0.12, tok)) * 0.0035
	var off: Vector3 = E.keys(t, [[tok - 0.92, Vector3(-0.05, 0.10, 0.01)], [tok - 0.47, Vector3(-0.030, 0.030, 0.005)], [tok - 0.26, Vector3(-0.034, 0.036, 0.005)], [tok, Vector3.ZERO, "in"]])
	off += Vector3(sin(t * 47.0), sin(t * 39.0 + 1.0), 0) * shiver
	var tilt: float = E.keys(t, [[tok - 0.92, 0.20], [tok - 0.42, 0.05], [tok, 0.0]])
	var rock := Transform3D(Basis(Vector3(0.3, 0, 1).normalized(), E.ring(t, tok, 0.05, 13.0, 2.6)), Vector3.ZERO)
	var at := Transform3D(Basis(Vector3.BACK, tilt) * slot.basis, slot.origin + off)
	things.green.transform = rock * at if t >= tok else at
	things.red.transform = rock * _slot(0)
	things.blue.transform = rock * _slot(2)


## The right hand of somebody at the stack's -X side, holding the green sandal by its upper
## end as one would a playing card, wherever that is: fingers over the top and down the sole,
## thumb on the side the foot goes. Once it stands the hand opens and is drawn `off` it.
func _pinch(kid: Actor, off := 0.0) -> Dictionary:
	var at: Transform3D = things.green.global_transform
	var turn := at.basis.orthonormalized()
	var into := kid.skeleton.global_transform.basis.orthonormalized().inverse()
	var inside := -turn.y  # its sole is turned to the others
	var ahead := (inside * 0.84 - turn.x * 0.54).normalized()
	var palm := (-turn.x * 0.84 - inside * 0.54).normalized()
	var top := at.origin + turn.x * 0.23 * SIZE
	var wrist := top - ahead * 0.078 - palm * 0.026 + (turn.x - inside * 0.35) * off
	return {"hand_r": kid.here(wrist), "elbow_r": Vector3(-0.9, -0.3, -0.5), "fingers_r": into * ahead, "palm_r": into * palm,
		"shape_r": Hand.blend(Hand.PINCH, Hand.REACH, off / 0.05), "touch": true}


func _stand(at := Vector3.ZERO) -> void:
	for i in 3:
		things[["red", "green", "blue"][i]].transform = _slot(i).translated(at)


## The light the children have on their faces from the camera's side.
func _bounce(energy: float, along: Vector3) -> void:
	fill.light_energy = energy
	fill.basis = Basis.looking_at(along)


func _five() -> void:
	_cast("jagoan", Vector3(-0.60, 0, -0.10), -14)
	_cast("cepol", Vector3(0.66, 0, -0.22), 204)
	_cast("jilbab", Vector3(-0.36, 0, -0.92), -72)
	_cast("klimis", Vector3(0.34, 0, -0.98), -106)
	_cast("lurus", Vector3(1.30, 0, -0.72), 200)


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


## Puts somebody on a smooth line through marks of [time, place], facing the way
## they go unless `yaw` says otherwise. Gives how far they have come.
func _go(who: String, t: float, marks: Array, yaw = null) -> float:
	var kid: Actor = actors[who]
	kid.position = E.path(t, marks)
	var way := E.path(t + 0.07, marks) - E.path(t - 0.07, marks)
	if yaw == null:
		if Vector2(way.x, way.z).length() > 0.02:
			kid.rotation.y = atan2(-way.z, way.x)
	else:
		kid.rotation.y = deg_to_rad(yaw)
	return _far(who, t, marks)


var _lines := {}

func _far(who: String, t: float, marks: Array) -> float:
	var from: float = marks[0][0] - 0.6
	if not _lines.has(who):
		var sums := PackedFloat32Array([0.0])
		var was := E.path(from, marks)
		for i in 600:
			var now := E.path(from + (i + 1) / 60.0, marks)
			sums.append(sums[-1] + Vector2(now.x - was.x, now.z - was.z).length())
			was = now
		_lines[who] = sums
	var at := clampf((t - from) * 60.0, 0.0, 599.0)
	return lerpf(_lines[who][int(at)], _lines[who][int(at) + 1], fposmod(at, 1.0))


## Dust from the heels of somebody running along `marks`, in puffs first to first + 3.
func _heels(who: String, t: float, marks: Array, first: int, size := 0.16, start := -9.0, round := RUN) -> void:
	var shown := 0
	var gone := _far(who, t, marks)
	var back := 0.0
	while back < 0.7 and shown < 4:
		back += 1.0 / 60.0
		var before := _far(who, t - back, marks)
		if floorf(before / (round / 2.0)) < floorf(gone / (round / 2.0)):
			var at := E.path(t - back, marks)
			var n := int(floorf(gone / (round / 2.0)))
			if t - back > start and at.y < 0.05:
				_kick_up(first + n % 4, at, back, size)
				shown += 1
			gone = before


## The streak behind something thrown: `at` gives its place at a time.
func _ribbon(name: String, at: Callable, t: float, long := 0.10, wide := 0.05, bright := 0.30) -> void:
	fx.streak(name, at, t, long * 1.5, "blue", wide * 1.6, bright * 2.6)


## Where something hits, `age` seconds old.
func _flash(name: String, where: Vector3, age: float, size := 1.0) -> void:
	fx.burst(name, where, age, size)


## The camera knocked about, `age` seconds after a hit.
func _quake(age: float, size := 0.03, fade := 7.0) -> void:
	if age >= 0.0:
		var e := size * exp(-age * fade)
		camera.position += camera.basis * Vector3(sin(age * 83.0), cos(age * 71.0), 0) * e
		camera.rotate_object_local(Vector3.BACK, sin(age * 61.0) * e * 0.7)


## Everyone in `who` keeps their eyes on a place.
func _watch(who: Array, at: Vector3) -> void:
	for one in who:
		actors[one].gaze = at


## Someone alone in the picture, throwing past the camera: `leave` is when it goes.
func _pitch(who: String, t: float, leave: float, to: Vector3, step := 0.45) -> void:
	var kid: Actor = actors[who]
	if not kid.has_meta("home"):
		kid.set_meta("home", kid.position)
	var a := kid.rotation.y
	kid.position = (kid.get_meta("home") as Vector3) + Vector3(cos(a), 0, -sin(a)) * step * E.span(t, leave - 0.32, leave + 0.10)
	_hurl(who, t, leave)
	kid.gaze = to
	_fly("thrown", things.throw, t, leave, leave + 0.22, to, 0.06, 20.0, 0.42)


## The throw alone: `leave` is when the hand lets go.
func _hurl(who: String, t: float, leave: float) -> void:
	var kid: Actor = actors[who]
	kid.play("idle", 0.2)
	var u := clampf((t - leave + 0.13) / 0.13, 0.0, 1.0) if t < leave else 1.0 + (t - leave) / 0.16
	kid.puppet.pose = _throwing(u)
	kid.puppet.weight = 1.0
	kid.face("gigit" if t < leave - 0.10 else "garang")


## Somebody's own sandal in a hand, held by the heel as the game does it.
func _grip(who: String, name: String, side := "r") -> Dictionary:
	return actors[who].hold(things[name], side, Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)).scaled_local(Vector3.ONE * SIZE), Vector3(0, 0.055, 0.030)))


func _blue_sandal(name: String) -> Node3D:
	return _sandal(name, Color("9fd0f2"), Color("2f6fd1"), SIZE)


func _hen(name: String) -> void:
	var hen := Hen.new()
	stage.add_child(hen)
	things[name] = hen


## One dip and rise for every time in `marks`.
static func _pecks(t: float, marks: Array, long := 0.16) -> float:
	var out := 0.0
	for at in marks:
		out = maxf(out, 1.0 - absf(t - at) / long)
	return E.curve(clampf(out, 0.0, 1.0), "smooth")


## Quick turns of a bird's head: marks of [time, radians].
static func _darts(t: float, marks: Array) -> float:
	var out: float = marks[0][1]
	for i in range(1, marks.size()):
		out = lerpf(out, marks[i][1], E.span(t, marks[i][0], marks[i][0] + 0.07))
	return out


## Feathers shaken loose, drifting down from `at`.
func _make_feathers(name: String, count: int) -> void:
	var out := []
	for i in count:
		var k := MeshKit.new()
		k.leaf(Vector3(-0.03, 0, 0), Vector3(1, 0, 0), Vector3.UP, 0.07, 0.024, Color("a4502a").lerp(Color("e0a060"), fposmod(i * 0.618, 1.0)), 0.35, 0.0)
		out.append(k.node(stage, 0.0012))
	things[name] = out


func _feathers(name: String, at: Vector3, age: float, way := Vector3.ZERO) -> void:
	for i in things[name].size():
		var node: Node3D = things[name][i]
		var a: float = i * 2.4
		var s := maxf(age - 0.02 * i, 0.0)
		node.visible = s > 0.0
		var out := (Vector3(cos(a), 0.9 + 0.5 * fposmod(i * 0.38, 1.0), sin(a)) * 0.55 + way * 0.35) * (1.0 - exp(-s * 3.5))
		var sway := Vector3(sin(s * 4.0 + a), 0, cos(s * 3.4 + a)) * 0.09 * minf(s, 1.0)
		node.position = at + out + sway + Vector3(0, -0.34 * maxf(0.0, s - 0.15), 0)
		node.position.y = maxf(node.position.y, 0.012)
		node.rotation = Vector3(sin(s * 4.0 + a) * 0.9, a + s * 1.5, cos(s * 3.4 + a) * 0.8)


## Clods of earth: made once, thrown up from `at`, `s` seconds after.
func _make_clods(name: String, count: int, speed := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = count
	var clods := []
	for i in count:
		var clod := MeshKit.new()
		Props.rock(clod, rng.randf_range(0.006, 0.020), Color("8a5a38").darkened(rng.randf() * 0.3))
		var a := rng.randf() * TAU
		clods.append([clod.node(stage, 0.0012), Vector3(cos(a) * rng.randf_range(0.4, 1.8), rng.randf_range(1.2, 3.6), sin(a) * rng.randf_range(0.4, 1.8)) * speed, rng.randf() * TAU])
	things[name] = clods


func _clods(name: String, at: Vector3, s: float, way := Vector3.ZERO) -> void:
	for clod in things[name]:
		var v: Vector3 = clod[1] + way
		var fell := (v.y + sqrt(v.y * v.y + 0.98)) / 9.8
		var flown := minf(s, fell)
		clod[0].visible = s > 0.0
		clod[0].position = Vector3(at.x + v.x * flown, maxf(0.05 + v.y * s - 4.9 * s * s, 0.004), at.z + v.z * flown)
		clod[0].rotation = Vector3(clod[2] + flown * 9.0, clod[2], flown * 7.0)


## A burst of dust over `at`: puffs first to first + count.
func _burst(at: Vector3, age: float, s: float, first: int, count: int, size := 1.0, stay := 2.2) -> void:
	var u := 1.0 - exp(-s * 4.2)
	var gone: float = 1.0 - E.span(age, stay * 0.35, stay)
	for i in count:
		var a := i * 2.39996
		var share := fposmod(i * 0.618, 1.0)
		var far := (0.30 + 0.62 * share) * u * size
		var tall := (0.08 + 0.42 * fposmod(i * 0.382, 1.0) * u * (1.0 - share * 0.6)) * size
		_puff(first + i, at + Vector3(cos(a) * far * 1.2, tall, sin(a) * far) + Vector3(0.10, 0.03, 0) * maxf(0.0, age),
			(0.10 + 0.42 * u * (0.7 + 0.5 * fposmod(i * 0.77, 1.0))) * size, 0.0 if age < 0.0 else 0.38 * gone * E.span(age, 0.0, 0.05))


## Runs somebody along `marks`, each in their own way. What `over` has is laid on
## top: a lean or a turn of the head is added, anything else takes its place.
func _run(who: String, t: float, marks: Array, mood: String, over := {}, weight := 1.0, yaw = null) -> float:
	var kid: Actor = actors[who]
	var gone := _go(who, t, marks, yaw)
	kid.play("idle", 0.2)
	kid.puppet.pose = E.mix(_stride(who, gone), _over(_stride(who, gone), over), weight)
	kid.puppet.weight = 1.0
	kid.face(mood)
	return gone


func _stride(who: String, gone: float, effort := 1.0) -> Dictionary:
	return Stride.pose(who, gone + CASTING.find(who) * 0.69, RUN, effort)


## Out of a run, or back into one: `share` of the way from it to `pose`.
func _from_run(who: String, gone: float, pose: Dictionary, share: float) -> void:
	var kid: Actor = actors[who]
	kid.play("idle", 0.2)
	kid.puppet.pose = E.mix(_stride(who, gone), E.shaped(pose), clampf(share, 0.0, 1.0)) if share < 1.0 else pose
	kid.puppet.weight = 1.0


## Throwing with the hand on `side`: u from 0, drawn right back, through 1, as it
## leaves the hand, to 2, swung through.
static func _throwing(u: float, side := "r") -> Dictionary:
	var s := 1.0 if side == "l" else -1.0
	var o := "r" if side == "l" else "l"
	var base := {"firm": true, "pelvis": Vector3(0, 0.55, -0.06), "knee_l": Vector3(0.25, 0.1, 1.0), "knee_r": Vector3(-0.25, 0.1, 1.0)}
	var far := {"tilt": Vector3(-0.12, s * 0.50, 0), "spine": Vector3(-0.22, s * 0.70, 0), "head": Vector3(0.12, -s * 1.10, 0), "hand_" + side: Vector3(s * 0.34, 1.22, -0.40), "elbow_" + side: Vector3(s, 0.1, -0.5), "hand_" + o: Vector3(-s * 0.02, 1.04, 0.52), "elbow_" + o: Vector3(-s * 0.6, -0.8, 0),
		"foot_" + o: Vector3(-s * 0.10, 0.18, 0.34), "foot_" + side: Vector3(s * 0.14, 0.05, -0.20), "toe_" + o: Vector3(-0.35, -s * 0.1, 0), "toe_" + side: Vector3(0.1, s * 0.6, 0),
		"fingers_" + side: Vector3(s * 0.25, 0.80, -0.45), "palm_" + side: Vector3(0, 0.45, 0.85), "shape_" + side: Hand.GRIP, "fingers_" + o: Vector3(0, 0.35, 0.9), "palm_" + o: Vector3(s * 0.3, -0.9, 0.3), "shape_" + o: Hand.REACH}
	var loose := {"tilt": Vector3(0.22, -s * 0.22, 0), "spine": Vector3(0.34, -s * 0.52, 0), "head": Vector3(-0.30, s * 0.60, 0), "hand_" + side: Vector3(s * 0.10, 1.12, 0.56), "elbow_" + side: Vector3(s, 0.2, 0.0), "hand_" + o: Vector3(-s * 0.36, 0.80, -0.20), "elbow_" + o: Vector3(-s * 0.7, 0.1, -1.0),
		"foot_" + o: Vector3(-s * 0.12, 0.05, 0.36), "foot_" + side: Vector3(s * 0.13, 0.12, -0.36), "toe_" + o: Vector3(0, -s * 0.1, 0), "toe_" + side: Vector3(0.95, s * 0.2, 0),
		"fingers_" + side: Vector3(0, 0.05, 1.0), "palm_" + side: Vector3(0, -1.0, 0.1), "shape_" + side: Hand.FLAT, "fingers_" + o: Vector3.ZERO, "palm_" + o: Vector3.ZERO, "shape_" + o: Hand.FIST}
	var done := loose.merged({"spine": Vector3(0.62, -s * 0.66, 0), "tilt": Vector3(0.34, -s * 0.34, 0), "head": Vector3(-0.62, s * 0.75, 0), "hand_" + side: Vector3(-s * 0.16, 0.60, 0.40), "elbow_" + side: Vector3(s, 0.3, -0.3), "foot_" + side: Vector3(s * 0.14, 0.34, -0.42), "toe_" + side: Vector3(1.5, 0, 0), "shape_" + side: Hand.LOOSE,
		"fingers_" + side: Vector3(-s * 0.4, -0.7, 0.4), "palm_" + side: Vector3(-s * 0.3, -0.3, -0.9)}, true)
	return base.merged(E.mix(far, loose, E.curve(clampf(u, 0.0, 1.0), "in") if u < 1.0 else 1.0) if u <= 1.0 else E.mix(loose, done, E.curve(clampf(u - 1.0, 0.0, 1.0), "out")), true)


## The same pose with left and right changed over.
static func _mirrored(pose: Dictionary) -> Dictionary:
	var out := {}
	for key: String in pose:
		var value = pose[key]
		if key in ["spine", "head", "tilt"]:
			value = Vector3(value.x, -value.y, -value.z)
		elif value is Vector3:
			value = value * (Vector3(1, -1, 1) if key.begins_with("toe_") else Vector3(-1, 1, 1))
		out[key.left(-1) + ("r" if key.ends_with("_l") else "l") if key.ends_with("_l") or key.ends_with("_r") else key] = value
	return out


static func _over(pose: Dictionary, more: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	for key in more:
		out[key] = pose[key] + more[key] if key in ["spine", "head", "tilt"] and pose.has(key) else more[key]
		if key.begins_with("curl_"):
			out.erase("shape_" + key.right(1))
	return out


const CASTING := ["jagoan", "cepol", "jilbab", "lurus", "klimis", "ketua", "cepak", "bob", "kepang", "jambul"]


## Arms in the air and waving, for somebody running for dear life.
static func _flail(t: float, off := 0.0) -> Dictionary:
	var a := sin(t * 17.0 + off)
	var b := sin(t * 17.0 + off + 2.1)
	return {"spine": Vector3(-0.08, 0, 0), "head": Vector3(-0.16, 0.12 * a, 0.08 * b), "hand_l": Vector3(0.36 + 0.05 * a, 1.17 + 0.07 * b, 0.10 + 0.08 * a), "hand_r": Vector3(-0.36 + 0.05 * b, 1.17 + 0.07 * a, 0.10 + 0.08 * b),
		"elbow_l": Vector3(1.0, -0.5, -0.2), "elbow_r": Vector3(-1.0, -0.5, -0.2), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.05, "curl_r": 0.05}


## An arm drawn back over the shoulder with a sandal in it.
static func _aimed(t: float, off := 0.0) -> Dictionary:
	return {"spine": Vector3.ZERO, "hand_r": Vector3(-0.34, 1.16 + 0.03 * sin(t * 17.0 + off), -0.06), "elbow_r": Vector3(-1.0, -0.3, 0.1), "fingers_r": Vector3(-0.1, 0.8, -0.6), "palm_r": Vector3(0.2, 0.6, 0.8), "curl_r": 0.6}


## The world's own time at `t`, smooth through marks of [time, world time].
static func _clock(t: float, marks: Array) -> float:
	var line := []
	for mark in marks:
		line.append([mark[0], Vector3(mark[1], 0, 0)])
	return E.path(t, line).x


var _left := {}  # how each thrown thing lay in the hand as it left

## In a hand until `leave`, then through the air to `to` at `arrive` and on past it.
## Gives where it is.
func _fly(name: String, grip: Dictionary, t: float, leave: float, arrive: float, to: Vector3, high := 0.25, rate := 15.0, bright := 0.30) -> Vector3:
	var thing: Node3D = things[name]
	grip.on = t < leave
	if t < leave:
		_left.erase(name)
		_ribbon(name + "_trail", func(_t: float) -> Vector3: return Vector3.ZERO, t, 0.0, 0.0, 0.0)
		return thing.global_position
	if not _left.has(name):
		_left[name] = thing.global_transform
	var from: Transform3D = _left[name]
	var line := func(when: float) -> Vector3:
		var u: float = maxf(when - leave, 0.0) / (arrive - leave)
		return from.origin.lerp(to, u) + Vector3(0, 4.0 * high * u * (1.0 - u), 0)
	var s := t - leave
	var along := (to - from.origin) * Vector3(1, 0, 1)
	var level := Basis(Vector3.UP, atan2(-along.z, along.x)) * Basis(Vector3.RIGHT, 0.22)
	var lying := from.basis.orthonormalized().slerp(level, E.span(s, 0.0, 0.10))
	thing.global_transform = Transform3D((Basis(Vector3.UP, rate * s) * lying).scaled_local(Vector3.ONE * SIZE), line.call(t))
	_ribbon(name + "_trail", line, t, minf(0.10, s), 0.05, bright)
	return thing.global_position


## Caught: from the air into the hand of `grip` as from `when`.
func _caught(name: String, grip: Dictionary, t: float, when: float) -> void:
	if t < when:
		grip.on = false
		grip.from = null
		return
	if grip.from == null:
		grip.from = things[name].global_transform
	grip.on = true
	grip.share = E.span(t, when, when + 0.07)
	_ribbon(name + "_trail", func(_t: float) -> Vector3: return Vector3.ZERO, t, 0.0, 0.0, 0.0)


var _seen := {}

## With FILM_CHECK set nothing is drawn: anything that jumps from one picture to
## the next is named instead.
func _check(t: float) -> void:
	var now := {}
	for who in actors:
		var kid: Actor = actors[who]
		kid.wanted = ["pelvis", "head", "hand_l", "hand_r", "foot_l", "foot_r"]
		for bone in kid.places:
			now[who + "." + bone] = kid.places[bone]
	for name in things:
		if things[name] is Node3D and things[name].visible:
			now[name] = things[name].global_position
	for key in now:
		var was: Array = _seen.get(key, [])
		if was.size() == 2 and t > 0.0:
			var jerk: float = (now[key] - was[1] * 2.0 + was[0]).length()
			if jerk > 0.09:
				print("JUMP %.3f %s %.2f" % [t, key, jerk])
		if key.contains(".foot") and now[key].y < 0.005 and t >= 0.0:
			print("UNDER %.3f %s %.2f" % [t, key, now[key].y])
		_seen[key] = [was[-1], now[key]] if was else [now[key]]

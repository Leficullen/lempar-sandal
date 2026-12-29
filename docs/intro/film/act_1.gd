extends "crew.gd"
## The stack goes up, and comes down.

const HIT := 0.72  # in shot 3
const HAND_FLAT := {"fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO}


# ------------------------------------------------------------------ from far away to the last sandal

const TOK := 3.85  # when it stands
const SHADE := 5.05  # when something passes in front of the sun

func set_open() -> void:
	_five()
	_three()
	_hen("hen")
	_hen("far")
	for one in [["a", Vector3(-1.32, 0.02, 0.30), 35.0, "ffd23f", "d5352c"], ["b", Vector3(-1.12, 0.02, 0.44), 80.0, "ffd23f", "d5352c"],
			["c", Vector3(1.36, 0.02, 0.42), 200.0, "9fd0f2", "2f6fd1"], ["d", Vector3(0.92, 0.02, -1.25), 130.0, "b5dd8c", "3d9a52"], ["e", Vector3(1.52, 0.02, 0.30), 160.0, "f3a6bd", "d9688c"]]:
		_sandal(one[0], Color(one[3]), Color(one[4]), 0.58).transform = _flat(one[1], one[2], 0.58)
	# Seen only by its shadow.
	var passing := _sandal("over", Color.WHITE, Color.WHITE, 2.4)
	for mesh: GeometryInstance3D in passing.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_bounce(0.45, Vector3(-0.35, -0.35, -1.0))
	actors.jagoan.position = Vector3(-0.50, 0, -0.04)
	actors.cepol.position = Vector3(0.56, 0, -0.14)
	actors.jilbab.position = Vector3(-0.17, 0, -1.02)
	actors.klimis.position = Vector3(0.17, 0, -1.10)
	_near_leaves()
	heavens.set_shader_parameter("dusk", 0.45)


## What we look past, far off, before we go in: a branch of bamboo at the edge of the yard.
func _near_leaves() -> void:
	var s := MeshKit.new()
	var l := MeshKit.new()
	Props.bamboo(s, l, 4)
	for k in [s, l]:
		var node: MeshInstance3D = k.node(stage, 0.004)
		node.position = Vector3(0.2, 0, 9.4)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		things["near_" + str(node.get_instance_id())] = node


func shot_open(t: float) -> void:
	var boy: Actor = actors.jagoan
	# The third one off the ground, turned over, and in towards the other two.
	if t < TOK - 0.92:
		things.red.transform = _slot(0)
		things.blue.transform = _slot(2)
		var lying := _flat(Vector3(-0.24, 0.016, 0.22), 160, SIZE)
		_ease_in(TOK - 0.92, TOK)
		var start: Transform3D = things.green.transform
		var held := Transform3D(start.basis.orthonormalized().rotated(Vector3.BACK, 0.7).scaled_local(Vector3.ONE * SIZE), Vector3(-0.24, 0.42, 0.20))
		things.green.transform = lying.interpolate_with(held, E.span(t, 0.95, 1.55, "smooth")) if t < 1.9 else held.interpolate_with(start, E.span(t, 1.9, TOK - 0.92, "smooth"))
	else:
		_ease_in(t, TOK)

	var pick := _sit({"pelvis": Vector3(0, 0.245, -0.06), "tilt": Vector3(0.40, 0, 0), "spine": Vector3(0.60, -0.1, 0), "head": Vector3(-0.30, 0, 0), "hand_l": boy.here(Vector3(-0.30, 0.09, 0.20)),
		"elbow_l": Vector3(1, 0.4, 0), "fingers_l": Vector3(-0.1, -0.35, 0.9), "palm_l": Vector3(0, -0.9, -0.35), "curl_l": 0.45})
	var grip := _sit({"tilt": Vector3(0.34, 0, 0), "spine": Vector3(0.44, -0.30, 0), "head": Vector3(-0.58, 0.32, 0.10)}).merged(_behind_sole(boy), true)
	var open := _with(grip, _behind_sole(boy, Vector3(-0.10, 0.02, 0.0)))
	open.shape_l = Hand.FLAT
	var hover := _sit({"tilt": Vector3(0.30, 0, 0), "spine": Vector3(0.34, -0.1, 0), "head": Vector3(-0.52, 0.1, 0), "hand_l": Vector3(0.22, 0.34, 0.36), "hand_r": Vector3(-0.22, 0.34, 0.36),
		"fingers_l": Vector3(0, 0.45, 0.9), "fingers_r": Vector3(0, 0.45, 0.9), "palm_l": Vector3(-0.2, -0.85, 0.4), "palm_r": Vector3(0.2, -0.85, 0.4), "shape_l": Hand.FLAT, "shape_r": Hand.FLAT})
	var glad := _sit({"pelvis": Vector3(0, 0.25, -0.10), "spine": Vector3(0.22, 0, 0), "head": Vector3(-0.46, 0.25, 0.06), "hand_l": Vector3(0.17, 0.52, 0.27), "hand_r": Vector3(-0.17, 0.52, 0.27), "elbow_l": Vector3(0.7, -1.0, -0.1), "elbow_r": Vector3(-0.7, -1.0, -0.1),
		"fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "shape_l": Hand.FIST, "shape_r": Hand.FIST})
	var stop := _sit({"pelvis": Vector3(0, 0.26, -0.10), "spine": Vector3(0.06, 0.25, 0), "head": Vector3(-0.62, 0.75, 0), "hand_l": Vector3(0.23, 0.42, 0.28)})
	_act("jagoan", E.limber(t, [[0.45, SIT], [0.85, pick], [1.0, pick], [1.5, grip], [TOK + 0.12, grip], [TOK + 0.34, open, "out"], [TOK + 0.55, hover], [TOK + 0.85, hover], [TOK + 1.05, glad, "out"], [SHADE + 0.18, glad], [SHADE + 0.38, stop, "out"]]),
		E.blink(t, [0.7, 2.3], E.steps(t, [[0, "biasa"], [0.8, "fokus"], [2.4, "melet"], [TOK, "fokus"], [TOK + 0.24, "kaget"], [TOK + 0.78, "senang"], [SHADE + 0.22, "kaget"]])), sin(t * 2.4) * 0.002)

	# Si Cepol tells him where, then holds her breath behind her fists.
	var say := _sit({"spine": Vector3(0.40, 0.1, 0), "head": Vector3(-0.50 + 0.05 * sin(t * 9.0), 0, 0), "hand_r": Vector3(-0.16, 0.36 + 0.03 * sin(t * 9.0), 0.46), "elbow_r": Vector3(-1, -0.3, 0), "fingers_r": Vector3(0.1, -0.45, 0.9), "palm_r": Vector3(0.3, -0.9, -0.3), "shape_r": Hand.POINT})
	var held := _sit({"spine": Vector3(0.34, 0, 0), "head": Vector3(-0.50, 0, 0), "hand_l": Vector3(0.060, 0.41, 0.36), "hand_r": Vector3(-0.060, 0.41, 0.36), "elbow_l": Vector3(0.7, -0.9, 0.1), "elbow_r": Vector3(-0.7, -0.9, 0.1),
		"fingers_l": Vector3(-0.3, 0.9, 0.1), "fingers_r": Vector3(0.3, 0.9, 0.1), "palm_l": Vector3(-0.8, -0.2, -0.5), "palm_r": Vector3(0.8, -0.2, -0.5), "curl_l": 0.85, "curl_r": 0.85})
	var tight := _with(held, {"pelvis": Vector3(0, 0.225, -0.10), "spine": Vector3(0.42, 0, 0), "head": Vector3(-0.60, 0, 0)})
	var see := _sit({"pelvis": Vector3(0, 0.26, -0.10), "spine": Vector3(0.06, 0, 0), "head": Vector3(-0.66, -0.35, 0)})
	_act("cepol", E.limber(t, [[0.3, SIT], [0.6, say], [2.1, say], [2.5, held], [TOK - 0.07, tight], [TOK + 0.75, tight], [TOK + 0.98, glad, "out"], [SHADE + 0.12, glad], [SHADE + 0.32, see, "out"]]),
		E.blink(t, [1.5, 3.1, TOK + 0.7], E.steps(t, [[0, "semangat"], [2.3, "fokus"], [3.3, "kaget"], [TOK + 0.72, "senang"], [SHADE + 0.16, "kaget"]])), sin(t * 41.0) * 0.0010 * E.span(t, 3.0, 3.3) * (1.0 - E.span(t, TOK - 0.1, TOK + 0.1)))

	# Jilbab steadies the two that stand; Klimis thinks it goes the other way round.
	var guard := _sit({"spine": Vector3(0.50, 0, 0), "head": Vector3(-0.60, 0, 0), "hand_l": Vector3(0.17, 0.30, 0.50), "hand_r": Vector3(-0.17, 0.30, 0.50), "fingers_l": Vector3(-0.25, -0.1, 0.95), "fingers_r": Vector3(0.25, -0.1, 0.95), "palm_l": Vector3(-0.95, 0, -0.2), "palm_r": Vector3(0.95, 0, -0.2), "shape_l": Hand.REACH, "shape_r": Hand.REACH})
	var lean := _sit({"spine": Vector3(0.48, 0, 0), "head": Vector3(-0.64, 0, 0)})
	var turnabout := sin(t * 7.0)
	var show := _sit({"spine": Vector3(0.32, 0, 0), "head": Vector3(-0.52, 0.12 * turnabout, 0.08), "hand_l": Vector3(0.20, 0.46 + 0.04 * turnabout, 0.40), "fingers_l": Vector3(-0.2, 0.3, 0.9), "palm_l": Vector3(-0.8, 0.4 * turnabout, 0), "shape_l": Hand.FLAT})
	_act("jilbab", E.limber(t, [[0.0, guard], [1.6, guard], [2.0, SIT], [3.2, lean], [TOK + 0.80, lean], [TOK + 1.05, glad, "out"], [SHADE + 0.20, glad], [SHADE + 0.40, see, "out"]]),
		E.blink(t, [1.1, 2.6], E.steps(t, [[0, "fokus"], [1.9, "senang"], [2.8, "fokus"], [TOK + 0.3, "kaget"], [TOK + 0.8, "senang"], [SHADE + 0.24, "kaget"]])))
	_act("klimis", E.limber(t, [[0.2, SIT], [0.5, show], [2.0, show], [2.4, SIT], [3.3, lean], [TOK + 0.86, lean], [TOK + 1.10, glad, "out"], [SHADE + 0.26, glad], [SHADE + 0.46, see, "out"]]),
		E.blink(t, [2.2], E.steps(t, [[0, "semangat"], [2.3, "biasa"], [3.1, "fokus"], [TOK + 0.34, "kaget"], [TOK + 0.86, "senang"], [SHADE + 0.30, "kaget"]])))
	var peep := _with(STAND, {"pelvis": Vector3(0, 0.575, -0.08), "tilt": Vector3(0.25, 0, 0), "spine": Vector3(0.36, 0, 0), "head": Vector3(-0.48, 0, 0), "hand_l": Vector3(0.14, 0.41, 0.10), "hand_r": Vector3(-0.14, 0.41, 0.10),
		"knee_l": Vector3(0.1, 0, 1), "knee_r": Vector3(-0.1, 0, 1), "fingers_l": Vector3(0, -0.9, 0.3), "fingers_r": Vector3(0, -0.9, 0.3), "palm_l": Vector3(-0.2, -0.2, -0.9), "palm_r": Vector3(0.2, -0.2, -0.9), "touch": true})
	_act("lurus", E.limber(t, [[TOK + 0.80, peep], [TOK + 1.05, _with(peep, {"pelvis": Vector3(0, 0.60, -0.05), "tilt": Vector3(0.14, 0, 0), "head": Vector3(-0.40, 0, 0.10)})], [SHADE + 0.14, _with(peep, {"pelvis": Vector3(0, 0.60, -0.05), "tilt": Vector3(0.14, 0, 0), "head": Vector3(-0.40, 0, 0.10)})], [SHADE + 0.36, _with(STAND, {"head": Vector3(-0.28, -0.3, 0)})]]),
		E.blink(t, [1.8], E.steps(t, [[0, "senang"], [2.6, "fokus"], [TOK + 0.82, "senang"], [SHADE + 0.18, "kaget"]])))
	if t < TOK + 0.6:
		_watch(["jagoan", "cepol", "jilbab", "klimis", "lurus"], things.green.global_position)

	# The hens have the rest of the yard.
	var hen_way := [[0.0, Vector3(-2.3, 0, 1.6)], [1.0, Vector3(-2.3, 0, 1.6)], [2.4, Vector3(-1.7, 0, 1.45)], [2.6, Vector3(-1.68, 0, 1.45)], [6.0, Vector3(-1.66, 0, 1.45)]]
	things.hen.pose(E.path(t, hen_way), -14.0, {"walked": clampf(_far("hen", t, hen_way) - _far("hen", 0.0, hen_way), 0.0, 9.0), "pace": E.span(t, 0.95, 1.15) * (1.0 - E.span(t, 2.3, 2.6)), "peck": _pecks(t, [0.28, 0.56, 2.9, 3.2]),
		"look": _darts(t, [[0, 0.0], [0.75, 0.5], [1.25, -0.4], [2.2, 0.3]]) * (1.0 - _pecks(t, [0.28, 0.56, 2.9, 3.2]))})
	things.far.pose(Vector3(2.6, 0, 0.9), 150.0, {"peck": _pecks(t, [0.12, 0.45, 1.3, 1.6, 2.4]), "look": _darts(t, [[0, 0.0], [0.8, 0.6], [1.9, -0.8], [2.8, 0.0]])})

	# A shadow slides over them: something is in the air, out of the sun.
	var pass_by: float = E.span(t, SHADE, SHADE + 0.60, "line")
	var to_sun := sun.basis.z
	var across := to_sun.cross(Vector3.UP).normalized()
	var line := Vector3(-1.9, 0.30, 0.35).lerp(Vector3(1.7, 0.30, 0.05), pass_by)
	things.over.visible = t > SHADE - 0.05
	things.over.transform = Transform3D(Basis(to_sun, 0.5 + pass_by * 2.5) * Basis(across, to_sun, across.cross(to_sun)).scaled_local(Vector3.ONE * 2.4), line + to_sun * 3.2)

	# One long way in, as steady as a breath held: every second brings us nearer by the same share.
	var u: float = E.span(t, -0.25, TOK - 0.35, "smooth")
	var back: float = E.span(t, TOK + 0.55, TOK + 1.15, "smooth")
	var far := 13.5 * pow(1.40 / 13.5, u) + 0.40 * back
	var up := lerpf(0.30, 0.10, u) - 0.02 * back
	var turn := lerpf(0.34, -0.10, u)
	var to := Vector3(0.30, 1.35, -0.6).lerp(Vector3(0.02, 0.37, 0.0), E.curve(u, "out")) + Vector3(0, 0.11, 0) * back
	_shoot(to + Vector3(sin(turn) * cos(up), sin(up), cos(turn) * cos(up)) * far + _hand_held(t, 0.002), to, lerpf(40.0, 37.0, u), far, lerpf(9.0, 0.5, E.span(u, 0.0, 0.9)), 1.2 * u, lerpf(0.02, 0.06, u))


# ------------------------------------------------------------------ shot 3

func set_3() -> void:
	_five()
	_three()
	_blue_sandal("thrown")
	_hen("hen")
	_make_feathers("plumes", 14)
	_make_puffs(44)
	_make_clods("clods", 46)
	things.fell = [-1.0, -1.0, -1.0]
	actors.jagoan.position = Vector3(-0.52, 0, -0.06)
	actors.cepol.position = Vector3(0.56, 0, -0.16)
	for who in actors:
		actors[who].set_meta("home", actors[who].position)
	_bounce(0.45, Vector3(-0.35, -0.35, -1.0))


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
	return Vector3(-2.3, 1.55, 1.15).lerp(Vector3(-0.03, 0.17, 0.05), way) + Vector3(0, 0.45 * way * (1.0 - way), 0)


static func _tumbling(way: float) -> Transform3D:
	var turn := Basis(Vector3(0.25, 0.3, -0.92).normalized(), 2.4 + way * 9.5) * Basis(Vector3.RIGHT, 0.7)
	return Transform3D(turn.scaled_local(Vector3.ONE * SIZE), _incoming(way))


func shot_3(t: float) -> void:
	var age := t - HIT
	var s := _slow(age)
	var in_air := func(when: float) -> float: return E.keys(when, [[0.0, 0.0], [0.13, 0.30, "line"], [0.50, 0.56, "line"], [HIT, 1.0, "in"]])
	var way: float = in_air.call(t)
	things.red.transform = _thrown(_slot(0), Vector3(0.40, 3.05, 0.75), Vector3(0.8, 0.2, 0.5), -9.5, SIZE, s)
	things.green.transform = _thrown(_slot(1), Vector3(-0.85, 2.6, 0.55), Vector3(0.2, 0.4, 0.9), 10.5, SIZE, s)
	things.blue.transform = _thrown(_slot(2), Vector3(0.95, 3.2, -0.45), Vector3(0.3, -0.3, 0.9), -8.0, SIZE, s)
	things.thrown.transform = _tumbling(way) if age < 0.0 else _thrown(_tumbling(1.0), Vector3(0.85, 1.9, 0.85), Vector3(0.3, 0.9, 0.3), 9.0, SIZE, s)

	# Hands up, over they go, and there they sit.
	var out: float = E.span(age, 0.02, 0.10, "out")
	for one in [["jagoan", 0.0, Vector3(-0.17, 0, -0.07), 0.95], ["cepol", 0.04, Vector3(0.17, 0, -0.10), -0.15], ["jilbab", 0.10, Vector3(0, 0, -0.14), 0.75], ["klimis", 0.13, Vector3(0, 0, -0.14), 0.75]]:
		var who: String = one[0]
		var late: float = one[1]
		var kid: Actor = actors[who]
		var stare := _sit({"pelvis": Vector3(0, 0.26, -0.10), "head": Vector3(-0.50, one[3], 0), "spine": Vector3(0.08, one[3] * 0.35, 0)})
		var shield := _sit(SHIELD.merged({"hand_l": Vector3(0.10, 0.74, 0.34), "hand_r": Vector3(-0.08, 0.66, 0.36)}, true))
		var tip := _with(shield, {"pelvis": Vector3(0, 0.27, -0.24), "tilt": Vector3(-0.35, 0, 0), "foot_l": Vector3(0.19, 0.15, 0.12), "foot_r": Vector3(-0.17, 0.12, 0.16), "toe_l": Vector3(-0.4, 0.4, 0), "toe_r": Vector3(-0.3, -0.4, 0),
			"hand_l": Vector3(0.36, 0.62, 0.02), "hand_r": Vector3(-0.36, 0.60, 0.04), "elbow_l": Vector3(0.8, -0.4, -0.5), "elbow_r": Vector3(-0.8, -0.4, -0.5), "curl_l": 0.1, "curl_r": 0.1}).merged(HAND_FLAT, true)
		var sat := _with(FALLEN, {"head": Vector3(-0.05, one[3], 0), "spine": Vector3(0.12, one[3] * 0.2, 0)})
		_act(who, E.limber(age - late, [[0.02, stare], [0.12, shield, "out"], [0.48, shield], [1.00, tip], [1.32, FALLEN, "in"], [1.80, FALLEN], [2.15, sat]]),
			E.blink(t, [HIT + 2.05 + late * 2.0], E.steps(age - late, [[-9, "kaget"], [0.03, "aduh"], [1.70, "pusing" if who == "klimis" else "kaget"]])),
			E.ring(age, 1.32 + late, 0.012, 20.0, 9.0))
		kid.position = kid.get_meta("home") + (one[2] as Vector3) * (out * 0.35 + E.span(age, 0.7, 1.35) * 0.65)
		if who == "klimis":
			kid.stars(age > 1.7, age)
	# Lurus throws up her arms, then clutches her head.
	var guard := _with(STAND, {"pelvis": Vector3(0, 0.59, -0.08), "spine": Vector3(-0.10, 0, 0), "head": Vector3(0.1, 0.2, 0), "hand_l": Vector3(0.12, 1.06, 0.32), "hand_r": Vector3(-0.10, 1.00, 0.34),
		"elbow_l": Vector3(0.8, -0.7, 0.2), "elbow_r": Vector3(-0.8, -0.7, 0.2), "fingers_l": Vector3(-0.3, 0.9, 0.1), "fingers_r": Vector3(0.3, 0.9, 0.1), "palm_l": Vector3(0, 0, 1), "palm_r": Vector3(0, 0, 1)})
	_act("lurus", E.limber(age, [[0.02, _with(STAND, {"head": Vector3(-0.2, -0.1, 0)})], [0.14, guard, "out"], [0.9, guard], [1.3, STAND]]), E.steps(age, [[-9, "kaget"], [0.03, "aduh"], [0.9, "kaget"], [1.35, "panik"]]))
	actors.lurus.play("dismay", clampf(age - 1.15, 0.0, 0.75))
	actors.lurus.puppet.weight = 1.0 - E.span(age, 1.1, 1.45)

	# The hen looks up, gathers herself, and goes straight over the top of them.
	var hen: Hen = things.hen
	var home := Vector3(-0.98, 0, -0.95)
	var run := s - 0.10
	if run <= 0.0:
		var up: float = E.span(t, 0.30, 0.42)
		hen.pose(home, 6, {"peck": _pecks(t, [0.10], 0.2), "look": 0.5 * up, "tilt": 0.4 * up, "fright": E.span(s, 0.0, 0.05), "crouch": E.span(s, 0.0, 0.09), "open": 0.35 * E.span(s, 0.04, 0.10), "beat": 1.4})
	else:
		var rise := 1.02 * (1.0 - exp(-run * 2.6)) - 0.10 * run
		var drift := E.path(run, [[0.0, home], [0.35, Vector3(-0.55, 0, -0.55)], [0.9, Vector3(0.55, 0, -0.05)], [1.6, Vector3(2.4, 0, 0.55)]])
		hen.pose(drift + Vector3(0, rise + sin(run * 38.0 - 1.2) * -0.022, 0), E.keys(run, [[0.0, 4.0], [0.5, -26.0], [1.2, -18.0]]), {"air": E.span(run, 0.0, 0.06), "open": E.span(run, -0.04, 0.05), "beat": 1.4 + run * 38.0,
			"pitch": E.keys(run, [[0.0, 0.55], [0.35, 0.40], [0.8, 0.12]]), "fright": 1.0, "look": 0.25 * sin(run * 9.0)})
	_feathers("plumes", home + Vector3(0.18, 0.42, 0.18), run * 1.0, Vector3(1, 0.3, 0.4))

	# Earth thrown out in a ring, and a column of it over the stack.
	_burst(Vector3(0.0, 0, 0.02), age, s, 0, 34, 0.86, 2.6)
	for i in 3:
		var node: Node3D = things[["red", "green", "blue"][i]]
		if age > 0.5 and node.position.y < 0.03 and things.fell[i] < 0.0:
			things.fell[i] = t
		_kick_up(34 + i, Vector3(node.position.x, 0, node.position.z), t - things.fell[i] if things.fell[i] > 0.0 else -1.0, 0.12)
	for one in [["jagoan", 38], ["cepol", 39]]:
		_kick_up(one[1], actors[one[0]].position + actors[one[0]].basis.orthonormalized() * Vector3(-0.35, 0, 0), age - 1.34, 0.18)
	_clods("clods", Vector3.ZERO, s, Vector3(0.3, 0, 0))

	var jolt := exp(-5.0 * age) if age >= 0.0 else 0.0
	var pull: float = E.keys(t, [[0.0, 0.0], [HIT, 0.75], [HIT + 0.06, 1.0, "out"], [HIT + 0.6, 0.85], [HIT + 1.9, 0.0]])
	_shoot(Vector3(0.24, 0.17, 2.10).lerp(Vector3(0.18, 0.17, 1.62), pull) + _hand_held(t, 0.003) + Vector3(sin(age * 71.0), cos(age * 59.0), 0) * 0.030 * jolt,
		Vector3(0.05, 0.50, 0).lerp(Vector3(0.05, 0.42, 0), E.span(age, 0.6, 1.6)), 40, lerpf(2.12, 1.68, pull), 0.7, 1.5 + sin(age * 47.0) * 1.3 * jolt, 0.06)
	_ribbon("trail", func(when: float) -> Vector3: return _incoming(in_air.call(when)), t, 0.16, 0.055, 0.30 if age < 0.0 else 0.0)
	_flash("flash", _incoming(1.0), age)


# ------------------------------------------------------------------ the sandal on its way

func set_incoming() -> void:
	_five()
	_three()
	_stand()
	_blue_sandal("thrown")
	_bounce(0.5, Vector3(0.6, -0.2, -0.8))


static func _coming(t: float) -> Vector3:
	return Vector3(-5.6, 1.75, 3.9).lerp(Vector3(-0.62, 0.86, 0.62), t / 0.55) + Vector3(0, 0.9 * (t / 0.55) * (1.0 - t / 0.55), 0)


func shot_incoming(t: float) -> void:
	var at := _coming(t)
	things.thrown.transform = Transform3D((Basis(Vector3.UP, t * 26.0) * Basis(Vector3.RIGHT, 0.35)).scaled_local(Vector3.ONE * SIZE), at)
	for who in ["jagoan", "cepol", "jilbab", "klimis", "lurus"]:
		var side: float = {"jagoan": 0.95, "cepol": -0.15, "jilbab": 0.75, "klimis": 0.75, "lurus": 0.1}[who]
		var stare := _with(STAND, {"head": Vector3(-0.2, side, 0)}) if who == "lurus" else _sit({"pelvis": Vector3(0, 0.26, -0.10), "head": Vector3(-0.50, side, 0), "spine": Vector3(0.08, side * 0.35, 0)})
		var flinch := _with(stare, {"hand_l": Vector3(0.24, stare.pelvis.y + 0.34, 0.28), "hand_r": Vector3(-0.24, stare.pelvis.y + 0.32, 0.30), "fingers_l": Vector3(0, 0.9, 0.3), "fingers_r": Vector3(0, 0.9, 0.3), "palm_l": Vector3(0, -0.2, 0.9), "palm_r": Vector3(0, -0.2, 0.9), "curl_l": 0.05, "curl_r": 0.05})
		_act(who, E.limber(t, [[0.22, stare], [0.50, flinch, "out"]]), "kaget" if t < 0.3 else "ngeri")
	_watch(["jagoan", "cepol", "jilbab", "klimis", "lurus"], at)
	# The camera rides behind it.
	var way := (_coming(t + 0.02) - at).normalized()
	var eye := at - way * lerpf(0.95, 1.25, t / 0.55) + Vector3(0, 0.20, 0)
	_shoot(eye + _hand_held(t * 6.0, 0.006), at.lerp(Vector3(0, 0.45, 0), 0.55), lerpf(46.0, 56.0, t / 0.55), 1.2, 2.5, 6.0 * sin(t * 7.0), 0.05)


# ------------------------------------------------------------------ what each cut adds

func fx_01(t: float, _w: float) -> void:
	fx.glint("tok", Vector3(0.0, 0.30, 0.10), t - TOK, 0.13, 0.30)
	fx.ring("tok_ring", Vector3(0, 0.02, 0), t - TOK, 0.40, Vector3.UP, Color("ffe9b0"), 0.35)
	fx.rays(sun.basis.z, t, 0.22 * (1.0 - E.span(t, 1.6, 2.8)), 26.0, 16.0)
	_quake(t - TOK, 0.006, 14.0)


func fx_04(t: float, _w: float) -> void:
	fx.streak("own", _coming, t, 0.07, "blue", 0.05, 0.8)
	fx.lines(0.75, fx.on_screen(Vector3(0, 0.45, 0)), 0.40)
	fx.dive(0.09, fx.on_screen(Vector3(0, 0.45, 0)))
	fx.word("WUSS!", Vector2(0.24, 0.22), t - 0.10, 0.13, Color("bfe6ff"), -0.12, 0.6, false)


func fx_05(t: float, w: float) -> void:
	var age := t - 0.10
	fx.hit(age, "gold")
	fx.ring("shock", Vector3(0, 0.03, 0), age, 2.6, Vector3.UP, Color("fff0d0"), 0.55)
	fx.ring("shock_up", Vector3(0, 0.20, 0.05), age - 0.02, 1.0, Vector3(0.1, 0.15, 1), Color("ffd27a"), 0.35)
	fx.burst("bang", Vector3(0, 0.22, 0.10), age, 1.15, "gold", 0.22)
	fx.lines(0.9 * (1.0 - E.span(age, 0.10, 0.60)) if age > 0.0 else 0.4, Vector2(0.5, 0.62), 0.40)
	fx.dive(0.10 * (1.0 - E.span(age, 0.0, 0.25)) if age > 0.05 else 0.0, Vector2(0.5, 0.62))
	fx.word("PLAK!", Vector2(0.50, 0.83), age - 0.07, 0.125, Color("ffd23f"), -0.07, 0.55)
	_quake(age, 0.035, 5.5)
	var _unused := w

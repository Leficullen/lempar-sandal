extends "crew.gd"
## Shots 1 to 3: the stack goes up, and comes down.

const HIT := 0.72  # in shot 3
const HAND_FLAT := {"fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO}


# ------------------------------------------------------------------ shot 1

func set_1() -> void:
	_five()
	_three()
	_hen("hen")
	_hen("far")
	_make_puffs(10)
	_sandal("kicked", Color("f3a6bd"), Color("d9688c"), 0.58)
	# Everyone's own, left where they were kicked off.
	for one in [["a", Vector3(-1.32, 0.02, 0.10), 35.0, "ffd23f", "d5352c"], ["b", Vector3(-1.12, 0.02, 0.24), 80.0, "ffd23f", "d5352c"],
			["c", Vector3(1.16, 0.02, 0.42), 200.0, "9fd0f2", "2f6fd1"], ["d", Vector3(0.92, 0.02, -1.05), 130.0, "b5dd8c", "3d9a52"]]:
		_sandal(one[0], Color(one[3]), Color(one[4]), 0.58).transform = _flat(one[1], one[2], 0.58)
	things.red.transform = _slot(0)
	things.blue.transform = _slot(2)
	things.ground = _flat(Vector3(-0.20, 0.016, 0.17), 160, SIZE)
	# By the heel, palm on the sole: the sandal carries on from the fingers.
	things.grip = actors.jagoan.hold(things.green, "l", Transform3D(
		Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)).scaled_local(Vector3.ONE * SIZE), Vector3(0, 0.080, 0.028)), things.ground)
	var skeleton: Skeleton3D = actors.lurus.skeleton
	var sole := Transform3D(Basis(Vector3(-0.1, 0, 1).normalized(), Vector3.UP, Vector3(-1, 0, -0.1).normalized()).scaled_local(Vector3.ONE * 0.58),
		Vector3(-0.150, -0.012, 0.055))
	things.worn = actors.lurus.tie(things.kicked, "foot_r", skeleton.get_bone_global_rest(skeleton.find_bone("foot_r")).affine_inverse() * sole)
	_bounce(0.45, Vector3(-0.35, -0.35, -1.0))


func shot_1(t: float) -> void:
	# Lurus runs in, swings her leg and lets her sandal go, over Si Cepol.
	var lurus: Actor = actors.lurus
	var way := [[0.0, Vector3(4.6, 0, -0.95)], [0.80, Vector3(1.85, 0, -0.78)], [1.06, Vector3(1.40, 0, -0.72)], [1.30, Vector3(1.33, 0, -0.72)], [2.2, Vector3(1.32, 0, -0.72)]]
	var gone := _go("lurus", minf(t, 1.3), way, E.keys(t, [[0.7, 183.0], [1.05, 196.0], [1.5, 200.0], [1.9, 208.0]]))
	lurus.clips(t, [[-9.0, "run", gone / RUN * 0.667 + 0.02, 0.0, 0.0], [1.40, "knees", 1.12, 0.8, 0.30]])
	var wind := _with(STAND, {"pelvis": Vector3(0, 0.60, 0.0), "tilt": Vector3(0.05, 0, 0), "spine": Vector3(0.12, 0.25, 0), "head": Vector3(-0.05, -0.1, 0),
		"foot_l": Vector3(0.08, 0.05, 0.10), "foot_r": Vector3(-0.11, 0.24, -0.38), "toe_r": Vector3(1.0, 0, 0), "hand_l": Vector3(0.34, 0.76, 0.14), "hand_r": Vector3(-0.34, 0.80, 0.20)}).merged(HAND_FLAT, true)
	var kick := _with(STAND, {"pelvis": Vector3(0, 0.615, 0.02), "tilt": Vector3(-0.14, 0, 0), "spine": Vector3(-0.04, -0.30, 0), "head": Vector3(0.12, 0.2, 0),
		"foot_l": Vector3(0.08, 0.05, 0.04), "foot_r": Vector3(-0.05, 0.40, 0.52), "knee_r": Vector3(-0.1, 1.0, 0.6), "toe_r": Vector3(0.10, 0, 0),
		"hand_l": Vector3(0.38, 0.92, 0.18), "hand_r": Vector3(-0.38, 0.84, -0.16), "elbow_l": Vector3(0.6, -0.7, -0.3), "elbow_r": Vector3(-0.6, -0.5, -0.6), "curl_l": 0.15, "curl_r": 0.15}).merged(HAND_FLAT, true)
	var hop := _with(kick, {"foot_r": Vector3(-0.07, 0.30, 0.34), "toe_r": Vector3(0.25, 0, 0), "hand_l": Vector3(0.34, 0.80, 0.16), "hand_r": Vector3(-0.35, 0.78, 0.06)})
	lurus.puppet.pose = E.limber(t, [[0.98, wind], [1.12, kick, "in"], [1.26, kick], [1.44, hop], [1.66, STAND]])
	lurus.puppet.weight = E.span(t, 0.80, 0.98)
	if t > 1.45:  # hands on her knees, helpless with laughter
		lurus.puppet.weight = 1.0 - E.span(t, 1.62, 1.98)
	if t >= 1.98:
		var rock: float = E.span(t, 1.98, 2.3)
		lurus.puppet.weight = 1.0
		lurus.puppet.pose = {"spine": Vector3(0.05 * sin(t * 15.0) + 0.06, 0, 0) * rock, "head": Vector3(0.10 * sin(t * 15.0 + 0.8) + 0.36, 0.10 * sin(t * 2.6), 0.10 * sin(t * 3.4)) * rock}
	lurus.face(E.steps(t, [[0.0, "semangat"], [0.94, "fokus"], [1.1, "semangat"], [1.55, "senang"]]))
	things.worn.on = t < 1.11
	if t >= 1.11:
		var from: Vector3 = lurus.skeleton.global_transform * Vector3(-0.05, 0.42, 0.58)
		var u := clampf((t - 1.11) / 0.72, 0.0, 1.0)
		var to := Vector3(0.44, 0.015, 0.66)
		var at := from.lerp(to, u) + Vector3(0, 4.0 * u * (1.0 - u) * 0.98, 0)
		var turn := Basis(Vector3(0.6, 0.35, 0.7).normalized(), 12.6 * u) * Basis(Vector3.UP, 2.6)
		if u >= 1.0:
			var after := t - 1.83
			at = to + Vector3(-0.16, 0, 0.08) * (1.0 - exp(-after * 6.0)) + Vector3(0, maxf(0.0, 0.8 * after - 4.9 * after * after), 0)
			turn = Basis(Vector3.UP, 0.6 + 0.9 * (1.0 - exp(-after * 5.0)))
		else:
			turn = turn.orthonormalized().slerp(Basis(Vector3.UP, 0.6), E.span(u, 0.85, 1.0))
		things.kicked.transform = Transform3D(turn.scaled(Vector3.ONE * 0.58), at)

	# Jilbab claps, Klimis slaps his knees.
	var clap := absf(sin(t * 10.0)) * E.span(t, 1.75, 1.95)
	var hands := _sit({"spine": Vector3(0.26, 0, 0), "head": Vector3(-0.40, 0.2, 0), "hand_l": Vector3(0.035 + 0.09 * clap, 0.50, 0.37), "hand_r": Vector3(-0.035 - 0.09 * clap, 0.50, 0.37),
		"fingers_l": Vector3(-0.1, 0.7, 0.7), "fingers_r": Vector3(0.1, 0.7, 0.7), "palm_l": Vector3(-1, 0, 0), "palm_r": Vector3(1, 0, 0), "curl_l": 0.05, "curl_r": 0.05})
	var turned := _sit({"head": Vector3(-0.42, 0.85, 0), "spine": Vector3(0.34, 0.25, 0)})
	var follow := _sit({"head": Vector3(-0.62, 0.30, 0), "spine": Vector3(0.28, 0.1, 0)})
	_act("jilbab", E.limber(t, [[0.35, SIT], [0.65, turned], [1.12, turned], [1.36, follow], [1.70, SIT], [1.95, hands]]),
		E.blink(t, [0.3, 1.66], E.steps(t, [[0, "biasa"], [0.6, "senang"], [1.14, "kaget"], [1.7, "senang"]])), sin(t * 2.6) * 0.004 + E.giggle(t, 1.8, 3.8, 0.014, 15.0))
	var slap := 0.5 + 0.5 * sin(t * 13.0)
	var pat := _sit({"spine": Vector3(0.46, 0, 0), "head": Vector3(-0.58, -0.1, 0.1), "hand_l": Vector3(0.22, 0.41 + 0.08 * slap, 0.33), "hand_r": Vector3(-0.22, 0.41 + 0.08 * (1.0 - slap), 0.33)})
	_act("klimis", E.limber(t, [[0.45, SIT], [0.75, turned], [1.14, turned], [1.36, follow], [1.70, SIT], [1.95, pat]]),
		E.blink(t, [0.95], E.steps(t, [[0, "biasa"], [0.7, "semangat"], [1.18, "kaget"], [1.75, "senang"]])), sin(t * 2.3 + 1.0) * 0.004 + E.giggle(t, 1.8, 3.8, 0.012, 13.5))

	# Si Cepol ducks, then laughs behind her hands.
	var behind := _sit({"head": Vector3(-0.42, -0.95, 0), "spine": Vector3(0.36, -0.35, 0)})
	var duck := _sit({"pelvis": Vector3(0, 0.215, -0.07), "spine": Vector3(0.78, 0, 0), "head": Vector3(0.10, 0, 0), "hand_l": Vector3(0.17, 0.72, 0.36), "hand_r": Vector3(-0.17, 0.72, 0.36),
		"elbow_l": Vector3(1.0, -0.1, 0.3), "elbow_r": Vector3(-1.0, -0.1, 0.3), "fingers_l": Vector3(-0.7, 0.5, -0.2), "fingers_r": Vector3(0.7, 0.5, -0.2), "palm_l": Vector3(-0.2, -0.5, -0.8), "palm_r": Vector3(0.2, -0.5, -0.8)})
	var shy := _sit({"spine": Vector3(0.28, 0, 0), "head": Vector3(-0.42, 0.15, 0.08), "hand_l": Vector3(0.05, 0.46, 0.36), "hand_r": Vector3(-0.05, 0.44, 0.36),
		"fingers_l": Vector3(-0.35, 0.85, 0.1), "fingers_r": Vector3(0.35, 0.85, 0.1), "palm_l": Vector3(-0.3, 0, -0.9), "palm_r": Vector3(0.3, 0, -0.9)})
	_act("cepol", E.limber(t, [[0.5, SIT], [0.8, behind], [1.10, behind], [1.26, duck, "out"], [1.62, duck], [2.0, shy]]),
		E.blink(t, [0.4], E.steps(t, [[0, "senang"], [0.8, "semangat"], [1.12, "panik"], [1.68, "biasa"], [1.95, "senang"]])), sin(t * 2.5) * 0.004 + E.giggle(t, 2.0, 3.8, 0.013, 16.0))

	# Jagoan reaches for the last sandal and holds it up.
	var boy: Actor = actors.jagoan
	var pick := _sit({"pelvis": Vector3(0, 0.245, -0.06), "tilt": Vector3(0.40, 0, 0), "spine": Vector3(0.66, -0.1, 0), "head": Vector3(-0.30, 0, 0), "hand_l": boy.here(Vector3(-0.31, 0.075, 0.15)),
		"elbow_l": Vector3(1, 0.4, 0), "fingers_l": Vector3(-0.1, -0.35, 0.9), "palm_l": Vector3(0, -0.9, -0.35), "curl_l": 0.45})
	var high := _sit({"spine": Vector3(0.10, -0.25, 0), "head": Vector3(-0.44, 0.22, 0.05), "hand_l": Vector3(0.29, 0.77, 0.24), "elbow_l": Vector3(0.9, -0.6, 0.0),
		"fingers_l": Vector3(0.1, 0.95, 0.2), "palm_l": Vector3(-0.35, -0.25, 0.9), "curl_l": 0.55})
	_act("jagoan", E.limber(t, [[0.4, SIT], [0.7, _sit({"head": Vector3(-0.50, 0.22, 0)})], [1.68, _sit({"head": Vector3(-0.50, 0.10, 0), "spine": Vector3(0.32, 0, 0)})], [2.12, pick], [2.28, pick],
		[2.70, high]]), E.blink(t, [0.55, 2.02], E.steps(t, [[0, "biasa"], [1.18, "kaget"], [1.6, "senang"], [2.02, "biasa"], [2.56, "juara"]])), sin(t * 2.4 + 2.0) * 0.004)
	things.grip.share = E.span(t, 2.22, 2.42)

	# Chickens go about their day, until somebody runs past them.
	var hen_way := [[0.0, Vector3(-1.18, 0, 0.66)], [0.9, Vector3(-1.18, 0, 0.66)], [2.0, Vector3(-0.80, 0, 0.74)], [2.1, Vector3(-0.79, 0, 0.74)], [4.0, Vector3(-0.78, 0, 0.74)]]
	var walked := clampf(_far("hen", t, hen_way) - _far("hen", 0.0, hen_way), 0.0, 9.0)
	var pace: float = E.span(t, 0.85, 1.05) * (1.0 - E.span(t, 1.95, 2.15))
	things.hen.pose(E.path(t, hen_way), -14.0, {"walked": walked, "pace": pace, "peck": _pecks(t, [0.28, 0.56, 2.48, 2.74, 3.18]),
		"look": _darts(t, [[0, 0.0], [0.75, 0.5], [1.25, -0.4], [2.2, 0.3]]) * (1.0 - _pecks(t, [0.28, 0.56, 2.48, 2.74, 3.18])), "tilt": _darts(t, [[0, 0.0], [0.78, 0.35], [1.9, -0.25]]), "fan": 0.25 + 0.2 * _pecks(t, [1.2, 2.9])})
	var flee := [[0.0, Vector3(2.25, 0, -1.55)], [0.40, Vector3(2.25, 0, -1.55)], [0.62, Vector3(2.45, 0, -1.72)], [1.15, Vector3(3.05, 0, -2.0)], [1.4, Vector3(3.10, 0, -2.02)], [3.6, Vector3(3.14, 0, -2.03)]]
	var fear: float = E.span(t, 0.32, 0.42) * (1.0 - E.span(t, 1.15, 1.5))
	things.far.pose(E.path(t, flee) + Vector3(0, 0.10 * sin(PI * clampf((t - 0.42) / 0.3, 0.0, 1.0)), 0), 22, {"walked": clampf(_far("far", t, flee) - _far("far", 0.0, flee), 0.0, 9.0), "pace": fear, "fright": fear,
		"open": 0.8 * fear, "beat": t * 34.0, "peck": _pecks(t, [0.12, 2.1, 2.4, 3.0]), "look": _darts(t, [[0, 0.0], [0.3, 0.6], [1.5, -0.8], [1.85, 0.0]])})

	_heels("lurus", minf(t, 1.05), way, 0, 0.15)
	_kick_up(4, Vector3(0.44, 0, 0.66), t - 1.84, 0.12)
	_kick_up(5, Vector3(0.32, 0, 0.72), t - 2.00, 0.07)
	_kick_up(6, Vector3(1.28, 0, -0.62), t - 1.02, 0.14)

	var push: float = E.span(t, 0.0, 3.8)
	_shoot(Vector3(0.55, 0.66, 3.05).lerp(Vector3(0.14, 0.46, 2.35), push) + _hand_held(t, 0.003), Vector3(0.22, 0.50, -0.3).lerp(Vector3(0.12, 0.45, -0.3), push), 37,
		lerpf(3.15, 2.45, push), 1.0, 0.0, 0.05)


# ------------------------------------------------------------------ shot 2

func set_2() -> void:
	_five()
	_three()
	# Seen only by its shadow.
	var passing := _sandal("over", Color.WHITE, Color.WHITE, 2.4)
	for mesh: GeometryInstance3D in passing.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_bounce(0.45, Vector3(-0.35, -0.35, -1.0))
	actors.jagoan.position = Vector3(-0.50, 0, -0.04)
	actors.cepol.position = Vector3(0.56, 0, -0.14)
	actors.jilbab.position = Vector3(-0.17, 0, -1.02)
	actors.klimis.position = Vector3(0.17, 0, -1.10)


func shot_2(t: float) -> void:
	var tok := 0.92
	# The last sandal comes down, trembling, and the stack rocks as it touches.
	var slot := _slot(1)
	var shiver: float = (1.0 - E.span(t, tok - 0.12, tok)) * 0.0035
	var off: Vector3 = E.keys(t, [[0.0, Vector3(-0.05, 0.10, 0.01)], [0.45, Vector3(-0.030, 0.030, 0.005)], [0.66, Vector3(-0.034, 0.036, 0.005)], [tok, Vector3.ZERO, "in"]])
	off += Vector3(sin(t * 47.0), sin(t * 39.0 + 1.0), 0) * shiver
	var tilt: float = E.keys(t, [[0.0, 0.20], [0.5, 0.05], [tok, 0.0]])
	var rock := Transform3D(Basis(Vector3(0.3, 0, 1).normalized(), E.ring(t, tok, 0.05, 13.0, 2.6)), Vector3.ZERO)
	var at := Transform3D(Basis(Vector3.BACK, tilt) * slot.basis, slot.origin + off)
	things.green.transform = rock * at if t >= tok else at
	things.red.transform = rock * _slot(0)
	things.blue.transform = rock * _slot(2)

	# Jagoan: tongue out, his palm behind its sole, easing it in.
	var boy: Actor = actors.jagoan
	var turn := at.basis.orthonormalized()
	var into := boy.skeleton.global_transform.basis.orthonormalized().inverse()
	var spot: Vector3 = at.origin + turn.x * 0.035 - turn.y * 0.034 + Vector3(0, 0, 0.012)
	var up := (turn.x + Vector3(0.10, 0, 0.35)).normalized()
	var grip := _sit({"tilt": Vector3(0.34, 0, 0), "spine": Vector3(0.44, -0.30, 0), "head": Vector3(-0.58, 0.32, 0.10), "hand_l": boy.here(spot - up * 0.075), "elbow_l": Vector3(0.9, -0.5, -0.1),
		"fingers_l": into * up, "palm_l": into * turn.y, "curl_l": 0.12, "touch": true})
	var open := _with(grip, {"curl_l": 0.0, "hand_l": boy.here(spot - up * 0.075 + Vector3(-0.09, 0.02, 0.0))})
	var hover := _sit({"tilt": Vector3(0.30, 0, 0), "spine": Vector3(0.34, -0.1, 0), "head": Vector3(-0.52, 0.1, 0), "hand_l": Vector3(0.20, 0.50, 0.36), "hand_r": Vector3(-0.20, 0.50, 0.36),
		"fingers_l": Vector3(0, 0.75, 0.65), "fingers_r": Vector3(0, 0.75, 0.65), "palm_l": Vector3(-0.2, -0.6, 0.75), "palm_r": Vector3(0.2, -0.6, 0.75), "curl_l": 0.1, "curl_r": 0.1})
	var dip := _sit({"pelvis": Vector3(0, 0.215, -0.10), "spine": Vector3(0.42, 0, 0), "head": Vector3(-0.50, 0, 0), "hand_l": Vector3(0.24, 0.44, 0.26), "hand_r": Vector3(-0.24, 0.44, 0.26), "curl_l": 0.9, "curl_r": 0.9}).merged(HAND_FLAT, true)
	# Up they bounce with their fists in the air, and once more.
	var yes := _cheer(0.42)
	var again := _cheer(0.34, {"hand_l": Vector3(0.33, 0.84, 0.12), "hand_r": Vector3(-0.33, 0.84, 0.12)})
	var stop := _sit({"pelvis": Vector3(0, 0.26, -0.10), "spine": Vector3(0.10, 0.35, 0), "head": Vector3(-0.50, 0.95, 0), "hand_l": Vector3(0.23, 0.42, 0.28)})
	_act("jagoan", E.limber(t, [[tok + 0.10, grip], [tok + 0.30, open, "out"], [tok + 0.48, hover], [1.38, hover], [1.52, dip], [1.70, yes, "out"], [1.92, again], [2.10, yes], [2.34, yes], [2.62, stop, "out"]]),
		E.steps(t, [[0, "melet"], [tok, "fokus"], [tok + 0.24, "kaget"], [1.42, "kedip"], [1.52, "juara"], [2.48, "kaget"]]), sin(t * 2.4) * 0.002)

	# Si Cepol: fists under her chin, not breathing.
	var held := _sit({"spine": Vector3(0.34, 0, 0), "head": Vector3(-0.50, 0, 0), "hand_l": Vector3(0.060, 0.43, 0.36), "hand_r": Vector3(-0.060, 0.43, 0.36), "elbow_l": Vector3(0.7, -0.9, 0.1), "elbow_r": Vector3(-0.7, -0.9, 0.1),
		"fingers_l": Vector3(-0.3, 0.9, 0.1), "fingers_r": Vector3(0.3, 0.9, 0.1), "palm_l": Vector3(-0.8, -0.2, -0.5), "palm_r": Vector3(0.8, -0.2, -0.5), "curl_l": 0.85, "curl_r": 0.85})
	var tight := _with(held, {"pelvis": Vector3(0, 0.225, -0.10), "spine": Vector3(0.42, 0, 0), "head": Vector3(-0.60, 0, 0)})
	var see := _sit({"pelvis": Vector3(0, 0.26, -0.10), "spine": Vector3(0.08, 0, 0), "head": Vector3(-0.55, -0.15, 0)})
	_act("cepol", E.limber(t, [[0.0, held], [0.85, tight], [1.34, tight], [1.48, dip], [1.66, yes, "out"], [1.88, again], [2.06, yes], [2.28, yes], [2.54, see, "out"]]),
		E.blink(t, [1.32], E.steps(t, [[0, "kaget"], [1.42, "juara"], [2.42, "kaget"]])), sin(t * 41.0) * 0.0010 * (1.0 - E.span(t, 0.8, 1.0)))

	# The others lean in, then forget themselves too.
	var lean := _sit({"spine": Vector3(0.48, 0, 0), "head": Vector3(-0.64, 0, 0)})
	for one in [["jilbab", 0.05, -0.75], ["klimis", 0.12, -0.75]]:
		var late: float = one[1]
		var gasp := _sit({"spine": Vector3(0.14, one[2] * -0.2, 0), "head": Vector3(-0.50, one[2] * -1.0, 0)})
		_act(one[0], E.limber(t - late, [[0.0, SIT], [0.8, lean], [1.36, lean], [1.50, dip], [1.68, yes, "out"], [1.90, again], [2.08, yes], [2.32, yes], [2.58, gasp, "out"]]),
			E.steps(t - late, [[0, "fokus"], [tok + 0.3, "kaget"], [1.46, "senang"], [2.5, "kaget"]]))
	var peep := _with(STAND, {"pelvis": Vector3(0, 0.575, -0.08), "tilt": Vector3(0.25, 0, 0), "spine": Vector3(0.36, 0, 0), "head": Vector3(-0.48, 0, 0), "hand_l": Vector3(0.14, 0.41, 0.10), "hand_r": Vector3(-0.14, 0.41, 0.10),
		"knee_l": Vector3(0.1, 0, 1), "knee_r": Vector3(-0.1, 0, 1), "fingers_l": Vector3(0, -0.9, 0.3), "fingers_r": Vector3(0, -0.9, 0.3), "palm_l": Vector3(-0.2, -0.2, -0.9), "palm_r": Vector3(0.2, -0.2, -0.9), "touch": true})
	_act("lurus", E.limber(t, [[1.42, peep], [1.54, _with(peep, {"pelvis": Vector3(0, 0.55, -0.06)})], [1.74, _cheer(0.64), "out"], [1.94, _cheer(0.60)], [2.12, _cheer(0.64)], [2.36, _cheer(0.64)], [2.64, _with(STAND, {"head": Vector3(-0.2, -0.1, 0)})]]),
		E.steps(t, [[0, "fokus"], [1.50, "senang"], [2.5, "kaget"]]))

	# A shadow slides over them: something is in the air, out of the sun.
	var pass_by: float = E.span(t, 2.24, 2.86, "line")
	var to_sun := sun.basis.z
	var across := to_sun.cross(Vector3.UP).normalized()
	var line := Vector3(-1.9, 0.30, 0.35).lerp(Vector3(1.7, 0.30, 0.05), pass_by)
	things.over.transform = Transform3D(Basis(to_sun, 0.5 + pass_by * 2.5) * Basis(across, to_sun, across.cross(to_sun)).scaled_local(Vector3.ONE * 2.4), line + to_sun * 3.2)

	# In for the last sandal, out and up with the cheer.
	var push: float = E.keys(t, [[0.0, 0.0], [tok, 1.0], [1.36, 1.0], [1.85, -0.9], [2.4, -0.9], [3.0, -0.5]])
	_shoot(Vector3(0.02, 0.15, 2.20).lerp(Vector3(0.0, 0.145, 1.92), push) + _hand_held(t, 0.0025) + Vector3(0, E.ring(t, tok, 0.003, 30.0, 9.0), 0),
		Vector3(0.05, 0.47, 0).lerp(Vector3(0.05, 0.66, 0), E.keys(t, [[1.36, 0.0], [1.80, 1.0], [2.36, 1.0], [2.80, 0.25]])), 38, lerpf(2.24, 1.96, push), 0.55, -1.2, 0.07)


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

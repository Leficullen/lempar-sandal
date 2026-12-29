extends "crew.gd"
## Shots 15 to 17: out through them, the leap, and the name of the game.

const Signs := preload("res://scripts/art/signs.gd")
## Forearms up and crossed, chin tucked in behind them.
const GUARD := {"firm": true, "hand_l": Vector3(-0.05, 1.08, 0.42), "hand_r": Vector3(0.05, 1.01, 0.45), "elbow_l": Vector3(0.7, -1.0, 0.25), "elbow_r": Vector3(-0.7, -1.0, 0.25),
	"fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "curl_l": 0.95, "curl_r": 0.95}


# ------------------------------------------------------------------ shot 15: over and under

const PACE := [[0.0, 0.0], [0.75, 0.75], [0.92, 0.88], [1.38, 1.06], [1.52, 1.17], [1.70, 1.33], [2.10, 1.50], [2.24, 1.60], [2.7, 2.06]]
const OVER := [[-0.6, Vector3(-4.6, 0, 0.35)], [0.0, Vector3(-2.3, 0, 0.35)], [0.76, Vector3(0.55, 0, 0.35)], [1.24, Vector3(2.35, 0, 0.35)], [2.1, Vector3(5.6, 0, 0.55)]]
const UNDER := [[-0.6, Vector3(-5.7, 0, 1.45)], [0.0, Vector3(-3.6, 0, 1.45)], [0.76, Vector3(-0.95, 0, 1.45)], [1.20, Vector3(0.65, 0, 1.45)], [1.52, Vector3(1.65, 0, 1.45)], [2.1, Vector3(3.60, 0, 1.40)]]
const TALL := 0.66  # of the drum

func set_15() -> void:
	_cast("jagoan", OVER[0][1], 0)
	_cast("cepol", UNDER[0][1], 0)
	_cast("cepak", Vector3(4.3, 0, -1.1), 160)
	_cast("bob", Vector3(6.6, 0, 1.6), 180)
	_cast("ketua", Vector3(-6, 0, -0.9), 0)
	_cast("kepang", Vector3(-6, 0, -0.9), 0)
	var k := MeshKit.new()
	Props.drum(k)
	var drum := k.node(stage, 0.006)
	drum.position = Vector3(1.40, 0, 0.35)
	drum.scale = Vector3.ONE * TALL
	_blue_sandal("high")
	_blue_sandal("low")
	things.high_grip = _grip("cepak", "high")
	things.low_grip = _grip("bob", "low")
	_make_puffs(48)
	_sun_from(Vector3(-0.90, 0.20, -0.36))
	_bounce(0.6, Vector3(-0.25, -0.20, -1.0))
	env.volumetric_fog_density = 0.007


func shot_15(t: float) -> void:
	var s := _clock(t, PACE)
	var boy: Actor = actors.jagoan
	var girl: Actor = actors.cepol
	# Over the drum with his arms up: it hits them, and bounces off.
	var off := 0.76
	var land := 1.24
	var gone := _go("jagoan", s, OVER, 0.0)
	var u := clampf((s - off) / (land - off), 0.0, 1.0)
	boy.position.y = 4.0 * u * (1.0 - u) * 0.74
	boy.play("run", gone / RUN * 0.667)
	var gather := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.50, 0.0), "tilt": Vector3(0.22, 0, 0), "spine": Vector3(0.12, 0, 0), "head": Vector3(-0.15, 0, 0), "foot_l": Vector3(0.10, 0.05, 0.12), "foot_r": Vector3(-0.10, 0.22, -0.34), "toe_r": Vector3(1.2, 0, 0),
		"hand_l": Vector3(0.24, 0.72, 0.24), "hand_r": Vector3(-0.24, 0.74, 0.20), "curl_l": 0.9, "curl_r": 0.9})
	var hurdle := _with(STAND, GUARD).merged({"pelvis": Vector3(0, 0.66, 0.0), "tilt": Vector3(0.14, 0, 0), "spine": Vector3(0.22, 0, 0), "head": Vector3(0.0, 0, 0), "foot_l": Vector3(0.14, 0.36, 0.34), "foot_r": Vector3(-0.18, 0.38, -0.24), "knee_l": Vector3(0.3, 0.6, 1.0), "knee_r": Vector3(-0.7, 0.1, 0.9),
		"toe_l": Vector3(0.1, 0, 0), "toe_r": Vector3(1.4, 0, 0)}, true)
	var jarred := _with(hurdle, {"spine": Vector3(0.10, 0, 0), "head": Vector3(0.10, 0, 0), "hand_l": Vector3(-0.05, 1.07, 0.39), "hand_r": Vector3(0.05, 1.01, 0.42)})
	var hit := 0.985
	if s > 0.56 and s < 1.52:
		boy.puppet.pose = E.limber(s, [[0.70, gather], [0.90, hurdle, "out"], [hit, hurdle], [hit + 0.03, jarred, "out"], [hit + 0.13, hurdle], [land, _with(hurdle, {"foot_l": Vector3(0.12, 0.06, 0.24), "toe_l": Vector3(0.2, 0, 0)})], [land + 0.10, gather]])
		boy.puppet.weight = E.span(s, 0.58, 0.74) * (1.0 - E.span(s, land + 0.08, land + 0.26))
	else:
		boy.puppet.weight = 0.0
	boy.face(E.steps(s, [[-9, "semangat"], [hit - 0.03, "aduh"], [hit + 0.14, "semangat"]]))
	_heels("jagoan", minf(s, off), OVER, 0, 0.17)
	if s < hit:
		_fly("high", things.high_grip, s, 0.62, hit, (boy.hand_at.get("r", boy.position) as Vector3) + Vector3(0.10, 0.02, 0), 0.10, 18.0)
		_left["spot"] = things.high.global_position
	else:
		things.high_grip.on = false
		_ribbon("high_trail", func(_t: float) -> Vector3: return Vector3.ZERO, t, 0.0, 0.0, 0.0)
		things.high.transform = _thrown(Transform3D(Basis(Vector3.UP, 0.8) * Basis(Vector3.RIGHT, 0.3), _left["spot"]), Vector3(4.4, 3.2, -0.8), Vector3(0.3, 0.2, -1.0), 15.0, SIZE, s - hit)
	_flash("flash", (boy.hand_at.get("r", boy.position) as Vector3) + Vector3(0.10, 0.02, 0), t - 1.19, 0.9)

	# Under the next on one hip.
	var down := 1.22
	var up := 1.56
	gone = _go("cepol", s, UNDER, 0.0)
	girl.play("run", gone / RUN * 0.667 + 0.3)
	var slip := _with(FALLEN, {"firm": true, "pelvis": Vector3(0, 0.145, -0.10), "tilt": Vector3(-0.62, 0, 0), "spine": Vector3(0.05, 0, 0), "head": Vector3(0.42, 0, 0), "foot_l": Vector3(0.10, 0.09, 0.46), "foot_r": Vector3(-0.12, 0.05, 0.16), "knee_l": Vector3(0.1, 1.0, 0.3), "knee_r": Vector3(-0.9, 0.55, 0.3), "toe_l": Vector3(-0.35, 0.1, 0), "toe_r": Vector3(0.6, -0.9, 0),
		"hand_r": Vector3(-0.33, 0.06, -0.40), "hand_l": Vector3(0.36, 0.62, 0.02), "elbow_l": Vector3(1, 0, -0.3), "fingers_l": Vector3.ZERO, "palm_l": Vector3.ZERO})
	var dip := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.42, -0.10), "tilt": Vector3(-0.22, 0, 0), "spine": Vector3(0.10, 0, 0), "head": Vector3(0.05, 0, 0), "foot_l": Vector3(0.12, 0.08, 0.34), "foot_r": Vector3(-0.12, 0.06, 0.02), "hand_l": Vector3(0.34, 0.72, 0.08), "hand_r": Vector3(-0.34, 0.50, -0.10)})
	var rise := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.42, 0.04), "tilt": Vector3(0.36, 0, 0), "spine": Vector3(0.16, 0, 0), "head": Vector3(-0.3, 0, 0), "foot_l": Vector3(0.12, 0.05, 0.20), "foot_r": Vector3(-0.12, 0.08, -0.24), "toe_r": Vector3(0.9, 0, 0), "hand_l": Vector3(0.26, 0.60, -0.14), "hand_r": Vector3(-0.24, 0.64, 0.26), "curl_l": 0.9, "curl_r": 0.9})
	if s > 1.0 and s < 1.9:
		girl.puppet.pose = E.limber(s, [[down - 0.06, dip], [down + 0.10, slip, "out"], [up - 0.06, slip], [up + 0.10, rise]])
		girl.puppet.weight = E.span(s, down - 0.20, down - 0.04) * (1.0 - E.span(s, up + 0.08, up + 0.28))
	else:
		girl.puppet.weight = 0.0
	girl.face(E.steps(s, [[-9, "semangat"], [down + 0.02, "fokus"], [up, "semangat"]]))
	_heels("cepol", minf(s, down), UNDER, 4, 0.17)
	for i in 14:
		var born := down + i * 0.026
		_kick_up(10 + i, E.path(born, UNDER) + Vector3(0.05, 0, 0.10 * (i % 3 - 1)), s - born, 0.24)
	var over_her: Vector3 = E.path(1.42, UNDER) + Vector3(0.0, 0.98, 0)
	if s < 1.95:
		_fly("low", things.low_grip, s, 1.02, 1.42, over_her, 0.34, 16.0, 0.32)
	for i in 6:
		_kick_up(24 + i, Vector3(0.62 + 0.14 * cos(i), 0, 0.35 + 0.14 * sin(i)), s - off, 0.16)
		_kick_up(30 + i, Vector3(2.40 + 0.16 * cos(i), 0, 0.35 + 0.16 * sin(i)), s - land, 0.18)

	var first: Actor = actors.cepak
	first.clips(s, [[-9.0, "hold", 0.0, 1.0, 0.0], [0.25, "charge", 0.0, 2.8, 0.12], [0.53, "throw", 0.0, 1.0, 0.05], [1.20, "dismay", 0.0, 1.0, 0.2]])
	first.face("semangat" if s < 1.0 else "kaget")
	var second: Actor = actors.bob
	second.clips(s, [[-9.0, "hold", 0.0, 1.0, 0.0], [0.65, "charge", 0.0, 2.8, 0.12], [0.93, "throw", 0.0, 1.0, 0.05], [1.62, "dismay", 0.0, 1.0, 0.2]])
	second.face("semangat" if s < 1.5 else "kaget")
	_run("ketua", s, [[-0.6, Vector3(-6.6, 0, -0.85)], [0.8, Vector3(-1.6, 0, -0.85)], [2.1, Vector3(2.9, 0, -0.9)]], "kesal")
	_run("kepang", s, [[-0.6, Vector3(-7.6, 0, 0.5)], [0.8, Vector3(-2.8, 0, 0.6)], [2.1, Vector3(1.5, 0, 1.0)]], "kesal")

	var line: float = E.path(s, [[-0.6, Vector3(-4.2, 0, 0)], [0.0, Vector3(-2.3, 0, 0)], [0.76, Vector3(0.45, 0, 0)], [1.0, Vector3(1.20, 0, 0)], [1.42, Vector3(1.95, 0, 0)], [2.1, Vector3(4.2, 0, 0)]]).x
	_shoot(Vector3(line + 0.55, 0.46, 4.65) + _hand_held(t, 0.008) + Vector3(E.ring(s, hit, 0.014, 60.0, 9.0), E.ring(s, land, 0.012, 50.0, 9.0), 0),
		Vector3(line + 0.10, E.keys(s, [[0.3, 0.74], [0.95, 1.06], [1.25, 0.80], [1.5, 0.62]]), 0.6), 40, 3.75, 1.2, lerpf(-3.0, 3.0, E.span(t, 0.4, 2.4)), 0.05)


# ------------------------------------------------------------------ shots 16 and 17: the leap, and the name

const TOP := 1.65  # world time at the height of the leap
const SLOWING := [[0.0, 0.0], [0.90, 0.90], [1.22, 1.20], [1.55, 1.36], [2.4, 1.47], [3.4, 1.585], [4.2, 1.640], [5.0, 1.660], [7.4, 1.700]]
const DROP := 4.35  # when the board comes down
## Who: where at the top of the leap, which way, how fast, where in the running
## movement then, how high, and when that is.
const RUSH := {
	"cepol": [Vector3(-1.25, 0, 2.55), 60.0, 3.5, 0.12, 0.0, 0.0], "bob": [Vector3(-1.45, 0, -2.60), -58.0, 3.4, 0.42, 0.0, 0.0],
	"klimis": [Vector3(-2.5, 0, 2.15), 66.0, 3.3, 0.30, 0.34, 1.62], "cepak": [Vector3(-2.5, 0, -2.05), -66.0, 3.3, 0.02, 0.28, 1.68],
	"lurus": [Vector3(-3.3, 0, 4.25), 60.0, 3.4, 0.5, 0.24, 1.70], "kepang": [Vector3(-3.3, 0, -4.20), -35.0, 3.4, 0.2, 0.0, 0.0],
	"jilbab": [Vector3(-4.4, 0, 5.9), 45.0, 3.2, 0.3, 0.30, 1.60], "jambul": [Vector3(-4.4, 0, -5.4), -18.0, 3.2, 0.0, 0.22, 1.66]}

func set_16() -> void:
	_three()
	_stand()
	_cast("jagoan", Vector3(0, 0, 9), 58)
	_cast("ketua", Vector3(0, 0, -9), -56)
	for who in RUSH:
		_cast(who, Vector3(0, 0, 9), RUSH[who][1])
	_blue_sandal("chief")
	_grip("ketua", "chief")
	_blue_sandal("other")
	_grip("jambul", "other")
	_hen("hen")
	_make_feathers("plumes", 9)
	_make_clods("clods_l", 20, 0.9)
	_make_clods("clods_r", 20, 0.9)
	_make_puffs(74)
	_sun_from(Vector3(-0.96, 0.19, 0.02))
	env.volumetric_fog_density = 0.008
	_bounce(0.85, Vector3(-1.0, 0.10, -0.15))
	# The board from the menu, on its two ropes.
	view.msaa_2d = Viewport.MSAA_8X
	var layer := CanvasLayer.new()
	layer.layer = 2
	view.add_child(layer)
	var board := Control.new()
	layer.add_child(board)
	for x in [96.0, 474.0]:
		for rope in [[Color("2a1a12"), 13.0], [Color("e8c992"), 7.0]]:
			var line := Line2D.new()
			line.points = PackedVector2Array([Vector2(x + 8, -700), Vector2(x, 40)])
			line.default_color = rope[0]
			line.width = rope[1]
			line.antialiased = true
			board.add_child(line)
	board.add_child(Signs.scenery("logo"))
	things.board = board


func shot_16(t: float) -> void:
	var w := _clock(t, SLOWING)
	var i := 0
	for who in RUSH:
		var one: Array = RUSH[who]
		var kid: Actor = actors[who]
		var a := deg_to_rad(one[1])
		var way := Vector3(cos(a), 0, -sin(a))
		kid.position = one[0] + way * one[2] * (w - TOP)
		kid.play("run", one[3] + 0.667 * 4.0 + (w - TOP) * one[2] / RUN * 0.667)
		if one[4] > 0.0:
			var v: float = (w - one[5]) / 0.26
			var hop: float = maxf(0.0, 1.0 - v * v)
			kid.position.y = one[4] * hop
		# Dust at the heels, hanging as time slows.
		for n in 3:
			var stride: float = RUN / 2.0 / one[2]
			var age: float = fposmod(w + i * 0.13, stride) + n * stride
			var spot: Vector3 = one[0] + way * one[2] * (w - age - TOP)
			_kick_up(i * 3 + n, spot, age, 0.26 if one[4] == 0.0 or age > 0.25 else 0.0)
		kid.face("semangat")
		i += 1
	actors.jambul.puppet.pose = _aimed(w)
	actors.jambul.puppet.weight = 1.0

	# The two in front run in, gather, and go up at each other.
	var off := 1.20
	for one in [["jagoan", Vector3(-0.15, 0, 1.05), 58.0, 3.5, 0.62], ["ketua", Vector3(-0.15, 0, -1.15), -56.0, 3.5, 0.64]]:
		var kid: Actor = actors[one[0]]
		var a := deg_to_rad(one[2])
		var way := Vector3(cos(a), 0, -sin(a))
		kid.position = one[1] + way * (one[3] * (w - TOP) if w < off else one[3] * (off - TOP) + (w - off) / (TOP - off) * one[3] * (TOP - off))
		var v: float = (w - TOP) / (TOP - off)
		kid.position.y = one[4] * maxf(0.0, 1.0 - v * v)
		kid.play("run", 2.668 + (w - off) * one[3] / RUN * 0.667 + (0.1 if one[0] == "jagoan" else 0.42))
		kid.puppet.weight = E.span(w, off - 0.14, off + 0.02)
	var float_up: float = E.span(w, 1.36, TOP)
	var drift := sin(t * 1.6) * E.span(t, 1.6, 2.4)  # never quite still
	var base := {"pelvis": Vector3(0, 0.70, 0), "tilt": Vector3(0.18, 0, 0)}
	var crouch := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.46, -0.02), "tilt": Vector3(0.34, 0, 0), "spine": Vector3(0.20, 0, 0), "head": Vector3(-0.30, 0, 0), "foot_l": Vector3(0.11, 0.05, 0.14), "foot_r": Vector3(-0.11, 0.10, -0.26), "toe_r": Vector3(0.9, 0, 0), "hand_l": Vector3(0.28, 0.62, -0.16), "hand_r": Vector3(-0.28, 0.62, -0.10), "curl_l": 0.9, "curl_r": 0.9})
	var boy_up := _with(STAND, base).merged(GUARD, true).merged({"spine": Vector3(0.24 + 0.015 * drift, 0.1, 0), "head": Vector3(-0.10, -0.1, 0), "foot_l": Vector3(0.10, 0.36, 0.30), "foot_r": Vector3(-0.12, 0.36 + 0.01 * drift, -0.42), "knee_r": Vector3(-0.2, -0.6, 1.0),
		"toe_l": Vector3(0.5, 0, 0), "toe_r": Vector3(1.5, 0, 0), "hand_l": Vector3(-0.12, lerpf(0.92, 0.99, float_up), 0.33), "hand_r": Vector3(0.12, lerpf(0.86, 0.92, float_up), 0.38)}, true)
	var chief_up := _with(STAND, base).merged({"firm": true, "spine": Vector3(-0.16 - 0.015 * drift, -0.25, 0), "head": Vector3(0.10, 0.20, 0.10), "foot_r": Vector3(-0.10, 0.36, 0.34), "foot_l": Vector3(0.12, 0.34 + 0.01 * drift, -0.44), "knee_l": Vector3(0.2, -0.6, 1.0),
		"toe_r": Vector3(0.4, 0, 0), "toe_l": Vector3(1.5, 0, 0), "hand_r": Vector3(-0.42, lerpf(1.18, 1.34, float_up), 0.04), "elbow_r": Vector3(-1.0, 0.1, -0.2), "fingers_r": Vector3(-0.30, 0.92, -0.20), "palm_r": Vector3(0.2, 0.5, 0.85), "curl_r": 0.75,
		"hand_l": Vector3(0.30, 0.84, 0.34), "elbow_l": Vector3(0.8, -0.5, 0.1), "fingers_l": Vector3.ZERO, "palm_l": Vector3.ZERO, "curl_l": 0.2}, true)
	actors.jagoan.puppet.pose = E.limber(w, [[off - 0.02, crouch], [off + 0.17, boy_up, "out"], [2.0, boy_up]])
	actors.ketua.puppet.pose = E.limber(w, [[off - 0.02, _with(crouch, {"hand_r": Vector3(-0.36, 0.95, -0.10)})], [off + 0.17, chief_up, "out"], [2.0, chief_up]])
	actors.jagoan.rotation.z = 0.10 * E.span(w, off, off + 0.2)
	actors.jagoan.face("semangat")
	actors.ketua.face("semangat")
	_clods("clods_l", Vector3(-0.98, 0, 2.38), w - off, Vector3(0.5, 0.4, -1.0))
	_clods("clods_r", Vector3(-1.03, 0, -2.45), w - off, Vector3(0.5, 0.4, 1.0))
	for n in 8:
		var c := n * 0.8
		_kick_up(30 + n, Vector3(-0.98 + 0.24 * cos(c), 0, 2.38 + 0.24 * sin(c)), (w - off) * 0.8, 0.26)
		_kick_up(38 + n, Vector3(-1.03 + 0.24 * cos(c), 0, -2.45 + 0.24 * sin(c)), (w - off) * 0.8, 0.26)

	# A hen has the yard to herself, until she hears them coming.
	var hen: Hen = things.hen
	var heard := 0.62
	var fear: float = E.span(t, heard - 0.10, heard)
	var far: float = clampf((t - heard) / 1.0, 0.0, 1.0)
	hen.visible = t < heard + 1.1
	hen.pose(Vector3(0.55, 0, 0.42).lerp(Vector3(2.6, 0, 1.75), far) + Vector3(0, 0.75 * sin(PI * minf(far, 0.8)), 0), -30.0, {"peck": _pecks(t, [0.08, 0.26]) * (1.0 - fear), "look": _darts(t, [[0.0, 0.0], [0.42, 0.7], [0.52, -0.6]]) * (1.0 - far),
		"fright": fear, "crouch": fear * (1.0 - E.span(t, heard, heard + 0.05)), "open": fear, "beat": (t - heard) * 46.0, "air": E.span(t, heard, heard + 0.06), "pitch": 0.35 * fear * (1.0 - far)})
	_feathers("plumes", Vector3(0.75, 0.40, 0.55), t - heard, Vector3(0.6, 0.2, 0.3))
	# The stack trembles as they come.
	var shake: float = E.span(t, 0.4, 1.0) * (1.0 - E.span(t, 1.2, 1.7)) * 0.012 * sin(t * 62.0)
	var names := ["red", "green", "blue"]
	for n in 3:
		things[names[n]].transform = Transform3D(Basis(Vector3.BACK, shake), Vector3.ZERO) * _slot(n)

	# Low on the stack, up with the leap, and away back for the board.
	var rise: float = E.span(t, 0.95, 1.65)
	var away: float = E.span(t, 3.25, 4.75)
	var slide: float = E.span(t, 1.4, 3.6)
	var eye := Vector3(1.75, 0.13, -0.10).lerp(Vector3(2.70, 0.12, lerpf(-0.45, 0.25, slide)), rise).lerp(Vector3(5.25, 0.46, 0.0), away)
	var at := Vector3(-0.3, 0.30, 0.0).lerp(Vector3(-0.3, 1.08, 0.0), rise).lerp(Vector3(-0.3, 2.22, 0.0), away)
	var thud := t - DROP - 0.30
	_shoot(eye + _hand_held(t, 0.004) + Vector3(0, 0.004 * sin(t * 55.0) * E.span(t, 0.4, 1.0) * (1.0 - rise) + E.ring(t, DROP + 0.30, 0.018, 30.0, 7.0) * float(thud > 0.0), 0),
		at, lerpf(lerpf(46.0, 53.0, rise), 47.0, away) - 0.35 * maxf(0.0, t - 4.75), lerpf(lerpf(1.9, 2.85, rise), 5.4, away), lerpf(1.0, 2.2, away), lerpf(lerpf(-2.0, 3.0, E.span(t, 0.8, 3.3)), 0.0, away), 0.06)

	# The board drops, bounces on its ropes and swings to rest.
	var board: Control = things.board
	var size := view.size.x / 1920.0 * 1.36
	var down := 0.0
	var s := t - DROP
	if s < 0.30:
		down = pow(clampf(s / 0.30, 0.0, 1.0), 2.0)
	else:
		down = 1.0 + 0.10 * exp(-(s - 0.30) * 5.0) * sin((s - 0.30) * 17.0)
	board.visible = s > 0.0
	board.scale = Vector2.ONE * size
	var middle := Vector2(287, 0)
	board.pivot_offset = Vector2(287, -300)
	board.rotation = 0.020 * exp(-maxf(s - 0.30, 0.0) * 1.6) * sin(maxf(s - 0.30, 0.0) * 7.0)
	board.position = Vector2(view.size.x * 0.5 - middle.x, lerpf(-340.0 * size, 4.0 * size, down) + 300.0 * (1.0 - size))

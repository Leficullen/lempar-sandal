extends "crew.gd"
## Out through them, the stack built again, the leap, and the name of the game.

const Beach := preload("res://scripts/art/beach_props.gd")

const Signs := preload("res://scripts/art/signs.gd")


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
	# Over the drum, twisting in the air: it goes past his cheek, no more than a hand away.
	var off := 0.76
	var land := 1.24
	var gone := _go("jagoan", s, OVER, 0.0)
	var u := clampf((s - off) / (land - off), 0.0, 1.0)
	boy.position.y = 4.0 * u * (1.0 - u) * 0.74
	var gather := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.50, 0.0), "tilt": Vector3(0.22, 0, 0), "spine": Vector3(0.12, 0, 0), "head": Vector3(-0.15, 0, 0), "foot_l": Vector3(0.10, 0.05, 0.12), "foot_r": Vector3(-0.10, 0.22, -0.34), "toe_r": Vector3(1.2, 0, 0),
		"hand_l": Vector3(0.24, 0.72, 0.24), "hand_r": Vector3(-0.24, 0.74, 0.20), "curl_l": 0.9, "curl_r": 0.9})
	var hurdle := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.66, 0.0), "tilt": Vector3(0.14, 0, 0), "spine": Vector3(0.12, 0, 0), "head": Vector3(-0.10, 0, 0), "foot_l": Vector3(0.14, 0.36, 0.34), "foot_r": Vector3(-0.18, 0.38, -0.24), "knee_l": Vector3(0.3, 0.6, 1.0), "knee_r": Vector3(-0.7, 0.1, 0.9),
		"toe_l": Vector3(0.1, 0, 0), "toe_r": Vector3(1.4, 0, 0), "hand_l": Vector3(0.44, 0.98, -0.02), "hand_r": Vector3(-0.42, 0.94, 0.10), "elbow_l": Vector3(0.6, -0.8, -0.4), "elbow_r": Vector3(-0.6, -0.8, -0.4), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "shape_l": Hand.LOOSE, "shape_r": Hand.LOOSE})
	var twist := _with(hurdle, {"tilt": Vector3(-0.10, -0.55, -0.22), "spine": Vector3(-0.22, -0.55, -0.20), "head": Vector3(-0.05, 0.35, -0.38), "hand_l": Vector3(0.36, 1.18, 0.20), "hand_r": Vector3(-0.50, 0.86, -0.26)})
	var hit := 0.985
	_from_run("jagoan", gone, E.limber(s, [[0.70, gather], [0.86, hurdle, "out"], [hit - 0.03, twist, "out"], [hit + 0.08, twist], [land - 0.02, _with(hurdle, {"foot_l": Vector3(0.12, 0.06, 0.24), "toe_l": Vector3(0.2, 0, 0)})], [land + 0.10, gather]]),
		E.span(s, 0.58, 0.74) * (1.0 - E.span(s, land + 0.08, land + 0.26)))
	boy.face(E.steps(s, [[-9, "semangat"], [hit - 0.07, "kaget"], [hit + 0.10, "yakin"], [land + 0.08, "semangat"]]))
	_heels("jagoan", minf(s, off), OVER, 0, 0.17)
	if s < hit:
		_left["cheek"] = boy.head_at + Vector3(0.10, -0.02, 0.24)
	if s < 1.40:
		_fly("high", things.high_grip, s, 0.62, hit, _left.get("cheek", Vector3(1.4, 1.5, 0.5)), 0.06, 20.0, 0.42)
	things.high.visible = s < 1.40
	if s > 0.70 and s < 1.10:
		_watch(["jagoan"], things.high.global_position)

	# Under the next on one hip.
	var down := 1.22
	var up := 1.56
	gone = _go("cepol", s, UNDER, 0.0)
	var slip := _with(FALLEN, {"firm": true, "pelvis": Vector3(0, 0.145, -0.10), "tilt": Vector3(-0.62, 0, 0), "spine": Vector3(0.05, 0, 0), "head": Vector3(0.42, 0, 0), "foot_l": Vector3(0.10, 0.09, 0.46), "foot_r": Vector3(-0.12, 0.05, 0.16), "knee_l": Vector3(0.1, 1.0, 0.3), "knee_r": Vector3(-0.9, 0.55, 0.3), "toe_l": Vector3(-0.35, 0.1, 0), "toe_r": Vector3(0.6, -0.9, 0),
		"hand_r": Vector3(-0.33, 0.06, -0.40), "hand_l": Vector3(0.36, 0.62, 0.02), "elbow_l": Vector3(1, 0, -0.3), "fingers_l": Vector3.ZERO, "palm_l": Vector3.ZERO})
	var dip := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.42, -0.10), "tilt": Vector3(-0.22, 0, 0), "spine": Vector3(0.10, 0, 0), "head": Vector3(0.05, 0, 0), "foot_l": Vector3(0.12, 0.08, 0.34), "foot_r": Vector3(-0.12, 0.06, 0.02), "hand_l": Vector3(0.34, 0.72, 0.08), "hand_r": Vector3(-0.34, 0.50, -0.10)})
	var rise := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.42, 0.04), "tilt": Vector3(0.36, 0, 0), "spine": Vector3(0.16, 0, 0), "head": Vector3(-0.3, 0, 0), "foot_l": Vector3(0.12, 0.05, 0.20), "foot_r": Vector3(-0.12, 0.08, -0.24), "toe_r": Vector3(0.9, 0, 0), "hand_l": Vector3(0.26, 0.60, -0.14), "hand_r": Vector3(-0.24, 0.64, 0.26), "curl_l": 0.9, "curl_r": 0.9})
	_from_run("cepol", gone, E.limber(s, [[down - 0.06, dip], [down + 0.10, slip, "out"], [up - 0.06, slip], [up + 0.10, rise]]),
		E.span(s, down - 0.20, down - 0.04) * (1.0 - E.span(s, up + 0.08, up + 0.28)))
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
	first.face("garang" if s < 1.0 else "kaget")
	var second: Actor = actors.bob
	second.clips(s, [[-9.0, "hold", 0.0, 1.0, 0.0], [0.65, "charge", 0.0, 2.8, 0.12], [0.93, "throw", 0.0, 1.0, 0.05], [1.62, "dismay", 0.0, 1.0, 0.2]])
	second.face("semangat" if s < 1.5 else "kaget")
	_run("ketua", s, [[-0.6, Vector3(-6.6, 0, -0.85)], [0.8, Vector3(-1.6, 0, -0.85)], [2.1, Vector3(2.9, 0, -0.9)]], "kesal")
	_run("kepang", s, [[-0.6, Vector3(-7.6, 0, 0.5)], [0.8, Vector3(-2.8, 0, 0.6)], [2.1, Vector3(1.5, 0, 1.0)]], "kesal")

	var line: float = E.path(s, [[-0.6, Vector3(-4.2, 0, 0)], [0.0, Vector3(-2.3, 0, 0)], [0.76, Vector3(0.45, 0, 0)], [1.0, Vector3(1.20, 0, 0)], [1.42, Vector3(1.95, 0, 0)], [2.1, Vector3(4.2, 0, 0)]]).x
	_shoot(Vector3(line + 0.55, 0.40, 3.60) + _hand_held(t, 0.008) + Vector3(E.ring(s, hit, 0.014, 60.0, 9.0), E.ring(s, land, 0.012, 50.0, 9.0), 0),
		Vector3(line + 0.10, E.keys(s, [[0.3, 0.74], [0.95, 1.06], [1.25, 0.80], [1.5, 0.62]]), 0.6), 40, 3.75, 1.2, lerpf(-3.0, 3.0, E.span(t, 0.4, 2.4)), 0.05)


# ------------------------------------------------------------------ eyes

func set_eyes_red() -> void:
	_eyes("jagoan")


func set_eyes_girl() -> void:
	_eyes("cepol")


func _eyes(who: String) -> void:
	_cast(who, Vector3.ZERO, 0)
	_sun_from(Vector3(0.35, 0.35, -0.85))
	_bounce(0.9, Vector3(-1.0, -0.05, -0.35))


func _stare(who: String, t: float, side: float) -> void:
	_act(who, _with(STAND, {"tilt": Vector3(0.10, 0, 0), "spine": Vector3(0.14, 0, 0), "head": Vector3(lerpf(0.10, -0.12, E.span(t, 0.04, 0.16)), 0, 0)}), "gigit" if t < 0.10 and who == "jagoan" else "garang" if t > 0.16 and who == "jagoan" else "gigit" if t > 0.12 else "yakin")
	var kid: Actor = actors[who]
	var eyes: Vector3 = kid.head_at + Vector3(0.0, 0.03, 0)
	kid.gaze = eyes + Vector3(3, 0, 0)
	_shoot(eyes + Vector3(lerpf(0.92, 0.70, t / 0.6), -0.03, 0.16 * side), eyes + Vector3(0, -0.035, 0.01 * side), 25, 0.75, 1.5, side * lerpf(8.0, 5.0, t / 0.6), 0.0)


func shot_eyes_red(t: float) -> void:
	_stare("jagoan", t, 1.0)


func shot_eyes_girl(t: float) -> void:
	_stare("cepol", t, -1.0)


func fx_31(t: float, _w: float) -> void:
	_fx_eyes("jagoan", t)


func fx_32(t: float, _w: float) -> void:
	_fx_eyes("cepol", t)


func _fx_eyes(who: String, t: float) -> void:
	fx.ground(actors[who].head_at, Color("5a0a08"), Color("ff7a3a"), 0.5, true)
	fx.lines(0.55, Vector2(0.5, 0.5), 0.55, Color("ffe2c4"))
	fx.wash(Color("fff0d8"), 0.8 * (1.0 - t / 0.07) if t < 0.07 else 0.0)
	fx.glint("glint", actors[who].head_at + Vector3(0.10, -0.008, 0.060 if who == "jagoan" else -0.060), t - 0.10, 0.05, 0.24)


# ------------------------------------------------------------------ get them

const PACK := {"cepak": [-1.2, 0.95, 5.6], "kepang": [-1.5, -0.95, 5.8], "bob": [-2.2, 1.75, 5.6], "jambul": [-2.1, -1.85, 5.6]}

func set_order() -> void:
	_cast("ketua", Vector3(0, 0, 0), -10)
	for who in PACK:
		_cast(who, Vector3(-4, 0, 0), 0)
	_blue_sandal("chief")
	_grip("ketua", "chief", "l")
	_blue_sandal("other")
	_grip("jambul", "other")
	_make_puffs(20)
	_sun_from(Vector3(-0.90, 0.24, -0.34))
	_bounce(1.0, Vector3(-1.0, -0.05, -0.35))


func shot_order(t: float) -> void:
	var before := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.56, -0.04), "tilt": Vector3(-0.05, -0.2, 0), "spine": Vector3(-0.15, -0.55, 0), "head": Vector3(0.10, 0.60, 0), "foot_l": Vector3(0.18, 0.05, 0.16), "foot_r": Vector3(-0.18, 0.05, -0.14), "hand_r": Vector3(-0.38, 1.14, -0.18), "elbow_r": Vector3(-1, -0.2, -0.2), "fingers_r": Vector3(-0.1, 0.9, -0.3), "palm_r": Vector3(0.2, 0, 1), "shape_r": Hand.FLAT,
		"hand_l": Vector3(0.30, 0.74, 0.16), "fingers_l": Vector3(0.1, 0.3, 0.9), "palm_l": Vector3(-0.9, 0, 0), "shape_l": Hand.GRIP})
	var after := _with(before, {"pelvis": Vector3(0, 0.53, 0.08), "tilt": Vector3(0.20, 0.15, 0), "spine": Vector3(0.18, 0.45, 0), "head": Vector3(-0.22, -0.50, 0), "foot_l": Vector3(0.17, 0.05, -0.16), "foot_r": Vector3(-0.17, 0.05, 0.30), "hand_r": Vector3(-0.36, 0.92, 0.52), "fingers_r": Vector3(-0.05, 0.1, 1.0), "palm_r": Vector3(0.2, -1.0, 0), "shape_r": Hand.POINT, "hand_l": Vector3(0.36, 0.76, -0.16)})
	_act("ketua", E.limber(t, [[0.10, before], [0.22, after, "out"], [0.60, after]]), "gigit" if t < 0.12 else "garang")
	var n := 0
	for who in PACK:
		var one: Array = PACK[who]
		var way := [[-1.0, Vector3(one[0] - one[2], 0, one[1])], [0.0, Vector3(one[0], 0, one[1])], [1.0, Vector3(one[0] + one[2], 0, one[1] * 1.05)]]
		_run(who, t, way, ["garang", "semangat", "gigit", "garang"][n], _aimed(t, n) if who == "jambul" else {})
		_heels(who, t, way, n * 4, 0.20)
		n += 1
	_shoot(Vector3(2.05, 0.62, 0.30).lerp(Vector3(1.75, 0.70, 0.26), t / 0.6) + _hand_held(t * 3.0, 0.006), Vector3(0, 0.98, 0.0), 40, 1.8, 1.1, lerpf(6.0, -4.0, t / 0.6), 0.05)
	_quake(t - 0.18, 0.024, 6.0)


func fx_33(t: float, _w: float) -> void:
	fx.sweep("ketuar", "blue", E.span(t, 0.12, 0.16) * (1.0 - E.span(t, 0.26, 0.36)), 0.14, 7)
	fx.lines(0.7 * E.span(t, 0.12, 0.18), Vector2(0.5, 0.42), 0.44)
	fx.dive(0.10 * E.span(t, 0.12, 0.16) * (1.0 - E.span(t, 0.22, 0.4)), Vector2(0.5, 0.42))


# ------------------------------------------------------------------ up it goes again

## Down on both knees, going forward.
const KNEEL := {"firm": true, "pelvis": Vector3(0, 0.255, -0.12), "tilt": Vector3(-0.10, 0, 0), "spine": Vector3(0.10, 0, 0), "head": Vector3.ZERO, "foot_l": Vector3(0.13, 0.05, -0.42), "foot_r": Vector3(-0.13, 0.05, -0.42), "knee_l": Vector3(0.25, -0.8, 0.8), "knee_r": Vector3(-0.25, -0.8, 0.8), "toe_l": Vector3(1.5, 0, 0), "toe_r": Vector3(1.5, 0, 0)}
## Between the stack and all of them, with nothing but his arms.
const WALL := {"firm": true, "pelvis": Vector3(0, 0.52, 0.0), "tilt": Vector3(0.08, 0, 0), "spine": Vector3(0.02, 0, 0), "head": Vector3(-0.08, 0, 0), "foot_l": Vector3(0.23, 0.05, 0.12), "foot_r": Vector3(-0.23, 0.05, -0.08), "knee_l": Vector3(0.5, 0.1, 1), "knee_r": Vector3(-0.5, 0.1, 1), "toe_l": Vector3(0, 0.45, 0), "toe_r": Vector3(0, -0.45, 0),
	"hand_l": Vector3(0.50, 0.92, 0.12), "hand_r": Vector3(-0.50, 0.92, 0.12), "elbow_l": Vector3(0.2, -1, -0.3), "elbow_r": Vector3(-0.2, -1, -0.3), "fingers_l": Vector3(0.45, 0.85, 0.15), "fingers_r": Vector3(-0.45, 0.85, 0.15), "palm_l": Vector3(0, -0.15, 1), "palm_r": Vector3(0, -0.15, 1), "shape_l": Hand.STOP, "shape_r": Hand.STOP}
const BACK := [[-0.6, Vector3(-5.6, 0, 0.02)], [0.0, Vector3(-3.5, 0, 0.02)], [0.36, Vector3(-2.15, 0, 0.02)], [0.66, Vector3(-1.05, 0, 0.01)], [0.90, Vector3(-0.58, 0, 0.0)], [1.02, Vector3(-0.53, 0, 0.0)], [4.0, Vector3(-0.53, 0, 0.0)]]
const GUARD := [[-0.6, Vector3(-3.8, 0, -0.95)], [0.0, Vector3(-1.7, 0, -0.85)], [0.45, Vector3(-0.05, 0, -0.62)], [0.72, Vector3(0.58, 0, -0.46)], [0.86, Vector3(0.66, 0, -0.44)], [4.0, Vector3(0.67, 0, -0.44)]]
const COMING := {"ketua": [2.9, -1.15, 2.6], "cepak": [3.5, 0.10, 2.7], "bob": [4.2, -2.1, 2.7], "kepang": [4.7, -0.5, 2.8], "jambul": [5.2, -1.6, 2.8]}

func set_build() -> void:
	_cast("cepol", BACK[0][1], 0)
	_cast("jagoan", GUARD[0][1], 0)
	for who in COMING:
		_cast(who, Vector3(8, 0, -1), 180)
	_three()
	things.red.transform = _flat(Vector3(-1.42, 0.016, 0.30), 40.0, SIZE)
	things.blue.transform = _flat(Vector3(-1.08, 0.016, -0.26), 150.0, SIZE)
	things.green.transform = _flat(Vector3(-0.22, 0.016, 0.38), 160.0, SIZE)
	things.red_grip = _grip("cepol", "red", "r")
	things.blue_grip = _grip("cepol", "blue", "l")
	things.red_grip.from = things.red.transform
	things.blue_grip.from = things.blue.transform
	_blue_sandal("chief")
	_grip("ketua", "chief", "l")
	_blue_sandal("other")
	_grip("jambul", "other")
	_make_puffs(60)
	_make_clods("clods", 14, 0.6)
	_sun_from(Vector3(-0.84, 0.23, -0.50))
	heavens.set_shader_parameter("dusk", 0.6)
	_bounce(0.60, Vector3(-0.2, -0.2, -1.0))


func shot_build(t: float) -> void:
	# In on her knees, one up on the way with each hand.
	var girl: Actor = actors.cepol
	var gone := _go("cepol", t, BACK, 0.0)
	var red_at := _slot(0)
	var blue_at := _slot(2)
	var slide := _with(KNEEL, {"tilt": Vector3(0.06, 0, 0), "spine": Vector3(0.36, 0, 0), "head": Vector3(-0.34, 0, 0), "hand_l": Vector3(0.27, 0.12, 0.16), "hand_r": Vector3(-0.31, 0.12, 0.16), "elbow_l": Vector3(1, 0.4, -0.3), "elbow_r": Vector3(-1, 0.4, -0.3), "fingers_l": Vector3(0.1, -0.5, 0.85), "fingers_r": Vector3(-0.1, -0.5, 0.85), "palm_l": Vector3(-0.2, -0.85, -0.5), "palm_r": Vector3(0.2, -0.85, -0.5), "shape_l": Hand.GRIP, "shape_r": Hand.GRIP})
	var up := _with(KNEEL, {"tilt": Vector3(0.10, 0, 0), "spine": Vector3(0.16, 0, 0), "head": Vector3(-0.10, 0, 0), "hand_l": Vector3(0.25, 0.58, 0.28), "hand_r": Vector3(-0.25, 0.54, 0.30), "elbow_l": Vector3(1, -0.3, 0), "elbow_r": Vector3(-1, -0.3, 0), "fingers_l": Vector3(-0.1, 0.4, 0.9), "fingers_r": Vector3(0.1, 0.4, 0.9), "palm_l": Vector3(-0.9, 0, 0), "palm_r": Vector3(0.9, 0, 0), "shape_l": Hand.GRIP, "shape_r": Hand.GRIP})
	var bent := _with(KNEEL, {"pelvis": Vector3(0, 0.22, -0.18), "tilt": Vector3(0.55, 0, 0), "spine": Vector3(0.44, 0, 0), "head": Vector3(-0.62, -0.25, 0), "elbow_l": Vector3(1, 0.2, 0), "elbow_r": Vector3(-1, 0.2, 0), "fingers_l": Vector3(-0.2, -0.5, 0.8), "fingers_r": Vector3(0.2, -0.5, 0.8), "palm_l": Vector3(-0.8, -0.3, 0), "palm_r": Vector3(0.8, -0.3, 0), "shape_l": Hand.GRIP, "shape_r": Hand.GRIP})
	var red_hand := girl.here(red_at.origin + Vector3(-0.05, 0.15, 0.02))
	var blue_hand := girl.here(blue_at.origin + Vector3(-0.07, 0.15, -0.02))
	var one := _with(bent, {"hand_r": red_hand, "hand_l": Vector3(0.33, 0.40, 0.06)})
	var both := _with(bent, {"hand_r": red_hand + Vector3(-0.10, 0.10, -0.10), "hand_l": blue_hand, "shape_r": Hand.LOOSE})
	var last := _with(bent, {"pelvis": Vector3(0, 0.235, -0.12), "head": Vector3(-0.55, -0.35, 0), "hand_r": girl.here(Vector3(-0.27, 0.10, 0.34)), "fingers_r": Vector3(0.1, -0.25, 0.95), "palm_r": Vector3(0, -1, 0), "shape_r": Hand.REACH, "hand_l": Vector3(0.22, 0.34, 0.22), "shape_l": Hand.LOOSE})
	_from_run("cepol", gone, E.limber(t, [[0.40, slide], [0.72, slide], [0.92, up], [1.12, one], [1.30, one], [1.50, both], [1.70, both], [1.98, last], [4.0, last]]), E.span(t, 0.18, 0.40))
	girl.face(E.steps(t, [[-9, "semangat"], [0.40, "fokus"], [1.75, "semangat"]]))
	things.red_grip.share = E.span(t, 0.42, 0.52)
	things.blue_grip.share = E.span(t, 0.52, 0.62)
	for each in [["red", things.red_grip, red_at, 1.24], ["blue", things.blue_grip, blue_at, 1.62]]:
		var put: float = each[3]
		if t >= put - 0.07:
			if not _left.has(each[0]):
				_left[each[0]] = things[each[0]].global_transform
			each[1].on = false
			things[each[0]].global_transform = (_left[each[0]] as Transform3D).interpolate_with(each[2], E.span(t, put - 0.07, put))
			things[each[0]].rotation.z += E.ring(t, put, 0.05, 40.0, 12.0) if t > put else 0.0
	for i in 14:
		var born := 0.22 + i * 0.05
		_kick_up(i, E.path(born, BACK) + Vector3(-0.05, 0, 0.12 * (i % 3 - 1)), t - born, 0.24)
	_clods("clods", Vector3(-0.60, 0, 0.05), t - 0.80, Vector3(1.0, 0, 0.3))

	# He goes past her, and stands there.
	var boy: Actor = actors.jagoan
	var ran := _go("jagoan", t, GUARD, E.keys(t, [[0.0, -8.0], [0.80, 6.0]]))
	var sway := sin(t * 9.0)
	_from_run("jagoan", ran, _with(WALL, {"pelvis": Vector3(0.015 * sway, 0.52, 0), "head": Vector3(-0.08, E.keys(t, [[1.20, 0.0], [1.40, -0.85], [1.75, -0.85], [1.95, 0.0]]), 0)}), E.span(t, 0.56, 0.84))
	boy.face(E.steps(t, [[-9, "semangat"], [0.7, "garang"], [1.36, "semangat"], [1.92, "garang"]]))
	for i in 6:
		_kick_up(16 + i, Vector3(0.66 + 0.24 * cos(i), 0, -0.42 + 0.18 * sin(i)), t - 0.76, 0.18)
	var n := 0
	for who in COMING:
		var from: Array = COMING[who]
		var way := [[-1.0, Vector3(from[0] + from[2] * 1.9 + 1.2, 0, from[1])], [0.0, Vector3(from[0] + from[2] * 0.9 + 1.2, 0, from[1])], [2.4, Vector3(from[0] - from[2] * 0.40, 0, from[1])]]
		_run(who, t, way, ["garang", "semangat", "semangat", "garang", "semangat"][n], _mirrored(_aimed(t, n)) if who == "ketua" else _aimed(t, n) if who == "jambul" else {})
		_heels(who, t, way, 22 + n * 4, 0.18)
		n += 1

	var near: float = E.span(t, 0.35, 1.9, "smooth")
	_shoot(Vector3(-0.75, 0.24, 2.75).lerp(Vector3(-0.10, 0.34, 2.05), near) + _hand_held(t * 2.0, 0.005), Vector3(E.keys(t, [[0.0, -0.70], [0.45, -0.35], [0.95, 0.05]]), lerpf(0.60, 0.62, near), -0.1), 43, lerpf(2.8, 2.1, near), 1.1, lerpf(-4.0, 2.0, near), 0.05)
	_quake(t - 0.40, 0.012, 9.0)


func fx_40(t: float, w: float) -> void:
	fx.rush(0.55 * (1.0 - E.span(w, 0.55, 0.85)), 0.03, 0.44)
	fx.glint("tok_1", _slot(0).origin + Vector3(0, 0.12, 0.08), w - 1.24, 0.13, 0.22)
	fx.glint("tok_2", _slot(2).origin + Vector3(0, 0.12, 0.08), w - 1.62, 0.13, 0.22)
	fx.ring("tok_a", Vector3(0, 0.02, 0), w - 1.24, 0.45, Vector3.UP, Color("ffe9b0"), 0.25)
	fx.ring("tok_b", Vector3(0, 0.02, 0), w - 1.62, 0.45, Vector3.UP, Color("ffe9b0"), 0.25)
	if w < 0.55:
		_watch(["cepol"], things.red.global_position)
	elif w > 1.70:
		_watch(["cepol"], things.green.global_position)
	if w > 1.36 and w < 1.8:
		_watch(["jagoan"], Vector3(0, 0.2, 0))
	var _unused := t


# ------------------------------------------------------------------ those who are out

const OUT := {"klimis": [-0.92, -0.10, 0.10], "jilbab": [0.0, 0.10, 0.0], "lurus": [0.90, -0.15, 0.16]}

func set_hooray() -> void:
	for who in OUT:
		_cast(who, Vector3(OUT[who][0], 0, OUT[who][1]), -90.0 - 14.0 * signf(OUT[who][0]))
	_make_puffs(30)
	_sun_from(Vector3(-0.80, 0.24, -0.55))
	heavens.set_shader_parameter("dusk", 0.6)
	_bounce(0.75, Vector3(-0.1, -0.15, -1.0))


func shot_hooray(t: float) -> void:
	var n := 0
	for who in OUT:
		var one: Array = OUT[who]
		var kid: Actor = actors[who]
		var s: float = t - one[2]
		var off := 0.44
		var u := fposmod(s - off, 0.52) / 0.40 if s > off else -1.0  # and again, and again
		var high := 0.30 * 4.0 * u * (1.0 - u) if u > 0.0 and u < 1.0 else 0.0
		kid.position = Vector3(one[0], high, one[1])
		var side := -1.0 if n % 2 else 1.0
		var sat := _with(FALLEN, {"pelvis": Vector3(0, 0.115, -0.14), "foot_l": Vector3(0.20, 0.06, 0.26), "foot_r": Vector3(-0.16, 0.06, 0.34), "hand_l": Vector3(0.27, 0.05, -0.42), "hand_r": Vector3(-0.27, 0.05, -0.42), "head": Vector3(-0.05, 0, 0)})
		var gather := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.40, -0.06), "tilt": Vector3(0.30, 0, 0), "spine": Vector3(0.20, 0, 0), "head": Vector3(-0.35, 0, 0), "hand_l": Vector3(0.30, 0.60, -0.14), "hand_r": Vector3(-0.30, 0.60, -0.14), "elbow_l": Vector3(0.6, 0, -1), "elbow_r": Vector3(-0.6, 0, -1), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "shape_l": Hand.FIST, "shape_r": Hand.FIST})
		var up := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.665, 0), "tilt": Vector3(-0.04, 0, 0.05 * side), "spine": Vector3(-0.10, 0, 0), "head": Vector3(-0.02, 0, 0.06 * side), "foot_l": Vector3(0.15, 0.22 if side > 0.0 else 0.12, -0.18), "foot_r": Vector3(-0.15, 0.12 if side > 0.0 else 0.22, -0.18), "toe_l": Vector3(0.9, 0.1, 0), "toe_r": Vector3(0.9, -0.1, 0), "knee_l": Vector3(0.35, 0.1, 1), "knee_r": Vector3(-0.35, 0.1, 1),
			"hand_l": Vector3(0.35, 1.25, 0.10), "hand_r": Vector3(-0.35, 1.25, 0.10), "elbow_l": Vector3(1, -0.4, 0), "elbow_r": Vector3(-1, -0.4, 0), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "shape_l": Hand.FIST if n != 2 else Hand.STOP, "shape_r": Hand.FIST if n != 2 else Hand.STOP})
		var down := _with(gather, {"pelvis": Vector3(0, 0.50, -0.05), "tilt": Vector3(0.12, 0, 0), "spine": Vector3(0.05, 0, 0), "head": Vector3(-0.12, 0, 0), "hand_l": Vector3(0.35, 1.02, 0.14), "hand_r": Vector3(-0.35, 1.02, 0.14), "elbow_l": Vector3(1, -0.6, 0), "elbow_r": Vector3(-1, -0.6, 0), "shape_l": up.shape_l, "shape_r": up.shape_r})
		_act(who, E.limber(s, [[0.10, sat], [0.34, gather], [off + 0.10, up, "out"], [off + 0.30, up], [off + 0.42, down], [off + 0.62, up, "out"], [off + 0.80, up], [off + 0.96, down]]),
			E.steps(s, [[-9, "kaget"], [0.20, "semangat"], [off, "juara" if n == 1 else "senang" if n == 2 else "semangat"]]))
		for k in 6:
			_kick_up(n * 10 + k, Vector3(one[0] + 0.18 * cos(k * 1.05), 0, one[1] + 0.18 * sin(k * 1.05)), s - off, 0.20)
		n += 1
	var rise: float = E.span(t, 0.24, 0.50, "smooth")
	_shoot(Vector3(0.10, 0.42, 2.55).lerp(Vector3(-0.05, 0.30, 3.10), rise) + _hand_held(t * 2.5, 0.005), Vector3(0, 0.50, 0).lerp(Vector3(0, 1.27, 0), rise), 44, lerpf(2.7, 3.1, rise), 1.0, lerpf(3.0, -3.0, t / 1.2), 0.05)


func fx_41(t: float, _w: float) -> void:
	fx.word("AYO!", Vector2(0.50, 0.108), t - 0.48, 0.092, Color("ffd23f"), -0.06, 0.62)
	fx.lines(0.55 * E.span(t, 0.40, 0.52), Vector2(0.5, 0.62), 0.52, Color("ffe7a8"))
	for who in OUT:
		fx.ring("up_" + who, Vector3(OUT[who][0], 0.03, OUT[who][1]), t - 0.44 - OUT[who][2], 0.8, Vector3.UP, Color("ffe0b0"), 0.35)


# ------------------------------------------------------------------ the last sandal, once more

const TOK := 1.02
const SHADE := 1.38

func set_last() -> void:
	_cast("cepol", Vector3(-0.50, 0, -0.04), -14)
	_cast("jagoan", Vector3(0.66, 0, -1.0), 4)
	_three()
	# Over them against the sun: only his shadow.
	_cast("ketua", Vector3(0, 0, -9), 0)
	for mesh: GeometryInstance3D in actors.ketua.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_sun_from(Vector3(-0.88, 0.25, -0.40))
	heavens.set_shader_parameter("dusk", 0.75)
	_bounce(0.50, Vector3(-0.35, -0.35, -1.0))


func shot_last(t: float) -> void:
	_ease_in(t, TOK)
	var girl: Actor = actors.cepol
	var put := _sit({"tilt": Vector3(0.34, 0, 0), "spine": Vector3(0.40, 0.22, 0), "head": Vector3(-0.54, -0.16, 0.04), "hand_l": Vector3(0.27, 0.40, 0.19)}).merged(_pinch(girl), true)
	var open := _with(put, _pinch(girl, 0.10))
	var up := _sit({"pelvis": Vector3(0, 0.26, -0.12), "tilt": Vector3(0.16, 0, 0), "spine": Vector3(0.10, 0.20, 0), "head": Vector3(-0.62, -0.30, 0), "hand_l": Vector3(0.24, 0.52, 0.32), "hand_r": Vector3(-0.22, 0.46, 0.30), "fingers_l": Vector3(0.1, 0.85, 0.35), "fingers_r": Vector3(-0.1, 0.85, 0.35), "palm_l": Vector3(0, -0.3, 0.9), "palm_r": Vector3(0, -0.3, 0.9), "shape_l": Hand.STOP, "shape_r": Hand.STOP})
	_act("cepol", E.limber(t, [[TOK + 0.08, put], [TOK + 0.26, open, "out"], [SHADE + 0.06, open], [SHADE + 0.24, up, "out"], [4.0, up]]), E.steps(t, [[-9, "gigit"], [TOK, "fokus"], [TOK + 0.12, "senang"], [SHADE + 0.08, "kaget"]]), sin(t * 2.4) * 0.002)
	var over := _with(WALL, {"head": Vector3(0.12, -1.0, 0), "spine": Vector3(0.06, -0.35, 0)})
	var sees := _with(WALL, {"pelvis": Vector3(0, 0.48, 0), "head": Vector3(-0.34, -0.55, 0), "spine": Vector3(-0.04, -0.15, 0)})
	_act("jagoan", E.limber(t, [[SHADE + 0.02, over], [SHADE + 0.20, sees, "out"], [4.0, sees]]), E.steps(t, [[-9, "fokus"], [TOK + 0.10, "semangat"], [SHADE + 0.06, "garang"]]))
	_watch(["cepol"], things.green.global_position if t < SHADE else Vector3(3, 3.2, -0.5))
	_watch(["jagoan"], Vector3(0, 0.25, 0) if t < SHADE else Vector3(4, 2.4, -0.6))
	var to_sun := sun.basis.z
	var chief: Actor = actors.ketua
	var pass_by: float = E.span(t, SHADE - 0.02, SHADE + 0.50, "line")
	chief.position = Vector3(1.9, 0.35, 0.35).lerp(Vector3(-1.1, 0.35, 0.10), pass_by) + to_sun * 3.2 - Vector3(0, 0.75, 0)
	chief.rotation.y = PI
	chief.visible = t > SHADE - 0.05
	_act("ketua", _chief_up(1.0), "garang")
	var near: float = E.span(t, 0.0, TOK, "smooth")
	var back: float = E.span(t, SHADE + 0.02, SHADE + 0.40, "smooth")
	_shoot(Vector3(0.12, 0.30, 1.62).lerp(Vector3(-0.02, 0.28, 1.36), near).lerp(Vector3(-0.10, 0.20, 1.85), back) + _hand_held(t, 0.003), Vector3(0.08, 0.45, 0).lerp(Vector3(0.10, 0.66, -0.1), back), 44, lerpf(1.55, 1.40, near) + 0.45 * back, 0.75, lerpf(2.0, -1.0, near), 0.06)


func fx_42(_t: float, w: float) -> void:
	fx.glint("tok", Vector3(0.0, 0.30, 0.10), w - TOK, 0.13, 0.30)
	fx.ring("tok_ring", Vector3(0, 0.02, 0), w - TOK, 0.40, Vector3.UP, Color("ffe9b0"), 0.35)
	fx.gloom(0.40 * E.span(w, SHADE, SHADE + 0.30))
	_quake(w - TOK, 0.006, 14.0)


# ------------------------------------------------------------------ off the ground

func set_lift_blue() -> void:
	_lift_set("ketua", 32.0)
	_blue_sandal("chief")
	_grip("ketua", "chief", "l")


func set_lift_red() -> void:
	_lift_set("jagoan", -32.0)


func _lift_set(who: String, yaw: float) -> void:
	_cast(who, Vector3.ZERO, yaw)
	_make_puffs(24)
	_make_clods("clods", 22, 0.9)
	_sun_from(Vector3(-0.90, 0.22, -0.25 if who == "ketua" else 0.25))
	heavens.set_shader_parameter("dusk", 1.0)
	_grove()
	_bounce(1.0, Vector3(-1.0, 0.05, -0.1))


func _lift(who: String, t: float, side: float) -> void:
	var kid: Actor = actors[who]
	var off := 0.16
	var a := kid.rotation.y
	var v := maxf(0.0, t - off)
	kid.position = Vector3(cos(a), 0, -sin(a)) * (0.5 * (t - off) + 0.9 * v) + Vector3(0, 3.4 * v - 4.0 * v * v, 0)
	var crouch := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.42, -0.02), "tilt": Vector3(0.36, 0, 0), "spine": Vector3(0.24, 0, 0), "head": Vector3(-0.42, 0, 0), "foot_l": Vector3(0.12, 0.05, 0.16), "foot_r": Vector3(-0.12, 0.10, -0.26), "toe_r": Vector3(0.9, 0, 0),
		"hand_l": Vector3(0.34, 0.60, -0.26), "hand_r": Vector3(-0.34, 0.64, -0.26), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "shape_l": Hand.FIST, "shape_r": Hand.FIST})
	if who == "ketua":
		crouch.shape_l = Hand.GRIP
	_act(who, E.limber(t, [[0.10, crouch], [0.30, _boy_up(0.0) if who == "jagoan" else _chief_up(0.0), "out"], [0.6, _boy_up(1.0) if who == "jagoan" else _chief_up(1.0)]]), "gigit" if t < 0.18 else "garang")
	_sway(t)
	for n in 10:
		_kick_up(n, Vector3(0.24 * cos(n * 0.63), 0, 0.24 * sin(n * 0.63)), t - off, 0.34)
	_clods("clods", Vector3.ZERO, t - off, Vector3(0.6, 0.5, 0))
	_shoot(Vector3(1.75, 0.12, 0.45 * side) + _hand_held(t * 3.0, 0.004), Vector3(0.1, lerpf(0.50, 1.62, E.span(t, 0.12, 0.42)), 0.0), 50, 1.7, 1.1, side * lerpf(-4.0, 10.0, t / 0.5), 0.05)
	_quake(t - off, 0.026, 8.0)


func shot_lift_blue(t: float) -> void:
	_lift("ketua", t, 1.0)


func shot_lift_red(t: float) -> void:
	_lift("jagoan", t, -1.0)


func fx_37(t: float, _w: float) -> void:
	_fx_lift(t, "blue")


func fx_38(t: float, _w: float) -> void:
	_fx_lift(t, "red")


func _fx_lift(t: float, team: String) -> void:
	fx.ring("push", Vector3(0, 0.03, 0), t - 0.16, 1.7, Vector3.UP, Effects.TEAM[team].lightened(0.4), 0.34)
	fx.lines(0.8 * E.span(t, 0.14, 0.20), Vector2(0.5, 0.40), 0.42)
	fx.dive(0.06 * E.span(t, 0.14, 0.18) * (1.0 - E.span(t, 0.24, 0.36)), Vector2(0.5, 0.8))
	fx.wash(Color("fff0d8"), 0.7 * (1.0 - t / 0.06) if t < 0.06 else 0.0)


# ------------------------------------------------------------------ the leap, and the name

## In the air with both hands open in front of him. `u` from leaving the ground to the top.
static func _boy_up(u: float) -> Dictionary:
	return {"firm": true, "pelvis": Vector3(0, 0.70, -0.04), "tilt": Vector3(0.20 + 0.05 * u, 0.10, 0), "spine": Vector3(0.16, 0.12, 0), "head": Vector3(-0.22, -0.12, 0),
		"foot_l": Vector3(0.13, 0.44, 0.30), "foot_r": Vector3(-0.14, 0.34 + 0.03 * u, -0.46), "knee_l": Vector3(0.4, 0.6, 1.0), "knee_r": Vector3(-0.3, -0.6, 1.0), "toe_l": Vector3(0.5, 0.1, 0), "toe_r": Vector3(1.5, 0, 0),
		"hand_l": Vector3(0.13, 0.83 + 0.03 * u, 0.66), "hand_r": Vector3(-0.20, 0.64 + 0.02 * u, 0.56), "elbow_l": Vector3(1.0, -0.5, 0.0), "elbow_r": Vector3(-1.0, -0.6, 0.0),
		"fingers_l": Vector3(0.18, 0.95, 0.20), "fingers_r": Vector3(-0.22, 0.90, 0.30), "palm_l": Vector3(0, -0.20, 1), "palm_r": Vector3(0, -0.25, 1), "shape_l": Hand.STOP, "shape_r": Hand.STOP}


## Bent back like a bow and open to us, the sandal far behind his head, the other arm at his mark.
static func _chief_up(u: float) -> Dictionary:
	return _mirrored({"firm": true, "pelvis": Vector3(0, 0.70, 0.02), "tilt": Vector3(-0.10 - 0.04 * u, -0.40, 0), "spine": Vector3(-0.26 - 0.06 * u, -0.62, 0), "head": Vector3(0.20, 0.95, 0.06),
		"foot_l": Vector3(0.10, 0.44, 0.34), "foot_r": Vector3(-0.14, 0.30 + 0.03 * u, -0.44), "knee_l": Vector3(0.3, 0.7, 1.0), "knee_r": Vector3(-0.4, -0.5, 1.0), "toe_l": Vector3(0.4, 0.1, 0), "toe_r": Vector3(1.5, 0, 0),
		"hand_r": Vector3(-0.42, 1.26 + 0.03 * u, -0.36 - 0.05 * u), "elbow_r": Vector3(-1.0, 0.25, -0.35), "fingers_r": Vector3(-0.25, 0.88, -0.40), "palm_r": Vector3(0.1, 0.40, 0.90), "shape_r": Hand.GRIP,
		"hand_l": Vector3(0.12, 1.02 + 0.02 * u, 0.56), "elbow_l": Vector3(0.7, -0.8, 0), "fingers_l": Vector3(0.05, 0.35, 0.95), "palm_l": Vector3(-0.3, -0.9, 0.3), "shape_l": Hand.REACH})


const DROP := 3.1  # when the board comes down
const LANDS := 0.22  # and how long it takes
## Who: where, which way, how high off the ground.
const HOST := {"cepol": [Vector3(-0.60, 0, 1.92), 52.0, 0.30], "kepang": [Vector3(-0.60, 0, -1.98), -50.0, 0.32],
	"klimis": [Vector3(-2.3, 0, 0.66), 35.0, 0.24], "cepak": [Vector3(-2.3, 0, -0.62), -35.0, 0.20],
	"lurus": [Vector3(-2.7, 0, 2.02), 42.0, 0.10], "bob": [Vector3(-2.6, 0, -1.42), -44.0, 0.30],
	"jilbab": [Vector3(-1.9, 0, 3.35), 45.0, 0.50], "jambul": [Vector3(-1.9, 0, -3.35), -45.0, 0.50]}

## Each in the air in their own way: one knee driven up, the other leg stretched out behind.
static func _springing(who: String) -> Dictionary:
	var base := {"firm": true, "pelvis": Vector3(0, 0.68, 0), "tilt": Vector3(0.08, 0.08, 0), "spine": Vector3(-0.08, 0.10, 0), "head": Vector3(-0.04, -0.15, 0), "foot_l": Vector3(0.13, 0.42, 0.32), "foot_r": Vector3(-0.15, 0.24, -0.38), "knee_l": Vector3(0.3, 0.7, 1), "knee_r": Vector3(-0.25, 0.0, 1), "toe_l": Vector3(0.45, 0.05, 0), "toe_r": Vector3(1.35, 0, 0),
		"fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "shape_l": Hand.FIST, "shape_r": Hand.FIST, "elbow_l": Vector3(1, -0.4, 0), "elbow_r": Vector3(-1, -0.4, 0),
		"hand_l": Vector3(0.40, 1.16, 0.12), "hand_r": Vector3(-0.42, 1.02, -0.12)}
	match who:
		"klimis":  # both arms up, all joy
			return _with(base, {"hand_l": Vector3(0.38, 1.24, 0.08), "hand_r": Vector3(-0.38, 1.24, 0.08), "shape_l": Hand.STOP, "shape_r": Hand.STOP, "spine": Vector3(-0.14, 0, 0), "head": Vector3(0, 0, 0.08)})
		"cepak":  # a punch at the sky
			return _mirrored(_with(base, {"hand_l": Vector3(0.26, 1.26, 0.20), "hand_r": Vector3(-0.32, 0.74, -0.12), "elbow_r": Vector3(-0.6, -0.1, -1)}))
		"lurus":  # wide open
			return _mirrored(_with(base, {"hand_l": Vector3(0.50, 1.08, 0.04), "hand_r": Vector3(-0.50, 1.08, 0.04), "shape_l": Hand.STOP, "shape_r": Hand.STOP, "tilt": Vector3(-0.04, 0, 0)}))
		"bob":  # one fist ahead of her, one above
			return _with(base, {"hand_l": Vector3(0.18, 0.92, 0.46), "elbow_l": Vector3(1, -0.7, 0), "hand_r": Vector3(-0.36, 1.24, 0.06), "tilt": Vector3(0.02, 0.05, 0.04)})
		"cepol":  # an arm across, a fist drawn back
			return _with(base, {"hand_r": Vector3(-0.30, 0.80, 0.04), "elbow_r": Vector3(-0.5, -0.2, -1)})
		"jilbab":
			return _with(base, {"hand_l": Vector3(0.36, 1.22, 0.10), "hand_r": Vector3(-0.38, 0.84, -0.10), "elbow_r": Vector3(-0.8, -0.2, -0.8)})
		"jambul":  # his drawn back, the other hand at his mark
			return _with(base, {"hand_r": Vector3(-0.38, 1.22, -0.20), "elbow_r": Vector3(-1, 0.1, -0.2), "fingers_r": Vector3(-0.1, 0.8, -0.5), "palm_r": Vector3(0.2, 0.5, 0.8), "shape_r": Hand.GRIP, "hand_l": Vector3(0.20, 0.98, 0.46), "elbow_l": Vector3(1, -0.7, 0), "shape_l": Hand.REACH})
	return base


func set_leap() -> void:
	_three()
	_stand(Vector3(0.10, 0, 0))
	_cast("jagoan", Vector3(0.0, 0, 0.78), 62)
	_cast("ketua", Vector3(0.0, 0, -0.80), -62)
	for who in HOST:
		_cast(who, HOST[who][0], HOST[who][1])
	_blue_sandal("chief")
	_grip("ketua", "chief", "l")
	_blue_sandal("other")
	_grip("jambul", "other")
	_make_feathers("leaves", 26)
	_make_clods("clods_l", 20, 1.0)
	_make_clods("clods_r", 20, 1.0)
	_make_puffs(70)
	_sun_from(Vector3(-0.96, 0.24, 0.0))
	heavens.set_shader_parameter("dusk", 1.0)
	_grove()
	_make_motes(60)
	env.volumetric_fog_density = 0.005
	_bounce(1.05, Vector3(-1.0, 0.0, -0.05))
	# The board from the menu, on its two ropes.
	view.msaa_2d = Viewport.MSAA_8X
	var layer := CanvasLayer.new()
	layer.layer = 4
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


## What stands behind the last pictures: bamboo thick on both sides and bending over the
## yard, palms and roofs against the light, washing on a line, kites, and birds going home.
func _grove() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# Against the sun leaves lose their green: gold where it comes through them, dusk where not.
	var late := MeshKit.material(0.0).duplicate() as ShaderMaterial
	late.shader = Shader.new()
	late.shader.code = prop.code.replace("ALBEDO = pow(COLOR.rgb, vec3(2.2));", "ALBEDO = pow(COLOR.rgb, vec3(2.2)) * vec3(0.95, 0.42, 0.40) + vec3(0.012, 0.004, 0.012);")
	var stalks := []
	for i in 4:
		var s := MeshKit.new()
		var l := MeshKit.new()
		Props.bamboo(s, l, 60 + i, 20, 4, 6)
		stalks.append([s.mesh(), l.mesh()])
	# x, how far to the side, how large, how far it bends in
	for one in [[-2.9, 4.7, 1.05, 0.30], [-4.0, 4.3, 1.15, 0.30], [-4.6, 5.8, 1.25, 0.26], [-5.6, 5.0, 1.2, 0.24], [-6.4, 6.6, 1.3, 0.20], [-7.4, 5.6, 1.25, 0.18], [-8.6, 7.2, 1.4, 0.14], [-9.8, 6.0, 1.3, 0.10], [-11.8, 7.4, 1.45, 0.08]]:
		for side in [-1.0, 1.0]:
			var n := rng.randi() % 4
			var turn := Basis(Vector3.RIGHT, -side * (one[3] + rng.randf_range(-0.04, 0.04))) * Basis(Vector3.UP, rng.randf() * TAU)
			for k in 2:
				var node := MeshInstance3D.new()
				node.mesh = stalks[n][k]
				node.material_override = late
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				stage.add_child(node)
				node.transform = Transform3D(turn.scaled(Vector3.ONE * one[2]), Vector3(one[0] + rng.randf_range(-0.3, 0.3), 0, side * (one[1] + rng.randf_range(-0.2, 0.3))))
	var put := func(make: Callable, at: Vector3, turn: float, size: float) -> void:
		var s := MeshKit.new()
		var l := MeshKit.new()
		s.xform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
		l.xform = s.xform
		make.call(s, l)
		for node in [s.node(stage), l.node(stage)]:
			node.material_override = late
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	put.call(func(s, l): Beach.palm(s, l, 7.4, 1.5, 3), Vector3(-14.5, 0, 3.9), PI / 2, 1.0)
	put.call(func(s, l): Beach.palm(s, l, 6.2, 1.2, 5), Vector3(-17.0, 0, 2.2), PI / 2 + 0.6, 1.0)
	put.call(func(s, l): Beach.palm(s, l, 7.0, 1.6, 8), Vector3(-15.5, 0, -4.4), -PI / 2, 1.0)
	put.call(func(s, l): Beach.palm(s, l, 5.6, 1.0, 9), Vector3(-18.0, 0, -2.2), -PI / 2 - 0.5, 1.0)
	put.call(func(s, l): Props.house(s, l, 0), Vector3(-15.5, 0, 6.2), PI / 2, 1.0)
	put.call(func(s, l): Props.house(s, l, 2), Vector3(-15.0, 0, -7.0), PI / 2, 1.0)
	put.call(func(s, l): Props.house(s, l, 3), Vector3(-18.5, 0, 0.4), PI / 2, 0.9)
	put.call(func(s, l): Props.fence(s, 9.0), Vector3(-12.6, 0, 4.5), PI / 2, 1.0)
	# Washing, still out.
	var line := MeshKit.new()
	for x in [0.0, 3.4]:
		line.rod(Vector3(-6.2, 0, 1.0 + x), Vector3(-6.2, 1.95, 1.0 + x), 0.030, Color("93ab42"), 6)
		line.rod(Vector3(-6.2, 0, -1.0 - x), Vector3(-6.2, 1.95, -1.0 - x), 0.030, Color("93ab42"), 6)
	for side in [-1.0, 1.0]:
		line.rod(Vector3(-6.2, 1.90, side), Vector3(-6.2, 1.90, side * 4.4), 0.008, Color("5a3a22"), 4)
	line.node(stage, 0.003).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	things.washing = []
	var n := 0
	for side in [-1.0, 1.0]:
		for at in [0.35, 1.05, 1.75, 2.45, 3.05]:
			var cloth := MeshKit.new()
			var wide := 0.26 if n % 3 else 0.32
			var long: float = [0.62, 0.44, 0.72, 0.50][n % 4]
			var color: Color = [Color("e9d9bf"), Color("c4301f"), Color("3f7fc4"), Color("e2a52e"), Color("4b9a5a")][n % 5]
			for face in [1.0, -1.0]:
				cloth.quad(Vector3(0, 0, -wide * face), Vector3(0, 0, wide * face), Vector3(0, -long, wide * 0.94 * face), Vector3(0, -long, -wide * 0.94 * face), Vector3(face, 0, 0), color)
			var node := cloth.node(stage, 0.0)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.position = Vector3(-6.2, 1.90, side * (1.0 + at))
			things.washing.append(node)
			n += 1
	# Kites: a stick frame, two colours of paper, and a tail.
	things.kites = []
	for one in [[Vector3(-12.0, 5.9, 2.5), Color("d5352c"), Color("fff1d6"), 1.0], [Vector3(-13.0, 7.0, -2.2), Color("ffd23f"), Color("2f6fd1"), 1.05], [Vector3(-19.0, 7.0, 0.9), Color("3d9a52"), Color("ffd23f"), 0.9]]:
		var kite := MeshKit.new()
		var top := Vector3(0, 0.50, 0)
		var low := Vector3(0, -0.62, 0)
		var left := Vector3(0, 0.10, 0.44)
		var right := Vector3(0, 0.10, -0.44)
		for face in [1.0, -1.0]:
			var off := Vector3(0.004 * face, 0, 0)
			kite.quad(top + off, left + off, low + off, top + off, Vector3(face, 0, 0), one[1])
			kite.quad(top + off, low + off, right + off, top + off, Vector3(face, 0, 0), one[2])
			kite.quad(top + off, low + off, left + off, top + off, Vector3(face, 0, 0), one[1])
			kite.quad(top + off, right + off, low + off, top + off, Vector3(face, 0, 0), one[2])
		kite.rod(top, low, 0.010, Color("6b4526"), 5)
		kite.rod(left, right, 0.010, Color("6b4526"), 5)
		for k in 7:
			var y := -0.72 - k * 0.17
			for face in [1.0, -1.0]:
				kite.quad(Vector3(0, y, 0.09), Vector3(0, y - 0.07, -0.09), Vector3(0, y - 0.13, -0.05), Vector3(0, y - 0.06, 0.12), Vector3(face, 0, 0), one[1 + k % 2])
				kite.quad(Vector3(0, y - 0.06, 0.12), Vector3(0, y - 0.13, -0.05), Vector3(0, y - 0.07, -0.09), Vector3(0, y, 0.09), Vector3(face, 0, 0), one[1 + k % 2])
		var node := kite.node(stage, 0.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.set_meta("home", one[0])
		node.scale = Vector3.ONE * one[3] * 1.25
		things.kites.append(node)
	things.birds = []
	for i in 9:
		var bird := MeshKit.new()
		for side in [-1.0, 1.0]:
			for face in [1.0, -1.0]:
				bird.quad(Vector3(0, 0, 0), Vector3(0, 0.10, side * 0.16), Vector3(0, 0.03, side * 0.42), Vector3(0, 0.04, side * 0.15), Vector3(face, 0, 0), Color("2a1420"))
				bird.quad(Vector3(0, 0.04, side * 0.15), Vector3(0, 0.03, side * 0.42), Vector3(0, 0.10, side * 0.16), Vector3(0, 0, 0), Vector3(face, 0, 0), Color("2a1420"))
		var node := bird.node(stage, 0.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		things.birds.append(node)


func _sway(t: float) -> void:
	for i in things.washing.size():
		things.washing[i].rotation = Vector3(0.03 * sin(_beat(t, 1.4) + i), 0.10 * sin(_beat(t, 1.1) + i * 0.7), 0.16 + 0.12 * sin(_beat(t, 1.9) + i * 0.9))
	for i in things.kites.size():
		var kite: Node3D = things.kites[i]
		kite.position = (kite.get_meta("home") as Vector3) + Vector3(0, 0.20 * sin(_beat(t, 0.9) + i * 2.0), 0.28 * sin(_beat(t, 0.6) + i * 1.4))
		kite.rotation = Vector3([0.35, -0.40, 0.25][i] + 0.10 * sin(_beat(t, 1.1) + i), 0, 0.20)
	for i in things.birds.size():
		var bird: Node3D = things.birds[i]
		var row: int = i - 4
		bird.visible = not looping  # they would have to come back
		bird.position = Vector3(-26.0, 9.2 - 0.45 * absf(row) + 0.10 * sin(_beat(t, 1.3) + i), 5.2 + row * 0.95 - t * 0.45)
		bird.scale = Vector3(1, 0.7 + 0.9 * sin(_beat(t, 6.0) + i * 1.1), 1)


const MOTE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float bright = 0.0;
void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.62, 0.22) * (smoothstep(1.0, 0.0, r) * 0.5 + smoothstep(0.35, 0.0, r)) * bright;
}
"""

## Dust in the last of the light, each grain of it gold.
func _make_motes(count: int) -> void:
	var quad := QuadMesh.new()
	var shader := Shader.new()
	shader.code = MOTE
	things.motes = []
	for i in count:
		var mote := MeshInstance3D.new()
		mote.mesh = quad
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mote.material_override = mat
		stage.add_child(mote)
		things.motes.append(mote)


func _motes(t: float) -> void:
	for i in things.motes.size():
		var mote: MeshInstance3D = things.motes[i]
		var a := fposmod(i * 0.618, 1.0)
		var b := fposmod(i * 0.382 + 0.1, 1.0)
		var up := fposmod(i * 0.754 + _moment(t) * (0.03 + 0.03 * b), 1.0)
		mote.position = Vector3(lerpf(-4.5, 1.4, a), 0.1 + 2.7 * up, lerpf(-3.2, 3.2, b) + 0.20 * sin(_beat(t, 0.7) + i))
		mote.scale = Vector3.ONE * (0.022 + 0.020 * fposmod(i * 0.27, 1.0))
		(mote.material_override as ShaderMaterial).set_shader_parameter("bright", (0.5 + 0.5 * sin(_beat(t, 2.2) + i * 2.4)) * sin(PI * up))


## The world's own time: at full speed off the ground, then hardly moving at all.
static func _hang(t: float) -> float:
	return E.line(t, [[0.0, 0.0], [0.14, 0.14], [3.1, 0.44], [9.0, 0.66]])


func shot_leap(t: float) -> void:
	var w := _hang(_moment(t))
	var u: float = E.span(w, 0.0, 0.50, "out")
	var sway := sin(_beat(t, 1.7))
	for one in [["jagoan", 1.04, 1.0], ["ketua", -0.94, -1.0]]:
		var kid: Actor = actors[one[0]]
		kid.position = Vector3(lerpf(-0.42, 0.02, u), lerpf(0.06, 0.37, u) + 0.006 * sway, lerpf(one[1] * 1.4, one[1], u))
		kid.rotation.z = 0.05 * one[2] * u
		var pose := _boy_up(u) if one[0] == "jagoan" else _chief_up(u)
		pose.spine += Vector3(0.012 * sway, 0, 0)
		_act(one[0], pose, "garang")
	_watch(["jagoan"], things.chief.global_position)
	_watch(["ketua"], actors.jagoan.head_at)
	var i := 0
	for who in HOST:
		var one: Array = HOST[who]
		var kid: Actor = actors[who]
		var a := deg_to_rad(one[1])
		var way := Vector3(cos(a), 0, -sin(a))
		kid.position = one[0] + way * (w - 0.50) * 2.2 + Vector3(0, one[2] * (0.75 + 0.25 * u) + 0.008 * sin(_beat(t, 1.5) + i), 0)
		kid.play("idle", 0.2)
		var pose := _springing(who)
		pose.spine += Vector3(0.015 * sin(_beat(t, 1.6) + i * 1.3), 0, 0)
		pose.foot_r += Vector3(0, 0.012 * sin(_beat(t, 1.3) + i), 0)
		kid.puppet.pose = pose
		kid.puppet.weight = 1.0
		kid.face({"cepol": "garang", "klimis": "semangat", "lurus": "juara", "jilbab": "semangat", "kepang": "garang", "cepak": "melet", "bob": "semangat", "jambul": "garang"}[who])
		for n in 3:
			_kick_up(i * 3 + n, one[0] - way * (0.30 + 0.45 * n), 0.10 + 0.13 * n + w * 0.5, 0.30)
		i += 1
	for n in 10:
		var c := n * 0.63
		_kick_up(30 + n, Vector3(-0.55 + 0.26 * cos(c), 0, 1.70 + 0.26 * sin(c)), 0.05 + w * 0.7, 0.34)
		_kick_up(40 + n, Vector3(-0.55 + 0.26 * cos(c), 0, -1.72 + 0.26 * sin(c)), 0.05 + w * 0.7, 0.34)
	_clods("clods_l", Vector3(-0.50, 0, 1.60), w + 0.05, Vector3(0.9, 0.6, -0.9))
	_clods("clods_r", Vector3(-0.50, 0, -1.62), w + 0.05, Vector3(0.9, 0.6, 0.9))
	# Leaves caught in the wind, behind the children: before a face they would look like dirt.
	for n in things.leaves.size():
		var leaf: Node3D = things.leaves[n]
		var v := fposmod(n * 0.618 + _beat(t, 0.10 * TAU) / TAU, 1.0)
		var b: float = n * 2.4
		leaf.position = Vector3(lerpf(-5.2, -1.0, v), 0.7 + 2.4 * fposmod(n * 0.382, 1.0) + 0.12 * sin(_beat(t, 1.1) + b), lerpf(-2.8, 2.8, fposmod(n * 0.754, 1.0)) + 0.15 * sin(_beat(t, 0.9) + b))
		leaf.rotation = Vector3(b + _beat(t, 0.9), b * 2.0 + _beat(t, 0.6), _beat(t, 0.7))
		leaf.scale = Vector3.ONE * 1.8

	_sway(t)
	_motes(t)

	# In close under them; then a little back, to make room for the board.
	var room: float = E.span(t, DROP - 0.55, DROP + LANDS, "smooth")
	var drift := _moment(t) / 7.2
	_shoot(Vector3(2.20, 0.20, 0.32).lerp(Vector3(2.32, 0.20, -0.06), E.span(t, 0.0, 2.9)).lerp(Vector3(2.85, 0.34, 0.0), room) + _hand_held(t, 0.004) * (0.0 if looping else 1.0), Vector3(0, 0.98, 0).lerp(Vector3(0, 1.24, 0), room), lerpf(47.0, 49.0, room) - 1.2 * drift, lerpf(2.25, 3.0, room), 2.2, lerpf(lerpf(-5.0, 3.0, E.span(t, 0.0, 2.6)), 0.0, room), 0.05)
	var s := t - DROP
	_quake(s - LANDS, 0.022, 6.0)

	# The board drops, bounces on its ropes and swings to rest.
	var board: Control = things.board
	var size := view.size.x / 1920.0 * 1.05
	var down := pow(clampf(s / LANDS, 0.0, 1.0), 2.0) if s < LANDS else 1.0 + 0.08 * exp(-(s - LANDS) * 5.0) * sin((s - LANDS) * 17.0)
	board.visible = s > 0.0
	board.scale = Vector2.ONE * size
	board.pivot_offset = Vector2(287, -300)
	board.rotation = 0.018 * exp(-maxf(s - LANDS, 0.0) * 1.6) * sin(maxf(s - LANDS, 0.0) * 7.0)
	board.position = Vector2(view.size.x * 0.5 - 287.0, lerpf(-340.0 * size, -6.0 * size, down) + 300.0 * (1.0 - size))


func fx_39(t: float, _w: float) -> void:
	var s := t - DROP - LANDS
	fx.rays(Vector3(-0.96, 0.24, 0.0), _moment(t), 0.30, 20.0, 12.0)
	fx.wash(Color("fff4dc"), 0.9 * (1.0 - t / 0.10) if t < 0.10 else 0.75 * (1.0 - s / 0.22) if s > 0.0 and s < 0.22 else 0.0)
	fx.lines(lerpf(0.55, 0.22, E.span(t, 0.1, 1.4)) + (0.6 * exp(-s * 4.0) if s > 0.0 else 0.0), Vector2(0.5, 0.62), 0.58, Color("fff0d0"))
	fx.dive(0.10 * (1.0 - E.span(t, 0.0, 0.30)), Vector2(0.5, 0.6))
	fx.glint("sole", things.chief.global_position, t - 1.25, 0.30, 0.55)
	for who in HOST.keys() + ["jagoan", "ketua"]:
		var kid: Actor = actors[who]
		var lead: bool = not HOST.has(who)
		var red := CASTING.find(who) < 5
		fx.wake(who, kid.position + Vector3(-0.15, 0.72, 0.12 if red else -0.12), Vector3(0.35, 0.16 if kid.position.y > 0.05 else 0.0, -0.9 if red else 0.9).normalized(), "red" if red else "blue", 0.6 if lead else 0.4, 1.1)
	fx.wind("gust", Vector3(0, 1.0, 0), Vector3(1, 0.05, 0.05), _beat(t, 0.4 * TAU) / (0.4 * TAU), 0.12, 12, 1.7, 1.2)



# ------------------------------------------------------------------ the title, going round

const END := 7.2  # where the leap stops in the film
const ROUND := 8.0

var looping := false
var _gone := 0.0  # since the film ended


## The scene's time. In the loop it swings gently round the film's last moment, setting off
## as fast as the film was going.
func _moment(t: float) -> float:
	return END + sin(TAU * _gone / ROUND) * ROUND / TAU if looping else t


## The angle of something that sways `rate` radians a second. In the loop it goes on from
## where the film left it, a whole number of times in a round.
func _beat(t: float, rate: float) -> float:
	return END * rate + TAU * _gone / ROUND * maxf(roundf(rate * ROUND / TAU), 1.0) if looping else t * rate


func set_title() -> void:
	looping = true
	set_leap()


func shot_title(w: float) -> void:
	_gone = w - 2.0
	shot_leap(END)
	RenderingServer.global_shader_parameter_set("breeze", Vector2(_beat(END, 1.7), _beat(END, 1.36)))
	for who in actors:  # nobody is caught in the middle of a blink
		var face: Actor.Face = actors[who].features
		var every := 2.3 + face.own
		face.clock = _gone / ROUND * every * roundf(ROUND / every) + every * 3.0
	things.board.rotation = 0.006 * sin(TAU * _gone / ROUND)


func fx_43(t: float, w: float) -> void:
	fx_39(END, w)
	fx.glint("sole", things.chief.global_position, t - 2.4, 0.30, 0.55)
	fx.glint("other", things.other.global_position, t - 6.0, 0.18, 0.50)

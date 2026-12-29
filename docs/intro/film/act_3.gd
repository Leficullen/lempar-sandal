extends "crew.gd"
## Shots 10 to 14: the chase, and three of them go out.

const FISTS := {"hand_l": Vector3(0.13, 0.82, 0.27), "hand_r": Vector3(-0.13, 0.79, 0.29), "elbow_l": Vector3(0.8, -0.9, 0), "elbow_r": Vector3(-0.8, -0.9, 0),
	"fingers_l": Vector3(-0.25, 0.9, 0.2), "fingers_r": Vector3(0.25, 0.9, 0.2), "palm_l": Vector3(-0.6, 0, -0.8), "palm_r": Vector3(0.6, 0, -0.8), "curl_l": 0.95, "curl_r": 0.95}


# ------------------------------------------------------------------ shot 10: a pass and a throw

const SPRINT := [[-0.4, Vector3(-3.4, 0, 1.0)], [0.6, Vector3(-0.4, 0, 1.05)], [1.2, Vector3(1.75, 0, 0.95)], [1.7, Vector3(3.6, 0, 1.0)], [2.5, Vector3(6.6, 0, 1.15)]]
const AFTER := [[-0.4, Vector3(-5.2, 0, 0.45)], [0.6, Vector3(-2.3, 0, 0.45)], [1.7, Vector3(1.4, 0, 0.40)], [2.5, Vector3(4.2, 0, 0.50)]]

func set_10() -> void:
	_cast("jagoan", SPRINT[0][1], 0)
	_cast("cepak", AFTER[0][1], 0)
	_cast("ketua", Vector3(-1.7, 0, -1.25), -4)
	_cast("jambul", Vector3(2.7, 0, -1.55), 178)
	_cast("bob", Vector3(5.2, 0, -2.4), 200)
	_blue_sandal("passed")
	things.first = _grip("ketua", "passed")
	things.second = _grip("jambul", "passed")
	_make_puffs(20)
	_sun_from(Vector3(-0.88, 0.26, -0.40))
	_bounce(0.5, Vector3(-0.3, -0.3, -1.0))


func shot_10(t: float) -> void:
	# He ducks as it goes past behind him.
	var low: float = E.span(t, 1.38, 1.54) * (1.0 - E.span(t, 1.85, 2.15))
	_run("jagoan", t, SPRINT, "semangat", {"spine": Vector3(0.40, 0, 0) * low, "head": Vector3(-0.20, 0.55, 0) * low})
	actors.jagoan.face(E.steps(t, [[-9, "semangat"], [1.50, "kaget"], [1.95, "senang"]]))
	_heels("jagoan", t, SPRINT, 0, 0.17)
	_run("cepak", t, AFTER, "kesal")
	_heels("cepak", t, AFTER, 4, 0.15)

	var chief: Actor = actors.ketua
	chief.clips(t, [[-9.0, "ready", 0.0, 1.0, 0.0], [0.10, "pass", 0.0, 1.0, 0.08], [0.60, "idle", 0.2, 1.0, 0.3]])
	chief.face("semangat")
	var catcher: Actor = actors.jambul
	var turned: float = E.span(t, 0.92, 1.14)
	catcher.rotation.y = lerp_angle(deg_to_rad(178), deg_to_rad(-72), turned)
	catcher.clips(t, [[-9.0, "ready", 0.3, 1.0, 0.0], [0.48, "catch", 0.0, 1.0, 0.12], [0.86, "charge", 0.0, 2.6, 0.14], [1.22, "throw", 0.0, 1.0, 0.05], [1.90, "idle", 0.0, 1.0, 0.25]])
	catcher.face(E.steps(t, [[-9, "fokus"], [0.62, "semangat"]]))
	actors.bob.play("ready", t)
	actors.bob.face("fokus")
	if t < 0.62:
		things.second.on = false
		things.second.from = null
		var hand: Vector3 = catcher.hand_at.get("r", Vector3(2.5, 1.0, -1.4))
		_fly("passed", things.first, t, 0.19, 0.62, hand + Vector3(0, 0.05, 0), 0.32, 14.0, 0.26)
	elif t < 1.31:
		things.first.on = false
		_left.erase("passed")
		_caught("passed", things.second, t, 0.62)
	else:
		things.first.on = false
		_fly("passed", things.second, t, 1.31, 1.66, Vector3(2.95, 0.98, 1.05), 0.03, 22.0, 0.34 * (1.0 - E.span(t, 1.62, 1.72)))
	var look: Vector3 = E.path(t - 0.10, SPRINT)
	var eye := Vector3(lerpf(-0.6, 2.9, E.span(t, 0.0, 2.3)), 0.48, 3.7) + _hand_held(t, 0.010)
	var at := Vector3(look.x + E.keys(t, [[0.0, 1.0], [0.9, 0.75], [1.6, -0.15], [2.4, 0.1]]), 0.72, 0.1)
	_shoot(eye, at, 40, eye.distance_to(Vector3(look.x, 0.7, 0.9)), 1.2, lerpf(-3.0, 3.0, E.span(t, 0.2, 2.2)), 0.05)


# ------------------------------------------------------------------ Lurus: passed round her

func set_ring() -> void:
	_cast("lurus", Vector3(0, 0, 0), 150)
	_cast("kepang", Vector3(-1.45, 0, -0.30), -10)
	_cast("cepak", Vector3(0.10, 0, -1.55), -95)
	_cast("jambul", Vector3(1.50, 0, -0.15), 185)
	_blue_sandal("passed")
	things.g1 = _grip("kepang", "passed")
	things.g2 = _grip("cepak", "passed")
	things.g3 = _grip("jambul", "passed")
	_make_puffs(8)
	_sun_from(Vector3(-0.72, 0.30, -0.62))
	_bounce(0.7, Vector3(-0.2, -0.1, -1.0))


func shot_ring(t: float) -> void:
	actors.kepang.clips(t, [[-9.0, "ready", 0.0, 1.0, 0.0], [0.0, "pass", 0.0, 1.0, 0.05], [0.42, "ready", 0.0, 1.0, 0.2]])
	actors.cepak.clips(t, [[-9.0, "ready", 0.3, 1.0, 0.0], [0.16, "catch", 0.0, 1.0, 0.08], [0.33, "pass", 0.0, 1.0, 0.05], [0.72, "ready", 0.0, 1.0, 0.2]])
	actors.jambul.clips(t, [[-9.0, "ready", 0.6, 1.0, 0.0], [0.50, "catch", 0.0, 1.0, 0.08]])
	actors.kepang.face("melet" if t > 0.2 else "yakin")
	actors.cepak.face("semangat")
	actors.jambul.face("yakin" if t < 0.6 else "garang")
	var hand := func(who: String) -> Vector3: return (actors[who].hand_at.get("r", actors[who].position + Vector3(0, 0.9, 0)) as Vector3) + Vector3(0, 0.05, 0)
	if t < 0.31:
		for g in [things.g2, things.g3]:
			g.on = false
			g.from = null
		_fly("passed", things.g1, t, 0.09, 0.31, hand.call("cepak"), 0.30, 20.0, 0.45)
	elif t < 0.42:
		things.g1.on = false
		_left.erase("passed")
		_caught("passed", things.g2, t, 0.31)
	elif t < 0.64:
		_fly("passed", things.g2, t, 0.42, 0.64, hand.call("jambul"), 0.30, 20.0, 0.45)
	else:
		things.g2.on = false
		_left.erase("passed")
		_caught("passed", things.g3, t, 0.64)
	# She turns after it, always too late.
	var girl: Actor = actors.lurus
	girl.rotation.y = deg_to_rad(E.keys(t, [[0.0, 178.0], [0.12, 178.0], [0.36, 92.0], [0.48, 92.0], [0.74, -8.0]]))
	var hop := 0.5 + 0.5 * sin(t * 24.0)
	_act("lurus", _with(STAND, {"pelvis": Vector3(0, 0.53 + 0.03 * hop, -0.05), "spine": Vector3(0.18, 0, 0), "head": Vector3(-0.12, -0.35, 0), "foot_l": Vector3(0.17, 0.05 + 0.05 * hop, 0.06), "foot_r": Vector3(-0.17, 0.10 - 0.05 * hop, -0.06),
		"hand_l": Vector3(0.36, 0.86, 0.22), "hand_r": Vector3(-0.36, 0.90, 0.20), "elbow_l": Vector3(0.9, -0.5, -0.2), "elbow_r": Vector3(-0.9, -0.5, -0.2), "fingers_l": Vector3(0.3, 0.6, 0.7), "fingers_r": Vector3(-0.3, 0.6, 0.7), "palm_l": Vector3(0, -0.6, 0.7), "palm_r": Vector3(0, -0.6, 0.7), "shape_l": Hand.STOP, "shape_r": Hand.STOP}), "panik")
	_watch(["lurus", "kepang", "cepak", "jambul"], things.passed.global_position)
	var angle := lerpf(-0.62, 0.42, t / 0.85)
	_shoot(Vector3(sin(angle) * 2.9, 0.42, cos(angle) * 2.9) + _hand_held(t * 3.0, 0.006), Vector3(0.0, 0.78, -0.30), 42, 2.9, 1.6, lerpf(-5.0, 5.0, t / 0.85), 0.05)


# ------------------------------------------------------------------ Lurus: out of the air

const STRUCK := 0.42

func set_lurus() -> void:
	_cast("lurus", Vector3(0, 0, 0.1), -20)
	_cast("jambul", Vector3(2.7, 0, -1.1), 158)
	_cast("kepang", Vector3(-2.3, 0, -1.3), -15)
	_blue_sandal("thrown")
	things.throw = _grip("jambul", "thrown")
	_make_puffs(30)
	_make_clods("clods", 12, 0.7)
	_sun_from(Vector3(-0.72, 0.30, -0.62))
	_bounce(0.7, Vector3(-0.2, -0.1, -1.0))


func shot_lurus(t: float) -> void:
	var s := t - STRUCK
	var girl: Actor = actors.lurus
	var land := 1.10
	# Up as high as she can go; then sent spinning, right round, and down on her back.
	var up: float = E.keys(t, [[0.0, 0.0], [0.12, 0.0], [0.30, 0.42, "out"], [STRUCK, 0.50]])
	if s > 0.0:
		var v := s / (land - STRUCK)
		up = maxf(0.0, 0.50 + 1.55 * s - 0.5 * 6.74 * s * s) if v < 1.0 else 0.0
	girl.position = Vector3(0, up, 0.1) + Vector3(-1.45, 0, 0.25) * (E.span(s, 0.0, land - STRUCK, "line") + 0.16 * E.span(t, land, land + 0.30, "out"))
	girl.rotation.y = deg_to_rad(-20.0) + (TAU * 1.5 + 0.5) * E.span(s, 0.01, land - STRUCK - 0.05, "out")
	var crouch := _with(STAND, {"pelvis": Vector3(0, 0.43, -0.08), "tilt": Vector3(0.30, 0, 0), "spine": Vector3(0.22, 0, 0), "head": Vector3(-0.40, 0, 0), "hand_l": Vector3(0.32, 0.60, -0.22), "hand_r": Vector3(-0.32, 0.60, -0.22), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO})
	var leap := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.66, 0), "tilt": Vector3(-0.10, 0, 0.10), "spine": Vector3(-0.18, 0, 0), "head": Vector3(0.05, 0.1, 0), "foot_l": Vector3(0.16, 0.34, -0.26), "foot_r": Vector3(-0.14, 0.30, 0.20), "toe_l": Vector3(1.2, 0, 0), "toe_r": Vector3(0.7, 0, 0),
		"hand_l": Vector3(0.40, 1.24, 0.10), "hand_r": Vector3(-0.42, 1.18, 0.02), "elbow_l": Vector3(1, -0.4, 0), "elbow_r": Vector3(-1, -0.4, 0), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "shape_l": Hand.STOP, "shape_r": Hand.STOP})
	var bent := _with(leap, {"pelvis": Vector3(0, 0.66, -0.10), "tilt": Vector3(0.35, 0, 0.30), "spine": Vector3(0.45, 0.2, 0.15), "head": Vector3(0.10, 0, 0.20), "foot_l": Vector3(0.16, 0.46, 0.30), "foot_r": Vector3(-0.16, 0.36, 0.34), "hand_l": Vector3(0.38, 0.98, 0.42), "hand_r": Vector3(-0.40, 0.94, 0.38), "shape_l": Hand.LOOSE, "shape_r": Hand.LOOSE})
	var spun := _with(leap, {"tilt": Vector3(-0.35, 0, 0.35), "spine": Vector3(-0.20, 0.25, 0.1), "head": Vector3(-0.15, 0, 0.2), "foot_l": Vector3(0.26, 0.42, 0.10), "foot_r": Vector3(-0.20, 0.30, -0.22), "hand_l": Vector3(0.48, 1.02, 0.02), "hand_r": Vector3(-0.48, 1.06, -0.04), "shape_l": Hand.LOOSE, "shape_r": Hand.LOOSE})
	var sat := _with(FALLEN, {"tilt": Vector3(-0.42, 0, 0), "head": Vector3(0.15, 0, 0)})
	var sway := _with(FALLEN, {"head": Vector3(0.24 + 0.08 * cos(t * 7.0), 0.2, 0.22 * sin(t * 7.0)), "spine": Vector3(0.10, 0, 0.10 * sin(t * 7.0))})
	_act("lurus", E.limber(t, [[0.10, crouch], [0.27, leap, "out"], [STRUCK, leap], [STRUCK + 0.04, bent, "out"], [STRUCK + 0.14, bent], [STRUCK + 0.32, spun], [land - 0.06, spun], [land + 0.07, sat, "out"], [land + 0.34, sway]]),
		E.steps(t, [[-9, "kaget"], [0.20, "ngeri"], [STRUCK, "aduh"], [land + 0.12, "pusing"]]))
	girl.stars(t > land + 0.10, t)
	var spot := Vector3(0.13, 1.32, 0.16)
	_hurl("jambul", t, 0.20)
	if s < 0.0:
		_fly("thrown", things.throw, t, 0.20, STRUCK, spot, 0.05, 24.0, 0.45)
	else:
		things.throw.on = false
		things.thrown.transform = _thrown(Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.4), spot), Vector3(0.8, 2.6, 1.0), Vector3(0.3, 0.2, 1.0), 15.0, SIZE, s)
	actors.kepang.clips(t, [[-9.0, "ready", 0.0, 1.0, 0.0], [0.60, "cheer", 0.0, 1.0, 0.1]])
	actors.kepang.face("semangat" if t < 0.6 else "senang")
	_kick_up(0, Vector3(0, 0, 0.1), t - 0.16, 0.20)
	for i in 10:
		_kick_up(1 + i, Vector3(-1.45 + 0.30 * cos(i * 0.7), 0, 0.36 + 0.26 * sin(i * 0.7)), t - land, 0.28)
		_kick_up(11 + i, Vector3(-1.50 - 0.028 * i, 0, 0.36 + 0.05 * (i % 3 - 1)), t - land - i * 0.02, 0.18)
	_clods("clods", Vector3(-1.45, 0, 0.35), t - land, Vector3(-0.8, 0, 0.3))


func cam_20(t: float, w: float) -> void:
	var u: float = E.span(w, 0.05, STRUCK)
	var on: float = E.span(w, STRUCK + 0.10, 0.95)
	var eye := Vector3(-0.35, 0.16, 2.75).lerp(Vector3(-0.10, 0.26, 2.45), u).lerp(Vector3(-1.30, 0.24, 2.30), on)
	var to := Vector3(0.25, 0.68, 0).lerp(Vector3(0.16, 1.22, 0), u).lerp(Vector3(-0.70, 1.30, 0.1), E.span(w, STRUCK, 0.74)).lerp(Vector3(-1.62, 0.44, 0.3), E.span(w, 0.80, 1.12))
	_shoot(eye + _hand_held(t * 2.5, 0.004), to, 44, 2.45, 1.0, lerpf(lerpf(-4.0, 7.0, u), -1.0, on), 0.05)
	_quake(w - 1.10, 0.022, 8.0)


func fx_19(t: float, _w: float) -> void:
	fx.rush(0.30, 0.0, 0.52)
	fx.whip(Vector2(0.004, 0))


func fx_20(t: float, w: float) -> void:
	var spot := Vector3(0.13, 1.32, 0.16)
	if w < STRUCK + 0.2:
		_watch(["lurus"], things.thrown.global_position)
	fx.lines(0.5 * E.span(w, 0.14, 0.24) * (1.0 - E.span(w, STRUCK, STRUCK + 0.2)), fx.on_screen(spot), 0.44)
	_punch(t - _at(STRUCK), spot, Vector3(1, 0.1, 0.2))
	fx.ring("down", Vector3(-1.45, 0.03, 0.35), w - 1.10, 1.3, Vector3.UP, Color("ffe0b0"), 0.4)
	fx.wind("turning", Vector3(-0.8, 0.9, 0.2), Vector3(-1, -0.2, 0), t, 0.6 * E.span(w, 0.55, 0.7) * (1.0 - E.span(w, 0.95, 1.15)), 10, 0.55, 7.0)


## Everything that a hit on a child brings, `age` seconds after.
func _punch(age: float, spot: Vector3, way: Vector3, size := 1.0) -> void:
	fx.hit(age, "blue")
	fx.burst("punch", spot, age, 1.0 * size, "blue", 0.20)
	fx.ring("punch_ring", spot, age, 1.0 * size, way, Color("e6f4ff"), 0.30)
	fx.lines(0.9 * (1.0 - E.span(age, 0.12, 0.40)) if age > 0.0 else 0.0, fx.on_screen(spot), 0.38)
	fx.dive(0.12 * (1.0 - E.span(age, 0.06, 0.26)) if age > 0.05 else 0.0, fx.on_screen(spot))
	_quake(age, 0.030 * size, 7.0)


# ------------------------------------------------------------------ Jilbab: held by the hand

const HELD := 0.36
const LOOSE := 1.14
const DUCK := 1.58
const TUG := 2.04  # when it hits

func set_grab() -> void:
	_cast("jilbab", Vector3(-1.4, 0, -0.9), 0)
	_cast("bob", Vector3(-1.95, 0, -0.95), 0)
	_cast("kepang", Vector3(4.0, 0, -2.2), 160)
	_cast("cepak", Vector3(4.4, 0, -0.9), 176)
	_cast("lurus", Vector3(-2.6, 0, -2.3), -60)
	_three()
	things.red.visible = false
	things.blue.visible = false
	things.carried = _grip("jilbab", "green", "l")
	_blue_sandal("first")
	_blue_sandal("second")
	things.one = _grip("kepang", "first")
	things.two = _grip("cepak", "second")
	_make_puffs(40)
	_sun_from(Vector3(-0.72, 0.30, -0.62))
	_bounce(0.7, Vector3(-0.2, -0.1, -1.0))


func shot_grab(t: float) -> void:
	var girl: Actor = actors.jilbab
	var boy: Actor = actors.bob
	var s := t - TUG
	# Stopped short, drawn back a little, and then she has the better of it.
	girl.position = E.path(t, [[-1.0, Vector3(-5.4, 0, -0.9)], [0.0, Vector3(-1.4, 0, -0.9)], [HELD, Vector3(-0.10, 0, -0.9)], [0.50, Vector3(0.04, 0, -0.9)], [0.72, Vector3(-0.04, 0, -0.9)], [LOOSE - 0.04, Vector3(0.16, 0, -0.9)], [1.40, Vector3(0.80, 0, -0.74)], [DUCK, Vector3(1.04, 0, -0.66)], [1.84, Vector3(1.24, 0, -0.62)], [TUG, Vector3(1.40, 0, -0.60)], [4.0, Vector3(1.41, 0, -0.60)]])
	boy.position = E.path(t, [[-1.0, Vector3(-6.3, 0, -0.88)], [0.0, Vector3(-2.10, 0, -0.80)], [HELD, Vector3(-0.60, 0, -0.80)], [0.50, Vector3(-0.44, 0, -0.80)], [0.72, Vector3(-0.50, 0, -0.80)], [LOOSE - 0.04, Vector3(-0.30, 0, -0.80)], [LOOSE + 0.30, Vector3(-0.72, 0, -0.80)], [4.0, Vector3(-0.73, 0, -0.80)]])
	girl.rotation.y = TAU * E.span(t, LOOSE, 1.44) - 0.75 * E.span(t, 1.48, 1.82)
	boy.rotation.y = 0.0

	var steps := _far("jilbab", t, [[-1.0, Vector3(-5.4, 0, 0)], [0.0, Vector3(-1.4, 0, 0)], [2.0, Vector3(6.4, 0, 0)]])
	var held: float = E.span(t, HELD - 0.10, HELD + 0.08)
	var shake := sin(t * 31.0) * held
	var pull: float = E.span(t, 0.66, LOOSE)  # how far she has turned it round
	# Her right arm out behind her, at full stretch, and all her weight the other way.
	var stuck := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.535, 0.02 + 0.05 * pull), "tilt": Vector3(0.10 + 0.26 * pull, 0.18, 0), "spine": Vector3(0.10 + 0.08 * pull, 0.10 - 0.35, 0), "head": Vector3(-0.10 - 0.18 * pull, -0.80 + 0.55 * pull, 0.02 * shake),
		"foot_l": Vector3(0.13, 0.05, 0.30), "foot_r": Vector3(-0.14, 0.07, -0.26), "toe_l": Vector3(0, 0.1, 0), "toe_r": Vector3(0.55, -0.35, 0), "knee_l": Vector3(0.15, 0.2, 1), "knee_r": Vector3(-0.25, 0.1, 1),
		"hand_r": Vector3(-0.23, 0.86 + 0.012 * shake, -0.32), "elbow_r": Vector3(-1, -0.3, -0.2), "shape_r": Hand.REACH, "fingers_r": Vector3.ZERO, "palm_r": Vector3.ZERO,
		"hand_l": Vector3(0.40, 0.84 - 0.02 * shake, 0.28), "elbow_l": Vector3(1, -0.5, 0), "shape_l": Hand.GRIP, "fingers_l": Vector3(0, 0.55, 0.85), "palm_l": Vector3(-0.9, 0, 0)})
	var running := _stride("jilbab", steps)
	running.merge({"shape_l": Hand.GRIP}, true)
	var whirl := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.56, 0), "tilt": Vector3(0.05, 0, 0.10), "spine": Vector3(-0.05, 0.35, 0), "head": Vector3(0, 0.3, 0), "foot_l": Vector3(0.12, 0.06, 0.05), "foot_r": Vector3(-0.20, 0.24, -0.20), "toe_l": Vector3(0.5, 0, 0), "toe_r": Vector3(0.9, 0, 0),
		"hand_l": Vector3(0.52, 0.98, 0.10), "hand_r": Vector3(-0.52, 0.94, 0.05), "elbow_l": Vector3(0.4, -1, 0), "elbow_r": Vector3(-0.4, -1, 0), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "shape_l": Hand.GRIP, "shape_r": Hand.FLAT})
	var duck := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.27, -0.06), "tilt": Vector3(0.55, 0, 0), "spine": Vector3(0.42, 0, 0), "head": Vector3(-0.42, 0.25, 0), "foot_l": Vector3(0.18, 0.05, 0.22), "foot_r": Vector3(-0.20, 0.07, -0.36), "toe_r": Vector3(0.9, 0, 0), "knee_l": Vector3(0.5, 0.7, 1), "knee_r": Vector3(-0.5, 0.1, 1),
		"hand_r": Vector3(-0.30, 0.09, 0.30), "elbow_r": Vector3(-1, 0.3, -0.2), "fingers_r": Vector3(-0.3, -0.2, 0.9), "palm_r": Vector3(0, -1, 0), "shape_r": Hand.LOOSE, "hand_l": Vector3(0.40, 0.44, -0.22), "elbow_l": Vector3(1, 0.4, -0.4), "fingers_l": Vector3.ZERO, "palm_l": Vector3.ZERO, "shape_l": Hand.GRIP})
	var rise := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.54, 0.02), "tilt": Vector3(0.18, 0, 0), "spine": Vector3(0.12, 0.2, 0), "head": Vector3(-0.12, 0.10, 0), "foot_l": Vector3(0.14, 0.05, -0.18), "foot_r": Vector3(-0.14, 0.14, 0.24), "hand_l": Vector3(0.32, 0.92, 0.22), "hand_r": Vector3(-0.32, 0.72, 0.02), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "shape_l": Hand.GRIP})
	var struck := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.62, -0.14), "tilt": Vector3(-0.55, 0, 0), "spine": Vector3(-0.30, 0.2, 0), "head": Vector3(-0.30, 0, 0), "foot_l": Vector3(0.18, 0.34, 0.36), "foot_r": Vector3(-0.16, 0.18, 0.30), "toe_l": Vector3(-0.3, 0.2, 0), "toe_r": Vector3(-0.3, -0.2, 0),
		"hand_l": Vector3(0.42, 1.10, 0.22), "hand_r": Vector3(-0.42, 1.04, 0.20), "elbow_l": Vector3(1, -0.4, 0), "elbow_r": Vector3(-1, -0.4, 0), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "shape_l": Hand.REACH, "shape_r": Hand.LOOSE})
	var dizzy := _with(FALLEN, {"spine": Vector3(0.12, 0, 0.10 * sin(t * 7.0)), "head": Vector3(0.20 + 0.08 * cos(t * 7.0), -0.1, 0.20 * sin(t * 7.0))})
	if t < LOOSE:
		_act("jilbab", E.mix(running, E.shaped(stuck), held), E.steps(t, [[-9, "semangat"], [HELD, "kaget"], [0.62, "gigit"], [0.98, "garang"]]))
	else:
		_act("jilbab", E.limber(t, [[LOOSE, E.shaped(stuck)], [LOOSE + 0.10, whirl, "out"], [1.38, whirl], [1.50, duck, "out"], [1.68, duck], [1.86, rise], [TUG, rise], [TUG + 0.05, struck, "out"], [TUG + 0.20, struck], [TUG + 0.42, FALLEN, "in"], [TUG + 0.62, dizzy]]),
			E.steps(t, [[-9, "semangat"], [1.42, "kaget"], [1.72, "lega"], [TUG - 0.06, "kaget"], [TUG, "aduh"], [TUG + 0.46, "pusing"]]))
	girl.position += Vector3(-0.46, 0, 0.06) * E.span(s, 0.0, 0.42, "out") + Vector3(0, 0.20 * sin(PI * clampf(s / 0.40, 0.0, 1.0)), 0)
	girl.stars(s > 0.46, t)
	things.carried.on = s < 0.0
	if s >= 0.0:  # and what she carried goes flying
		if not _left.has("green"):
			_left["green"] = things.green.global_transform
		things.green.transform = _thrown(_left["green"], Vector3(0.9, 2.5, 1.5), Vector3(0.4, 0.2, 1.0), 13.0, SIZE, s)

	# Bob: both hands round her wrist, heels in the ground, and leaning on it.
	var wrist: Vector3 = girl.hand_at.get("r", girl.position + Vector3(-0.32, 0.84, 0.2))
	var at := boy.here(wrist)
	var chase := _stride("bob", steps * 1.02)
	chase.merge({"hand_l": Vector3(0.12, 0.88, 0.46), "hand_r": Vector3(-0.12, 0.86, 0.48), "elbow_l": Vector3(1, -0.4, 0), "elbow_r": Vector3(-1, -0.4, 0), "shape_l": Hand.REACH, "shape_r": Hand.REACH}, true)
	var back := 1.0 - 0.75 * pull
	var haul := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.45 + 0.05 * pull, -0.20 * back), "tilt": Vector3(-0.26 * back - 0.02 * shake, 0, 0), "spine": Vector3(0.10, 0, 0), "head": Vector3(0.14, 0, 0.05 * shake), "foot_l": Vector3(0.15, 0.06, 0.26), "foot_r": Vector3(-0.15, 0.06, 0.14), "toe_l": Vector3(-0.35 * back, 0.25, 0), "toe_r": Vector3(-0.35 * back, -0.25, 0),
		"hand_l": at + Vector3(0.050, 0.005, -0.085), "hand_r": at + Vector3(-0.045, -0.020, -0.060), "elbow_l": Vector3(1, -0.7, 0), "elbow_r": Vector3(-1, -0.7, 0), "fingers_l": Vector3(-0.45, 0.15, 0.88), "fingers_r": Vector3(0.45, 0.0, 0.88), "palm_l": Vector3(-0.88, 0, -0.45), "palm_r": Vector3(0.88, 0, -0.45), "shape_l": Hand.GRIP, "shape_r": Hand.GRIP, "touch": true})
	var lost := _with(haul, {"pelvis": Vector3(0, 0.45, -0.20), "tilt": Vector3(-0.60, 0, 0), "hand_l": Vector3(0.34, 0.92, 0.22), "hand_r": Vector3(-0.34, 0.90, 0.22), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "shape_l": Hand.STOP, "shape_r": Hand.STOP})
	var flop := _with(FALLEN, {"tilt": Vector3(-0.42, 0, 0), "head": Vector3(0.25, 0.10, 0)})
	if t < LOOSE:
		_left["haul"] = haul
	_act("bob", E.mix(chase, E.shaped(haul), E.span(t, HELD - 0.10, HELD + 0.06)) if t < LOOSE else E.limber(t, [[LOOSE, _left.get("haul", haul)], [LOOSE + 0.08, lost, "out"], [LOOSE + 0.32, flop, "in"], [4.0, flop]]), E.steps(t, [[-9, "semangat"], [HELD, "gigit"], [0.86, "panik"], [LOOSE + 0.02, "kaget"], [LOOSE + 0.32, "aduh"], [LOOSE + 0.9, "kesal"]]))

	# One goes over her. The next does not.
	_hurl("kepang", t, 1.26)
	_hurl("cepak", t, 1.78)
	var over := Vector3(1.00, 0.98, -0.60)
	if t < DUCK + 0.34:
		_fly("first", things.one, t, 1.26, DUCK, over, 0.10, 20.0, 0.45)
	things.first.visible = t < DUCK + 0.34
	var spot: Vector3 = _left.get("spot", over)
	if s < 0.0:
		spot = girl.position + Vector3(0.20, 0.96, 0.05)
		_left["spot"] = spot
		_fly("second", things.two, t, 1.78, TUG, spot, 0.06, 22.0, 0.45)
	else:
		things.two.on = false
		things.second.transform = _thrown(Transform3D(Basis(Vector3.UP, 0.5), spot), Vector3(1.4, 1.9, -0.9), Vector3(0.3, 0.1, -1.0), 13.0, SIZE, s)
	_act("lurus", _with(FALLEN, {"head": Vector3(0.24 + 0.08 * cos(t * 7.0), 0.2, 0.2 * sin(t * 7.0))}), "pusing")
	actors.lurus.stars(true, t)

	for i in 6:  # earth from her feet and his heels
		_kick_up(i, Vector3(0.14 + 0.05 * i, 0, -0.9 + 0.10 * (i % 3 - 1)), t - HELD - i * 0.03, 0.22)
		_kick_up(6 + i, Vector3(-0.30 + 0.03 * i, 0, -0.80 + 0.12 * (i % 3 - 1)), t - HELD - 0.04 - i * 0.10, 0.20)
	for i in 8:
		_kick_up(12 + i, Vector3(-1.00 + 0.32 * cos(i * 0.8), 0, -0.9 + 0.26 * sin(i * 0.8)), t - LOOSE - 0.30, 0.24)
		_kick_up(20 + i, Vector3(0.80 + 0.34 * cos(i * 0.8), 0, -0.5 + 0.28 * sin(i * 0.8)), s - 0.38, 0.28)
		_kick_up(28 + i, Vector3(0.80 + 0.30 * cos(i * 0.8), 0, -0.68 + 0.30 * sin(i * 0.8)), t - 1.46, 0.16)


func cam_22(t: float, w: float) -> void:
	var line: float = E.keys(w, [[0.0, -1.30], [HELD, -0.34], [0.55, -0.30], [LOOSE, -0.18], [1.5, 0.12]])
	var near: float = E.span(w, 0.15, 0.80)
	_shoot(Vector3(line + lerpf(0.55, 0.10, near), 0.52, lerpf(1.75, 1.20, near) + 0.25 * E.span(w, LOOSE, 1.5)) + _hand_held(t * 3.0, 0.006), Vector3(line - 0.05, 0.76, -0.9), 42, 2.2, 1.1, lerpf(-5.0, 3.0, t / 1.4), 0.05)
	_quake(w - HELD, 0.014, 8.0)


func cam_24(t: float, w: float) -> void:
	var line: float = E.keys(w, [[1.30, 0.62], [DUCK, 1.05], [TUG, 1.36], [TUG + 0.4, 0.98]])
	_shoot(Vector3(lerpf(0.35, 0.62, E.span(w, 1.3, TUG)), 0.27, 1.55) + _hand_held(t * 2.0, 0.005), Vector3(line, E.keys(w, [[1.30, 0.80], [DUCK, 0.62], [1.86, 0.80], [TUG, 0.88], [TUG + 0.14, 1.00], [TUG + 0.46, 0.52]]), -0.62), 42, 2.15, 1.0, lerpf(-4.0, 4.0, t / 2.0), 0.05)


func fx_22(t: float, w: float) -> void:
	fx.rush(0.55 * (1.0 - E.span(w, HELD, HELD + 0.12)), 0.0, 0.42)
	fx.lines(0.40 * E.span(w, HELD, HELD + 0.06) * (1.0 - E.span(w, 0.60, 0.90)), Vector2(0.48, 0.5), 0.52)
	_watch(["bob"], actors.jilbab.head_at)
	if w > HELD and w < 0.90:
		_watch(["jilbab"], actors.bob.head_at)
	fx.ring("whirl", actors.jilbab.position + Vector3(0, 0.05, 0), w - LOOSE - 0.04, 1.0, Vector3.UP, Color("ffe0b0"), 0.4)
	var _unused := t


func fx_24(t: float, w: float) -> void:
	fx.sweep("jilbabr", "gold", 1.0 - E.span(w, 1.34, 1.44), 0.10, 7)
	fx.wind("over", Vector3(1.0, 0.95, -0.6), Vector3(-1, 0, 0), t, 0.6 * E.span(w, DUCK - 0.14, DUCK - 0.06) * (1.0 - E.span(w, 1.76, 1.90)), 9, 0.30, 7.0)
	_punch(t - _at(TUG), _left.get("spot", Vector3.ZERO), Vector3(1, 0.1, 0.1), 1.1)
	fx.ring("sat", Vector3(0.95, 0.03, -0.54), w - TUG - 0.40, 1.1, Vector3.UP, Color("ffe0b0"), 0.35)
	if w < DUCK:
		_watch(["jilbab"], things.first.global_position)
	elif w < TUG:
		_watch(["jilbab"], things.second.global_position)


# ------------------------------------------------------------------ Ketua's long one

func set_throw_ketua() -> void:
	_cast("ketua", Vector3(-0.8, 0, 0), -10)
	_blue_sandal("thrown")
	things.throw = _grip("ketua", "thrown")
	_make_puffs(16)
	_make_clods("clods", 14, 0.7)
	_sun_from(Vector3(-0.90, 0.24, -0.34))
	_bounce(0.95, Vector3(-1.0, -0.05, -0.35))


func shot_throw_ketua(t: float) -> void:
	_pitch("ketua", t, 0.42, Vector3(2.7, 1.02, 0.86), 0.85)
	for i in 6:
		_kick_up(i, Vector3(0.35 + 0.14 * cos(i), 0, 0.1 + 0.14 * sin(i)), t - 0.30, 0.26)
	_clods("clods", Vector3(0.35, 0, 0.1), t - 0.30, Vector3(1.0, 0, 0))
	var u: float = E.span(t, 0.0, 0.42)
	_shoot(Vector3(1.15, 0.22, 0.80).lerp(Vector3(1.62, 0.46, 0.66), u) + _hand_held(t * 3.0, 0.004), Vector3(-0.6, 0.82, 0.0).lerp(Vector3(0.02, 0.98, 0.0), u), lerpf(40.0, 42.0, u), 1.75, 0.8, lerpf(-7.0, 8.0, u), 0.05)
	_quake(t - 0.42, 0.030)


func fx_27(t: float, w: float) -> void:
	var on := 1.0 if w > 0.10 else 0.0
	fx.ground(Vector3(0, 0.95, 0), Color("08173f"), Color("3f9dff"), 1.2, false, on)
	fx.sweep("ketuar", "blue", E.span(w, 0.28, 0.32), 0.30, 11)
	fx.glint("ready", things.thrown.global_position, t - 0.16, 0.22, 0.26)
	fx.lines(0.7 * on, Vector2(0.5, 0.42), 0.44, Color("d8f0ff"))
	fx.dive(0.14 * E.span(w, 0.40, 0.44) * (1.0 - E.span(w, 0.50, 0.62)), Vector2(0.55, 0.42))
	fx.ring("stamp", Vector3(0.30, 0.03, 0.1), w - 0.30, 1.2, Vector3.UP, Color("bfe2ff"), 0.35)


# ------------------------------------------------------------------ shot 13: two up, one to go

const LAST := 1.86  # when it hits

func set_13() -> void:
	_cast("klimis", Vector3(2.8, 0, 0.06), 180)
	_cast("ketua", Vector3(-4.6, 0, -0.9), -10)
	_cast("jilbab", Vector3(-1.9, 0, -2.2), -40)
	_three()
	things.green.transform = _flat(Vector3(-0.26, 0.016, 0.30), 200.0, SIZE)
	things.red_grip = _grip("klimis", "red", "l")
	things.blue_grip = _grip("klimis", "blue", "r")
	_blue_sandal("thrown")
	things.throw = _grip("ketua", "thrown")
	_make_puffs(40)
	_make_clods("clods", 14, 0.6)
	_sun_from(Vector3(-0.78, 0.27, -0.55))
	_bounce(0.55, Vector3(-0.2, -0.2, -1.0))


func shot_13(t: float) -> void:
	var boy: Actor = actors.klimis
	var way := [[0.0, Vector3(2.75, 0, 0.02)], [0.25, Vector3(1.75, 0, 0.02)], [0.50, Vector3(0.80, 0, 0.02)], [0.70, Vector3(0.47, 0, 0.02)], [0.80, Vector3(0.43, 0, 0.02)], [4.0, Vector3(0.43, 0, 0.02)]]
	boy.position = E.path(minf(t, 0.80), way)
	boy.rotation.y = PI
	boy.play("idle", 0.2)
	var kneel := _with(STAND, {"pelvis": Vector3(0, 0.255, -0.12), "tilt": Vector3(-0.10, 0, 0), "spine": Vector3(0.10, 0, 0), "head": Vector3(0.0, 0, 0), "foot_l": Vector3(0.13, 0.05, -0.42), "foot_r": Vector3(-0.13, 0.05, -0.42), "knee_l": Vector3(0.25, -0.8, 0.8), "knee_r": Vector3(-0.25, -0.8, 0.8), "toe_l": Vector3(1.5, 0, 0), "toe_r": Vector3(1.5, 0, 0)})
	var slide := _with(kneel, {"tilt": Vector3(-0.42, 0, 0), "spine": Vector3(-0.05, 0, 0), "head": Vector3(0.22, 0, 0), "hand_l": Vector3(0.40, 0.68, -0.02), "hand_r": Vector3(-0.40, 0.72, 0.0), "elbow_l": Vector3(1, -0.2, 0), "elbow_r": Vector3(-1, -0.2, 0), "fingers_l": Vector3(0.5, 0.3, 0.7), "fingers_r": Vector3(-0.5, 0.3, 0.7), "palm_l": Vector3(0, -0.8, 0.4), "palm_r": Vector3(0, -0.8, 0.4), "curl_l": 0.8, "curl_r": 0.8})
	var red_at := _slot(0)
	var blue_at := _slot(2)
	var red_hand := boy.here(red_at.origin + Vector3(0.05, 0.15, 0.02)) if t > 0.6 else Vector3(0.06, 0.32, 0.40)
	var blue_hand := boy.here(blue_at.origin + Vector3(0.07, 0.15, -0.02)) if t > 0.6 else Vector3(-0.06, 0.32, 0.40)
	var bent := _with(kneel, {"pelvis": Vector3(0, 0.20, -0.20), "tilt": Vector3(0.62, 0, 0), "spine": Vector3(0.46, 0, 0), "head": Vector3(-0.60, 0.40, 0), "elbow_l": Vector3(1, 0.2, 0), "elbow_r": Vector3(-1, 0.2, 0), "fingers_l": Vector3(-0.2, -0.5, 0.8), "fingers_r": Vector3(0.2, -0.5, 0.8), "palm_l": Vector3(-0.8, -0.3, 0), "palm_r": Vector3(0.8, -0.3, 0), "curl_l": 0.6, "curl_r": 0.6})
	var one := _with(bent, {"hand_l": red_hand, "hand_r": Vector3(-0.28, 0.58, 0.24)})
	var both := _with(bent, {"hand_l": red_hand + Vector3(0.10, 0.10, -0.10), "hand_r": blue_hand})
	var phew := _with(bent, {"tilt": Vector3(0.20, 0, 0), "spine": Vector3(0.20, 0, 0), "head": Vector3(-0.15, 0.45, 0), "hand_l": Vector3(0.20, 0.30, 0.12), "hand_r": Vector3(-0.20, 0.30, 0.12), "curl_l": 0.1, "curl_r": 0.1})
	var last := boy.here(Vector3(-0.10, 0.10, 0.28)) if t > 0.6 else Vector3.ZERO
	var reach := _with(bent, {"pelvis": Vector3(0, 0.24, -0.10), "tilt": Vector3(0.68, 0, 0), "spine": Vector3(0.46, 0.25, 0), "head": Vector3(-0.60, 0.30, 0), "hand_l": last, "hand_r": Vector3(-0.26, 0.10, 0.30), "fingers_l": Vector3(0.1, -0.1, 1.0), "palm_l": Vector3(0, -1, 0), "fingers_r": Vector3(-0.3, -0.1, 0.9), "palm_r": Vector3(0, -1, 0), "curl_l": 0.05, "curl_r": 0.05})
	var see := _with(reach, {"tilt": Vector3(0.42, 0, 0), "spine": Vector3(0.30, 0.10, 0), "head": Vector3(-0.95, 0.05, 0)})
	var struck := _with(kneel, {"pelvis": Vector3(0, 0.34, -0.22), "tilt": Vector3(-0.45, 0, 0.25), "spine": Vector3(-0.30, 0, 0), "head": Vector3(-0.35, 0, 0.2), "hand_l": Vector3(0.40, 0.92, 0.16), "hand_r": Vector3(-0.42, 0.86, 0.10), "elbow_l": Vector3(1, -0.3, 0), "elbow_r": Vector3(-1, -0.3, 0), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.0, "curl_r": 0.0})
	var out := _with(FALLEN, {"pelvis": Vector3(0, 0.115, -0.42), "spine": Vector3(0.10, 0, 0.10 * sin(t * 6.0)), "head": Vector3(0.28 + 0.08 * cos(t * 6.0), 0.50, 0.20 * sin(t * 6.0))})
	boy.puppet.pose = E.limber(t, [[0.42, slide], [0.72, one], [0.86, one], [1.06, both], [1.20, both], [1.40, phew], [1.52, phew], [1.66, reach], [1.76, see, "out"], [LAST, see], [LAST + 0.09, struck, "out"], [LAST + 0.20, struck], [LAST + 0.40, out, "in"], [2.8, out]])
	boy.puppet.weight = 1.0
	boy.position += Vector3(0.42, 0, 0) * E.span(t, LAST, LAST + 0.4, "out")
	boy.face(E.steps(t, [[-9, "semangat"], [0.62, "fokus"], [1.24, "senang"], [1.50, "fokus"], [LAST, "aduh"], [LAST + 0.44, "pusing"]]))
	boy.stars(t > LAST + 0.44, t)

	# Tok, tok.
	for each in [["red", things.red_grip, red_at, 0.84, 0], ["blue", things.blue_grip, blue_at, 1.18, 2]]:
		var grip: Dictionary = each[1]
		var put: float = each[3]
		if t < put - 0.07:
			grip.on = true
			_left.erase(each[0])
		elif t < LAST:
			if not _left.has(each[0]):
				_left[each[0]] = things[each[0]].global_transform
			grip.on = false
			things[each[0]].global_transform = (_left[each[0]] as Transform3D).interpolate_with(each[2], E.span(t, put - 0.07, put))
			things[each[0]].rotation.z += E.ring(t, put, 0.05, 40.0, 12.0) if t > put else 0.0
	if t < LAST:
		_left["spot"] = boy.head_at + Vector3(-0.19, 0.03, 0)
	var spot: Vector3 = _left["spot"]
	if t < LAST:
		_fly("thrown", things.throw, t, 1.34, LAST, spot, 0.12, 17.0, 0.09)
	else:
		things.throw.on = false
		_ribbon("thrown_trail", func(_t: float) -> Vector3: return Vector3.ZERO, t, 0.0, 0.0, 0.0)
		var s := t - LAST
		things.thrown.transform = _thrown(Transform3D(Basis(Vector3.UP, 0.5), spot), Vector3(-0.7, 1.9, 0.8), Vector3(0.3, 0.1, 1.0), 13.0, SIZE, s)
		things.red.transform = _thrown(red_at, Vector3(-0.9, 1.6, 4.6), Vector3(0.8, 0.2, 0.6), 11.0, SIZE, s - 0.02)
		things.blue.transform = _thrown(blue_at, Vector3(0.5, 2.0, 4.0), Vector3(-0.8, 0.3, 0.5), 12.0, SIZE, s - 0.02)
	_flash("flash", spot, t - LAST, 1.1)
	_clods("clods", Vector3(0.75, 0, 0.05), t - 0.12, Vector3(-1.2, 0, 0.3))
	for i in 16:  # ploughed up all the way as he slides
		var born := i * 0.045
		_kick_up(i, E.path(born, way) + Vector3(-0.05, 0, 0.12 * (i % 3 - 1)), t - born, 0.24)
	for i in 8:
		_kick_up(16 + i, Vector3(1.10 + 0.30 * cos(i * 0.8), 0, 0.05 + 0.24 * sin(i * 0.8)), t - LAST - 0.36, 0.24)
	_hurl("ketua", t, 1.34)
	_act("jilbab", _with(FALLEN, {"head": Vector3(0.24 + 0.08 * cos(t * 7.0), 0.2, 0.2 * sin(t * 7.0))}), "pusing")
	# Hers comes skidding in, and stops just out of his reach.
	var come: float = E.span(t, 0.10, 0.74, "out")
	things.green.transform = _flat(Vector3(-2.3, 0.016, -0.55).lerp(Vector3(-0.30, 0.016, 0.30), come), 200.0 - 620.0 * (1.0 - come), SIZE)
	for i in 6:
		var at_time := 0.10 + i * 0.07
		_kick_up(34 + i, Vector3(-2.3, 0, -0.55).lerp(Vector3(-0.30, 0, 0.30), E.span(at_time, 0.10, 0.74, "out")), t - at_time, 0.10)
	var push: float = E.span(t, 0.1, 1.7)
	_shoot(Vector3(-0.30, 0.20, 2.35).lerp(Vector3(-0.15, 0.28, 2.05), push) + _hand_held(t, 0.004) + Vector3(E.ring(t, LAST, 0.016, 60.0, 9.0), E.ring(t, LAST, 0.012, 52.0, 9.0) + E.ring(t, 0.84, 0.003, 40.0, 12.0) + E.ring(t, 1.18, 0.003, 40.0, 12.0), 0),
		Vector3(E.keys(t, [[0.0, 0.55], [0.75, 0.30], [1.8, 0.26], [2.4, 0.42]]), 0.44, 0.0), 42, lerpf(2.4, 2.1, push), 0.8, lerpf(-2.5, 1.5, push), 0.06)


# ------------------------------------------------------------------ shot 14: back to back

func set_14() -> void:
	_cast("jagoan", Vector3(-0.17, 0, 0), 205)
	_cast("cepol", Vector3(0.17, 0, 0), 335)
	for one in RINGED:
		_cast(one[0], Vector3.ZERO, 0)
	_blue_sandal("chief")
	_blue_sandal("other")
	_grip("ketua", "chief")
	_grip("jambul", "other")
	_make_puffs(20)
	_sun_from(Vector3(-0.66, 0.115, -0.74))
	sun.light_energy *= 0.85
	env.volumetric_fog_density = 0.010
	_bounce(0.75, Vector3(-0.1, -0.15, -1.0))


const SET := 2.06  # when both are down in their stance
## The edge of an open hand, thumb laid in.
const BLADE := {"index": Vector3(0.0, 0.05, 0.04), "middle": Vector3(0.0, 0.04, 0.03), "ring": Vector3(0.0, 0.05, 0.04), "pinky": Vector3(0.02, 0.07, 0.05), "fan": 0.035,
	"thumb_1": Vector3(-0.55, 0.55, 0.55), "thumb_2": Vector3(-0.35, 0.90, 0.25), "thumb_3": Vector3(-0.15, 0.97, 0.10)}
const RINGED := [["ketua", 205.0, 0.0], ["cepak", 146.0, 0.4], ["bob", 308.0, 0.8], ["jambul", 352.0, 0.2], ["kepang", 30.0, 0.6]]

func shot_14(t: float) -> void:
	for one in RINGED:
		var kid: Actor = actors[one[0]]
		var a := deg_to_rad(one[1] + 4.0 * t)
		var far: float = E.keys(t, [[-0.5, 2.45], [2.5, 1.95]]) * {"bob": 1.45, "ketua": 1.30}.get(one[0], 1.0)
		var bob := 0.5 + 0.5 * sin(t * 7.0 + one[2] * 5.0)
		kid.position = Vector3(cos(a) * far, 0, -sin(a) * far)
		kid.rotation.y = a + PI
		kid.clips(t, [[-9.0, "ready", one[2], 1.0, 0.0]])
		kid.puppet.pose = {}
		if one[0] in ["ketua", "jambul"]:
			kid.puppet.pose = {"hand_r": Vector3(-0.33, 1.02 + 0.03 * bob, 0.05), "elbow_r": Vector3(-1.0, -0.4, 0), "fingers_r": Vector3(-0.1, 0.85, -0.45), "palm_r": Vector3(0.15, 0.6, 0.8), "curl_r": 0.7}
		kid.face("semangat" if one[0] != "kepang" else "kesal")
	var pant := 0.012 * sin(t * 11.0)
	# Fists up before the chest, knees bent, breathing hard.
	var guard := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.575 + pant * 0.5, -0.04), "tilt": Vector3(0.04, 0, 0), "spine": Vector3(0.10 + pant, 0, 0), "foot_l": Vector3(0.17, 0.05, 0.10), "foot_r": Vector3(-0.17, 0.05, -0.06), "knee_l": Vector3(0.3, 0.1, 1), "knee_r": Vector3(-0.3, 0.1, 1),
		"hand_l": Vector3(0.155, 0.865 + pant, 0.27), "hand_r": Vector3(-0.155, 0.850 + pant, 0.24), "elbow_l": Vector3(0.65, -1.0, -0.25), "elbow_r": Vector3(-0.65, -1.0, -0.25),
		"fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "shape_l": Hand.FIST, "shape_r": Hand.FIST})
	# Then the stance every child here knows from pencak silat: low and wide, one palm out at
	# whoever comes, the other fist drawn back at the ribs.
	var silat := _with(guard, {"pelvis": Vector3(0, 0.475 + pant * 0.4, 0.0), "tilt": Vector3(0.05, 0.10, 0), "spine": Vector3(0.07, 0.18, 0), "head": Vector3(-0.04, -0.24, 0), "foot_l": Vector3(0.20, 0.05, -0.20), "foot_r": Vector3(-0.17, 0.05, 0.30), "toe_l": Vector3(0, 0.75, 0), "toe_r": Vector3(0, -0.05, 0), "knee_l": Vector3(0.8, 0.1, 0.8), "knee_r": Vector3(-0.25, 0.15, 1),
		"hand_r": Vector3(-0.13, 0.93, 0.46), "elbow_r": Vector3(-0.8, -0.9, 0.0), "fingers_r": Vector3(0.0, 0.86, 0.50), "palm_r": Vector3(0.0, -0.50, 0.86), "shape_r": BLADE,
		"hand_l": Vector3(0.20, 0.70, 0.10), "elbow_l": Vector3(0.45, 0.05, -1.0), "shape_l": Hand.FIST})
	var draw_in := _with(silat, {"pelvis": Vector3(0, 0.55, -0.05), "spine": Vector3(0.12, -0.25, 0), "head": Vector3(-0.02, 0.2, 0), "hand_r": Vector3(-0.17, 0.82, 0.20), "shape_r": Hand.FIST, "fingers_r": Vector3.ZERO, "palm_r": Vector3.ZERO, "foot_r": Vector3(-0.15, 0.16, 0.12)})
	# Eyes one way, eyes the other; over the shoulder to each other, a nod, and down into it.
	_act("jagoan", E.limber(t, [[0.30, _with(guard, {"head": Vector3(0.02, 0.40, 0)})], [0.48, _with(guard, {"head": Vector3(0.02, -0.30, 0)})], [0.90, _with(guard, {"head": Vector3(0.02, -0.30, 0)})],
		[1.15, _with(guard, {"head": Vector3(0.0, 1.0, 0.05), "spine": Vector3(0.05, 0.20, 0)})], [1.42, _with(guard, {"head": Vector3(0.0, 1.0, 0.05), "spine": Vector3(0.05, 0.20, 0)})], [1.54, _with(guard, {"head": Vector3(0.22, 0.96, 0.05), "spine": Vector3(0.08, 0.20, 0)})],
		[1.68, _with(guard, {"head": Vector3(-0.02, 0.96, 0.05), "spine": Vector3(0.05, 0.20, 0)})], [1.92, draw_in], [SET, silat, "out"], [4.0, silat]]),
		E.steps(t, [[-9, "panik"], [0.58, "kedip"], [0.66, "yakin"], [1.90, "garang"]]))
	var other := _mirrored(silat)
	_act("cepol", E.limber(t, [[0.36, _with(guard, {"head": Vector3(0.02, -0.35, 0)})], [0.56, _with(guard, {"head": Vector3(0.02, 0.30, 0)})], [0.96, _with(guard, {"head": Vector3(0.02, 0.30, 0)})],
		[1.20, _with(guard, {"head": Vector3(0.0, -1.0, -0.05), "spine": Vector3(0.05, -0.20, 0)})], [1.56, _with(guard, {"head": Vector3(0.0, -1.0, -0.05), "spine": Vector3(0.05, -0.20, 0)})], [1.68, _with(guard, {"head": Vector3(0.22, -0.96, -0.05), "spine": Vector3(0.08, -0.20, 0)})],
		[1.80, _with(guard, {"head": Vector3(-0.02, -0.96, -0.05), "spine": Vector3(0.05, -0.20, 0)})], [1.96, _mirrored(draw_in)], [SET + 0.03, other, "out"], [4.0, other]]),
		E.steps(t, [[-9, "panik"], [0.74, "kedip"], [0.82, "yakin"], [1.94, "semangat"]]))
	var apart: float = 0.155 * E.span(t, 1.88, SET, "out")  # a step out each
	actors.jagoan.position = Vector3(-0.17 - apart, 0, 0)
	actors.cepol.position = Vector3(0.17 + apart, 0, 0)
	for one in [[-0.50, 0], [0.50, 1]]:
		for n in 5:
			_kick_up(8 + one[1] * 5 + n, Vector3(one[0] + 0.16 * cos(n * 1.26), 0, 0.10 + 0.14 * sin(n * 1.26)), t - SET, 0.20)
	for i in 8:
		_puff(i, Vector3(1.6 * cos(i * 0.785 + t * 0.1), 0.12, 1.6 * sin(i * 0.785 + t * 0.1)), 0.9, 0.10)
	var round_to: float = E.span(t, -0.4, 2.7)
	var close: float = E.keys(t, [[0.0, 0.0], [0.80, 0.25], [1.25, 1.0], [1.75, 1.0], [SET, 0.42, "out"], [2.9, 0.34]])
	var angle := lerpf(-0.65, 0.22, round_to)
	var far := lerpf(3.35, 1.62, close)
	_shoot(Vector3(sin(angle) * far, lerpf(0.42, 0.98, close), cos(angle) * far) + _hand_held(t, 0.005), Vector3(0, lerpf(0.68, 1.04, close), 0), 40, far, 0.7, lerpf(-3.0, 3.0, round_to), 0.07)


# ------------------------------------------------------------------ what each cut adds

func fx_18(t: float, _w: float) -> void:
	_watch(["jagoan", "cepak", "ketua", "jambul"], things.passed.global_position)
	fx.rush(0.40, 0.03, 0.50)
	fx.whip(Vector2(0.006, 0))
	var _unused := t


## Along the ground as he slides in; then close over his hands.
func cam_25(t: float, w: float) -> void:
	var rise: float = E.span(w, 1.16, 1.34, "smooth")  # up with him
	var on: float = E.span(w, 0.45, 0.85, "smooth")
	var eye := Vector3(-0.55, 0.13, 1.25).lerp(Vector3(-0.45, 0.17, 1.15), w / 0.7).lerp(Vector3(-0.60, 0.30, 1.22).lerp(Vector3(-0.44, 0.28, 1.14), E.span(w, 0.8, 1.7)) + Vector3(-0.10, 0.02, 0.18) * rise, on)
	var to := Vector3(E.keys(w, [[0.0, 1.6], [0.45, 0.75], [0.75, 0.42]]), 0.52, 0.02).lerp(Vector3(0.14, 0.42 + 0.10 * rise, 0.02), on)
	_shoot(eye + _hand_held(t * 2.5, 0.003), to, lerpf(44.0, 40.0, on), lerpf(1.7, 1.3, on), 0.9, lerpf(-5.0, 3.0, on), 0.05)
	_quake(w - 0.50, 0.010, 9.0)
	_quake(w - 0.84, 0.008, 14.0)
	_quake(w - 1.18, 0.008, 14.0)


func fx_25(_t: float, w: float) -> void:
	fx.rush(0.6 * (1.0 - E.span(w, 0.50, 0.72)), 0.06, 0.42)
	fx.glint("tok_1", _slot(0).origin + Vector3(0, 0.12, 0.08), w - 0.84, 0.13, 0.22)
	fx.glint("tok_2", _slot(2).origin + Vector3(0, 0.12, 0.08), w - 1.18, 0.13, 0.22)
	fx.ring("tok_a", Vector3(0, 0.02, 0), w - 0.84, 0.45, Vector3.UP, Color("ffe9b0"), 0.25)
	fx.ring("tok_b", Vector3(0, 0.02, 0), w - 1.18, 0.45, Vector3.UP, Color("ffe9b0"), 0.25)
	_watch(["klimis"], things.green.global_position if w < 0.6 or w > 1.2 else _slot(0).origin)


## Along behind the sandal, all the way into him.
func cam_28(t: float, w: float) -> void:
	var at: Vector3 = things.thrown.global_position
	var to: Vector3 = _left.get("spot", Vector3(0.3, 0.7, 0))
	var way := (to - at).normalized() if at.distance_to(to) > 0.2 else Vector3(1, -0.1, 0.1)
	if w < 1.78:
		_left["way"] = way
	way = _left.get("way", way)
	var close: float = E.span(w, 1.46, 1.84)
	_shoot(at - way * lerpf(1.05, 0.62, close) + Vector3(0, lerpf(0.20, 0.17, close), 0.14) + _hand_held(t * 6.0, 0.005), to + Vector3(0, -0.05, 0), lerpf(36.0, 48.0, close), lerpf(2.5, 0.9, close), 1.4, 7.0 * sin(t * 6.0), 0.05)
	actors.klimis.face("fokus" if w < 1.62 else "ngeri")


func fx_28(_t: float, w: float) -> void:
	var to: Vector3 = _left.get("spot", Vector3.ZERO)
	fx.lines(0.8, fx.on_screen(to), 0.42)
	fx.dive(0.10, fx.on_screen(to))
	if w > 1.60:
		_watch(["klimis"], things.thrown.global_position)


func cam_29(t: float, w: float) -> void:
	var u: float = E.span(t, 0.0, 1.05, "out")
	_shoot(Vector3(-0.15, 0.15, 1.55).lerp(Vector3(-0.05, 0.17, 1.95), u) + _hand_held(t, 0.003), Vector3(0.24, 0.52, 0.0).lerp(Vector3(0.42, 0.52, 0), u), 46, 1.9, 0.8, lerpf(-6.0, 5.0, u), 0.05)
	var _unused := w


func fx_29(t: float, w: float) -> void:
	_punch(t, _left.get("spot", Vector3.ZERO), Vector3(-1, 0.1, 0.1), 1.3)
	fx.ring("dirt", Vector3(0.05, 0.03, 0.0), t - 0.06, 2.4, Vector3.UP, Color("ffdca0"), 0.75)
	fx.ring("dirt_2", Vector3(0.05, 0.03, 0.0), t - 0.16, 1.7, Vector3.UP, Color("ffb765"), 0.65)
	fx.gloom(0.45 * (1.0 - E.span(t, 0.65, 0.95)))
	fx.word("PLAK!", Vector2(0.24, 0.20), t - 0.08, 0.13, Color("ffd23f"), -0.14, 0.62)
	var _unused := w


func fx_30(t: float, w: float) -> void:
	fx.rays(Vector3(-0.66, 0.115, -0.74), t, 0.35, 16.0, 12.0)
	fx.gloom(0.35)
	if w < 1.0:
		_watch(["jagoan"], actors.kepang.head_at)
		_watch(["cepol"], actors.bob.head_at)
	elif w > 1.10 and w < 1.86:
		_watch(["jagoan"], actors.cepol.head_at)
		_watch(["cepol"], actors.jagoan.head_at)
	fx.sweep("jagoanr", "red", E.span(w, 1.92, 1.97) * (1.0 - E.span(w, SET, SET + 0.14)), 0.12, 8)
	fx.sweep("cepoll", "red", E.span(w, 1.95, 2.0) * (1.0 - E.span(w, SET + 0.03, SET + 0.17)), 0.12, 8)
	fx.ring("stance", Vector3(0, 0.03, 0.05), w - SET, 2.0, Vector3.UP, Color("ffd9a0"), 0.5)
	fx.lines(0.55 * E.span(w, SET - 0.05, SET + 0.03) * (1.0 - E.span(w, SET + 0.25, SET + 0.6)), Vector2(0.5, 0.45), 0.50, Color("ffe7c0"))
	_quake(w - SET, 0.016, 8.0)

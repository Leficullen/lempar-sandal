extends "crew.gd"
## Shots 4 to 9: who did that, and everybody runs.

const STAND_TALL := {"spine": Vector3(-0.04, 0, 0), "head": Vector3(0.02, 0, 0)}
const HIPS := {"hand_l": Vector3(0.200, 0.735, 0.030), "hand_r": Vector3(-0.200, 0.735, 0.030), "elbow_l": Vector3(1.0, 0.0, -0.55), "elbow_r": Vector3(-1.0, 0.0, -0.55),
	"fingers_l": Vector3(-0.55, -0.45, 0.65), "fingers_r": Vector3(0.55, -0.45, 0.65), "palm_l": Vector3(-0.8, 0.0, -0.6), "palm_r": Vector3(0.8, 0.0, -0.6), "curl_l": 0.35, "curl_r": 0.35, "touch": true}
const DUMPED := {"tilt": Vector3(-0.16, 0, 0), "spine": Vector3(0.14, 0, 0), "head": Vector3(0.0, 0, 0)}


# ------------------------------------------------------------------ shot 4: two faces

func set_4() -> void:
	_cast("jagoan", Vector3(0.0, 0, -0.235), 176)
	_cast("cepol", Vector3(0.02, 0, 0.235), 184)
	_cast("ketua", Vector3(-2.0, 0, -2.6), 0)  # behind the camera: only their shadows
	_cast("cepak", Vector3(-2.0, 0, -2.1), 0)
	_blue_sandal("chief")
	_grip("ketua", "chief")
	_make_puffs(8)
	_bounce(0.55, Vector3(1.0, -0.10, 0.1))
	_sun_from(Vector3(-0.90, 0.25, -0.30))


func shot_4(t: float) -> void:
	var boy := _with(FALLEN, DUMPED)
	var girl := _with(FALLEN, DUMPED)
	var snap := 0.42
	_act("jagoan", E.limber(t, [[0.0, _with(boy, {"head": Vector3(0.22, -0.50, 0.08)})], [0.22, _with(boy, {"head": Vector3(0.26, -0.55, 0.06)})], [snap, _with(boy, {"head": Vector3(-0.02, 0.05, 0)}), "out"],
		[0.95, _with(boy, {"head": Vector3(-0.05, 0.05, 0)})], [1.25, _with(boy, {"head": Vector3(-0.18, 0.05, 0), "spine": Vector3(0.05, 0, 0)})]]),
		E.steps(t, [[-9, "aduh"], [0.10, "biasa"], [0.27, "kedip"], [0.36, "kaget"], [1.18, "panik"]]), sin(t * 60.0) * 0.0016 * E.span(t, 1.15, 1.25))
	_act("cepol", E.limber(t - 0.07, [[0.0, _with(girl, {"head": Vector3(0.20, 0.55, -0.08)})], [0.22, _with(girl, {"head": Vector3(0.24, 0.50, -0.06)})], [snap, _with(girl, {"head": Vector3(-0.02, -0.05, 0)}), "out"],
		[0.95, _with(girl, {"head": Vector3(-0.05, -0.05, 0)})], [1.25, _with(girl, {"head": Vector3(-0.18, -0.05, 0), "spine": Vector3(0.05, 0, 0)})]]),
		E.steps(t - 0.07, [[-9, "pusing"], [0.16, "biasa"], [0.27, "kedip"], [0.36, "kaget"], [1.22, "panik"]]), sin(t * 57.0 + 1.0) * 0.0016 * E.span(t, 1.2, 1.3))
	# A long shadow steps between them and the sun.
	for one in [["ketua", -0.90, 0.62], ["cepak", -0.43, 0.74]]:
		var tall: Actor = actors[one[0]]
		var step: float = E.span(t, one[2], one[2] + 0.42)
		tall.position = Vector3(-2.05, 0, lerpf(one[1] - 1.7, one[1], step))
		tall.play("idle", t + one[2])
		tall.puppet.pose = {"spine": Vector3(-0.05, 0, 0)}
	for i in 8:  # what is left of the dust
		var a := i * 0.785
		_puff(i, Vector3(0.75 + 0.2 * sin(a * 3.0), 0.25 + 0.10 * (i % 4) + 0.04 * t, -1.0 + i * 0.28 + 0.05 * t), 0.75, 0.16 * (1.0 - t * 0.45))
	var push: float = E.keys(t, [[0.0, 0.0], [0.34, 0.08], [0.52, 0.72, "out"], [1.6, 1.0]])
	_shoot(Vector3(-1.62, 0.70, 0.0).lerp(Vector3(-1.05, 0.74, 0.0), push) + _hand_held(t, 0.002), Vector3(0.15, 0.735, 0.0), 36, lerpf(1.62, 1.07, push), 0.35, 0.0, 0.07)


# ------------------------------------------------------------------ shot 5: feet

const GANG := [["ketua", 0.46, 0.0, 0.0], ["cepak", -0.44, -0.55, 0.45], ["kepang", -1.12, -0.20, 0.2], ["bob", 1.12, -0.60, 0.7], ["jambul", 1.72, -0.25, 0.95]]

func set_5() -> void:
	for one in GANG:
		_cast(one[0], Vector3(-4, 0, one[1]), 0)
	for one in [["jagoan", Vector3(-0.15, 0, -0.34), 172], ["cepol", Vector3(0.0, 0, 0.30), 188], ["jilbab", Vector3(0.62, 0, -0.75), 165], ["klimis", Vector3(0.75, 0, 0.02), 180], ["lurus", Vector3(0.70, 0, 0.82), 194]]:
		_cast(one[0], one[1], one[2])
	_blue_sandal("chief")
	_blue_sandal("other")
	_grip("ketua", "chief")
	_grip("jambul", "other")
	things.lying = [["red", Vector3(-0.72, 0.016, 0.12), 30.0], ["green", Vector3(-0.42, 0.016, -0.62), 120.0], ["blue", Vector3(-0.52, 0.016, 0.66), 250.0]]
	_three()
	for one in things.lying:
		things[one[0]].transform = _flat(one[1], one[2], SIZE)
	_make_puffs(24)
	_sun_from(Vector3(-0.95, 0.215, 0.03))
	env.volumetric_fog_density = 0.010
	_bounce(0.35, Vector3(1.0, -0.15, 0.0))


func shot_5(t: float) -> void:
	var i := 0
	for one in GANG:
		var kid: Actor = actors[one[0]]
		var way := [[0.0, Vector3(-3.45 + one[2], 0, one[1])], [3.0, Vector3(-3.45 + one[2] + 3.6, 0, one[1])]]
		var gone := _go(one[0], t, way, 0.0)
		kid.play("trudge", gone / WALK * 1.333 + one[3])
		kid.puppet.pose = {"spine": Vector3(-0.14, 0, 0), "head": Vector3(-0.12, 0, 0)}
		_heels(one[0], t, way, i * 4, 0.14, -9.0, WALK)
		i += 1
	for one in [["jagoan", 0.0, 0.1], ["cepol", 0.12, -0.1], ["jilbab", 0.3, 0.15], ["klimis", 0.2, 0.0]]:
		var back := _with(FALLEN, {"head": Vector3(-0.10, one[2], 0), "spine": Vector3(0.0, 0, 0)})
		var away := _with(back, {"pelvis": Vector3(0, 0.13, -0.42), "tilt": Vector3(-0.38, 0, 0), "foot_l": Vector3(0.18, 0.06, 0.02), "hand_r": Vector3(-0.28, 0.05, -0.72)})
		_act(one[0], E.limber(t - one[1], [[0.55, back], [0.95, away]]), "panik" if t > 0.8 + one[1] else "kaget", sin(t * 55.0 + one[1] * 40.0) * 0.0018)
	_act("lurus", _with(STAND, {"pelvis": Vector3(0, 0.58, -0.06), "spine": Vector3(-0.08, 0, 0), "head": Vector3(-0.1, 0, 0), "hand_l": Vector3(0.09, 0.93, 0.22), "hand_r": Vector3(-0.08, 0.90, 0.23), "elbow_l": Vector3(0.8, -0.8, 0), "elbow_r": Vector3(-0.8, -0.8, 0),
		"fingers_l": Vector3(-0.4, 0.8, 0.1), "fingers_r": Vector3(0.4, 0.8, 0.1), "palm_l": Vector3(-0.6, 0, -0.8), "palm_r": Vector3(0.6, 0, -0.8), "curl_l": 0.7, "curl_r": 0.7, "knee_l": Vector3(-0.2, 0, 1), "knee_r": Vector3(0.2, 0, 1)}), "panik", sin(t * 50.0) * 0.002)
	var far: float = E.span(t, 0.70, 1.25)
	_shoot(Vector3(-3.55, 0.105, 0.02) + Vector3(0.10 * t, 0.01 * t, 0) + _hand_held(t, 0.003) + Vector3(0, -0.006 * exp(-fposmod(t, 0.61) * 9.0), 0), Vector3(0.0, 0.52, 0.02), 44, lerpf(0.75, 3.6, far), lerpf(0.35, 1.0, far), 1.0, 0.07)


# ------------------------------------------------------------------ shot 6: Tim Biru

func set_6() -> void:
	for one in [["kepang", 2.45], ["cepak", 1.70], ["ketua", 0.95], ["bob", 0.20], ["jambul", -0.52]]:
		_cast(one[0], Vector3(-4, 0, one[1]), -4)
	_blue_sandal("chief")
	_blue_sandal("other")
	things.toss = _grip("ketua", "chief")
	_grip("jambul", "other")
	things.release = Vector3.INF
	_make_puffs(24)
	_sun_from(Vector3(-0.96, 0.235, 0.10))
	_bounce(1.0, Vector3(-1.0, -0.25, -0.35))
	env.volumetric_fog_density = 0.009


func shot_6(t: float) -> void:
	var stop := 1.45
	var i := 0
	for one in [["kepang", 2.45, 0.10, -0.55], ["cepak", 1.70, 0.42, -0.15], ["ketua", 0.95, 0.0, 0.30], ["bob", 0.20, 0.27, -0.15], ["jambul", -0.52, 0.55, -0.55]]:
		var kid: Actor = actors[one[0]]
		var end := Vector3(-2.75 + one[3], 0, one[1])
		var way := [[0.0, end - Vector3(1.20, 0, 0)], [stop - 0.25, end - Vector3(0.10, 0, 0)], [stop, end], [stop + 1.0, end]]
		var gone := _go(one[0], minf(t, stop), way, -5.0)
		var steps := [[-9.0, "trudge", gone / WALK * 1.333 + one[2], 0.0, 0.0], [stop - 0.05, "idle", 0.3 + one[2], 1.0, 0.35]]
		if one[0] == "ketua":  # his up in the air, and back
			steps += [[stop + 0.15, "toss", 0.0, 1.0, 0.2], [2.55, "idle", 0.5, 1.0, 0.3]]
		kid.clips(t, steps)
		_heels(one[0], minf(t, stop), way, i * 4, 0.13, -9.0, WALK)
		i += 1
	var walk := {"spine": Vector3(-0.16, 0, 0), "head": Vector3(-0.10, 0, 0)}
	var settle: float = E.span(t, stop + 0.1, stop + 0.5)
	var breathe := Vector3(sin(t * 2.6) * 0.012, 0, 0)
	for who in ["kepang", "bob", "cepak", "jambul", "ketua"]:
		actors[who].puppet.pose = walk
		actors[who].puppet.weight = 1.0 - E.span(t, stop - 0.2, stop + 0.1)
	if t > stop + 0.1:
		var tall := {"spine": Vector3(-0.04, 0, 0) + breathe, "head": Vector3(-0.06, 0, 0)}
		var kepang := HIPS.merged(tall, true).merged({"head": Vector3(-0.04, -0.12, 0.10)}, true)
		var bob := HIPS.merged(tall, true).merged({"head": Vector3(-0.06, 0.10, -0.08)}, true)
		# Cepak rubs his fists together.
		var rub := sin(t * 11.0) * 0.025
		var cepak := tall.merged({"head": Vector3(0.02, 0.0, 0.16), "hand_l": Vector3(0.045, 0.80 + rub, 0.25), "hand_r": Vector3(-0.045, 0.80 - rub, 0.25), "elbow_l": Vector3(1, -0.5, 0), "elbow_r": Vector3(-1, -0.5, 0),
			"fingers_l": Vector3(-0.3, 0.55, 0.7), "fingers_r": Vector3(0.3, 0.55, 0.7), "palm_l": Vector3(-1, 0, -0.2), "palm_r": Vector3(1, 0, -0.2), "curl_l": 0.25, "curl_r": 0.25}, true)
		# Jambul rests his sandal on his shoulder.
		var tap := 0.02 * maxf(0.0, sin(t * 8.0))
		var jambul := tall.merged({"head": Vector3(-0.04, 0.15, -0.10), "hand_r": Vector3(-0.27, 0.93 + tap, 0.13), "elbow_r": Vector3(-0.9, -0.7, -0.1), "fingers_r": Vector3(0.05, 0.75, -0.65), "palm_r": Vector3(0.15, 0.7, 0.75), "curl_r": 0.7}, true)
		for one in [["kepang", kepang], ["bob", bob], ["cepak", cepak], ["jambul", jambul]]:
			actors[one[0]].puppet.pose = one[1]
			actors[one[0]].puppet.weight = settle
		# Ketua tosses his up, catches it, and points it at us.
		var chief: Actor = actors.ketua
		if t < 2.45:
			chief.puppet.weight = settle * (1.0 - E.span(t, 2.28, 2.45))
			chief.puppet.pose = {"spine": Vector3(-0.08, 0, 0), "head": E.keys(t, [[1.7, Vector3(0.05, -0.05, 0)], [1.95, Vector3(-0.02, -0.10, 0)], [2.25, Vector3(0.0, -0.05, 0)]])}
		else:
			var show := _with(STAND_TALL, {"spine": Vector3(-0.06, 0.22, 0), "head": Vector3(0.10, -0.12, 0.05), "hand_r": Vector3(-0.36, 1.00, 0.17), "elbow_r": Vector3(-0.9, -0.7, -0.1), "fingers_r": Vector3(-0.10, 0.85, -0.45), "palm_r": Vector3(0.15, 0.5, 0.85), "curl_r": 0.7})
			chief.puppet.pose = show
			chief.puppet.weight = E.span(t, 2.45, 2.68, "out")
	var chief: Actor = actors.ketua
	var up := stop + 0.40
	var down := stop + 0.90
	things.toss.on = t < up or t > down
	if t >= up and t <= down:
		if things.release == Vector3.INF:
			things.release = things.chief.global_transform.origin
		var u := (t - up) / (down - up)
		var catch_at: Vector3 = things.release + Vector3(0, -0.04, 0)
		things.chief.transform = Transform3D((Basis(Vector3(0.15, 0.2, 1).normalized(), u * TAU) * Basis(Vector3.UP, -1.2) * Basis(Vector3.RIGHT, 0.5)).scaled_local(Vector3.ONE * SIZE), things.release.lerp(catch_at, u) + Vector3(0, 4.9 * 0.25 * 4.0 * u * (1.0 - u) * 0.30 + 0.0, 0))
	chief.face(E.steps(t, [[0.0, "kesal"], [2.38, "kedip"], [2.48, "semangat"]]))
	actors.kepang.face(E.steps(t, [[0.0, "kesal"], [2.1, "kedip"], [2.2, "fokus"]]))
	actors.cepak.face(E.steps(t, [[0.0, "fokus"], [1.75, "kedip"], [1.85, "melet"]]))
	actors.bob.face(E.steps(t, [[0.0, "kesal"], [2.0, "kedip"], [2.1, "semangat"]]))
	actors.jambul.face(E.steps(t, [[0.0, "fokus"], [1.6, "semangat"]]))
	var tilt: float = E.span(t, 0.05, 1.35)
	var push: float = E.span(t, 1.3, 3.4)
	_shoot(Vector3(1.55, 0.16, 1.02).lerp(Vector3(0.70, 0.30, 1.0), push) + _hand_held(t, 0.004), Vector3(-2.9, lerpf(0.05, 0.86, tilt), 0.72).lerp(Vector3(-2.9, 0.90, 0.80), push), 35, lerpf(4.3, 3.2, push), 0.9, lerpf(4.0, 1.5, tilt), 0.06)


# ------------------------------------------------------------------ shot 7: run!

const FLEE := {
	"jagoan": [[0.0, Vector3(-0.62, 0, -0.10)], [0.30, Vector3(-0.60, 0, -0.08)], [0.75, Vector3(0.25, 0, 0.62)], [1.35, Vector3(1.95, 0, 1.25)], [2.4, Vector3(5.6, 0, 1.75)]],
	"cepol": [[0.0, Vector3(0.74, 0, -0.26)], [0.22, Vector3(0.78, 0, -0.25)], [0.70, Vector3(1.55, 0, 0.12)], [1.30, Vector3(3.3, 0, 0.42)], [2.4, Vector3(7.2, 0, 0.55)]],
	"jilbab": [[0.0, Vector3(-0.36, 0, -1.10)], [0.34, Vector3(-0.32, 0, -1.12)], [0.85, Vector3(0.65, 0, -1.55)], [1.45, Vector3(2.4, 0, -1.95)], [2.4, Vector3(5.6, 0, -2.1)]],
	"klimis": [[0.0, Vector3(0.34, 0, -1.12)], [0.40, Vector3(0.38, 0, -1.10)], [0.90, Vector3(1.35, 0, -0.80)], [1.50, Vector3(3.1, 0, -0.75)], [2.4, Vector3(6.2, 0, -0.95)]],
	"lurus": [[0.0, Vector3(1.32, 0, -0.76)], [0.16, Vector3(1.36, 0, -0.78)], [0.60, Vector3(2.15, 0, -1.25)], [1.20, Vector3(4.0, 0, -1.55)], [2.4, Vector3(8.2, 0, -1.6)]],
}
const CHASE := {
	"ketua": [[0.0, Vector3(-4.6, 0, 0.30)], [1.0, Vector3(-1.7, 0, 0.35)], [2.4, Vector3(3.3, 0, 0.85)]],
	"jambul": [[0.0, Vector3(-5.2, 0, -0.75)], [1.0, Vector3(-2.3, 0, -0.75)], [2.4, Vector3(2.6, 0, -1.15)]],
	"cepak": [[0.0, Vector3(-5.6, 0, 1.15)], [1.0, Vector3(-2.7, 0, 1.15)], [2.4, Vector3(2.2, 0, 1.65)]],
	"bob": [[0.0, Vector3(-6.0, 0, -1.55)], [1.0, Vector3(-3.2, 0, -1.6)], [2.4, Vector3(1.6, 0, -2.0)]],
	"kepang": [[0.0, Vector3(-6.3, 0, 0.45)], [1.0, Vector3(-3.4, 0, 0.35)], [2.4, Vector3(1.3, 0, 0.10)]],
}

func set_7() -> void:
	for who in FLEE:
		_cast(who, FLEE[who][0][1], 0)
	for who in CHASE:
		_cast(who, CHASE[who][0][1], 0)
	_three()
	for one in [["red", Vector3(0.10, 0.016, 0.45), 30.0], ["green", Vector3(-0.42, 0.016, 0.42), 120.0], ["blue", Vector3(0.40, 0.016, 0.02), 250.0]]:
		things[one[0]].transform = _flat(one[1], one[2], SIZE)
	_blue_sandal("chief")
	_blue_sandal("other")
	_grip("ketua", "chief")
	things.other_grip = _grip("jambul", "other")
	for name in ["hen", "far", "third"]:
		_hen(name)
	_make_feathers("plumes", 10)
	_make_puffs(56)
	_sun_from(Vector3(-0.90, 0.25, -0.30))
	_bounce(0.45, Vector3(-0.35, -0.35, -1.0))


func shot_7(t: float) -> void:
	# Up off the ground, and away.
	var yaws := {"jagoan": -14.0, "cepol": 204.0, "jilbab": -72.0, "klimis": -106.0, "lurus": 200.0}
	var n := 0
	for who in FLEE:
		var kid: Actor = actors[who]
		var start: float = FLEE[who][1][0]
		var over := {}
		match who:
			"lurus": over = _flail(t)
			"klimis": over = _flail(t, 1.7)
			"cepol": over = {"head": Vector3(-0.05, 0.75, 0) * E.span(t, 0.8, 1.0) * (1.0 - E.span(t, 1.5, 1.7))}
			"jilbab": over = {"head": Vector3(-0.05, 0.6, 0) * E.span(t, 1.0, 1.2) * (1.0 - E.span(t, 1.7, 1.9))}
		_run(who, t, FLEE[who], E.steps(t, [[0.0, "kaget"], [start, "kaget"]]) if who != "jagoan" else E.steps(t, [[0.0, "kaget"], [0.5, "semangat"]]), over)
		var facing := kid.rotation.y
		var turned: float = E.span(t, start - 0.12, start + 0.22)
		kid.rotation.y = lerp_angle(deg_to_rad(yaws[who]), facing, turned)
		if t < start + 0.30:  # hands to the ground and push
			var down: Dictionary = FALLEN if who != "lurus" else _with(STAND, {"hand_l": Vector3(0.14, 1.2, 0.14), "hand_r": Vector3(-0.14, 1.2, 0.14)})
			var rise := _with(SIT, {"pelvis": Vector3(0, 0.36, -0.02), "tilt": Vector3(0.45, 0, 0), "spine": Vector3(0.35, 0, 0), "head": Vector3(-0.5, 0, 0), "foot_l": Vector3(0.13, 0.05, 0.20), "foot_r": Vector3(-0.13, 0.08, -0.28), "toe_r": Vector3(0.6, 0, 0),
				"hand_l": Vector3(0.24, 0.22, 0.24), "hand_r": Vector3(-0.30, 0.34, -0.16)})
			if who == "lurus":
				rise = _with(STAND, {"pelvis": Vector3(0, 0.58, 0), "spine": Vector3(0.2, 0, 0)})
			kid.puppet.pose = E.limber(t, [[start - 0.28, down], [start + 0.06, rise]])
			kid.puppet.weight = 1.0 - E.span(t, start + 0.04, start + 0.30)
		else:
			kid.puppet.weight = E.span(t, start + 0.30, start + 0.55)
		_heels(who, t, FLEE[who], n * 4, 0.17, start + 0.05)
		n += 1
	for who in CHASE:
		var over := {}
		if who == "ketua":
			over = _aimed(t, n)
		elif who == "jambul":
			over = E.limber(t, [[1.32, _aimed(t, n)], [1.44, {"spine": Vector3(0.30, 0.35, 0), "hand_r": Vector3(-0.06, 0.92, 0.38), "elbow_r": Vector3(-1, 0, 0), "fingers_r": Vector3(0.2, -0.4, 0.9), "palm_r": Vector3(0.1, -0.9, -0.3), "curl_r": 0.1}, "in"], [1.75, {"spine": Vector3(0.10, 0.1, 0), "hand_r": Vector3(-0.14, 0.72, 0.24), "elbow_r": Vector3(-1, 0, -0.4), "fingers_r": Vector3(0.1, -0.4, 0.9), "palm_r": Vector3(0.5, -0.5, 0), "curl_r": 0.4}]])
		_run(who, t, CHASE[who], "semangat" if who != "kepang" else "kesal", over)
		_heels(who, t, CHASE[who], n * 4, 0.15)
		n += 1
	# Jambul lets fly over their heads.
	_fly("other", things.other_grip, t, 1.41, 2.16, Vector3(5.2, 0.35, -0.55), 0.375, 14.0, 0.28)

	# Hens, every way at once.
	for one in [["hen", Vector3(-0.95, 0, 0.95), Vector3(0.6, 0, 2.05), 0.42, -35.0, 0.62], ["far", Vector3(1.75, 0, 0.75), Vector3(4.2, 0, 1.15), 0.62, -12.0, 0.45], ["third", Vector3(3.5, 0, 1.75), Vector3(4.6, 0, 2.6), 1.02, -40.0, 0.8]]:
		var hen: Hen = things[one[0]]
		var s: float = t - one[3]
		var far: float = clampf(s / 1.15, 0.0, 1.0)
		var fear: float = E.span(s, -0.16, -0.04)
		var up: float = sin(PI * far) * one[5]
		var landed: float = maxf(0.0, s - 1.15)
		var on := (one[2] as Vector3).lerp(one[2] + (one[2] - one[1]) * 0.4, minf(landed, 1.0))
		var fly: float = E.span(s, 0.0, 0.06) * (1.0 - E.span(s, 1.08, 1.16))
		hen.pose((one[1] as Vector3).lerp(on, far) + Vector3(0, up, 0), one[4], {"peck": _pecks(t, [0.10]) * (1.0 - fear), "fright": fear, "crouch": fear * (1.0 - E.span(s, 0.0, 0.05)), "open": fear * lerpf(1.0, 0.35, clampf(landed * 3.0, 0.0, 1.0)),
			"beat": s * 46.0, "air": fly, "pitch": 0.35 * fly * (1.0 - far), "walked": maxf(0.0, s) * 1.2, "pace": 1.0 - fly, "look": 0.4 * sin(t * 7.0 + one[3] * 9.0)})
	_feathers("plumes", Vector3(-0.7, 0.45, 1.15), t - 0.48, Vector3(1, 0.2, 0.6))

	var back: float = E.span(t, 0.0, 2.4)
	_shoot(Vector3(0.75, 0.55, 3.7).lerp(Vector3(1.9, 1.75, 5.4), back) + _hand_held(t, 0.007) + Vector3(0, 0.01 * sin(t * 21.0), 0) * E.span(t, 0.3, 0.6), Vector3(0.35, 0.42, 0).lerp(Vector3(1.75, 0.35, -0.2), E.span(t, 0.1, 2.2)), 43, lerpf(3.9, 5.7, back), 2.2, lerpf(-2.0, 1.5, back), 0.05)


# ------------------------------------------------------------------ shot 8: she leans back

func set_8() -> void:
	_cast("cepol", Vector3(1.0, 0, 0.9), 180)
	_cast("kepang", Vector3(-2.6, 0, 0.55), 0)
	_cast("lurus", Vector3(3.2, 0, -1.2), 0)
	_blue_sandal("thrown")
	_make_puffs(20)
	_sun_from(Vector3(-0.80, 0.27, -0.55))
	_bounce(0.55, Vector3(-0.25, -0.30, -1.0))


func shot_8(t: float) -> void:
	# The world slows to a crawl as it goes over her nose.
	var s := _clock(t, [[0.0, 0.0], [0.45, 0.45], [0.62, 0.56], [1.62, 0.70], [1.78, 0.80], [2.3, 1.32]])
	var girl: Actor = actors.cepol
	var way := [[-1.0, Vector3(-2.6, 0, 0.85)], [0.0, Vector3(0.72, 0, 0.90)], [0.30, Vector3(1.45, 0, 0.92)], [0.52, Vector3(1.62, 0, 0.92)], [2.0, Vector3(1.64, 0, 0.92)]]
	var gone := _go("cepol", minf(s, 0.55), way, 0.0)
	girl.rotation.y = E.keys(s, [[0.10, 0.0], [0.36, PI]])  # she spins round to it
	var skid := _with(STAND, {"pelvis": Vector3(0, 0.50, -0.02), "tilt": Vector3(-0.22, 0, 0), "spine": Vector3(-0.28, 0, 0), "head": Vector3(0.05, 0, 0), "foot_l": Vector3(0.17, 0.05, 0.14), "foot_r": Vector3(-0.17, 0.05, -0.24), "toe_r": Vector3(0.4, -0.3, 0),
		"hand_l": Vector3(0.38, 0.80, 0.14), "hand_r": Vector3(-0.38, 0.84, 0.05), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.1, "curl_r": 0.1})
	var arch := _with(STAND, {"pelvis": Vector3(0, 0.47, 0.11), "tilt": Vector3(-0.55, 0, 0), "spine": Vector3(-0.68, 0, 0), "head": Vector3(0.24, 0, 0), "foot_l": Vector3(0.17, 0.05, 0.10), "foot_r": Vector3(-0.17, 0.05, -0.06), "knee_l": Vector3(0.35, 0.3, 1), "knee_r": Vector3(-0.35, 0.3, 1),
		"hand_l": Vector3(0.42, 0.52, -0.36), "hand_r": Vector3(-0.42, 0.58, -0.30), "elbow_l": Vector3(0.7, -0.6, -0.2), "elbow_r": Vector3(-0.7, -0.6, -0.2), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.0, "curl_r": 0.0})
	var deeper := _with(arch, {"pelvis": Vector3(0, 0.455, 0.12), "spine": Vector3(-0.76, 0, 0), "head": Vector3(0.16, 0, 0), "hand_l": Vector3(0.43, 0.46, -0.32), "hand_r": Vector3(-0.43, 0.54, -0.26)})
	var wobble := _with(STAND, {"pelvis": Vector3(0, 0.54, 0.02), "tilt": Vector3(0.02, 0, 0), "spine": Vector3(0.02, 0, 0), "head": Vector3(-0.08, 0.1, 0), "foot_l": Vector3(0.16, 0.05, 0.10), "foot_r": Vector3(-0.16, 0.05, -0.08),
		"hand_l": Vector3(0.40, 0.92, 0.14), "hand_r": Vector3(-0.38, 0.72, 0.12), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.1, "curl_r": 0.1})
	_from_run("cepol", gone, E.limber(s, [[0.22, skid], [0.38, skid], [0.52, arch, "out"], [0.74, deeper], [0.86, deeper], [1.12, wobble], [1.32, _with(wobble, {"hand_l": Vector3(0.38, 0.72, 0.12), "hand_r": Vector3(-0.40, 0.88, 0.14)})]]), E.span(s, 0.10, 0.30))
	girl.face(E.steps(s, [[0.0, "kaget"], [1.02, "kedip"], [1.10, "senang"]]))
	var nose := Vector3(1.60, 1.235, 0.935)
	var flight := func(when: float) -> Vector3:
		var w := _clock(when, [[0.0, 0.0], [0.45, 0.45], [0.62, 0.56], [1.62, 0.70], [1.78, 0.80], [2.3, 1.32]])
		return nose + Vector3((w - 0.655) * 7.6, 0.05 * (w - 0.655) - 1.3 * pow(w - 0.655, 2.0), 0.0)
	things.thrown.visible = s > 0.10
	things.thrown.transform = Transform3D((Basis(Vector3.UP, 0.35 + (s - 0.6) * 9.0) * Basis(Vector3.RIGHT, 0.22) * Basis(Vector3.BACK, 0.10)).scaled_local(Vector3.ONE * SIZE), flight.call(t))
	_ribbon("trail", flight, t, clampf(0.10 / maxf((s - _clock(t - 0.02, [[0.0, 0.0], [0.45, 0.45], [0.62, 0.56], [1.62, 0.70], [1.78, 0.80], [2.3, 1.32]])) / 0.02, 0.10), 0.08, 0.9), 0.05, 0.30 if s > 0.14 else 0.0)

	# Kepang, who threw it, and Lurus still running.
	var kepang: Actor = actors.kepang
	kepang.play("throw", clampf(s + 0.25, 0.0, 0.70))
	kepang.face("semangat" if s < 0.8 else "kesal")
	_run("lurus", s, [[0.0, Vector3(2.9, 0, -1.6)], [1.5, Vector3(8.0, 0, -1.9)]], "kaget", _flail(s))
	_heels("cepol", minf(s, 0.4), way, 0, 0.16)
	for i in 6:  # earth ploughed up as she stops
		var age := s - 0.18 - i * 0.045
		_kick_up(4 + i, Vector3(1.38 + i * 0.05, 0, 0.92 + 0.05 * (i % 3 - 1)), age, 0.17)
	# Round to the front of her and above, to see it pass over her face.
	var swing: float = E.span(t, 0.30, 1.80)
	var angle := lerpf(0.10, -0.95, swing)
	var middle := Vector3(1.78, 0.62, 0.92)
	var far: float = E.keys(t, [[0.0, 2.9], [0.6, 2.15], [1.6, 1.75], [2.3, 2.35]])
	_shoot(middle + Vector3(sin(angle) * far, E.keys(t, [[0.0, -0.10], [0.6, 0.30], [1.5, 0.62], [2.3, 0.35]]), cos(angle) * far) + _hand_held(t, 0.003), middle + Vector3(E.keys(t, [[0.0, -0.45], [0.55, 0.0], [1.6, 0.10], [2.3, -0.05]]), E.keys(t, [[0.0, 0.10], [0.6, 0.08], [1.8, 0.10], [2.3, 0.18]]), 0), 40, far, 0.8, lerpf(-6.0, 5.0, swing), 0.07)


# ------------------------------------------------------------------ shot 9: he jumps

func set_9() -> void:
	_cast("jagoan", Vector3(1.0, 0, 0.9), -30)
	_cast("cepak", Vector3(-1.9, 0, -0.75), -24)
	_cast("bob", Vector3(-2.7, 0, 0.35), -10)
	_blue_sandal("thrown")
	things.throw = _grip("cepak", "thrown")
	_make_puffs(14)
	_sun_from(Vector3(-0.85, 0.27, -0.45))
	_bounce(0.55, Vector3(-0.30, -0.10, -1.0))
	things.from = Vector3.INF


func shot_9(t: float) -> void:
	var beat := [[0.0, 0.0], [0.55, 0.55], [0.72, 0.68], [1.42, 0.86], [1.56, 0.97], [2.2, 1.61]]
	var s := _clock(t, beat)
	var boy: Actor = actors.jagoan
	var off := 0.46
	var land := 1.10
	var u := clampf((s - off) / (land - off), 0.0, 1.0)
	var way := [[-0.5, Vector3(-1.2, 0, 1.0)], [0.30, Vector3(0.95, 0, 1.0)], [off, Vector3(1.18, 0, 1.0)], [land, Vector3(1.62, 0, 1.0)], [land + 0.15, Vector3(1.66, 0, 1.0)], [4.0, Vector3(1.67, 0, 1.0)]]
	var gone := _go("jagoan", minf(s, land + 0.1), way, E.keys(s, [[0.05, -8.0], [0.42, -52.0], [land, -66.0], [1.5, -72.0]]))
	boy.position.y = 4.0 * u * (1.0 - u) * 0.44
	var gather := _with(STAND, {"pelvis": Vector3(0, 0.44, -0.08), "tilt": Vector3(0.30, 0, 0), "spine": Vector3(0.25, 0, 0), "head": Vector3(-0.40, 0, 0), "hand_l": Vector3(0.32, 0.60, -0.18), "hand_r": Vector3(-0.32, 0.60, -0.18), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.5, "curl_r": 0.5,
		"foot_l": Vector3(0.12, 0.05, 0.05), "foot_r": Vector3(-0.12, 0.05, -0.05)})
	var leave := _with(STAND, {"pelvis": Vector3(0, 0.66, 0.0), "spine": Vector3(-0.05, 0, 0), "head": Vector3(-0.1, 0, 0), "hand_l": Vector3(0.36, 1.10, 0.14), "hand_r": Vector3(-0.36, 1.10, 0.14), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.4, "curl_r": 0.4,
		"foot_l": Vector3(0.10, 0.10, -0.05), "foot_r": Vector3(-0.10, 0.10, -0.08), "toe_l": Vector3(0.9, 0.2, 0), "toe_r": Vector3(0.9, -0.2, 0)})
	var tuck := _with(STAND, {"pelvis": Vector3(0, 0.60, -0.04), "tilt": Vector3(0.12, 0, 0), "spine": Vector3(0.22, 0, 0), "head": Vector3(-0.22, 0, 0.10), "foot_l": Vector3(0.13, 0.40, 0.14), "foot_r": Vector3(-0.13, 0.42, 0.10), "knee_l": Vector3(0.45, 0.75, 1.0), "knee_r": Vector3(-0.45, 0.75, 1.0), "toe_l": Vector3(0.5, 0.25, 0), "toe_r": Vector3(0.5, -0.25, 0),
		"hand_l": Vector3(0.39, 1.08, 0.10), "hand_r": Vector3(-0.39, 1.08, 0.10), "elbow_l": Vector3(0.8, -0.8, 0), "elbow_r": Vector3(-0.8, -0.8, 0), "fingers_l": Vector3(0.45, 0.85, 0.1), "fingers_r": Vector3(-0.45, 0.85, 0.1), "palm_l": Vector3(0, 0, 1), "palm_r": Vector3(0, 0, 1), "curl_l": 0.0, "curl_r": 0.0})
	var down := _with(gather, {"pelvis": Vector3(0, 0.42, -0.08), "hand_l": Vector3(0.36, 0.66, 0.10), "hand_r": Vector3(-0.36, 0.66, 0.10), "foot_l": Vector3(0.15, 0.05, 0.03), "foot_r": Vector3(-0.15, 0.05, 0.0)})
	# Thumbs at his ears and fingers waving: wek!
	var wave := 0.16 * sin(t * 26.0)
	var wek := _with(STAND, {"pelvis": Vector3(0, 0.585, -0.04), "tilt": Vector3(0.10, 0, 0), "spine": Vector3(0.16, 0, 0), "head": Vector3(-0.20, 0, 0.12), "hand_l": Vector3(0.235, 1.12, 0.10), "hand_r": Vector3(-0.235, 1.12, 0.10), "elbow_l": Vector3(1.0, -0.5, 0), "elbow_r": Vector3(-1.0, -0.5, 0),
		"fingers_l": Vector3(0.45 + wave, 0.9, 0.15), "fingers_r": Vector3(-0.45 + wave, 0.9, 0.15), "palm_l": Vector3(0, 0, 1), "palm_r": Vector3(0, 0, 1), "curl_l": 0.0, "curl_r": 0.0})
	_from_run("jagoan", gone, E.limber(s, [[0.20, gather], [off - 0.06, gather], [off + 0.05, leave, "out"], [off + 0.20, tuck], [land - 0.18, tuck], [land - 0.02, leave], [land + 0.09, down, "out"], [land + 0.32, wek], [2.0, wek]]), E.span(s, 0.12, 0.34))
	boy.face(E.steps(s, [[0.0, "fokus"], [0.45, "semangat"], [0.66, "melet"], [land - 0.02, "kedip"], [land + 0.08, "semangat"], [land + 0.22, "melet"]]))

	var loose := 0.16
	things.throw.on = s < loose
	if s >= loose and things.from == Vector3.INF:
		things.from = things.thrown.global_position
	var from: Vector3 = things.from if things.from != Vector3.INF else Vector3(-1.5, 1.2, -0.7)
	var flight := func(when: float) -> Vector3:
		var w := (_clock(when, beat) - loose) / 0.60  # under his feet as he hangs there
		return from.lerp(Vector3(1.38, 0.52, 1.0), w) + Vector3(0, 0.34 * w * (1.0 - w), 0)
	if s >= loose:
		var at: Vector3 = flight.call(t)
		at.y = maxf(at.y, 0.02)
		things.thrown.transform = Transform3D((Basis(Vector3.UP, (s - 0.76) * 13.0 + 0.4) * Basis(Vector3.RIGHT, 0.25)).scaled_local(Vector3.ONE * SIZE), at)
	_ribbon("trail", flight, t, E.keys(t, [[0.55, 0.10], [0.85, 0.55], [1.35, 0.55], [1.6, 0.10]]), 0.05, 0.30 if s > loose + 0.08 and s < 1.0 else 0.0)

	var thrower: Actor = actors.cepak
	thrower.play("throw", clampf(s - 0.07, 0.0, 0.72))
	thrower.puppet.weight = 0.0
	if s > 0.80:
		thrower.clips(s, [[0.0, "throw", 0.0, 1.0, 0.0], [0.80, "dismay", 0.0, 1.0, 0.2]])
	thrower.face("semangat" if s < 0.78 else "kaget")
	actors.bob.clips(s, [[0.0, "ready", 0.0, 1.0, 0.0], [0.95, "idle", 0.0, 1.0, 0.25]])
	actors.bob.face("fokus" if s < 0.85 else "kesal")
	_heels("jagoan", minf(s, 0.35), way, 0, 0.15)
	for i in 5:
		_kick_up(4 + i, Vector3(1.18 + 0.10 * cos(i * 1.3), 0, 1.0 + 0.10 * sin(i * 1.3)), s - off, 0.13)
		_kick_up(9 + i, Vector3(1.64 + 0.16 * cos(i * 1.3), 0, 1.0 + 0.16 * sin(i * 1.3)), s - land, 0.17)
	var jolt := -0.012 * exp(-(s - land) * 8.0) if s > land else 0.0
	var push: float = E.span(t, 0.0, 2.2)
	_shoot(Vector3(1.05, 0.26, 4.15).lerp(Vector3(1.70, 0.20, 3.35), push) + _hand_held(t, 0.004) + Vector3(0, jolt, 0),
		Vector3(E.keys(t, [[0.0, 0.40], [0.9, 1.30], [2.2, 1.62]]), E.keys(t, [[0.0, 0.55], [0.35, 0.55], [0.85, 0.96], [1.40, 0.94], [1.80, 0.74]]), 0.9), 40, lerpf(3.25, 2.4, push), 0.8, lerpf(-3.0, 3.0, push), 0.06)


# ------------------------------------------------------------------ Ketua, close

func set_chief() -> void:
	_cast("ketua", Vector3(0, 0, 0), -12)
	_cast("cepak", Vector3(-1.3, 0, -0.85), -6)
	_cast("jambul", Vector3(-1.2, 0, 0.95), -14)
	_blue_sandal("chief")
	_grip("ketua", "chief")
	_make_puffs(10)
	_sun_from(Vector3(-0.90, 0.25, -0.35))
	_bounce(1.0, Vector3(-1.0, -0.05, -0.35))


func shot_chief(t: float) -> void:
	var loom := _with(STAND, {"firm": true, "pelvis": Vector3(0, 0.60, 0), "spine": Vector3(-0.08, -0.35, 0), "head": Vector3(0.16, 0.22, -0.06), "foot_l": Vector3(0.18, 0.05, 0.10), "foot_r": Vector3(-0.18, 0.05, -0.10), "hand_r": Vector3(-0.38, 1.02, -0.02), "elbow_r": Vector3(-1, -0.5, 0), "fingers_r": Vector3(-0.1, 0.9, -0.35), "palm_r": Vector3(0.15, 0.4, 0.9), "shape_r": Hand.GRIP,
		"hand_l": Vector3(0.30, 0.70, 0.12), "fingers_l": Vector3.ZERO, "palm_l": Vector3.ZERO, "shape_l": Hand.FIST})
	var coil := _with(loom, {"pelvis": Vector3(0, 0.555, -0.05), "spine": Vector3(-0.14, -0.62, 0), "head": Vector3(0.20, 0.50, -0.06), "hand_r": Vector3(-0.40, 1.04, -0.20)})
	var aim := _with(loom, {"pelvis": Vector3(0, 0.55, 0.08), "tilt": Vector3(0.14, 0.12, 0), "spine": Vector3(0.12, 0.48, 0), "head": Vector3(-0.14, -0.48, 0.05), "foot_l": Vector3(0.17, 0.05, -0.12), "foot_r": Vector3(-0.16, 0.05, 0.26), "hand_r": Vector3(-0.27, 0.90, 0.54), "elbow_r": Vector3(-1, -0.4, 0), "fingers_r": Vector3(0.0, 0.40, 0.92), "palm_r": Vector3(0.9, 0.0, 0.1),
		"hand_l": Vector3(0.34, 0.74, -0.18), "elbow_l": Vector3(0.8, 0.1, -1)})
	_act("ketua", E.limber(t, [[0.20, loom], [0.34, coil], [0.44, aim, "out"], [0.95, aim]]), E.steps(t, [[-9, "yakin"], [0.36, "garang"]]))
	for one in [["cepak", 0.1], ["jambul", 0.4]]:
		_act(one[0], _with(STAND, FISTISH).merged({"pelvis": Vector3(0, 0.585 + 0.012 * sin(t * 13.0 + one[1] * 9.0), -0.03), "spine": Vector3(0.16, 0, 0)}, true), "semangat" if t > 0.40 else "yakin")
		actors[one[0]].visible = t <= 0.37  # only he is left before the painted ground
	var push: float = E.keys(t, [[0.0, 0.0], [0.34, 0.12], [0.46, 1.0, "out"], [0.95, 1.12]])
	_shoot(Vector3(2.25, 0.42, 0.42).lerp(Vector3(1.85, 0.84, 0.50), push) + _hand_held(t, 0.004), Vector3(0, 0.95, 0.02).lerp(Vector3(0, 1.03, 0.0), push), lerpf(36.0, 40.0, push), lerpf(2.2, 1.75, push), 0.7, lerpf(4.0, -5.0, push), 0.05)


const FISTISH := {"hand_l": Vector3(0.24, 0.78, 0.24), "hand_r": Vector3(-0.24, 0.76, 0.24), "elbow_l": Vector3(0.8, -0.5, -0.5), "elbow_r": Vector3(-0.8, -0.5, -0.5), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO, "shape_l": Hand.FIST, "shape_r": Hand.FIST,
	"foot_l": Vector3(0.17, 0.05, 0.12), "foot_r": Vector3(-0.17, 0.05, -0.12)}


# ------------------------------------------------------------------ all of them, head on

const ABREAST := {"jagoan": [0.0, 0.10], "cepol": [-0.35, -0.72], "klimis": [-0.55, 0.92], "lurus": [-0.10, 1.70], "jilbab": [-0.75, -1.50],
	"ketua": [-2.7, -0.30], "cepak": [-2.9, 0.62], "kepang": [-3.2, -1.25], "bob": [-3.3, 1.55], "jambul": [-3.0, 2.35]}

func set_front() -> void:
	for who in ABREAST:
		_cast(who, Vector3(-9, 0, 0), 0)
	_blue_sandal("chief")
	_grip("ketua", "chief")
	_blue_sandal("other")
	_grip("jambul", "other")
	_make_puffs(60)
	_sun_from(Vector3(-0.95, 0.23, -0.12))
	_bounce(1.0, Vector3(-1.0, -0.10, -0.1))
	env.volumetric_fog_density = 0.008


func shot_front(t: float) -> void:
	var n := 0
	for who in ABREAST:
		var one: Array = ABREAST[who]
		var red: bool = n < 5
		var speed := 4.4 if red else 4.9
		var way := [[-1.0, Vector3(-3.0 + one[0] - speed, 0, one[1])], [0.0, Vector3(-3.0 + one[0], 0, one[1] + 0.06 * sin(n * 2.0))], [1.5, Vector3(-3.0 + one[0] + speed * 1.5, 0, one[1] * 0.92)]]
		var over := {}
		if who == "ketua" or who == "jambul":
			over = _aimed(t, n)
		if who == "cepol":
			over = {"head": Vector3(0, 0.9, 0) * E.span(t, 0.20, 0.34) * (1.0 - E.span(t, 0.56, 0.68))}
		_run(who, t, way, {"jagoan": "semangat", "cepol": "kaget", "klimis": "panik", "lurus": "ngeri", "jilbab": "panik", "ketua": "garang", "cepak": "melet", "kepang": "kesal", "bob": "semangat", "jambul": "garang"}[who], over)
		_heels(who, t, way, n * 4, 0.18)
		n += 1
	_shoot(Vector3(lerpf(0.65, 4.10, t / 1.2), 0.34, 0.42) + _hand_held(t * 4.0, 0.010) + Vector3(0, 0.012 * sin(t * 34.0), 0), Vector3(-4.5, 0.98, 0.18), 38, 2.9, 2.2, 3.0 * sin(t * 5.0), 0.05)


# ------------------------------------------------------------------ who throws

func set_throw_kepang() -> void:
	_cast("kepang", Vector3(-0.3, 0, 0), -14)
	_cast("bob", Vector3(-1.9, 0, -1.0), -8)
	_throw_set("kepang")


func set_throw_cepak() -> void:
	_cast("cepak", Vector3(-0.3, 0, 0), -14)
	_cast("bob", Vector3(-1.8, 0, 0.95), -14)
	_throw_set("cepak")


func _throw_set(who: String) -> void:
	_blue_sandal("thrown")
	things.throw = _grip(who, "thrown")
	_make_puffs(12)
	_sun_from(Vector3(-0.88, 0.26, -0.40))
	_bounce(0.95, Vector3(-1.0, -0.05, -0.4))


func shot_throw_kepang(t: float) -> void:
	_pitch("kepang", t, 0.36, Vector3(2.4, 0.85, 1.05))
	_run("bob", t, [[-1.0, Vector3(-5.6, 0, -1.0)], [1.0, Vector3(1.0, 0, -1.1)]], "semangat")
	_kick_up(0, Vector3(0.1, 0, 0.1), t - 0.22, 0.22)
	_shoot(Vector3(1.65, 0.34, 0.95) + _hand_held(t * 3.0, 0.006), Vector3(-0.02, 0.90, -0.02), 40, 1.75, 0.9, 9.0, 0.05)
	_quake(t - 0.36, 0.02)


func shot_throw_cepak(t: float) -> void:
	_pitch("cepak", t, 0.36, Vector3(2.3, 1.25, -0.75))
	_run("bob", t, [[-1.0, Vector3(-5.6, 0, 0.95)], [1.0, Vector3(1.0, 0, 1.1)]], "garang")
	_kick_up(0, Vector3(0.1, 0, 0.1), t - 0.22, 0.22)
	_shoot(Vector3(1.60, 1.42, -0.55) + _hand_held(t * 3.0, 0.006), Vector3(-0.05, 0.86, 0.02), 46, 1.7, 0.9, -10.0, 0.05)
	_quake(t - 0.36, 0.02)


# ------------------------------------------------------------------ what each cut adds

func fx_06(_t: float, w: float) -> void:
	fx.gloom(0.45 * E.span(w, 0.62, 1.1))
	fx.dive(0.06 * E.span(w, 0.40, 0.46) * (1.0 - E.span(w, 0.46, 0.66)))


func fx_07(t: float, _w: float) -> void:
	_quake(fposmod(t + 0.08, 0.31), 0.010, 16.0)


func fx_08(t: float, _w: float) -> void:
	fx.rays(Vector3(-0.96, 0.235, 0.10), t, 0.35, 16.0, 12.0)


func cam_09(t: float, _w: float) -> void:
	var up: Vector3 = things.chief.global_position
	_shoot(Vector3(-0.80, 0.70, 1.30) + _hand_held(t, 0.004), Vector3(-2.45, lerpf(1.04, 1.12, t / 0.6), 0.92), 42, 1.7, 0.8, -5.0, 0.05)
	actors.ketua.face("yakin")
	_watch(["ketua"], up)


func fx_09(_t: float, _w: float) -> void:
	fx.glint("shine", things.chief.global_position, _t - 0.24, 0.36, 0.30)


func fx_10(t: float, _w: float) -> void:
	var on := 1.0 if t > 0.37 else 0.0
	fx.ground(Vector3(0, 1.0, 0), Color("0c2a66"), Color("5cc4ff"), 0.75, false, on)
	fx.sweep("ketuar", "blue", 1.0 - E.span(t, 0.50, 0.62))
	fx.lines(0.55 * on, Vector2(0.5, 0.42), 0.48, Color("cfeaff"))
	fx.dive(0.12 * on * (1.0 - E.span(t, 0.46, 0.62)), Vector2(0.5, 0.42))
	_quake(t - 0.42, 0.022, 6.0)


func fx_11(t: float, _w: float) -> void:
	fx.word("KABUR!", Vector2(0.50, 0.845), t - 0.20, 0.105, Color("ffd23f"), -0.06, 0.52)
	fx.lines(0.5 * E.span(t, 0.30, 0.55) * (1.0 - E.span(t, 1.1, 1.5)), Vector2(0.45, 0.62), 0.55)
	fx.rush(0.30 * E.span(t, 1.2, 1.6), 0.02, 0.55)


func fx_13(t: float, _w: float) -> void:
	fx.lines(0.55, Vector2(0.5, 0.42), 0.50)
	fx.dive(0.035, Vector2(0.5, 0.42))
	fx.rays(Vector3(-0.95, 0.23, -0.12), t, 0.30, 14.0, 12.0)


func fx_14(t: float, w: float) -> void:
	_fx_throw("kepangr", t, w)


func fx_16(t: float, w: float) -> void:
	_fx_throw("cepakr", t, w)


func _fx_throw(hand: String, _t: float, w: float) -> void:
	var on := 1.0 if w > 0.20 else 0.0
	fx.ground(Vector3(0, 0.9, 0), Color("0b2358"), Color("4fb4f5"), 1.0, true, on)
	fx.sweep(hand, "blue", E.span(w, 0.24, 0.28), 0.24, 10)
	fx.lines(0.5 * on, Vector2(0.5, 0.45), 0.45, Color("d8f0ff"))
	fx.dive(0.10 * E.span(w, 0.34, 0.38) * (1.0 - E.span(w, 0.42, 0.55)), Vector2(0.55, 0.45))


func fx_15(t: float, w: float) -> void:
	t -= 0.10
	var slow: float = E.span(t, 0.22, 0.34) * (1.0 - E.span(t, 1.08, 1.20))
	var nose := Vector3(1.60, 1.10, 0.92)
	_watch(["cepol"], things.thrown.global_position)
	fx.wind("over", nose, Vector3(1, 0, 0), t, 0.65 * slow, 12, 0.32, 2.4)
	fx.glint("eye", actors.cepol.head_at + Vector3(0.02, 0.06, 0.12), t - 0.50, 0.15, 0.30)
	fx.ring("ripple", things.thrown.global_position, fposmod(t - 0.30, 0.34) if slow > 0.5 else -1.0, 0.42, Vector3(1, 0.05, 0), Color("cfeaff"), 0.34)
	fx.gloom(0.50 * slow)
	fx.rush(0.55 * (1.0 - E.span(t, 0.16, 0.30)) + 0.6 * E.span(t, 1.12, 1.2) * (1.0 - E.span(t, 1.3, 1.5)), 0.0, 0.42)
	var _unused := w


func fx_17(t: float, w: float) -> void:
	_watch(["jagoan"], things.thrown.global_position if w < 1.55 else camera.global_position)
	fx.ring("under", Vector3(1.40, 0.03, 1.0), w - 0.60, 1.0, Vector3.UP, Color("ffe0b0"), 0.5)
	fx.ring("landing", Vector3(1.64, 0.03, 1.0), w - 1.68, 1.0, Vector3.UP, Color("ffe0b0"), 0.35)
	fx.wind("feet", Vector3(1.38, 0.62, 1.0), Vector3(1, 0, 0.1), t, 0.5 * E.span(t, 0.35, 0.5) * (1.0 - E.span(t, 0.95, 1.15)), 8, 0.35, 4.0)
	fx.rush(0.45 * (1.0 - E.span(t, 0.95, 1.15)), 0.03, 0.46)
	_quake(w - 1.68, 0.012, 9.0)

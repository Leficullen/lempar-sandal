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
	var gone := _run("jagoan", t, SPRINT, "semangat", {})
	# He ducks as it goes past behind him.
	actors.jagoan.puppet.pose = E.limber(t, [[1.38, {"spine": Vector3.ZERO, "head": Vector3.ZERO}], [1.56, {"spine": Vector3(0.42, 0, 0), "head": Vector3(-0.15, 0.55, 0)}], [1.85, {"spine": Vector3(0.36, 0, 0), "head": Vector3(-0.15, 0.55, 0)}], [2.15, {"spine": Vector3.ZERO, "head": Vector3.ZERO}]]) if t > 1.38 else {}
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
	var eye := Vector3(lerpf(-0.6, 2.9, E.span(t, 0.0, 2.3)), 0.62, 4.6) + _hand_held(t, 0.010)
	var at := Vector3(look.x + E.keys(t, [[0.0, 1.0], [0.9, 0.75], [1.6, -0.15], [2.4, 0.1]]), 0.72, 0.1)
	_shoot(eye, at, 40, eye.distance_to(Vector3(look.x, 0.7, 0.9)), 1.2, lerpf(-3.0, 3.0, E.span(t, 0.2, 2.2)), 0.05)


# ------------------------------------------------------------------ shot 11: Lurus goes out

const SLOWLY := [[0.0, 0.0], [0.40, 0.40], [0.55, 0.50], [1.05, 0.64], [1.13, 0.70], [2.1, 1.67]]

func set_11() -> void:
	_cast("lurus", Vector3(0.9, 0, 0.6), 205)
	_cast("kepang", Vector3(-2.6, 0, -1.0), -24)
	_blue_sandal("thrown")
	things.throw = _grip("kepang", "thrown")
	_make_puffs(16)
	_sun_from(Vector3(-0.72, 0.30, -0.62))
	_bounce(0.6, Vector3(-0.2, -0.2, -1.0))


func shot_11(t: float) -> void:
	var s := _clock(t, SLOWLY)
	var hit := 0.66
	var girl: Actor = actors.lurus
	girl.play("ready", 0.2)
	girl.rotation.y = deg_to_rad(208)
	var see := _with(STAND, {"pelvis": Vector3(0, 0.58, 0.0), "head": Vector3(-0.05, 0, 0), "hand_l": Vector3(0.30, 0.84, 0.18), "hand_r": Vector3(-0.30, 0.84, 0.18), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.05, "curl_r": 0.05})
	# On her toes, arms up, everything drawn in.
	var thin := _with(STAND, {"pelvis": Vector3(0, 0.735, -0.13), "tilt": Vector3(0.30, 0, 0), "spine": Vector3(0.02, 0, 0), "head": Vector3(0.12, 0, 0), "foot_l": Vector3(0.07, 0.12, 0.0), "foot_r": Vector3(-0.07, 0.12, -0.02), "toe_l": Vector3(0.75, 0.15, 0), "toe_r": Vector3(0.75, -0.15, 0),
		"hand_l": Vector3(0.24, 1.36, 0.14), "hand_r": Vector3(-0.24, 1.36, 0.14), "elbow_l": Vector3(1, -0.2, 0), "elbow_r": Vector3(-1, -0.2, 0), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.0, "curl_r": 0.0})
	var folded := _with(STAND, {"pelvis": Vector3(0, 0.66, -0.30), "tilt": Vector3(0.50, 0, 0), "spine": Vector3(0.55, 0, 0), "head": Vector3(-0.45, 0.35, 0), "foot_l": Vector3(0.14, 0.16, 0.26), "foot_r": Vector3(-0.14, 0.22, 0.30), "toe_l": Vector3(-0.2, 0.2, 0), "toe_r": Vector3(-0.2, -0.2, 0),
		"hand_l": Vector3(0.28, 0.86, 0.34), "hand_r": Vector3(-0.28, 0.90, 0.32), "elbow_l": Vector3(1, 0, 0), "elbow_r": Vector3(-1, 0, 0), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.05, "curl_r": 0.05})
	var sat := _with(FALLEN, {"head": Vector3(0.32, 0.45, 0.12)})
	var sway := _with(FALLEN, {"tilt": Vector3(-0.26, 0, 0), "spine": Vector3(0.10, 0, 0.10 * sin(s * 6.0)), "head": Vector3(0.32 + 0.08 * cos(s * 6.0), 0.45, 0.22 * sin(s * 6.0))})
	girl.puppet.pose = E.limber(s, [[0.10, see], [0.32, thin, "out"], [hit - 0.01, thin], [hit + 0.06, folded, "out"], [hit + 0.16, folded], [hit + 0.38, sat, "in"], [hit + 0.55, sway]])
	girl.puppet.weight = 1.0
	var back: float = E.span(s, hit, hit + 0.42, "out")
	girl.position = Vector3(0.90, 0, 0.60) + Vector3(0.52, 0, 0.16) * back + Vector3(0, 0.13 * sin(PI * clampf((s - hit) / 0.38, 0.0, 1.0)), 0) + Vector3(sin(t * 70.0) * 0.004, 0, 0) * E.span(s, 0.34, 0.40) * float(s < hit)
	girl.face(E.steps(s, [[-9, "kaget"], [0.26, "panik"], [hit, "aduh"], [hit + 0.42, "pusing"]]))
	girl.stars(s > hit + 0.42, s)

	var thrower: Actor = actors.kepang
	thrower.clips(s, [[-9.0, "hold", 0.0, 1.0, 0.0], [0.05, "throw", 0.0, 1.0, 0.05], [0.95, "cheer", 0.0, 1.0, 0.2]])
	thrower.face("fokus" if s < 0.05 else "semangat" if s < hit else "senang")
	var belly := Vector3(0.72, 0.89, 0.50)
	if s < hit:
		_fly("thrown", things.throw, s, 0.14, hit, belly, 0.10, 16.0)
	else:
		things.throw.on = false
		_ribbon("thrown_trail", func(_t: float) -> Vector3: return Vector3.ZERO, t, 0.0, 0.0, 0.0)
		var off := Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.4), belly)
		things.thrown.transform = _thrown(off, Vector3(-0.9, 1.7, 0.75), Vector3(0.3, 0.2, 1.0), 13.0, SIZE, s - hit)
	_flash("flash", belly, s - hit, 1.1)
	for i in 7:
		var a := i * 0.9
		_kick_up(i, Vector3(1.72 + 0.26 * cos(a), 0, 0.90 + 0.22 * sin(a)), s - hit - 0.36, 0.24)
	var push: float = E.span(t, 0.0, 1.0)
	var after: float = E.span(s, hit + 0.05, hit + 0.55)
	_shoot(Vector3(-0.25, 0.72, 3.25).lerp(Vector3(0.05, 0.80, 2.75), push).lerp(Vector3(0.55, 0.55, 3.05), after) + _hand_held(t, 0.004) + Vector3(E.ring(s, hit, 0.018, 60.0, 9.0), E.ring(s, hit, 0.014, 52.0, 9.0), 0),
		Vector3(0.45, 0.80, 0.4).lerp(Vector3(0.62, 0.84, 0.4), push).lerp(Vector3(1.22, 0.55, 0.6), after), 40, 2.4, 0.9, lerpf(3.0, -2.0, push), 0.06)


# ------------------------------------------------------------------ shot 12: the shirt

const TUG := 1.40  # when it hits

func set_12() -> void:
	_cast("jilbab", Vector3(-0.9, 0, -0.9), 0)
	_cast("bob", Vector3(-1.6, 0, -0.95), 0)
	_blue_sandal("thrown")
	things.cloth = _cloth()
	_make_puffs(26)
	_sun_from(Vector3(-0.72, 0.30, -0.62))
	_bounce(0.6, Vector3(-0.2, -0.2, -1.0))


## A tail of shirt, one long and pointing along +Z, to be stretched between two places.
func _cloth() -> MeshInstance3D:
	var k := MeshKit.new()
	var points := []
	var normals := []
	var colors := []
	for i in 13:
		var u := i / 12.0
		var ring := []
		var out := []
		for j in 20:
			var a := j * TAU / 20.0
			var r := lerpf(1.0, 0.13, pow(u, 0.55)) * (1.0 + 0.14 * sin(a * 6.0 + 0.7) * smoothstep(0.0, 0.35, u))
			ring.append(Vector3(cos(a) * r * 0.115, sin(a) * r * 0.105, u))
			out.append(Vector3(cos(a), sin(a), 0.15).normalized())
		points.append(ring)
		normals.append(out)
		colors.append(Color("c4301f").darkened(0.10 * u))
	k.grid(points, normals, colors)
	return k.node(stage, 0.006)


func shot_12(t: float) -> void:
	var girl: Actor = actors.jilbab
	var boy: Actor = actors.bob
	var on: float = clampf(t, 0.0, TUG)
	# She gets away from him by a hand, then by an arm, and slides back again.
	var gap: float = E.keys(on, [[0.0, 0.62], [0.35, 0.80], [0.52, 0.76], [0.90, 1.00], [1.05, 0.96], [TUG, 1.20]]) + 0.012 * sin(t * 23.0)
	var drag: float = E.keys(on, [[0.0, 0.0], [TUG, 0.30]])
	var snap: float = E.span(t, TUG + 0.03, TUG + 0.34, "in")
	boy.position = Vector3(-1.60 + drag - 0.34 * E.span(t, TUG + 0.10, TUG + 0.42), 0, -0.93)
	boy.rotation.y = 0.0
	girl.position = Vector3(-1.60 + drag + gap - (gap - 0.52) * snap, 0, -0.90)
	girl.rotation.y = 0.0
	var step := t * 1.75
	girl.play("run", step)
	var lean := {"tilt": Vector3(0.34 + 0.03 * sin(t * 19.0), 0, 0), "spine": Vector3(0.10, 0, 0), "head": Vector3(-0.36, -0.55 + 0.10 * sin(t * 9.0), 0),
		"hand_l": Vector3(0.24, 0.98 + 0.07 * sin(t * 19.0), 0.40 + 0.06 * cos(t * 19.0)), "hand_r": Vector3(-0.24, 0.98 - 0.07 * sin(t * 19.0), 0.40 - 0.06 * cos(t * 19.0)), "elbow_l": Vector3(1, -0.5, 0), "elbow_r": Vector3(-1, -0.5, 0), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.0, "curl_r": 0.0}
	var struck := _with(STAND, {"pelvis": Vector3(0, 0.60, -0.10), "tilt": Vector3(-0.50, 0, 0), "spine": Vector3(-0.25, 0, 0), "head": Vector3(-0.30, 0, 0), "foot_l": Vector3(0.14, 0.24, 0.32), "foot_r": Vector3(-0.14, 0.12, 0.26), "toe_l": Vector3(-0.3, 0.2, 0), "toe_r": Vector3(-0.3, -0.2, 0),
		"hand_l": Vector3(0.38, 1.05, 0.22), "hand_r": Vector3(-0.38, 1.05, 0.22), "elbow_l": Vector3(1, -0.4, 0), "elbow_r": Vector3(-1, -0.4, 0), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.0, "curl_r": 0.0})
	var s := t - TUG
	var dizzy := _with(FALLEN, {"spine": Vector3(0.12, 0, 0.10 * sin(t * 6.0)), "head": Vector3(0.24 + 0.08 * cos(t * 6.0), -0.45, 0.20 * sin(t * 6.0))})
	if s < 0.0:
		girl.puppet.pose = lean
	else:
		girl.play("idle", 0.2)
		girl.puppet.pose = E.limber(t, [[TUG, _with(STAND, lean)], [TUG + 0.09, struck, "out"], [TUG + 0.24, struck], [TUG + 0.42, FALLEN, "in"], [TUG + 0.60, dizzy]])
	girl.puppet.weight = 1.0
	girl.position.y = 0.10 * sin(PI * clampf(s / 0.40, 0.0, 1.0))
	girl.face(E.steps(t, [[-9, "panik"], [0.45, "aduh"], [0.75, "panik"], [TUG, "aduh"], [TUG + 0.46, "pusing"]]))
	girl.stars(s > 0.46, t)

	# Bob hangs on with both hands and his heels dug in.
	var haul := _with(STAND, {"pelvis": Vector3(0, 0.44, -0.24), "tilt": Vector3(-0.32 - 0.03 * sin(t * 11.0), 0, 0), "spine": Vector3(0.10, 0, 0), "head": Vector3(0.12, 0, 0.05 * sin(t * 11.0)), "foot_l": Vector3(0.16, 0.06, 0.20), "foot_r": Vector3(-0.16, 0.06, 0.10), "toe_l": Vector3(-0.35, 0.3, 0), "toe_r": Vector3(-0.35, -0.3, 0),
		"hand_l": Vector3(0.045, 0.72, 0.17), "hand_r": Vector3(-0.045, 0.70, 0.21), "elbow_l": Vector3(1, -0.6, 0), "elbow_r": Vector3(-1, -0.6, 0), "fingers_l": Vector3(-0.35, -0.1, 0.9), "fingers_r": Vector3(0.35, -0.1, 0.9), "palm_l": Vector3(-0.9, 0, -0.3), "palm_r": Vector3(0.9, 0, -0.3), "curl_l": 0.95, "curl_r": 0.95, "touch": true})
	var flop := _with(FALLEN, {"tilt": Vector3(-0.42, 0, 0), "head": Vector3(0.25, 0.10, 0)})
	boy.play("idle", 0.2)
	boy.puppet.pose = E.limber(t, [[TUG + 0.04, haul], [TUG + 0.16, _with(haul, {"tilt": Vector3(-0.60, 0, 0), "hand_l": Vector3(0.30, 0.85, 0.20), "hand_r": Vector3(-0.30, 0.85, 0.20), "curl_l": 0.1, "curl_r": 0.1})], [TUG + 0.40, flop, "in"], [2.4, flop]]) if s > 0.0 else haul
	boy.puppet.weight = 1.0
	boy.face(E.steps(t, [[-9, "fokus"], [0.40, "semangat"], [TUG + 0.06, "kaget"], [TUG + 0.42, "aduh"], [TUG + 0.75, "senang"]]))

	# The shirt between them.
	var cloth: MeshInstance3D = things.cloth
	var from := girl.global_transform * girl.skeleton.transform * Vector3(0, 0.79, 0.0)
	if girl.skeleton.is_inside_tree():
		var hips := girl.skeleton.global_transform * girl.skeleton.get_bone_global_pose(girl.skeleton.find_bone("pelvis"))
		from = hips * Vector3(0, 0.12, -0.035)
	var hands: Vector3 = ((boy.hand_at.get("l", boy.position) as Vector3) + (boy.hand_at.get("r", boy.position) as Vector3)) * 0.5 + Vector3(0.05, 0.0, 0)
	var to := hands
	if s > 0.0:  # let go: it flies home with a wobble
		to = hands.lerp(from + Vector3(-0.10, 0, 0), E.span(s, 0.0, 0.10, "in"))
	cloth.visible = s < 0.10
	var along := to - from
	var z := along.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var thin := lerpf(1.0, 0.82, clampf(along.length() - 0.4, 0.0, 1.0))
	cloth.global_transform = Transform3D(Basis(x * thin, z.cross(x) * thin * (1.0 + 0.05 * sin(t * 40.0)), along), from)

	var way := func(when: float) -> Vector3:
		var u: float = (when - TUG + 0.50) / 0.50
		return Vector3(4.6, 1.15, 0.5).lerp(Vector3(girl.position.x + 0.36, 0.98, -0.86) if s < 0.0 else _left.get("spot", Vector3.ZERO), u) + Vector3(0, 0.5 * u * (1.0 - u), 0)
	if s < 0.0:
		things.thrown.visible = t > TUG - 0.50
		things.thrown.transform = Transform3D((Basis(Vector3.UP, t * 17.0) * Basis(Vector3.RIGHT, 0.25)).scaled_local(Vector3.ONE * SIZE), way.call(t))
		_left["spot"] = Vector3(girl.position.x + 0.36, 0.98, -0.86)
		_ribbon("trail", way, t, 0.09, 0.05, 0.30 if t > TUG - 0.42 else 0.0)
	else:
		_ribbon("trail", way, t, 0.0, 0.0, 0.0)
		things.thrown.transform = _thrown(Transform3D(Basis(Vector3.UP, 0.5), _left.get("spot", Vector3(0, 1, -0.86))), Vector3(1.0, 1.9, 0.9), Vector3(0.3, 0.1, -1.0), 13.0, SIZE, s)
	_flash("flash", _left.get("spot", Vector3.ZERO) - Vector3(0.10, 0, 0), s, 1.1)
	for i in 14:  # earth from her feet, going nowhere
		var born := i * 0.10
		_kick_up(i, Vector3(-1.72 + 0.30 * born / TUG + E.keys(born, [[0.0, 0.62], [TUG, 1.20]]), 0, -0.9 + 0.10 * (i % 3 - 1)), t - born, 0.15 if born < TUG else 0.0)
	for i in 8:
		_kick_up(14 + i, Vector3(-1.45 + 0.32 * cos(i * 0.8), 0, -0.9 + 0.26 * sin(i * 0.8)), s - 0.36, 0.26)
	var push: float = E.span(t, 0.0, TUG)
	var after: float = E.span(s, 0.10, 0.60)
	_shoot(Vector3(-0.70, 0.70, 2.15).lerp(Vector3(-0.72, 0.66, 1.75), push).lerp(Vector3(-1.05, 0.52, 1.95), after) + _hand_held(t, 0.005) + Vector3(E.ring(t, TUG, 0.018, 60.0, 9.0), E.ring(t, TUG, 0.014, 52.0, 9.0), 0),
		Vector3(-0.95, 0.74, -0.9).lerp(Vector3(-0.72, 0.74, -0.9), push).lerp(Vector3(-1.28, 0.50, -0.9), after), 42, 2.8, 1.0, lerpf(-2.5, 2.5, push), 0.05)


# ------------------------------------------------------------------ shot 13: two up, one to go

const LAST := 1.86  # when it hits

func set_13() -> void:
	_cast("klimis", Vector3(2.8, 0, 0.06), 180)
	_cast("cepak", Vector3(-3.2, 0, -1.3), -14)
	_three()
	things.green.transform = _flat(Vector3(-0.26, 0.016, 0.30), 200.0, SIZE)
	things.red_grip = _grip("klimis", "red", "l")
	things.blue_grip = _grip("klimis", "blue", "r")
	_blue_sandal("thrown")
	things.throw = _grip("cepak", "thrown")
	_make_puffs(34)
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
	var struck := _with(kneel, {"pelvis": Vector3(0, 0.34, -0.22), "tilt": Vector3(-0.45, 0, 0.25), "spine": Vector3(-0.30, 0, 0), "head": Vector3(-0.35, 0, 0.2), "hand_l": Vector3(0.40, 0.92, 0.16), "hand_r": Vector3(-0.42, 0.86, 0.10), "elbow_l": Vector3(1, -0.3, 0), "elbow_r": Vector3(-1, -0.3, 0), "fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "curl_l": 0.0, "curl_r": 0.0})
	var out := _with(FALLEN, {"pelvis": Vector3(0, 0.115, -0.42), "spine": Vector3(0.10, 0, 0.10 * sin(t * 6.0)), "head": Vector3(0.28 + 0.08 * cos(t * 6.0), 0.50, 0.20 * sin(t * 6.0))})
	boy.puppet.pose = E.limber(t, [[0.42, slide], [0.72, one], [0.86, one], [1.06, both], [1.20, both], [1.40, phew], [1.52, phew], [1.76, reach], [LAST, reach], [LAST + 0.09, struck, "out"], [LAST + 0.20, struck], [LAST + 0.40, out, "in"], [2.8, out]])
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
		_fly("thrown", things.throw, t, 1.34, LAST, spot, 0.12, 17.0)
	else:
		things.throw.on = false
		_ribbon("thrown_trail", func(_t: float) -> Vector3: return Vector3.ZERO, t, 0.0, 0.0, 0.0)
		var s := t - LAST
		things.thrown.transform = _thrown(Transform3D(Basis(Vector3.UP, 0.5), spot), Vector3(-0.7, 1.9, 0.8), Vector3(0.3, 0.1, 1.0), 13.0, SIZE, s)
		things.red.transform = _thrown(red_at, Vector3(-0.8, 1.3, 0.6), Vector3(0.4, 0.2, 1.0), 9.0, SIZE, s - 0.02)
		things.blue.transform = _thrown(blue_at, Vector3(-0.3, 1.6, -0.5), Vector3(-0.6, 0.3, 0.8), 10.0, SIZE, s - 0.02)
	_flash("flash", spot, t - LAST, 1.1)
	_clods("clods", Vector3(0.75, 0, 0.05), t - 0.12, Vector3(-1.2, 0, 0.3))
	for i in 16:  # ploughed up all the way as he slides
		var born := i * 0.045
		_kick_up(i, E.path(born, way) + Vector3(-0.05, 0, 0.12 * (i % 3 - 1)), t - born, 0.24)
	for i in 8:
		_kick_up(16 + i, Vector3(1.10 + 0.30 * cos(i * 0.8), 0, 0.05 + 0.24 * sin(i * 0.8)), t - LAST - 0.36, 0.24)
	var thrower: Actor = actors.cepak
	thrower.clips(t, [[-9.0, "hold", 0.0, 1.0, 0.0], [0.90, "charge", 0.0, 2.6, 0.15], [1.25, "throw", 0.0, 1.0, 0.05], [2.0, "cheer", 0.0, 1.0, 0.2]])
	thrower.face("fokus" if t < 1.25 else "semangat" if t < 2.0 else "senang")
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
	_make_puffs(8)
	_sun_from(Vector3(-0.66, 0.115, -0.74))
	sun.light_energy *= 0.85
	env.volumetric_fog_density = 0.010
	_bounce(0.75, Vector3(-0.1, -0.15, -1.0))


const RINGED := [["ketua", 205.0, 0.0], ["cepak", 122.0, 0.4], ["bob", 308.0, 0.8], ["jambul", 352.0, 0.2], ["kepang", 52.0, 0.6]]

func shot_14(t: float) -> void:
	for one in RINGED:
		var kid: Actor = actors[one[0]]
		var a := deg_to_rad(one[1] + 4.0 * t)
		var far: float = E.keys(t, [[-0.5, 2.45], [2.5, 1.95]])
		var bob := 0.5 + 0.5 * sin(t * 7.0 + one[2] * 5.0)
		kid.position = Vector3(cos(a) * far, 0, -sin(a) * far)
		kid.rotation.y = a + PI
		kid.clips(t, [[-9.0, "ready", one[2], 1.0, 0.0]])
		kid.puppet.pose = {}
		if one[0] in ["ketua", "jambul"]:
			kid.puppet.pose = {"hand_r": Vector3(-0.33, 1.02 + 0.03 * bob, 0.05), "elbow_r": Vector3(-1.0, -0.4, 0), "fingers_r": Vector3(-0.1, 0.85, -0.45), "palm_r": Vector3(0.15, 0.6, 0.8), "curl_r": 0.7}
		kid.face("semangat" if one[0] != "kepang" else "kesal")
	var pant := 0.012 * sin(t * 13.0)
	var ready := _with(STAND, FISTS).merged({"pelvis": Vector3(0, 0.56 + pant * 0.4, -0.06), "tilt": Vector3(0.05, 0, 0), "spine": Vector3(0.10 + pant, 0, 0), "foot_l": Vector3(0.16, 0.05, 0.08), "foot_r": Vector3(-0.16, 0.05, -0.02)}, true)
	var low := _with(ready, {"hand_l": Vector3(0.22, 0.74, 0.22), "hand_r": Vector3(-0.22, 0.72, 0.24), "curl_l": 0.5, "curl_r": 0.5})
	# Eyes left, eyes right; then over the shoulder to each other, and a nod.
	_act("jagoan", E.limber(t, [[0.0, _with(low, {"head": Vector3(0.02, 0.45, 0)})], [0.30, _with(low, {"head": Vector3(0.02, 0.45, 0)})], [0.48, _with(low, {"head": Vector3(0.02, -0.30, 0)})], [0.95, _with(low, {"head": Vector3(0.02, -0.30, 0)})],
		[1.20, _with(low, {"head": Vector3(0.0, 1.05, 0.05), "spine": Vector3(0.05, 0.22, 0)})], [1.50, _with(low, {"head": Vector3(0.0, 1.05, 0.05), "spine": Vector3(0.05, 0.22, 0)})], [1.62, _with(ready, {"head": Vector3(0.24, 1.0, 0.05), "spine": Vector3(0.08, 0.22, 0)})],
		[1.76, _with(ready, {"head": Vector3(-0.02, 1.0, 0.05), "spine": Vector3(0.05, 0.22, 0)})], [2.0, _with(ready, {"head": Vector3(-0.02, 1.0, 0.05), "spine": Vector3(0.05, 0.22, 0)})], [2.20, _with(ready, {"pelvis": Vector3(0, 0.50, -0.08), "spine": Vector3(0.22, 0, 0), "head": Vector3(-0.10, 0, 0), "hand_l": Vector3(0.15, 0.68, 0.28), "hand_r": Vector3(-0.15, 0.65, 0.30)}), "out"]]),
		E.steps(t, [[-9, "panik"], [0.62, "kedip"], [0.70, "biasa"], [1.76, "semangat"]]))
	_act("cepol", E.limber(t, [[0.0, _with(low, {"head": Vector3(0.02, -0.35, 0)})], [0.42, _with(low, {"head": Vector3(0.02, -0.35, 0)})], [0.62, _with(low, {"head": Vector3(0.02, 0.35, 0)})], [1.02, _with(low, {"head": Vector3(0.02, 0.35, 0)})],
		[1.26, _with(low, {"head": Vector3(0.0, -1.05, -0.05), "spine": Vector3(0.05, -0.22, 0)})], [1.66, _with(low, {"head": Vector3(0.0, -1.05, -0.05), "spine": Vector3(0.05, -0.22, 0)})], [1.78, _with(ready, {"head": Vector3(0.24, -1.0, -0.05), "spine": Vector3(0.08, -0.22, 0)})],
		[1.92, _with(ready, {"head": Vector3(-0.02, -1.0, -0.05), "spine": Vector3(0.05, -0.22, 0)})], [2.06, _with(ready, {"head": Vector3(-0.02, -1.0, -0.05), "spine": Vector3(0.05, -0.22, 0)})], [2.26, _with(ready, {"pelvis": Vector3(0, 0.50, -0.08), "spine": Vector3(0.22, 0, 0), "head": Vector3(-0.10, 0, 0), "hand_l": Vector3(0.15, 0.68, 0.28), "hand_r": Vector3(-0.15, 0.65, 0.30)}), "out"]]),
		E.steps(t, [[-9, "panik"], [0.80, "kedip"], [0.88, "biasa"], [1.92, "semangat"]]))
	for i in 8:
		_puff(i, Vector3(1.6 * cos(i * 0.785 + t * 0.1), 0.12, 1.6 * sin(i * 0.785 + t * 0.1)), 0.9, 0.10)
	var round_to: float = E.span(t, -0.4, 2.7)
	var close: float = E.keys(t, [[0.0, 0.0], [0.85, 0.25], [1.35, 1.0], [2.0, 1.0], [2.5, 0.90]])
	var angle := lerpf(-0.75, 0.42, round_to)
	var far := lerpf(3.35, 1.62, close)
	_shoot(Vector3(sin(angle) * far, lerpf(0.42, 0.98, close), cos(angle) * far) + _hand_held(t, 0.005), Vector3(0, lerpf(0.72, 1.04, close), 0), 40, far, 0.7, lerpf(-3.0, 3.0, round_to), 0.07)

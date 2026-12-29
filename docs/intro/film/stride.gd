extends RefCounted
## How each child runs. A round is two steps and covers crew.gd's RUN: the feet
## push off the ground and stay where they push, the hips drop on every landing
## and rise in between, and the arms and shoulders swing against the legs.

const Hand := preload("hand.gd")
## Of one foot through a round, from landing: [when, forward, up, pointed down].
const STEP := [[0.0, 0.26, 0.055, -0.20], [0.08, 0.04, 0.05, 0.0], [0.16, -0.18, 0.075, 0.45], [0.225, -0.35, 0.18, 1.15], [0.38, -0.42, 0.42, 1.75], [0.55, -0.08, 0.43, 1.30], [0.70, 0.28, 0.40, 0.55], [0.86, 0.44, 0.24, 0.0]]
## lean: forward; bounce: of the hips; arms: how far they swing; wide: how far out the
## hands are; twist: of hips and shoulders; knees: how high; sway: side to side; hands: their shape.
const PLAIN := {"lean": 0.26, "bounce": 1.0, "arms": 1.0, "wide": 0.0, "twist": 1.0, "knees": 1.0, "sway": 0.0, "nod": 0.0, "hands": 0.9, "how": "swing"}
const HOW := {
	"jagoan": {"lean": 0.40, "bounce": 0.85, "arms": 1.20, "twist": 1.15, "knees": 1.08},  # low and fast
	"cepol": {"lean": 0.24, "bounce": 1.35, "arms": 1.05, "knees": 1.12, "hands": 0.05},  # light on her feet
	"jilbab": {"lean": 0.16, "bounce": 0.9, "arms": 0.62, "wide": 0.10, "twist": 1.5, "knees": 0.85, "hands": 0.12},
	"lurus": {"lean": 0.12, "bounce": 1.3, "how": "flail", "knees": 1.1, "sway": 0.5, "hands": 0.02},  # for dear life
	"klimis": {"lean": 0.10, "bounce": 1.6, "arms": 1.1, "wide": 0.08, "sway": 1.6, "nod": 1.5, "knees": 1.05, "hands": 0.3},  # all over the place
	"ketua": {"lean": 0.30, "bounce": 1.45, "arms": 1.25, "wide": 0.05, "twist": 1.35, "sway": 0.8, "knees": 0.95},  # heavy
	"cepak": {"lean": 0.36, "arms": 1.3, "twist": 1.2, "knees": 1.15, "hands": 0.0},  # like a sprinter
	"bob": {"lean": 0.22, "bounce": 1.1, "arms": 0.95, "knees": 1.2, "nod": 0.8},
	"kepang": {"lean": 0.30, "bounce": 1.5, "arms": 1.1, "wide": 0.04, "knees": 1.22, "twist": 1.2},  # stamping
	"jambul": {"lean": 0.52, "bounce": 0.6, "how": "ninja", "twist": 0.5, "hands": 0.0},  # arms out behind him
}


## The pose `gone` metres into a run, for `who`; `effort` is 0 for a jog, 1 for all they have.
static func pose(who: String, gone: float, round: float, effort := 1.0) -> Dictionary:
	var how: Dictionary = PLAIN.merged(HOW.get(who, {}), true)
	var p := gone / round
	var left := _foot(p, how, effort)
	var right := _foot(p + 0.5, how, effort)
	var beat := cos(TAU * 2.0 * (p - 0.36))  # up between the steps, down on each
	var swing := cos(TAU * (p - 0.86))  # 1 with the left leg forward
	var lean: float = how.lean * lerpf(0.45, 1.0, effort)
	var sway: float = how.sway * sin(TAU * p + 0.6)
	var up: float = 0.575 + 0.042 * how.bounce * beat * lerpf(0.7, 1.0, effort) - 0.05 * lean
	var out := {"firm": true, "pelvis": Vector3(0.018 * swing + 0.030 * sway, up, 0.0), "tilt": Vector3(lean * 0.55 - 0.05 * beat, -0.24 * swing * how.twist, 0.07 * cos(TAU * (p - 0.10)) + 0.06 * sway),
		"spine": Vector3(lean * 0.65 + 0.06 * beat, 0.52 * swing * how.twist, -0.07 * cos(TAU * (p - 0.10)) - 0.10 * sway),
		"head": Vector3(-lean * 0.95 - 0.07 * beat * (1.0 + how.nod), -0.24 * swing * how.twist, 0.10 * sway),
		"foot_l": Vector3(0.075, left[1], left[0]), "foot_r": Vector3(-0.075, right[1], right[0]), "toe_l": Vector3(left[2], 0.10, 0), "toe_r": Vector3(right[2], -0.10, 0),
		"knee_l": Vector3(0.12, 0.25, 1.0), "knee_r": Vector3(-0.12, 0.25, 1.0),
		"fingers_l": Vector3.ZERO, "fingers_r": Vector3.ZERO, "palm_l": Vector3.ZERO, "palm_r": Vector3.ZERO}
	out.shape_l = Hand.closed(how.hands)
	out.shape_r = out.shape_l
	var rise := up - 0.575
	for side in [1.0, -1.0]:
		var name := "l" if side > 0.0 else "r"
		var w: float = -swing * side * how.arms * lerpf(0.55, 1.0, effort)  # against the leg of its side
		var at := Vector3.ZERO
		var elbow := Vector3(side * 0.7, -0.35, -1.0)
		match how.how:
			"flail":
				var a: float = TAU * p * 1.0 + (0.0 if side > 0.0 else 2.4)
				at = Vector3(side * (0.34 + 0.09 * cos(a)), 1.10 + 0.17 * sin(a), 0.12 + 0.20 * cos(a + 0.7))
				elbow = Vector3(side, -0.4, -0.2)
			"ninja":
				at = Vector3(side * (0.27 + 0.015 * beat), 0.82 + 0.03 * beat + 0.02 * w, -0.40)
				elbow = Vector3(side * 0.5, 0.6, -0.4)
				out["fingers_" + name] = Vector3(side * 0.15, 0.15, -1.0)
				out["palm_" + name] = Vector3(side * 0.2, 0.95, 0.1)
			_:
				var ahead := maxf(w, 0.0)
				var back := maxf(-w, 0.0)
				at = Vector3(side * (0.255 + how.wide - 0.120 * ahead + 0.015 * back), 0.715 + 0.235 * ahead - 0.015 * back, 0.11 + 0.105 * ahead - 0.34 * back)
				elbow = Vector3(side * (0.55 + how.wide * 5.0), -0.55 + 0.80 * back, -1.0 + 0.3 * ahead)
		out["hand_" + name] = at + Vector3(0.02 * sway, rise, lean * 0.42 * (at.y - 0.6))
		out["elbow_" + name] = elbow
	return out


static func _foot(p: float, how: Dictionary, effort: float) -> Array:
	var u := fposmod(p, 1.0)
	var n := STEP.size()
	var i := 0
	while i + 1 < n and u >= STEP[i + 1][0]:
		i += 1
	var out := []
	var from: float = STEP[i][0]
	var to: float = STEP[i + 1][0] if i + 1 < n else 1.0
	var v := (u - from) / (to - from)
	for k in [1, 2, 3]:
		var a: float = STEP[(i - 1 + n) % n][k]
		var b: float = STEP[i][k]
		var c: float = STEP[(i + 1) % n][k]
		var d: float = STEP[(i + 2) % n][k]
		var ta: float = STEP[(i - 1 + n) % n][0] - (1.0 if i == 0 else 0.0)
		var td: float = STEP[(i + 2) % n][0] + (1.0 if i + 2 >= n else 0.0)
		out.append(cubic_interpolate_in_time(b, c, a, d, v * (to - from), to - from, ta - from, td - from))
	var high: float = maxf(0.0, out[1] - 0.12) * (how.knees * lerpf(0.55, 1.0, effort) - 1.0)
	return [out[0], maxf(out[1] + high, 0.045), out[2]]

extends RefCounted
## Timing: values and whole poses that change between marks.

const Hand := preload("hand.gd")


static func span(t: float, a: float, b: float, how := "smooth") -> float:
	return curve(clampf((t - a) / maxf(b - a, 0.0001), 0.0, 1.0), how)


static func curve(u: float, how: String) -> float:
	match how:
		"line": return u
		"out": return 1.0 - pow(1.0 - u, 3.0)
		"in": return u * u * u
		"over": return 1.0 + 2.6 * pow(u - 1.0, 3.0) + 1.6 * pow(u - 1.0, 2.0)
	return u * u * (3.0 - 2.0 * u)


## The value at `t` between marks of [time, value, how it is arrived at].
static func keys(t: float, marks: Array) -> Variant:
	if t <= marks[0][0]:
		return marks[0][1]
	for i in range(1, marks.size()):
		if t < marks[i][0]:
			return mix(marks[i - 1][1], marks[i][1], span(t, marks[i - 1][0], marks[i][0], marks[i][2] if marks[i].size() > 2 else "smooth"))
	return marks[-1][1]


static func mix(a: Variant, b: Variant, u: float) -> Variant:
	if a is Dictionary:
		if a.has("pelvis") or b.has("pelvis") or a.has("curl_l") or a.has("curl_r"):
			a = shaped(a)
			b = shaped(b)
		var out: Dictionary = b.duplicate()
		for key in a:
			out[key] = mix(a[key], b[key], u) if b.has(key) else a[key]
		return out
	return b if a is bool else lerp(a, b, u)


## A pose whose hands are told how far to close, told instead what shape that is.
static func shaped(pose: Dictionary) -> Dictionary:
	if not pose.has("curl_l") and not pose.has("curl_r"):
		return pose
	var out := pose.duplicate()
	for side in ["l", "r"]:
		if out.has("curl_" + side):
			if not out.has("shape_" + side):
				out["shape_" + side] = Hand.closed(out["curl_" + side])
			out.erase("curl_" + side)
	return out


## Straight between marks of [time, value], for a clock that is to stop dead.
static func line(t: float, marks: Array) -> float:
	if t <= marks[0][0]:
		return marks[0][1] + (t - marks[0][0])
	for i in range(1, marks.size()):
		if t < marks[i][0]:
			return lerpf(marks[i - 1][1], marks[i][1], (t - marks[i - 1][0]) / (marks[i][0] - marks[i - 1][0]))
	return marks[-1][1]


## Poses between marks, as a body moves: the head goes first, the hips follow
## and the hands come last.
static func limber(t: float, marks: Array) -> Dictionary:
	var out: Dictionary = keys(t, marks).duplicate()
	var early: Dictionary = keys(t + 0.035, marks)
	var late: Dictionary = keys(t - 0.045, marks)
	for key in out.keys():
		if key == "head" and early.has(key):
			out[key] = early[key]
		elif key.get_slice("_", 0) in ["hand", "elbow", "fingers", "palm", "curl", "shape"] and late.has(key):
			out[key] = late[key]
	return out


## A place on a smooth line through marks of [time, place]; before and after
## them it carries straight on.
static func path(t: float, marks: Array) -> Vector3:
	var n := marks.size()
	var slope := func(i: int) -> Vector3:
		var a: Array = marks[maxi(i - 1, 0)]
		var b: Array = marks[mini(i + 1, n - 1)]
		return (b[1] - a[1]) / (b[0] - a[0])
	if t <= marks[0][0]:
		return marks[0][1] + slope.call(0) * (t - marks[0][0])
	if t >= marks[-1][0]:
		return marks[-1][1] + slope.call(n - 1) * (t - marks[-1][0])
	var i := 0
	while t >= marks[i + 1][0]:
		i += 1
	var long: float = marks[i + 1][0] - marks[i][0]
	var u: float = (t - marks[i][0]) / long
	var u2 := u * u
	var u3 := u2 * u
	return (2.0 * u3 - 3.0 * u2 + 1.0) * marks[i][1] + (u3 - 2.0 * u2 + u) * long * slope.call(i) \
		+ (3.0 * u2 - 2.0 * u3) * marks[i + 1][1] + (u3 - u2) * long * slope.call(i + 1)


## What was last set: marks of [time, value].
static func steps(t: float, marks: Array) -> Variant:
	var out: Variant = marks[0][1]
	for mark in marks:
		if t >= mark[0]:
			out = mark[1]
	return out


## A shake that dies away.
static func ring(t: float, start: float, size: float, speed := 16.0, fade := 4.0) -> float:
	return sin((t - start) * speed) * size * exp(-(t - start) * fade) if t > start else 0.0


## The bounce of someone laughing between two times.
static func giggle(t: float, start: float, stop: float, size: float, speed := 17.0) -> float:
	return absf(sin((t - start) * speed / 2.0)) * size * span(t, start, start + 0.15) * (1.0 - span(t, stop - 0.3, stop))


static func blink(t: float, times: Array, mood: String) -> String:
	for at in times:
		if t >= at and t < at + 0.10:
			return "kedip"
	return mood

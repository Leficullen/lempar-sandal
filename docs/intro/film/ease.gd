extends RefCounted
## Timing: values and whole poses that change between marks.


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
		var out: Dictionary = b.duplicate()
		for key in a:
			out[key] = mix(a[key], b[key], u) if b.has(key) else a[key]
		return out
	return lerp(a, b, u)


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
		if t >= at and t < at + 0.12:
			return "kedip"
	return mood

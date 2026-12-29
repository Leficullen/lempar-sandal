extends SubViewport
## A child's face, drawn afresh for every picture: the same eyes, brows and
## mouths as scripts/face.py paints for the game, but every part moves. A mood
## says where the parts belong, and they go there quickly and a little too far,
## as a face does. The eyes follow whatever they are given to look at.

const LEFT := -0.12
const TOP := 1.34
const WIDE := 0.24
const TALL := 0.30
const NOSE := 1.1255
const LINE := Color(0.09, 0.045, 0.04)
const WHITE := Color(0.99, 0.98, 0.96)
const SHADE := Color(0.46, 0.19, 0.14)
const INSIDE := Color(0.34, 0.08, 0.09)
const PINK := Color(0.95, 0.47, 0.47)
const EYE := Vector2(0.0475, 1.170)
const R := Vector2(0.0285, 0.0270)

## Where everything is on a face at rest. lid: the upper lid's height, slope and
## curve; shut: how a closed lid curves, up for joy; brow: inner end, outer end, arch;
## mouth: half its width, how far open, how far the corners are up, how round on top.
## _r and _l are the child's own right and left.
const REST := {"open_l": 1.0, "open_r": 1.0, "lid_l": Vector3(0.96, 0.10, -0.34), "lid_r": Vector3(0.96, 0.10, -0.34), "under": 0.0, "shut": -0.30, "pupil": 1.0,
	"brow_l": Vector3(1.2080, 1.2140, 0.0050), "brow_r": Vector3(1.2080, 1.2140, 0.0050), "mouth": Vector4(0.0175, 0.0, 0.0034, 0.0), "mouth_at": Vector2(0.0, 1.0945),
	"teeth": 0.0, "grit": 0.0, "wobble": 0.0, "tongue": 0.0, "skew": 0.0, "sweat": 0.0, "tear": 0.0, "anger": 0.0, "gloom": 0.0, "blush": 0.0, "hurt": 0.0, "dizzy": 0.0, "stars": 0.0, "shake": 0.0}
const MOODS := {
	"biasa": {},
	"kedip": {"open_l": 0.0, "open_r": 0.0},
	"semangat": {"lid_l": Vector3(0.66, 0.38, -0.16), "lid_r": Vector3(0.66, 0.38, -0.16), "brow_l": Vector3(1.1905, 1.2270, 0.0), "brow_r": Vector3(1.1905, 1.2270, 0.0), "mouth": Vector4(0.0235, 0.034, 0.0, 0.0), "mouth_at": Vector2(0, 1.107), "teeth": 0.0085, "shake": 0.35},
	"senang": {"open_l": 0.0, "open_r": 0.0, "shut": 0.44, "brow_l": Vector3(1.2150, 1.2130, 0.009), "brow_r": Vector3(1.2150, 1.2130, 0.009), "mouth": Vector4(0.0290, 0.038, 0.004, 0.0), "mouth_at": Vector2(0, 1.106), "teeth": 0.0085, "blush": 0.6, "shake": 0.6},
	"kaget": {"open_l": 1.15, "open_r": 1.15, "lid_l": Vector3(1.22, 0.0, -0.30), "lid_r": Vector3(1.22, 0.0, -0.30), "pupil": 0.62, "brow_l": Vector3(1.2330, 1.2290, 0.008), "brow_r": Vector3(1.2330, 1.2290, 0.008), "mouth": Vector4(0.0125, 0.026, 0.0, 0.006), "mouth_at": Vector2(0, 1.098)},
	"aduh": {"hurt": 1.0, "brow_l": Vector3(1.2240, 1.2020, -0.003), "brow_r": Vector3(1.2240, 1.2020, -0.003), "mouth": Vector4(0.028, 0.030, -0.004, 0.002), "mouth_at": Vector2(0, 1.102), "teeth": 0.007, "wobble": 0.0022, "tear": 1.0},
	"sedih": {"lid_l": Vector3(0.60, -0.30, -0.14), "lid_r": Vector3(0.60, -0.30, -0.14), "brow_l": Vector3(1.2250, 1.1990, 0.0), "brow_r": Vector3(1.2250, 1.1990, 0.0), "mouth": Vector4(0.0185, 0.0, -0.0075, 0.0), "tear": 1.0},
	"melet": {"open_l": 0.0, "shut": 0.44, "brow_l": Vector3(1.2020, 1.2060, 0.004), "brow_r": Vector3(1.2200, 1.2280, 0.009), "mouth": Vector4(0.030, 0.0, 0.009, 0.0), "tongue": 1.0, "blush": 0.4},
	"fokus": {"open_l": 0.42, "lid_l": Vector3(0.55, 0.28, -0.12), "lid_r": Vector3(0.62, 0.30, -0.12), "under": 0.18, "brow_l": Vector3(1.1950, 1.2080, 0.0), "brow_r": Vector3(1.1980, 1.2230, 0.004), "mouth": Vector4(0.020, 0.0, 0.001, 0.0), "skew": 0.0028},
	"panik": {"open_l": 1.2, "open_r": 1.2, "lid_l": Vector3(1.30, 0.0, -0.30), "lid_r": Vector3(1.30, 0.0, -0.30), "pupil": 0.42, "brow_l": Vector3(1.2370, 1.2100, -0.002), "brow_r": Vector3(1.2370, 1.2100, -0.002), "mouth": Vector4(0.029, 0.032, -0.003, 0.004), "mouth_at": Vector2(0, 1.103), "teeth": 0.006, "wobble": 0.0032, "sweat": 1.0, "gloom": 0.8, "shake": 1.0},
	"kesal": {"lid_l": Vector3(0.34, 0.34, 0.0), "lid_r": Vector3(0.34, 0.34, 0.0), "brow_l": Vector3(1.1950, 1.2220, -0.002), "brow_r": Vector3(1.1950, 1.2220, -0.002), "mouth": Vector4(0.0145, 0.0, -0.0070, 0.0), "anger": 1.0, "blush": 0.7},
	"juara": {"lid_l": Vector3(1.14, 0.0, -0.32), "lid_r": Vector3(1.14, 0.0, -0.32), "pupil": 1.14, "stars": 1.0, "brow_l": Vector3(1.2250, 1.2220, 0.010), "brow_r": Vector3(1.2250, 1.2220, 0.010), "mouth": Vector4(0.035, 0.044, 0.004, 0.0), "mouth_at": Vector2(0, 1.110), "teeth": 0.0095, "blush": 0.9, "shake": 0.4},
	"pusing": {"dizzy": 1.0, "brow_l": Vector3(1.2180, 1.2060, 0.003), "brow_r": Vector3(1.2260, 1.2120, 0.003), "mouth": Vector4(0.026, 0.006, 0.0, 0.0), "wobble": 0.0040, "skew": 0.002},
	# Only in the film.
	"garang": {"lid_l": Vector3(0.52, 0.46, -0.12), "lid_r": Vector3(0.52, 0.46, -0.12), "under": 0.16, "pupil": 0.86, "brow_l": Vector3(1.1835, 1.2300, -0.002), "brow_r": Vector3(1.1835, 1.2300, -0.002), "mouth": Vector4(0.033, 0.052, -0.002, 0.003), "mouth_at": Vector2(0, 1.1115), "teeth": 0.010, "shake": 1.0},
	"gigit": {"lid_l": Vector3(0.50, 0.42, -0.12), "lid_r": Vector3(0.50, 0.42, -0.12), "under": 0.22, "pupil": 0.82, "brow_l": Vector3(1.1850, 1.2270, 0.0), "brow_r": Vector3(1.1850, 1.2270, 0.0), "mouth": Vector4(0.030, 0.019, 0.001, 0.0), "mouth_at": Vector2(0, 1.1000), "grit": 1.0, "sweat": 0.7, "shake": 0.5},
	"yakin": {"lid_l": Vector3(0.52, 0.22, -0.14), "lid_r": Vector3(0.58, 0.26, -0.14), "under": 0.10, "brow_l": Vector3(1.1960, 1.2120, 0.002), "brow_r": Vector3(1.2060, 1.2300, 0.008), "mouth": Vector4(0.024, 0.0, 0.0040, 0.0), "skew": 0.0060},
	"ngeri": {"open_l": 1.2, "open_r": 1.2, "lid_l": Vector3(1.30, 0.0, -0.30), "lid_r": Vector3(1.30, 0.0, -0.30), "pupil": 0.34, "brow_l": Vector3(1.2390, 1.2140, -0.001), "brow_r": Vector3(1.2390, 1.2140, -0.001), "mouth": Vector4(0.019, 0.058, -0.002, 0.007), "mouth_at": Vector2(0, 1.106), "teeth": 0.006, "gloom": 1.0, "sweat": 1.0, "shake": 0.8},
	"lega": {"lid_l": Vector3(0.62, -0.10, -0.24), "lid_r": Vector3(0.62, -0.10, -0.24), "brow_l": Vector3(1.2200, 1.2080, 0.004), "brow_r": Vector3(1.2200, 1.2080, 0.004), "mouth": Vector4(0.022, 0.012, 0.006, 0.0), "mouth_at": Vector2(0, 1.098), "teeth": 0.005, "sweat": 0.8, "blush": 0.4},
}

var girl := false
var plaster := false
var mood := ""
var look := Vector2.ZERO  # X to the picture's right, Y up: 1 is as far as an eye goes
var clock := 0.0
var own := 0.0  # so that no two blink together

var _is := REST.duplicate()
var _going := {}
var _look := Vector2.ZERO
var _page := Node2D.new()


func _init(is_girl: bool, seed: float) -> void:
	girl = is_girl
	plaster = not is_girl
	own = seed
	size = Vector2i(512, 640)
	transparent_bg = true
	disable_3d = true
	msaa_2d = Viewport.MSAA_8X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_page)
	_page.draw.connect(_paint)
	for key in REST:
		_going[key] = REST[key] * 0.0


## Drawn no finer than it is seen: `across` is how many pixels the face covers.
func fit(across: float) -> void:
	var wide := 96
	while wide < 1024 and wide < across:
		wide *= 2
	if size.x != wide:
		size = Vector2i(wide, wide * 5 / 4)
		_page.scale = Vector2.ONE * wide / 512.0  # at once, where a new drawing comes a picture late


## `dt` seconds on. Parts are drawn to where the mood has them, like a stiff spring.
func step(dt: float) -> void:
	clock += dt
	var to: Dictionary = REST.merged(MOODS[mood if mood else "biasa"], true)
	var first := clock <= dt * 1.5
	for key in REST:
		if first:
			_is[key] = to[key]
			continue
		var parts := maxi(4, ceili(dt * 240.0))  # any longer and the spring runs wild
		for i in parts:
			_going[key] += ((to[key] - _is[key]) * 1500.0 - _going[key] * 52.0) * (dt / parts)
			_is[key] += _going[key] * (dt / parts)
	_look += (look.limit_length(1.0) - _look) * (1.0 - exp(-dt * 26.0))
	_page.queue_redraw()


func _at(x: float, z: float) -> Vector2:
	return Vector2((x - LEFT) / WIDE * 512.0, (TOP - z) / TALL * 640.0)


func _shape(points: PackedVector2Array, color: Color) -> void:
	var out := PackedVector2Array()
	for p in points:
		out.append(_at(p.x, p.y))
	if out.size() > 2 and not Geometry2D.triangulate_polygon(out).is_empty():
		_page.draw_colored_polygon(out, color)


## A line whose thickness varies.
func _stroke(points: Array, widths: Callable, color: Color) -> void:
	var n := points.size()
	for i in n - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var wa: float = widths.call(float(i) / (n - 1)) / 2.0
		var wb: float = widths.call(float(i + 1) / (n - 1)) / 2.0
		var side := (b - a).orthogonal().normalized()
		_shape(PackedVector2Array([a + side * wa, b + side * wb, b - side * wb, a - side * wa]), color)
		if color.a == 1.0:
			_disc(a, Vector2(wa, wa), color, 10)
			if i == n - 2:
				_disc(b, Vector2(wb, wb), color, 10)


func _ring(at: Vector2, r: Vector2, n := 36) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(at + Vector2(cos(i * TAU / n), sin(i * TAU / n)) * r)
	return out


func _disc(at: Vector2, r: Vector2, color: Color, n := 36) -> void:
	if r.x > 0.0001 and r.y > 0.0001:
		_shape(_ring(at, r, n), color)


## Only the part of `shape` that lies in `frame`.
func _within(shape: PackedVector2Array, frame: PackedVector2Array, color: Color) -> void:
	for piece in Geometry2D.intersect_polygons(_fine(shape), _fine(frame)):
		var out := PackedVector2Array()
		for p in piece:
			out.append(p / 1000.0)
		_shape(out, color)


static func _fine(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(p * 1000.0)
	return out


func _paint() -> void:
	var f := _is
	var beat := fposmod(clock + own * 2.9, 2.3 + own)
	var blink := 1.0
	if beat < 0.14 and f.open_l > 0.5 and f.pupil > 0.7:
		blink = absf(beat - 0.07) / 0.07
	for side in [1.0, -1.0]:
		_eye(side, blink)
	_nose()
	_mouth()
	_marks()
	if plaster:
		for one in [[0.012, 0.0052, Color(0.93, 0.76, 0.55)], [0.0048, 0.0052, Color(0.85, 0.64, 0.44)]]:
			var out := PackedVector2Array()
			for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				out.append(Vector2(-0.057, 1.114) + (corner * Vector2(one[0], one[1])).rotated(0.5))
			_shape(out, one[2])


func _eye(side: float, blink: float) -> void:
	var f := _is
	var own_side := "_l" if side > 0.0 else "_r"
	var middle := Vector2(side * EYE.x, EYE.y)
	var at := func(u: float, v: float) -> Vector2: return middle + Vector2(side * u * R.x, v * R.y)
	var brow: Vector3 = f["brow" + own_side]
	var arc := []
	for i in 17:
		var u := i / 16.0
		arc.append(Vector2(side * (0.014 + 0.068 * u), lerpf(brow.x, brow.y, u) + brow.z * sin(PI * u)))
	var thick := 0.0052 if girl else 0.0096
	if girl or f.blush > 0.02:
		_disc(Vector2(side * 0.061, 1.126), Vector2(0.021, 0.011), Color(0.93, 0.36, 0.30, (0.18 if girl else 0.0) + 0.26 * clampf(f.blush, 0.0, 1.2)))
	if f.dizzy > 0.5:
		_disc(middle, R * 1.05, LINE)
		_disc(middle, R * 0.92, WHITE)
		var coil := []
		for i in 90:
			var u := i / 89.0
			coil.append(middle + Vector2(side * cos(u * 17.0 - clock * 9.0), sin(u * 17.0 - clock * 9.0)) * R * 0.80 * u)
		_stroke(coil, func(_u: float) -> float: return 0.0040, LINE)
	elif f.hurt > 0.5:
		_stroke([at.call(0.85, 0.66), at.call(-0.55, -0.02), at.call(0.85, -0.70)], func(u: float) -> float: return 0.0060 + 0.0034 * (1.0 - absf(u * 2.0 - 1.0)), LINE)
	else:
		var open: float = clampf(f["open" + own_side], 0.0, 1.3) * blink
		var lid: Vector3 = f["lid" + own_side]
		var closed := func(u: float) -> float: return -0.10 + f.shut * (1.0 - u * u)
		var top := func(u: float) -> float: return lerpf(closed.call(u), lid.x + lid.y * u + lid.z * u * u, minf(open, 1.0))
		var low := func(u: float) -> float: return lerpf(closed.call(u), -(0.90 - 0.45 * u * u) + f.under * (1.0 - u * u) * 1.4, minf(open, 1.0))
		if open < 0.14:
			var line := []
			for i in 25:
				line.append(at.call(i / 12.0 - 1.0, closed.call(i / 12.0 - 1.0)))
			_stroke(line, func(u: float) -> float: return 0.0038 + 0.0040 * (1.0 - absf(u * 2.0 - 1.0)), LINE)
		else:
			var white := PackedVector2Array()
			var lower := []
			for i in 33:
				var u := i / 16.0 - 1.0
				var round: float = 1.06 * pow(maxf(0.0, 1.0 - pow(absf(u), 3.0)), 1.0 / 3.0)
				var hi: float = minf(top.call(u), maxf(round, 0.0) * maxf(1.0, lid.x))
				var lo: float = maxf(low.call(u), -round)
				white.append(at.call(u, maxf(hi, lo)))
				lower.append(at.call(u, lo - (0.0 if i in [0, 32] else 0.001)))
			lower.reverse()
			white.append_array(PackedVector2Array(lower))
			_shape(white, WHITE)
			var iris := middle + Vector2(-side * 0.0016 + _look.x * 0.0095, -0.0015 + _look.y * 0.0075)
			var r: Vector2 = Vector2(0.0172, 0.0222) * f.pupil
			_within(_ring(iris, r), white, Color(0.11, 0.05, 0.035))
			_within(_ring(iris, r * Vector2(0.80, 0.82)), white, Color(0.34, 0.18, 0.12))
			_within(_ring(iris - Vector2(0, r.y * 0.34), r * Vector2(0.66, 0.46)), white, Color(0.62, 0.40, 0.24))
			_within(_ring(iris + Vector2(0, r.y * 0.04), r * Vector2(0.38, 0.42)), white, Color(0.05, 0.02, 0.015))
			var shine: float = clampf(f.pupil, 0.6, 1.2)
			if f.stars > 0.4:
				for one in [[Vector2(-0.0045, 0.0050), 0.0150], [Vector2(0.0085, -0.0095), 0.0085]]:
					var star := PackedVector2Array()
					for i in 8:
						star.append(iris + one[0] + Vector2(sin(i * TAU / 8.0), cos(i * TAU / 8.0) * 1.15) * one[1] * (1.0 if i % 2 == 0 else 0.30))
					_within(star, white, Color(1.0, 0.97, 0.62))
			else:
				_within(_ring(iris + Vector2(-0.0062, 0.0072) * shine, Vector2(0.0056, 0.0064) * shine), white, Color.WHITE)
				_within(_ring(iris + Vector2(0.0062, -0.0085) * shine, Vector2(0.0024, 0.0028) * shine), white, Color.WHITE)
			# The lid's shadow, then the lid.
			var shadow := PackedVector2Array()
			for i in 17:
				shadow.append(at.call(i / 8.0 - 1.0, top.call(i / 8.0 - 1.0) + 0.1))
			for i in 17:
				shadow.append(at.call(1.0 - i / 8.0, top.call(1.0 - i / 8.0) - 0.20))
			_within(shadow, white, Color(0.30, 0.22, 0.34, 0.34))
			var line := []
			for i in 25:
				line.append(at.call(i / 12.0 - 1.0, top.call(i / 12.0 - 1.0)))
			_stroke(line, func(u: float) -> float: return (0.0040 + 0.0048 * u) * (1.15 if girl else 1.0), LINE)
			_stroke([line[-1], at.call(1.20, top.call(1.0) - 0.20)], func(u: float) -> float: return lerpf(0.0060, 0.0012, u), LINE)
			var under := []
			for i in 9:
				under.append(at.call(0.05 + 0.87 * i / 8.0, low.call(0.05 + 0.87 * i / 8.0)))
			_stroke(under, func(_u: float) -> float: return 0.0018, LINE)
			var fold := []
			for i in 11:
				var u := -0.30 + 1.02 * i / 10.0
				fold.append(at.call(u, top.call(u) + 0.34))
			_stroke(fold, func(_u: float) -> float: return 0.0012, Color(SHADE, 0.7))
		if girl and f.shut < 0.2 or girl and open >= 0.14:
			for one in [[0.74, 0.40, 0.24], [0.94, 0.42, 0.02]]:
				var root_at: float = top.call(one[0])
				_stroke([at.call(one[0], root_at), at.call(one[0] + one[1], root_at + (one[2] if open > 0.14 else -0.15))], func(u: float) -> float: return lerpf(0.0050, 0.0008, u), LINE)
	_stroke(arc, func(u: float) -> float: return thick * (1.0 - 0.72 * u), LINE)
	if brow.x < 1.193:
		_stroke([Vector2(side * 0.006, 1.200), Vector2(side * 0.010, 1.186)], func(u: float) -> float: return lerpf(0.0018, 0.0008, u), Color(SHADE, 0.9))


func _nose() -> void:
	_shape(PackedVector2Array([Vector2(0.0, NOSE + 0.013), Vector2(0.0105, NOSE - 0.0035), Vector2(0.0, NOSE - 0.008)]), Color(SHADE, 0.50))
	_stroke([Vector2(-0.0028, NOSE - 0.0065), Vector2(0.0040, NOSE - 0.0075)], func(_u: float) -> float: return 0.0015, Color(LINE, 0.75))


func _mouth() -> void:
	var f := _is
	var m: Vector4 = f.mouth
	var at: Vector2 = f.mouth_at
	var wide := maxf(m.x, 0.006)
	var deep: float = maxf(m.y, 0.0) * (1.0 + 0.14 * f.shake * sin(clock * 31.0 + own * 9.0))
	var wave := func(x: float) -> float: return f.wobble * sin(x * 11.0 + clock * 23.0)
	var upper := func(x: float) -> float: return at.y + m.z * x * x + m.w * (1.0 - x * x) + f.skew * x + wave.call(x)
	if deep < 0.004:
		var line := []
		for i in 25:
			var x := i / 12.0 - 1.0
			line.append(Vector2(at.x + x * wide, upper.call(x)))
		_stroke(line, func(u: float) -> float: return 0.0014 + 0.0030 * (1.0 - pow(u * 2.0 - 1.0, 2.0)), Color(0.42, 0.12, 0.12) if girl and f.tongue < 0.5 else LINE)
		if f.tongue > 0.05:
			var long: float = 0.029 * f.tongue
			for one in [[0.0026, LINE], [0.0, PINK]]:
				var out := PackedVector2Array([Vector2(0.008 - 0.015 - one[0], 1.0955), Vector2(0.008 + 0.015 + one[0], 1.0955)])
				for i in 13:
					var a: float = -PI * i / 12.0
					out.append(Vector2(0.008 + cos(a) * (0.015 + one[0]), 1.0955 - long + 0.012 + sin(a) * (0.012 + one[0])))
				_shape(out, one[1])
			_stroke([Vector2(0.008, 1.093), Vector2(0.008, 1.0955 - long * 0.8)], func(_u: float) -> float: return 0.0018, Color(0.74, 0.24, 0.27))
			_stroke(line, func(u: float) -> float: return 0.0020 + 0.0030 * (1.0 - pow(u * 2.0 - 1.0, 2.0)), LINE)
		elif f.tongue < 0.05:
			_stroke([Vector2(at.x - 0.006, at.y - 0.010), Vector2(at.x + 0.006, at.y - 0.010)], func(_u: float) -> float: return 0.0014, Color(SHADE, 0.5))
		return
	var shape := func(grow: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in 25:
			var x := i / 12.0 - 1.0
			out.append(Vector2(at.x + x * (wide + grow), upper.call(x) + grow))
		for i in 25:
			var x := 1.0 - i / 12.0
			out.append(Vector2(at.x + x * (wide + grow), upper.call(x) - (deep + grow) * (1.0 - pow(absf(x), 2.3)) - 0.0002))
		return out
	_shape(shape.call(0.0026), LINE)
	var hole: PackedVector2Array = shape.call(0.0)
	_shape(hole, INSIDE)
	if f.grit > 0.3:
		_shape(hole, WHITE)
		for i in range(-3, 4):
			_within(PackedVector2Array([Vector2(at.x + i * wide * 0.27 - 0.0005, at.y + 0.02), Vector2(at.x + i * wide * 0.27 + 0.0005, at.y + 0.02), Vector2(at.x + i * wide * 0.27 + 0.0005, at.y - 0.06), Vector2(at.x + i * wide * 0.27 - 0.0005, at.y - 0.06)]), hole, Color(LINE, 0.75))
		_within(PackedVector2Array([Vector2(at.x - 0.05, at.y - deep * 0.46), Vector2(at.x + 0.05, at.y - deep * 0.46), Vector2(at.x + 0.05, at.y - deep * 0.46 - 0.0014), Vector2(at.x - 0.05, at.y - deep * 0.46 - 0.0014)]), hole, LINE)
		return
	_within(_ring(Vector2(at.x, at.y - deep), Vector2(wide * 0.66, deep * 0.44)), hole, Color(0.91, 0.45, 0.43))
	if f.teeth > 0.001:
		var teeth := PackedVector2Array()
		for i in 13:
			var x := i / 6.0 - 1.0
			teeth.append(Vector2(at.x + x * wide, upper.call(x) + 0.002))
		for i in 13:
			var x := 1.0 - i / 6.0
			teeth.append(Vector2(at.x + x * wide, upper.call(x) - f.teeth))
		_within(teeth, hole, WHITE)
	if f.shake > 0.8:  # lower teeth as well, roaring
		_within(PackedVector2Array([Vector2(at.x - wide * 0.55, at.y - deep * 0.90), Vector2(at.x + wide * 0.55, at.y - deep * 0.90), Vector2(at.x + wide * 0.55, at.y - deep * 1.1), Vector2(at.x - wide * 0.55, at.y - deep * 1.1)]), hole, WHITE)


func _drop(at: Vector2, r: float) -> void:
	for one in [[0.0022, Color(0.20, 0.42, 0.70)], [0.0, Color(0.72, 0.90, 1.0)]]:
		var out := PackedVector2Array([at + Vector2(0, 2.4 * r + 1.6 * one[0])])
		for i in 15:
			var a := PI * 0.12 - i * PI * 1.24 / 14.0
			out.append(at + Vector2(cos(a), sin(a)) * (r + one[0]))
		_shape(out, one[1])
	_disc(at + Vector2(-r * 0.35, 0.0), Vector2(r * 0.25, r * 0.35), Color.WHITE)


func _marks() -> void:
	var f := _is
	if f.gloom > 0.05:  # the colour draining from the face
		for k in range(-4, 5):
			_stroke([Vector2(k * 0.0105, 1.268), Vector2(k * 0.0105, 1.268 - (0.034 + 0.006 * (k % 2)) * f.gloom)], func(u: float) -> float: return lerpf(0.0030, 0.0008, u), Color(0.24, 0.24, 0.50, 0.75))
	if f.sweat > 0.1:
		var slip := fposmod(clock * 0.55 + own, 1.0) * 0.022
		_drop(Vector2(0.081, 1.190 - slip), 0.0112 * f.sweat)
		_drop(Vector2(-0.080, 1.142 - slip * 0.6), 0.0070 * f.sweat)
	if f.tear > 0.1:
		var fall := fposmod(clock * 1.3 + own, 1.0) * 0.016
		for x in [0.074, -0.074]:
			_drop(Vector2(x, 1.146 - fall), 0.0062 * f.tear)
	if f.anger > 0.1:
		var big: float = f.anger * (1.0 + 0.12 * sin(clock * 14.0))
		for q in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var pts := []
			for p in [Vector2(0.0045, 0.0165), Vector2(0.0058, 0.0072), Vector2(0.0165, 0.0048)]:
				pts.append(Vector2(0.052, 1.250) + q * p * big)
			_stroke(pts, func(_u: float) -> float: return 0.0052 * big, Color(0.86, 0.08, 0.08))

extends RefCounted
## Every prop, built from MeshKit shapes. Each is placed at the kits' transform,
## standing on the ground at the origin and facing +Z unless noted. "s" takes
## solid parts (outlined), "l" takes leaves and cloth (no outline, can sway).

const MeshKit := preload("res://scripts/art/meshkit.gd")

const WOOD := Color("9b6b3f")
const WOOD_DARK := Color("6d4528")
const BAMBOO := Color("c9a85c")
const BAMBOO_DARK := Color("9a7a38")
const GREENS := [Color("3f7a2e"), Color("54933a"), Color("72ac42"), Color("2f6128")]
const RED := Color("d5352c")
const WHITE := Color("f7f3e8")


# --- sandals -----------------------------------------------------------------

## A sandal jepit along +X, 0.46 long, centred on its sole, toe turned up a
## little.
static func sandal(parent: Node, top: Color, sole: Color, strap: Color) -> MeshInstance3D:
	var k := MeshKit.new()
	# x, half width: round heel, narrow waist, broad ball, round toe.
	var shape := [Vector2(-0.23, 0.012), Vector2(-0.222, 0.042), Vector2(-0.198, 0.061), Vector2(-0.16, 0.07),
		Vector2(-0.10, 0.068), Vector2(-0.03, 0.059), Vector2(0.04, 0.071), Vector2(0.11, 0.085),
		Vector2(0.165, 0.083), Vector2(0.205, 0.065), Vector2(0.224, 0.04), Vector2(0.23, 0.012)]
	var outline := []
	for p in shape:
		outline.append(Vector2(p.x, p.y))
	for i in range(shape.size() - 1, -1, -1):
		outline.append(Vector2(shape[i].x, -shape[i].y))
	# inset, height, colour, how far the normal tips upward
	var layers := [[0.0, -0.022, sole.darkened(0.35), -1.0], [0.85, -0.022, sole.darkened(0.35), -0.9],
		[0.98, -0.018, sole, -0.5], [1.0, -0.01, sole, 0.0], [0.99, -0.001, sole, 0.0],
		[0.99, -0.001, top.darkened(0.12), 0.0], [1.0, 0.008, top.darkened(0.08), 0.0],
		[0.98, 0.016, top, 0.45], [0.93, 0.021, top, 0.9], [0.6, 0.021, top, 1.0], [0.0, 0.021, top, 1.0]]
	var points := []
	var normals := []
	var colors := []
	for layer in layers:
		var row := PackedVector3Array()
		var row_n := PackedVector3Array()
		for i in outline.size():
			var p: Vector2 = outline[i]
			var tangent: Vector2 = outline[(i + 1) % outline.size()] - outline[i - 1]
			var out := Vector2(-tangent.y, tangent.x).normalized()
			if out.dot(p - Vector2(p.x * 0.7, 0)) < 0.0:
				out = -out
			var x: float = p.x * layer[0]
			row.append(Vector3(x, layer[1] + _toe_rise(x), p.y * layer[0]))
			row_n.append(Vector3(out.x * (1.0 - absf(layer[3])), layer[3], out.y * (1.0 - absf(layer[3]))).normalized())
		points.append(row)
		normals.append(row_n)
		colors.append(layer[2])
	k.grid(points, normals, colors)
	# Where heel and toes have worn the foam.
	k.blob(Vector3(-0.145, 0.02, 0), Vector3(0.048, 0.004, 0.04), top.darkened(0.06))
	k.blob(Vector3(0.05, 0.02, 0.005), Vector3(0.05, 0.004, 0.047), top.darkened(0.04))
	var post := Vector3(0.122, 0.022, 0)
	k.rod(post, post + Vector3(0, 0.034, 0), 0.009, strap)
	for side in [-1.0, 1.0]:
		var path := []
		var radii := []
		var a := post + Vector3(0, 0.036, 0)
		var b := Vector3(0.066, 0.078, side * 0.05)
		var c := Vector3(-0.014, 0.018, side * 0.062)
		for i in 9:
			var t := i / 8.0
			path.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
			radii.append(0.009 + 0.005 * sin(PI * t))
		k.tube(path, radii, strap, 8)
	k.blob(post + Vector3(0, 0.038, 0), Vector3(0.014, 0.009, 0.014), strap)
	return k.node(parent, 0.004)


## How far the sole curls up toward the toe.
static func _toe_rise(x: float) -> float:
	return 0.016 * pow(clampf((x - 0.08) / 0.15, 0.0, 1.0), 2.0)


# --- plants ------------------------------------------------------------------

static func _leaf_cluster(l: MeshKit, center: Vector3, radius: float, count: int, rng: RandomNumberGenerator,
		length: float, width: float, color: Color) -> void:
	for i in count:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.55, 1), rng.randf_range(-1, 1)).normalized()
		var side := d.cross(Vector3.UP).normalized()
		var along := (d + side * rng.randf_range(-0.6, 0.6) - Vector3.UP * 0.35).normalized()
		l.leaf(center + d * radius, along, d + Vector3.UP, length * rng.randf_range(0.8, 1.25), width, color, 0.2, 0.12)


## A cheap tree for behind the wall: a few round crowns with some leaves.
static func far_tree(s, l) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	s.tube([Vector3(0, 0, 0), Vector3(0.02, 1.1, 0), Vector3(-0.03, 2.0, 0)], [0.24, 0.17, 0.11], Color("7a5537"), 7)
	var greens := [Color("3f7a2e"), Color("54933a"), Color("2f6128")]
	var crowns := [[Vector3(0, 2.7, 0), 0.95], [Vector3(-0.7, 2.25, 0.2), 0.62], [Vector3(0.68, 2.35, -0.1), 0.66],
		[Vector3(0.1, 2.2, 0.62), 0.55]]
	for i in crowns.size():
		var r: float = crowns[i][1]
		s.blob(crowns[i][0], Vector3(r, r * 0.82, r), greens[i % 3], 0.26, 12, 8)
		_leaf_cluster(l, crowns[i][0], r * 0.84, int(50 * r), rng, 0.3, 0.12, greens[(i + 1) % 3])


## Mango tree; its roots spread to the 0.8 m the game treats as solid.
static func mango_tree(s: MeshKit, l: MeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var bark := Color("7a5537")
	s.tube([Vector3(0, 0, 0), Vector3(0.04, 0.25, 0), Vector3(0.02, 0.9, 0.03), Vector3(-0.05, 1.6, 0),
		Vector3(0.02, 2.2, -0.02)], [0.42, 0.25, 0.2, 0.17, 0.11], bark, 10)
	for i in 6:  # roots
		var a := TAU * i / 6.0 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		s.tube([out * 0.15 + Vector3(0, 0.3, 0), out * 0.45 + Vector3(0, 0.07, 0), out * 0.76],
			[0.15, 0.1, 0.02], bark, 7)
	for branch in [[Vector3(-0.03, 1.45, 0), Vector3(-0.75, 2.35, 0.15)], [Vector3(0, 1.6, 0), Vector3(0.7, 2.4, 0.25)],
			[Vector3(0, 1.8, 0), Vector3(0.1, 2.55, -0.7)]]:
		var mid: Vector3 = (branch[0] + branch[1]) / 2.0 + Vector3(0, 0.12, 0)
		s.tube([branch[0], mid, branch[1]], [0.12, 0.085, 0.05], bark, 8)
	var crowns := [[Vector3(0, 3.15, 0), 0.72], [Vector3(-0.78, 2.6, 0.15), 0.55], [Vector3(0.76, 2.66, 0.28), 0.56],
		[Vector3(0.1, 2.72, -0.75), 0.56], [Vector3(-0.12, 2.6, 0.72), 0.5], [Vector3(0.58, 3.02, -0.38), 0.45],
		[Vector3(-0.55, 3.0, -0.4), 0.46]]
	for i in crowns.size():
		var c: Vector3 = crowns[i][0]
		var r: float = crowns[i][1]
		l.blob(c, Vector3(r, r * 0.8, r) * 0.86, GREENS[3 if i % 3 == 1 else 0], 0.18, 16, 10)
		_leaf_cluster(l, c, r * 0.74, 46, rng, 0.34, 0.13, GREENS[i % 3])
	for spot in [Vector3(-0.95, 2.15, 0.35), Vector3(-0.8, 2.08, 0.5), Vector3(0.95, 2.18, 0.5),
			Vector3(0.45, 2.22, 0.85), Vector3(-0.2, 2.1, 0.95)]:
		s.rod(spot + Vector3(0, 0.08, 0), spot + Vector3(0, 0.32, 0), 0.008, GREENS[3], 5)
		s.blob(spot, Vector3(0.075, 0.105, 0.07), Color("c4c43a"), 0.0, 10, 8)


## A clump of bamboo about 5 m tall.
static func bamboo(s: MeshKit, l: MeshKit, seed_value: int, bunches := 15, rows := 5, sides := 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for culm in 8:
		var base := Vector3(rng.randf_range(-0.55, 0.55), 0, rng.randf_range(-0.55, 0.55))
		var height := rng.randf_range(3.6, 5.6)
		var lean := Vector3(base.x, 0, base.z) * rng.randf_range(0.3, 0.9)
		var color: Color = [Color("7fa03c"), Color("93ab42"), Color("66892f"), Color("a8a548")][culm % 4]
		var at := func(t: float) -> Vector3:
			return base + Vector3(0, height * t, 0) + lean * t * t
		var path := []
		var radii := []
		var steps := 8 if sides > 5 else 4
		for i in steps + 1:
			path.append(at.call(i / float(steps)))
			radii.append(lerpf(0.065, 0.03, i / float(steps)))
		s.tube(path, radii, color, sides)
		var t := 0.09
		while t < 0.96:  # joints
			var p: Vector3 = at.call(t)
			var up: Vector3 = (at.call(t + 0.02) - p).normalized()
			var r := lerpf(0.065, 0.03, t)
			s.tube([p - up * 0.012, p + up * 0.012], [r * 1.22, r * 1.22], color.darkened(0.3), sides, [], false)
			t += 0.11 if sides > 4 else 0.22  # half the joints where none can be counted
		for i in bunches:
			var from: Vector3 = at.call(rng.randf_range(0.3, 1.0))
			var a := rng.randf() * TAU
			for k in 5:
				var dir := Vector3(cos(a + k * 0.5 - 1.0), rng.randf_range(-0.35, 0.35), sin(a + k * 0.5 - 1.0))
				l.leaf(from, dir, Vector3.UP, rng.randf_range(0.45, 0.75), 0.095, GREENS[rng.randi() % 4], 0.3, 0.2, 0.25, rows)


## A banana plant about 2.4 m tall.
static func banana(s: MeshKit, l: MeshKit, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	s.tube([Vector3.ZERO, Vector3(0.03, 0.7, 0), Vector3(0, 1.45, 0.02)], [0.17, 0.12, 0.09], Color("8a9a48"), 10)
	s.tube([Vector3.ZERO, Vector3(0, 0.55, 0)], [0.185, 0.14], Color("8f7a46"), 10, [], false)
	for i in 8:
		var a := TAU * i / 8.0 + rng.randf() * 0.5
		var out := Vector3(cos(a), 0, sin(a))
		var high := 1.3 if i % 2 else 0.6
		var from := Vector3(0, 1.45, 0)
		var start := from + out * 0.28 + Vector3(0, 0.22 * high, 0)
		s.tube([from, start], [0.035, 0.022], Color("93ab42"), 6, [], false)
		var along := (out + Vector3.UP * high).normalized()
		var length := rng.randf_range(1.2, 1.55)
		l.leaf(start, along, Vector3.UP, length, 0.52, Color("5f9b36") if i % 2 else Color("79b043"), 0.42, 0.12, 0.2)
		var rib := []
		for j in 6:
			var t := j / 5.0
			rib.append(start + along * length * t - Vector3.UP * 0.42 * length * t * t + Vector3(0, 0.008, 0))
		l.tube(rib, [0.02, 0.017, 0.013, 0.009, 0.006, 0.002], Color("b9cc62"), 5)
	var hang := Vector3(0.2, 1.3, 0.06)
	s.tube([Vector3(0, 1.45, 0), Vector3(0.17, 1.48, 0.05), hang, hang + Vector3(0.02, -0.5, 0)],
		[0.03, 0.028, 0.022, 0.016], Color("7d8a3a"), 7)
	for row in 3:
		for i in 6:
			var a := TAU * i / 6.0 + row
			var out := Vector3(cos(a), 0, sin(a))
			var p := hang + Vector3(0.01, -0.06 - row * 0.1, 0) + out * 0.05
			s.tube([p, p + out * 0.06 + Vector3(0, 0.01, 0), p + out * 0.085 + Vector3(0, 0.09, 0)],
				[0.02, 0.026, 0.008], Color("c9c13c"), 6)
	s.blob(hang + Vector3(0.02, -0.58, 0), Vector3(0.07, 0.12, 0.07), Color("7a2f45"))


static func grass(l: MeshKit, rng: RandomNumberGenerator) -> void:
	for i in 9:
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		l.leaf(out * rng.randf_range(0.0, 0.09), Vector3.UP * 1.2 + out * rng.randf_range(0.2, 0.9), out + Vector3.UP,
			rng.randf_range(0.2, 0.42), 0.04, GREENS[rng.randi() % 3], 0.25, 0.08, 0.25, 3)


static func rock(s: MeshKit, size: float, color := Color("8d8275")) -> void:
	s.blob(Vector3(0, size * 0.3, 0), Vector3(size, size * 0.6, size * 0.8), color, 0.25, 9, 6)


# --- buildings ----------------------------------------------------------------

static func _window(s: MeshKit, at: Vector3, shutter: Color) -> void:
	s.box(at, Vector3(0.92, 0.82, 0.08), WHITE, 0.02)
	s.box(at + Vector3(0, 0, 0.03), Vector3(0.76, 0.66, 0.05), Color("3f6272"), 0.01)
	s.box(at + Vector3(0, 0, 0.065), Vector3(0.045, 0.68, 0.03), WHITE, 0.01)
	s.box(at + Vector3(0, 0, 0.065), Vector3(0.78, 0.045, 0.03), WHITE, 0.01)
	for side in [-1.0, 1.0]:  # shutters, opened outwards
		var p := at + Vector3(side * 0.66, 0, 0.09)
		s.box(p, Vector3(0.34, 0.8, 0.05), shutter, 0.015)
		for i in 5:
			s.box(p + Vector3(0, -0.28 + i * 0.14, 0.03), Vector3(0.26, 0.05, 0.02), shutter.darkened(0.25), 0.0)
	s.box(at + Vector3(0, -0.47, 0.07), Vector3(1.08, 0.08, 0.16), WOOD, 0.02)


static func _pot(s: MeshKit, l: MeshKit, at: Vector3, rng: RandomNumberGenerator) -> void:
	s.lathe(at, [[0.0, 0.0, Color("b0603c")], [0.13, 0.0, Color("b0603c")], [0.19, 0.28, Color("bd6a42")],
		[0.22, 0.3, Color("c87a4e")], [0.22, 0.35, Color("c87a4e")], [0.16, 0.35, Color("5b3a26")], [0.0, 0.34, Color("5b3a26")]], 14)
	_leaf_cluster(l, at + Vector3(0, 0.46, 0), 0.08, 26, rng, 0.2, 0.09, GREENS[rng.randi() % 3])


## A kampung house 4.2 m wide, front facing +Z.
static func house(s: MeshKit, l: MeshKit, variant: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = variant
	var wall: Color = [Color("e8d6a0"), Color("9fcab4"), Color("e5a488"), Color("a9c2de")][variant % 4]
	var tile: Color = [Color("b4522f"), Color("9a3f2b"), Color("c06535")][variant % 3]
	var trim: Color = [Color("2f7a5a"), Color("7a4a2c"), Color("2d6c8c")][variant % 3]
	var w := 4.2
	var d := 2.6
	var top := 2.3
	var ridge := 3.55
	s.box(Vector3(0, 0.14, 0), Vector3(w + 0.16, 0.28, d + 0.16), Color("8c847a"), 0.05)
	s.box(Vector3(0, top / 2.0 + 0.1, 0), Vector3(w, top - 0.2, d), wall, 0.06)
	for side in [-1.0, 1.0]:  # gable ends
		var x: float = side * (w / 2.0 - 0.02)
		s.quad(Vector3(x, top, -d / 2.0), Vector3(x, top, d / 2.0), Vector3(x, ridge - 0.1, 0.02), Vector3(x, ridge - 0.1, -0.02),
			Vector3(side, 0, 0), wall.darkened(0.06))
	for face in [-1.0, 1.0]:  # tiled roof slopes
		var eave := Vector3(0, top - 0.06, face * (d / 2.0 + 0.45))
		var peak := Vector3(0, ridge, 0)
		var slope := peak - eave
		var tilt := Basis(Vector3.RIGHT, atan2(slope.y, absf(slope.z)) * face)
		for i in 7:
			var at := eave.lerp(peak, (i + 0.5) / 7.0)
			s.box(at, Vector3(w + 0.5, 0.09, slope.length() / 7.0 + 0.05), tile.darkened(0.1 if i % 2 else 0.0), 0.035, tilt)
			var x := -w / 2.0 - 0.1
			while face > 0.0 and x <= w / 2.0 + 0.1:  # tile ridges, on the side the camera sees
				s.box(at + tilt * Vector3(x, 0.05, 0), Vector3(0.09, 0.05, slope.length() / 7.0), tile.lightened(0.08), 0.0, tilt)
				x += 0.34
	s.rod(Vector3(-w / 2.0 - 0.28, ridge + 0.05, 0), Vector3(w / 2.0 + 0.28, ridge + 0.05, 0), 0.085, tile.darkened(0.25))
	# Door with two panels.
	var door := Vector3(-0.85, 0.0, d / 2.0)
	s.box(door + Vector3(0, 0.99, 0.02), Vector3(1.0, 1.7, 0.08), WHITE, 0.02)
	for side in [-1.0, 1.0]:
		s.box(door + Vector3(side * 0.21, 0.96, 0.07), Vector3(0.4, 1.56, 0.05), trim, 0.015)
		for y in [1.36, 0.6]:
			s.box(door + Vector3(side * 0.21, y, 0.1), Vector3(0.28, 0.56, 0.02), trim.darkened(0.18), 0.008)
		s.blob(door + Vector3(side * 0.05, 0.96, 0.13), Vector3.ONE * 0.026, Color("e0b23c"), 0.0, 8, 6)
	s.box(door + Vector3(0, 0.08, 0.3), Vector3(1.3, 0.16, 0.55), Color("9a9288"), 0.04)
	_window(s, Vector3(0.95, 1.25, d / 2.0 + 0.01), trim)
	_pot(s, l, Vector3(-1.75, 0.0, d / 2.0 + 0.3), rng)
	if variant % 2 == 0:
		_pot(s, l, Vector3(1.85, 0.0, d / 2.0 + 0.32), rng)


## A warung 2.8 m wide with a tin roof. The sign's lettering is added separately.
static func warung(s: MeshKit, l: MeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for x in [-1.35, 1.35]:
		s.box(Vector3(x, 1.15, 0.6), Vector3(0.12, 2.3, 0.12), WOOD_DARK, 0.02)
		s.box(Vector3(x, 1.25, -0.55), Vector3(0.12, 2.5, 0.12), WOOD_DARK, 0.02)
	s.box(Vector3(0, 1.05, -0.55), Vector3(2.7, 2.1, 0.07), Color("7fa59a"), 0.02)
	# Counter of planks.
	for i in 9:
		s.box(Vector3(-1.2 + i * 0.3, 0.45, 0.6), Vector3(0.285, 0.88, 0.07), WOOD.darkened(0.12 if i % 2 else 0.0), 0.018)
	s.box(Vector3(0, 0.93, 0.5), Vector3(2.85, 0.1, 0.5), WOOD_DARK, 0.03)
	# Jars of snacks with red lids.
	for i in 5:
		var at := Vector3(-1.05 + i * 0.52, 0.98, 0.5)
		s.lathe(at, [[0.0, 0.0, Color("d8e7e2")], [0.13, 0.0, Color("d8e7e2")], [0.15, 0.04, Color("cfe2de")],
			[0.15, 0.25, Color("d8e7e2")], [0.11, 0.3, Color("d8e7e2")], [0.11, 0.3, RED], [0.11, 0.36, RED], [0.0, 0.37, RED]], 14)
		var candy: Color = [Color("e8b23a"), Color("d9663a"), Color("7fb648"), Color("e68aa0"), Color("c99a55")][i]
		for j in 9:
			s.blob(at + Vector3(rng.randf_range(-0.09, 0.09), 0.07 + 0.02 * j, 0.11 + rng.randf_range(0.0, 0.04)),
				Vector3.ONE * 0.036, candy, 0.0, 7, 5)
	# Shelf and hanging sachets.
	s.box(Vector3(0, 1.4, -0.45), Vector3(2.5, 0.05, 0.22), WOOD, 0.012)
	for i in 14:
		var bottle: Color = [Color("3f8f5a"), Color("b8452f"), Color("d6a233"), Color("3a6ea5")][i % 4]
		s.lathe(Vector3(-1.15 + i * 0.176, 1.42, -0.45), [[0.0, 0.0, bottle], [0.055, 0.0, bottle], [0.055, 0.2, bottle],
			[0.022, 0.26, bottle], [0.022, 0.31, WHITE], [0.0, 0.31, WHITE]], 9)
	for row in 3:
		var x: float = [-1.0, 0.0, 1.0][row]
		s.rod(Vector3(x - 0.3, 1.99, 0.62), Vector3(x + 0.3, 1.99, 0.62), 0.008, Color("3b3330"), 5)
		for i in 5:
			var pack: Color = [Color("d5352c"), Color("2f6fd1"), Color("e8b23a"), Color("3f9a5a")][(i + row) % 4]
			for j in 3:
				l.box(Vector3(x - 0.24 + i * 0.12, 1.89 - j * 0.14, 0.62), Vector3(0.09, 0.12, 0.025), pack.lightened(0.06 * j), 0.0)
	# Corrugated tin roof, sloping down to the front.
	var points := []
	var normals := []
	for edge in [[-0.8, 2.56], [1.1, 2.18]]:
		var row := PackedVector3Array()
		var row_n := PackedVector3Array()
		for i in 121:
			var x := -1.65 + i * 3.3 / 120.0
			var wave := sin(x * 26.0)
			row.append(Vector3(x, edge[1] + wave * 0.028, edge[0]))
			row_n.append(Vector3(-cos(x * 26.0) * 0.6, 1.0, 0.2).normalized())
		points.append(row)
		normals.append(row_n)
	s.grid(points, normals, [Color("8fa0a8"), Color("9db0b8")], false)
	for x in [-1.0, -0.2, 0.9]:
		s.blob(Vector3(x, 2.38 + 0.02, 0.15), Vector3(0.16, 0.012, 0.22), Color("a5623a"), 0.3, 10, 6,
			Basis(Vector3.RIGHT, 0.197))
	# Signboard.
	s.box(Vector3(0, 2.74, 0.35), Vector3(2.5, 0.52, 0.08), Color("1f6f54"), 0.03)
	s.box(Vector3(0, 2.74, 0.33), Vector3(2.62, 0.64, 0.06), WOOD_DARK, 0.02)
	for x in [-1.0, 1.0]:
		s.rod(Vector3(x, 2.3, 0.35), Vector3(x, 2.5, 0.35), 0.03, WOOD_DARK)


# --- props --------------------------------------------------------------------

static func _bamboo_pole(s: MeshKit, a: Vector3, b: Vector3, radius: float, color := BAMBOO) -> void:
	s.rod(a, b, radius, color, 8)
	var length := a.distance_to(b)
	var up := (b - a) / length
	var at := 0.18
	while at < length - 0.05:
		s.tube([a + up * (at - 0.012), a + up * (at + 0.012)], [radius * 1.2, radius * 1.2], BAMBOO_DARK, 8, [], false)
		at += 0.42


## Bamboo fence running along X from 0 to "length".
static func fence(s: MeshKit, length: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(length * 10)
	var x := 0.0
	while x <= length:
		var h := rng.randf_range(0.78, 0.92)
		_bamboo_pole(s, Vector3(x, 0, 0), Vector3(x + rng.randf_range(-0.02, 0.02), h, 0), 0.038,
			BAMBOO.darkened(rng.randf_range(0.0, 0.18)))
		x += 0.3
	for y in [0.28, 0.62]:
		_bamboo_pole(s, Vector3(-0.1, y, 0.05), Vector3(length + 0.1, y, 0.05), 0.028, BAMBOO_DARK)


## Poles "length" apart along X with a string of red and white flags.
static func bunting(s: MeshKit, l: MeshKit, length: float, height := 2.7) -> void:
	_bamboo_pole(s, Vector3(0, 0, 0), Vector3(0, height + 0.15, 0), 0.05)
	var at := func(t: float) -> Vector3:
		return Vector3(length * t, height - sin(PI * t) * 0.45, 0)
	for i in 16:
		s.rod(at.call(i / 16.0), at.call((i + 1) / 16.0), 0.01, Color("5a4a3c"), 5)
	var count := int(length / 0.42)
	for i in count:
		var p: Vector3 = at.call((i + 0.5) / count)
		var color := RED if i % 2 else WHITE
		l.grid([PackedVector3Array([p + Vector3(-0.15, 0, 0), p + Vector3(0.15, 0, 0)]),
			PackedVector3Array([p + Vector3(-0.005, -0.36, 0.03), p + Vector3(0.005, -0.36, 0.03)])],
			[PackedVector3Array([Vector3.BACK, Vector3.BACK]), PackedVector3Array([Vector3.BACK, Vector3.BACK])],
			[color, color], false, [0.0, 0.5])


## Red and white flag on a 4.2 m pole.
static func flag(s: MeshKit, l: MeshKit) -> void:
	s.lathe(Vector3.ZERO, [[0.0, 0.0, Color("9a9288")], [0.32, 0.0, Color("9a9288")], [0.28, 0.22, Color("a8a096")], [0.0, 0.22, Color("a8a096")]], 14)
	s.tube([Vector3(0, 0.2, 0), Vector3(0, 4.2, 0)], [0.05, 0.035], Color("dfe3e6"), 10)
	s.blob(Vector3(0, 4.26, 0), Vector3.ONE * 0.075, Color("e0b23c"))
	for stripe in 2:
		var points := []
		var normals := []
		var sways := []
		for i in 11:
			var t := i / 10.0
			var x := 0.05 + t * 1.25
			var z := sin(t * 7.0) * 0.1 * t
			var drop := 0.16 * t * t
			var y := 4.12 - stripe * 0.4 - drop
			points.append(PackedVector3Array([Vector3(x, y, z), Vector3(x, y - 0.4, z)]))
			var n := Vector3(-cos(t * 7.0) * 0.7 * t, 0, 1).normalized()
			normals.append(PackedVector3Array([n, n]))
			sways.append(t * 0.6)
		var color := RED if stripe == 0 else WHITE
		var rows := []
		rows.resize(11)
		rows.fill(color)
		l.grid(points, normals, rows, false, sways)


## Bamboo bench 1.4 m long (the game treats it as a 0.7 m circle).
static func bench(s: MeshKit) -> void:
	for i in 6:
		_bamboo_pole(s, Vector3(-0.7, 0.45, -0.24 + i * 0.096), Vector3(0.7, 0.45, -0.24 + i * 0.096), 0.045,
			BAMBOO if i % 2 else BAMBOO.lightened(0.12))
	for x in [-0.55, 0.55]:
		_bamboo_pole(s, Vector3(x, 0.38, -0.27), Vector3(x, 0.38, 0.27), 0.045, BAMBOO_DARK)
		for z in [-0.2, 0.2]:
			_bamboo_pole(s, Vector3(x * 1.1, 0.0, z * 1.15), Vector3(x, 0.42, z), 0.05)
	for z in [-0.2, 0.2]:
		_bamboo_pole(s, Vector3(-0.58, 0.16, z), Vector3(0.58, 0.16, z), 0.028, BAMBOO_DARK)


## A rusty oil drum (the game treats it as a 0.5 m circle).
static func drum(s: MeshKit) -> void:
	var paint := Color("2f7f8c")
	var band := Color("e2b23c")
	var dark := Color("215a64")
	s.lathe(Vector3.ZERO, [[0.0, 0.0, dark], [0.42, 0.0, dark], [0.46, 0.04, paint], [0.45, 0.3, paint], [0.48, 0.33, dark],
		[0.45, 0.36, paint], [0.45, 0.56, paint], [0.452, 0.56, band], [0.452, 0.66, band], [0.45, 0.66, paint],
		[0.45, 0.68, paint], [0.48, 0.71, dark], [0.45, 0.74, paint], [0.45, 0.96, paint], [0.47, 1.02, dark],
		[0.42, 1.02, dark], [0.4, 0.97, paint], [0.0, 0.98, paint]], 24)
	s.lathe(Vector3(0.18, 0.975, 0.1), [[0.0, 0.0, dark], [0.07, 0.0, dark], [0.07, 0.04, dark], [0.0, 0.045, dark]], 10)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 11:
		var a := rng.randf() * TAU
		s.blob(Vector3(cos(a) * 0.445, rng.randf_range(0.08, 0.92), sin(a) * 0.445),
			Vector3(rng.randf_range(0.03, 0.09), rng.randf_range(0.03, 0.08), 0.012), Color("96532e"), 0.5, 10, 7,
			Basis(Vector3.UP, PI / 2.0 - a))


## Bamboo goal with a net, mouth facing +Z, 3 m wide.
static func goal(s: MeshKit, l: MeshKit) -> void:
	var w := 1.5
	var h := 1.9
	var back := -0.9
	for x in [-w, w]:
		_bamboo_pole(s, Vector3(x, 0, 0), Vector3(x, h, 0), 0.075)
		_bamboo_pole(s, Vector3(x, h, 0), Vector3(x, h * 0.72, back), 0.04, BAMBOO_DARK)
		_bamboo_pole(s, Vector3(x, 0, back), Vector3(x, h * 0.72, back), 0.045, BAMBOO_DARK)
	_bamboo_pole(s, Vector3(-w - 0.1, h, 0), Vector3(w + 0.1, h, 0), 0.075)
	_bamboo_pole(s, Vector3(-w, h * 0.72, back), Vector3(w, h * 0.72, back), 0.035, BAMBOO_DARK)
	var net := Color("e9e4d6")
	for i in 16:  # back and roof of the net
		var x := -w + i * w * 2.0 / 15.0
		l.rod(Vector3(x, 0, back), Vector3(x, h * 0.72, back), 0.008, net, 4)
		l.rod(Vector3(x, h * 0.72, back), Vector3(x, h, 0), 0.008, net, 4)
	for j in 8:
		var y := j * h * 0.72 / 7.0
		l.rod(Vector3(-w, y, back), Vector3(w, y, back), 0.008, net, 4)
	for x in [-w, w]:  # sides
		for j in 8:
			var t := j / 7.0
			l.rod(Vector3(x, h * t, 0), Vector3(x, h * 0.72 * t, back), 0.008, net, 4)
		for i in 5:
			var z := back * i / 4.0
			l.rod(Vector3(x, 0, z), Vector3(x, h - (h * 0.28) * i / 4.0, z), 0.008, net, 4)


## A child's bicycle, facing +X.
static func bicycle(s: MeshKit) -> void:
	var frame := Color("2f74c8")
	var tyre := Color("2a2624")
	var steel := Color("c4c9ce")
	var rear := Vector3(-0.52, 0.34, 0)
	var front := Vector3(0.55, 0.34, 0)
	for hub in [rear, front]:
		s.torus(hub, Basis.IDENTITY, 0.31, 0.035, tyre)
		s.torus(hub, Basis.IDENTITY, 0.275, 0.012, steel)
		for i in 9:
			var a := TAU * i / 9.0
			s.rod(hub, hub + Vector3(cos(a), sin(a), 0) * 0.27, 0.004, steel, 4)
		s.rod(hub + Vector3(0, 0, -0.06), hub + Vector3(0, 0, 0.06), 0.028, steel)
	var crank := Vector3(-0.06, 0.32, 0)
	var seat := Vector3(-0.2, 0.74, 0)
	var head := Vector3(0.36, 0.72, 0)
	for pair in [[crank, seat], [seat, head], [crank, head], [rear, crank], [rear, seat], [head, Vector3(0.33, 0.83, 0)]]:
		s.rod(pair[0], pair[1], 0.024, frame)
	for z in [-0.05, 0.05]:
		s.rod(Vector3(0.38, 0.68, 0), front + Vector3(0, 0, z), 0.018, frame)
	s.rod(seat, seat + Vector3(-0.02, 0.09, 0), 0.016, steel)
	s.box(seat + Vector3(-0.04, 0.12, 0), Vector3(0.24, 0.06, 0.11), tyre, 0.028)
	s.rod(Vector3(0.33, 0.83, 0), Vector3(0.3, 0.94, 0), 0.016, steel)
	s.rod(Vector3(0.3, 0.94, -0.26), Vector3(0.3, 0.94, 0.26), 0.015, steel)
	for z in [-0.23, 0.23]:
		s.rod(Vector3(0.3, 0.94, z - 0.05), Vector3(0.3, 0.94, z + 0.05), 0.026, RED)
	s.torus(crank + Vector3(0, 0, 0.05), Basis.IDENTITY, 0.085, 0.012, steel, 16, 6)
	s.rod(crank + Vector3(0, 0, 0.06), crank + Vector3(0.12, -0.08, 0.06), 0.012, steel)
	s.box(crank + Vector3(0.13, -0.09, 0.1), Vector3(0.09, 0.03, 0.07), tyre, 0.01)
	s.torus(rear, Basis.IDENTITY, 0.355, 0.012, frame.darkened(0.2), 28, 5)
	s.rod(crank, Vector3(-0.2, 0.0, 0.2), 0.012, steel)

extends RefCounted
## The things of a fishing village: coconut palms, jukung boats, a house on
## stilts, nets and fish drying in the sun. Each takes a kit for solid parts and,
## where it has leaves or netting, one for those.

const MeshKit := preload("res://scripts/art/meshkit.gd")
const Props := preload("res://scripts/art/props.gd")

const WOOD := Props.WOOD
const WOOD_DARK := Props.WOOD_DARK
const BAMBOO := Props.BAMBOO
const BAMBOO_DARK := Props.BAMBOO_DARK
const WHITE := Props.WHITE
const RED := Props.RED
const TRUNK := Color("8d6c48")
const FRONDS := [Color("3f8a35"), Color("55a03e"), Color("6fb145")]
const NET := Color("356b62")
const CORAL := Color("cdbfa8")


## A coconut palm that leans `lean` metres towards +X at its crown: a trunk
## ringed with the scars of old leaves, split fronds and a bunch of coconuts.
static func palm(s: MeshKit, l: MeshKit, height: float, lean: float, seed_value := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var top := Vector3(lean, height, 0)
	var at := func(t: float) -> Vector3: return Vector3(lean * t * t, height * t, 0)
	var thick := func(t: float) -> float: return lerpf(0.17, 0.1, t) + 0.12 * pow(1.0 - t, 7.0)
	var path := []
	var radii := []
	for i in 11:
		path.append(at.call(i / 10.0))
		radii.append(thick.call(i / 10.0))
	s.tube(path, radii, TRUNK, 9)
	var scars := int(height * 3.2)
	for i in range(1, scars):
		var t := i / float(scars)
		s.tube([at.call(t), at.call(t + 0.045 / height)], [thick.call(t) * 1.16, thick.call(t) * 1.04],
			TRUNK.darkened(0.26 if i % 3 else 0.14), 9, [], false)
	for i in 6:  # the husk the leaves grow from
		var a := TAU * i / 6.0
		s.blob(top + Vector3(cos(a) * 0.09, 0.02, sin(a) * 0.09), Vector3(0.075, 0.24, 0.075), Color("a08048"), 0.0, 7, 5)
	for i in 11:
		var a := TAU * i / 11.0 + rng.randf_range(-0.16, 0.16)
		# Young ones stand up in the middle, old ones hang.
		var rise: float = [0.95, 0.42, 0.62, 0.12][i % 4]
		_frond(s, l, top + Vector3(0, 0.12, 0), Vector3(cos(a), rise, sin(a)), rng.randf_range(1.75, 2.25),
			FRONDS[i % 3] if rise > 0.2 else FRONDS[2].lerp(Color("c9a640"), 0.45), rng)
	for i in 9:
		var a := i * 2.4
		var low := 0.26 + 0.18 * (i % 3)
		var out := Vector3(cos(a), 0, sin(a)) * (0.3 - 0.05 * (i % 3))
		s.blob(top + out - Vector3(0, low, 0), Vector3(0.15, 0.18, 0.15),
			[Color("8ea63c"), Color("7d9a38"), Color("b98a35")][i % 3], 0.0, 10, 7)


## One leaf of a palm: a bowed rib with narrow blades hanging along both sides.
static func _frond(s: MeshKit, l: MeshKit, from: Vector3, along: Vector3, length: float, color: Color,
		rng: RandomNumberGenerator) -> void:
	along = along.normalized()
	var flat := Vector3(along.x, 0, along.z).normalized()
	var side := flat.cross(Vector3.UP)
	var at := func(t: float) -> Vector3: return from + along * length * t - Vector3.UP * length * 0.52 * t * t
	var rib := []
	var radii := []
	var sways := []
	for i in 7:
		rib.append(at.call(i / 6.0))
		radii.append(lerpf(0.032, 0.008, i / 6.0))
		sways.append(0.35 * i / 6.0)
	l.tube(rib, radii, color.lerp(Color("c9b45c"), 0.45), 5, sways)
	var pairs := 13
	for i in pairs:
		var t := 0.12 + 0.88 * i / (pairs - 1.0)
		var way: Vector3 = (at.call(minf(t + 0.05, 1.0)) - at.call(t - 0.05)).normalized()
		var blade := length * 0.36 * sin(PI * clampf(t * 0.8 + 0.2, 0.0, 1.0)) + 0.14
		for half in [-1.0, 1.0]:
			_blade(l, at.call(t), side * half + way * (0.55 + t * 0.7) - Vector3.UP * 0.28, way.cross(side) * -1.0 + Vector3.UP,
				blade * rng.randf_range(0.9, 1.1), 0.135, color.lightened(0.09 if (i + int(half)) % 3 == 0 else 0.0), 0.35 * t)


static func _blade(l: MeshKit, from: Vector3, along: Vector3, up: Vector3, length: float, width: float, color: Color,
		sway: float) -> void:
	along = along.normalized()
	var side := along.cross(up).normalized() * width / 2.0
	var normal := side.cross(along).normalized()
	if normal.y < 0.0:
		normal = -normal
	var mid := from + along * length * 0.5 - Vector3.UP * length * 0.05
	var tip := from + along * length - Vector3.UP * length * 0.28
	l.grid([PackedVector3Array([from - side * 0.5, from + side * 0.5]), PackedVector3Array([mid - side, mid + side]),
		PackedVector3Array([tip, tip])], [PackedVector3Array([normal, normal]), PackedVector3Array([normal, normal]),
		PackedVector3Array([normal, normal])], [color.darkened(0.1), color, color], false, [sway, sway, sway])


## Lumps of dead coral piled round a foot, out to `reach`.
static func coral_ring(s: MeshKit, reach: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 9:
		var a := TAU * i / 9.0
		var size := rng.randf_range(0.17, 0.25)
		s.blob(Vector3(cos(a) * (reach - size), size * 0.55, sin(a) * (reach - size)),
			Vector3(size, size * 0.75, size), CORAL.darkened(rng.randf() * 0.16), 0.3, 10, 7)


## A jukung: a narrow hull with a float on an arm at each side. Its bow faces +X.
static func jukung(s: MeshKit, l: MeshKit, paint: Color) -> void:
	s.tube([Vector3(-2.2, 0.78, 0), Vector3(-1.7, 0.4, 0), Vector3(-0.7, 0.28, 0), Vector3(0.7, 0.28, 0),
		Vector3(1.6, 0.36, 0), Vector3(2.3, 0.88, 0)], [0.04, 0.22, 0.34, 0.34, 0.24, 0.04], paint, 10)
	s.tube([Vector3(-1.7, 0.52, 0), Vector3(-0.7, 0.55, 0), Vector3(0.7, 0.55, 0), Vector3(1.6, 0.53, 0)],
		[0.09, 0.19, 0.19, 0.09], WHITE, 8)
	s.box(Vector3(0, 0.66, 0), Vector3(2.0, 0.07, 0.42), WOOD_DARK, 0.02)
	for x in [-0.8, 0.9]:
		s.tube([Vector3(x, 0.34, -1.25), Vector3(x, 0.72, -0.5), Vector3(x, 0.72, 0.5), Vector3(x, 0.34, 1.25)],
			[0.04, 0.045, 0.045, 0.04], BAMBOO_DARK, 7)
	for z in [-1.25, 1.25]:
		s.tube([Vector3(-1.7, 0.3, z), Vector3(-1.2, 0.22, z), Vector3(1.3, 0.22, z), Vector3(1.9, 0.34, z)],
			[0.03, 0.1, 0.1, 0.03], BAMBOO, 8)
	s.rod(Vector3(0.45, 0.6, 0), Vector3(0.45, 2.5, 0), 0.045, BAMBOO, 7)
	# The sail, furled on its boom, and a small pennant.
	s.tube([Vector3(0.45, 1.25, 0), Vector3(-0.4, 1.18, 0), Vector3(-1.5, 1.08, 0)], [0.11, 0.13, 0.05], Color("e8dfc8"), 8)
	l.grid([PackedVector3Array([Vector3(0.45, 2.5, 0), Vector3(0.45, 2.28, 0)]),
		PackedVector3Array([Vector3(0.95, 2.4, 0.06), Vector3(0.95, 2.38, 0.06)])],
		[PackedVector3Array([Vector3.BACK, Vector3.BACK]), PackedVector3Array([Vector3.BACK, Vector3.BACK])],
		[RED, RED], false, [0.0, 0.3])


## A fisherman's house on stilts, front facing +Z: plank walls, a roof of uneven
## shingles, a porch with a ladder, and the day's things hung up on it.
static func stilt_house(s: MeshKit, wall: Color, roof: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(roof.r * 100.0)
	var floor_at := 1.2
	var wall_top := 2.55
	var ridge := 3.5
	var back := -1.05
	var front := 0.65
	var middle := (back + front) / 2.0
	for x in [-1.55, 0.0, 1.55]:
		for z in [back + 0.1, 1.3]:
			s.rod(Vector3(x, 0, z), Vector3(x, floor_at - 0.06, z), 0.09, WOOD_DARK, 7)
			s.rod(Vector3(x, 0, z), Vector3(x, 0.26, z), 0.1, WOOD_DARK.darkened(0.35), 7)  # the tide's mark
	for x in [-1.55, 0.0]:  # braces
		s.rod(Vector3(x, 0.25, 1.3), Vector3(x + 1.55, 0.98, 1.3), 0.035, WOOD_DARK, 5)
	s.box(Vector3(0, floor_at - 0.12, 0.13), Vector3(3.5, 0.1, 2.6), WOOD_DARK, 0.02)
	for i in 14:  # floor boards
		s.box(Vector3(-1.69 + i * 0.26, floor_at - 0.035, 0.13), Vector3(0.24, 0.07, 2.7), WOOD.darkened(0.1 if i % 2 else 0.0), 0.0)
	s.box(Vector3(0, (floor_at + wall_top) / 2.0, middle), Vector3(3.0, wall_top - floor_at, front - back), wall, 0.03)
	for i in 10:  # its planks
		s.box(Vector3(-1.35 + i * 0.3, (floor_at + wall_top) / 2.0, front + 0.012), Vector3(0.28, wall_top - floor_at, 0.03),
			wall.darkened([0.0, 0.07, 0.03][i % 3]) if i % 4 else wall.lightened(0.08), 0.0)
	for side in [-1.0, 1.0]:  # gables, up to the ridge
		s.face([Vector3(side * 1.49, wall_top - 0.02, back), Vector3(side * 1.49, wall_top - 0.02, front),
			Vector3(side * 1.49, ridge - 0.08, middle)], Vector3(side, 0, 0), wall.darkened(0.1))
	for face in [-1.0, 1.0]:  # shingles, in rows that hang over each other
		var eave := Vector3(0, wall_top - 0.18, middle + face * 1.24)
		var peak := Vector3(0, ridge, middle)
		var slope := peak - eave
		var tilt := Basis(Vector3.RIGHT, atan2(slope.y, absf(slope.z)) * face)
		s.box(eave.lerp(peak, 0.5) - Vector3(0, 0.05, 0), Vector3(3.55, 0.06, slope.length()), roof.darkened(0.45), 0.0, tilt)
		for i in 6:
			var at := eave.lerp(peak, (i + 0.5) / 6.0)
			for n in 17:
				var long := slope.length() / 6.0 * rng.randf_range(1.2, 1.5)
				var piece := roof.lightened(rng.randf() * 0.1) if (i + n) % 2 else roof.darkened(rng.randf() * 0.16)
				s.box(at + tilt * Vector3(-1.76 + n * 0.22, 0.02 + 0.012 * (n % 2), face * (long - slope.length() / 6.0) * 0.5),
					Vector3(0.225, 0.06, long), piece, 0.0, tilt * Basis(Vector3.RIGHT, face * 0.05))
	s.rod(Vector3(-1.92, ridge + 0.04, middle), Vector3(1.92, ridge + 0.04, middle), 0.1, roof.darkened(0.3), 8)
	for i in 6:
		s.rod(Vector3(-1.6 + i * 0.64, ridge + 0.04, middle), Vector3(-1.56 + i * 0.64, ridge + 0.04, middle), 0.125, BAMBOO_DARK, 8)
	# Door and window.
	var door := Vector3(0.55, floor_at + 0.52, front + 0.03)
	s.box(door, Vector3(0.74, 1.08, 0.05), WHITE, 0.015)
	s.box(door + Vector3(0, -0.02, 0.02), Vector3(0.6, 1.02, 0.05), WOOD_DARK, 0.0)
	for y in [-0.3, 0.26]:
		s.box(door + Vector3(0, y, 0.05), Vector3(0.44, 0.38, 0.02), WOOD_DARK.lightened(0.12), 0.0)
	s.blob(door + Vector3(-0.22, 0, 0.07), Vector3.ONE * 0.028, Color("e0b23c"), 0.0, 8, 6)
	var window := Vector3(-0.65, floor_at + 0.72, front + 0.03)
	s.box(window, Vector3(0.66, 0.6, 0.05), WHITE, 0.015)
	s.box(window + Vector3(0, 0, 0.02), Vector3(0.52, 0.46, 0.04), Color("39505c"), 0.0)
	s.box(window + Vector3(0, 0, 0.045), Vector3(0.04, 0.46, 0.02), WHITE, 0.0)
	for side in [-1.0, 1.0]:  # shutters
		s.box(window + Vector3(side * 0.47, 0, 0.03), Vector3(0.24, 0.58, 0.04), roof.lerp(RED, 0.3), 0.0)
	# The porch: rail, posts under the eave, and a ladder to the sand.
	for x in [-1.65, 1.65]:
		s.rod(Vector3(x, floor_at, 1.4), Vector3(x, floor_at + 0.62, 1.4), 0.05, BAMBOO, 7)
	for x in [-1.1, -0.55, 0.05]:
		s.rod(Vector3(x, floor_at, 1.4), Vector3(x, floor_at + 0.5, 1.4), 0.032, BAMBOO, 6)
	for y in [0.26, 0.5]:
		s.rod(Vector3(-1.65, floor_at + y, 1.4), Vector3(0.05, floor_at + y, 1.4), 0.032, BAMBOO, 6)
	for x in [0.4, 1.05]:
		s.rod(Vector3(x, 0, 2.05), Vector3(x, floor_at + 0.12, 1.42), 0.045, BAMBOO_DARK, 6)
	for i in 5:
		var t := (i + 0.5) / 5.0
		s.rod(Vector3(0.38, t * floor_at, 2.05 - t * 0.57), Vector3(1.07, t * floor_at, 2.05 - t * 0.57), 0.034, BAMBOO, 6)
	# Floats on a rope, an oar against the wall, and a towel on the rail.
	for i in 4:
		s.blob(Vector3(1.32, floor_at + 0.88 - i * 0.17, front + 0.1), Vector3(0.085, 0.085, 0.085),
			[Color("e8742c"), WHITE][i % 2], 0.0, 10, 7)
	s.rod(Vector3(-1.32, floor_at, front + 0.22), Vector3(-1.38, floor_at + 1.1, front + 0.08), 0.022, BAMBOO_DARK, 6)
	s.box(Vector3(-1.385, floor_at + 1.12, front + 0.08), Vector3(0.14, 0.36, 0.03), BAMBOO_DARK, 0.012)
	s.box(Vector3(-0.8, floor_at + 0.37, 1.44), Vector3(0.36, 0.34, 0.02), Color("2f6fd1"), 0.0)
	s.box(Vector3(-0.8, floor_at + 0.3, 1.452), Vector3(0.36, 0.06, 0.01), WHITE, 0.0)


## A net hung out to dry: it sags between two posts and drapes to the sand,
## corks along its top.
static func drying_net(s: MeshKit, l: MeshKit, width: float) -> void:
	var half := width / 2.0
	for side in [-1.0, 1.0]:
		s.rod(Vector3(side * half, 0, 0), Vector3(side * (half + 0.12), 1.75, 0), 0.065, BAMBOO_DARK, 7)
	var at := func(u: float, v: float) -> Vector3:  # u along the rope, v down the net
		var sag := sin(PI * u)
		return Vector3(lerpf(-half, half, u), maxf(1.68 - sag * 0.38 - v * (1.0 + sag * 0.55), 0.03),
			v * v * 0.75 * sag + sin(u * 17.0) * 0.07 * v)
	for i in 17:
		var u := i / 16.0
		for j in 6:
			l.rod(at.call(u, j / 6.0), at.call(u, (j + 1) / 6.0), 0.008, NET, 3)
	for j in 7:
		for i in 16:
			l.rod(at.call(i / 16.0, j / 6.0), at.call((i + 1) / 16.0, j / 6.0), 0.008 if j else 0.02, NET, 3)
	for i in 8:
		s.blob(at.call((i + 0.5) / 8.0, 0.0), Vector3(0.09, 0.07, 0.07),
			Color("d9663a") if i % 2 else Color("e8b23a"), 0.0, 8, 6)


## A bamboo table of split fish salting in the sun.
static func fish_rack(s: MeshKit) -> void:
	for x in [-1.3, 1.3]:
		for z in [-0.55, 0.55]:
			s.rod(Vector3(x, 0, z), Vector3(x, 0.72, z), 0.05, BAMBOO_DARK, 6)
	for z in [-0.55, 0.55]:
		s.rod(Vector3(-1.42, 0.7, z), Vector3(1.42, 0.7, z), 0.045, BAMBOO, 6)
	for i in 15:
		var x := -1.3 + i * 0.186
		s.rod(Vector3(x, 0.74, -0.6), Vector3(x, 0.74, 0.6), 0.022, BAMBOO, 5)
	for row in 3:
		for i in 7:
			var at := Vector3(-1.1 + i * 0.37 + (row % 2) * 0.05, 0.785, -0.36 + row * 0.36)
			var silver := Color("b9c4cc") if (row + i) % 3 else Color("d6c08a")
			s.blob(at, Vector3(0.075, 0.025, 0.13), silver, 0.0, 9, 5)
			s.blob(at + Vector3(0, 0, -0.16), Vector3(0.06, 0.012, 0.045), silver.darkened(0.2), 0.0, 6, 4)


## Two crates of the morning's catch (the game treats them as a 0.5 m circle).
static func fish_crates(s: MeshKit) -> void:
	var blue := Color("3a79a8")
	for y in [0.2, 0.6]:
		var turn := Basis(Vector3.UP, 0.12 if y > 0.3 else -0.08)
		s.box(Vector3(0, y, 0), Vector3(0.84, 0.36, 0.68), blue, 0.05, turn)
		for side in [-1.0, 1.0]:  # the rim and the slots
			s.box(Vector3(0, y + 0.17, 0) + turn * Vector3(0, 0, side * 0.34), Vector3(0.88, 0.06, 0.05), blue.lightened(0.18), 0.02, turn)
			for i in 4:
				s.box(Vector3(0, y - 0.03, 0) + turn * Vector3(-0.27 + i * 0.18, 0, side * 0.345),
					Vector3(0.09, 0.16, 0.012), blue.darkened(0.45), 0.0, turn)
	s.blob(Vector3(0, 0.77, 0), Vector3(0.34, 0.06, 0.27), Color("dbe8ee"), 0.4, 14, 6)  # ice
	for i in 7:
		s.blob(Vector3(-0.24 + i * 0.08, 0.83, sin(i * 1.9) * 0.14), Vector3(0.17, 0.045, 0.062),
			Color("93a7b6") if i % 2 else Color("e0795a"), 0.0, 9, 5, Basis(Vector3.UP, sin(i * 2.7) * 0.7))


## A pandan clump: stiff narrow blades (a 0.45 m circle).
static func pandan(s: MeshKit, l: MeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	s.tube([Vector3.ZERO, Vector3(0.04, 0.5, 0)], [0.17, 0.11], TRUNK, 8)
	for i in 30:
		var a := i * 2.4
		var lift := 0.35 + (i % 5) * 0.28
		l.leaf(Vector3(0, 0.32 + (i % 3) * 0.15, 0), Vector3(cos(a), lift, sin(a)), Vector3.UP,
			rng.randf_range(0.6, 0.95), 0.13, FRONDS[i % 3], 0.35, 0.15, 0.4, 5)


static func shell(s: MeshKit, color: Color) -> void:
	s.blob(Vector3(0, 0.02, 0), Vector3(0.11, 0.045, 0.085), color, 0.2, 9, 5)


static func starfish(s: MeshKit) -> void:
	for i in 5:
		var a := TAU * i / 5.0
		s.tube([Vector3(0, 0.035, 0), Vector3(cos(a) * 0.22, 0.02, sin(a) * 0.22)], [0.06, 0.012], Color("e0723f"), 6)


static func driftwood(s: MeshKit) -> void:
	var grey := Color("9c8b72")
	s.tube([Vector3(-0.7, 0.07, 0), Vector3(-0.1, 0.11, 0.08), Vector3(0.65, 0.08, -0.03)], [0.07, 0.1, 0.05], grey, 7)
	s.tube([Vector3(0.05, 0.1, 0.06), Vector3(0.3, 0.19, 0.34)], [0.05, 0.02], grey, 6)
